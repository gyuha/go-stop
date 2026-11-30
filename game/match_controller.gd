class_name MatchController
extends Node
## 한 판의 턴 루프(docs/04-architecture.md 3.3절). 규칙은 모르고 엔진·컨트롤러·프레젠터를 잇기만 한다.

signal applied(state: GameState)
signal played(state: GameState)  # 연출 재생까지 끝난 뒤
signal rejected(error: String)
signal finished(result: Dictionary)
signal thinking(seat: int)

var engine := RuleEngine.new()
var state: GameState
var controllers: Array = [null, null]
var presenter: Presenter
var save_hook: Callable  # 액션을 적용할 때마다 (state) 로 호출 — 이어하기 저장용
var speed: float = 1.0

var _think_rng := RandomNumberGenerator.new()


func start(s: GameState, ctrls: Array, p: Presenter) -> void:
	state = s
	controllers = ctrls
	presenter = p
	_think_rng.randomize()


## 판이 끝날 때까지 돈다. 코루틴이므로 호출자가 await 하거나 그냥 시작해 둔다.
func run() -> void:
	var guard := 0
	while not state.finished and guard < 400:
		guard += 1
		var p := state.pending
		var ctrl: PlayerController = controllers[p.seat]
		if not ctrl.is_human():
			thinking.emit(p.seat)
			await _think()
		var action: GameAction = await ctrl.decide(engine.observe(state, p.seat), p)
		if action == null:
			break
		var res := engine.apply(state, action)
		if not res.ok():
			rejected.emit(res.error)  # 사람의 잘못된 입력은 다시 묻는다
			continue
		if save_hook.is_valid():
			save_hook.call(state)
		applied.emit(state)
		await presenter.play(res.events)
		played.emit(state)
	if state.finished:
		finished.emit(state.result)


func _think() -> void:
	if speed <= 0.0 or not is_inside_tree():
		return
	await get_tree().create_timer(_think_rng.randf_range(0.4, 1.2) * speed).timeout
