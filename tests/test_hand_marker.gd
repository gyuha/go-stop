extends "res://tests/test_case.gd"
## 손패 삼각 표시: 같은 월 네 장이 모두 보이면 회색(굳은 패), 아직 상대 손·더미에 남아 있을 수 있으면 초록.

const B := preload("res://tests/support/deck_builder.gd")


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _color_of(s: GameState, id: int) -> Variant:
	var scr: MatchScreen = load("res://game/match_screen.tscn").instantiate()
	_tree().root.add_child(scr)
	scr.setup({"state": s, "seat_kinds": ["human", "npc:1"], "speed": 0.0})
	await _tree().process_frame
	await _tree().process_frame
	var v: CardView = scr.board.views[id]
	var out: Variant = v.marker_color() if v.marker_visible() else null
	scr.queue_free()
	await _tree().process_frame
	return out


const REST := [20, 21, 22, 23, 24, 25]


func test_MARK_green_when_rest_in_opponent_hand_or_stock() -> void:
	# 1월 손패 0, 바닥 1, 나머지(2,3)가 상대 손 / 더미에 있음 → 초록
	assert_eq(await _color_of(B.make([[0, 16], [2, 3]], [1], REST), 0), UiTheme.MARKER_OPEN, "상대 손에 있으면 초록")
	assert_eq(await _color_of(B.make([[0, 16], [8, 9]], [1], [2, 3, 21, 22, 23, 24]), 0), UiTheme.MARKER_OPEN, "더미에 있으면 초록")
	assert_eq(await _color_of(B.make([[0, 16], [2, 9]], [1], [3, 21, 22, 23, 24, 25]), 0), UiTheme.MARKER_OPEN, "일부는 상대 손, 일부는 더미여도 초록")
	assert_eq(await _color_of(B.make([[0, 16], [3, 9]], [1, 2], REST), 0), UiTheme.MARKER_OPEN, "세 장만 보이고 한 장이 상대 손에 있어도 초록")


func test_MARK_gray_when_all_four_visible() -> void:
	# 나머지가 모두 바닥에 있음
	assert_eq(await _color_of(B.make([[0, 16], [8, 9]], [1, 2, 3], REST), 0), UiTheme.MARKER, "모두 바닥에 있으면 회색")
	# 나머지가 내/상대 획득패에 있음
	assert_eq(await _color_of(B.make([[0, 16], [8, 9]], [1], REST, {"captured": [[2], [3]]}), 0), UiTheme.MARKER, "획득패에 있으면 회색")
	# 내가 2장 들고 바닥에 2장
	assert_eq(await _color_of(B.make([[0, 1, 16], [8, 9]], [2, 3], REST), 0), UiTheme.MARKER, "내가 2장, 바닥 2장이면 회색")
	# 내가 3장 들고 바닥에 1장이면 삼각 대신 폭탄 표시가 붙는다(test_MARK_bomb_on_three_in_hand_with_one_on_floor)
	assert_eq(await _color_of(B.make([[0, 1, 2], [8, 9]], [3], REST), 0), null, "내가 3장, 바닥 1장이면 삼각 대신 폭탄")


func test_MARK_no_marker_without_floor_match() -> void:
	assert_eq(await _color_of(B.make([[0, 16], [8, 9]], [4], REST), 0), null, "바닥에 짝이 없으면 표시 없음")


func test_MARK_opponent_hand_is_not_peeked() -> void:
	# 상대 손에 있든 더미에 있든 보이지 않는 패는 똑같이 취급한다(정보 유출 방지).
	var a = await _color_of(B.make([[0, 16], [2, 3]], [1], REST), 0)
	var b = await _color_of(B.make([[0, 16], [8, 9]], [1], [2, 3, 21, 22, 23, 24]), 0)
	assert_eq(a, b)


func _view_of(s: GameState, id: int) -> Array:
	var scr: MatchScreen = load("res://game/match_screen.tscn").instantiate()
	_tree().root.add_child(scr)
	scr.setup({"state": s, "seat_kinds": ["human", "npc:1"], "speed": 0.0})
	await _tree().process_frame
	await _tree().process_frame
	var v: CardView = scr.board.views[id]
	var out := [v.bell_visible(), v.marker_visible(), v.marker_color()]
	scr.queue_free()
	await _tree().process_frame
	return out


func test_MARK_bell_on_shakeable_cards() -> void:
	# 1월 세 장을 들고 바닥에 1월이 없다 → 세 장 모두 종
	var s := B.make([[0, 1, 2, 16], [8, 9]], [4], REST)
	for id in [0, 1, 2]:
		var o: Array = await _view_of(s, id)
		assert_true(o[0] and not o[1], "카드 %d 위에 종, 삼각은 없음" % id)
	assert_false((await _view_of(s, 16))[0], "다른 월에는 종이 없다")
	# 바닥에 1월이 있으면 흔들기가 아니라 폭탄이라 종이 아니다
	var o2: Array = await _view_of(B.make([[0, 1, 2, 16], [8, 9]], [3], REST), 0)
	assert_true(not o2[0], "바닥에 짝이 있으면 종이 아니다")


func test_MARK_gray_triangle_on_pair_whose_rest_is_eaten() -> void:
	# 1월 두 장을 들고 바닥에 짝이 없는데 나머지 두 장은 이미 획득패에 있다 → 회색 삼각
	var eaten := B.make([[0, 1, 16], [8, 9]], [4], REST, {"captured": [[2], [3]]})
	var o: Array = await _view_of(eaten, 0)
	assert_true(not o[0] and o[1] and o[2] == UiTheme.MARKER, "먹힌 두 장 짝은 회색 삼각")
	# 같은 턴에 다른 손패가 바닥과 맞아 먹을 수 있으면 회색 삼각을 켜지 않는다
	var capturable: Array = await _view_of(B.make([[0, 1, 16], [8, 9]], [17], REST, {"captured": [[2], [3]]}), 0)
	assert_true(not capturable[0] and not capturable[1], "먹을 패가 있는 턴에는 표시 없음")
	# 나머지가 아직 숨어 있으면 표시 없음
	var hidden: Array = await _view_of(B.make([[0, 1, 16], [8, 9]], [4], REST, {"captured": [[2], []]}), 0)
	assert_true(not hidden[0] and not hidden[1], "나머지가 숨어 있으면 표시 없음")


func test_MARK_bomb_on_three_in_hand_with_one_on_floor() -> void:
	# 1월 세 장을 들고 바닥에 1월이 한 장 → 세 장 모두 폭탄 표시(삼각이 아님)
	var s := B.make([[0, 1, 2, 16], [8, 9]], [3], REST)
	for id in [0, 1, 2]:
		var scr: MatchScreen = load("res://game/match_screen.tscn").instantiate()
		_tree().root.add_child(scr)
		scr.setup({"state": s, "seat_kinds": ["human", "npc:1"], "speed": 0.0})
		await _tree().process_frame
		await _tree().process_frame
		var v: CardView = scr.board.views[id]
		assert_true(v.bomb_visible() and not v.bell_visible() and not v.marker_visible(), "카드 %d 위에 폭탄" % id)
		assert_false(scr.board.views[16].bomb_visible(), "다른 월에는 없다")
		scr.queue_free()
		await _tree().process_frame
