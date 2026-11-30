extends "res://tests/test_case.gd"
## 게임 화면 배치: 720×1280 기준 화면을 창이 더 넓으면 가운데에, 더 높으면 맨 위에 놓는다. 상단 바 색 띠가 창 너비로 이어진다.


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _open(win: Vector2) -> Array:
	var holder := Control.new()
	holder.size = win
	_tree().root.add_child(holder)
	var scr: MatchScreen = load("res://game/match_screen.tscn").instantiate()
	holder.add_child(scr)
	scr.setup({"seed": 5, "dealer": 0, "seat_kinds": ["human", "npc:1"], "speed": 0.0})
	await _tree().process_frame
	return [holder, scr]


func _close(h: Control) -> void:
	h.queue_free()
	await _tree().process_frame


func test_FIT_base_size_has_no_offset() -> void:
	var o := await _open(Vector2(720, 1280))
	assert_eq(o[1].stage.position, Vector2.ZERO)
	assert_eq(o[1].top_bar.size.y, LayoutSpec.TOPBAR_H)
	await _close(o[0])


func test_FIT_wide_window_centers_stage() -> void:
	var o := await _open(Vector2(1008, 1280))
	var scr: MatchScreen = o[1]
	assert_eq(scr.stage.position, Vector2(144, 0), "남는 폭 288 을 양쪽에 144씩")
	assert_eq(scr.top_bar.get_global_rect().position.x, 144.0, "상단 바도 가운데")
	assert_eq(scr._bar_fill.size.x, 1008.0, "바 색 띠는 창 전체 너비")
	var hand: Array = scr.board.zone_ids(GameEvent.Zone.HAND, 0)
	var left := 99999.0
	var right := 0.0
	for id in hand:
		var r: Rect2 = scr.board.views[id].get_global_rect()
		left = minf(left, r.position.x)
		right = maxf(right, r.end.x)
	assert_true(absf((left + right) * 0.5 - 504.0) <= 8.0, "손패가 창 가운데 (%.0f~%.0f)" % [left, right])
	await _close(o[0])


func test_FIT_tall_window_pins_stage_to_top() -> void:
	# 높은 창에서는 판을 가운데에 띄우지 않고 맨 위에 붙인다. 남는 높이는 구역 간격으로 쓴다(tests/test_tall_layout.gd).
	var o := await _open(Vector2(720, 1600))
	assert_eq(o[1].stage.position, Vector2.ZERO)
	assert_eq(o[1]._bar_fill.position, Vector2.ZERO, "바 색 띠는 화면 맨 위부터")
	assert_eq(o[1]._bar_fill.size.y, LayoutSpec.TOPBAR_H, "안전 영역이 없으면 상단 바 높이 그대로")
	await _close(o[0])


func test_FIT_resize_updates_position() -> void:
	var o := await _open(Vector2(720, 1280))
	o[0].size = Vector2(1000, 1280)
	await _tree().process_frame
	o[1].size = Vector2(1000, 1280)  # 홀더가 자식 크기를 안 바꾸는 경우를 대비해 직접 맞춘다
	await _tree().process_frame
	assert_eq(o[1].stage.position.x, 140.0)
	await _close(o[0])
