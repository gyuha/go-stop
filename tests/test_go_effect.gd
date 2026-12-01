extends "res://tests/test_case.gd"
## GO 확정·음원·중복 입력·연출 수명주기. 트윈을 수동 진행해 실제 중간 상태를 검사한다.

const B := preload("res://tests/support/deck_builder.gd")
const W := [0, 8, 28, 4, 12, 29]
const L := [44, 2, 3, 6, 7, 10, 11]


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _state(seat: int = 0, count: int = 0) -> GameState:
	var s := B.make([[24, 20, 36], [40, 41, 42]], [16], [14, 15, 18, 19, 22, 23], {"captured": [W, L], "seat": seat})
	s.go_count[seat] = count
	s.pending = PendingDecision.make(PendingDecision.Kind.GO_STOP, seat)
	return s


func _screen(s: GameState, mine: int = 0) -> MatchScreen:
	var screen := MatchScreen.new()
	_tree().root.add_child(screen)
	screen.setup({"state": s, "my_seat": mine, "seat_kinds": ["human", "human"], "speed": 0.0, "show_result": false})
	await _tree().process_frame
	return screen


func _drop(screen: MatchScreen) -> void:
	screen.human.submit(null)  # 테스트가 열어 둔 decide await를 끝내고 상태 참조를 해제한다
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


func test_GO_production_assets_have_transparency_and_no_clipped_ink() -> void:
	for name in ["go_digit_1", "go_digit_2", "go_digit_3", "go_digit_4", "go_digit_5", "go_digit_6", "go_digit_7", "go_digit_8", "go_digit_9", "go_character"]:
		var path: String = GoEffect.ASSET_DIR + name + ".webp"
		assert_true(ResourceLoader.exists(path), path)
		if not ResourceLoader.exists(path):
			continue
		var image := (load(path) as Texture2D).get_image()
		assert_true(image.detect_alpha() != Image.ALPHA_NONE, name + " needs real alpha")
		var used := image.get_used_rect()
		assert_true(used.size.x > 100 and used.size.y > 100, name + " empty/small")
		assert_true(used.position.x > 0 and used.position.y > 0 and used.end.x < image.get_width() and used.end.y < image.get_height(), name + " edge clipped")
		assert_true(image.get_pixel(0, 0).a == 0.0 and image.get_pixel(image.get_width() - 1, image.get_height() - 1).a == 0.0, name + " opaque background")


func test_GO_letters_grow_independently_land_hold_and_disappear() -> void:
	var effect := await _effect()
	assert_true(effect.play_count(3, 1.0))
	if effect._tween == null:
		effect.free()
		return
	_step(effect, 0.06)
	assert_true(effect.number.scale.x > effect.go.scale.x, "number starts first")
	assert_eq(effect.go.modulate.a, 0.0, "go waits for its own entrance")
	_step(effect, 0.10)
	assert_true(effect.number.scale.x > 1.15, "number grows past its landed size")
	_step(effect, 0.07)
	assert_true(effect.go.scale.x > 1.15, "go grows independently")
	assert_true(effect.number.scale.x < effect.go.scale.x, "number already shrinks while go peaks")
	_step(effect, 0.30)
	assert_true(effect.number.scale.is_equal_approx(Vector2.ONE) and effect.go.scale.is_equal_approx(Vector2.ONE), "both settle")
	var source_scale := effect.number.size.y / effect.number.texture.get_height()
	var number_baseline: float = effect.number.position.y + float(effect.number.texture.get_meta("baseline")) * source_scale
	var go_baseline: float = effect.go.position.y + float(effect.go.texture.get_meta("baseline")) * source_scale
	assert_true(is_equal_approx(number_baseline, go_baseline), "manifest common baseline")
	assert_true(effect.visible and is_equal_approx(effect.number.modulate.a, 1.0), "hold legibly")
	_step(effect, 0.55)
	assert_true(effect.visible and is_equal_approx(effect.go.modulate.a, 1.0), "still holding")
	_step(effect, 0.30)
	assert_true(effect.go.modulate.a < 1.0, "fades after the hold")
	_step(effect, 0.20)
	assert_false(effect.visible)
	effect.free()


func test_GO_all_counts_fit_and_ignore_input_at_their_largest_size() -> void:
	var effect := await _effect()
	for count in range(1, 10):
		assert_true(effect.play_count(count, 1.0), str(count))
		if effect._tween == null:
			continue
		_step(effect, 0.16)
		for glyph in [effect.number, effect.go]:
			var left: float = effect.position.x + glyph.position.x + glyph.pivot_offset.x * (1.0 - 1.22)
			var right: float = left + glyph.size.x * 1.22
			assert_true(left > 0.0 and right < 720.0, "%d고 stays in canvas" % count)
			assert_eq(glyph.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(effect.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	effect.free()


func test_GO_speed_zero_is_instant_and_speed_factor_scales_the_duration() -> void:
	var effect := await _effect()
	assert_false(effect.play_count(1, 0.0))
	assert_false(effect.visible)
	assert_true(effect.play_count(9, 0.5))
	if effect._tween != null:
		_step(effect, 0.27)
		assert_true(effect.number.scale.is_equal_approx(Vector2.ONE) and effect.go.scale.is_equal_approx(Vector2.ONE))
		_step(effect, 0.55)
		assert_false(effect.visible)
	effect.free()


func test_GO_committed_event_for_either_seat_and_duplicate_does_not_repeat() -> void:
	for seat in 2:
		var screen := await _screen(_state(seat), seat)
		var seen := []
		var sounds := []
		screen.presenter.go_announced.connect(func(count: int, who: int) -> void: seen.append([count, who]))
		screen.presenter.sfx.connect(func(sound: String) -> void: sounds.append(sound))
		assert_eq(seen, [], "opening decision does not announce GO")
		screen.press_popup(0)
		await _tree().process_frame
		assert_eq(seen, [[1, seat]], "engine's committed event")
		assert_eq(sounds.count("snd_go"), 1)
		await screen.presenter.play([GameEvent.go_event(seat, 1, 8)])
		assert_eq(seen, [[1, seat]], "duplicate count is ignored")
		await _drop(screen)


func test_GO_opponent_uses_the_actual_committed_count_and_preserves_rules() -> void:
	for count in [7, 8, 9]:
		var screen := await _screen(_state(1, count - 1))
		var before := screen.state.fingerprint()
		var seen := []
		screen.presenter.go_announced.connect(func(number: int, seat: int) -> void: seen.append([number, seat]))
		var applied := RuleEngine.new().apply(screen.state, GameAction.go(1))
		assert_true(applied.ok())
		var after := screen.state.fingerprint()
		assert_ne(after, before)
		await screen.presenter.play(applied.events)
		assert_eq(seen, [[count, 1]])
		assert_eq(screen.state.fingerprint(), after, "presentation does not mutate state")
		assert_eq(Settlement.points(screen.state, 1, "stop")["multipliers"]["go"], 1 << (count - 2))
		await _drop(screen)


func test_GO_restored_count_is_not_announced_and_double_click_submits_once() -> void:
	var screen := await _screen(_state(0, 2))
	var seen := []
	screen.presenter.go_announced.connect(func(count: int, _seat: int) -> void: seen.append(count))
	await screen.presenter.play([GameEvent.go_event(0, 2, 8)])
	assert_eq(seen, [], "restored GO is primed")
	var button: Button = screen.popup_buttons()[0]
	button.pressed.emit()
	button.pressed.emit()
	await _tree().process_frame
	assert_eq(screen.state.go_count[0], 3)
	assert_eq(seen, [3])
	await _drop(screen)


func test_GO_stop_choice_does_not_announce_or_play_go_sound() -> void:
	var screen := await _screen(_state())
	var seen := []
	var sounds := []
	screen.presenter.go_announced.connect(func(count: int, _seat: int) -> void: seen.append(count))
	screen.presenter.sfx.connect(func(sound: String) -> void: sounds.append(sound))
	screen.press_popup(1)
	await _tree().process_frame
	assert_true(screen.state.finished)
	assert_eq(screen.state.go_count[0], 0)
	assert_eq(seen, [])
	assert_false(sounds.has("snd_go"))
	assert_false(screen.go_effect.visible)
	await _drop(screen)


func test_GO_visual_and_sound_do_not_change_any_go_multiplier() -> void:
	for count in range(1, 10):
		var state := _state(0, count - 1)
		var screen := await _screen(state)
		screen.press_popup(0)
		await _tree().process_frame
		var result := Settlement.points(state, 0, "stop")
		assert_eq(state.go_count[0], count)
		assert_eq(result["base"], Scoring.score(state, 0)["total"] + count)
		assert_eq(result["multipliers"]["go"], 1 << maxi(0, count - 2))
		await _drop(screen)


func test_GO_8_and_9_restore_then_confirm_once_and_use_their_own_texture() -> void:
	for count in [8, 9]:
		var screen := await _screen(_state(0, count - 1))
		var seen := []
		var sounds := []
		screen.presenter.go_announced.connect(func(number: int, _seat: int) -> void: seen.append(number))
		screen.presenter.sfx.connect(func(sound: String) -> void: sounds.append(sound))
		var button: Button = screen.popup_buttons()[0]
		button.pressed.emit()
		button.pressed.emit()
		await _tree().process_frame
		assert_eq(screen.state.go_count[0], count)
		assert_eq(seen, [count])
		assert_eq(sounds.count("snd_go"), 1)
		await screen.presenter.play([GameEvent.go_event(0, count - 1, 8), GameEvent.go_event(0, count, 8)])
		assert_eq(seen, [count])
		assert_eq(sounds.count("snd_go"), 1)
		screen.set_speed(1.0)
		screen._on_go_announced(count, 0)
		assert_true(screen.go_effect.visible)
		assert_false(screen._banner_rect.visible, "8/9 uses the new independent sprite path")
		if screen.go_effect.number.texture is AtlasTexture:
			assert_true((screen.go_effect.number.texture as AtlasTexture).atlas.resource_path.ends_with("go_digit_%d.webp" % count))
		await _drop(screen)


func test_GO_display_range_stops_at_nine_without_clamping_invalid_numbers() -> void:
	var effect := await _effect()
	assert_true(effect.play_count(9, 1.0))
	assert_false(effect.play_count(10, 1.0))
	assert_false(effect.visible)
	assert_false(effect.play_count(0, 1.0))
	assert_false(effect.visible)
	effect.free()


func test_GO_ogg_decodes_uses_sfx_mute_and_reuses_one_player() -> void:
	var audio := AudioService.new()
	_tree().root.add_child(audio)
	var screen := await _screen(_state())
	screen.set_speed(1.0)
	var path := AudioService.sfx_path("snd_go")
	assert_eq(path, "res://assets/audio/snd_go.ogg")
	var stream := load(path) as AudioStreamOggVorbis
	assert_not_null(stream)
	assert_true(stream.get_length() > 1.8 and stream.get_length() < 2.0)
	audio.set_volume("SFX", 0.0)
	screen._on_sfx("snd_go")
	var player: AudioStreamPlayer = screen._sfx["snd_go"]
	assert_eq(player.bus, "SFX")
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(player.bus)))
	screen._on_sfx("snd_go")
	assert_eq(screen._sfx["snd_go"], player)
	assert_eq(player.max_polyphony, 1)
	audio.set_volume("SFX", 0.4)
	assert_false(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")))
	assert_true(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))), 0.4))
	await _drop(screen)
	audio.set_volume("SFX", 0.9)
	audio.free()


func test_GO_skip_end_reset_and_screen_removal_cancel_animation_and_audio() -> void:
	var audio := AudioService.new()
	_tree().root.add_child(audio)
	var screen := await _screen(_state())
	for reason in ["skip", "end", "reset", "speed_zero", "remove"]:
		screen.finished = false
		screen.set_speed(1.0)
		screen._on_go_announced(1, 0)
		screen._on_sfx("snd_go")
		assert_true(screen.go_effect.visible)
		match reason:
			"skip": screen.presenter.skip()
			"end": screen._on_finished({"type": "stop", "winner": 0})
			"reset":
				screen.human.submit(null)
				screen.setup({"state": _state(), "seat_kinds": ["human", "human"], "speed": 0.0})
			"speed_zero": screen.set_speed(0.0)
			"remove": screen.get_parent().remove_child(screen)
		assert_false(screen.go_effect.visible, reason)
		assert_null(screen.go_effect._tween, reason)
		assert_false(screen._sfx["snd_go"].playing, reason)
	screen.human.submit(null)
	screen.free()
	audio.free()
