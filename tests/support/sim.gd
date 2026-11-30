extends RefCounted
## 헤드리스 시뮬레이터. 한 판을 정책으로 끝까지 두며 불변식을 검사한다.

const Inv := preload("res://tests/support/invariants.gd")
const AutoPlay := preload("res://tests/support/auto_play.gd")


## 정책 이름 → Callable(engine, state) -> GameAction.
static func make_policy(name: String, rng: GameRng) -> Callable:
	match name:
		"random":
			return func(engine: RuleEngine, s: GameState) -> GameAction:
				var legal := engine.legal_actions(s)
				return legal[rng.range_int(0, legal.size() - 1)]
		"naive":
			return func(engine: RuleEngine, s: GameState) -> GameAction:
				return AutoPlay.next_action(engine, s)
	if name.begins_with("npc:"):
		var spec := name.trim_prefix("npc:")
		var levels: Array = [1, 3] if spec == "mixed" else [int(spec.trim_prefix("L")), int(spec.trim_prefix("L"))]
		var ctrls: Array = [
			NpcController.new(levels[0], rng.derive("npc0")),
			NpcController.new(levels[1], rng.derive("npc1")),
		]
		return func(engine: RuleEngine, s: GameState) -> GameAction:
			var seat := s.pending.seat
			return ctrls[seat].decide(engine.observe(s, seat), s.pending)
	return Callable()


## 한 판을 두고 보고서를 돌려준다: {finished, actions, violations:[{inv, msg}], end_reason}
static func run_game(engine: RuleEngine, seed_value: int, dealer: int, policy: Callable, max_actions: int = 100) -> Dictionary:
	var s := engine.new_game(seed_value, dealer)
	var violations: Array = []
	var n := 0
	var checkpoint := 3 + (seed_value % 11)  # 판마다 이어하기 검사 지점이 다르다
	var recent: Array = []
	while not s.finished and n < max_actions:
		_check(violations, "legal_actions_exist", Inv.inv_legal_actions_exist(engine, s))
		var act: GameAction = policy.call(engine, s)
		var r := engine.apply(s, act)
		if not r.ok():
			violations.append({"inv": "apply_ok", "msg": "정책이 낸 합법 수가 거부됨: %s" % r.error})
			break
		recent.append(act.to_dict())
		if recent.size() > 10:
			recent.pop_front()
		n += 1
		_check(violations, "card_conservation", Inv.inv_card_conservation(s))
		if n % 5 == 0:
			_check(violations, "info_hiding", Inv.inv_info_hiding(engine, s))
		if n == checkpoint and not s.finished:
			_check(violations, "resume", Inv.inv_resume(engine, s, policy))
		if not violations.is_empty():
			break
	_check(violations, "progress", Inv.inv_progress(s, n))
	if s.finished:
		_check(violations, "determinism", Inv.inv_determinism(engine, s))
		_check(violations, "money_conservation", Inv.inv_money_conservation(s))
	return {
		"finished": s.finished, "actions": n, "violations": violations,
		"end_reason": s.end_reason, "recent": recent, "seed": seed_value, "state": s,
	}


static func _check(violations: Array, name: String, msg: String) -> void:
	if msg != "":
		violations.append({"inv": name, "msg": msg})
