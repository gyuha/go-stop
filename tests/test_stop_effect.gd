extends "res://tests/test_case.gd"
## 실제 STOP 선택과 자동 종료를 구분하고 결과 화면보다 먼저 두 글자 연출을 마친다.

const B := preload("res://tests/support/deck_builder.gd")
const W := [0, 8, 28, 4, 12, 29]
const L := [44, 2, 3, 6, 7, 10, 11]


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _state(seat: int = 0) -> GameState:
	var s := B.make([[24, 20, 36], [40, 41, 42]], [16], [14, 15, 18, 19, 22, 23], {"captured": [W, L], "seat": seat})
	s.pending = PendingDecision.make(PendingDecision.Kind.GO_STOP, seat)
	return s


func _screen(s: GameState, mine: int = 0) -> MatchScreen:
	var screen := MatchScreen.new()
	_tree().root.add_child(screen)
	var controllers: Array = [null, null]
	controllers[mine] = screen.human
	controllers[1 - mine] = HumanController.new()
	screen.setup({"state": s, "my_seat": mine, "controllers": controllers, "speed": 0.0})
	await _tree().process_frame
	return screen


func _drop(screen: MatchScreen) -> void:
	screen.presenter.skip()
	for controller in screen.match_controller.controllers:
		if controller != screen.human and controller is HumanController:
			controller.submit(null)
	screen.human.submit(null)
	screen.queue_free()
	await _tree().process_frame


func _effect() -> GoEffect:
	var effect := GoEffect.new()
	_tree().root.add_child(effect)
	await _tree().process_frame
	return effect


func _step(effect: GoEffect, seconds: float) -> void:
	effect._tween.pause()
	effect._tween.custom_step(seconds)


func test_STOP_only_explicit_action_marks_the_end_event_without_changing_settlement() -> void:
	var engine := RuleEngine.new()
	for seat in 2:
		var state := _state(seat)
		var expected := Settlement.points(state, seat, "stop")
		var result := engine.apply(state, GameAction.stop(seat))
		assert_true(result.ok())
		assert_eq(state.result, expected)
		assert_false(state.result.has("declared_stop"), "presentation metadata stays out of settlement/save")
		assert_eq(result.events.size(), 1)
		assert_eq(result.events[0].kind, GameEvent.Kind.END)
		assert_true(result.events[0].data.get("declared_stop", false))
		assert_eq(result.events[0].seat, seat)
		assert_false(engine.apply(state, GameAction.stop(seat)).ok(), "second stop is rejected after commit")
	var auto := B.make([[5], [9]], [16], [20, 21], {"captured": [[0, 8, 28, 40, 44], []]})
	var automatic := engine.apply(auto, GameAction.play_card(0, 5))
	assert_true(auto.finished and auto.end_reason == "stop")
	for event in automatic.events:
		if event.kind == GameEvent.Kind.END:
			assert_false(event.data.get("declared_stop", false), "last-card auto stop is not a declaration")


func test_STOP_auto_stop_shows_the_new_effect_without_the_stop_voice() -> void:
	# 마지막 카드로 끝나는 자동 스톱도 옛 스톱 그림이 아니라 새 두 글자 연출을 쓴다. 선택한 스톱이 아니라 소리는 내지 않는다.
	var screen := await _screen(_state())
	var seen := []
	var sounds := []
	var banners := []
	screen.presenter.stop_announced.connect(func(seat: int) -> void: seen.append(seat))
	screen.presenter.sfx.connect(func(sound: String) -> void: sounds.append(sound))
	screen.presenter.banner.connect(func(text: String, path: String) -> void: banners.append([text, path]))
	await screen.presenter.play([GameEvent.end_event({"type": "stop", "winner": 0})])
	assert_eq(seen, [0], "자동 스톱도 새 스톱 연출을 부른다")
	assert_false(sounds.has("snd_stop"), "선택하지 않은 스톱이라 스톱 소리는 없다")
	assert_eq(banners, [], "옛 스톱 배너는 쓰지 않는다")
	await _drop(screen)


func test_STOP_nagari_exhausted_and_special_end_do_not_announce_and_use_no_old_stop_image() -> void:
	for kind in ["nagari", "go_exhausted", "chongtong", "three_ppuk"]:
		var screen := await _screen(_state())
		var seen := []
		var sounds := []
		var banners := []
		screen.presenter.stop_announced.connect(func(seat: int) -> void: seen.append(seat))
		screen.presenter.sfx.connect(func(sound: String) -> void: sounds.append(sound))
		screen.presenter.banner.connect(func(text: String, path: String) -> void: banners.append([text, path]))
		await screen.presenter.play([GameEvent.end_event({"type": kind, "winner": 0})])
		assert_eq(seen, [], kind)
		assert_false(sounds.has("snd_stop"), kind)
		assert_false(sounds.has("snd_go"), kind)
		for b in banners:
			assert_false(str(b[1]).contains("stop"), "옛 스톱 그림을 쓰지 않는다: %s" % kind)
		if kind != "nagari":
			assert_eq(banners, [["종료", ""]], "그 밖의 종료는 그림 없이 글자만: %s" % kind)
		await _drop(screen)


func test_STOP_old_go_and_stop_banner_images_are_removed() -> void:
	for n in range(1, 10):
		assert_false(ResourceLoader.exists("res://assets/banners/%dgo.webp" % n), "%d고 옛 배너 제거" % n)
		assert_false(ResourceLoader.exists("res://assets/banners/%dgo_other.webp" % n), "%d고 옛 상대 배너 제거" % n)
	assert_false(ResourceLoader.exists("res://assets/banners/stop.webp"), "옛 스톱 배너 제거")
	assert_false(ResourceLoader.exists("res://assets/banners/stop_other.webp"), "옛 스톱 상대 배너 제거")
	var screen := await _screen(_state())
	screen.set_speed(1.0)
	screen._on_go_announced(10, 1)
	assert_false(screen._banner_rect.visible, "9고를 넘으면 그림 없이")
	assert_eq(screen._banner_label.text, "10고", "글자로만 알린다")
	screen._cancel_go_effect()
	await _drop(screen)


func test_STOP_duplicate_event_and_double_click_do_not_repeat_the_sound() -> void:
	var screen := await _screen(_state())
	var stops := []
	var sounds := []
	screen.presenter.stop_announced.connect(func(seat: int) -> void: stops.append(seat))
	screen.presenter.sfx.connect(func(sound: String) -> void: sounds.append(sound))
	var button: Button = screen.popup_buttons()[1]
	button.pressed.emit()
	button.pressed.emit()
	await _tree().process_frame
	assert_eq(stops, [0])
	assert_eq(sounds.count("snd_stop"), 1)
	assert_false(sounds.has("snd_go"))
	var duplicate := GameEvent.end_event(screen.state.result)
	duplicate.data["declared_stop"] = true
	await screen.presenter.play([duplicate])
	assert_eq(stops, [0])
	assert_eq(sounds.count("snd_stop"), 1)
	await _drop(screen)


func test_STOP_production_assets_are_alpha_and_keep_brush_tips() -> void:
	for file in ["stop_character_seu", "stop_character_top"]:
		var path: String = GoEffect.STOP_ASSET_DIR + file + ".webp"
		assert_true(ResourceLoader.exists(path), path)
		if not ResourceLoader.exists(path):
			continue
		var image := (load(path) as Texture2D).get_image()
		assert_true(image.detect_alpha() != Image.ALPHA_NONE, file)
		var ink := image.get_used_rect()
		assert_true(ink.size.x > 100 and ink.size.y > 100, file)
		assert_true(ink.position.x > 0 and ink.position.y > 0 and ink.end.x < image.get_width() and ink.end.y < image.get_height(), file + " clipped edge")
		assert_eq(image.get_pixel(0, 0).a, 0.0)
		assert_eq(image.get_pixel(image.get_width() - 1, image.get_height() - 1).a, 0.0)


func test_STOP_same_independent_growth_landing_hold_and_fade_as_go() -> void:
	var effect := await _effect()
	assert_true(effect.play_stop(1.0))
	if effect._tween == null:
		effect.free()
		return
	_step(effect, 0.06)
	assert_true(effect.number.scale.x > effect.go.scale.x, "스 starts before 톱")
	assert_eq(effect.go.modulate.a, 0.0)
	_step(effect, 0.10)
	assert_true(effect.number.scale.x > 1.15)
	_step(effect, 0.07)
	assert_true(effect.go.scale.x > 1.15)
	assert_true(effect.number.scale.x < effect.go.scale.x)
	_step(effect, 0.30)
	assert_true(effect.number.scale.is_equal_approx(Vector2.ONE) and effect.go.scale.is_equal_approx(Vector2.ONE))
	assert_true(effect.visible)
	var first_scale := effect.number.size.y / effect.number.texture.get_height()
	var second_scale := effect.go.size.y / effect.go.texture.get_height()
	var first_baseline: float = effect.number.position.y + float(effect.number.texture.get_meta("baseline")) * first_scale
	var second_baseline: float = effect.go.position.y + float(effect.go.texture.get_meta("baseline")) * second_scale
	assert_true(is_equal_approx(first_baseline, second_baseline))
	_step(effect, 0.55)
	assert_eq(effect.number.modulate.a, 1.0)
	_step(effect, 0.30)
	assert_true(effect.go.modulate.a < 1.0)
	_step(effect, 0.20)
	assert_false(effect.visible)
	effect.free()


func test_STOP_keeps_aspect_ratio_and_applies_approved_optical_size() -> void:
	var effect := await _effect()
	assert_true(effect.play_stop(1.0))
	if effect._tween == null:
		effect.free()
		return
	for seconds in [0.10, 0.13, 0.30]:
		_step(effect, seconds)
		for glyph in [effect.number, effect.go]:
			var image_scale: Vector2 = glyph.size / glyph.texture.get_size()
			assert_true(is_equal_approx(image_scale.x, image_scale.y), "source aspect ratio is preserved")
			assert_true(is_equal_approx(glyph.scale.x, glyph.scale.y), "growth never stretches a brush stroke")
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GoEffect.STOP_ASSET_DIR + "manifest.json"))
	var heights := []
	for i in 2:
		var glyph: TextureRect = [effect.number, effect.go][i]
		var bounds: Array = manifest["files"][i]["visible_bounds_xyxy"]
		heights.append((float(bounds[3]) - float(bounds[1])) * glyph.size.y / glyph.texture.get_height())
	var glyph_scales: Dictionary = manifest["optical_spacing"]["glyph_scales"]
	var first_scale := effect.number.size.x / effect.number.texture.get_width()
	var second_scale := effect.go.size.x / effect.go.texture.get_width()
	assert_true(is_equal_approx(first_scale / second_scale, float(glyph_scales["stop_character_seu"]) / float(glyph_scales["stop_character_top"])), "approved optical size ratio")
	assert_true(heights[0] < heights[1], "스 is optically smaller after the user's size feedback")
	effect.free()


func test_STOP_uses_manifest_visible_spacing_and_preserves_GO_spacing() -> void:
	var effect := await _effect()
	assert_true(effect.play_stop(1.0))
	if effect._tween == null:
		effect.free()
		return
	_step(effect, 0.53)
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GoEffect.STOP_ASSET_DIR + "manifest.json"))
	var spacing: Dictionary = manifest["optical_spacing"]
	var first: Rect2 = effect.number.texture.get_meta("visible_bounds")
	var second: Rect2 = effect.go.texture.get_meta("visible_bounds")
	var first_scale := effect.number.size.x / effect.number.texture.get_width()
	var second_scale := effect.go.size.x / effect.go.texture.get_width()
	var common_scale := second_scale / float(spacing["glyph_scales"]["stop_character_top"])
	var ink_left := effect.number.position.x + first.position.x * first_scale
	var ink_right := effect.go.position.x + second.end.x * second_scale
	var visible_gap := effect.go.position.x + second.position.x * second_scale - effect.number.position.x - first.end.x * first_scale
	assert_true(is_equal_approx(visible_gap, float(spacing["suggested_visible_gap_px"]) * common_scale), "updated visible ink gap")
	assert_true(absf((ink_left + ink_right) * 0.5) < 0.01, "word centered on visible ink")
	var first_canvas_x := effect.number.position.x - (effect.number.texture as AtlasTexture).region.position.x * first_scale
	var second_canvas_x := effect.go.position.x - (effect.go.texture as AtlasTexture).region.position.x * second_scale
	assert_true(is_equal_approx(second_canvas_x - first_canvas_x, float(spacing["suggested_canvas_origin_separation_px"]) * common_scale), "optical canvas origins")
	for count in range(1, 10):
		assert_true(effect.play_count(count, 1.0))
		if effect._tween != null:
			_step(effect, 0.53)
			assert_true(is_equal_approx(effect.go.position.x - effect.number.position.x - effect.number.size.x, GoEffect.GAP), "%d고 keeps its existing gap" % count)
	effect.free()


func test_STOP_reuses_go_nodes_without_stale_textures_and_fits_at_peak() -> void:
	var effect := await _effect()
	assert_true(effect.play_count(9, 1.0))
	var first := effect.number
	var second := effect.go
	assert_true(effect.play_stop(1.0))
	assert_eq(effect.number, first)
	assert_eq(effect.go, second)
	if effect._tween != null:
		_step(effect, 0.16)
		for glyph in [first, second]:
			var left: float = effect.position.x + glyph.position.x + glyph.pivot_offset.x * (1.0 - 1.22)
			assert_true(left > 0.0 and left + glyph.size.x * 1.22 < 720.0)
			assert_eq(glyph.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_true(effect.play_count(1, 1.0))
	assert_true(effect.number.texture is AtlasTexture)
	assert_true((effect.number.texture as AtlasTexture).atlas.resource_path.ends_with("go_digit_1.webp"))
	assert_false(effect.play_stop(0.0))
	assert_false(effect.visible)
	effect.free()


func test_STOP_results_wait_for_animation_and_sound_for_both_seats() -> void:
	var audio := AudioService.new()
	_tree().root.add_child(audio)
	for seat in 2:
		var screen := await _screen(_state(seat), 0)
		screen.board.floor_shake_enabled = false
		screen.set_speed(0.5)
		var results := []
		screen.match_finished.connect(func(_result: Dictionary, _state: GameState) -> void: results.append(true))
		if seat == screen.my_seat:
			screen.press_popup(1)
		else:
			screen.match_controller.controllers[seat].submit(GameAction.stop(seat))
		assert_true(screen.state.finished, "rules commit immediately")
		assert_false(screen.finished, "presentation is still running")
		assert_null(screen.active_popup, "decision closed; result hasn't opened")
		assert_true(screen.go_effect.visible)
		assert_true(screen._sfx.has("snd_stop"))
		assert_false(screen._sfx.has("snd_go"))
		await _tree().create_timer(0.25).timeout
		assert_true(screen.go_effect.visible)
		assert_null(screen.active_popup)
		assert_eq(results, [])
		await _tree().create_timer(0.65).timeout
		assert_true(screen.finished)
		assert_false(screen.go_effect.visible)
		assert_false(screen._sfx["snd_stop"].playing)
		assert_eq(results, [true])
		assert_true(screen.active_popup != null and screen.active_popup.get_script().resource_path.ends_with("result_popup.gd"))
		await _drop(screen)
	audio.free()


func test_STOP_existing_ogg_uses_sfx_settings_and_one_playback() -> void:
	var audio := AudioService.new()
	_tree().root.add_child(audio)
	var screen := await _screen(_state())
	screen.set_speed(1.0)
	assert_eq(AudioService.sfx_path("snd_stop"), "res://assets/audio/snd_stop.ogg")
	var stream := load(AudioService.sfx_path("snd_stop")) as AudioStreamOggVorbis
	assert_true(stream != null and stream.get_length() > 0.6 and stream.get_length() < 0.8)
	audio.set_volume("SFX", 0.0)
	screen._on_sfx("snd_stop")
	var player: AudioStreamPlayer = screen._sfx["snd_stop"]
	assert_eq(player.bus, "SFX")
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")))
	screen._on_sfx("snd_stop")
	assert_eq(screen._sfx["snd_stop"], player)
	assert_eq(player.max_polyphony, 1)
	audio.set_volume("SFX", 0.9)
	await _drop(screen)
	audio.free()


func test_STOP_skip_reset_speed_zero_and_screen_exit_cancel_both_letters_and_audio() -> void:
	var audio := AudioService.new()
	_tree().root.add_child(audio)
	var screen := await _screen(_state())
	for reason in ["skip", "reset", "speed_zero", "exit"]:
		screen.set_speed(1.0)
		screen._on_stop_announced(0)
		screen._on_sfx("snd_stop")
		assert_true(screen.go_effect.visible)
		match reason:
			"skip": screen.presenter.skip()
			"reset":
				screen.human.submit(null)
				screen.setup({"state": _state(), "seat_kinds": ["human", "human"], "speed": 0.0})
			"speed_zero": screen.set_speed(0.0)
			"exit": screen.get_parent().remove_child(screen)
		assert_false(screen.go_effect.visible, reason)
		assert_null(screen.go_effect._tween, reason)
		assert_false(screen._sfx["snd_stop"].playing, reason)
	screen.human.submit(null)
	screen.free()
	audio.free()
