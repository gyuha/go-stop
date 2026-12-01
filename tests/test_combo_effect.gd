extends "res://tests/test_case.gd"

const B := preload("res://tests/support/deck_builder.gd")
const F := preload("res://tests/support/combo_fixture.gd")


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _parts(s: GameState, mine: int = 0) -> Dictionary:
	var board := BoardView.new()
	_tree().root.add_child(board)
	board.speed = 0.0
	board.build_from_state(s, mine)
	var presenter := Presenter.new()
	_tree().root.add_child(presenter)
	presenter.board = board
	presenter.speed = 0.0
	presenter.prime(s)
	return {"board": board, "presenter": presenter}


func _free(parts: Dictionary) -> void:
	parts.presenter.free()
	parts.board.free()


func _score(s: GameState, seat: int = 0) -> GameEvent:
	var scored := Scoring.score(s, seat)
	return GameEvent.score_event(seat, scored.total, scored.items)


func _screen(s: GameState) -> MatchScreen:
	var screen := MatchScreen.new()
	_tree().root.add_child(screen)
	screen.build_ui()
	screen.state = s
	screen.board.speed = 0.0
	screen.presenter.speed = 0.0
	screen.board.build_from_state(s, 0)
	screen.presenter.prime(s)
	screen.refresh_info()
	await _tree().process_frame
	return screen


func test_COMBO_catalog_distinguishes_all_eight_and_actual_light_count() -> void:
	for key in F.IDS:
		assert_true(ComboCatalog.completed(B.cards(F.IDS[key])).has(key), key)
	assert_eq(ComboCatalog.completed(B.cards([0, 8])), [])
	assert_eq(ComboCatalog.completed(B.cards([0, 8, 28, 40, 44])), ["ogwang"], "highest light tier only")
	var s := F.state("ogwang")
	s.captured[0] = B.cards(F.IDS.ogwang)
	s.config.five_kwang_score = 31
	assert_eq(Scoring.score(s, 0).items.kwang, 31)
	assert_eq(ComboCatalog.completed(s.captured[0]), ["ogwang"], "custom points do not change classification")
	assert_eq(ComboCatalog.group("godori"), 1)
	assert_eq(ComboCatalog.group("cheongdan"), 2)
	assert_eq(ComboCatalog.group("bisamgwang"), 0)


func test_COMBO_actual_capture_then_score_announces_once_for_both_seats_without_rule_mutation() -> void:
	for key in F.IDS:
		for seat in 2:
			var s := F.state(key, seat)
			var parts := _parts(s)
			var seen := []
			var sounds := []
			parts.presenter.combo_announced.connect(func(name: String, who: int) -> void:
				seen.append([name, who])
				assert_true(ComboCatalog.completed(parts.board.captured_cards(who)).has(name), "all cards landed before announcement"))
			parts.presenter.sfx.connect(func(sound: String) -> void: sounds.append(sound))
			var applied := RuleEngine.new().apply(s, F.action(key, seat))
			assert_true(applied.ok(), key)
			var fingerprint := s.fingerprint()
			await parts.presenter.play(applied.events)
			assert_eq(seen, [[key, seat]], key)
			assert_eq(sounds.count(ComboCatalog.sound(key)), 1)
			assert_eq(s.fingerprint(), fingerprint, "presentation preserves rule state")
			await parts.presenter.play([_score(s, seat), _score(s, seat)])
			assert_eq(seen.size(), 1, "duplicate SCORE/render does not repeat")
			_free(parts)


func test_COMBO_restored_completed_cards_and_render_refresh_do_not_announce() -> void:
	var s := B.make([[42], [38]], [], [], {"captured": [[0, 8, 28, 40, 44, 4, 12, 29, 1, 5, 9, 13, 17, 25, 21, 33, 37], []]})
	var parts := _parts(s)
	var seen := []
	parts.presenter.combo_announced.connect(func(key: String, _seat: int) -> void: seen.append(key))
	await parts.presenter.play([_score(s)])
	parts.board.build_from_state(s, 0)
	await parts.presenter.play([_score(s)])
	assert_eq(seen, [])
	_free(parts)


func test_COMBO_light_promotions_only_announce_new_highest_stage_and_rain_three_is_distinct() -> void:
	for first in [[0, 8, 28], [0, 8, 44]]:
		var s := B.make([[42], [38]], [], [])
		var parts := _parts(s)
		var seen := []
		parts.presenter.combo_announced.connect(func(key: String, _seat: int) -> void: seen.append(key))
		var tiers := [first, first + [40], [0, 8, 28, 40, 44]]
		for ids in tiers:
			s.captured[0] = B.cards(ids)
			parts.board.build_from_state(s, 0)
			await parts.presenter.play([_score(s), _score(s)])
		assert_eq(seen, ["bisamgwang" if first.has(44) else "samgwang", "sagwang", "ogwang"])
		_free(parts)


func test_COMBO_foreground_wait_cancellation_cannot_emit_old_go_or_stop_into_new_round() -> void:
	for ending in [false, true]:
		for reason in ["prime", "cancel", "skip"]:
			var s := B.make([[42], [38]], [], [])
			var parts := _parts(s)
			await _tree().process_frame
			parts.presenter.speed = 1.0
			parts.presenter.foreground_sound_delay = func(_include_go_stop: bool) -> float: return 0.001
			var heard := []
			parts.presenter.sfx.connect(func(sound: String) -> void: heard.append(sound))
			_tree().create_timer(0.04).timeout.connect(func() -> void:
				if reason == "prime":
					parts.presenter.prime(s)
				elif reason == "cancel":
					parts.presenter.cancel_combos()
				else:
					parts.presenter.skip())
			var event := GameEvent.go_event(0, 1, 8)
			if ending:
				event = GameEvent.new()
				event.kind = GameEvent.Kind.END
				event.seat = 0
				event.data = {"type": "stop", "declared_stop": true}
			await parts.presenter.play([event])
			assert_eq(heard, [], "%s pending %s must be canceled" % [reason, "STOP" if ending else "GO"])
			_free(parts)
	var s := B.make([[42], [38]], [], [])
	var parts := _parts(s)
	var seen := []
	parts.presenter.combo_announced.connect(func(key: String, _seat: int) -> void: seen.append(key))
	s.captured[0] = B.cards(F.IDS.ogwang)
	parts.board.build_from_state(s, 0)
	await parts.presenter.play([_score(s)])
	assert_eq(seen, ["ogwang"], "jump to five does not replay lower tiers")
	_free(parts)


func test_COMBO_simultaneous_completions_have_stable_queue_and_survive_new_round_reset() -> void:
	var s := B.make([[42], [38]], [], [])
	var parts := _parts(s)
	var seen := []
	parts.presenter.combo_announced.connect(func(key: String, _seat: int) -> void: seen.append(key))
	s.captured[0] = B.cards([0, 8, 28, 4, 12, 29, 13, 17, 25, 1, 5, 9, 21, 33, 37])
	parts.board.build_from_state(s, 0)
	await parts.presenter.play([_score(s)])
	assert_eq(seen, ["samgwang", "godori", "chodan", "hongdan", "cheongdan"])
	var next := F.state("hongdan")
	parts.board.build_from_state(next, 0)
	parts.presenter.prime(next)
	var result := RuleEngine.new().apply(next, F.action("hongdan"))
	await parts.presenter.play(result.events)
	assert_eq(seen[-1], "hongdan")
	assert_eq(seen.count("hongdan"), 2, "a genuinely new round can complete the same combo")
	_free(parts)


func test_COMBO_assets_have_original_hash_true_alpha_and_safe_margins() -> void:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ComboEffect.ASSET_DIR + "manifest.json"))
	assert_eq(manifest.glyphs.size(), 12)
	assert_eq(manifest.events.size(), 8)
	for entry in manifest.glyphs:
		var path: String = ComboEffect.ASSET_DIR + entry.file
		assert_eq(FileAccess.get_sha256(path), entry.sha256)
		var image := (load(path) as Texture2D).get_image()
		assert_eq(image.get_size(), Vector2i(1024, 1024))
		assert_true(image.detect_alpha() != Image.ALPHA_NONE)
		var used := image.get_used_rect()
		assert_true(used.position.x > 0 and used.position.y > 0 and used.end.x < 1024 and used.end.y < 1024)
		assert_eq(image.get_pixel(0, 0).a, 0.0)
	assert_eq(FileAccess.get_sha256(ComboEffect.ASSET_DIR + "event_character_go.webp"), FileAccess.get_sha256(GoEffect.ASSET_DIR + "go_character.webp"))


func test_COMBO_separate_letters_stagger_grow_land_hold_and_fade() -> void:
	var effect := ComboEffect.new()
	_tree().root.add_child(effect)
	await _tree().process_frame
	assert_true(effect.play_combo("godori", Vector2(205, 889), 1.0))
	var tween := effect._tween
	tween.pause()
	tween.custom_step(0.03)
	assert_true(effect.glyphs[0].scale.x > effect.glyphs[1].scale.x)
	assert_eq(effect.glyphs[1].modulate.a, 0.0)
	tween.custom_step(0.09)
	assert_true(effect.glyphs[0].scale.x > 1.15)
	tween.custom_step(0.045)
	assert_true(effect.glyphs[1].scale.x > effect.glyphs[0].scale.x)
	tween.custom_step(0.28)
	for glyph in effect.glyphs:
		assert_true(glyph.scale.is_equal_approx(Vector2.ONE))
		assert_eq(glyph.modulate.a, 1.0)
	tween.custom_step(0.38)
	assert_true(effect.visible)
	tween.custom_step(0.08)
	assert_true(effect.glyphs[0].modulate.a < 1.0)
	tween.custom_step(0.25)
	assert_false(effect.visible)
	assert_null(effect._tween)
	effect.free()


func test_COMBO_optical_size_baseline_and_peak_fit_above_correct_cards_for_both_seats() -> void:
	var effect := ComboEffect.new()
	_tree().root.add_child(effect)
	await _tree().process_frame
	for key in F.IDS:
		for seat in 2:
			var s := F.state(key, seat)
			s.captured[seat] = B.cards(F.IDS[key])
			var parts := _parts(s)
			var anchor: Vector2 = parts.board.combo_anchor(key, seat)
			assert_eq(anchor.y, LayoutSpec.MY_CAP_Y if seat == 0 else LayoutSpec.OPP_CAP_Y)
			assert_true(anchor.x >= LayoutSpec.GROUP_X[ComboCatalog.group(key)] and anchor.x <= LayoutSpec.GROUP_X[ComboCatalog.group(key)] + LayoutSpec.GROUP_W[ComboCatalog.group(key)])
			assert_true(effect.play_combo(key, anchor, 1.0))
			effect._tween.pause()
			effect._tween.custom_step(0.45)
			var baseline := -1000.0
			for glyph in effect.glyphs:
				if not glyph.visible:
					continue
				var scale_y := glyph.size.y / glyph.texture.get_height()
				var at: float = glyph.position.y + float(glyph.texture.get_meta("baseline")) * scale_y
				if baseline > -999.0:
					assert_true(is_equal_approx(baseline, at), key + " common paint baseline")
				baseline = at
				var top: float = effect.position.y + glyph.position.y + glyph.pivot_offset.y * (1.0 - ComboEffect.PEAK)
				var bottom: float = top + glyph.size.y * ComboEffect.PEAK
				var left: float = effect.position.x + glyph.position.x + glyph.pivot_offset.x * (1.0 - ComboEffect.PEAK)
				assert_true(bottom < anchor.y, key + " clear of captured cards")
				assert_true(top > (LayoutSpec.MY_INFO_Y + LayoutSpec.INFO_H if seat == 0 else LayoutSpec.TOPBAR_H), key + " clear of information/bar")
				assert_true(left >= 0.0 and left + glyph.size.x * ComboEffect.PEAK <= 720.0, key + " inside stage")
				assert_eq(glyph.mouse_filter, Control.MOUSE_FILTER_IGNORE)
			_free(parts)
	effect.free()


func test_COMBO_cancel_invalid_key_and_speed_zero_hide_all_and_scale_duration() -> void:
	var effect := ComboEffect.new()
	_tree().root.add_child(effect)
	await _tree().process_frame
	assert_false(effect.play_combo("hongdan", Vector2(400, 889), 0.0))
	assert_false(effect.visible)
	assert_true(effect.play_combo("hongdan", Vector2(400, 889), 0.5))
	effect._tween.pause()
	effect._tween.custom_step(0.60)
	assert_false(effect.visible)
	assert_false(effect.play_combo("unknown", Vector2.ZERO, 1.0))
	assert_null(effect._tween)
	effect.free()


func test_COMBO_skip_and_new_round_cancel_remaining_queue_with_no_ghost_replay() -> void:
	for reason in ["skip", "prime"]:
		var s := B.make([[42], [38]], [], [])
		var parts := _parts(s)
		s.captured[0] = B.cards([4, 12, 29, 1, 5, 9])
		parts.board.build_from_state(s, 0)
		parts.presenter.speed = 0.1
		var seen := []
		parts.presenter.combo_announced.connect(func(key: String, _seat: int) -> void:
			seen.append(key)
			if reason == "skip":
				parts.presenter.skip()
			else:
				parts.presenter.prime(s))
		await parts.presenter.play([_score(s)])
		assert_eq(seen, ["godori"])
		parts.presenter.speed = 0.0
		await parts.presenter.play([_score(s)])
		assert_eq(seen, ["godori"], "canceled queue was already marked seen")
		_free(parts)


func test_COMBO_end_blocks_new_announcements_and_new_setup_aborts_old_event_list() -> void:
	var s := B.make([[42], [38]], [], [])
	var parts := _parts(s)
	var seen := []
	parts.presenter.combo_announced.connect(func(key: String, _seat: int) -> void: seen.append(key))
	s.captured[0] = B.cards(F.IDS.hongdan)
	parts.board.build_from_state(s, 0)
	parts.presenter._end_presented = true
	await parts.presenter.play([_score(s)])
	assert_eq(seen, [])
	parts.presenter.prime(s)
	var starts := []
	parts.presenter.event_started.connect(func(i: int, _event: GameEvent) -> void:
		starts.append(i)
		parts.presenter.prime(s))
	await parts.presenter.play([_score(s), _score(s)])
	assert_eq(starts, [0])
	_free(parts)


func test_COMBO_screen_cancel_skip_finish_speed_reset_remove_stops_visual_and_audio() -> void:
	var audio := AudioService.new()
	_tree().root.add_child(audio)
	for reason in ["skip", "finish", "speed", "reset", "remove"]:
		var screen := await _screen(F.state("godori"))
		screen.set_speed(1.0)
		screen._on_combo_announced("godori", 0)
		screen._on_sfx("snd_combo_godori")
		assert_true(screen.combo_effect.visible)
		match reason:
			"skip": screen.presenter.skip()
			"finish": screen._on_finished({"type": "stop", "winner": 0})
			"speed": screen.set_speed(0.0)
			"reset":
				screen.setup({"state": F.state("godori"), "seat_kinds": ["human", "human"], "speed": 0.0, "show_result": false})
				screen.human.submit(null)
			"remove": screen.get_parent().remove_child(screen)
		assert_false(screen.combo_effect.visible, reason)
		assert_null(screen.combo_effect._tween, reason)
		assert_false(screen._sfx.snd_combo_godori.playing, reason)
		screen.free()
	audio.free()


func test_COMBO_ogg_loads_dedicated_sfx_mute_volume_and_one_player() -> void:
	var audio := AudioService.new()
	_tree().root.add_child(audio)
	var screen := await _screen(F.state("godori"))
	screen.set_speed(1.0)
	for key in ComboCatalog.ORDER:
		var sound := ComboCatalog.sound(key)
		var stream := load(AudioService.sfx_path(sound)) as AudioStreamOggVorbis
		assert_not_null(stream)
		assert_true(stream.get_length() > 0.40 and stream.get_length() < 0.80)
		audio.set_volume("SFX", 0.0)
		screen._on_sfx(sound)
		var player: AudioStreamPlayer = screen._sfx[sound]
		assert_eq(player.bus, "SFX")
		assert_eq(player.max_polyphony, 1)
		assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")))
		screen._on_sfx(sound)
		assert_eq(screen._sfx[sound], player)
		audio.set_volume("SFX", 0.4)
		assert_false(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")))
		assert_true(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))), 0.4))
	screen._cancel_combo_effect()
	screen.free()
	audio.set_volume("SFX", 0.9)
	audio.free()


func test_COMBO_fast_queue_waits_for_original_go_voice_then_serializes_sound_and_go() -> void:
	var audio := AudioService.new()
	_tree().root.add_child(audio)
	var s := B.make([[42], [38]], [], [])
	var screen := await _screen(s)
	screen.set_speed(0.03)
	s.captured[0] = B.cards([4, 12, 29, 1, 5, 9])
	screen.board.build_from_state(s, 0)
	var heard := []
	screen.presenter.sfx.connect(func(sound: String) -> void:
		if sound.begins_with("snd_combo_") or sound == "snd_go":
			heard.append(sound)
			var playing: Array[String] = []
			for name in screen._sfx:
				if (String(name).begins_with("snd_combo_") or name in ["snd_go", "snd_stop"]) and screen._sfx[name].playing:
					playing.append("%s@%.3f" % [name, screen._sfx[name].get_playback_position()])
			assert_eq(playing.size(), 1, "starting %s while playing %s" % [sound, playing]))
	screen._on_sfx("snd_go")
	screen._sfx.snd_go.seek(1.75)
	await screen.presenter.play([_score(s), GameEvent.go_event(0, 1, 8)])
	assert_eq(heard, ["snd_combo_godori", "snd_combo_hongdan", "snd_go"])
	screen._cancel_go_effect()
	screen.free()
	audio.free()


func test_COMBO_queue_rechecks_busy_foreground_until_finish_and_cancels_while_waiting() -> void:
	# 재생 위치 추정치가 짧아도 playing 갱신이 늦는 믹서 경계를 결정적으로 모사한다.
	for canceled in [false, true]:
		var s := B.make([[42], [38]], [], [])
		var parts := _parts(s)
		await _tree().process_frame
		parts.presenter.speed = 0.01
		var busy := [true]
		var polls := [0]
		var seen := []
		parts.presenter.foreground_sound_delay = func(_include_go_stop: bool) -> float:
			polls[0] += 1
			return 0.001 if busy[0] else 0.0
		parts.presenter.combo_announced.connect(func(key: String, _seat: int) -> void:
			assert_false(busy[0], "do not start based on one estimate")
			seen.append(key))
		s.captured[0] = B.cards(F.IDS.godori)
		parts.board.build_from_state(s, 0)
		var release := _tree().create_timer(0.075)
		release.timeout.connect(func() -> void:
			busy[0] = false
			if canceled:
				parts.presenter.skip())
		await parts.presenter.play([_score(s)])
		assert_true(polls[0] >= 2, "must recheck readiness")
		assert_eq(seen, [] if canceled else ["godori"])
		parts.presenter.speed = 0.0
		await parts.presenter.play([_score(s)])
		assert_eq(seen, [] if canceled else ["godori"], "canceled completion does not replay")
		_free(parts)
