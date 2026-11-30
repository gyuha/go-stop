class_name NpcController
extends PlayerController
## NPC. Observation 과 자기 시드 RNG 만 쓴다(docs/05-npc-ai.md).
## level: 1 하수(실수 섞인 무작위) · 2 중수(휴리스틱) · 3 고수(미공개 카드 기대값).

var level: int = 1
var rng: GameRng


func _init(level_value: int = 1, rng_value: GameRng = null) -> void:
	level = level_value
	rng = rng_value if rng_value != null else GameRng.new(0)


## 방 레벨(1~7) → AI 레벨. 신(7)은 L4 가 생기기 전까지 L3.
static func level_for_room(room_level: int) -> int:
	if room_level <= 2:
		return 1
	if room_level <= 4:
		return 2
	return 3


func decide(observation: Observation, pending: PendingDecision) -> GameAction:
	var legal := observation.legal_actions()
	if legal.is_empty():
		return null
	match pending.kind:
		PendingDecision.Kind.PLAY:
			return _play(observation, legal)
		PendingDecision.Kind.SELECT_FLOOR:
			if level <= 1:
				return rng.pick(legal)
			var ctx := Heuristic.make_ctx(observation, level)
			return GameAction.select_floor(observation.seat, Heuristic.choose_floor(pending.options, ctx))
		PendingDecision.Kind.CHOOSE_KOOKJIN:
			if level <= 1:
				return rng.pick(legal)
			return GameAction.choose_kookjin(observation.seat, Heuristic.choose_kookjin_as_pee(observation))
		PendingDecision.Kind.GO_STOP:
			if Heuristic.choose_go(observation, level, rng):
				return GameAction.go(observation.seat)
			return GameAction.stop(observation.seat)
	return legal[0]


func _play(obs: Observation, legal: Array) -> GameAction:
	if level <= 1:
		return _play_l1(obs, legal)
	var ctx := Heuristic.make_ctx(obs, level)
	var best: Array = []
	var best_v := -INF
	for a in legal:
		var v := Heuristic.action_value(a, ctx)
		if v > best_v + 0.000001:
			best_v = v
			best = [a]
		elif absf(v - best_v) <= 0.000001:
			best.append(a)
	return rng.pick(best)


func _play_l1(obs: Observation, legal: Array) -> GameAction:
	var plain: Array = legal.filter(func(a: GameAction) -> bool:
		return a.kind == GameAction.Kind.PLAY_CARD or a.kind == GameAction.Kind.PLAY_BOMB_DUMMY)
	if plain.is_empty():
		return rng.pick(legal)
	if rng.chance(Heuristic.wf("l1_mistake_rate")):
		return rng.pick(plain)
	var floor_months := {}
	for c in obs.floor_cards:
		floor_months[c.month] = true
	var matching: Array = []
	for a in plain:
		if a.kind != GameAction.Kind.PLAY_CARD:
			continue
		for c in obs.hand:
			if c.id == a.card_id and (c.is_bonus() or floor_months.has(c.month)):
				matching.append(a)
	return rng.pick(matching if not matching.is_empty() else plain)
