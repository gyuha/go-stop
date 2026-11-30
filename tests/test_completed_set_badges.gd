extends "res://tests/test_case.gd"

const B := preload("res://tests/support/deck_builder.gd")


func test_COMPLETED_three_ribbons_fit_and_wrap_without_overlap() -> void:
	var badges := CompletedSetBadges.new()
	Engine.get_main_loop().root.add_child(badges)
	for width in [170.0, 136.0]:
		badges.setup(["chodan", "hongdan", "cheongdan"], width)
		assert_eq(badges.get_child_count(), 3)
		assert_eq(badges.get_child(0).text, "홍단")
		assert_eq(badges.get_child(1).text, "청단")
		assert_eq(badges.get_child(2).text, "초단")
		for a in badges.get_children():
			assert_true(a.position.x + a.size.x <= width, "label stays in captured group")
			for b in badges.get_children():
				if a != b:
					assert_false(a.get_rect().intersects(b.get_rect()), "completed labels never overlap")
		assert_eq(badges.get_child(2).position.y, 0.0 if width == 170.0 else 30.0)
	badges.free()


func test_COMPLETED_both_seats_refresh_upgrade_and_tall_layout() -> void:
	var screen := MatchScreen.new()
	Engine.get_main_loop().root.add_child(screen)
	screen.build_ui()
	screen.state = B.make([[42], [38]], [], [], {"captured": [[0, 8, 28, 1, 5, 9, 21, 33, 37, 13, 17, 25], [4, 12, 29]]})
	screen.board.build_from_state(screen.state, 0)
	screen.refresh_info()
	assert_eq(screen.completed_badges.size(), 3, "my lights/ribbons and opponent godori")
	assert_eq(screen.stage.get_node("CompletedSets_0_2").get_child_count(), 3)
	assert_eq(screen.stage.get_node("CompletedSets_1_1").get_child(0).text, "고도리")
	var original_y: float = screen.stage.get_node("CompletedSets_0_2").position.y
	screen.state.captured[0].append_array(B.cards([40]))
	screen.refresh_info()
	assert_eq(screen.stage.get_node("CompletedSets_0_0").get_child(0).text, "사광", "old light tier replaced")
	assert_eq(screen.completed_badges.size(), 3, "refresh does not accumulate badges")
	screen.layout_offsets["bottom"] = float(screen.layout_offsets["bottom"]) + 100.0
	screen.refresh_hints()
	assert_eq(screen.stage.get_node("CompletedSets_0_2").position.y, original_y + 100.0)
	screen.state.captured[0].clear()
	screen.refresh_info()
	assert_eq(screen.completed_badges.size(), 1, "new deal removes stale completions")
	screen.free()
