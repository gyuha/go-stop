extends "res://tests/test_case.gd"
## 게임 중 메뉴 팝업의 설정: 6개 항목을 같은 저장값으로 보여 주고, 바꾸면 곧바로 저장·적용한다.

const KEYS := ["bgm", "sfx", "vibration", "floor_shake", "speed", "tap_mode"]

var _clock := [10000.0]


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _app(label: String, keep: bool = false) -> App:
	var save := SaveService.new()
	save.root = "user://tests/menuset_%s/" % label
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	if not keep:
		for f in ["profile.json", "profile.json.bak", "profile.json.tmp", "match.json", "match.json.bak"]:
			save.delete(f)
	var a: App = load("res://meta/app.tscn").instantiate()
	a.autostart = false
	_tree().root.add_child(a)
	a.configure(save, func() -> float: return _clock[0])
	a.test_seat_kinds = ["human", "npc:2"]
	a.test_seed = 7
	return a


## 진짜 앱 흐름으로 판을 열고 메뉴 팝업을 띄운다.
func _open_menu(a: App) -> Array:
	a.start_match(Rooms.all()[0])
	var scr: MatchScreen = a.current
	await _tree().process_frame
	await _tree().process_frame
	scr._on_leave_pressed()
	await _tree().process_frame
	return [scr, scr.active_popup]


func _drop(a: App) -> void:
	a.queue_free()
	await _tree().process_frame


func test_MENUSET_popup_shows_all_six_settings() -> void:
	var a := _app("six")
	var o := await _open_menu(a)
	var p = o[1]
	assert_true(p.has_method("selected_value"), "설정이 있는 메뉴 팝업")
	assert_eq(p.sliders.keys().size(), 2, "슬라이더 2개(배경음악·효과음)")
	for k in ["bgm", "sfx"]:
		assert_true(p.sliders.has(k) and p.value_labels.has(k), "슬라이더 %s" % k)
	for k in ["vibration", "floor_shake", "speed", "tap_mode"]:
		assert_eq((p.choice_buttons[k] as Array).size(), 2, "%s 는 두 가지 중 하나" % k)
	var text: String = p.all_text()
	for needle in ["메뉴", "계속하기", "나가기"]:
		assert_true(text.contains(needle), needle)
	var names := []
	for row_label in p.find_children("*", "Label", true, false):
		names.append(row_label.text)
	for n in ["배경음악", "효과음", "진동", "바닥 흔들림", "게임 속도", "카드 내기"]:
		assert_true(names.has(n), "'%s' 줄이 있다" % n)
	await _drop(a)


func test_MENUSET_values_match_saved_settings() -> void:
	var a := _app("values")
	a.wallet.set_setting("bgm", 0.35)
	a.wallet.set_setting("sfx", 0.6)
	a.wallet.set_setting("vibration", false)
	a.wallet.set_setting("speed", "fast")
	a.wallet.set_setting("tap_mode", "single")
	var o := await _open_menu(a)
	var p = o[1]
	assert_true(absf(p.sliders["bgm"].value - 0.35) < 0.001 and p.value_labels["bgm"].text == "35%")
	assert_true(absf(p.sliders["sfx"].value - 0.6) < 0.001 and p.value_labels["sfx"].text == "60%")
	assert_eq(p.selected_value("vibration"), false)
	assert_eq(p.selected_value("speed"), "fast")
	assert_eq(p.selected_value("tap_mode"), "single")
	# 열면서 값을 채우는 것만으로는 저장 값이 바뀌지 않는다
	assert_eq(a.wallet.get_setting("bgm"), 0.35)
	assert_eq(a.wallet.get_setting("speed"), "fast")
	await _drop(a)


func test_MENUSET_changes_save_and_apply_immediately() -> void:
	var a := _app("save")
	var o := await _open_menu(a)
	var p = o[1]
	p.sliders["bgm"].value = 0.25
	assert_eq(a.wallet.get_setting("bgm"), 0.25, "배경음악 저장")
	assert_true(absf(a.audio.get_volume("BGM") - 0.25) < 0.001, "배경음악 즉시 적용")
	(p.choice_buttons["vibration"][1] as Button).pressed.emit()  # 꺼짐
	assert_eq(a.wallet.get_setting("vibration"), false)
	assert_eq(p.selected_value("vibration"), false, "고른 쪽 표시가 바뀐다")
	# 저장 파일에도 남는다(다시 열어도 유지)
	var again := WalletService.new(a.save, func() -> float: return _clock[0])
	assert_eq(again.get_setting("bgm"), 0.25)
	assert_eq(again.get_setting("vibration"), false)
	await _drop(a)


func test_MENUSET_sfx_zero_mutes_bus() -> void:
	var a := _app("sfx")
	var o := await _open_menu(a)
	var p = o[1]
	p.sliders["sfx"].value = 0.0
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "효과음 0 이면 SFX 버스 음소거")
	p.sliders["sfx"].value = 0.8
	assert_false(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")))
	await _drop(a)


func test_MENUSET_speed_change_applies_to_running_match() -> void:
	var a := _app("speed")
	a.test_speed = 1.0
	var o := await _open_menu(a)
	var scr: MatchScreen = o[0]
	var p = o[1]
	assert_eq(scr.board.speed, 1.0)
	(p.choice_buttons["speed"][1] as Button).pressed.emit()  # 빠름
	assert_eq(a.wallet.get_setting("speed"), "fast")
	assert_eq(scr.board.speed, 0.6, "진행 중인 판 보드 속도")
	assert_eq(scr.presenter.speed, 0.6, "연출 속도")
	assert_eq(scr.match_controller.speed, 0.6, "상대 생각 시간 속도")
	(p.choice_buttons["speed"][0] as Button).pressed.emit()  # 보통
	assert_eq(scr.board.speed, 1.0)
	# 즉시 모드(속도 0)는 바꾸지 않는다
	scr.set_speed(0.0)
	(p.choice_buttons["speed"][1] as Button).pressed.emit()
	assert_eq(scr.board.speed, 0.0, "즉시 모드는 그대로")
	await _drop(a)


func test_MENUSET_floor_shake_and_vibration_reach_the_board() -> void:
	var a := _app("shakeset")
	a.wallet.set_setting("floor_shake", false)
	a.wallet.set_setting("vibration", false)
	var o := await _open_menu(a)
	var scr: MatchScreen = o[0]
	var p = o[1]
	assert_false(scr.board.floor_shake_enabled, "저장된 설정이 판을 시작할 때 보드에 전달된다")
	assert_false(scr.board.vibrate_enabled)
	(p.choice_buttons["floor_shake"][0] as Button).pressed.emit()  # 켜짐
	assert_eq(a.wallet.get_setting("floor_shake"), true)
	assert_true(scr.board.floor_shake_enabled, "진행 중인 판에 곧바로 적용")
	(p.choice_buttons["vibration"][0] as Button).pressed.emit()  # 켜짐
	assert_true(scr.board.vibrate_enabled, "진동도 곧바로 적용")
	await _drop(a)


func test_MENUSET_tap_mode_change_applies_and_clears_selection() -> void:
	var a := _app("tap")
	var o := await _open_menu(a)
	var scr: MatchScreen = o[0]
	var p = o[1]
	assert_eq(scr.tap_mode, "single", "기본값은 한 번 탭")
	(p.choice_buttons["tap_mode"][0] as Button).pressed.emit()  # 탭 후 탭
	assert_eq(scr.tap_mode, "double")
	scr.selected_card_id = scr.board.zone_ids(GameEvent.Zone.HAND, 0)[0]
	(p.choice_buttons["tap_mode"][1] as Button).pressed.emit()  # 한 번 탭
	assert_eq(scr.tap_mode, "single", "진행 중인 판의 카드 내기 방식")
	assert_eq(scr.selected_card_id, -1, "골라 둔 카드는 풀린다")
	assert_eq(a.wallet.get_setting("tap_mode"), "single")
	await _drop(a)


func test_MENUSET_same_store_as_title_settings() -> void:
	# 설정 화면은 없어지고 게임 안 메뉴만 남았다: 메뉴에서 바꾼 값은 저장되어 다음 판의 메뉴와 앱을 다시 켠 뒤에도 그대로다.
	# (테스트 이름은 check_all 의 필수 이름이라 유지한다. 이제 "같은 저장값"은 판이 바뀌어도 한 곳(WalletService)이라는 뜻.)
	var a := _app("same")
	var o := await _open_menu(a)
	var p = o[1]
	p.sliders["sfx"].value = 0.45
	(p.choice_buttons["speed"][1] as Button).pressed.emit()
	(p.choice_buttons["tap_mode"][1] as Button).pressed.emit()
	p.buttons[0].pressed.emit()  # 계속하기
	await _tree().process_frame
	a.go("lobby")  # 판을 나갔다 새 판을 연다
	await _tree().process_frame
	a.start_match(Rooms.all()[0])
	await _tree().process_frame
	await _tree().process_frame
	var scr: MatchScreen = a.current
	assert_eq(scr.tap_mode, "single", "새 판이 바뀐 카드 내기 방식으로 시작")
	scr._on_leave_pressed()
	await _tree().process_frame
	var p2 = scr.active_popup
	assert_true(absf(p2.sliders["sfx"].value - 0.45) < 0.001, "새 판의 메뉴가 바꾼 효과음을 보여 준다")
	assert_eq(p2.selected_value("speed"), "fast")
	assert_eq(p2.selected_value("tap_mode"), "single")
	await _drop(a)
	var b := _app("same", true)  # 같은 저장 폴더로 다시 켠다(저장 파일을 지우지 않고)
	assert_true(absf(float(b.wallet.get_setting("sfx")) - 0.45) < 0.001, "다시 켜도 유지")
	assert_eq(b.wallet.get_setting("speed"), "fast")
	await _drop(b)


func test_MENUSET_continue_leave_buttons_unchanged() -> void:
	var a := _app("buttons")
	var o := await _open_menu(a)
	var p = o[1]
	assert_eq(p.buttons.size(), 2, "설정 버튼은 선택 버튼 목록에 들어가지 않는다")
	assert_eq(p.buttons[0].text, "계속하기")
	assert_eq(p.buttons[1].text, "나가기 (패배 처리)")
	assert_eq(p.values, ["continue", "leave"])
	var scr: MatchScreen = o[0]
	var left := []
	scr.leave_requested.connect(func() -> void: left.append(true))
	p.buttons[0].pressed.emit()
	await _tree().process_frame
	assert_null(scr.active_popup, "계속하기는 팝업만 닫는다")
	assert_eq(left.size(), 0)
	scr._on_leave_pressed()
	await _tree().process_frame
	scr.active_popup.buttons[1].pressed.emit()
	await _tree().process_frame
	assert_eq(left.size(), 1, "나가기는 패배 처리 요청")
	await _drop(a)


func test_MENUSET_no_settings_without_app() -> void:
	# 앱 없이 화면만 쓰는 곳(테스트·미리보기)에서는 예전 모양 그대로다.
	var scr: MatchScreen = load("res://game/match_screen.tscn").instantiate()
	_tree().root.add_child(scr)
	scr.setup({"seed": 3, "dealer": 0, "seat_kinds": ["human", "npc:1"], "speed": 0.0})
	await _tree().process_frame
	scr._on_leave_pressed()
	await _tree().process_frame
	var p = scr.active_popup
	assert_true(p.sliders.is_empty() and p.choice_buttons.is_empty(), "설정 줄 없음")
	assert_eq(p.values, ["continue", "leave"])
	scr.queue_free()
	await _tree().process_frame
