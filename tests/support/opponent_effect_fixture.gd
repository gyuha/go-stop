extends RefCounted
const B := preload("res://tests/support/deck_builder.gd")


static func go_state(count: int) -> GameState:
	var s := B.make([[40, 41, 42], [24, 20, 36]], [16], [14, 15, 18, 19, 22, 23],
		{"seat": 1, "captured": [[44, 2, 3, 6, 7, 10, 11], [0, 8, 28, 4, 12, 29]]})
	s.go_count[1] = count - 1
	s.pending = PendingDecision.make(PendingDecision.Kind.GO_STOP, 1)
	return s


## GO가 실제 L1 정책으로 선택되는 재현 가능한 RNG를 찾는다. 정책/액션을 대신하지 않는다.
static func go_npc(s: GameState) -> NpcController:
	var observation := RuleEngine.new().observe(s, 1)
	for seed_value in 128:
		var probe := NpcController.new(1, GameRng.new(seed_value))
		if probe.decide(observation, s.pending).kind == GameAction.Kind.GO:
			return NpcController.new(1, GameRng.new(seed_value))
	return null


static func stop_state() -> GameState:
	var s := go_state(1)
	s.hands[1] = B.cards([24])  # 실제 L2 정책은 손패가 2장 이하면 스톱한다.
	return s
