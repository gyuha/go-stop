extends "res://tests/test_case.gd"
## 실제 match_screen.tscn 에 사람 입력을 합성해 각 팝업 경로를 결정적으로 거친다.

const B := preload("res://tests/support/deck_builder.gd")
const Screen := preload("res://game/match_screen.tscn")

const W := [0, 8, 28, 4, 12, 29]  # 3광 + 고도리 = 8점
const L := [44, 2, 3, 6, 7, 10, 11]


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _start(state: GameState, tap_mode: String = "double") -> MatchScreen:
	var screen: MatchScreen = Screen.instantiate()
	_tree().root.add_child(screen)
	screen.build_ui()
	screen.setup({"state": state, "seat_kinds": ["human", "npc:1"], "speed": 0.0, "tap_mode": tap_mode})
	return screen


func _finish(screen: MatchScreen) -> void:
	screen.queue_free()
	await _tree().process_frame


func _popup_kind(screen: MatchScreen) -> String:
	if screen.active_popup == null:
		return ""
	return screen.active_popup.get_script().resource_path.get_file().get_basename()


func test_PRES_screen_select_floor_popup_flow() -> void:
	var s := B.make([[0, 24], [4]], [1, 2], [28, 25])
	var screen := _start(s)
	assert_true(screen.waiting_for_human())
	screen.tap_card(0)
	assert_eq(s.pending.kind, PendingDecision.Kind.PLAY, "첫 탭은 선택일 뿐, 아직 안 냄")
	screen.tap_card(0)
	await _tree().process_frame
	assert_eq(_popup_kind(screen), "select_floor_popup")
	assert_eq(screen.popup_buttons().size(), 2)
	screen.press_popup(0)
	await _tree().process_frame
	assert_eq(s.captured[0].size() >= 2, true, "고른 카드를 가져감")
	assert_true(s.captured[0].any(func(c): return c.id == 0))
	await _finish(screen)


func test_PRES_screen_kookjin_popup_flow() -> void:
	var s := B.make([[34, 24], [4]], [32], [25, 26])
	var screen := _start(s)
	screen.tap_card(34)
	screen.tap_card(34)
	await _tree().process_frame
	assert_eq(_popup_kind(screen), "kookjin_popup")
	screen.press_popup(1)  # 쌍피로 쓰기
	await _tree().process_frame
	assert_eq(s.kookjin_choice[0], 1)
	await _finish(screen)


func test_PRES_screen_go_stop_popup_and_result_popup() -> void:
	var s := B.make([[24, 25], [4, 5]], [16], [14, 15], {"captured": [W, L]})
	var screen := _start(s)
	var chosen := []
	screen.result_chosen.connect(func(c: String) -> void: chosen.append(c))
	screen.tap_card(24)
	screen.tap_card(24)
	await _tree().process_frame
	assert_eq(_popup_kind(screen), "go_stop_popup")
	assert_eq(screen.popup_buttons().size(), 2)
	screen.press_popup(1)  # 스톱
	await _tree().process_frame
	assert_true(screen.finished)
	assert_eq(_popup_kind(screen), "result_popup")
	assert_eq(s.winner, 0)
	assert_eq(s.end_reason, "stop")
	screen.press_popup(screen.popup_buttons().size() - 1)
	assert_eq(chosen, ["lobby"])
	await _finish(screen)


func test_PRES_screen_go_then_continues() -> void:
	# 손패는 서로 다른 월(7·6·10월)이라 흔들기 선택지가 없다.
	var s := B.make([[24, 20, 36], [4, 5, 6]], [16], [14, 15, 18, 19, 22, 23], {"captured": [W, L]})
	var screen := _start(s)
	screen.tap_card(24)
	screen.tap_card(24)
	await _tree().process_frame
	assert_eq(_popup_kind(screen), "go_stop_popup")
	screen.press_popup(0)  # 고
	await _tree().process_frame
	assert_eq(s.go_count[0], 1)
	assert_false(screen.finished, "고 하면 판이 계속된다")
	await _finish(screen)


func test_PRES_screen_shake_popup_flow() -> void:
	var s := B.make([[0, 1, 2, 24], [4]], [16], [28, 25])
	var screen := _start(s)
	screen.tap_card(0)
	screen.tap_card(0)
	await _tree().process_frame
	assert_eq(_popup_kind(screen), "shake_popup")
	assert_eq(screen.popup_buttons().size(), 2, "그냥 내기 / 흔들기")
	var row := screen.active_popup.find_children("*", "HBoxContainer", true, false).filter(func(n: Node) -> bool: return n.has_meta("card_row"))
	assert_eq(row[0].get_child_count(), 3, "흔드는 같은 월 3장을 모두 보여 준다")
	screen.press_popup(1)
	await _tree().process_frame
	assert_eq(s.shake_count[0], 1)
	await _finish(screen)


func test_PRES_screen_first_ppuk_shows_amount() -> void:
	var s := B.make([[0, 1, 2, 24], [4]], [16], [28, 25])
	var screen := _start(s)
	screen.room = {"point": 30}
	screen.board.speed = 1.0
	screen._on_side_payment(0, 7)
	assert_true(screen._payment_label.visible and screen._payment_label.text == "+210냥 받았어요", "내가 받으면 + 금액: %s" % screen._payment_label.text)
	screen._on_side_payment(1, 7)
	assert_eq(screen._payment_label.text, "−210냥 냈어요", "내가 내면 − 금액")
	screen.board.speed = 0.0
	await _finish(screen)


func test_PRES_screen_bomb_via_popup() -> void:
	var s := B.make([[0, 1, 2, 24], [4]], [3, 16], [28, 25])
	var screen := _start(s)
	screen.tap_card(1)
	screen.tap_card(1)
	await _tree().process_frame
	assert_eq(_popup_kind(screen), "shake_popup")
	screen.press_popup(1)  # 폭탄
	await _tree().process_frame
	assert_eq(s.bomb_count[0], 1)
	await _finish(screen)


func test_PRES_screen_single_tap_mode_plays_at_once() -> void:
	var s := B.make([[0, 24], [4]], [2], [28, 25])
	var screen := _start(s, "single")
	screen.tap_card(0)
	await _tree().process_frame
	assert_true(s.captured[0].any(func(c): return c.id == 0), "한 번 탭으로 바로 냄")
	await _finish(screen)


func test_PRES_screen_ignores_taps_that_are_not_playable() -> void:
	var s := B.make([[0, 24], [4]], [2], [28, 25])
	var screen := _start(s)
	var before := s.fingerprint()
	screen.board.views[4].tap()  # 상대 카드
	assert_eq(s.fingerprint(), before)
	assert_true(screen.waiting_for_human())
	await _finish(screen)


func test_PRES_screen_opponent_cards_are_face_down() -> void:
	var s := B.make([[0, 24], [4, 5]], [2], [28, 25])
	var screen := _start(s)
	assert_false(screen.board.views[4].face_up, "상대 손패는 뒷면")
	assert_true(screen.board.views[0].face_up)
	await _finish(screen)


func test_PRES_verify_detects_view_state_mismatch() -> void:
	const Driver := preload("res://tests/support/screen_driver.gd")
	var s := B.make([[0, 24], [4]], [2], [28, 25])
	var screen := _start(s)
	assert_eq(Driver.verify(screen), [], "정상이면 불일치 없음")
	screen.board.views[2].free()
	screen.board.views.erase(2)
	assert_false(Driver.verify(screen).is_empty(), "바닥 카드 뷰가 사라지면 잡아야 함")
	await _finish(screen)
