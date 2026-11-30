extends "res://tests/test_case.gd"
## 높은 화면(세로로 긴 폰): 위 묶음은 맨 위, 아래 묶음은 맨 아래, 남는 높이는 가운데. 이름은 test_TALL_ 로 시작.

const B := preload("res://tests/support/deck_builder.gd")
const Screen := preload("res://game/match_screen.tscn")

const H := LayoutSpec.CANVAS.y


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


# ---------------------------------------------------------------- 순수 함수

func test_TALL_offsets_without_extra_height_only_raise_the_bottom_margin() -> void:
	# 남는 높이가 없어도 아래에 최소 여백(36, 안전 영역이 더 크면 그만큼)을 남기려고 아래 묶음을 올린다. 위 묶음은 그대로.
	for args in [[1280.0, 0.0, 0.0], [1000.0, 0.0, 0.0]]:
		var o := LayoutSpec.offsets(args[0], args[1], args[2])
		assert_eq([o["top"], o["mid"], o["bottom"]], [0.0, -18.0, -36.0], "아래 묶음 -36, 바닥판 -18: %s" % str(args))
	var big := LayoutSpec.offsets(1280.0, 60.0, 40.0)
	assert_eq([big["top"], big["mid"], big["bottom"]], [0.0, -20.0, -40.0], "아래 안전 영역 40 이 최소 여백 36 보다 크면 40")


func test_TALL_offsets_margin_is_absorbed_by_extra_height() -> void:
	var o := LayoutSpec.offsets(1316.0, 0.0, 0.0)
	assert_eq([o["top"], o["mid"], o["bottom"]], [0.0, 0.0, 0.0], "남는 36 이 아래 여백으로 정확히 쓰이면 기준 좌표 그대로")


func test_TALL_offsets_squeeze_is_capped() -> void:
	var o := LayoutSpec.offsets(1280.0, 0.0, 200.0)
	assert_eq([o["top"], o["mid"], o["bottom"]], [0.0, -30.0, -60.0], "아래로 올리는 양은 60 까지(바닥판이 상대 정보줄과 겹치지 않게)")


func test_TALL_offsets_split_extra_between_middle_and_bottom() -> void:
	var o := LayoutSpec.offsets(1584.0, 0.0, 0.0)
	assert_eq([o["top"], o["mid"], o["bottom"]], [0.0, 134.0, 268.0], "남는 304 − 아래 여백 36 = 268: 가운데 절반, 아래 전부")


func test_TALL_offsets_respect_safe_area() -> void:
	var o := LayoutSpec.offsets(1584.0, 60.0, 40.0)
	assert_eq([o["top"], o["mid"], o["bottom"]], [60.0, 162.0, 264.0], "위 60 + 가운데 (304-60-40)/2 = 102, 아래 60 + 204")


func test_TALL_offsets_safe_area_larger_than_extra_height() -> void:
	var o := LayoutSpec.offsets(1300.0, 60.0, 40.0)
	assert_eq([o["top"], o["mid"], o["bottom"]], [20.0, 0.0, -20.0], "남는 20 은 위 안전 영역이 먼저 가져가고, 아래 여백 40 은 그만큼 아래 묶음을 올린다")


func test_TALL_shift_y_zones_and_order() -> void:
	var o := {"top": 10.0, "mid": 50.0, "bottom": 90.0}
	assert_eq(LayoutSpec.shift_y(0.0, o), 10.0)
	assert_eq(LayoutSpec.shift_y(319.0, o), 329.0)
	assert_eq(LayoutSpec.shift_y(320.0, o), 370.0)
	assert_eq(LayoutSpec.shift_y(789.0, o), 839.0)
	assert_eq(LayoutSpec.shift_y(790.0, o), 880.0)
	var prev := -INF
	for y in range(0, 1300, 10):
		var s := LayoutSpec.shift_y(float(y), o)
		assert_true(s >= prev, "구역 순서가 뒤집히지 않는다: y=%d" % y)
		prev = s


# ---------------------------------------------------------------- 실제 화면

## 창 높이 h 인 부모 안에 대국 화면을 놓고 보드를 만든다. insets = 위·아래 안전 영역.
func _open(h: float, insets: Vector2 = Vector2.ZERO) -> Array:
	var holder := Control.new()
	holder.size = Vector2(720, h)
	_tree().root.add_child(holder)
	var s := B.make([[0, 1, 2, 24, 25, 26, 27, 28, 29, 30], [4, 5, 6]], [16, 17], [40, 41])
	var scr: MatchScreen = Screen.instantiate()
	scr.safe_insets_override = insets
	holder.add_child(scr)
	scr.build_ui()
	scr.setup({"state": s, "seat_kinds": ["human", "npc:1"], "speed": 0.0})
	await _tree().process_frame
	await _tree().process_frame
	return [holder, scr]


func _close(holder: Control) -> void:
	holder.queue_free()
	await _tree().process_frame


func _hand_y(scr: MatchScreen) -> float:
	return scr.board.views[scr.board.zone_ids(GameEvent.Zone.HAND, 0)[0]].position.y


func _floor_ys(scr: MatchScreen) -> Array:
	var ys: Array = []
	for id in scr.board.zone_ids(GameEvent.Zone.FLOOR):
		ys.append(scr.board.views[id].position.y)
	return ys


func test_TALL_base_size_keeps_top_and_raises_bottom_by_margin() -> void:
	var o := await _open(1280.0)
	var scr: MatchScreen = o[1]
	assert_eq(scr.stage.position, Vector2.ZERO)
	assert_eq(scr.opp_row.position.y, LayoutSpec.OPP_INFO_Y, "위 묶음은 그대로")
	assert_eq(scr.my_row.position.y, LayoutSpec.MY_INFO_Y - 36.0, "아래 묶음은 여백만큼 올라간다")
	assert_eq(_hand_y(scr), LayoutSpec.HAND_Y - 36.0)
	assert_eq(scr.board.deck_rect().position.y, LayoutSpec.DECK_POS.y - 18.0, "바닥판은 절반만큼 올라간다")
	await _close(o[0])


func test_TALL_tall_window_pins_groups_and_centers_floor() -> void:
	var o := await _open(1584.0)
	var scr: MatchScreen = o[1]
	assert_eq(scr.opp_row.position.y, LayoutSpec.OPP_INFO_Y, "상대 묶음은 맨 위 그대로")
	assert_eq(scr.my_row.position.y, LayoutSpec.MY_INFO_Y + 268.0, "내 묶음은 268 아래로(아래 여백 36 남김)")
	assert_eq(_hand_y(scr), LayoutSpec.HAND_Y + 268.0, "손패는 맨 아래 여백 위로")
	assert_eq(scr.board.deck_rect().position.y, LayoutSpec.DECK_POS.y + 134.0, "더미는 가운데로 134")
	var base := await _open(1280.0)
	var shifted: Array = _floor_ys(scr).map(func(y: float) -> float: return y - 134.0 - 18.0)
	assert_eq(shifted, _floor_ys(base[1]), "바닥 카드 사이 간격은 그대로, 기준 크기보다 통째로 152 내려간다")
	await _close(base[0])
	assert_eq(scr.stage.position.y, 0.0, "판을 가운데에 띄우지 않는다")
	await _close(o[0])


func test_TALL_hand_keeps_bottom_margin_at_every_height() -> void:
	# 손패 카드 높이 158, 기준 좌표에서 손패 아래 끝이 창 끝보다 1px 넘치는 기존 동작(HAND_Y + 158 = 1281)을 포함한다.
	for h in [1280.0, 1584.0, 1760.0]:
		var o := await _open(h)
		assert_eq(_hand_y(o[1]) + 158.0, h - LayoutSpec.BOTTOM_MARGIN + 1.0, "손패 아래 끝 위에 최소 여백이 남는다: h=%d" % int(h))
		await _close(o[0])


func test_TALL_my_group_gaps_unchanged() -> void:
	var base := await _open(1280.0)
	var gap0: float = _hand_y(base[1]) - base[1].my_row.position.y
	await _close(base[0])
	var o := await _open(1760.0)
	assert_eq(_hand_y(o[1]) - o[1].my_row.position.y, gap0, "내 정보줄과 손패 사이 간격 그대로")
	await _close(o[0])


func test_TALL_safe_area_pushes_groups_inward() -> void:
	var o := await _open(1584.0, Vector2(60, 40))
	var scr: MatchScreen = o[1]
	assert_eq(scr.opp_row.position.y, LayoutSpec.OPP_INFO_Y + 60.0, "위 안전 영역만큼 내려온다")
	assert_eq(scr.my_row.position.y, LayoutSpec.MY_INFO_Y + 264.0)
	assert_eq(_hand_y(scr) + 158.0, 1584.0 - 40.0 + 1.0, "손패 아래 끝은 아래 안전 영역 위(기준 때의 1px 걸침 포함)")
	await _close(o[0])


func test_TALL_top_bar_and_fill_cover_the_safe_area() -> void:
	var o := await _open(1584.0, Vector2(60, 40))
	var scr: MatchScreen = o[1]
	assert_eq(scr.top_bar.position.y, 60.0, "상단 바는 위 안전 영역 아래")
	assert_eq(scr._bar_fill.position.y, 0.0, "색 띠는 화면 맨 위부터")
	assert_eq(scr._bar_fill.size.y, 60.0 + LayoutSpec.TOPBAR_H, "안전 영역 뒤까지 채운다")
	await _close(o[0])


func test_TALL_zones_do_not_overlap() -> void:
	for h in [1280.0, 1584.0, 1760.0]:
		var o := await _open(h, Vector2(60, 40) if h > 1280.0 else Vector2.ZERO)
		var scr: MatchScreen = o[1]
		var floor_ys := _floor_ys(scr)
		var floor_top: float = floor_ys.min()
		var deck_top: float = scr.board.deck_rect().position.y
		assert_true(scr.opp_row.position.y + LayoutSpec.INFO_H <= minf(floor_top, deck_top), "상대 정보줄 아래에 바닥판: h=%d" % int(h))
		assert_true(maxf(floor_ys.max() + 158.0 * LayoutSpec.FLOOR_SCALE, deck_top + 158.0 * LayoutSpec.DECK_SCALE) <= scr.my_row.position.y, "바닥판 아래에 내 정보줄: h=%d" % int(h))
		await _close(o[0])


func test_TALL_resize_relayouts_existing_cards() -> void:
	var o := await _open(1280.0)
	var holder: Control = o[0]
	var scr: MatchScreen = o[1]
	assert_eq(_hand_y(scr), LayoutSpec.HAND_Y - 36.0)
	holder.size = Vector2(720, 1584)
	await _tree().process_frame
	await _tree().process_frame
	assert_eq(_hand_y(scr), LayoutSpec.HAND_Y + 268.0, "창이 길어지면 이미 놓인 손패도 다시 놓인다")
	assert_eq(scr.my_row.position.y, LayoutSpec.MY_INFO_Y + 268.0)
	await _close(holder)
