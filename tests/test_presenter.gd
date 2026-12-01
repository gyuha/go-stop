extends "res://tests/test_case.gd"

const B := preload("res://tests/support/deck_builder.gd")
const AutoPlay := preload("res://tests/support/auto_play.gd")
const Z := GameEvent.Zone

var eng := RuleEngine.new()


func _make(s: GameState) -> Dictionary:
	var board := BoardView.new()
	board.speed = 0.0
	var pres := Presenter.new()
	pres.board = board
	pres.speed = 0.0
	board.build_from_state(s, 0)
	return {"board": board, "pres": pres}


func _free(parts: Dictionary) -> void:
	parts["pres"].free()
	parts["board"].free()


func _ids(cards: Array) -> Array:
	var out: Array = cards.map(func(c: Card) -> int: return c.id)
	out.sort()
	return out


func _matches(parts: Dictionary, s: GameState) -> String:
	var b: BoardView = parts["board"]
	for seat in 2:
		if b.zone_ids(Z.HAND, seat) != _ids(s.hands[seat]):
			return "좌석 %d 손패" % seat
		if b.zone_ids(Z.CAPTURED, seat) != _ids(s.captured[seat]):
			return "좌석 %d 획득패" % seat
	if b.zone_ids(Z.FLOOR) != _ids(s.floor_cards):
		return "바닥"
	return ""


func test_PRES_board_from_state_matches_zones() -> void:
	for seed_value in [5, 6, 7, 8]:
		var s := eng.new_game(seed_value, 0)
		var parts := _make(s)
		assert_eq(_matches(parts, s), "", "시드 %d" % seed_value)
		var expected: int = s.hands[0].size() + s.hands[1].size() + s.floor_cards.size() \
			+ s.captured[0].size() + s.captured[1].size()
		assert_eq(parts["board"].views.size(), expected, "손패+바닥+획득패 만큼 뷰가 있음 (더미는 뷰 없음)")
		assert_eq(parts["board"].stock_count, s.stock.size())
		_free(parts)


func test_PRES_events_play_in_order() -> void:
	var s := B.make([[0], [4]], [], [])
	var parts := _make(s)
	var seen := []
	parts["pres"].event_started.connect(func(i: int, _e: GameEvent) -> void: seen.append(i))
	var events := [
		GameEvent.move(0, 0, Z.HAND, Z.FLOOR),
		GameEvent.move(0, 0, Z.FLOOR, Z.CAPTURED),
		GameEvent.move(1, 4, Z.HAND, Z.FLOOR),
	]
	await parts["pres"].play(events)
	assert_eq(seen, [0, 1, 2], "이벤트가 순서대로 시작됨")
	var b: BoardView = parts["board"]
	assert_true(b.views[0].order < b.views[4].order, "먼저 일어난 이동이 먼저 반영됨")
	assert_eq(b.views[0].zone, Z.CAPTURED)
	assert_eq(b.views[4].zone, Z.FLOOR)
	_free(parts)


func test_PRES_full_games_board_follows_events() -> void:
	for seed_value in [3, 7, 12, 21, 40, 55]:
		var s := eng.new_game(seed_value, seed_value % 2)
		var parts := _make(s)
		var guard := 0
		while not s.finished and guard < 100:
			var r := eng.apply(s, AutoPlay.next_action(eng, s))
			assert_true(r.ok(), r.error)
			var seen := []
			parts["pres"].event_started.connect(func(i: int, _e: GameEvent) -> void: seen.append(i))
			await parts["pres"].play(r.events)
			for conn in parts["pres"].event_started.get_connections():
				parts["pres"].event_started.disconnect(conn["callable"])
			assert_eq(seen, range(r.events.size()), "시드 %d 이벤트 순서" % seed_value)
			var diff := _matches(parts, s)
			assert_eq(diff, "", "시드 %d 액션 %d 뒤 뷰가 상태와 다름" % [seed_value, guard])
			if diff != "":
				break
			guard += 1
		_free(parts)


func test_PRES_layout_inside_canvas() -> void:
	for seed_value in [4, 9, 30]:
		var s := eng.new_game(seed_value, 0)
		var parts := _make(s)
		var guard := 0
		while not s.finished and guard < 100:
			var r := eng.apply(s, AutoPlay.next_action(eng, s))
			await parts["pres"].play(r.events)
			var b: BoardView = parts["board"]
			for id in b.targets:
				var t: Dictionary = b.targets[id]
				var pos: Vector2 = t["pos"]
				var extent := Vector2(102, 158) * float(t["scale"])
				assert_true(pos.x >= -1.0 and pos.y >= -1.0, "카드 %d 가 왼쪽/위로 벗어남 %s" % [id, str(pos)])
				assert_true(pos.x + extent.x <= 721.0 and pos.y + extent.y <= 1281.0, "카드 %d 가 오른쪽/아래로 벗어남 %s" % [id, str(pos)])
			guard += 1
		_free(parts)


func test_PRES_banner_for_ppuk() -> void:
	var s := B.make([[0], [4]], [1], [2, 24])
	var parts := _make(s)
	var texts := []
	parts["pres"].banner.connect(func(t: String, _p: String) -> void: texts.append(t))
	var r := eng.apply(s, GameAction.play_card(0, 0))
	await parts["pres"].play(r.events)
	assert_true(texts.has("뻑"))
	assert_true(texts.has("첫뻑"))
	_free(parts)


func test_PRES_first_ppuk_announces_side_payment() -> void:
	var s := B.make([[0], [4]], [1], [2, 24])
	var parts := _make(s)
	var got := []
	parts["pres"].side_payment.connect(func(seat: int, score: int) -> void: got.append([seat, score]))
	var r := eng.apply(s, GameAction.play_card(0, 0))
	await parts["pres"].play(r.events)
	assert_eq(got, [[0, 7]], "첫뻑은 받는 쪽과 점수를 알린다")
	_free(parts)


func test_PRES_banner_uses_other_variant_for_opponent() -> void:
	var s := B.make([[0], [4]], [1], [2, 24])
	var parts := _make(s)
	var paths := []
	parts["pres"].banner.connect(func(_t: String, p: String) -> void: paths.append(p))
	parts["pres"].my_seat = 1  # 내가 좌석 1 이면 좌석 0 의 뻑은 상대 것
	var r := eng.apply(s, GameAction.play_card(0, 0))
	await parts["pres"].play(r.events)
	assert_true(paths.any(func(p: String) -> bool: return p.ends_with("bbuk_other.webp")), str(paths))
	_free(parts)


func test_PRES_skip_makes_board_instant() -> void:
	var s := B.make([[0], [4]], [], [])
	var parts := _make(s)
	parts["board"].speed = 1.0
	parts["pres"].speed = 1.0
	parts["pres"].skip()
	assert_eq(parts["board"].speed, 0.0)
	_free(parts)


func test_PRES_hand_marking_and_tap_signal() -> void:
	var s := B.make([[0, 24], [4]], [2], [28])
	var parts := _make(s)
	var b: BoardView = parts["board"]
	b.mark_hand([0, 24], [0])
	assert_true(b.views[0].marker_visible(), "맞는 패 위에는 삼각 표시")
	assert_false(b.views[24].marker_visible())
	assert_eq(b.views[0].mouse_filter, Control.MOUSE_FILTER_STOP)
	b.mark_hand([0], [0])
	assert_eq(b.views[24].modulate, UiTheme.DIM, "낼 수 없는 패는 흐리게")
	assert_eq(b.views[24].mouse_filter, Control.MOUSE_FILTER_IGNORE)
	var got := []
	b.views[0].tapped.connect(func(id: int) -> void: got.append(id))
	b.views[0].tap()
	assert_eq(got, [0])
	_free(parts)


func test_PRES_bomb_dummy_view_is_created_and_removed() -> void:
	var s := B.make([[0, 1, 2, 24], [4, 5]], [3, 16], [28, 29, 25])
	var parts := _make(s)
	var r := eng.apply(s, GameAction.play_bomb(0, [0, 1, 2]))
	await parts["pres"].play(r.events)
	var dummies: Array = parts["board"].views.keys().filter(func(id: int) -> bool: return id >= 100)
	assert_eq(dummies.size(), 2, "폭탄 더미 2장이 손에 생김")
	assert_eq(_matches(parts, s), "")
	eng.apply(s, GameAction.play_card(1, 4))
	var r2 := eng.apply(s, GameAction.play_bomb_dummy(0))
	await parts["pres"].play(r2.events)
	var left: Array = parts["board"].views.keys().filter(func(id: int) -> bool: return id >= 100)
	assert_eq(left.size(), 1, "낸 더미는 사라짐")
	_free(parts)
