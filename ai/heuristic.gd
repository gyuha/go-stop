class_name Heuristic
extends RefCounted
## NPC 평가 함수(docs/05-npc-ai.md 3절). Observation 만 읽는다. GameState 를 보지 않는다.
## 가중치는 data/ai_weights.json (빌드 없이 튜닝).

static var _w: Dictionary = {}


static func w() -> Dictionary:
	if _w.is_empty():
		var f := FileAccess.open("res://data/ai_weights.json", FileAccess.READ)
		_w = JSON.parse_string(f.get_as_text())
	return _w


static func wf(key: String) -> float:
	return float(w()[key])


## 한 번의 결정에 필요한 파생 정보.
class Ctx:
	var obs: Observation
	var mine: Dictionary
	var opp: Dictionary
	var floor_by_month: Dictionary = {}
	var unseen: Array = []
	var score_now: int = 0
	var level: int = 2


static func make_ctx(obs: Observation, level: int) -> Ctx:
	var c := Ctx.new()
	c.obs = obs
	c.level = level
	c.mine = Scoring.tally_cards(obs.captured_mine, obs.kookjin_mine)
	c.opp = Scoring.tally_cards(obs.captured_opp, obs.kookjin_opp)
	c.score_now = obs.score_mine
	for f in obs.floor_cards:
		if not f.is_bonus():
			if not c.floor_by_month.has(f.month):
				c.floor_by_month[f.month] = []
			c.floor_by_month[f.month].append(f)
	if level >= 3:
		c.unseen = obs.unseen_cards()
	return c


static func _group(c: Card) -> String:
	if c.tag == Card.Tag.GODORI:
		return "godori"
	if c.tag == Card.Tag.HONG_DAN:
		return "hong"
	if c.tag == Card.Tag.CHEONG_DAN:
		return "cheong"
	if c.tag == Card.Tag.CHO_DAN:
		return "cho"
	if c.type == Card.Type.KWANG:
		return "kwang"
	return ""


static func base_value(c: Card) -> float:
	if c.is_bonus():
		return wf("bonus")
	match c.type:
		Card.Type.KWANG:
			return wf("bee_kwang") if c.tag == Card.Tag.BEE_KWANG else wf("kwang")
		Card.Type.YEOL:
			if c.tag == Card.Tag.GODORI:
				return wf("godori")
			if c.tag == Card.Tag.KOOKJIN:
				return wf("double_pee")
			return wf("yeol")
		Card.Type.TEE:
			var is_dan := c.tag == Card.Tag.HONG_DAN or c.tag == Card.Tag.CHEONG_DAN or c.tag == Card.Tag.CHO_DAN
			return wf("dan") if is_dan else wf("tee")
		Card.Type.PEE:
			return wf("double_pee") if c.pee_value() == 2 else wf("pee")
	return 0.0


static func card_value(c: Card, ctx: Ctx) -> float:
	var base := base_value(c)
	var grp := _group(c)
	if grp == "":
		return base
	var have: int = ctx.mine[grp]
	var mult := 1.0
	if have >= 2:
		mult = wf("set_progress_mult")
	elif have == 1:
		mult = 1.3
	var bonus := 0.0
	if int(ctx.opp[grp]) >= 2:
		bonus = wf("defense") * base
	return base * mult + bonus


## 같은 월 카드가 바닥에 여러 장일 때 고를 카드(엔진의 자동 선택 규칙과 같다).
static func best_match(matches: Array, ctx: Ctx) -> Card:
	if matches.size() == 1:
		return matches[0]
	if matches[0].type == matches[1].type:
		for c in matches:
			if c.tag == Card.Tag.TWO_PEE:
				return c
		return matches[0]
	return matches[0] if card_value(matches[0], ctx) >= card_value(matches[1], ctx) else matches[1]


static func gain_value(gained: Array, ctx: Ctx) -> float:
	var v := 0.0
	for c in gained:
		v += card_value(c, ctx)
	var after: int = Scoring.score_cards(ctx.obs.captured_mine + gained, ctx.obs.kookjin_mine, ctx.obs.config)["total"]
	return v + wf("score_point") * float(after - ctx.score_now)


# ---------------------------------------------------------------- 손패 내기

## 손패 카드 c 를 냈을 때의 가치.
static func play_value(c: Card, ctx: Ctx) -> float:
	if c.is_bonus():
		return wf("bonus_play")
	var matches: Array = ctx.floor_by_month.get(c.month, [])
	var gained: Array = []
	var v := 0.0
	match matches.size():
		0:
			v = -wf("dump_factor") * card_value(c, ctx)
		1:
			gained = [c, matches[0]]
		2:
			gained = [c, best_match(matches, ctx)]
		_:
			gained = [c] + matches
			v += wf("steal_pee") + wf("eat_ppuk")
	if not gained.is_empty():
		v += gain_value(gained, ctx)
	if ctx.level >= 3 and wf("l3_flip") > 0.0:
		v += wf("l3_flip") * _flip_after_play(c, matches.size(), gained, ctx)
	return v


## L3: 이어서 뒤집을 카드의 기대값(미공개 카드가 균등하게 나온다고 본다).
static func _flip_after_play(c: Card, n: int, gained: Array, ctx: Ctx) -> float:
	var u := ctx.unseen.size()
	if u == 0:
		return 0.0
	var total := 0.0
	var gained_value := gain_value(gained, ctx) if not gained.is_empty() else 0.0
	for f in ctx.unseen:
		if f.month == c.month and not f.is_bonus():
			match n:
				0:  # 쪽
					total += wf("w_jjok") * (card_value(c, ctx) + card_value(f, ctx) + wf("steal_pee"))
				1:  # 뻑: 이번 턴 획득이 사라진다
					total += wf("w_ppuk") * (-gained_value - wf("ppuk_extra"))
				2:  # 따닥
					total += wf("w_ddadak") * (card_value(f, ctx) + wf("steal_pee"))
			continue
		total += wf("w_const") * _flip_gain(f, ctx)
	var expected := total / float(u)
	if n == 0:
		var k := 0
		for f in ctx.unseen:
			if f.month == c.month:
				k += 1
		var p_opp := minf(1.0, float(k) * float(ctx.obs.opp_hand_count) / float(u))
		expected -= card_value(c, ctx) * p_opp * wf("opp_chance")
	return expected


## 뒤집은 카드 f 가 바닥과 맞을 때의 이득.
static func _flip_gain(f: Card, ctx: Ctx) -> float:
	if f.is_bonus():
		return wf("bonus_play") * 0.5
	var fm: Array = ctx.floor_by_month.get(f.month, [])
	match fm.size():
		1:
			return card_value(f, ctx) + card_value(fm[0], ctx)
		2:
			return card_value(f, ctx) + card_value(best_match(fm, ctx), ctx)
		3:
			var s := card_value(f, ctx) + wf("steal_pee") + wf("eat_ppuk")
			for x in fm:
				s += card_value(x, ctx)
			return s
	return 0.0


static func bomb_value(ids: Array, ctx: Ctx) -> float:
	var cards: Array = ctx.obs.hand.filter(func(c: Card) -> bool: return ids.has(c.id))
	var month: int = cards[0].month
	var on_floor: Array = ctx.floor_by_month.get(month, [])
	var v := gain_value(cards + on_floor, ctx) + wf("steal_pee") + wf("bomb_bonus")
	# 일반 수에는 뒤집기 기대값이 붙으므로 폭탄에도 같은 기준선을 붙여야 공정하게 비교된다.
	if ctx.level >= 3 and wf("l3_flip") > 0.0:
		v += wf("l3_flip") * _avg_flip_gain(ctx)
	return v


## 미공개 카드 하나를 뒤집었을 때의 평균 이득(손패 수와 무관한 기준선).
static func _avg_flip_gain(ctx: Ctx) -> float:
	if ctx.unseen.is_empty():
		return 0.0
	var total := 0.0
	for f in ctx.unseen:
		total += _flip_gain(f, ctx)
	return total / float(ctx.unseen.size())


static func dummy_value(ctx: Ctx) -> float:
	if ctx.level < 3 or ctx.unseen.is_empty():
		return wf("dummy_value")
	return _avg_flip_gain(ctx)


## 합법 PLAY 계열 액션 하나의 가치.
static func action_value(a: GameAction, ctx: Ctx) -> float:
	match a.kind:
		GameAction.Kind.PLAY_CARD:
			return play_value(_card(ctx.obs, a.card_id), ctx)
		GameAction.Kind.DECLARE_SHAKE:
			return play_value(_card(ctx.obs, a.card_id), ctx) + wf("shake_bonus")
		GameAction.Kind.PLAY_BOMB:
			return bomb_value(a.card_ids, ctx)
		GameAction.Kind.PLAY_BOMB_DUMMY:
			return dummy_value(ctx)
	return -1000.0


static func _card(obs: Observation, id: int) -> Card:
	for c in obs.hand:
		if c.id == id:
			return c
	return null


# ---------------------------------------------------------------- 바닥 선택·국진

static func choose_floor(options: Array, ctx: Ctx) -> int:
	var best_id: int = options[0]
	var best := -INF
	for id in options:
		var card: Card = null
		for c in ctx.obs.floor_cards:
			if c.id == id:
				card = c
		var v := card_value(card, ctx) if card != null else 0.0
		if v > best:
			best = v
			best_id = id
	return best_id


## true 면 쌍피로 쓴다.
static func choose_kookjin_as_pee(obs: Observation) -> bool:
	var as_pee := Scoring.tally_cards(obs.captured_mine, 1)
	var as_yeol := Scoring.tally_cards(obs.captured_mine, 0)
	var sp: int = Scoring.score_cards(obs.captured_mine, 1, obs.config)["total"]
	var sy: int = Scoring.score_cards(obs.captured_mine, 0, obs.config)["total"]
	if sp != sy:
		return sp > sy
	if int(as_pee["pee_value"]) >= 8:
		return true
	if int(as_yeol["yeol"]) >= 4:
		return false
	return true


# ---------------------------------------------------------------- 고/스톱

static func _real_hand_count(obs: Observation) -> int:
	var n := 0
	for c in obs.hand:
		if not c.is_bomb_dummy():
			n += 1
	return n


## 세트(고도리·단) 중 정확히 한 장만 남은 것이 있고 남은 카드가 미공개일 때, 미공개 장수.
## 없으면 0. who: "mine" | "opp"
static func _one_away_unseen(obs: Observation, who: String, unseen: Array) -> int:
	var t := Scoring.tally_cards(obs.captured_mine if who == "mine" else obs.captured_opp, obs.kookjin_mine if who == "mine" else obs.kookjin_opp)
	var best := 0
	for grp in ["godori", "hong", "cheong", "cho"]:
		if int(t[grp]) == 2:
			var tag: int = {"godori": Card.Tag.GODORI, "hong": Card.Tag.HONG_DAN, "cheong": Card.Tag.CHEONG_DAN, "cho": Card.Tag.CHO_DAN}[grp]
			var n := 0
			for c in unseen:
				if c.tag == tag:
					n += 1
			best = maxi(best, n)
	return best


## true 면 고.
static func choose_go(obs: Observation, level: int, rng: GameRng) -> bool:
	if level <= 1:
		return obs.score_mine >= 8 and rng.chance(wf("l1_go_rate"))
	var unseen := obs.unseen_cards()
	var mult := (1 << maxi(0, obs.go_mine - 2)) * (1 << (obs.shake_mine + obs.bomb_mine))
	var stop_now := obs.score_opp >= 5 \
		or _one_away_unseen(obs, "opp", unseen) > 0 \
		or _real_hand_count(obs) <= 2 \
		or mult >= 4
	if stop_now:
		return false
	if _one_away_unseen(obs, "mine", unseen) >= 2:
		return true
	if obs.score_opp <= 2 and _real_hand_count(obs) >= 4:
		return true
	if level == 2 or wf("l3_go_ev") <= 0.0:
		return false
	return _go_ev(obs, unseen, mult) > 0.0


## L3: 기대값 비교(대략적인 모델). 양수면 고가 이득.
static func _go_ev(obs: Observation, unseen: Array, mult: int) -> float:
	var turns := mini(_real_hand_count(obs), 3)
	var improving := 0
	for f in unseen:
		var after: int = Scoring.score_cards(obs.captured_mine + [f], obs.kookjin_mine, obs.config)["total"]
		if after > obs.score_mine:
			improving += 1
	var u := maxi(unseen.size(), 1)
	var p_turn := minf(0.9, float(improving) / float(u) * 2.0)
	var p_improve := 1.0 - pow(1.0 - p_turn, float(turns))
	var p_opp := clampf((float(obs.score_opp) + 0.7 * float(turns) - 3.0) / 7.0, 0.0, 0.95)
	var base_now := float(obs.score_mine + obs.go_mine)
	var ev_stop := base_now * float(mult)
	var go_mult := float(mult) * (2.0 if obs.go_mine + 1 >= 3 else 1.0)
	var win_points := (base_now + 1.0 + p_improve) * go_mult
	var loss_points := maxf(7.0, float(obs.score_opp) + 1.0) * (2.0 if obs.config.go_bak else 1.0)
	var ev_go := (1.0 - p_opp) * win_points - p_opp * loss_points
	return ev_go - ev_stop
