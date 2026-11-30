extends SceneTree
## 실제 Godot 창: 8개 족보 × 양 좌석 × 세 비율, 최대/안착 프레임.
## --movie는 실제 RuleEngine 포획 → SCORE → 글자/SFX를 MovieMaker로 기록한다.
const F := preload("res://tests/support/combo_fixture.gd")
const FORMATS := [Vector2i(360, 640), Vector2i(412, 915), Vector2i(600, 960)]
var directory := "res://docs/ui-shots/combo-effect"
var movie := false
var audio_stress := false
var cross_seat := false
var errors: Array[String] = []
var shots := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--save" and i + 1 < args.size():
			directory = args[i + 1]
		elif args[i] == "--movie":
			movie = true
		elif args[i] == "--audio-stress":
			audio_stress = true
			movie = true
		elif args[i] == "--cross-seat":
			cross_seat = true
			movie = true
	await _run()


func _screen(key: String, seat: int, completed: bool) -> MatchScreen:
	var screen := MatchScreen.new()
	root.add_child(screen)
	screen.build_ui()
	var state := F.state(key, seat)
	if completed:
		state.captured[seat] = F.B.cards(F.IDS[key])
		# 이미 포획된 마지막 패가 바닥에 중복해 나오지 않게 한다.
		state.floor_cards = F.B.cards([15])
	screen.state = state
	screen.board.speed = 0.0
	screen.presenter.speed = 0.0
	screen.board.build_from_state(state, 0)
	screen.presenter.prime(state)
	screen.room = Rooms.by_id("lv5")
	screen.top_bar.setup(screen.room, 5)
	screen.my_balance = 12300
	screen._names = ["나", "상대"]
	screen.refresh_info()
	for i in 4:
		await process_frame
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	screen.set_speed(1.0)
	return screen


func _snap(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(directory.path_join(name + ".png")) != OK:
		errors.append("save failed: " + name)
	shots += 1


func _bounds(screen: MatchScreen, key: String, seat: int) -> void:
	var anchor := screen.board.combo_anchor(key, seat)
	for glyph in screen.combo_effect.glyphs:
		if not glyph.visible:
			continue
		var transform := glyph.get_global_transform_with_canvas()
		for corner in [Vector2.ZERO, Vector2(glyph.size.x, 0), glyph.size, Vector2(0, glyph.size.y)]:
			var at: Vector2 = transform * corner
			if at.x < 0 or at.y < 0 or at.x > root.get_visible_rect().size.x or at.y > root.get_visible_rect().size.y:
				errors.append(key + " outside visible viewport: " + str(at))
		var bottom := screen.combo_effect.position.y + glyph.position.y + glyph.pivot_offset.y * (1.0 - glyph.scale.y) + glyph.size.y * glyph.scale.y
		if bottom >= anchor.y:
			errors.append(key + " overlapped captured cards")
	if screen._banner_rect.visible or screen._banner_label.visible:
		errors.append(key + " unexpectedly used central banner")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("COMBO_RENDER real display required")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(directory)
	root.content_scale_size = Vector2i(720, 1280)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var audio := AudioService.new()
	root.add_child(audio)
	audio.set_volume("SFX", 0.55)  # 여러 기존 카드 소리가 섞이는 녹화에도 출력 여유를 둔다.
	if movie:
		if cross_seat:
			await _cross_seat_movie()
		elif audio_stress:
			await _fast_audio_movie()
		else:
			await _movie()
	else:
		await _stills()
	audio.queue_free()
	await create_timer(0.15).timeout
	for error in errors:
		print("COMBO_RENDER_ERROR " + error)
	print("COMBO_RENDER shots=%d events=8 seats=2 formats=%d errors=%d movie=%s" % [shots, 1 if movie else 3, errors.size(), movie])
	quit(0 if errors.is_empty() else 1)


func _stills() -> void:
	for dimensions in FORMATS:
		root.size = dimensions
		for key in F.IDS:
			for seat in 2:
				var screen := await _screen(key, seat, true)
				screen._on_combo_announced(key, seat)
				var effect := screen.combo_effect
				if effect._tween == null:
					errors.append(key + " assets not loaded")
				else:
					effect._tween.pause()
					effect._tween.custom_step(0.12 + (ComboCatalog.LETTERS[key].size() - 1) * ComboEffect.STAGGER)
					_bounds(screen, key, seat)
					await _snap("%dx%d_%s_seat%d_peak" % [dimensions.x, dimensions.y, key, seat])
					effect._tween.custom_step(0.30)
					_bounds(screen, key, seat)
					await _snap("%dx%d_%s_seat%d_landed" % [dimensions.x, dimensions.y, key, seat])
				screen.queue_free()
				await process_frame


func _movie() -> void:
	root.size = Vector2i(360, 640)
	for key in F.IDS:
		var screen := await _screen(key, 0, false)
		var heard := []
		var seen := []
		screen.presenter.sfx.connect(func(sound: String) -> void: heard.append(sound))
		screen.presenter.combo_announced.connect(func(name: String, seat: int) -> void:
			seen.append([name, seat])
			print("COMBO_MOVIE key=%s frame=%d" % [name, Engine.get_process_frames()]))
		var result := screen.engine.apply(screen.state, F.action(key))
		if not result.ok():
			errors.append(key + " engine action failed: " + result.error)
		var fingerprint := screen.state.fingerprint()
		await screen.presenter.play(result.events)
		if seen != [[key, 0]] or heard.count(ComboCatalog.sound(key)) != 1:
			errors.append(key + " real SCORE or audio mismatch: " + str(seen))
		if fingerprint != screen.state.fingerprint():
			errors.append(key + " presenter changed game state")
		await screen.presenter.play([GameEvent.score_event(0, 0, {})])
		if seen.size() != 1:
			errors.append(key + " duplicate SCORE repeated")
		if screen.combo_effect.visible:
			errors.append(key + " did not disappear")
		for i in 5:
			await process_frame
		screen.queue_free()
		await process_frame


func _fast_audio_movie() -> void:
	root.size = Vector2i(360, 640)
	for voice in ["snd_go", "snd_stop"]:
		var screen := await _screen("godori", 0, false)
		screen.set_speed(0.03)
		# prime 이후 실제 SCORE에서 두 조합을 새로 확인하도록 한다.
		screen.state.captured[0] = F.B.cards([4, 12, 29, 1, 5, 9])
		screen.state.floor_cards = F.B.cards([15])  # 마지막 고도리29가 바닥과 획득패에 중복되지 않게 한다.
		screen.board.build_from_state(screen.state, 0)
		var heard := []
		screen.presenter.sfx.connect(func(sound: String) -> void:
			if not sound.begins_with("snd_combo_") and sound != "snd_go":
				return
			heard.append(sound)
			var active := []
			for name in screen._sfx:
				if (String(name).begins_with("snd_combo_") or name in ["snd_go", "snd_stop"]) and screen._sfx[name].playing:
					active.append(name)
			print("COMBO_FAST_AUDIO voice=%s sound=%s active=%s frame=%d" % [voice, sound, active, Engine.get_process_frames()])
			if active.size() != 1:
				errors.append("fast foreground overlap: " + str(active)))
		screen._on_sfx(voice)
		var player: AudioStreamPlayer = screen._sfx[voice]
		player.seek(player.stream.get_length() - 0.13)
		var score := Scoring.score(screen.state, 0)
		await screen.presenter.play([GameEvent.score_event(0, score.total, score.items), GameEvent.go_event(0, 1, 8)])
		if heard != ["snd_combo_godori", "snd_combo_hongdan", "snd_go"]:
			errors.append("fast sound order: " + str(heard))
		await screen.presenter._wait_foreground(true, screen.presenter._combo_generation)
		screen._cancel_go_effect()
		screen.queue_free()
		await process_frame


func _cross_seat_movie() -> void:
	root.size = Vector2i(360, 640)
	var screen := await _screen("godori", 0, false)
	screen.state.captured[0] = F.B.cards(F.IDS.hongdan)
	screen.state.captured[1] = F.B.cards(F.IDS.godori)
	screen.state.floor_cards = F.B.cards([15])
	screen.board.build_from_state(screen.state, 0)
	var heard := []
	var go_started: Array[int] = []
	screen.presenter.sfx.connect(func(sound: String) -> void:
		var active := []
		for name in screen._sfx:
			if (String(name).begins_with("snd_combo_") or name in ["snd_go", "snd_stop"]) and screen._sfx[name].playing:
				active.append(name)
		if active.size() != 1:
			errors.append("cross seat overlap " + str(active))
		if sound == "snd_go":
			# MovieMaker가 오디오를 렌더한 고정 프레임 간격으로 실제 전 길이 재생을 확인한다.
			# cached player를 재사용할 때 finished 신호는 다음 node process보다 늦을 수 있다.
			if not go_started.is_empty() and float(Engine.get_process_frames() - go_started[-1]) / 30.0 < screen._sfx.snd_go.stream.get_length():
				errors.append("cross seat GO interrupted the recorded voice")
			go_started.append(Engine.get_process_frames())
		elif sound == "snd_stop":
			if go_started.size() != 2 or float(Engine.get_process_frames() - go_started[-1]) / 30.0 < screen._sfx.snd_go.stream.get_length():
				errors.append("cross seat STOP interrupted the recorded GO voice")
		heard.append(sound)
		print("COMBO_CROSS_AUDIO sound=%s active=%s frame=%d caption=%s" % [sound, active, Engine.get_process_frames(), screen._event_seat_label.text]))
	var mine := Scoring.score(screen.state, 0)
	var opp := Scoring.score(screen.state, 1)
	var stop := GameEvent.new()
	stop.kind = GameEvent.Kind.END
	stop.seat = 1
	stop.data = {"type": "stop", "declared_stop": true}
	await screen.presenter.play([GameEvent.score_event(1, opp.total, opp.items), GameEvent.score_event(0, mine.total, mine.items), GameEvent.go_event(1, 1, 8), GameEvent.go_event(0, 1, 8), stop])
	if heard != ["snd_combo_godori", "snd_combo_hongdan", "snd_go", "snd_go", "snd_stop"]:
		errors.append("cross seat sound order " + str(heard))
	screen._cancel_go_effect()
	screen.queue_free()
	await process_frame
