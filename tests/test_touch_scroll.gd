extends "res://tests/test_case.gd"
## 터치 스크롤: 버튼(카드)이나 행 위에서 눌러도 입력이 ScrollContainer 까지 올라가야 한다.
## (STOP 버튼이 터치를 삼키면 안드로이드에서 끌어도 스크롤되지 않는다. 헤드리스는 터치스크린이 아니라
## 실제 스크롤량은 못 재므로, 입력 도달 여부로 검증한다.)


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## 화면 좌표(뷰포트) → 창 좌표. 헤드리스 창은 64×64 라 stretch 배율을 거꾸로 적용해야 같은 곳을 누른다.
func _win(p: Vector2) -> Vector2:
	return _tree().root.get_final_transform() * p


func _drag(from_view: Vector2, to_view: Vector2) -> void:
	var from := _win(from_view)
	var to := _win(to_view)
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = from
	t.pressed = true
	Input.parse_input_event(t)
	await _tree().process_frame
	var steps := 8
	for i in range(1, steps + 1):
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = from.lerp(to, float(i) / steps)
		d.relative = (to - from) / steps
		Input.parse_input_event(d)
		await _tree().process_frame
	var r := InputEventScreenTouch.new()
	r.index = 0
	r.position = to
	r.pressed = false
	Input.parse_input_event(r)
	await _tree().process_frame


func _app() -> App:
	var save := SaveService.new()
	save.root = "user://tests/touch_scroll/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	save.delete("profile.json")
	save.delete("match.json")
	var a: App = load("res://meta/app.tscn").instantiate()
	a.autostart = false
	_tree().root.add_child(a)
	a.configure(save)
	a.boot()
	return a


func _center(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func test_TOUCH_lobby_card_drag_reaches_scroll() -> void:
	var a := _app()
	a.wallet.profile["balance"] = 30000
	var lobby: Control = a.go("lobby")
	await _tree().process_frame
	await _tree().process_frame
	var seen := [0]
	lobby.scroll.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventScreenDrag:
			seen[0] += 1)
	var p := _center(lobby.grid.get_child(0))
	await _drag(p, p - Vector2(0, 260))
	assert_true(seen[0] > 0, "카드 위에서 끈 터치가 로비 ScrollContainer 에 전달된다")
	a.queue_free()
	await _tree().process_frame


func test_TOUCH_stats_row_drag_reaches_scroll() -> void:
	var a := _app()
	for r in Rooms.all():
		a.wallet.profile["stats"]["by_room"][r["id"]] = {"games": 3, "wins": 1}
	var stats: Control = a.go("stats")
	await _tree().process_frame
	await _tree().process_frame
	var seen := [0]
	stats.rows_scroll.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventScreenDrag:
			seen[0] += 1)
	var p := _center(stats.rows_scroll)
	await _drag(p, p - Vector2(0, 200))
	assert_true(seen[0] > 0, "전적 행 위에서 끈 터치가 ScrollContainer 에 전달된다")
	a.queue_free()
	await _tree().process_frame


func test_TOUCH_lobby_tap_still_selects() -> void:
	var a := _app()
	a.wallet.profile["balance"] = 30000
	var lobby: Control = a.go("lobby")
	await _tree().process_frame
	await _tree().process_frame
	var card: Control = lobby.grid.get_child(1)
	var p := _center(card)
	await _drag(p, p)
	assert_eq(lobby.selected_id, card.room["id"], "짧게 탭하면 선택")
	a.queue_free()
	await _tree().process_frame
