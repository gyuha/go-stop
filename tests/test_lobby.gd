extends "res://tests/test_case.gd"
## 캐릭터 선택 화면(meta/lobby.gd): 3열 카드 그리드 + 상세 패널 + 대결 시작.

const SaveSvc := preload("res://services/save_service.gd")


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _app(balance: int = 80000, last_room: String = "") -> App:
	var save := SaveService.new()
	save.root = "user://tests/lobby_%d/" % balance
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	save.delete("profile.json")
	save.delete("match.json")
	var a: App = load("res://meta/app.tscn").instantiate()
	a.autostart = false
	_tree().root.add_child(a)
	a.configure(save)
	a.boot()
	a.wallet.profile["balance"] = balance
	if last_room != "":
		a.wallet.remember_room(last_room)
	a.go("lobby")
	return a


func _done(a: App) -> void:
	a.queue_free()
	await _tree().process_frame


func test_LOBBY_cards_15() -> void:
	var a := _app()
	var lobby: Control = a.current
	assert_eq(lobby.room_buttons.size(), 15)
	assert_eq(lobby.grid.get_child_count(), 15)
	assert_eq(lobby.grid.columns, 3)
	for i in range(1, 16):
		assert_true(lobby.room_buttons.has("lv%d" % i), "lv%d" % i)
	await _done(a)


func test_LOBBY_card_content() -> void:
	var a := _app()
	for r in Rooms.all():
		var c: CharacterCard = a.current.room_buttons[r["id"]]
		assert_eq(c.name_label.text, str(r["name"]))
		assert_eq(c.level_label.text, "Lv.%d" % int(r["level"]))
		assert_not_null(c.portrait.texture, "%s 그림" % r["id"])
		assert_eq(c.portrait.texture.resource_path, r["avatar"], "작은 그림을 쓴다")
		if not c.locked:
			assert_true(c.stake_label.text.contains("점당"), "열린 카드는 점당")
	await _done(a)


func test_LOBBY_locked_cards_dim_and_marked() -> void:
	var a := _app(80000)
	var lobby: Control = a.current
	for i in range(1, 8):
		var c: CharacterCard = lobby.room_buttons["lv%d" % i]
		assert_false(c.locked, "lv%d 열림" % i)
		assert_eq(c.portrait.modulate.a, 1.0, "열린 카드는 선명")
		assert_false(c.lock_label.visible)
	for i in range(8, 16):
		var c: CharacterCard = lobby.room_buttons["lv%d" % i]
		assert_true(c.locked, "lv%d 잠김" % i)
		assert_true(c.portrait.modulate.a < 0.5 and c.frame.modulate.a < 0.5 and c.name_label.modulate.a < 0.5, "잠긴 카드는 흐리다(0.45)")
		assert_true(c.lock_label.visible and c.lock_label.text == "잠김", "잠김 표시")
		assert_true(c.stake_label.text.contains("입장"), "입장금 표시")
		assert_false(c.disabled, "잠겨도 탭해서 살펴볼 수 있다")
	await _done(a)


func test_LOBBY_select_shows_detail() -> void:
	var a := _app()
	var lobby: Control = a.current
	lobby.select("lv9")
	var r := Rooms.by_id("lv9")
	assert_eq(lobby.selected_id, "lv9")
	assert_eq(lobby.detail_name.text, str(r["name"]))
	assert_eq(lobby.detail_level.text, "Lv.9")
	assert_eq(lobby.detail_archetype.text, str(r["grade"]))
	assert_true(lobby.detail_line.text.contains(str(r["signature_line"])))
	assert_eq(lobby.detail_portrait.texture.resource_path, r["portrait"], "큰 그림")
	assert_eq(lobby.point_value.text, "600냥", "점당")
	assert_eq(lobby.entry_value.text, "300,000냥", "입장료")
	await _done(a)


func test_LOBBY_detail_follows_selection() -> void:
	var a := _app()
	var lobby: Control = a.current
	assert_eq(lobby.selected_id, "lv1", "처음엔 첫 캐릭터")
	assert_eq(lobby.detail_name.text, str(Rooms.by_id("lv1")["name"]))
	lobby.room_buttons["lv4"].pressed.emit()
	assert_eq(lobby.detail_name.text, str(Rooms.by_id("lv4")["name"]), "카드를 탭하면 상세가 따라 바뀐다")
	for k in lobby.room_buttons:
		assert_eq((lobby.room_buttons[k] as CharacterCard).selected, k == "lv4", "선택 표시는 하나만 %s" % k)
	lobby.room_buttons["lv2"].pressed.emit()
	assert_eq(lobby.detail_name.text, str(Rooms.by_id("lv2")["name"]))
	await _done(a)


func test_LOBBY_locked_start_disabled() -> void:
	var a := _app(80000)
	var lobby: Control = a.current
	lobby.select("lv8")
	assert_true(lobby.start_button.disabled, "입장금이 모자라면 시작 불가")
	assert_true(lobby.deficit_label.visible and lobby.deficit_label.text.contains("모자라"), "얼마나 모자란지")
	lobby.start_button.pressed.emit()
	assert_eq(a.current_name, "lobby", "눌러도 시작되지 않는다")
	lobby.select("lv7")
	assert_false(lobby.start_button.disabled)
	await _done(a)


func test_LOBBY_start_launches_chosen_character() -> void:
	var a := _app()
	a.test_seat_kinds = []
	a.test_speed = 0.0
	a.test_seed = 1234  # 고정 시드(무작위 시드가 총통 등 즉시 끝나는 판이면 화면이 결과로 넘어간다)
	var lobby: Control = a.current
	lobby.select("lv6")
	lobby.start_button.pressed.emit()
	assert_eq(a.room["id"], "lv6", "고른 캐릭터의 방으로 시작")
	assert_eq(a.current_name, "match")
	await _done(a)


func test_LOBBY_match_uses_character_name() -> void:
	for pair in [["lv1", 1], ["lv5", 1], ["lv6", 2], ["lv10", 2], ["lv11", 3], ["lv15", 3]]:
		var a := _app(20_000_000)
		a.test_speed = 0.0
		a.test_seed = 1234  # 고정 시드: 시작하자마자 끝나는 판(총통 등)이 걸리면 화면이 결과로 넘어가 버린다
		a.current.select(pair[0])
		a.current.start_button.pressed.emit()
		assert_eq(a.current_name, "match", "%s 로 시작" % pair[0])
		var scr = a.current
		var r := Rooms.by_id(pair[0])
		assert_eq(scr._names[1], str(r["name"]), "상대 이름은 캐릭터 이름 (%s)" % pair[0])
		var npc = scr.match_controller.controllers[1]
		assert_eq(npc.level, pair[1], "%s 의 실제 NPC 레벨(구간 매핑)" % pair[0])
		await _done(a)


func test_LOBBY_scrolls() -> void:
	var a := _app()
	var lobby: Control = a.current
	await _tree().process_frame
	assert_true(lobby.grid.get_parent() == lobby.scroll and lobby.scroll is ScrollContainer, "그리드는 스크롤 안")
	assert_true(lobby.grid.get_combined_minimum_size().y > lobby.scroll.size.y, "내용이 보이는 높이보다 길다(스크롤됨): %s vs %s" % [lobby.grid.get_combined_minimum_size().y, lobby.scroll.size.y])
	await _done(a)


func test_LOBBY_selection_uses_exact_frame_contour() -> void:
	var a := _app()
	var lobby: Control = a.current
	var c: CharacterCard = lobby.room_buttons["lv1"]
	assert_true(c.outline.visible)
	assert_true(c.selection_badge.visible and c.selection_label.visible)
	assert_eq(c.selection_label.text, "선택")
	assert_true(c.level_label.get_rect().end.x <= c.selection_badge.position.x)
	assert_true(c.selection_badge.get_rect().end.x <= c.lock_label.position.x)
	assert_true(c.selection_badge.get_rect().end.y <= c.portrait.position.y)
	assert_eq(c.outline.texture, c.frame.texture, "selection derives from actual artwork contour")
	assert_eq(c.outline.position, c.frame.position)
	assert_eq(c.outline.size, c.frame.size)
	assert_eq(c.outline.stretch_mode, c.frame.stretch_mode)
	assert_not_null(c.outline.material)
	c.set_selected(false)
	assert_false(c.outline.visible, "deselection removes emphasis completely")
	assert_false(c.selection_badge.visible or c.selection_label.visible)
	lobby.room_buttons["lv2"].pressed.emit()
	assert_false(c.outline.visible)
	assert_true(lobby.room_buttons["lv2"].outline.visible)
	lobby.room_buttons["lv9"].pressed.emit()
	var locked_card: CharacterCard = lobby.room_buttons["lv9"]
	assert_true(locked_card.locked and locked_card.selected)
	assert_true(locked_card.selection_badge.visible and locked_card.lock_label.visible)
	assert_eq(locked_card.selection_badge.modulate.a, 1.0)
	assert_true(locked_card.outline.visible, "locked card remains inspectable with visible selection")
	assert_eq(locked_card.outline.modulate.a, 1.0, "lock fade does not hide selection")
	assert_true(locked_card.frame.modulate.a < 0.5)
	assert_false(lobby.room_buttons["lv2"].outline.visible)
	await _done(a)


func test_LOBBY_selection_bounds_on_portrait_resize() -> void:
	var tree := _tree()
	var holder := Control.new()
	holder.size = Vector2(540, 960)
	tree.root.add_child(holder)
	var a := _app()
	a.reparent(holder)
	for viewport_size in [Vector2(540,960), Vector2(720,960), Vector2(1110,1280)]:
		holder.size = viewport_size
		await tree.process_frame
		var lobby: Control = a.current
		lobby.call("_fit")
		for c in lobby.room_buttons.values():
			assert_eq(c.outline.get_global_rect(), c.frame.get_global_rect(), "same contour at every aspect ratio")
		lobby.scroll.scroll_vertical = 300
		await tree.process_frame
		assert_true(lobby.scroll.clip_contents, "both layers share scroll clipping")
		lobby.room_buttons["lv9"].pressed.emit()
		assert_true(lobby.room_buttons["lv9"].outline.visible)
	holder.queue_free()
	await tree.process_frame


# ---------------------------------------------------------------- 마지막에 플레이한 상대

## 카드가 보이는 사각형(그리드 스크롤 안) 안에 완전히 들어와 있는가.
func _card_visible(lobby: Control, id: String) -> bool:
	var c: CharacterCard = lobby.room_buttons[id]
	var top: float = c.position.y - float(lobby.scroll.scroll_vertical)
	return top >= -0.5 and top + c.size.y <= lobby.scroll.size.y + 0.5


func test_LOBBY_opens_on_last_played_opponent_scrolled_into_view() -> void:
	var a := _app(80000, "lv7")  # lv7 은 셋째 줄이라 스크롤해야 보인다
	await _tree().process_frame
	await _tree().process_frame
	var lobby: Control = a.current
	assert_eq(lobby.selected_id, "lv7", "마지막에 플레이한 상대가 처음부터 선택돼 있다")
	assert_true((lobby.room_buttons["lv7"] as CharacterCard).selected, "선택 표시(테두리·배지)")
	assert_eq(lobby.detail_name.text, str(Rooms.by_id("lv7")["name"]), "상세 패널도 그 상대")
	assert_true(lobby.scroll.scroll_vertical > 0, "스크롤이 내려가 있다")
	assert_true(_card_visible(lobby, "lv7"), "선택한 카드가 보이는 영역 안에 완전히 들어온다")
	assert_false(lobby.start_button.disabled, "입장 가능하면 바로 시작할 수 있다")
	await _done(a)


func test_LOBBY_without_last_opponent_starts_on_first_card() -> void:
	var a := _app()
	await _tree().process_frame
	await _tree().process_frame
	var lobby: Control = a.current
	assert_eq(lobby.selected_id, "lv1", "기록이 없으면 첫 캐릭터")
	assert_eq(lobby.scroll.scroll_vertical, 0, "스크롤은 맨 위")
	await _done(a)


func test_LOBBY_unknown_last_opponent_falls_back_to_first_card() -> void:
	var a := _app()
	a.wallet.profile["last_room"] = "lv99"  # 옛 저장·손상된 값
	a.go("lobby")
	await _tree().process_frame
	await _tree().process_frame
	assert_eq(a.current.selected_id, "lv1", "모르는 상대면 첫 캐릭터로")
	await _done(a)


func test_LOBBY_locked_last_opponent_is_still_selected() -> void:
	# 판돈을 잃어 마지막 상대의 입장금에 못 미쳐도 그 상대를 고른 채로 열고, 입장금 부족을 보여 준다.
	var a := _app(2500, "lv5")
	await _tree().process_frame
	await _tree().process_frame
	var lobby: Control = a.current
	assert_eq(lobby.selected_id, "lv5")
	assert_true(lobby.start_button.disabled and lobby.deficit_label.visible, "입장금이 모자라면 시작 불가 + 부족 금액 표시")
	assert_true(_card_visible(lobby, "lv5"), "잠긴 상대도 보이도록 스크롤한다")
	await _done(a)


func test_LOBBY_duplicate_start_does_not_launch_two_matches() -> void:
	var a := _app()
	a.test_seed = 1234
	a.test_speed = 0.0
	var lobby: Control = a.current
	lobby._start()
	var first = a.current
	lobby._start()
	assert_true(a.current == first)
	assert_eq(a.game_no, 1)
	await _done(a)


func test_LOBBY_balance_extremes_preserve_exact_readable_amount() -> void:
	var a := _app()
	var lobby: Control = a.current
	for amount in [0, 38970, 15000000, 1234567890, 9223372036854775807]:
		a.wallet.profile["balance"] = amount
		lobby.refresh()
		assert_eq(lobby.balance_exact.text, UI.money(amount) + "냥")
		var font: Font = lobby.balance_label.get_theme_font("font")
		var font_size: int = lobby.balance_label.get_theme_font_size("font_size")
		assert_true(font_size >= 75)
		assert_true(font.get_string_size(lobby.balance_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= 486.0)
		assert_true(lobby.balance_exact.get_theme_font("font").get_string_size(lobby.balance_exact.text, HORIZONTAL_ALIGNMENT_LEFT, -1, lobby.balance_exact.get_theme_font_size("font_size")).x <= 498.0)
	await _done(a)


func test_LOBBY_inset_and_portrait_shapes_keep_controls_separate() -> void:
	var a := _app()
	var lobby: Control = a.current
	for dimensions in [Vector2(360, 640), Vector2(412, 915), Vector2(600, 960)]:
		var available := Rect2(Vector2(0, 48), dimensions - Vector2(0, 72))
		lobby._fit_available(available)
		for control in [lobby.back_button, lobby.recharge_button, lobby.wallet_panel, lobby.scroll, lobby.detail_panel, lobby.start_button]:
			assert_true(available.encloses(control.get_global_rect()), "safe area 안에 배치")
		assert_false(lobby.scroll.get_global_rect().intersects(lobby.detail_panel.get_global_rect()))
		assert_false(lobby.detail_panel.get_global_rect().intersects(lobby.start_button.get_global_rect()))
		assert_false(lobby.detail_portrait.get_global_rect().intersects(lobby.detail_name.get_global_rect()))
		assert_false(lobby.detail_portrait.get_global_rect().intersects(lobby.point_value.get_global_rect()))
		assert_false(lobby.detail_portrait.get_global_rect().intersects(lobby.entry_value.get_global_rect()))
	await _done(a)


func test_LOBBY_every_entry_value_fits_without_wrapping() -> void:
	var a := _app()
	var lobby: Control = a.current
	for room in Rooms.all():
		lobby.select(room.id)
		for label in [lobby.point_value, lobby.entry_value]:
			var font: Font = label.get_theme_font("font")
			assert_true(font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x <= label.size.x)
			assert_eq(label.autowrap_mode, TextServer.AUTOWRAP_OFF)
	await _done(a)


func _panel_source_coordinate(value: float, target_length: float, source_length: float) -> float:
	var margin := 48.0
	if value < margin:
		return value
	if value > target_length - margin:
		return source_length - (target_length - value)
	return margin + (value - margin) * (source_length - 2 * margin) / (target_length - 2 * margin)


func test_LOBBY_scroll_rail_stays_on_actual_teal_pixels_for_full_path() -> void:
	var a := _app()
	var lobby: Control = a.current
	await _tree().process_frame
	await _tree().process_frame
	var image: Image = lobby.grid_panel.texture.get_image()
	for dimensions in [Vector2(360, 640), Vector2(412, 915), Vector2(600, 960)]:
		lobby._fit_available(Rect2(Vector2(0, 48), dimensions - Vector2(0, 72)))
		for offset in range(0, 2001, 100):
			lobby.scroll.scroll_vertical = offset
			lobby._update_thumb()
			var rail := Rect2(lobby.scroll_track.position, lobby.scroll_track.size)
			var thumb := Rect2(lobby.scroll_thumb.position, lobby.scroll_thumb.size)
			assert_true(rail.encloses(thumb), "全스크롤에서 막대는 트랙 안")
			for point in [rail.position, Vector2(rail.end.x - 1, rail.position.y), rail.end - Vector2.ONE, Vector2(rail.position.x, rail.end.y - 1)]:
				var local: Vector2 = point - lobby.grid_panel.position
				var x := int(_panel_source_coordinate(local.x, lobby.grid_panel.size.x, image.get_width()))
				var y := int(_panel_source_coordinate(local.y, lobby.grid_panel.size.y, image.get_height()))
				var pixel := image.get_pixel(x,y)
				assert_true(pixel.a > 0.9 and pixel.g > pixel.r * 1.4 and pixel.b > pixel.r * 1.2, "막대 모서리는 실제 청록 내부 픽셀")
	assert_false(lobby.heading_label.visible)
	assert_true(lobby.recharge_button.size.x >= 375 and lobby.recharge_button.size.y >= 165)
	assert_true(lobby.balance_label.position.x + lobby.balance_label.size.x < lobby.recharge_button.position.x)
	await _done(a)


func test_LOBBY_minjun_skeleton_selection_lifecycle() -> void:
	var a := _app()
	var lobby: Control = a.current
	lobby.select("lv1")
	var card: CharacterCard = lobby.room_buttons["lv1"]
	var rig: CharacterPortrait = card.portrait_animation
	assert_not_null(rig)
	assert_true(rig.playing and lobby.portrait_animation.playing)
	assert_eq(rig.skeleton.get_bone_count(), 4)
	rig._process(0.8)
	assert_true(absf(rig.torso.rotation) > 0.01, "선택된 민준의 실제 뼈가 움직인다")
	var time := rig.elapsed
	lobby.select("lv1")
	assert_eq(rig.elapsed, time, "같은 상대를 새로고침해도 애니메이션이 끊기지 않는다")
	lobby.select("lv2")
	assert_false(rig.playing)
	assert_true(lobby.portrait_animation.playing)
	assert_false(rig.is_processing())
	assert_eq(card.portrait.self_modulate.a, 1.0)
	assert_eq(rig.torso.transform, rig.torso.rest)
	assert_eq(lobby.detail_portrait.self_modulate.a, 0.0)
	lobby.select("lv1")
	assert_true(rig.playing and lobby.portrait_animation.playing)
	assert_eq(rig.elapsed, 0.0)
	await _done(a)


func test_LOBBY_minjun_selection_before_entering_tree() -> void:
	var portrait := TextureRect.new()
	portrait.size = Vector2(252, 228)
	portrait.texture = load("res://assets/avatars/ui/min_jun.webp")
	var rig := CharacterPortrait.attach(portrait, "min_jun")
	rig.set_playing(true)
	_tree().root.add_child(portrait)
	assert_true(rig.playing and rig.visible)
	assert_eq(portrait.self_modulate.a, 0.0)
	rig._process(0.8)
	assert_true(absf(rig.torso.rotation) > 0.01)
	portrait.queue_free()
	await _tree().process_frame


func test_LOBBY_all_character_skeletons_and_weights() -> void:
	var a := _app()
	var lobby: Control = a.current
	for room in Rooms.all():
		lobby.select(room.id)
		var rig: CharacterPortrait = lobby.portrait_animation
		assert_eq(rig.character_id, room.character)
		assert_eq(rig.mesh.texture, lobby.detail_portrait.texture)
		assert_true(rig.playing)
		rig._process(0.8)
		assert_true(absf(rig.torso.rotation) > 0.005, room.character + " 뼈 이동")
		for id in lobby.room_buttons:
			var card: CharacterCard = lobby.room_buttons[id]
			assert_eq(card.portrait_animation.playing, id == room.id, "선택한 카드만 재생")
		for vertex in range(rig.mesh.polygon.size()):
			var total := 0.0
			for bone in range(rig.mesh.get_bone_count()):
				var weight := rig.mesh.get_bone_weights(bone)[vertex]
				assert_true(weight >= -0.00001 and weight <= 1.00001)
				total += weight
			assert_true(is_equal_approx(total, 1.0), "가중치 합은 1")
		var selected_card: CharacterCard = lobby.room_buttons[room.id]
		assert_eq(selected_card.portrait_animation.mesh.texture, selected_card.portrait.texture)
		assert_eq(selected_card.portrait_animation.mesh.uv[-1], selected_card.portrait.texture.get_size())
	await _done(a)
