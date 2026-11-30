extends "res://tests/test_case.gd"
## 참고 화면에서 측정한 구성(LayoutSpec)을 실제 노드 위치로 검증한다. 이름은 test_UI_layout_ 로 시작.

const B := preload("res://tests/support/deck_builder.gd")
const AutoPlay := preload("res://tests/support/auto_play.gd")
const Z := GameEvent.Zone

var eng := RuleEngine.new()

const H := LayoutSpec.CANVAS.y
const W := LayoutSpec.CANVAS.x


## 양쪽에 획득패 네 종류가 모두 있고 바닥 7월·손패 10장인 상태.
func _state() -> GameState:
	var mine := [0, 8, 4, 12, 1, 5, 9, 2, 3, 6, 7, 10]
	var opp := [28, 40, 44, 16, 20, 24, 29, 13, 17, 21, 11, 14, 15, 18, 19, 22]
	var hand0 := [26, 27, 31, 32, 33, 35, 36, 37, 39, 41]
	var floor_ids := [23, 25, 30, 34, 38, 42, 46]
	return B.make([hand0, [43, 47, 48, 49]], floor_ids, [], {"captured": [mine, opp]})


func _board(s: GameState) -> BoardView:
	var b := BoardView.new()
	b.speed = 0.0
	b.build_from_state(s, 0)
	return b


func _rect(b: BoardView, id: int) -> Rect2:
	var v: CardView = b.views[id]
	return Rect2(v.position, v.size * v.scale)


func _group_of(c: Card) -> int:
	match c.type:
		Card.Type.KWANG:
			return 0
		Card.Type.YEOL:
			return 1
		Card.Type.TEE:
			return 2
	return 3


func _in_band(y0: float, y1: float, band: String) -> bool:
	var px := LayoutSpec.band_px(band)
	return y0 >= px.x - LayoutSpec.TOL * H and y1 <= px.y + LayoutSpec.TOL * H


# ---------------------------------------------------------------- 회귀: 시작 배치

func test_UI_initial_layout_not_piled() -> void:
	# 옛 버그: build_from_state 가 배치를 계산하지 않아 모든 카드가 (0,0)에 겹쳤다.
	var s := _state()
	var b := _board(s)
	var seen := {}
	for id in b.views:
		var v: CardView = b.views[id]
		if not v.visible:
			continue
		var key := "%d,%d" % [int(v.position.x), int(v.position.y)]
		seen[key] = seen.get(key, 0) + 1
		assert_true(v.position != Vector2.ZERO, "카드 %d 가 (0,0)에 있음" % id)
		assert_true(v.position.distance_to(b.targets[id]["pos"]) < 0.01, "카드 %d 가 목표 위치에 있지 않음" % id)
	for k in seen:
		assert_true(seen[k] <= 1, "보이는 카드 %d장이 같은 점 %s 에 겹침" % [seen[k], k])
	b.free()


# ---------------------------------------------------------------- 구역

func test_UI_layout_bands_defined_and_ordered() -> void:
	var order := ["topbar", "opp_cap", "opp_tags", "opp_info", "floor", "my_info", "my_cap", "hand"]
	var prev := -1.0
	for name in order:
		var band: Array = LayoutSpec.BANDS[name]
		assert_true(float(band[0]) < float(band[1]), name)
		assert_true(float(band[0]) >= 0.0 and float(band[1]) <= 1.0, name)
		assert_true(float(band[0]) > prev, "%s 는 앞 구역보다 아래에 있어야 함" % name)
		prev = float(band[0])


func test_UI_layout_captured_groups_in_bands() -> void:
	var b := _board(_state())
	for id in b.zone_ids(Z.CAPTURED, 1):
		var r := _rect(b, id)
		assert_true(_in_band(r.position.y, r.end.y, "opp_cap"), "상대 획득패 %d y=%s" % [id, str(r.position.y)])
	for id in b.zone_ids(Z.CAPTURED, 0):
		var r := _rect(b, id)
		assert_true(_in_band(r.position.y, r.end.y, "my_cap"), "내 획득패 %d y=%s" % [id, str(r.position.y)])
	b.free()


func test_UI_layout_captured_groups_order_and_width() -> void:
	var b := _board(_state())
	for seat in 2:
		var xmin := [INF, INF, INF, INF]
		for id in b.zone_ids(Z.CAPTURED, seat):
			var g := _group_of(b.views[id].card)
			var r := _rect(b, id)
			xmin[g] = minf(xmin[g], r.position.x)
			var x0: float = LayoutSpec.GROUP_X[g]
			var gw: float = LayoutSpec.GROUP_W[g]
			assert_true(r.position.x >= x0 - 0.5, "좌석 %d 그룹 %d 가 왼쪽으로 벗어남" % [seat, g])
			assert_true(r.end.x <= x0 + gw + 0.5, "좌석 %d 그룹 %d 가 가로 폭을 넘음 (%s > %s)" % [seat, g, str(r.end.x), str(x0 + gw)])
		assert_true(xmin[0] < xmin[1] and xmin[1] < xmin[2] and xmin[2] < xmin[3], "그룹은 광·열·띠·피 순으로 왼쪽→오른쪽")
	b.free()


func test_UI_layout_captured_badge_counts() -> void:
	var s := _state()
	var b := _board(s)
	for seat in 2:
		var counts := [0, 0, 0, 0]
		for c in s.captured[seat]:
			counts[_group_of(c)] += c.pee_value() if c.type == Card.Type.PEE else 1  # 피는 쌍피를 2장으로 센 환산 장수
		for g in 4:
			var label: Label = b.badges["%d:%d" % [seat, g]]
			assert_true(label.visible)
			assert_eq(label.text, str(counts[g]), "좌석 %d 그룹 %d 장수(피는 환산)" % [seat, g])
	# 비어 있는 그룹의 배지는 숨긴다.
	var empty := B.make([[26], [43]], [23], [], {"captured": [[0], []]})
	var b2 := _board(empty)
	assert_false(b2.badges["0:1"].visible, "카드가 없는 그룹은 배지 없음")
	assert_true(b2.badges["0:0"].visible)
	b.free()
	b2.free()


# ---------------------------------------------------------------- 바닥·더미

func test_UI_layout_floor_in_band() -> void:
	var b := _board(_state())
	for id in b.zone_ids(Z.FLOOR):
		var r := _rect(b, id)
		assert_true(_in_band(r.position.y, r.end.y, "floor"), "바닥 카드 %d y=%s~%s" % [id, str(r.position.y), str(r.end.y)])
		assert_true(r.position.x >= 0.0 and r.end.x <= W, "바닥 카드 %d 가 가로로 벗어남" % id)
	b.free()


func test_UI_layout_floor_cards_tilted() -> void:
	var b := _board(_state())
	var nonzero := 0
	var limit := deg_to_rad(LayoutSpec.MAX_TILT_DEG) + 0.0001
	for id in b.zone_ids(Z.FLOOR):
		var rot: float = b.views[id].rotation
		assert_true(absf(rot) <= limit, "카드 %d 기울기 %s" % [id, str(rot)])
		if absf(rot) > 0.0001:
			nonzero += 1
	assert_true(nonzero >= 3, "바닥 카드가 흩어져 보이도록 일부는 기울어야 함")
	assert_eq(LayoutSpec.tilt_of(25), LayoutSpec.tilt_of(25), "같은 카드는 항상 같은 기울기")
	for id in b.zone_ids(Z.HAND, 0) + b.zone_ids(Z.CAPTURED, 0):
		assert_eq(b.views[id].rotation, 0.0, "손패·획득패는 기울이지 않음")
	b.free()


func test_UI_layout_deck_centered() -> void:
	var b := _board(_state())
	var r := b.deck_rect()
	assert_true(absf(r.get_center().x - W * 0.5) <= 20.0, "더미는 가로 가운데 (중심 x=%s)" % str(r.get_center().x))
	assert_true(_in_band(r.position.y, r.end.y, "floor"), "더미는 바닥 구역 안")
	b.free()


func test_UI_layout_floor_leaves_center_for_deck() -> void:
	var b := _board(_state())
	var deck := b.deck_rect().grow(-4.0)
	for id in b.zone_ids(Z.FLOOR):
		assert_false(_rect(b, id).intersects(deck), "바닥 카드 %d 가 더미를 가림" % id)
	b.free()


func test_UI_layout_floor_groups_do_not_overlap() -> void:
	# 월 6개, 월마다 2장: 앞쪽 6칸을 쓰므로 서로 겹치지 않아야 한다.
	var floor_ids := [0, 1, 4, 5, 8, 9, 12, 13, 16, 17, 20, 21]  # 1~6월 광/띠 등 두 장씩
	var s := B.make([[26], [43]], floor_ids, [])
	var b := _board(s)
	var boxes := {}
	for id in b.zone_ids(Z.FLOOR):
		var m: int = b.views[id].card.month
		var r := _rect(b, id)
		boxes[m] = r if not boxes.has(m) else boxes[m].merge(r)
	var months := boxes.keys()
	for i in months.size():
		for j in range(i + 1, months.size()):
			assert_false(boxes[months[i]].intersects(boxes[months[j]]), "%d월과 %d월 그룹이 겹침" % [months[i], months[j]])
	b.free()


# ---------------------------------------------------------------- 손패

func test_UI_layout_hand_size_and_band() -> void:
	var b := _board(_state())
	for id in b.zone_ids(Z.HAND, 0):
		var r := _rect(b, id)
		assert_true(r.size.x >= W * 0.14, "손패 카드 폭 %s < 화면의 14%%" % str(r.size.x))
		assert_true(r.position.y >= H * (LayoutSpec.BANDS["hand"][0] as float), "손패가 너무 위에 있음")
		assert_true(r.end.y >= H * 0.99 and r.end.y <= H * 1.02, "손패가 아래 가장자리에 걸쳐야 함 (끝 y=%s)" % str(r.end.y))
	b.free()


func test_UI_layout_hand_fits_width_when_full() -> void:
	var b := _board(_state())
	var ids := b.zone_ids(Z.HAND, 0)
	assert_eq(ids.size(), 10)
	var xs := []
	for id in ids:
		var r := _rect(b, id)
		assert_true(r.position.x >= 0.0 and r.end.x <= W, "손패 카드 %d 가 화면 밖 %s" % [id, str(r)])
		xs.append(r.position.x)
	xs.sort()
	for i in range(1, xs.size()):
		assert_true(xs[i] > xs[i - 1], "겹쳐도 카드마다 왼쪽 끝이 달라야 고를 수 있음")
	b.free()


func test_UI_layout_hand_marker_above_matching_card() -> void:
	var b := _board(_state())
	var hand := b.zone_ids(Z.HAND, 0)
	b.mark_hand(hand, [hand[2], hand[3]])
	for id in hand:
		var v: CardView = b.views[id]
		if id == hand[2] or id == hand[3]:
			assert_true(v.marker_visible(), "맞는 카드 %d 위에 삼각 표시" % id)
			assert_true(v.marker_local_position().y < 0.0, "삼각 표시는 카드 윗변보다 위")
		else:
			assert_false(v.marker_visible(), "맞지 않는 카드 %d 에는 표시 없음" % id)
	b.mark_hand([], [])
	for id in hand:
		assert_false(b.views[id].marker_visible(), "표시 해제")
	b.free()


func test_UI_layout_selected_hand_card_lifts() -> void:
	var b := _board(_state())
	var id: int = b.zone_ids(Z.HAND, 0)[0]
	var before := _rect(b, id).position.y
	b.set_lift(id)
	assert_true(_rect(b, id).position.y <= before - LayoutSpec.HAND_LIFT + 0.5, "선택한 카드가 위로 올라옴")
	b.set_lift(-1)
	assert_eq(_rect(b, id).position.y, before)
	b.free()


func test_UI_layout_opp_hand_backs_peek_under_top_bar() -> void:
	var s := _state()
	var b := _board(s)
	var ids := b.zone_ids(Z.HAND, 1)
	assert_eq(ids.size(), 4)
	var xs := []
	for id in ids:
		var v: CardView = b.views[id]
		assert_true(v.visible, "상대 손패는 상단 바 밑으로 살짝 보인다")
		assert_false(v.face_up, "뒷면")
		var r := _rect(b, id)
		assert_true(r.position.y >= 0.0 and r.end.y > LayoutSpec.TOPBAR_H + 20.0 and r.end.y < LayoutSpec.TOPBAR_H + 60.0, "바 밑으로 20~60px 보임 (아래 끝 %.0f)" % r.end.y)
		xs.append(r.position.x)
	xs.sort()
	for i in range(1, xs.size()):
		assert_true(xs[i] > xs[i - 1], "겹쳐도 카드마다 왼쪽 끝이 달라 장수를 셀 수 있음")
	var spread: float = xs[-1] + CardView.SIZE.x * LayoutSpec.OPP_HAND_SCALE + xs[0]
	assert_true(absf(spread - LayoutSpec.CANVAS.x) <= 2.0, "가운데 정렬")
	b.free()


# ---------------------------------------------------------------- 진행 중에도 유지

func test_UI_layout_stays_in_canvas_during_games() -> void:
	for seed_value in [3, 17, 41]:
		var s := eng.new_game(seed_value, seed_value % 2)
		var b := BoardView.new()
		b.speed = 0.0
		var pres := Presenter.new()
		pres.board = b
		pres.speed = 0.0
		b.build_from_state(s, 0)
		var guard := 0
		while not s.finished and guard < 100:
			var r := eng.apply(s, AutoPlay.next_action(eng, s))
			await pres.play(r.events)
			for id in b.targets:
				var t: Dictionary = b.targets[id]
				var pos: Vector2 = t["pos"]
				var ext := CardView.SIZE * float(t["scale"])
				assert_true(pos.x >= -1.0 and pos.y >= -1.0 and pos.x + ext.x <= W + 1.0 and pos.y + ext.y <= H + 2.0,
					"시드 %d 카드 %d 가 캔버스 밖 %s" % [seed_value, id, str(pos)])
			guard += 1
		pres.free()
		b.free()


func test_UI_layout_money_text_format() -> void:
	assert_eq(UiTheme.money_text(700), "700냥")
	assert_eq(UiTheme.money_text(12300), "1만2300냥")
	assert_eq(UiTheme.money_text(30000), "3만냥")
	assert_eq(UiTheme.money_text(10300), "1만0300냥", "자릿수를 맞춰 '1만300'과 헷갈리지 않게")
	assert_eq(UiTheme.money_text(1000000), "100만냥")
	assert_eq(UiTheme.money_text(-720), "-720냥")


func test_UI_layout_opp_hand_count_follows_hand() -> void:
	var s := _state()
	var b := _board(s)
	var before := b.zone_ids(Z.HAND, 1).size()
	var id: int = b.zone_ids(Z.HAND, 1)[0]
	b.views[id].zone = Z.FLOOR  # 한 장 냈다
	b._compute_targets()
	var shown := 0
	for k in b.zone_ids(Z.HAND, 1):
		if b.targets[k]["visible"]:
			shown += 1
	assert_eq(shown, before - 1, "낸 만큼 상대 손패 뒷면이 줄어든다")
	b.free()


func test_UI_layout_top_bar_is_compact() -> void:
	assert_true(LayoutSpec.TOPBAR_H <= 50.0)
	var bar := TopBar.new()
	assert_true(bar.menu_button.get_theme_font_size("font_size") <= 26, "상단 바 글자는 작게")
	assert_true(bar.level_label.get_theme_font_size("font_size") <= 26)
	assert_true(bar.menu_button.size.y <= LayoutSpec.TOPBAR_H)
	bar.free()


func test_UI_layout_deck_pile_thickness_follows_count() -> void:
	var b := BoardView.new()
	var seen := []
	for n in [0, 3, 12, 30, 50]:
		b.set_stock_count(n)
		var layers := 0
		for t in b._deck_nodes:
			if t.visible:
				layers += 1
		seen.append(layers)
	assert_eq(seen[0], 0, "빈 더미는 안 보임")
	assert_true(seen[1] >= 1 and seen[1] < seen[2] and seen[2] < seen[3] and seen[3] < seen[4], "장수가 많을수록 두껍다: %s" % str(seen))
	b.set_stock_count(30)
	var top: TextureRect = null
	for t in b._deck_nodes:
		if t.visible:
			top = t
	assert_eq(top.position, LayoutSpec.DECK_POS, "맨 위 장은 더미 기준 위치(날아오는 카드의 출발점)")
	var bottom: TextureRect = b._deck_nodes[0]
	assert_true(bottom.position.y > top.position.y and bottom.modulate.r < top.modulate.r, "아래 층은 아래로 밀리고 더 어둡다")
	assert_true(b._deck_shadow.visible)
	assert_false("_deck_label" in b, "더미 숫자는 표시하지 않는다")
	b.free()


func test_UI_layout_pee_badge_counts_double_pee_as_two() -> void:
	# 일반 피(2·3) 두 장 + 12월 쌍피(47) → 카드 3장이지만 피 4장으로 센다. 보너스(48)는 2장.
	var s := B.make([[26], [43]], [23], [], {"captured": [[2, 3, 47], []]})
	var b := _board(s)
	assert_eq(b.badges["0:3"].text, "4", "일반 피 1+1 + 쌍피 2")
	b.free()
	var s2 := B.make([[26], [43]], [23], [], {"captured": [[2, 47, 48], []]})
	var b2 := _board(s2)
	assert_eq(b2.badges["0:3"].text, "5", "일반 피 1 + 쌍피 2 + 보너스 2")
	b2.free()
	# 광·열·띠는 장수 그대로
	var s3 := B.make([[26], [43]], [23], [], {"captured": [[0, 8], []]})
	var b3 := _board(s3)
	assert_eq(b3.badges["0:0"].text, "2", "광 두 장")
	b3.free()
