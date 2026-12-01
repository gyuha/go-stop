extends "res://tests/test_case.gd"
## 화면 전환: 카드 뒷면 한 장이 화면을 탁 치듯 덮고, 덮인 순간 화면이 바뀌며 카드가 옆으로 넘어간다. 이름은 test_WIPE_ 로 시작.

var _clock := [10000.0]


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _app(label: String, wipe: bool) -> App:
	var save := SaveService.new()
	save.root = "user://tests/wipe_%s/" % label
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	for f in ["profile.json", "profile.json.bak", "profile.json.tmp", "match.json", "match.json.bak"]:
		save.delete(f)
	var a: App = load("res://meta/app.tscn").instantiate()
	a.autostart = false
	a.wipe_enabled = wipe
	_tree().root.add_child(a)
	a.configure(save, func() -> float: return _clock[0])
	a.boot()
	return a


func _frames(n: int = 2) -> void:
	for i in n:
		await _tree().process_frame


func _drop(a: App) -> void:
	a.queue_free()
	await _frames(1)


# 시간을 직접 진행하지 않고 가림막이 끝났는지만 본다: 긴 시간을 기다리는 대신 가림막의 진행을 수동 스텝으로 돌린다.
func _finish(a: App) -> void:
	a.wipe.step(10.0)


func test_WIPE_is_off_by_default_in_tests_and_switches_at_once() -> void:
	var a := _app("off", false)
	a.go("lobby")
	assert_eq(a.current_name, "lobby", "꺼져 있으면 즉시 전환")
	assert_false(a.wipe.active, "가림막이 돌지 않는다")
	assert_false(a.wipe.visible)
	await _drop(a)


func test_WIPE_speed_zero_switches_at_once_even_when_enabled() -> void:
	var a := _app("zero", true)
	a.test_speed = 0.0
	a.go("lobby")
	assert_false(a.wipe.active, "속도 0 이면 연출 없이 전환")
	await _drop(a)


func test_WIPE_covers_blocks_input_then_releases() -> void:
	var a := _app("cover", true)
	a.go("lobby")
	assert_eq(a.current_name, "lobby", "화면은 곧바로 만들어진다(호출자 계약 유지)")
	assert_true(a.wipe.active and a.wipe.visible, "가림막이 돈다")
	assert_eq(a.wipe.blocker.mouse_filter, Control.MOUSE_FILTER_STOP, "연출 중에는 입력을 막는다")
	assert_true(a.wipe.progress() < 1.0)
	_finish(a)
	await _frames()
	assert_false(a.wipe.active, "끝나면 가림막이 멈춘다")
	assert_false(a.wipe.visible)
	assert_eq(a.wipe.blocker.mouse_filter, Control.MOUSE_FILTER_IGNORE, "입력이 풀린다")
	await _drop(a)


func test_WIPE_single_card_slams_to_cover_then_turns_away() -> void:
	var a := _app("phases", true)
	a.go("lobby")
	var w = a.wipe
	w.seek(0.0)
	assert_false(w.is_covered(), "시작 직후에는 화면을 덮지 못한다")
	var r0: Rect2 = w.card_rect()
	w.seek(0.25)
	var r1: Rect2 = w.card_rect()
	assert_true(r1.size.x > r0.size.x, "덮는 동안 카드가 점점 커진다")
	assert_false(w.is_covered(), "덮는 도중에는 아직 다 덮지 못한다")
	w.seek(0.5)
	assert_true(w.is_covered(), "치는 순간 카드가 화면 전체를 덮는다")
	var full: Rect2 = w.card_rect()
	assert_true(full.position.x <= 0.0 and full.position.y <= 0.0 and full.end.x >= w.size.x and full.end.y >= w.size.y, "카드가 화면을 모두 가린다: %s" % str(full))
	w.seek(0.75)
	assert_false(w.is_covered(), "넘어가는 도중에는 새 화면이 일부 보인다")
	assert_true(w.card_rect().position.x > full.position.x, "타이틀 → 로비는 시작 그룹이라 카드가 오른쪽 아래로 빠진다(그룹별 방향은 test_ROUTE_*)")
	w.seek(1.0)
	assert_false(w.active, "끝나면 가림막이 멈춘다")
	await _drop(a)


func test_WIPE_second_go_during_a_wipe_leaves_exactly_one_screen() -> void:
	var a := _app("twice", true)
	a.go("lobby")
	a.go("title")
	await _frames()
	var screens := 0
	for c in a.get_children():
		if c == a.current:
			screens += 1
	assert_eq(screens, 1, "현재 화면은 하나")
	assert_eq(a.current_name, "title", "마지막 목적지가 남는다")
	var named := 0
	for c in a.get_children():
		if c.has_method("build_ui"):
			named += 1
	assert_eq(named, 1, "이전 화면이 남아 있지 않다")
	await _drop(a)


func test_WIPE_duration_depends_on_route_and_game_speed() -> void:
	var a := _app("duration", true)
	assert_eq(a.wipe_duration("lobby", "match"), 0.45, "로비→대국은 짧게")
	assert_eq(a.wipe_duration("match", "result"), 0.45, "대국→결과")
	assert_eq(a.wipe_duration("result", "match"), 0.45, "결과→대국")
	assert_eq(a.wipe_duration("result", "lobby"), 0.45, "결과→로비")
	assert_eq(a.wipe_duration("title", "lobby"), 0.6, "타이틀→로비")
	assert_eq(a.wipe_duration("title", "stats"), 0.6, "타이틀→기록")
	assert_eq(a.wipe_duration("lobby", "title"), 0.6, "로비→타이틀")
	a.wallet.set_setting("speed", "fast")
	assert_true(absf(a.wipe_duration("lobby", "match") - 0.45 * 0.6) < 0.0001, "빠름이면 0.6배")
	assert_true(absf(a.wipe_duration("title", "lobby") - 0.6 * 0.6) < 0.0001)
	await _drop(a)


func test_WIPE_strips_use_the_current_card_skin_back() -> void:
	var a := _app("skin", true)
	a.go("lobby")
	var expected := CardSkinService.texture(CardSkinService.current, "back.webp")
	assert_not_null(expected)
	assert_eq(a.wipe.card.texture, expected, "카드가 현재 스킨의 뒷면을 쓴다")
	await _drop(a)


func test_WIPE_without_a_back_texture_switches_at_once() -> void:
	var a := _app("noback", true)
	a.wipe.back_texture_override = null
	a.wipe.force_no_texture = true
	a.go("lobby")
	assert_eq(a.current_name, "lobby")
	assert_false(a.wipe.active, "뒷면이 없으면 연출 없이 전환")
	await _drop(a)


# ---------------------------------------------------------------- 전환별 연출(경로 → 그룹)

func _wipe_of(group: String) -> ScreenWipe:
	var w := ScreenWipe.new()
	_tree().root.add_child(w)
	w.size = Vector2(720, 1280)
	assert_true(w.start(0.5, null, group), "카드 뒷면이 있어 시작한다: %s" % group)
	w.set_process(false)
	return w


func _center(w: ScreenWipe) -> Vector2:
	return w.card.position + w.card.size * 0.5


func test_ROUTE_pairs_map_to_their_groups() -> void:
	assert_eq(ScreenWipe.group_for("title", "lobby"), "start")
	assert_eq(ScreenWipe.group_for("lobby", "match"), "match")
	assert_eq(ScreenWipe.group_for("result", "match"), "match")
	assert_eq(ScreenWipe.group_for("match", "result"), "result")
	assert_eq(ScreenWipe.group_for("result", "lobby"), "back")
	assert_eq(ScreenWipe.group_for("lobby", "title"), "back")
	assert_eq(ScreenWipe.group_for("stats", "title"), "slide_back", "기록 → 타이틀은 반대 방향 슬라이드")
	assert_eq(ScreenWipe.group_for("title", "stats"), "slide", "타이틀 → 기록은 슬라이드")
	assert_eq(ScreenWipe.group_for("lobby", "stats"), "match", "표에 없는 전환은 판 시작 그룹")


func test_ROUTE_each_group_enters_from_its_own_side() -> void:
	var c := Vector2(360, 640)
	var w := _wipe_of("start")
	w.seek(0.0)
	assert_true(_center(w).x < c.x - 100.0 and _center(w).y < c.y - 100.0, "시작: 왼쪽 위 대각선: %s" % str(_center(w)))
	w.free()
	w = _wipe_of("match")
	w.seek(0.0)
	assert_true(absf(_center(w).x - c.x) < 1.0 and _center(w).y < 0.0, "판 시작: 위에서 정면: %s" % str(_center(w)))
	w.free()
	w = _wipe_of("result")
	w.seek(0.0)
	assert_true(_center(w).x > 720.0 and absf(_center(w).y - c.y) < 1.0, "결과: 오른쪽에서 가로로: %s" % str(_center(w)))
	w.free()
	w = _wipe_of("back")
	w.seek(0.0)
	assert_true(absf(_center(w).x - c.x) < 1.0 and _center(w).y > 1280.0, "되돌아가기: 아래에서 위로: %s" % str(_center(w)))
	w.free()


func test_ROUTE_each_group_leaves_toward_its_own_side() -> void:
	var c := Vector2(360, 640)
	var w := _wipe_of("start")
	w.seek(0.999)
	assert_true(_center(w).x > c.x + 100.0 and _center(w).y > c.y + 100.0, "시작: 오른쪽 아래로 빠짐: %s" % str(_center(w)))
	w.free()
	w = _wipe_of("match")
	w.seek(0.999)
	assert_true(absf(_center(w).x - c.x) < 1.0 and _center(w).y < 0.0, "판 시작: 위로 걷힘: %s" % str(_center(w)))
	w.free()
	w = _wipe_of("result")
	w.seek(0.999)
	assert_true(_center(w).x < 0.0 and absf(_center(w).y - c.y) < 1.0, "결과: 왼쪽으로 빠짐: %s" % str(_center(w)))
	w.free()
	w = _wipe_of("back")
	w.seek(0.999)
	assert_true(absf(_center(w).x - c.x) < 1.0 and _center(w).y > 1280.0, "되돌아가기: 아래로 내려감: %s" % str(_center(w)))
	w.free()


func test_ROUTE_impact_strength_differs_by_group() -> void:
	var expected := {"start": 0.05, "match": 0.08, "result": 0.03, "back": 0.03}
	for g in expected:
		assert_true(absf(float(ScreenWipe.GROUPS[g]["impact"]) - float(expected[g])) < 0.0001, "충격 표: %s" % g)
	var m := _wipe_of("match")
	m.seek(0.4625)
	var match_scale: float = m.card.scale.x
	m.free()
	var b := _wipe_of("back")
	b.seek(0.4625)
	var back_scale: float = b.card.scale.x
	b.free()
	assert_true(absf(match_scale / back_scale - 1.08 / 1.03) < 0.001, "같은 순간 판 시작이 되돌아가기보다 8%%/3%% 만큼 크다: %f" % (match_scale / back_scale))


func test_ROUTE_every_group_fully_covers_at_the_hit() -> void:
	for g in ["start", "match", "result", "back"]:
		var w := _wipe_of(g)
		w.seek(0.5)
		var r := w.card_rect()
		assert_true(w.is_covered() and r.position.x <= 0.0 and r.position.y <= 0.0 and r.end.x >= 720.0 and r.end.y >= 1280.0, "친 순간 화면을 모두 가린다: %s %s" % [g, str(r)])
		w.free()


func test_ROUTE_slide_moves_the_new_screen_in_from_the_right_without_a_card() -> void:
	var a := _app("slide", true)
	a.current_name = "title"
	a.go("stats")
	var w = a.wipe
	var width: float = a.size.x if a.size.x > 0.0 else 720.0
	assert_true(w.active, "슬라이드가 돈다")
	assert_false(w.card.visible, "카드는 쓰지 않는다")
	assert_true(a.current.position.x > 0.0 and absf(a.current.position.x - width) < 1.0, "새 화면이 오른쪽 화면 밖에서 시작한다: %f" % a.current.position.x)
	assert_eq(w.blocker.mouse_filter, Control.MOUSE_FILTER_STOP, "연출 중 입력을 막는다")
	w.seek(0.5)
	assert_true(a.current.position.x > 0.0 and a.current.position.x < width, "도중에는 반쯤 들어와 있다")
	w.seek(1.0)
	assert_eq(a.current.position.x, 0.0, "끝에서 제자리에 선다")
	assert_false(w.active)
	assert_eq(w.blocker.mouse_filter, Control.MOUSE_FILTER_IGNORE, "입력이 풀린다")
	await _drop(a)


func test_ROUTE_slide_back_pushes_the_old_screen_out_to_the_right_without_a_card() -> void:
	var a := _app("slide_back", true)
	a.current_name = "stats"
	a.go("title")
	var w = a.wipe
	var width: float = a.size.x if a.size.x > 0.0 else 720.0
	assert_true(w.active, "슬라이드가 돈다")
	assert_false(w.card.visible, "카드는 쓰지 않는다")
	assert_true(a.current.position.x < 0.0, "새 화면(타이틀)이 왼쪽 밖에서 시작한다: %f" % a.current.position.x)
	assert_eq(w.z_index, 4000, "이전 화면이 새 화면 위에서 밀려 나간다")
	assert_eq(w.blocker.mouse_filter, Control.MOUSE_FILTER_STOP, "연출 중 입력을 막는다")
	w.seek(0.5)
	assert_true(w._snapshot.position.x > 0.0, "이전 화면이 오른쪽으로 밀려 나간다: %f" % w._snapshot.position.x)
	assert_true(a.current.position.x < 0.0 and a.current.position.x > -width, "새 화면이 왼쪽에서 제자리로 온다: %f" % a.current.position.x)
	w.seek(1.0)
	assert_eq(a.current.position.x, 0.0, "끝에서 제자리에 선다")
	assert_eq(w._snapshot.position.x, 0.0, "스냅샷 위치가 원래대로")
	assert_false(w.active)
	assert_eq(w.blocker.mouse_filter, Control.MOUSE_FILTER_IGNORE, "입력이 풀린다")
	await _drop(a)
