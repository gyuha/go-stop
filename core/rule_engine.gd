class_name RuleEngine
extends RefCounted
## 맞고 규칙 엔진. 순수 로직이며 Node/씬에 의존하지 않는다.
## docs/03-game-rules.md 2~3절, docs/04-architecture.md 3절.

const Z_HAND := GameEvent.Zone.HAND
const Z_FLOOR := GameEvent.Zone.FLOOR
const Z_STOCK := GameEvent.Zone.STOCK
const Z_CAPTURED := GameEvent.Zone.CAPTURED

static var _deck_cache: Array = []


static func _deck() -> Array:
	if _deck_cache.is_empty():
		_deck_cache = CardDB.load_all()
	return _deck_cache


# ---------------------------------------------------------------- 새 판

## 분배까지 마친 새 판을 만든다. 첫 결정은 선(dealer)의 손패 내기.
func new_game(seed_value: int, dealer: int = 0, config: RuleConfig = null, nagari_streak: int = 0) -> GameState:
	var s := GameState.new()
	s.config = config if config != null else RuleConfig.new()
	s.seed_value = seed_value
	s.dealer = dealer
	s.nagari_streak = nagari_streak
	var attempt := 0
	_deal(s, attempt)
	resolve_initial_bonus(s)
	# 바닥 보너스패를 치우고 더미에서 채운 뒤에도 같은 월 4장이 되면 재분배한다(채운 카드 때문에 4장이 되는 경우 포함).
	while floor_has_four(s) and s.config.floor_four_of_kind == "redeal" and attempt < 50:
		attempt += 1
		s.redeal_count = attempt
		_deal(s, attempt)
		resolve_initial_bonus(s)
	check_start_wins(s)
	return s


## attempt 0 은 최초 분배, 1 이상은 바닥 총통으로 인한 재분배(시드에서 파생해 결정론 유지).
func _deal(s: GameState, attempt: int) -> void:
	var label := "deal" if attempt == 0 else "deal%d" % attempt
	var order: Array = GameRng.new(s.seed_value).derive(label).shuffled(_deck())
	s.hands[0] = _sorted_hand(order.slice(0, 10))
	s.hands[1] = _sorted_hand(order.slice(10, 20))
	s.floor_cards = order.slice(20, 28)
	s.stock = order.slice(28, 50)
	s.captured = [[], []]
	s.turn_seat = s.dealer
	s.pending = PendingDecision.make(PendingDecision.Kind.PLAY, s.dealer)


## 바닥에 같은 월 4장이 있는가(총통).
static func floor_has_four(s: GameState) -> bool:
	var per := {}
	for c in s.floor_cards:
		if not c.is_bonus():
			per[c.month] = per.get(c.month, 0) + 1
	return per.values().any(func(n: int) -> bool: return n >= 4)


## 시작 직후 즉시 승리 판정: 손패 같은 월 4장은 그 좌석이 승리한다(선 여부와 무관).
## 바닥 4장은 'dealerWins' 옵션일 때만 선이 승리한다('redeal' 은 new_game 이 이미 처리).
func check_start_wins(s: GameState) -> Array:
	var events: Array = []
	for i in 2:
		var seat := (s.dealer + i) % 2
		var per := {}
		for c in s.hands[seat]:
			if not c.is_bonus():
				per[c.month] = per.get(c.month, 0) + 1
		if per.values().any(func(n: int) -> bool: return n >= 4):
			_win_now(s, seat, "chongtong", s.config.chong_tong_score, events)
			return events
	if floor_has_four(s) and s.config.floor_four_of_kind == "dealerWins":
		_win_now(s, s.dealer, "chongtong", s.config.chong_tong_score, events)
	return events


func _win_now(s: GameState, seat: int, reason: String, score: int, ev: Array) -> void:
	s.finished = true
	s.winner = seat
	s.end_reason = reason
	s.result = Settlement.fixed(seat, reason, score)
	s.pending = PendingDecision.make(PendingDecision.Kind.NONE, -1)
	var sp := GameEvent.Special.CHONG_TONG if reason == "chongtong" else GameEvent.Special.THREE_PPUK
	ev.append(GameEvent.special_event(seat, sp, [], score))
	ev.append(GameEvent.end_event(s.result))


static func _sorted_hand(cards: Array) -> Array:
	var out := cards.duplicate()
	out.sort_custom(func(a: Card, b: Card) -> bool:
		return a.month < b.month or (a.month == b.month and a.id < b.id))
	return out


## 바닥에 깔린 보너스 카드를 선(dealer)이 가져가고, 더미에서 바닥을 채운다.
## 채운 카드가 보너스면 반복한다. 발생한 이벤트를 돌려준다.
func resolve_initial_bonus(s: GameState) -> Array:
	var events: Array = []
	var guard := 0
	while guard < 10:
		guard += 1
		var bonus: Card = null
		for c in s.floor_cards:
			if c.is_bonus():
				bonus = c
				break
		if bonus == null:
			break
		s.floor_cards.erase(bonus)
		s.captured[s.dealer].append(bonus)
		events.append(GameEvent.move(s.dealer, bonus.id, Z_FLOOR, Z_CAPTURED))
		if not s.stock.is_empty():
			var refill: Card = s.stock.pop_back()
			s.floor_cards.append(refill)
			events.append(GameEvent.move(-1, refill.id, Z_STOCK, Z_FLOOR))
	return events


func pending_decision(state: GameState) -> PendingDecision:
	return state.pending


# ---------------------------------------------------------------- 적용

func apply(state: GameState, action: GameAction) -> ApplyResult:
	var res := ApplyResult.new()
	var err := _validate(state, action)
	if err != "":
		res.error = err
		return res
	state.action_log.append(action.to_dict())
	match action.kind:
		GameAction.Kind.PLAY_CARD:
			_do_play(state, action.card_id, res.events)
		GameAction.Kind.SELECT_FLOOR:
			_do_select(state, action.card_id, res.events)
		GameAction.Kind.CHOOSE_KOOKJIN:
			_do_kookjin(state, action.flag, res.events)
		GameAction.Kind.DECLARE_SHAKE:
			_do_shake(state, action.card_id, res.events)
		GameAction.Kind.PLAY_BOMB:
			_do_bomb(state, action.card_ids, res.events)
		GameAction.Kind.PLAY_BOMB_DUMMY:
			_play_dummy(state, res.events)
		GameAction.Kind.GO:
			_do_go(state, res.events)
		GameAction.Kind.STOP:
			_end_game(state, state.turn_seat, "stop", res.events, true)
	return res


func _validate(state: GameState, a: GameAction) -> String:
	if state.finished:
		return "game_finished"
	var p := state.pending
	if a.seat != p.seat:
		return "not_your_turn"
	match a.kind:
		GameAction.Kind.PLAY_CARD:
			if p.kind != PendingDecision.Kind.PLAY:
				return "wrong_decision"
			if _find_by_id(state.hands[a.seat], a.card_id) == null:
				return "card_not_in_hand"
		GameAction.Kind.SELECT_FLOOR:
			if p.kind != PendingDecision.Kind.SELECT_FLOOR:
				return "wrong_decision"
			if not p.options.has(a.card_id):
				return "not_an_option"
		GameAction.Kind.CHOOSE_KOOKJIN:
			if p.kind != PendingDecision.Kind.CHOOSE_KOOKJIN:
				return "wrong_decision"
		GameAction.Kind.DECLARE_SHAKE:
			if p.kind != PendingDecision.Kind.PLAY:
				return "wrong_decision"
			if not can_shake(state, a.seat, a.card_id):
				return "cannot_shake"
		GameAction.Kind.PLAY_BOMB:
			if p.kind != PendingDecision.Kind.PLAY:
				return "wrong_decision"
			if not can_bomb(state, a.seat, a.card_ids):
				return "cannot_bomb"
		GameAction.Kind.PLAY_BOMB_DUMMY:
			if p.kind != PendingDecision.Kind.PLAY:
				return "wrong_decision"
			if _first_dummy(state.hands[a.seat]) == null:
				return "no_bomb_dummy"
		GameAction.Kind.GO, GameAction.Kind.STOP:
			if p.kind != PendingDecision.Kind.GO_STOP:
				return "wrong_decision"
		_:
			return "unsupported_action"
	return ""


static func _find_by_id(cards: Array, id: int) -> Card:
	for c in cards:
		if c.id == id:
			return c
	return null


# ---------------------------------------------------------------- 손패 내기

func _do_play(s: GameState, card_id: int, ev: Array) -> void:
	var seat := s.turn_seat
	var card := _find_by_id(s.hands[seat], card_id)
	if card.is_bomb_dummy():
		_play_dummy(s, ev, card)
		return
	s.hands[seat].erase(card)
	var ctx := TurnContext.new()
	ctx.seat = seat
	ctx.played = card
	s.ctx = ctx

	if card.is_bonus():
		# 보너스: 바로 획득, 더미에서 손으로 한 장, 같은 턴 계속.
		s.captured[seat].append(card)
		ev.append(GameEvent.move(seat, card.id, Z_HAND, Z_CAPTURED))
		ev.append(GameEvent.special_event(seat, GameEvent.Special.BONUS, [card.id]))
		if not s.stock.is_empty():
			var drawn: Card = s.stock.pop_back()
			s.hands[seat].append(drawn)
			s.hands[seat] = _sorted_hand(s.hands[seat])
			ev.append(GameEvent.move(seat, drawn.id, Z_STOCK, Z_HAND))
		s.ctx = null
		if s.hands[seat].is_empty():
			_finish_turn(s, ev)
		else:
			s.pending = PendingDecision.make(PendingDecision.Kind.PLAY, seat)
		return

	var matches := _same_month_floor(s, card.month, null)
	s.floor_cards.append(card)
	ev.append(GameEvent.move(seat, card.id, Z_HAND, Z_FLOOR))
	match matches.size():
		0:
			pass
		1:
			ctx.reserved = [card, matches[0]]
		2:
			var auto := _auto_pick(matches)
			if auto != null:
				ctx.reserved = [card, auto]
			else:
				ctx.select_options = matches
				ctx.stage = "select_hand"
				_ask_select(s, matches, ev)
				return
		_:
			ctx.reserved = [card] + matches
			_eat_ppuk(s, card.month, matches, ev)
	_do_flip(s, ev)


## 바닥의 같은 월 카드(보너스 제외, exclude 제외).
static func _same_month_floor(s: GameState, month: int, exclude: Card) -> Array:
	var out: Array = []
	for c in s.floor_cards:
		if c.month == month and c != exclude and not c.is_bonus():
			out.append(c)
	return out


## 같은 월 두 장 중 자동으로 고를 수 있으면 그 카드, 사람이 골라야 하면 null.
## 종류가 같으면 쌍피를 우선하고 아니면 앞의 카드.
static func _auto_pick(two: Array) -> Card:
	if two[0].type != two[1].type:
		return null
	for c in two:
		if c.tag == Card.Tag.TWO_PEE:
			return c
	return two[0]


func _ask_select(s: GameState, options: Array, ev: Array) -> void:
	var ids: Array = options.map(func(c: Card) -> int: return c.id)
	s.pending = PendingDecision.make(PendingDecision.Kind.SELECT_FLOOR, s.turn_seat, ids)
	ev.append(GameEvent.decision(s.turn_seat, PendingDecision.Kind.SELECT_FLOOR, ids))


## 뻑 먹기(바닥 3장 + 같은 월). 자기 뻑이면 자뻑으로 피 한 장 더.
func _eat_ppuk(s: GameState, month: int, _cards: Array, ev: Array) -> void:
	var seat := s.turn_seat
	var ctx := s.ctx
	ctx.steal += 1
	if s.ppuk_months[seat].has(month):
		ctx.steal += 1
		ev.append(GameEvent.special_event(seat, GameEvent.Special.SELF_EAT_PPUK))
	else:
		ev.append(GameEvent.special_event(seat, GameEvent.Special.EAT_PPUK))


func _do_select(s: GameState, card_id: int, ev: Array) -> void:
	var ctx := s.ctx
	var chosen: Card = null
	for c in ctx.select_options:
		if c.id == card_id:
			chosen = c
	s.pending = PendingDecision.make(PendingDecision.Kind.NONE, s.turn_seat)
	if ctx.stage == "select_hand":
		ctx.reserved = [ctx.played, chosen]
		ctx.stage = ""
		_do_flip(s, ev)
	else:  # select_flip
		ctx.reserved.append_array([ctx.flipped, chosen])
		ctx.stage = ""
		_resolve_end(s, ev)


# ---------------------------------------------------------------- 더미 뒤집기

func _do_flip(s: GameState, ev: Array) -> void:
	var seat := s.turn_seat
	var ctx := s.ctx
	var flipped: Card = null
	if not s.stock.is_empty():
		flipped = s.stock.pop_back()
	# 보너스를 뒤집으면 바로 획득하고 한 장 더 뒤집는다.
	while flipped != null and flipped.is_bonus():
		s.captured[seat].append(flipped)
		ctx.captured_now.append(flipped)
		ev.append(GameEvent.flip(seat, flipped.id))
		ev.append(GameEvent.move(seat, flipped.id, Z_STOCK, Z_CAPTURED))
		ev.append(GameEvent.special_event(seat, GameEvent.Special.BONUS, [flipped.id]))
		flipped = s.stock.pop_back() if not s.stock.is_empty() else null
	if flipped == null:
		_resolve_end(s, ev)
		return

	s.floor_cards.append(flipped)
	ctx.flipped = flipped
	ev.append(GameEvent.flip(seat, flipped.id))
	ev.append(GameEvent.move(seat, flipped.id, Z_STOCK, Z_FLOOR))

	var same := _same_month_floor(s, flipped.month, flipped)
	var played_month := ctx.played.month if ctx.played != null else -1
	if flipped.month == played_month:
		match same.size():
			1:  # 쪽: 낸 카드가 바닥과 안 맞았는데 뒤집은 카드가 같은 월
				ctx.reserved = [flipped, same[0]]
				ctx.steal += 1
				ev.append(GameEvent.special_event(seat, GameEvent.Special.JJOK, [flipped.id]))
			2:  # 뻑: 바닥 1장과 맞춘 뒤 같은 월이 또 나옴
				_make_ppuk(s, flipped.month, ev)
			3:  # 따닥: 바닥 2장 + 낸 카드 + 뒤집은 카드
				ctx.reserved = same + [flipped]
				ctx.steal += 1
				ev.append(GameEvent.special_event(seat, GameEvent.Special.DDADAK, [flipped.id]))
	else:
		match same.size():
			0:
				pass
			1:
				ctx.reserved.append_array([flipped, same[0]])
			2:
				var auto := _auto_pick(same)
				if auto != null:
					ctx.reserved.append_array([flipped, auto])
				else:
					ctx.select_options = same
					ctx.stage = "select_flip"
					_ask_select(s, same, ev)
					return
			3:
				ctx.reserved.append_array(same)
				ctx.reserved.append(flipped)
				_eat_ppuk(s, flipped.month, same, ev)
	_resolve_end(s, ev)


## 뻑: 이번 턴 획득 없음. 기록은 남긴다. 첫뻑·삼뻑 처리는 특수 수 계획에서 확장한다.
func _make_ppuk(s: GameState, month: int, ev: Array) -> void:
	var seat := s.turn_seat
	var ctx := s.ctx
	ctx.took = false
	ctx.reserved = []
	s.ppuk_months[seat].append(month)
	s.ppuk_count[seat] += 1
	ev.append(GameEvent.special_event(seat, GameEvent.Special.PPUK))
	# 첫뻑: 자신의 첫 턴에 뻑이면 상대가 즉시 first_ppuk_pay_score 점을 지불한다(docs/03 3.3절, 옛 서버 동작).
	if s.turns_taken[seat] == 0:
		ev.append(GameEvent.special_event(seat, GameEvent.Special.FIRST_PPUK, [], s.config.first_ppuk_pay_score))
		s.side_payments.append({
			"from": 1 - seat, "to": seat,
			"score": s.config.first_ppuk_pay_score, "reason": "first_ppuk"})
	# 삼뻑: 한 판에 세 번 뻑하면 즉시 승리.
	if s.config.three_ppuk_wins and s.ppuk_count[seat] >= 3:
		_win_now(s, seat, "three_ppuk", s.config.three_ppuk_score, ev)


# ---------------------------------------------------------------- 턴 마무리

func _resolve_end(s: GameState, ev: Array) -> void:
	if s.finished:
		s.ctx = null
		return
	var seat := s.turn_seat
	var ctx := s.ctx
	if ctx.took:
		var seen := {}
		for c in ctx.reserved:
			if seen.has(c.id):
				continue
			seen[c.id] = true
			if s.floor_cards.has(c):
				s.floor_cards.erase(c)
				s.captured[seat].append(c)
				ctx.captured_now.append(c)
				ev.append(GameEvent.move(seat, c.id, Z_FLOOR, Z_CAPTURED))
		# 싹쓸이: 바닥이 비었고 더미가 남아 있을 때(마지막 턴 제외).
		if s.floor_cards.is_empty() and not s.stock.is_empty() and not ctx.captured_now.is_empty():
			ctx.steal += 1
			ev.append(GameEvent.special_event(seat, GameEvent.Special.CLEAN))
		_steal_pee(s, seat, ctx.steal, ev)
		for c in ctx.captured_now:
			if c.tag == Card.Tag.KOOKJIN and s.kookjin_choice[seat] == -1:
				ctx.stage = "kookjin"
				s.pending = PendingDecision.make(PendingDecision.Kind.CHOOSE_KOOKJIN, seat)
				ev.append(GameEvent.decision(seat, PendingDecision.Kind.CHOOSE_KOOKJIN, [c.id]))
				return
	_finish_turn(s, ev)


## 상대 획득패의 피를 n장 가져온다. 일반 피 → 쌍피 → 국진(쌍피로 쓴 것) → 보너스 순(태그 오름차순).
## 상대가 쌍피로 쓴 국진은 쌍피와 같으니 가져올 수 있고, 가져오면 쌍피 선택도 함께 넘어온다.
func _steal_pee(s: GameState, seat: int, n: int, ev: Array) -> void:
	if n <= 0:
		return
	var opp := 1 - seat
	var pees: Array = s.captured[opp].filter(func(c: Card) -> bool:
		return c.type == Card.Type.PEE or (c.tag == Card.Tag.KOOKJIN and s.kookjin_choice[opp] == 1))
	pees.sort_custom(func(a: Card, b: Card) -> bool:
		return a.tag < b.tag or (a.tag == b.tag and a.id < b.id))
	var taken: Array = []
	for i in mini(n, pees.size()):
		var c: Card = pees[i]
		s.captured[opp].erase(c)
		s.captured[seat].append(c)
		taken.append(c.id)
		if c.tag == Card.Tag.KOOKJIN:
			s.kookjin_choice[seat] = 1
			s.kookjin_choice[opp] = -1
	if not taken.is_empty():
		ev.append(GameEvent.steal_pee(seat, taken))


func _do_kookjin(s: GameState, as_pee: bool, ev: Array) -> void:
	var seat := s.turn_seat
	s.kookjin_choice[seat] = 1 if as_pee else 0
	ev.append(GameEvent.special_event(seat, GameEvent.Special.KOOKJIN, [], 1 if as_pee else 0))
	s.pending = PendingDecision.make(PendingDecision.Kind.NONE, seat)
	_finish_turn(s, ev)


## 턴 하나가 끝났다. 점수·고/스톱 판정은 정산 계획에서 이 지점에 끼워 넣는다.
func _finish_turn(s: GameState, ev: Array) -> void:
	var seat := s.turn_seat
	s.turns_taken[seat] += 1
	s.turn_count += 1
	s.ctx = null
	var mine := Scoring.score(s, seat)
	var theirs := Scoring.score(s, 1 - seat)
	ev.append(GameEvent.score_event(seat, mine["total"], mine["items"]))
	ev.append(GameEvent.score_event(1 - seat, theirs["total"], theirs["items"]))
	# 7점 이상이고 직전 고 시점의 점수보다 높을 때만 고/스톱을 묻는다.
	if mine["total"] >= s.config.win_score and mine["total"] > s.last_go_score[seat]:
		if s.hands[seat].is_empty():  # 마지막 턴이면 자동 스톱
			_end_game(s, seat, "stop", ev)
			return
		s.pending = PendingDecision.make(PendingDecision.Kind.GO_STOP, seat, [mine["total"]])
		ev.append(GameEvent.decision(seat, PendingDecision.Kind.GO_STOP, [mine["total"]]))
		return
	_advance_turn(s, ev)


func _do_go(s: GameState, ev: Array) -> void:
	var seat := s.turn_seat
	var sc := Scoring.score(s, seat)
	s.go_count[seat] += 1
	s.last_go_score[seat] = sc["total"]
	ev.append(GameEvent.go_event(seat, s.go_count[seat], sc["total"]))
	_advance_turn(s, ev)


func _advance_turn(s: GameState, ev: Array) -> void:
	var next := 1 - s.turn_seat
	if s.hands[next].is_empty():
		_end_exhausted(s, ev)
		return
	s.turn_seat = next
	s.pending = PendingDecision.make(PendingDecision.Kind.PLAY, next)


## 스톱(또는 마지막 턴 자동 스톱, 고를 부른 쪽의 소진 승리)으로 판을 끝낸다.
func _end_game(s: GameState, winner: int, kind: String, ev: Array, declared_stop: bool = false) -> void:
	s.finished = true
	s.winner = winner
	s.end_reason = kind
	s.result = Settlement.points(s, winner, kind)
	s.pending = PendingDecision.make(PendingDecision.Kind.NONE, -1)
	var end := GameEvent.end_event(s.result)
	if declared_stop:
		end.data["declared_stop"] = true  # 화면 연출용 출처. 정산 결과·저장 상태에는 넣지 않는다.
	ev.append(end)


## 양쪽 손패가 모두 떨어졌다. 고를 부르고 7점 이상을 유지한 쪽이 있으면 그쪽이 이기고,
## 없으면 나가리. 양쪽 다 그런 경우 점수가 높은 쪽, 같으면 나가리.
func _end_exhausted(s: GameState, ev: Array) -> void:
	var cands: Array = []
	for seat in 2:
		var total: int = Scoring.score(s, seat)["total"]
		if s.go_count[seat] > 0 and total >= s.config.win_score:
			cands.append({"seat": seat, "score": total})
	if cands.size() == 1 or (cands.size() == 2 and cands[0]["score"] != cands[1]["score"]):
		cands.sort_custom(func(a, b) -> bool: return a["score"] > b["score"])
		_end_game(s, cands[0]["seat"], "go_exhausted", ev)
		return
	s.finished = true
	s.winner = -1
	s.end_reason = "nagari"
	s.result = {"type": "nagari", "winner": -1, "score": 0, "points": 0, "multipliers": {}}
	s.pending = PendingDecision.make(PendingDecision.Kind.NONE, -1)
	ev.append(GameEvent.end_event(s.result))


## 다음 판의 선과 연속 나가리 수. 승자가 선, 나가리면 선 유지.
func next_game_params(s: GameState) -> Dictionary:
	if s.end_reason == "nagari":
		return {"dealer": s.dealer, "nagari_streak": s.nagari_streak + 1}
	return {"dealer": s.winner if s.winner >= 0 else s.dealer, "nagari_streak": 0}


## 첫 판의 선 정하기: 광 카드 5장을 섞어 뒤집어 놓는다(좌석 0·1이 한 장씩 고른다).
static func first_pick_deck(seed_value: int) -> Array:
	var kwangs: Array = _deck().filter(func(c: Card) -> bool: return c.type == Card.Type.KWANG)
	return GameRng.new(seed_value).derive("first").shuffled(kwangs)


## 월이 낮은 쪽이 선. card_a 는 좌석 0, card_b 는 좌석 1 이 고른 카드(월 비교, 객체 비교 아님).
static func dealer_for(card_a: Card, card_b: Card) -> int:
	return 0 if card_a.month < card_b.month else 1


# ---------------------------------------------------------------- 흔들기·폭탄

## 흔들기: 손패 같은 월 3장 이상을 갖고 있고 바닥에 그 월이 없을 때, 그 월의 카드 한 장을 내며 선언한다.
func can_shake(s: GameState, seat: int, card_id: int) -> bool:
	var card := _find_by_id(s.hands[seat], card_id)
	if card == null or card.is_bonus() or card.is_bomb_dummy():
		return false
	if _count_month(s.hands[seat], card.month) < 3:
		return false
	return _same_month_floor(s, card.month, null).is_empty()


## 폭탄: 손패 같은 월 3장 + 바닥에 그 월 1장.
func can_bomb(s: GameState, seat: int, card_ids: Array) -> bool:
	if card_ids.size() != 3:
		return false
	var month := -1
	var seen := {}
	for id in card_ids:
		var c := _find_by_id(s.hands[seat], id)
		if c == null or c.is_bonus() or c.is_bomb_dummy() or seen.has(id):
			return false
		seen[id] = true
		if month == -1:
			month = c.month
		elif c.month != month:
			return false
	return _same_month_floor(s, month, null).size() == 1


static func _count_month(cards: Array, month: int) -> int:
	var n := 0
	for c in cards:
		if c.month == month and not c.is_bonus() and not c.is_bomb_dummy():
			n += 1
	return n


static func _first_dummy(cards: Array) -> Card:
	for c in cards:
		if c.is_bomb_dummy():
			return c
	return null


func _do_shake(s: GameState, card_id: int, ev: Array) -> void:
	var seat := s.turn_seat
	var card := _find_by_id(s.hands[seat], card_id)
	var same_ids: Array = s.hands[seat].filter(func(c: Card) -> bool: return c.month == card.month) \
		.map(func(c: Card) -> int: return c.id)
	s.shake_count[seat] += 1
	ev.append(GameEvent.special_event(seat, GameEvent.Special.SHAKE, same_ids))
	_do_play(s, card_id, ev)


func _do_bomb(s: GameState, card_ids: Array, ev: Array) -> void:
	var seat := s.turn_seat
	var played: Array = []
	for id in card_ids:
		played.append(_find_by_id(s.hands[seat], id))
	var month: int = played[0].month
	var match_card: Card = _same_month_floor(s, month, null)[0]
	for c in played:
		s.hands[seat].erase(c)
		s.floor_cards.append(c)
		ev.append(GameEvent.move(seat, c.id, Z_HAND, Z_FLOOR))
	var ctx := TurnContext.new()
	ctx.seat = seat
	ctx.played = played[0]
	ctx.reserved = played + [match_card]
	ctx.steal = 1
	s.ctx = ctx
	s.bomb_count[seat] += 1
	ev.append(GameEvent.special_event(seat, GameEvent.Special.BOMB, card_ids))
	# 손패 3장을 한 번에 냈으므로, 턴 수를 맞추기 위해 폭탄 더미 카드 2장을 받는다.
	var base: int = (s.bomb_count[seat] - 1) * 2 + (0 if seat == 0 else 1000)
	for i in 2:
		var dummy := Card.make_bomb_dummy(base + i)
		s.hands[seat].append(dummy)
		ev.append(GameEvent.move(seat, dummy.id, Z_STOCK, Z_HAND))
	s.hands[seat] = _sorted_hand(s.hands[seat])
	_do_flip(s, ev)


## 폭탄 더미 카드를 낸다: 손패 없이 더미 뒤집기만 한다.
func _play_dummy(s: GameState, ev: Array, dummy: Card = null) -> void:
	var seat := s.turn_seat
	if dummy == null:
		dummy = _first_dummy(s.hands[seat])
	s.hands[seat].erase(dummy)
	var ctx := TurnContext.new()
	ctx.seat = seat
	s.ctx = ctx
	ev.append(GameEvent.move(seat, dummy.id, Z_HAND, Z_FLOOR))
	_do_flip(s, ev)


# ---------------------------------------------------------------- 관찰·합법 수

func observe(s: GameState, seat: int) -> Observation:
	var o := Observation.new()
	var opp := 1 - seat
	o.seat = seat
	o.turn_seat = s.turn_seat
	o.pending_kind = s.pending.kind
	o.pending_seat = s.pending.seat
	o.pending_options = s.pending.options.duplicate()
	o.hand = s.hands[seat].duplicate()
	o.floor_cards = s.floor_cards.duplicate()
	o.captured_mine = s.captured[seat].duplicate()
	o.captured_opp = s.captured[opp].duplicate()
	o.stock_count = s.stock.size()
	for c in s.hands[opp]:
		if c.is_bomb_dummy():
			o.opp_dummy_count += 1
		else:
			o.opp_hand_count += 1
	o.score_mine = Scoring.score(s, seat)["total"]
	o.score_opp = Scoring.score(s, opp)["total"]
	o.go_mine = s.go_count[seat]
	o.go_opp = s.go_count[opp]
	o.last_go_mine = s.last_go_score[seat]
	o.last_go_opp = s.last_go_score[opp]
	o.shake_mine = s.shake_count[seat]
	o.shake_opp = s.shake_count[opp]
	o.bomb_mine = s.bomb_count[seat]
	o.bomb_opp = s.bomb_count[opp]
	o.ppuk_months_mine = s.ppuk_months[seat].duplicate()
	o.ppuk_months_opp = s.ppuk_months[opp].duplicate()
	o.kookjin_mine = s.kookjin_choice[seat]
	o.kookjin_opp = s.kookjin_choice[opp]
	o.turns_taken_mine = s.turns_taken[seat]
	o.turns_taken_opp = s.turns_taken[opp]
	o.nagari_streak = s.nagari_streak
	o.config = s.config
	return o


## 지금 결정해야 하는 좌석이 둘 수 있는 모든 합법 액션. 판이 끝났으면 빈 배열.
## 합법 수 생성은 Observation 에 있다(AI 가 상태 없이 같은 목록을 얻도록).
func legal_actions(s: GameState) -> Array:
	if s.finished or s.pending.kind == PendingDecision.Kind.NONE:
		return []
	return observe(s, s.pending.seat).legal_actions()
