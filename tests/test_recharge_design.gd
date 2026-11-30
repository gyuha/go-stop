extends "res://tests/test_case.gd"

func test_recharge_design_layout_and_reentry() -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var holder := Control.new()
	tree.root.add_child(holder)
	var p = load("res://meta/recharge_popup.tscn").instantiate()
	holder.add_child(p)
	var data := {"quote": Recharge.quote(30000, true, 2, 2, false)}
	var got := []
	p.chosen.connect(func(v: Variant) -> void: got.append(v))
	for dimensions in [Vector2(540,960), Vector2(720,1600), Vector2(1110,1280)]:
		holder.size = dimensions
		p.open(data)
		for frame in 8: await tree.process_frame
		assert_true(Rect2(Vector2.ZERO, dimensions).encloses(p.panel.get_global_rect()))
		assert_true(p.mascot.texture != null)
		assert_true(p.all_text().contains("받을 금액"))
		assert_true(p.buttons[0].size.y >= 81)
	p.buttons[0].pressed.emit()
	p.buttons[0].pressed.emit()
	p.buttons[1].pressed.emit()
	assert_eq(got, ["claim"], "진행 중 중복 선택 차단")
	assert_true(p.buttons[0].disabled)
	p.open(data)
	assert_false(p.buttons[0].disabled, "다시 열면 버튼 복구")
	p.buttons[1].pressed.emit()
	assert_eq(got, ["claim", "close"])
	p.open({"quote": Recharge.quote(30000, true, Recharge.DAILY_LIMIT, 2, false)})
	p.buttons[0].pressed.emit()
	assert_eq(got, ["claim", "close"], "비활성 합성 입력 무시")
	holder.queue_free()
	await tree.process_frame
