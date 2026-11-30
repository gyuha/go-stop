extends SceneTree
var a: App
var failures: Array = []
var checks := 0
var out := "/tmp/matgo-skin-qa-four"
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error(message)
func settle() -> void:
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
func shot(name: String) -> void:
	await settle()
	check(root.get_texture().get_image().save_png(out.path_join(name + ".png")) == OK, "save " + name)
func click_at(position: Vector2, touch: bool = false) -> void:
	if touch:
		for pressed in [true, false]:
			var event := InputEventScreenTouch.new()
			event.index = 0
			event.position = position
			event.pressed = pressed
			root.push_input(event, true)
			await process_frame
	else:
		var motion := InputEventMouseMotion.new()
		motion.position = position
		root.push_input(motion, true)
		for pressed in [true, false]:
			var event := InputEventMouseButton.new()
			event.position = position
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = pressed
			root.push_input(event, true)
			await process_frame
	await settle()
func verify_preview_input(popup, touch: bool = false) -> void:
	popup.content_scroll.scroll_vertical = 10000
	await settle()
	for repeat in 2:
		for key in CardSkinService.SKINS:
			var preview: Button = popup.skin_preview_buttons[key]
			check(preview.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND, "preview cursor " + key)
			check(preview.get_global_rect().size.y >= 42, "preview touch area " + key)
			# Hit the actual picture child, then edge whitespace of its full button.
			var target: Control = preview.get_child(0).get_child(repeat)
			var position := target.get_global_rect().get_center() if repeat == 0 else preview.get_global_rect().position + Vector2(3, preview.size.y * 0.5)
			await click_at(position, touch)
			check(a.wallet.get_setting("card_skin") == key and CardSkinService.current == key, "actual preview input " + key + " touch=" + str(touch))
			check(popup.selected_value("card_skin") == key and preview.button_pressed, "preview selection sync " + key)
			check(WalletService.new(a.save).get_setting("card_skin") == key, "preview selection saved " + key)
			await click_at(position, touch)
			check(popup.selected_value("card_skin") == key and preview.button_pressed, "selected preview repeat " + key)
func make_app() -> App:
	var save := SaveService.new()
	save.root = out.path_join("save/")
	DirAccess.make_dir_recursive_absolute(save.root)
	var result: App = load("res://meta/app.tscn").instantiate()
	result.autostart = false
	root.add_child(result)
	result.configure(save)
	result.audio.set_volume("BGM", 0)
	result.audio.set_volume("SFX", 0)
	result.test_seed = 7
	result.test_speed = 0
	result.test_seat_kinds = ["human", "human"]
	return result
func verify_nodes(node: Node, key: String) -> void:
	if node is CardView and node.card != null:
		check(node.texture == CardSkinService.texture(key, "51.png" if node.card.is_bomb_dummy() else "%02d.png" % (node.card.id + 1)) if node.face_up else node.texture == CardSkinService.texture(key, "back.png"), "CardView " + str(node.card_id))
	elif node.has_meta("skin_card_filename"):
		var expected := CardSkinService.texture(key, str(node.get_meta("skin_card_filename")))
		check(node.icon == expected if node is Button else node.texture == expected, "preview/deck texture")
	for child in node.get_children():
		verify_nodes(child, key)
func run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(720, 1280)
	root.title = "우리동네 맞고 · 카드 스킨 검증 (격리 저장)"
	a = make_app()
	a.wallet.set_setting("sfx", 0.35)
	a.go("title")
	await settle()
	a.current._open_options()
	await settle()
	var title = a.current
	var popup = title.options_popup
	check(popup.choice_buttons["card_skin"].size() == 4, "four options")
	popup.content_scroll.scroll_vertical = 360
	await verify_preview_input(popup)
	await shot("options-four-skins")
	for repeat in 2:
		for key in CardSkinService.SKINS:
			var b: Button = popup.choice_buttons["card_skin"][CardSkinService.SKINS.keys().find(key)]
			check(b.disabled == not CardSkinService.available(key), "availability " + key)
			if b.disabled:
				check(CardSkinService.activate(key) == "original", "incomplete deck whole-theme recovery " + key)
				continue
			b.pressed.emit()
			check(a.wallet.get_setting("card_skin") == key and CardSkinService.current == key, "title live " + key)
			check(popup.selected_value("card_skin") == key, "selected " + key)
	popup.chosen.emit("continue")
	a.go("lobby")
	await settle()
	a.start_match(Rooms.all()[0])
	await settle()
	var scr: MatchScreen = a.current
	# Keep real game controls and layout, with deterministic representative captured piles.
	var state := scr.state.duplicate_state()
	state.hands = [[], []]
	state.floor_cards = []
	state.captured = [[], []]
	var db := CardDB.load_all()
	for id in [0, 5, 16, 21, 28, 36, 42, 44]:
		state.hands[0].append(db[id])
	for id in [2, 9, 18, 25, 31, 40]:
		state.floor_cards.append(db[id])
	for id in [4, 8, 12, 20, 24, 32, 43, 46]:
		state.captured[0].append(db[id])
	for id in [1, 6, 13, 22, 29, 37, 45, 47]:
		state.captured[1].append(db[id])
	for id in [3, 7, 10, 11, 14, 15, 17, 19]:
		state.hands[1].append(db[id])
	scr.state = state
	scr.board.build_from_state(state, 0)
	scr.refresh_info()
	await settle()
	scr._on_leave_pressed()
	await settle()
	popup = scr.active_popup
	for key in CardSkinService.SKINS:
		var b: Button = popup.choice_buttons["card_skin"][CardSkinService.SKINS.keys().find(key)]
		if b.disabled:
			continue
		b.pressed.emit()
		check(a.wallet.get_setting("card_skin") == key, "match live " + key)
		verify_nodes(scr, key)
		var img: TextureRect = popup.add_card_image(db[28])
		a.apply_settings()
		check(img.texture == CardSkinService.texture(key, "29.png"), "popup card " + key)
		img.queue_free()
		popup.hide()
		await shot("game-" + key)
		popup.show()
	popup.content_scroll.scroll_vertical = 360
	await shot("game-options")
	root.size = Vector2i(360, 640)
	await settle()
	await verify_preview_input(popup, true)
	verify_nodes(scr, a.wallet.get_setting("card_skin"))
	await shot("options-narrow")
	check(popup.panel.get_global_rect().size.x <= popup.size.x, "narrow panel fits")
	popup.hide()
	await shot("game-narrow")
	root.size = Vector2i(720, 1280)
	var selected: String = a.wallet.get_setting("card_skin")
	var restart = FileAccess.open(out.path_join("restart-expected.txt"), FileAccess.WRITE)
	restart.store_string(selected)
	restart.close()
	a.queue_free()
	await process_frame
	a = make_app()
	check(a.wallet.get_setting("card_skin") == selected, "restart persists")
	check(is_equal_approx(a.wallet.get_setting("sfx"), 0.35), "existing setting preserved")
	a.wallet.profile["settings"]["card_skin"] = "night"
	a.save.write_json("profile.json", a.wallet.profile)
	a.queue_free()
	await process_frame
	a = make_app()
	check(a.wallet.get_setting("card_skin") == "original", "removed theme save repaired")
	check(is_equal_approx(a.wallet.get_setting("sfx"), 0.35), "sound preserved during removed-theme repair")
	check(not CardSkinService.available("night"), "removed theme unavailable")
	check(not DirAccess.dir_exists_absolute("res://assets/cards/skins/night"), "removed resources absent")
	check(CardSkinService.activate("missing") == "original", "missing asset key fallback")
	var fault_path := CardSkinService.path_for("hanji", "22.png")
	var valid_texture := CardSkinService.texture("hanji", "22.png")
	CardSkinService._cache[fault_path] = null
	check(CardSkinService.activate("hanji") == "original", "one failed texture whole-deck fallback")
	check(CardSkinService.texture(CardSkinService.current, "22.png") != null, "fallback card remains visible")
	CardSkinService._cache[fault_path] = valid_texture
	check(CardSkinService.activate("hanji") == "hanji", "healthy deck recovers after texture failure")
	CardSkinService.activate("original")
	var availability := {}
	for key in CardSkinService.SKINS:
		availability[key] = CardSkinService.available(key)
	var file := FileAccess.open(out.path_join("results.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks": checks, "failures": failures, "availability": availability, "render": "Native macOS Godot GL Compatibility", "save_root": out.path_join("save")}, "\t"))
	print("SKIN_VISUAL_QA checks=", checks, " failures=", failures.size(), " availability=", availability)
	a.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
