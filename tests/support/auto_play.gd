extends RefCounted
## 가장 단순한 자동 진행: 첫 카드 내기 / 첫 후보 선택 / 국진은 쌍피 / 고는 하지 않음(스톱).

static func next_action(engine: RuleEngine, state: GameState) -> GameAction:
	var p := engine.pending_decision(state)
	match p.kind:
		PendingDecision.Kind.PLAY:
			return GameAction.play_card(p.seat, state.hands[p.seat][0].id)
		PendingDecision.Kind.SELECT_FLOOR:
			return GameAction.select_floor(p.seat, p.options[0])
		PendingDecision.Kind.CHOOSE_KOOKJIN:
			return GameAction.choose_kookjin(p.seat, true)
		PendingDecision.Kind.GO_STOP:
			return GameAction.stop(p.seat)
	return null


## 끝날 때까지(또는 max_actions) 진행하고 쓴 액션 수를 돌려준다.
static func run(engine: RuleEngine, state: GameState, max_actions: int = 200) -> int:
	var n := 0
	while not state.finished and n < max_actions:
		var a := next_action(engine, state)
		if a == null:
			break
		var r := engine.apply(state, a)
		if not r.ok():
			push_error("auto_play: %s" % r.error)
			break
		n += 1
	return n
