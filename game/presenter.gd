class_name Presenter
extends Node
## 엔진의 GameEvent 목록을 순서대로 재생한다(docs/04-architecture.md 3.3절).
## speed 0 이면 기다림·애니메이션 없이 즉시 반영한다(테스트·건너뛰기).

signal banner(text: String, texture_path: String)
signal go_announced(count: int, seat: int)
signal stop_announced(seat: int)
signal combo_announced(key: String, seat: int)
signal effects_skipped
signal sfx(sound_name: String)
signal side_payment(seat: int, score: int)  # 첫뻑처럼 판 도중 바로 받는 점수(받는 쪽 seat)
signal score_changed(seat: int, total: int, items: Dictionary)
signal event_started(index: int, event: GameEvent)

const SPECIAL_TEXT := {
	GameEvent.Special.JJOK: "쪽", GameEvent.Special.PPUK: "뻑", GameEvent.Special.FIRST_PPUK: "첫뻑",
	GameEvent.Special.DDADAK: "따닥", GameEvent.Special.EAT_PPUK: "뻑 먹기", GameEvent.Special.SELF_EAT_PPUK: "자뻑",
	GameEvent.Special.BOMB: "폭탄", GameEvent.Special.SHAKE: "흔들기", GameEvent.Special.CLEAN: "싹쓸이",
	GameEvent.Special.CHONG_TONG: "총통", GameEvent.Special.THREE_PPUK: "삼뻑", GameEvent.Special.KOOKJIN: "국진",
	GameEvent.Special.BONUS: "보너스",
}
const SPECIAL_BANNER := {
	GameEvent.Special.JJOK: "jjok", GameEvent.Special.PPUK: "bbuk", GameEvent.Special.FIRST_PPUK: "first_bbuk",
	GameEvent.Special.DDADAK: "ddadak", GameEvent.Special.SELF_EAT_PPUK: "jabbuk", GameEvent.Special.CLEAN: "ssakss",
	GameEvent.Special.CHONG_TONG: "chongtong", GameEvent.Special.THREE_PPUK: "third_bbuk",
}
const SPECIAL_SFX := {
	GameEvent.Special.BOMB: "snd_eff_bomb", GameEvent.Special.SHAKE: "snd_eff_shake",
	GameEvent.Special.JJOK: "snd_eff_kiss", GameEvent.Special.DDADAK: "snd_eff_kiss",
	GameEvent.Special.CLEAN: "snd_eff_kiss",
	# FIRST_PPUK 는 PPUK 바로 뒤에 같은 수에서 나오므로(rule_engine._make_ppuk) 같은 소리가 겹치지 않게 뺀다.
	GameEvent.Special.PPUK: "snd_eff_ppuk",
	GameEvent.Special.EAT_PPUK: "snd_eff_eat_ppuk", GameEvent.Special.SELF_EAT_PPUK: "snd_eff_eat_ppuk",
	GameEvent.Special.CHONG_TONG: "snd_eff_chongtong", GameEvent.Special.THREE_PPUK: "snd_eff_chongtong",
	GameEvent.Special.BONUS: "snd_eff_bonus", GameEvent.Special.KOOKJIN: "snd_eff_bonus",
}

var board: BoardView
var my_seat: int = 0
var speed: float = 1.0
## 화면이 재생 중인 앞선 조합/GO/STOP 음원의 남은 시간을 알려 준다.
var foreground_sound_delay: Callable

## 바닥을 흔드는 족보: 이 항목이 새로 생기거나 늘어나면 점수 이벤트에서 흔든다(나·상대 모두).
const SHAKE_ITEMS := ["kwang", "godori", "hong", "cheong", "cho"]
## 이벤트(SPECIAL)가 일어났을 때의 흔들림 세기. 이벤트를 만든 카드가 바닥에 닿는 순간에 맞춰 흔든다.
const SPECIAL_SHAKE := {
	GameEvent.Special.JJOK: BoardView.STEAL_SHAKE, GameEvent.Special.DDADAK: BoardView.STEAL_SHAKE,
	GameEvent.Special.EAT_PPUK: BoardView.STEAL_SHAKE, GameEvent.Special.SELF_EAT_PPUK: BoardView.STEAL_SHAKE,
	GameEvent.Special.CLEAN: BoardView.STEAL_SHAKE, GameEvent.Special.BOMB: BoardView.BOMB_SHAKE,
	GameEvent.Special.PPUK: BoardView.PPUK_SHAKE,
}

var _skip := false
var _items: Array = [{}, {}]  # 좌석별 직전 점수 항목(새로 완성됐는지 가리려고)
var _go: Array = [0, 0]  # 좌석별 고 횟수
var _end_presented := false
var _combos: Array = [{}, {}]
var _presentation_generation := 0
var _combo_generation := 0


## 시작 상태의 족보·고 횟수를 기억한다(이어하기에서 이미 있던 족보로 흔들지 않게).
func prime(s: GameState) -> void:
	_presentation_generation += 1
	cancel_combos()
	_end_presented = s.finished
	for seat in 2:
		_items[seat] = Scoring.score(s, seat)["items"]
		_go[seat] = s.go_count[seat]
		_combos[seat] = {}
		for key in ComboCatalog.completed(s.captured[seat], s.kookjin_choice[seat] == 1):
			_combos[seat][key] = true


func play(events: Array) -> void:
	_skip = false
	board.speed = speed  # 목록 사이(상대가 생각하는 동안)에 탭해서 0 이 된 속도를 되돌린다. 그대로면 이번 목록의 고·스톱 연출과 소리가 화면에서 사라진다
	var generation := _presentation_generation
	var shake := _plan_shake(events)
	for i in events.size():
		if generation != _presentation_generation:
			return  # 새 판을 준비한 뒤 이전 목록의 남은 이벤트를 적용하지 않는다.
		var e: GameEvent = events[i]
		event_started.emit(i, e)
		if generation != _presentation_generation:
			return
		await _handle(e, float(shake.get(i, 0.0)))
	if generation == _presentation_generation:
		board.speed = speed


## 이번 수(이벤트 목록)에서 바닥을 흔들 곳을 미리 정한다: {이벤트 번호: 세기}. 조건이 여럿 걸려도 가장 센 하나만(동률이면 먼저
## 일어난 것) 그 조건이 일어난 시점에 한 번 흔든다. 이벤트(쪽·폭탄·뻑 등)는 그것을 만든 카드가 바닥에 닿는 이벤트에 붙인다.
func _plan_shake(events: Array) -> Dictionary:
	var best := 0.0
	var at := -1
	var items: Array = [_items[0], _items[1]]
	var go: Array = [int(_go[0]), int(_go[1])]  # 이번 수 안에서 고를 부르면 바로 이어서 반영
	for i in events.size():
		var e: GameEvent = events[i]
		var strength := 0.0
		var where := i
		match e.kind:
			GameEvent.Kind.MOVE:
				# 고 상태에서 고를 부른 사람이 손패를 칠 때(좌석 무관)
				if e.to_zone == GameEvent.Zone.FLOOR and e.from_zone == GameEvent.Zone.HAND and go[e.seat] > 0:
					strength = BoardView.go_shake(go[e.seat])
			GameEvent.Kind.GO:
				go[e.seat] = e.value
			GameEvent.Kind.SPECIAL:
				strength = float(SPECIAL_SHAKE.get(e.special, 0.0))
				where = _last_landing(events, i)
			GameEvent.Kind.SCORE:
				if _combo_gain(items[e.seat], e.data):
					strength = BoardView.COMBO_SHAKE
				items[e.seat] = e.data
			GameEvent.Kind.END:
				strength = BoardView.END_SHAKE
		if strength > best:
			best = strength
			at = where
	return {at: best} if at >= 0 else {}


## i 번 이벤트보다 앞에서 가장 최근에 바닥에 닿은 카드의 이벤트 번호(없으면 i).
func _last_landing(events: Array, i: int) -> int:
	for j in range(i - 1, -1, -1):
		var e: GameEvent = events[j]
		if e.kind == GameEvent.Kind.MOVE and e.to_zone == GameEvent.Zone.FLOOR:
			return j
	return i


## 지금 재생 중인 연출을 건너뛴다(이번 목록이 끝날 때까지 즉시 모드).
func skip() -> void:
	_skip = true
	board.speed = 0.0
	board.finish_animations()
	effects_skipped.emit()


func _wait(sec: float) -> void:
	if speed <= 0.0 or _skip or not is_inside_tree():
		return
	await get_tree().create_timer(sec * speed).timeout


func cancel_combos() -> void:
	_combo_generation += 1


## 짧은 조합 큐는 건너뛰기·새 판·화면 제거 시 즉시 깨어난다.
func _wait_combo(sec: float, scaled: bool, generation: int) -> void:
	if speed <= 0.0 or _skip or not is_inside_tree() or generation != _combo_generation or sec <= 0.0:
		return
	var tree := get_tree()
	var timer := tree.create_timer(sec * speed if scaled else sec)
	while timer.time_left > 0.0 and is_inside_tree() and not _skip and speed > 0.0 and generation == _combo_generation:
		await tree.process_frame


func _wait_foreground(include_go_stop: bool, generation: int) -> void:
	# 재생 위치는 오디오 믹서의 갱신 시점에 따라 늦게 보일 수 있다.
	# 남은 시간 한 번의 추정으로 시작하지 않고 실제 playing 종료까지 다시 확인한다.
	while foreground_sound_delay.is_valid() and speed > 0.0 and not _skip and is_inside_tree() and generation == _combo_generation:
		var remaining := float(foreground_sound_delay.call(include_go_stop))
		if remaining <= 0.0:
			return
		await _wait_combo(minf(remaining, 0.1), false, generation)


func _announce_combos(seat: int) -> void:
	var fresh: Array[String] = []
	for key in ComboCatalog.completed(board.captured_cards(seat), board.kookjin_pee[seat]):
		if not _combos[seat].has(key):
			fresh.append(key)
			_combos[seat][key] = true  # 기다리기 전에 모두 기억한다(취소·중복 SCORE 재생 방지).
	if _end_presented:
		return
	var generation := _combo_generation
	for key in fresh:
		await _wait_foreground(true, generation)
		if generation != _combo_generation or _skip:
			return
		combo_announced.emit(key, seat)
		sfx.emit(ComboCatalog.sound(key))
		await _wait_combo(ComboEffect.DURATION, true, generation)


## shake 가 0 보다 크면 이 이벤트에서 그 세기로 바닥을 흔든다(_plan_shake 가 정함).
func _handle(e: GameEvent, shake: float = 0.0) -> void:
	if e.kind == GameEvent.Kind.END and _end_presented:
		return
	if shake > 0.0 and e.kind != GameEvent.Kind.MOVE:
		board.shake_floor(shake)
	match e.kind:
		GameEvent.Kind.MOVE:
			var c: int = e.cards[0]
			if e.to_zone == GameEvent.Zone.FLOOR and e.from_zone == GameEvent.Zone.HAND:
				sfx.emit("snd_card_strike")
			elif e.to_zone == GameEvent.Zone.CAPTURED:
				sfx.emit("snd_card_up")
			await board.move_card(c, e.to_zone, e.seat, shake)  # 흔들지 정해졌으면 카드가 닿는 순간 흔든다
		GameEvent.Kind.FLIP:
			board.ensure_view(e.cards[0]).set_face_up(true)
			await _wait(0.15)
		GameEvent.Kind.STEAL_PEE:
			sfx.emit("snd_eff_steal_pee")  # 장수와 무관하게 한 번만
			for id in e.cards:
				await board.move_card(id, GameEvent.Zone.CAPTURED, e.seat)
		GameEvent.Kind.SCORE:
			_items[e.seat] = e.data.duplicate()
			score_changed.emit(e.seat, e.value, e.data)
			await _announce_combos(e.seat)
		GameEvent.Kind.SPECIAL:
			if e.special == GameEvent.Special.KOOKJIN:
				await board.set_kookjin(e.seat, e.value == 1)  # 쌍피면 피 묶음으로 옮긴다
			await _special(e)
		GameEvent.Kind.GO:
			if e.value <= int(_go[e.seat]):
				return  # 이어하기·중복 이벤트로 같은 고를 다시 재생하지 않는다
			_go[e.seat] = e.value
			var round_generation := _presentation_generation
			var audio_generation := _combo_generation
			await _wait_foreground(true, audio_generation)
			if round_generation != _presentation_generation or audio_generation != _combo_generation or _skip:
				return
			go_announced.emit(e.value, e.seat)
			sfx.emit("snd_go")
			await _wait(GoEffect.DURATION)
		GameEvent.Kind.END:
			_end_presented = true
			var kind: String = e.data.get("type", "")
			if kind == "stop":
				var round_generation := _presentation_generation
				var audio_generation := _combo_generation
				await _wait_foreground(true, audio_generation)
				if round_generation != _presentation_generation or audio_generation != _combo_generation or _skip:
					return
				stop_announced.emit(e.seat)
				if bool(e.data.get("declared_stop", false)):
					sfx.emit("snd_stop")  # 직접 고른 스톱만 목소리를 낸다. 마지막 카드로 끝나는 자동 스톱은 글자 연출만
				await _wait(GoEffect.DURATION)
			elif kind == "nagari":
				banner.emit("나가리", _banner_path("nagari", e.seat))
				sfx.emit("snd_eff_nagari")
				await _wait(0.6)
			else:
				banner.emit("종료", "")  # 총통·삼뻑·소진 등: 옛 스톱 그림 없이 글자만(이유는 종료 안내 팝업이 알려 준다)
				await _wait(0.6)


## 직전(prev)보다 고도리·홍단·청단·초단·광 점수가 새로 생겼거나 늘었는가.
func _combo_gain(prev: Dictionary, items: Dictionary) -> bool:
	for k in SHAKE_ITEMS:
		if int(items.get(k, 0)) > int(prev.get(k, 0)):
			return true
	return false


func _special(e: GameEvent) -> void:
	var text: String = SPECIAL_TEXT.get(e.special, "")
	var path := ""
	if SPECIAL_BANNER.has(e.special):
		path = _banner_path(SPECIAL_BANNER[e.special], e.seat)
	if SPECIAL_SFX.has(e.special):
		sfx.emit(SPECIAL_SFX[e.special])
	if e.special == GameEvent.Special.FIRST_PPUK:
		side_payment.emit(e.seat, e.value)
	if text != "":
		banner.emit(text, path)
		await _wait(0.6)


## 상대 시점 배너는 _other 가 있으면 그것을 쓴다.
func _banner_path(base: String, seat: int) -> String:
	if seat >= 0 and seat != my_seat:
		var other := "res://assets/banners/%s_other.webp" % base
		if ResourceLoader.exists(other):
			return other
	var p := "res://assets/banners/%s.webp" % base
	return p if ResourceLoader.exists(p) else ""
