extends "res://tests/test_case.gd"
const B := preload("res://tests/support/deck_builder.gd")
const F := preload("res://tests/support/combo_fixture.gd")
const O := preload("res://tests/support/opponent_effect_fixture.gd")


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _screen(s: GameState, npc: NpcController, instant: bool = true) -> MatchScreen:
	var screen := MatchScreen.new()
	_tree().root.add_child(screen)
	screen.build_ui()
	screen.state = s
	screen.show_result = false
	screen.board.speed = 0.0
	screen.presenter.speed = 0.0
	screen.board.build_from_state(s, 0)
	screen.presenter.prime(s)
	screen.match_controller.start(s, [PlayerController.new(), npc], screen.presenter)
	screen.match_controller.speed = 0.0
	screen.refresh_info()
	await _tree().process_frame
	if not instant:
		screen.board.speed = 0.03
		screen.presenter.speed = 0.03
	return screen


func test_OPP_actual_npc_decisions_loop_engine_go_one_through_nine_and_caption() -> void:
	for count in range(1, 10):
		var s := O.go_state(count)
		var npc := O.go_npc(s)
		assert_not_null(npc)
		var screen := await _screen(s, npc)
		var seen := []
		var sounds := []
		screen.presenter.go_announced.connect(func(number: int, seat: int) -> void: seen.append([number, seat]))
		screen.presenter.sfx.connect(func(sound: String) -> void: sounds.append(sound))
		await screen.match_controller.run()
		assert_eq(seen, [[count, 1]], "NpcController → MatchController → RuleEngine → Presenter")
		assert_eq(sounds.count("snd_go"), 1)
		assert_eq(s.go_count[1], count)
		assert_eq(Settlement.points(s, 1, "stop").multipliers.go, 1 << maxi(0, count - 2))
		screen.set_speed(1.0)
		screen._on_go_announced(count, 1)
		assert_eq(screen._event_seat_label.text, "상대 · %d고" % count)
		assert_true(screen._event_seat_label.is_visible_in_tree())
		screen.go_effect.cancel()
		assert_false(screen._event_seat_label.is_visible_in_tree())
		screen.free()


func test_OPP_skip_between_lists_does_not_hide_the_next_go_effect() -> void:
	# 연출 목록 사이(상대가 생각하는 동안)에 skip 이 불리면 보드 속도가 0 으로 남아,
	# 그다음 목록의 고 이펙트·소리가 화면에서 조용히 사라지던 문제(지금은 탭으로 skip 을 부르는 화면 처리는 없다).
	var s := O.go_state(1)
	var screen := await _screen(s, O.go_npc(s), false)
	var visible_at_signal: Array[bool] = []
	screen.presenter.go_announced.connect(func(_count: int, _seat: int) -> void: visible_at_signal.append(screen.go_effect.visible))
	screen.presenter.skip()
	await screen.match_controller.run()
	assert_eq(visible_at_signal, [true], "skip 뒤에도 상대의 고 이펙트가 보인다")
	assert_eq(screen.board.speed, screen.presenter.speed, "목록이 끝나면 보드 속도가 원래대로")
	screen.free()


func test_OPP_skip_between_lists_does_not_hide_the_next_stop_effect() -> void:
	var screen := await _screen(O.stop_state(), NpcController.new(2, GameRng.new(1)), false)
	var visible_at_signal: Array[bool] = []
	screen.presenter.stop_announced.connect(func(_seat: int) -> void: visible_at_signal.append(screen.go_effect.visible))
	screen.presenter.skip()
	await screen.match_controller.run()
	assert_eq(visible_at_signal, [true], "skip 뒤에도 상대의 스톱 이펙트가 보인다")
	screen.free()


func test_OPP_actual_npc_stop_path_is_declared_stop_and_clears_at_finish() -> void:
	var screen := await _screen(O.stop_state(), NpcController.new(2, GameRng.new(1)), false)
	var seen := []
	var caption := []
	screen.presenter.stop_announced.connect(func(seat: int) -> void:
		seen.append(seat)
		caption.append(screen._event_seat_label.text))
	await screen.match_controller.run()
	assert_eq(seen, [1])
	assert_eq(caption, ["상대 · 스톱"])
	assert_true(screen.state.finished)
	assert_eq(screen.state.winner, 1)
	assert_false(screen.go_effect.visible)
	assert_false(screen._event_seat_label.is_visible_in_tree())
	screen.free()


func test_OPP_cross_seat_real_audio_finishes_before_next_go_or_stop() -> void:
	var audio := AudioService.new()
	_tree().root.add_child(audio)
	var s := B.make([[42], [38]], [], [])
	var screen := await _screen(s, NpcController.new(2, GameRng.new(1)), false)
	s.captured[0] = B.cards(F.IDS.hongdan)
	s.captured[1] = B.cards(F.IDS.godori)
	screen.board.build_from_state(s, 0)
	var heard := []
	var go_started: Array[int] = []
	screen.presenter.sfx.connect(func(sound: String) -> void:
		if sound == "snd_go":
			if not go_started.is_empty():
				var length: float = screen._sfx.snd_go.stream.get_length()
				assert_true(float(Time.get_ticks_msec() - go_started[-1]) / 1000.0 >= length - 0.05, "previous seat's full GO voice precedes this GO")
			go_started.append(Time.get_ticks_msec())
		elif sound == "snd_stop":
			assert_eq(go_started.size(), 2)
			var length: float = screen._sfx.snd_go.stream.get_length()
			assert_true(float(Time.get_ticks_msec() - go_started[-1]) / 1000.0 >= length - 0.05, "STOP follows both full GO voices")
		var active := 0
		for name in screen._sfx:
			if (String(name).begins_with("snd_combo_") or name in ["snd_go", "snd_stop"]) and screen._sfx[name].playing:
				active += 1
		assert_eq(active, 1)
		heard.append(sound))
	var mine := Scoring.score(s, 0)
	var opp := Scoring.score(s, 1)
	var stop := GameEvent.new()
	stop.kind = GameEvent.Kind.END
	stop.seat = 1
	stop.data = {"type": "stop", "declared_stop": true}
	await screen.presenter.play([GameEvent.score_event(1, opp.total, opp.items), GameEvent.score_event(0, mine.total, mine.items), GameEvent.go_event(1, 1, 8), GameEvent.go_event(0, 1, 8), stop])
	assert_eq(heard, ["snd_combo_godori", "snd_combo_hongdan", "snd_go", "snd_go", "snd_stop"])
	assert_eq(screen._event_seat_label.text, "상대 · 스톱")
	screen._cancel_go_effect()
	screen.free()
	audio.free()


func test_OPP_actual_npc_capture_loop_completes_all_eight_at_its_captured_group() -> void:
	for key in F.IDS:
		var screen := await _screen(F.state(key, 1), NpcController.new(2, GameRng.new(80)))
		var seen := []
		screen.presenter.combo_announced.connect(func(name: String, seat: int) -> void:
			seen.append([name, seat])
			assert_eq(screen.board.combo_anchor(name, seat).y, LayoutSpec.OPP_CAP_Y))
		await screen.match_controller.run()
		assert_eq(seen, [[key, 1]], "real NPC capture: " + key)
		assert_true(ComboCatalog.completed(screen.state.captured[1]).has(key))
		var scored := Scoring.score(screen.state, 1)
		await screen.presenter.play([GameEvent.score_event(1, scored.total, scored.items)])
		assert_eq(seen.size(), 1)
		screen.free()


func test_OPP_interleaved_mine_and_opponent_queue_sound_seat_and_cancel_caption() -> void:
	var s := B.make([[42], [38]], [], [])
	var screen := await _screen(s, NpcController.new(2, GameRng.new(1)))
	s.captured[0] = B.cards(F.IDS.hongdan)
	s.captured[1] = B.cards(F.IDS.godori)
	screen.board.build_from_state(s, 0)
	var seen := []
	var sounds := []
	screen.presenter.combo_announced.connect(func(key: String, seat: int) -> void: seen.append([key, seat]))
	screen.presenter.sfx.connect(func(sound: String) -> void: sounds.append(sound))
	var mine := Scoring.score(s, 0)
	var opp := Scoring.score(s, 1)
	await screen.presenter.play([GameEvent.score_event(1, opp.total, opp.items), GameEvent.score_event(0, mine.total, mine.items), GameEvent.go_event(1, 1, 8), GameEvent.go_event(0, 1, 8)])
	assert_eq(seen, [["godori", 1], ["hongdan", 0]])
	assert_eq(sounds, ["snd_combo_godori", "snd_combo_hongdan", "snd_go", "snd_go"])
	screen.set_speed(1.0)
	screen._on_go_announced(2, 0)
	assert_eq(screen._event_seat_label.text, "나 · 2고")
	screen._on_go_announced(2, 1)
	assert_eq(screen._event_seat_label.text, "상대 · 2고")
	screen.presenter.skip()
	assert_false(screen._event_seat_label.is_visible_in_tree())
	assert_eq(screen._event_seat_label.text, "")
	screen.free()


func test_OPP_restore_prime_and_new_round_remove_cancel_all_effect_nodes() -> void:
	var s := O.go_state(4)
	s.captured[1] = B.cards([0, 8, 28, 40, 44, 4, 12, 29, 13, 17, 25, 1, 5, 9, 21, 33, 37])
	var screen := await _screen(s, NpcController.new(2, GameRng.new(1)))
	var seen := []
	screen.presenter.combo_announced.connect(func(key: String, _seat: int) -> void: seen.append(key))
	screen.presenter.go_announced.connect(func(count: int, _seat: int) -> void: seen.append(count))
	var scored := Scoring.score(s, 1)
	await screen.presenter.play([GameEvent.score_event(1, scored.total, scored.items), GameEvent.go_event(1, 3, 8)])
	assert_eq(seen, [], "restored opponent events do not repeat")
	screen.set_speed(1.0)
	screen._on_go_announced(4, 1)
	screen._on_combo_announced("godori", 1)
	screen.setup({"state": O.go_state(1), "controllers": [PlayerController.new(), PlayerController.new()], "speed": 0.0, "show_result": false})
	assert_false(screen.go_effect.visible)
	assert_false(screen.combo_effect.visible)
	assert_eq(screen._event_seat_label.text, "")
	screen.set_speed(1.0)
	screen._on_go_announced(1, 1)
	screen.get_parent().remove_child(screen)
	assert_false(screen._event_seat_label.is_visible_in_tree())
	assert_false(screen.go_effect.visible)
	screen.free()
