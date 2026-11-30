extends SceneTree
## 실제 NpcController → MatchController → RuleEngine → Presenter → MatchScreen 렌더.
const F := preload("res://tests/support/combo_fixture.gd")
const O := preload("res://tests/support/opponent_effect_fixture.gd")
const FORMATS := [Vector2i(360, 640), Vector2i(412, 915), Vector2i(600, 960)]
var directory := "res://docs/ui-shots/opponent-effect"
var movie := false
var errors: Array[String] = []
var shots := 0
var captures := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--movie":
			movie = true
		elif args[i] == "--save" and i + 1 < args.size():
			directory = args[i + 1]
	await _run()


func _cases() -> Array[String]:
	var cases: Array[String] = []
	for count in range(1, 10):
		cases.append("go%d" % count)
	cases.append("stop")
	for key in F.IDS:
		cases.append(key)
	return cases


func _screen(tag: String) -> MatchScreen:
	var screen := MatchScreen.new()
	root.add_child(screen)
	screen.build_ui()
	var state: GameState
	var npc: NpcController
	if tag.begins_with("go") and tag != "godori":
		state = O.go_state(int(tag.trim_prefix("go")))
		npc = O.go_npc(state)
	elif tag == "stop":
		state = O.stop_state()
		npc = NpcController.new(2, GameRng.new(1))
	else:
		state = F.state(tag, 1)
		npc = NpcController.new(2, GameRng.new(80))
	if npc == null:
		errors.append(tag + " actual NPC policy returned no fixture")
	screen.state = state
	screen.show_result = false
	screen.room = Rooms.by_id("lv5")
	screen.top_bar.setup(screen.room, 5)
	screen.my_balance = 12300
	screen.board.speed = 0.0
	screen.presenter.speed = 0.0
	screen.board.build_from_state(state, 0)
	screen.presenter.prime(state)
	screen.match_controller.start(state, [PlayerController.new(), npc], screen.presenter)
	screen.match_controller.speed = 0.0
	# 해당 실제 NPC 액션 하나의 결과를 검토하고 다음 결정에서 멈추는 녹화 판이다.
	screen.match_controller.played.connect(func(_state: GameState) -> void: screen.match_controller.controllers[1] = PlayerController.new())
	screen.refresh_info()
	for i in 4:
		await process_frame
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	screen.board.speed = 1.0 if movie else 0.0
	screen.presenter.speed = 1.0 if movie else 0.2
	if not movie:
		screen.presenter.event_started.connect(func(_i: int, event: GameEvent) -> void:
			# 카드 이동은 즉시 완료하고 실제 SCORE/GO/END에서 기본 크기 연출을 캡처한다.
			screen.board.speed = 1.0 if event.kind in [GameEvent.Kind.SCORE, GameEvent.Kind.GO, GameEvent.Kind.END] else 0.0)
	return screen


func _snap(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(directory.path_join(name + ".png")) != OK:
		errors.append("save: " + name)
	shots += 1


func _capture(screen: MatchScreen, tag: String, prefix: String) -> void:
	var combo := F.IDS.has(tag)
	var effect: Control = screen.combo_effect if combo else screen.go_effect
	var tween: Tween = screen.combo_effect._tween if combo else screen.go_effect._tween
	if tween == null:
		errors.append(tag + " effect missing")
		captures += 1
		return
	tween.pause()
	tween.custom_step(0.12 + (ComboCatalog.LETTERS[tag].size() - 1) * ComboEffect.STAGGER if combo else 0.23)
	_bounds(screen, tag)
	await _snap(prefix + "_peak")
	tween.custom_step(0.30)
	_bounds(screen, tag)
	await _snap(prefix + "_landed")
	captures += 1


func _bounds(screen: MatchScreen, tag: String) -> void:
	var nodes: Array = screen.combo_effect.glyphs if F.IDS.has(tag) else [screen.go_effect.number, screen.go_effect.go, screen._event_seat_label]
	for node in nodes:
		if not node.is_visible_in_tree():
			continue
		var transform: Transform2D = node.get_global_transform_with_canvas()
		for corner in [Vector2.ZERO, Vector2(node.size.x, 0), node.size, Vector2(0, node.size.y)]:
			var at: Vector2 = transform * corner
			if at.x < 0 or at.y < 0 or at.x > root.get_visible_rect().size.x or at.y > root.get_visible_rect().size.y:
				errors.append(tag + " outside viewport " + str(at))
	if F.IDS.has(tag):
		if screen.board.combo_anchor(tag, 1).y != LayoutSpec.OPP_CAP_Y:
			errors.append(tag + " wrong seat/group")
		if screen._banner_rect.visible:
			errors.append(tag + " central banner used")
	elif not screen._event_seat_label.text.begins_with("상대 · "):
		errors.append(tag + " missing opponent caption")


func _announce(screen: MatchScreen, actual: String, expected: String, prefix: String, seen: Array) -> void:
	seen.append(actual)
	if actual != expected:
		errors.append("expected %s but actual NPC announced %s" % [expected, actual])
	if movie:
		print("OPP_MOVIE tag=%s frame=%d" % [actual, Engine.get_process_frames()])
	else:
		_capture(screen, actual, prefix)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("OPP_RENDER real display required")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(directory)
	root.content_scale_size = Vector2i(720, 1280)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var audio := AudioService.new()
	root.add_child(audio)
	audio.set_volume("SFX", 0.55)
	var formats := [Vector2i(360, 640)] if movie else FORMATS
	for dimensions in formats:
		root.size = dimensions
		for tag in _cases():
			var screen := await _screen(tag)
			var seen := []
			var prefix := "%dx%d_%s" % [dimensions.x, dimensions.y, tag]
			var before_captures := captures
			screen.presenter.go_announced.connect(func(count: int, seat: int) -> void:
				if seat != 1:
					errors.append("go wrong seat")
				_announce(screen, "go%d" % count, tag, prefix, seen))
			screen.presenter.stop_announced.connect(func(seat: int) -> void:
				if seat != 1:
					errors.append("stop wrong seat")
				_announce(screen, "stop", tag, prefix, seen))
			screen.presenter.combo_announced.connect(func(key: String, seat: int) -> void:
				if seat != 1:
					errors.append(key + " wrong seat")
				_announce(screen, key, tag, prefix, seen))
			await screen.match_controller.run()
			if seen != [tag]:
				errors.append(tag + " actual controller path mismatch: " + str(seen))
			if movie:
				await screen.presenter._wait_foreground(true, screen.presenter._combo_generation)
			else:
				while captures <= before_captures:
					await process_frame
			screen._cancel_go_effect()
			screen.queue_free()
			await process_frame
	audio.queue_free()
	await create_timer(0.15).timeout
	for error in errors:
		print("OPP_RENDER_ERROR " + error)
	print("OPP_RENDER shots=%d actual_npc_cases=18 formats=%d errors=%d movie=%s" % [shots, formats.size(), errors.size(), movie])
	quit(0 if errors.is_empty() else 1)
