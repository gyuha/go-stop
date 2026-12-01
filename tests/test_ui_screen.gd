extends "res://tests/test_case.gd"
## MatchScreen 의 상단 바·정보줄·태그·스탬프를 실제 노드로 검증한다. 이름은 test_UI_layout_ 로 시작.

const B := preload("res://tests/support/deck_builder.gd")
const Screen := preload("res://game/match_screen.tscn")

const H := LayoutSpec.CANVAS.y
const W := LayoutSpec.CANVAS.x


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _screen(s: GameState, extra: Dictionary = {}) -> MatchScreen:
	var scr: MatchScreen = Screen.instantiate()
	_tree().root.add_child(scr)
	scr.build_ui()
	var p := {
		"state": s, "seat_kinds": ["human", "npc:1"], "speed": 0.0, "room": Rooms.by_id("lv5"),
		"game_no": 5, "my_balance": 12300, "names": ["나", "중수 NPC"],
	}
	p.merge(extra, true)
	scr.setup(p)
	return scr


func _free(scr: MatchScreen) -> void:
	scr.queue_free()
	await _tree().process_frame


func _base(extra: Dictionary = {}) -> GameState:
	return B.make([[26, 27, 31], [43, 47, 48]], [23, 25], [], extra)


func _tag_texts(scr: MatchScreen) -> Array:
	return scr.tag_labels.map(func(l: Label) -> String: return l.text)


func _in_band(top: float, bottom: float, band: String) -> bool:
	var px := LayoutSpec.band_px(band)
	return top >= px.x - LayoutSpec.TOL * H and bottom <= px.y + LayoutSpec.TOL * H


func test_UI_layout_topbar_texts_and_band() -> void:
	var scr := _screen(_base())
	assert_eq(scr.top_bar.level_label.text, "레벨5")
	assert_eq(scr.top_bar.point_label.text, "점100냥", "점당 금액(방 Lv.5 는 100냥)")
	assert_eq(scr.top_bar.game_label.text, "5판째")
	var r := Rect2(scr.top_bar.position, scr.top_bar.size)
	assert_true(_in_band(r.position.y, r.end.y, "topbar"), "상단 바 구역")
	var m := Rect2(scr.top_bar.menu_button.position, scr.top_bar.menu_button.size)
	assert_true(m.position.x >= W * 0.75, "메뉴는 오른쪽")
	assert_true(m.end.y <= r.end.y, "메뉴 버튼이 바 안에 있음")
	assert_eq(scr.top_bar.menu_button.text, "메뉴")
	await _free(scr)


func test_UI_layout_topbar_defaults_without_room() -> void:
	var scr := _screen(_base(), {"room": {}, "game_no": 0})
	assert_eq(scr.top_bar.level_label.text, "레벨1")
	assert_eq(scr.top_bar.game_label.text, "1판째", "판 번호는 최소 1")
	await _free(scr)


func test_UI_layout_info_rows_in_bands_and_right_aligned_score() -> void:
	var scr := _screen(_base())
	for pair in [[scr.opp_row, "opp_info"], [scr.my_row, "my_info"]]:
		var row: InfoRow = pair[0]
		assert_true(_in_band(row.position.y, row.position.y + row.size.y, pair[1]), "%s 구역" % pair[1])
		assert_true(row.score_label.position.x >= W * 0.82, "점수 상자는 오른쪽 끝")
		assert_true(row.score_label.position.x + row.score_label.size.x <= W, "점수 상자가 화면 안")
		assert_true(row.bell_icon.position.x > row.name_label.position.x, "종 아이콘은 이름보다 오른쪽")
		assert_true(row.puff_icon.position.x > row.bell_icon.position.x, "연기 아이콘은 종 오른쪽")
	assert_true(scr.opp_row.position.y < scr.my_row.position.y, "상대 줄이 위, 내 줄이 아래")
	await _free(scr)


func test_UI_layout_info_row_matches_state() -> void:
	var s := _base({"captured": [[0, 8, 28], [1]], "dealer": 0})
	s.shake_count = [1, 0]
	s.bomb_count = [0, 2]
	s.ppuk_count = [0, 1]
	var scr := _screen(s)
	assert_eq(scr.my_row.name_label.text, "1만2300냥", "내 보유 냥")
	assert_eq(scr.my_row.score_label.text, "%d점" % Scoring.score(s, 0)["total"])
	assert_eq(scr.my_row.bell_label.text, "1", "흔들기 1")
	assert_eq(scr.my_row.puff_label.text, "0")
	assert_eq(scr.opp_row.name_label.text, "중수 NPC")
	assert_eq(scr.opp_row.bell_label.text, "2", "상대는 폭탄 2 = 흔들기 계열 2")
	assert_eq(scr.opp_row.puff_label.text, "1", "상대 뻑 1")
	assert_eq(scr.opp_row.sub_label.text, "손패 3장")
	assert_true(scr.my_row.tag_label.visible, "선(딜러)인 내 줄에 선 태그")
	assert_false(scr.opp_row.tag_label.visible)
	await _free(scr)


func test_UI_layout_info_row_name_and_hand_count_do_not_overlap() -> void:
	# 캡처에서 발견한 버그: 이름과 '손패 N장'이 같은 자리에 겹쳤다.
	var scr := _screen(_base())
	var row := scr.opp_row
	var name_rect := Rect2(row.name_label.position, row.name_label.get_combined_minimum_size())
	var sub_rect := Rect2(row.sub_label.position, row.sub_label.get_combined_minimum_size())
	assert_false(name_rect.intersects(sub_rect), "이름 %s 과 손패 표시 %s 가 겹침" % [str(name_rect), str(sub_rect)])
	await _free(scr)


func test_UI_layout_imminent_tag_for_two_of_three() -> void:
	var scr := _screen(_base({"captured": [[1, 5], []]}))
	assert_true(_tag_texts(scr).has("홍단 임박"), "홍단 2장이면 임박 태그: %s" % str(_tag_texts(scr)))
	var tag: Label = scr.tag_labels[0]
	assert_true(_in_band(tag.position.y, tag.position.y + 30.0, "my_tags"), "내 태그 구역")
	assert_eq(tag.position.x, LayoutSpec.GROUP_X[2], "홍단은 띠 그룹 아래")
	await _free(scr)


func test_UI_layout_imminent_tag_disappears_when_opponent_took_the_third() -> void:
	var scr := _screen(_base({"captured": [[1, 5], [9]]}))
	assert_false(_tag_texts(scr).has("홍단 임박"), "마지막 한 장을 상대가 가져갔으면 임박이 아님")
	await _free(scr)


func test_UI_layout_kwang_imminent_needs_a_kwang_left_to_take() -> void:
	# 광 5장: 0·8·28·40·44. 나는 2장(0, 8)이고 상대가 나머지 3장(28, 40, 44)을 이미 가져갔다면 3광을 만들 수 없다.
	var scr := _screen(_base({"captured": [[0, 8], [28, 40, 44]]}))
	assert_false(_tag_texts(scr).has("광 임박"), "상대가 광을 이미 했으면 광 임박이 뜰 수 없다: %s" % str(_tag_texts(scr)))
	await _free(scr)
	# 상대가 광 2장만 가져갔으면 마지막 한 장(44)이 남아 있어 아직 임박이다.
	var scr2 := _screen(_base({"captured": [[0, 8], [28, 40]]}))
	assert_true(_tag_texts(scr2).has("광 임박"), "남은 광이 있으면 임박: %s" % str(_tag_texts(scr2)))
	await _free(scr2)
	# 나는 2장이고 상대가 1장이면 남은 두 장이 있어 임박.
	var scr3 := _screen(_base({"captured": [[0, 8], [28]]}))
	assert_true(_tag_texts(scr3).has("광 임박"))
	await _free(scr3)


func test_UI_layout_kwang_imminent_for_opponent_respects_my_hand_and_my_capture() -> void:
	# 상대가 광 2장(0, 8). 남은 광(28, 40, 44)을 내가 이미 가져갔다면 상대 광 임박이 뜰 수 없다.
	var s := B.make([[26, 27, 31], [43, 47, 48]], [23, 25], [], {"captured": [[28, 40, 44], [0, 8]]})
	var scr := _screen(s)
	assert_false(_tag_texts(scr).has("광 임박"), "내가 남은 광을 모두 가져갔으면 상대 광 임박은 없다")
	await _free(scr)
	# 남은 광(28, 40, 44)이 모두 내 손에 있으면 상대는 얻을 수 없다(내 획득패에는 광이 없어 내 태그도 없다).
	var s2 := B.make([[28, 40, 44], [43, 47, 48]], [23, 25], [], {"captured": [[], [0, 8]]})
	var scr2 := _screen(s2)
	assert_false(_tag_texts(scr2).has("광 임박"), "남은 광이 모두 내 손에 있으면 상대는 얻을 수 없다")
	await _free(scr2)
	# 남은 광 중 하나라도 보이지 않는 곳(상대 손·더미)에 있으면 임박.
	var s3 := B.make([[44, 27, 31], [43, 47, 48]], [23, 25], [], {"captured": [[28], [0, 8]]})
	var scr3 := _screen(s3)
	assert_true(_tag_texts(scr3).has("광 임박"), "40 이 어디 있는지 모르니 임박")
	await _free(scr3)


func test_UI_layout_imminent_tag_for_opponent_respects_my_hand() -> void:
	# 상대가 고도리 2장. 나머지 한 장(29)이 내 손에 있으면 상대는 얻을 수 없으니 태그가 없다.
	var s := B.make([[29, 26, 27], [43, 47, 48]], [23, 25], [], {"captured": [[], [4, 12]]})
	var scr := _screen(s)
	assert_eq(_tag_texts(scr), [], "내 손에 있는 카드는 상대의 임박 태그에서 제외(보이는 정보만 사용)")
	await _free(scr)
	var s2 := B.make([[26, 27, 31], [43, 47, 48]], [23, 25], [], {"captured": [[], [4, 12]]})
	var scr2 := _screen(s2)
	assert_true(_tag_texts(scr2).has("고도리 임박"))
	var tag: Label = scr2.tag_labels[0]
	assert_true(_in_band(tag.position.y, tag.position.y + 30.0, "opp_tags"), "상대 태그 구역")
	assert_eq(tag.position.x, LayoutSpec.GROUP_X[1], "고도리는 열 그룹 아래")
	await _free(scr2)


func test_UI_layout_pee_bak_stamp() -> void:
	var my_few := [2, 3]  # 내 피 2
	var opp_many := [6, 7, 10, 11, 14, 15, 18]  # 상대 피 7
	var scr := _screen(_base({"captured": [my_few, opp_many]}))
	assert_true(scr.stamps[0].visible, "내 피가 적고 상대가 쌓였으면 내 피박 경고")
	assert_false(scr.stamps[1].visible)
	var my_cap_y := LayoutSpec.shift_y(LayoutSpec.MY_CAP_Y, scr.layout_offsets)  # 아래 여백만큼 올라간 내 획득패 줄
	assert_true(scr.stamps[0].position.y >= my_cap_y - 10.0 and scr.stamps[0].position.y <= my_cap_y + 100.0, "스탬프는 내 획득패 위")
	await _free(scr)
	var scr2 := _screen(_base({"captured": [opp_many, my_few]}))
	assert_false(scr2.stamps[0].visible)
	assert_true(scr2.stamps[1].visible, "반대로 상대가 피박 위험이면 상대 쪽에 표시")
	await _free(scr2)
	var scr3 := _screen(_base({"captured": [[2, 3], [6, 7]]}))
	assert_false(scr3.stamps[0].visible or scr3.stamps[1].visible, "둘 다 적으면 경고 없음")
	await _free(scr3)


func test_UI_layout_menu_button_opens_menu() -> void:
	var scr := _screen(_base())
	scr.leave_button.pressed.emit()
	assert_not_null(scr.active_popup, "메뉴 버튼이 메뉴 팝업을 연다")
	assert_eq(scr.popup_buttons().size(), 2, "계속하기 / 나가기")
	assert_eq(scr.popup_buttons()[0].text, "계속하기")
	await _free(scr)


func test_UI_layout_background_and_icons_use_generated_assets() -> void:
	var scr := _screen(_base())
	var bg: TextureRect = null
	for c in scr.get_children():
		if c is TextureRect:
			bg = c
			break
	assert_not_null(bg)
	assert_true(bg.texture != null and bg.texture.resource_path.ends_with("assets/ui/bg_felt.webp"), "배경은 생성한 펠트 이미지")
	assert_true(scr.my_row.bell_icon.texture.resource_path.ends_with("assets/ui/icon_bell.webp"))
	assert_true(scr.my_row.puff_icon.texture.resource_path.ends_with("assets/ui/icon_puff.webp"))
	await _free(scr)
