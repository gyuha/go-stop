extends "res://tests/test_case.gd"

func test_TITLE_wide_layout_and_resize_restore() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var holder := Control.new()
	holder.size = Vector2(540, 960)
	tree.root.add_child(holder)
	var title: Control = load("res://meta/title.tscn").instantiate()
	holder.add_child(title)
	title.setup({})
	assert_eq(title.characters.size(), 5)
	for viewport_size in [Vector2(540, 960), Vector2(720, 960), Vector2(1110, 1280), Vector2(540, 960)]:
		holder.size = viewport_size
		await tree.process_frame
		title.call("_fit")
		var viewport_rect := Rect2(Vector2.ZERO, viewport_size)
		for button in [title.start_button, title.stats_button]:
			var r: Rect2 = button.get_global_rect()
			assert_true(viewport_rect.encloses(r), "button stays inside viewport %s" % viewport_size)
			assert_true(r.size.y >= 44.0, "touch height >=44px")
		if title.title_layout_mode != "portrait":
			assert_false(title.start_button.get_global_rect().intersects(title.stats_button.get_global_rect()))
		var stats_rect: Rect2 = title.stats_button.get_global_rect()
		assert_true(absf(stats_rect.get_center().x - viewport_size.x * 0.5) <= 1.5, "전적 버튼은 가운데 %s" % viewport_size)
		assert_true(viewport_rect.encloses(title.labels["disclaimer"].get_global_rect()), "disclaimer inside viewport")
		for card in title.characters:
			assert_false(card.get_parent().clip_contents, "no hard crop at any supported portrait size")
			assert_eq(card.stretch_mode, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		for visible_rect in title.character_visible_rects.values():
			assert_true(title.hero_rect.grow(0.01).encloses(visible_rect), "actual visible body fits hero")
		var heads: Array = title.character_face_widths.values()
		assert_true(float(heads.max()) / float(heads.min()) < 1.15, "face scales stay balanced across poses")

		assert_true(viewport_rect.encloses(title.logo.get_global_rect()), "logo inside viewport")
	assert_eq(title.title_layout_mode, "portrait")
	assert_true(is_equal_approx(title.stage.scale.x, 0.5))
	holder.queue_free()
	await tree.process_frame
