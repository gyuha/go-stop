extends SceneTree
## STOP 실제 렌더/실제 클릭→연출→결과 영상. --movie일 때 Godot --write-movie로 실제 오디오를 기록한다.

const B := preload("res://tests/support/deck_builder.gd")
const FORMATS := [Vector2i(360, 640), Vector2i(412, 915), Vector2i(600, 960)]
var _directory := "res://docs/ui-shots/stop-effect"
var _movie := false
var _shots := 0
var _errors: Array[String] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--save" and i + 1 < args.size():
			_directory = args[i + 1]
		elif args[i] == "--movie":
			_movie = true
	await _run()


func _screen() -> MatchScreen:
	var screen := MatchScreen.new()
	root.add_child(screen)
	var state := B.make([[24, 20, 36], [40, 41, 42]], [16], [14, 15, 18, 19, 22, 23],
		{"captured": [[0, 8, 28, 4, 12, 29], [44, 2, 3, 6, 7, 10, 11]]})
	state.pending = PendingDecision.make(PendingDecision.Kind.GO_STOP, 0)
	screen.setup({"state": state, "seat_kinds": ["human", "human"], "speed": 0.0,
		"room": Rooms.by_id("lv5"), "game_no": 5, "my_balance": 12300, "names": ["나", "상대"]})
	screen.set_speed(1.0)
	return screen


func _snap(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_png(_directory.path_join(path + ".png")) != OK:
		_errors.append("save failed: " + path)
	_shots += 1


func _bounds(screen: MatchScreen, label: String) -> void:
	for glyph in [screen.go_effect.number, screen.go_effect.go]:
		var transform: Transform2D = glyph.get_global_transform_with_canvas()
		var image_scale: Vector2 = glyph.size / glyph.texture.get_size()
		var pixel_scale := Vector2(image_scale.x * transform.x.length(), image_scale.y * transform.y.length())
		if not is_equal_approx(pixel_scale.x, pixel_scale.y):
			_errors.append(label + " nonuniform pixel scale: " + str(pixel_scale))
		if label.contains("landed"):
			print("STOP_GEOMETRY %s %s pixel_scale=%s glyph_size=%s" % [label, (glyph.texture as AtlasTexture).atlas.resource_path.get_file(), pixel_scale, glyph.size])
		for corner in [Vector2.ZERO, Vector2(glyph.size.x, 0), glyph.size, Vector2(0, glyph.size.y)]:
			var at: Vector2 = transform * corner
			if at.x < 0.0 or at.y < 0.0 or at.x > root.get_visible_rect().size.x or at.y > root.get_visible_rect().size.y:
				_errors.append(label + " glyph clipped: " + str(at))


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("STOP_RENDER blocked: real display required")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_directory)
	root.content_scale_size = Vector2i(720, 1280)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var audio := AudioService.new()
	root.add_child(audio)
	audio.set_volume("SFX", 0.9)
	var screen := _screen()
	if _movie:
		root.size = Vector2i(360, 640)
		for i in 10:
			await process_frame
		# 독립 SceneTree 녹화도 첫 viewport stretch 이후 화면 전체에 맞춘다.
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		await process_frame
		await _snap("stop_before_choice")
		screen.press_popup(1)  # 실제 입력→RuleEngine STOP→Presenter END→완료 후 결과 팝업
		if not screen.go_effect.visible or screen.finished:
			_errors.append("STOP animation not visible before result")
		for i in 84:
			await process_frame
			if i == 7:
				_bounds(screen, "STOP movie peak")
				await _snap("stop_movie_peak")
			if i == 22:
				_bounds(screen, "STOP movie landed")
				await _snap("stop_movie_landed")
			if i == 50:
				if not screen.finished or screen.go_effect.visible:
					_errors.append("result did not wait for declaration to finish")
				await _snap("stop_movie_result")
	else:
		screen._close_popup()
		for dimensions in FORMATS:
			root.size = dimensions
			await process_frame
			await process_frame
			for seat in 2:
				var label := "%dx%d_stop_seat%d" % [dimensions.x, dimensions.y, seat]
				screen._on_stop_announced(seat)
				var effect := screen.go_effect
				if effect._tween == null:
					_errors.append(label + " production assets unavailable")
					continue
				effect._tween.pause()
				effect._tween.custom_step(0.16)
				_bounds(screen, label + " 스 peak")
				await _snap(label + "_peak_seu")
				effect._tween.custom_step(0.07)
				_bounds(screen, label + " 톱 peak")
				await _snap(label + "_peak_top")
				effect._tween.custom_step(0.30)
				_bounds(screen, label + " landed")
				await _snap(label + "_landed")
				effect.cancel()
	for error in _errors:
		print("STOP_RENDER_ERROR " + error)
	print("STOP_RENDER shots=%d formats=%d seats=2 movie=%s errors=%d" % [_shots, 1 if _movie else 3, str(_movie), _errors.size()])
	screen.human.submit(null)
	screen.queue_free()
	audio.queue_free()
	await process_frame
	quit(0 if _errors.is_empty() else 1)
