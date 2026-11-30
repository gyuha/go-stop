extends SceneTree
## 실제 Godot 렌더. 1~9고 × 3 세로 비율의 안착/최대 프레임과 짧은 영상 프레임을 저장한다.
## godot --path . -s res://tests/go_effect_preview.gd -- --save docs/ui-shots/go-1-9
## --movie는 실제 8/9고 확정 클릭을 재생한다. Godot --write-movie로 실제 오디오도 기록한다.

const B := preload("res://tests/support/deck_builder.gd")
const FORMATS := [Vector2i(360, 640), Vector2i(412, 915), Vector2i(600, 960)]
var _directory := "res://docs/ui-shots/go-effect"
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


func _screen(count: int = 0) -> MatchScreen:
	var screen := MatchScreen.new()
	root.add_child(screen)
	var state := B.make([[26, 27, 31, 32, 33, 35, 36, 37, 39, 41], [43, 47, 48, 49]], [0, 8, 4, 12, 16, 24], [14, 15, 18, 19, 22, 23])
	if count > 0:
		state = B.make([[24, 20, 36], [40, 41, 42]], [16], [14, 15, 18, 19, 22, 23],
			{"captured": [[0, 8, 28, 4, 12, 29], [44, 2, 3, 6, 7, 10, 11]]})
		state.go_count[0] = count - 1
		state.pending = PendingDecision.make(PendingDecision.Kind.GO_STOP, 0)
	screen.setup({"state": state, "seat_kinds": ["human", "human"], "speed": 0.0,
		"room": Rooms.by_id("lv5"), "game_no": 5, "my_balance": 12300, "names": ["나", "상대"]})
	screen.set_speed(1.0)
	return screen


func _snap(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var error := image.save_png(_directory.path_join(path + ".png"))
	if error != OK:
		_errors.append("save failed: " + path)


func _bounds(screen: MatchScreen, label: String) -> void:
	for glyph in [screen.go_effect.number, screen.go_effect.go]:
		var transform: Transform2D = glyph.get_global_transform_with_canvas()
		for corner in [Vector2.ZERO, Vector2(glyph.size.x, 0), glyph.size, Vector2(0, glyph.size.y)]:
			var at: Vector2 = transform * corner
			if at.x < 0.0 or at.y < 0.0 or at.x > root.get_visible_rect().size.x or at.y > root.get_visible_rect().size.y:
				_errors.append(label + " glyph clipped: " + str(at))


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("GO_RENDER blocked: real display required")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_directory)
	root.content_scale_size = Vector2i(720, 1280)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if _movie:
		await _record_movie()
		return
	var screen := _screen()
	for dimensions in FORMATS:
		root.size = dimensions
		await process_frame
		await process_frame
		for count in range(1, 10):
			var label := "%dx%d_%dgo" % [dimensions.x, dimensions.y, count]
			screen._on_go_announced(count, count % 2)
			var effect := screen.go_effect
			if effect._tween == null:
				_errors.append(label + " production assets unavailable")
				continue
			effect._tween.pause()
			effect._tween.custom_step(0.16)
			_bounds(screen, label + " number peak")
			await _snap(label + "_peak_number")
			effect._tween.custom_step(0.07)
			_bounds(screen, label + " go peak")
			await _snap(label + "_peak_go")
			effect._tween.custom_step(0.30)
			_bounds(screen, label + " landed")
			await _snap(label + "_landed")
			_shots += 3
			effect.cancel()
	# 실제 GO 이벤트 재생을 30fps로 캡처한다. 두 좌석의 1~9고 모두 들어간다.
	root.size = Vector2i(360, 640)
	await process_frame
	DirAccess.make_dir_recursive_absolute(_directory.path_join("frames"))
	var frame := 0
	for count in range(1, 10):
		var seat := count % 2
		screen.presenter.speed = 1.0
		screen.board.speed = 1.0
		screen.presenter.play([GameEvent.go_event(seat, count, 7 + count)])
		var effect := screen.go_effect
		if effect._tween == null:
			continue
		effect._tween.pause()
		for j in 60:
			await _snap("frames/frame_%04d" % frame)
			frame += 1
			if effect._tween != null:
				effect._tween.custom_step(1.0 / 30.0)
		# 프레젠터 wait를 즉시로 끝낼 수 없어 다음 이벤트 전에 충분히 기다린다.
		await create_timer(GoEffect.DURATION).timeout
		screen._cancel_go_effect()
	for error in _errors:
		print("GO_RENDER_ERROR " + error)
	print("GO_RENDER shots=%d frames=%d formats=3 counts=9 errors=%d" % [_shots, frame, _errors.size()])
	screen.human.submit(null)
	screen.queue_free()
	await process_frame
	quit(0 if _errors.is_empty() else 1)


func _record_movie() -> void:
	root.size = Vector2i(360, 640)
	var audio := AudioService.new()
	root.add_child(audio)
	audio.set_volume("SFX", 0.9)
	for count in [8, 9]:
		var screen := _screen(count)
		var sounds := []
		var counts := []
		screen.presenter.sfx.connect(func(sound: String) -> void: sounds.append(sound))
		screen.presenter.go_announced.connect(func(number: int, _seat: int) -> void: counts.append(number))
		for i in 4:
			await process_frame
		# 첫 프레임의 viewport stretch가 끝난 뒤 App처럼 화면을 창 전체에 맞춘다.
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		await process_frame
		var button: Button = screen.popup_buttons()[0]
		button.pressed.emit()  # 실제 입력→RuleEngine GO→Presenter→숫자와 고의 독립 연출
		button.pressed.emit()  # 같은 버튼의 중복 입력은 확정 횟수를 늘리지 않아야 한다
		if screen.state.go_count[0] != count or counts != [count] or sounds.count("snd_go") != 1:
			_errors.append("%dgo actual commit/sound mismatch" % count)
		if not screen.go_effect.visible or screen._banner_rect.visible:
			_errors.append("%dgo new sprite path unavailable" % count)
		for i in 60:
			await process_frame
			if i == 5 or i == 20:
				_bounds(screen, "%dgo movie" % count)
				await _snap("movie_%dgo_%s" % [count, "peak" if i == 5 else "landed"])
			if i == 50:
				if screen.go_effect.visible:
					_errors.append("%dgo did not fade" % count)
				await _snap("movie_%dgo_finished" % count)
		screen.human.submit(null)
		screen.queue_free()
		await process_frame
	audio.queue_free()
	await create_timer(0.15).timeout
	for error in _errors:
		print("GO_RENDER_ERROR " + error)
	print("GO_RENDER_MOVIE counts=2 actual_commits=8,9 errors=%d" % _errors.size())
	quit(0 if _errors.is_empty() else 1)
