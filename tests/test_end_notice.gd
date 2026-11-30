extends "res://tests/test_case.gd"
## 판이 총통·삼뻑·자동 스톱·손패 소진으로 끝나면 이유를 다이얼로그로 보여 주고, 확인을 눌러야 결과 화면으로 간다.
## 직접 고른 스톱은 다이얼로그 없이 바로 결과로 간다.

const B := preload("res://tests/support/deck_builder.gd")

var eng := RuleEngine.new()
const NAMES := ["나", "민준"]
const FIVE_KWANG := [0, 8, 28, 40, 44]


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _frames(n: int = 2) -> void:
	for i in n:
		await _tree().process_frame


func _app(label: String) -> App:
	var save := SaveService.new()
	save.root = "user://tests/endnotice_%s/" % label
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	for f in ["profile.json", "profile.json.bak", "profile.json.tmp", "match.json", "match.json.bak"]:
		save.delete(f)
	var a: App = load("res://meta/app.tscn").instantiate()
	a.autostart = false
	_tree().root.add_child(a)
	a.configure(save)
	a.boot()
	a.test_speed = 0.0
	a.room = Rooms.by_id("lv1")
	return a


func _chongtong_state(seat: int) -> GameState:
	var hands := [[0, 1, 2, 3, 12], [4, 8, 13, 17, 21]] if seat == 0 else [[4, 8, 13, 17, 21], [0, 1, 2, 3, 12]]
	var s := B.make(hands, [24, 28], [29, 30, 31])
	eng.check_start_wins(s)
	return s


# ---------------------------------------------------------------- 안내 내용

func test_NOTICE_chongtong_shows_reason_and_the_four_cards() -> void:
	var s := _chongtong_state(0)
	assert_eq(s.end_reason, "chongtong")
	var n := EndNotice.describe(s, NAMES)
	assert_eq(n["title"], "총통!")
	assert_eq(B.ids(n["cards"]), [0, 1, 2, 3], "총통으로 나온 같은 월 4장")
	assert_true(" ".join(n["lines"]).contains("1월") and " ".join(n["lines"]).contains("나의 손패"), "누구의 어느 월 패인지: %s" % str(n["lines"]))
	var o := EndNotice.describe(_chongtong_state(1), NAMES)
	assert_true(" ".join(o["lines"]).contains("민준의 손패"), "상대가 총통이면 상대 이름")


func test_NOTICE_three_ppuk() -> void:
	var s := B.make([[0], [4]], [1], [2, 24])
	s.ppuk_count[0] = 2
	eng.apply(s, GameAction.play_card(0, 0))
	assert_eq(s.end_reason, "three_ppuk")
	var n := EndNotice.describe(s, NAMES)
	assert_eq(n["title"], "삼뻑!")
	assert_true(" ".join(n["lines"]).contains("세 번") and " ".join(n["lines"]).contains("나의 뻑"))
	assert_true(n["cards"].is_empty())


func test_NOTICE_last_card_auto_stop() -> void:
	var s := B.make([[5], [9]], [16], [20, 21], {"captured": [FIVE_KWANG, []]})
	eng.apply(s, GameAction.play_card(0, 5))
	assert_true(s.finished and s.end_reason == "stop", "마지막 패를 내고 7점 이상이면 자동 스톱")
	var n := EndNotice.describe(s, NAMES)
	assert_eq(n["title"], "마지막 패")
	assert_true(" ".join(n["lines"]).contains("자동으로 스톱"))


func test_NOTICE_explicit_stop_has_no_notice() -> void:
	var s := B.make([[5, 6], [9]], [16], [20, 21], {"captured": [FIVE_KWANG, []]})
	eng.apply(s, GameAction.play_card(0, 5))
	assert_eq(s.pending.kind, PendingDecision.Kind.GO_STOP, "손패가 남았으면 스톱을 묻는다")
	eng.apply(s, GameAction.stop(0))
	assert_true(s.finished)
	assert_true(EndNotice.describe(s, NAMES).is_empty(), "직접 고른 스톱은 안내하지 않는다")


func test_NOTICE_go_exhausted_and_nagari() -> void:
	var s := B.make([[], []], [], [], {"captured": [[], FIVE_KWANG]})
	s.go_count[1] = 1
	s.finished = true
	s.winner = 1
	s.end_reason = "go_exhausted"
	var n := EndNotice.describe(s, NAMES)
	assert_eq(n["title"], "손패 소진")
	assert_true(" ".join(n["lines"]).contains("민준") and " ".join(n["lines"]).contains("고를 부른"))
	s.winner = -1
	s.end_reason = "nagari"
	var g := EndNotice.describe(s, NAMES)
	assert_eq(g["title"], "나가리")
	assert_true(" ".join(g["lines"]).contains("이긴 사람이 없어요"))


# ---------------------------------------------------------------- 화면 흐름

func test_NOTICE_dialog_then_result_screen() -> void:
	var a := _app("flow")
	a._launch_match({"state": _chongtong_state(0), "names": NAMES, "seat_kinds": ["human", "npc:1"]})
	await _frames()
	assert_eq(a.current_name, "match", "다이얼로그를 확인하기 전에는 결과 화면으로 가지 않는다")
	var screen: MatchScreen = a.current
	assert_not_null(screen.active_popup, "끝난 이유 다이얼로그")
	assert_true(screen.active_popup.all_text().contains("총통"), screen.active_popup.all_text())
	assert_eq(screen.popup_buttons().size(), 1)
	assert_eq(a.wallet.profile["stats"]["games"], 0, "확인 전에는 아직 정산하지 않는다")
	screen.press_popup(0)
	await _frames()
	assert_eq(a.current_name, "result", "확인을 누르면 결과 화면")
	assert_eq(a.wallet.profile["stats"]["games"], 1)
	a.queue_free()
	await _frames(1)


func test_NOTICE_npc_vs_npc_skips_dialog() -> void:
	var a := _app("npc")
	a._launch_match({"state": _chongtong_state(0), "names": NAMES, "seat_kinds": ["npc:1", "npc:1"]})
	await _frames()
	assert_eq(a.current_name, "result", "사람이 없는 자동 판은 다이얼로그 없이 바로 결과로")
	a.queue_free()
	await _frames(1)


# ---------------------------------------------------------------- 재분배 안내

func _seed_with_redeal(want: bool) -> int:
	for seed_value in range(1, 5000):
		if (eng.new_game(seed_value, 0).redeal_count > 0) == want:
			return seed_value
	return -1


func test_NOTICE_redeal_shows_brief_notice_before_deal() -> void:
	var seed_value := _seed_with_redeal(true)
	assert_true(seed_value > 0, "재분배되는 시드를 못 찾음")
	var a := _app("redeal")
	a.test_speed = 1.0  # 분배 연출이 있는 판에서만 안내를 보여 준다
	a._launch_match({"seed": seed_value, "dealer": 0, "names": NAMES, "seat_kinds": ["human", "npc:1"]})
	await _frames()
	var screen: MatchScreen = a.current
	assert_not_null(screen.active_popup, "재분배 안내")
	assert_true(screen.active_popup.all_text().contains("다시 나눠"), screen.active_popup.all_text())
	screen.active_popup.chosen.emit("ok")  # 탭하면 바로 넘어간다
	await _frames()
	assert_null(screen.active_popup, "안내는 닫히고 분배가 시작된다")
	a.queue_free()
	await _frames(1)


func test_NOTICE_no_redeal_no_notice() -> void:
	var seed_value := _seed_with_redeal(false)
	var a := _app("noredeal")
	a.test_speed = 1.0
	a._launch_match({"seed": seed_value, "dealer": 0, "names": NAMES, "seat_kinds": ["human", "npc:1"]})
	await _frames()
	assert_null((a.current as MatchScreen).active_popup, "재분배가 없으면 안내도 없다")
	a.queue_free()
	await _frames(1)
