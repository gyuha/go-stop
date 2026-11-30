extends "res://tests/test_case.gd"
## 바닥(보드) 흔들림은 특별한 때만, 나와 상대 모두에게: 고 상태에서 칠 때(고 횟수에 비례), 피 가져오기 이벤트·폭탄·뻑,
## 족보(고도리·홍단·청단·초단·광) 새로 완성, 판 종료. 한 수에 가장 센 하나만 한 번 흔들고, 흔들 때 진동도 울린다.

const B := preload("res://tests/support/deck_builder.gd")
const Z := GameEvent.Zone

var eng := RuleEngine.new()


func _make(s: GameState, prime: bool = true) -> Dictionary:
	var board := BoardView.new()
	board.speed = 0.0
	var pres := Presenter.new()
	pres.board = board
	pres.speed = 0.0
	pres.my_seat = 0
	board.build_from_state(s, 0)
	if prime:
		pres.prime(s)
	return {"board": board, "pres": pres}


func _free(p: Dictionary) -> void:
	p["pres"].free()
	p["board"].free()


func _items(d: Dictionary = {}) -> Dictionary:
	var out := {"kwang": 0, "godori": 0, "hong": 0, "cheong": 0, "cho": 0, "yeol": 0, "tee": 0, "pee": 0}
	out.merge(d, true)
	return out


func test_SHAKE_ordinary_play_does_not_shake() -> void:
	var s := B.make([[0, 4], [8]], [], [])
	var p := _make(s)
	await p["pres"].play([GameEvent.move(0, 0, Z.HAND, Z.FLOOR), GameEvent.score_event(0, 0, _items()), GameEvent.score_event(1, 0, _items())])
	assert_eq(p["board"].shake_count, 0, "평범한 한 수는 흔들리지 않는다")
	_free(p)


func test_SHAKE_my_play_in_go_state_shakes() -> void:
	var s := B.make([[0, 4], [8]], [], [])
	var p := _make(s)
	await p["pres"].play([GameEvent.go_event(0, 1, 7)])
	assert_eq(p["board"].shake_count, 0, "고를 외치는 것만으로는 흔들리지 않는다")
	await p["pres"].play([GameEvent.move(0, 0, Z.HAND, Z.FLOOR)])
	assert_eq(p["board"].shake_count, 1, "고 상태에서 내가 칠 때 바닥이 흔들린다")
	await p["pres"].play([GameEvent.move(0, 0, Z.FLOOR, Z.CAPTURED)])
	assert_eq(p["board"].shake_count, 1, "먹는 이동은 흔들지 않는다(치는 순간만)")
	_free(p)


func test_SHAKE_go_state_play_shakes_for_either_seat() -> void:
	var s := B.make([[0], [8, 9]], [], [])
	var p := _make(s)
	await p["pres"].play([GameEvent.go_event(1, 1, 7), GameEvent.move(1, 8, Z.HAND, Z.FLOOR)])
	assert_eq(p["board"].shake_log, [1.0], "상대가 고 상태에서 쳐도 바닥이 흔들린다")
	await p["pres"].play([GameEvent.move(0, 0, Z.HAND, Z.FLOOR)])
	assert_eq(p["board"].shake_log, [1.0], "상대만 고 상태면 내가 칠 때는 흔들리지 않는다(고를 부른 사람이 칠 때만)")
	var q := _make(s)
	await q["pres"].play([GameEvent.go_event(0, 1, 7), GameEvent.move(0, 0, Z.HAND, Z.FLOOR)])
	assert_eq(q["board"].shake_log, [1.0], "내가 고 상태에서 쳐도 흔들린다")
	_free(p)
	_free(q)


func test_SHAKE_go_strength_scales_with_go_count() -> void:
	var s := B.make([[0, 4], [8]], [], [])
	var p := _make(s)
	for n in range(1, 7):
		await p["pres"].play([GameEvent.go_event(0, n, 7 + n), GameEvent.move(0, 0, Z.HAND, Z.FLOOR)])
	assert_eq(p["board"].shake_log, [1.0, 1.25, 1.5, 1.75, 2.0, 2.0], "1고 1.0 에서 25%씩 늘다 최대 2.0")
	_free(p)


func test_SHAKE_one_shake_per_play_strongest_wins() -> void:
	var s := B.make([[0, 4], [8]], [], [])
	var p := _make(s)
	await p["pres"].play([GameEvent.go_event(0, 1, 7)])
	# 고 상태 치기(1.0) + 쪽(2.0) + 새 고도리(2.0): 가장 센 2.0 을 한 번만, 동률이면 먼저 일어난 쪽
	await p["pres"].play([GameEvent.move(0, 0, Z.HAND, Z.FLOOR), GameEvent.special_event(0, GameEvent.Special.JJOK),
		GameEvent.score_event(0, 5, _items({"godori": 5}))])
	assert_eq(p["board"].shake_log, [2.0])
	await p["pres"].play([GameEvent.move(0, 4, Z.HAND, Z.FLOOR), GameEvent.special_event(0, GameEvent.Special.JJOK),
		GameEvent.special_event(0, GameEvent.Special.BOMB)])
	assert_eq(p["board"].shake_log, [2.0, 3.0], "폭탄(3.0)이 쪽(2.0)보다 세다")
	_free(p)


func _steal_case(s: GameState, action: GameAction) -> Array:
	var p := _make(s)
	var r := eng.apply(s, action)
	assert_true(r.ok(), r.error)
	await p["pres"].play(r.events)
	var log: Array = p["board"].shake_log.duplicate()
	_free(p)
	return log


func test_SHAKE_steal_event_jjok_ddadak_ppuk_eat_clean() -> void:
	var cases := {
		"쪽": [B.make([[0], [4]], [16], [2, 24], {"captured": [[], [6]]}), GameAction.play_card(0, 0)],
		"따닥": [B.make([[0], [4]], [2, 3], [1, 24], {"captured": [[], [6]]}), GameAction.play_card(0, 0)],
		"뻑 먹기": [B.make([[3], [4]], [0, 1, 2], [28], {"captured": [[], [6]]}), GameAction.play_card(0, 3)],
		"자뻑": [B.make([[3], [4]], [0, 1, 2], [28], {"captured": [[], [6]], "ppuk_months": [[1], []]}), GameAction.play_card(0, 3)],
		"싹쓸이": [B.make([[0], [4]], [2, 28], [29, 24], {"captured": [[], [6]]}), GameAction.play_card(0, 0)],
	}
	for name in cases:
		var log: Array = await _steal_case(cases[name][0], cases[name][1])
		assert_eq(log, [2.0], "%s: 피를 가져오는 이벤트는 세기 2.0 으로 한 번" % name)


func test_SHAKE_steal_event_shakes_even_without_pee_to_take_and_for_opponent() -> void:
	var none: Array = await _steal_case(B.make([[0], [4]], [16], [2, 24]), GameAction.play_card(0, 0))
	assert_eq(none, [2.0], "상대에게 피가 없어도 이벤트가 나면 흔든다")
	var opp: Array = await _steal_case(B.make([[4], [0]], [16], [2, 24], {"seat": 1}), GameAction.play_card(1, 0))
	assert_eq(opp, [2.0], "상대가 일으킨 쪽에도 흔든다")


func test_SHAKE_steal_event_shakes_when_the_causing_card_lands() -> void:
	# 쪽: 더미에서 뒤집은 카드(2)가 닿는 순간. 낸 카드(0)는 평범한 한 수라 흔들지 않는다.
	var s := B.make([[0], [4]], [16], [2, 24])
	var p := _make(s)
	var r := eng.apply(s, GameAction.play_card(0, 0))
	var landings: Array = []
	for i in r.events.size():
		var e: GameEvent = r.events[i]
		if e.kind == GameEvent.Kind.MOVE and e.to_zone == Z.FLOOR:
			landings.append(i)
	assert_eq(landings.size(), 2, "낸 카드와 뒤집은 카드가 차례로 닿는다")
	var shaken_after := []
	# 한 번에 재생하며 어느 이벤트에서 흔들었는지 본다
	p["pres"].event_started.connect(func(i: int, _e: GameEvent) -> void: shaken_after.append([i, p["board"].shake_count]))
	await p["pres"].play(r.events)
	var first_shake_event := -1
	for rec in shaken_after:
		if first_shake_event == -1 and int(rec[1]) == 1:
			first_shake_event = int(rec[0])
	assert_true(first_shake_event > int(landings[1]), "뒤집은 카드가 닿은 뒤에 흔들었다(이벤트 %d, 뒤집은 카드 착지 %d)" % [first_shake_event, landings[1]])
	assert_eq(p["board"].shake_log, [2.0])
	_free(p)


func test_SHAKE_bomb_shakes_once_at_three() -> void:
	var s := B.make([[0, 1, 2, 24], [4]], [3, 16], [28])
	var log: Array = await _steal_case(s, GameAction.play_bomb(0, [0, 1, 2]))
	assert_eq(log, [3.0], "폭탄: 카드 3장이 닿아도 한 번, 세기 3.0")
	var s2 := B.make([[0, 1, 2, 24], [4]], [3, 16], [28])
	s2.go_count[0] = 2
	var log2: Array = await _steal_case(s2, GameAction.play_bomb(0, [0, 1, 2]))
	assert_eq(log2, [3.0], "고 상태(1.25)에서 폭탄을 쳐도 가장 센 3.0 하나")


func test_SHAKE_ppuk_shakes_lightly() -> void:
	var log: Array = await _steal_case(B.make([[0], [4]], [1], [2, 24]), GameAction.play_card(0, 0))
	assert_eq(log, [1.0], "뻑(첫뻑 정산 포함)은 약하게 한 번")
	var opp: Array = await _steal_case(B.make([[4], [0]], [1], [2, 24], {"seat": 1}), GameAction.play_card(1, 0))
	assert_eq(opp, [1.0], "상대가 낸 뻑에도")


func test_SHAKE_opponent_combo_shakes() -> void:
	var s := B.make([[0], [8]], [], [])
	var p := _make(s)
	await p["pres"].play([GameEvent.score_event(1, 5, _items({"godori": 5}))])
	assert_eq(p["board"].shake_log, [2.0], "상대가 족보를 완성해도 흔들린다")
	await p["pres"].play([GameEvent.score_event(1, 5, _items({"godori": 5}))])
	assert_eq(p["board"].shake_count, 1, "그대로면 다시 흔들리지 않는다")
	_free(p)


func test_SHAKE_game_end_shakes_strongly() -> void:
	var s := B.make([[5, 6], [9]], [16], [20, 21], {"captured": [[0, 8, 28, 40, 44], []]})
	var p := _make(s)
	var r := eng.apply(s, GameAction.play_card(0, 5))
	await p["pres"].play(r.events)
	assert_eq(p["board"].shake_count, 0, "손패가 남은 평범한 한 수(스톱을 묻는 중)는 흔들리지 않는다")
	var r2 := eng.apply(s, GameAction.stop(0))
	await p["pres"].play(r2.events)
	assert_eq(p["board"].shake_log, [3.0], "스톱으로 판이 끝날 때 크게 한 번")
	_free(p)
	# 마지막 패를 내서 자동 스톱: 끝 이벤트(3.0)가 같은 수의 다른 흔들림보다 세다
	var s2 := B.make([[5], [9]], [16], [20, 21], {"captured": [[0, 8, 28, 40, 44], []]})
	var p2 := _make(s2)
	var r3 := eng.apply(s2, GameAction.play_card(0, 5))
	await p2["pres"].play(r3.events)
	assert_eq(p2["board"].shake_log, [3.0])
	_free(p2)


func test_SHAKE_real_engine_opponent_go_state_play_shakes_by_go_count() -> void:
	var s := B.make([[0], [4, 5]], [16], [20, 21], {"seat": 1})
	s.go_count[1] = 2
	var p := _make(s)
	var r := eng.apply(s, GameAction.play_card(1, 4))
	assert_true(r.ok(), r.error)
	await p["pres"].play(r.events)
	assert_eq(p["board"].shake_log, [1.25], "상대가 2고 상태에서 평범하게 쳐도 1.25 로 흔들린다")
	_free(p)


func test_SHAKE_three_ppuk_end_is_the_strongest() -> void:
	var s := B.make([[0], [4]], [1], [2, 24])
	s.ppuk_count[0] = 2
	var p := _make(s)
	var r := eng.apply(s, GameAction.play_card(0, 0))
	assert_eq(s.end_reason, "three_ppuk")
	await p["pres"].play(r.events)
	assert_eq(p["board"].shake_log, [3.0], "삼뻑: 뻑(1.0)보다 판 종료(3.0) 하나만")
	_free(p)


func test_SHAKE_nagari_end_shakes() -> void:
	var s := B.make([[0], [8]], [], [])
	var p := _make(s)
	await p["pres"].play([GameEvent.end_event({"type": "nagari", "winner": -1, "score": 0, "points": 0, "multipliers": {}})])
	assert_eq(p["board"].shake_log, [3.0], "나가리로 끝날 때도 끝 연출")
	_free(p)


func test_SHAKE_game_end_by_start_win_shakes_before_notice() -> void:
	var s := B.make([[0, 1, 2, 3, 12], [4, 8, 13, 17, 21]], [24, 28], [29, 30, 31])
	eng.check_start_wins(s)
	assert_true(s.finished)
	var scr: MatchScreen = load("res://game/match_screen.tscn").instantiate()
	Engine.get_main_loop().root.add_child(scr)
	scr.setup({"state": s, "seat_kinds": ["human", "npc:1"], "speed": 0.0, "show_result": false})
	assert_eq(scr.board.shake_log, [3.0], "총통으로 시작하자마자 끝나도 끝 연출(3.0)로 한 번 흔든다")
	scr.queue_free()
	await Engine.get_main_loop().process_frame


func test_SHAKE_setting_off_disables_visual_shake() -> void:
	var b := BoardView.new()
	b.speed = 0.0
	b.shake_floor(2.0)
	assert_eq(b.visual_shake_count, 1, "기본은 켜짐")
	b.floor_shake_enabled = false
	b.shake_floor(2.0)
	assert_eq(b.shake_count, 2, "규칙상 일어난 흔들림은 센다")
	assert_eq(b.visual_shake_count, 1, "끄면 화면은 흔들리지 않는다")
	b.free()


func test_SHAKE_vibration_follows_strength() -> void:
	var b := BoardView.new()
	b.speed = 0.0
	var got: Array = []
	b.vibrate_fn = func(ms: int) -> void: got.append(ms)
	for strength in [1.0, 1.5, 2.0, 2.5, 3.0]:
		b.shake_floor(strength)
	assert_eq(got, [20, 30, 40, 60, 80], "세기 1.0·2.0·3.0 은 20·40·80ms, 사이는 보간")
	b.free()


func test_SHAKE_vibration_off_does_not_vibrate() -> void:
	var b := BoardView.new()
	b.speed = 0.0
	var got: Array = []
	b.vibrate_fn = func(ms: int) -> void: got.append(ms)
	b.vibrate_enabled = false
	b.shake_floor(3.0)
	assert_eq(got, [], "진동 설정이 꺼지면 울리지 않는다")
	b.vibrate_enabled = true
	b.floor_shake_enabled = false
	b.shake_floor(3.0)
	assert_eq(got, [80], "바닥 흔들림을 꺼도 진동은 별개 설정이라 울린다")
	b.free()


func test_SHAKE_new_combo_shakes_once() -> void:
	for item in ["godori", "hong", "cheong", "cho", "kwang"]:
		var s := B.make([[0], [8]], [], [])
		var p := _make(s)
		await p["pres"].play([GameEvent.score_event(0, 5, _items({item: 3}))])
		assert_eq(p["board"].shake_count, 1, "%s 가 새로 완성되면 흔들린다" % item)
		await p["pres"].play([GameEvent.score_event(0, 5, _items({item: 3}))])
		assert_eq(p["board"].shake_count, 1, "%s 가 그대로면 다시 흔들리지 않는다" % item)
		_free(p)


func test_SHAKE_other_items_do_not_shake() -> void:
	var s := B.make([[0], [8]], [], [])
	var p := _make(s)
	await p["pres"].play([GameEvent.score_event(0, 2, _items({"yeol": 1, "pee": 2, "tee": 1}))])
	assert_eq(p["board"].shake_count, 0, "열·띠·피 점수는 족보가 아니다")
	_free(p)


func test_SHAKE_kwang_increase_shakes() -> void:
	var s := B.make([[0], [8]], [], [])
	var p := _make(s)
	await p["pres"].play([GameEvent.score_event(0, 3, _items({"kwang": 3}))])
	await p["pres"].play([GameEvent.score_event(0, 4, _items({"kwang": 4}))])
	assert_eq(p["board"].shake_count, 2, "3광 → 4광 도 새 족보 점수라 흔든다")
	_free(p)


func test_SHAKE_primed_state_does_not_shake_on_restore() -> void:
	# 이어하기: 이미 가진 족보와 고 횟수로는 첫 이벤트에서 흔들지 않는다.
	var s := B.make([[0], [8]], [], [], {"captured": [[4, 12, 29], []]})
	s.go_count[0] = 1
	var p := _make(s)
	assert_eq(int(p["pres"]._items[0]["godori"]), 5, "시작 상태의 고도리를 기억한다")
	await p["pres"].play([GameEvent.score_event(0, 5, _items({"godori": 5}))])
	assert_eq(p["board"].shake_count, 0, "이미 있던 고도리는 새로 완성된 것이 아니다")
	await p["pres"].play([GameEvent.move(0, 0, Z.HAND, Z.FLOOR)])
	assert_eq(p["board"].shake_count, 1, "복원한 판의 고 상태도 이어진다")
	_free(p)


func test_SHAKE_real_engine_godori_completion() -> void:
	# 고도리 두 장을 가진 채 8월 새(29)를 바닥에서 맞춰 먹으면 고도리가 완성된다.
	var s := B.make([[28, 0], [8]], [29], [10, 11], {"captured": [[4, 12], []]})
	var p := _make(s)
	var r := eng.apply(s, GameAction.play_card(0, 28))
	assert_true(r.ok(), r.error)
	await p["pres"].play(r.events)
	assert_true(p["board"].shake_count >= 1, "내가 고도리를 완성한 수에서 바닥이 흔들린다")
	_free(p)
	# 같은 수를 고도리 없이 두면 흔들리지 않는다
	var s2 := B.make([[28, 0], [8]], [29], [10, 11], {"captured": [[], []]})
	var p2 := _make(s2)
	var r2 := eng.apply(s2, GameAction.play_card(0, 28))
	assert_true(r2.ok(), r2.error)
	await p2["pres"].play(r2.events)
	assert_eq(p2["board"].shake_count, 0, "족보가 안 되는 같은 수는 흔들리지 않는다")
	_free(p2)


func test_SHAKE_screen_primes_presenter_from_state() -> void:
	var s := B.make([[0, 4], [8, 9]], [20], [10, 11], {"captured": [[4, 12, 29], []]})
	s.go_count[0] = 2
	var scr: MatchScreen = load("res://game/match_screen.tscn").instantiate()
	Engine.get_main_loop().root.add_child(scr)
	scr.setup({"state": s, "seat_kinds": ["human", "npc:1"], "speed": 0.0})
	assert_eq(int(scr.presenter._items[0].get("godori", 0)), 5, "화면이 시작 상태의 족보를 프레젠터에 알려 준다")
	assert_eq(int(scr.presenter._go[0]), 2, "고 횟수도")
	scr.queue_free()
	await Engine.get_main_loop().process_frame
