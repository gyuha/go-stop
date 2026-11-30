extends "res://tests/test_case.gd"
## 대국 이벤트 효과음 연결: presenter 의 SPECIAL_SFX·피 뺏기·나가리, 박 소리(결과 팝업·결과 화면).
## 소리 파일 없이도 돌도록 sfx 시그널 / 대역 호출 기록으로 검증한다.

const B := preload("res://tests/support/deck_builder.gd")
const Stubs := preload("res://tests/support/sfx_stubs.gd")
const ResultPopupScript := preload("res://game/popups/result_popup.gd")
const Z := GameEvent.Zone
const S := GameEvent.Special

var eng := RuleEngine.new()


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _make(s: GameState) -> Dictionary:
	var board := BoardView.new()
	board.speed = 0.0
	var pres := Presenter.new()
	pres.board = board
	pres.speed = 0.0
	board.build_from_state(s, 0)
	return {"board": board, "pres": pres}


func _free(parts: Dictionary) -> void:
	parts["pres"].free()
	parts["board"].free()


func _heard(parts: Dictionary, events: Array) -> Array:
	var heard := []
	parts["pres"].sfx.connect(func(n: String) -> void: heard.append(n))
	await parts["pres"].play(events)
	return heard


func _count(arr: Array, v: String) -> int:
	return arr.count(v)


# ---------------------------------------------------------------- 1~4 presenter

func test_SFXEV_special_table() -> void:
	var t: Dictionary = Presenter.SPECIAL_SFX
	assert_eq(t.get(S.PPUK), "snd_eff_ppuk")
	assert_eq(t.get(S.EAT_PPUK), "snd_eff_eat_ppuk")
	assert_eq(t.get(S.SELF_EAT_PPUK), "snd_eff_eat_ppuk")
	assert_eq(t.get(S.CHONG_TONG), "snd_eff_chongtong")
	assert_eq(t.get(S.THREE_PPUK), "snd_eff_chongtong")
	assert_eq(t.get(S.BONUS), "snd_eff_bonus")
	assert_eq(t.get(S.KOOKJIN), "snd_eff_bonus")
	assert_false(t.has(S.FIRST_PPUK), "FIRST_PPUK 는 PPUK 와 겹치지 않게 소리가 없다")


func test_SFXEV_first_turn_ppuk_plays_ppuk_once() -> void:
	var s := B.make([[0], [4]], [1], [2, 24])
	var r := eng.apply(s, GameAction.play_card(0, 0))
	var kinds := r.events.filter(func(e: GameEvent) -> bool: return e.kind == GameEvent.Kind.SPECIAL).map(func(e: GameEvent) -> int: return e.special)
	assert_true(kinds.has(S.PPUK) and kinds.has(S.FIRST_PPUK), "전제: 첫 턴 뻑은 PPUK 뒤에 FIRST_PPUK. 실제 %s" % str(kinds))
	var s2 := B.make([[0], [4]], [1], [2, 24])
	var parts := _make(s2)
	var heard: Array = await _heard(parts, r.events)
	assert_eq(_count(heard, "snd_eff_ppuk"), 1, "snd_eff_ppuk 정확히 한 번: %s" % str(heard))
	_free(parts)


func test_SFXEV_steal_pee_one_and_two_cards_once_each() -> void:
	for cards in [[41], [41, 42]]:
		var s := B.make([[0], [4]], [], [], {"captured": [[], cards]})
		var parts := _make(s)
		var heard: Array = await _heard(parts, [GameEvent.steal_pee(0, cards)])
		assert_eq(_count(heard, "snd_eff_steal_pee"), 1, "카드 %d장: %s" % [cards.size(), str(heard)])
		_free(parts)


func test_SFXEV_nagari_end_plays_nagari_only_for_nagari() -> void:
	var s := B.make([[0], [8]], [], [])
	var parts := _make(s)
	var heard: Array = await _heard(parts, [GameEvent.end_event({"type": "nagari", "winner": -1, "points": 0, "multipliers": {}})])
	assert_eq(_count(heard, "snd_eff_nagari"), 1, "나가리: %s" % str(heard))
	_free(parts)
	for kind in ["stop", "chongtong", "three_ppuk", "exhausted", ""]:
		var s2 := B.make([[0], [8]], [], [])
		var p2 := _make(s2)
		var h2: Array = await _heard(p2, [GameEvent.end_event({"type": kind, "winner": 0, "points": 3, "multipliers": {}})])
		assert_eq(_count(h2, "snd_eff_nagari"), 0, "END type=%s 에서는 나가리 소리가 없다: %s" % [kind, str(h2)])
		_free(p2)


# ---------------------------------------------------------------- 5 has_bak

func test_SFXEV_has_bak_each_key() -> void:
	for k in ["pee_bak", "kwang_bak", "meong_bak", "go_bak"]:
		assert_true(ResultPopupScript.has_bak({"multipliers": {k: true}}), k)
		assert_true(ResultPopupScript.has_bak({"multipliers": {"go": 2, k: true}}), "%s + 다른 배수" % k)
		assert_false(ResultPopupScript.has_bak({"multipliers": {k: false}}), "%s=false" % k)


func test_SFXEV_has_bak_false_cases() -> void:
	assert_false(ResultPopupScript.has_bak({"multipliers": {"pee_bak": false, "kwang_bak": false, "meong_bak": false, "go_bak": false}}))
	assert_false(ResultPopupScript.has_bak({"multipliers": {"go": 2, "shake": 1}}), "박 아닌 배수만")
	assert_false(ResultPopupScript.has_bak({"multipliers": {}}))
	assert_false(ResultPopupScript.has_bak({}), "multipliers 없음")


# ---------------------------------------------------------------- 6 match_screen 박 타이머

const BAK_RESULT := {"type": "stop", "winner": 0, "points": 8, "base": 4, "items": {"kwang": 3}, "multipliers": {"pee_bak": true}}
const PLAIN_RESULT := {"type": "stop", "winner": 0, "points": 8, "base": 4, "items": {"kwang": 3}, "multipliers": {"go": 2}}


## 판을 열고 snd_eff_bak 재생기 대역을 심는다. speed 가 0 보다 커야 _on_sfx 가 소리를 낸다(setup 은 0 으로 하고 나중에 올린다).
func _screen(speed_after: float) -> Array:
	var s := B.make([[0], [4]], [8], [12])
	var scr: MatchScreen = load("res://game/match_screen.tscn").instantiate()
	_tree().root.add_child(scr)
	scr.setup({"state": s, "seat_kinds": ["human", "human"], "speed": 0.0, "show_result": true})
	scr.board.speed = speed_after
	var stub := Stubs.PlayerStub.new()
	scr._sfx["snd_eff_bak"] = stub
	return [scr, stub]


func _wait_sec(sec: float) -> void:
	await _tree().create_timer(sec).timeout


func _drop(scr: Node) -> void:
	scr.queue_free()
	await _tree().process_frame


func test_SFXEV_match_screen_bak_plays_after_delay_once() -> void:
	var o := await _screen(1.0)
	var scr: MatchScreen = o[0]
	var stub = o[1]
	scr._on_finished(BAK_RESULT.duplicate(true))
	assert_not_null(scr.active_popup, "전제: 결과 팝업이 열려 있다")
	await _wait_sec(0.2)
	assert_eq(stub.plays, 0, "0.4초 전에는 없다")
	await _wait_sec(0.5)
	assert_eq(stub.plays, 1, "이후 정확히 한 번")
	await _wait_sec(0.3)
	assert_eq(stub.plays, 1, "더 늘지 않는다")
	await _drop(scr)


func test_SFXEV_match_screen_bak_cancelled_when_popup_closed() -> void:
	var o := await _screen(1.0)
	var scr: MatchScreen = o[0]
	var stub = o[1]
	scr._on_finished(BAK_RESULT.duplicate(true))
	await _wait_sec(0.1)
	scr._close_popup()
	await _wait_sec(0.6)
	assert_eq(stub.plays, 0, "그 사이 팝업이 닫히면 없다")
	await _drop(scr)


func test_SFXEV_match_screen_no_bak_no_sound() -> void:
	var o := await _screen(1.0)
	var scr: MatchScreen = o[0]
	var stub = o[1]
	scr._on_finished(PLAIN_RESULT.duplicate(true))
	await _wait_sec(0.7)
	assert_eq(stub.plays, 0, "박 없는 결과")
	await _drop(scr)


func test_SFXEV_match_screen_speed_zero_no_sound() -> void:
	var o := await _screen(0.0)
	var scr: MatchScreen = o[0]
	var stub = o[1]
	scr._on_finished(BAK_RESULT.duplicate(true))
	await _wait_sec(0.7)
	assert_eq(stub.plays, 0, "board.speed<=0 (즉시 모드)")
	await _drop(scr)


# ---------------------------------------------------------------- 7 meta/result.gd

func _app_with_spy(label: String) -> Array:
	var save := SaveService.new()
	save.root = "user://tests/eventsfx_%s/" % label
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	for f in ["profile.json", "profile.json.bak", "profile.json.tmp"]:
		save.delete(f)
	var holder := Control.new()
	holder.size = Vector2(720, 1280)
	_tree().root.add_child(holder)
	var a: App = load("res://meta/app.tscn").instantiate()
	a.autostart = false
	holder.add_child(a)
	a.configure(save)
	a.boot()
	var spy := Stubs.AudioSpy.new()
	a.add_child(spy)
	a.audio = spy
	return [holder, a, spy]


func _bak_count(spy) -> int:
	return spy.sfx_calls.count("snd_eff_bak")


func test_SFXEV_result_screen_bak_plays_after_delay_once() -> void:
	var o := await _app_with_spy("bak")
	var a: App = o[1]
	var spy = o[2]
	a.go("result", {"result": BAK_RESULT.duplicate(true), "delta": 240, "balance": 1000, "room": {}})
	await _tree().process_frame
	assert_true(spy.sfx_calls.has("snd_result_victory"), "전제: 승리 징글")
	assert_eq(_bak_count(spy), 0, "0.4초 전에는 없다")
	await _wait_sec(0.6)
	assert_eq(_bak_count(spy), 1, "0.4초 뒤 한 번: %s" % str(spy.sfx_calls))
	o[0].queue_free()
	await _tree().process_frame


func test_SFXEV_result_screen_loss_with_bak_also_plays() -> void:
	var o := await _app_with_spy("bakloss")
	var a: App = o[1]
	var spy = o[2]
	var r := BAK_RESULT.duplicate(true)
	r["winner"] = 1
	a.go("result", {"result": r, "delta": -240, "balance": 1000, "room": {}})
	await _wait_sec(0.6)
	assert_true(spy.sfx_calls.has("snd_result_lose"))
	assert_eq(_bak_count(spy), 1, "패배(winner>=0)도 박이면 한 번")
	o[0].queue_free()
	await _tree().process_frame


func test_SFXEV_result_screen_nagari_no_bak() -> void:
	var o := await _app_with_spy("nagari")
	var a: App = o[1]
	var spy = o[2]
	var r := {"type": "nagari", "winner": -1, "points": 0, "items": {}, "multipliers": {"pee_bak": true}}
	a.go("result", {"result": r, "delta": 0, "balance": 1000, "room": {}})
	await _wait_sec(0.6)
	assert_eq(_bak_count(spy), 0, "나가리(winner<0)는 없다")
	o[0].queue_free()
	await _tree().process_frame


func test_SFXEV_result_screen_plain_win_no_bak() -> void:
	var o := await _app_with_spy("plain")
	var a: App = o[1]
	var spy = o[2]
	a.go("result", {"result": PLAIN_RESULT.duplicate(true), "delta": 240, "balance": 1000, "room": {}})
	await _wait_sec(0.6)
	assert_eq(_bak_count(spy), 0, "박 없는 승리")
	o[0].queue_free()
	await _tree().process_frame


func test_SFXEV_result_screen_left_before_timer_no_bak() -> void:
	var o := await _app_with_spy("left")
	var a: App = o[1]
	var spy = o[2]
	var s: Control = a.go("result", {"result": BAK_RESULT.duplicate(true), "delta": 240, "balance": 1000, "room": {}})
	await _wait_sec(0.1)
	s.get_parent().remove_child(s)  # 0.4초 안에 화면이 트리에서 빠진다
	await _wait_sec(0.5)
	assert_eq(_bak_count(spy), 0, "화면이 사라지면 소리를 내지 않는다")
	s.free()
	o[0].queue_free()
	await _tree().process_frame


## result 화면이 트리 밖에서 setup 될 수 있는가: setup 안에서 get_tree().create_timer 를 쓰므로
## 트리 밖이면 get_tree() 가 null 이라 오류가 나고 setup 이 중간에서 끊긴다(끝줄 detail_label.text 가 비어 있다).
func test_SFXEV_result_setup_outside_tree_completes() -> void:
	var o := await _app_with_spy("outside")
	var a: App = o[1]
	var scr: Control = load("res://meta/result.tscn").instantiate()
	scr.set("app", a)
	scr.call("setup", {"result": BAK_RESULT.duplicate(true), "delta": 240, "balance": 1000, "room": {}})
	assert_ne(scr.get("detail_label").text, "", "트리 밖 setup 이 끝까지 실행됐다(박 타이머에서 중단되지 않았다)")
	scr.free()
	o[0].queue_free()
	await _tree().process_frame


## 새 이벤트 효과음 7개가 실제로 경로를 찾고 AudioStream 으로 로드된다.
func test_SFXEV_event_sound_files_load() -> void:
	for n in ["snd_eff_ppuk", "snd_eff_eat_ppuk", "snd_eff_bonus", "snd_eff_steal_pee", "snd_eff_nagari", "snd_eff_bak", "snd_eff_chongtong"]:
		var path := AudioService.sfx_path(n)
		assert_true(ResourceLoader.exists(path), "%s 경로 존재: %s" % [n, path])
		assert_true(load(path) is AudioStream, "%s 이 AudioStream 으로 로드된다" % n)
