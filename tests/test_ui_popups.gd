extends "res://tests/test_case.gd"
## 팝업 스타일·문구·계약 검증. 이름은 test_UI_popup_ 로 시작.

const B := preload("res://tests/support/deck_builder.gd")

const W := LayoutSpec.CANVAS.x
const H := LayoutSpec.CANVAS.y


func _popup(path: String, data: Variant) -> PopupBase:
	var p: PopupBase = load(path).instantiate()
	p.open(data)
	return p


func _select() -> PopupBase:
	return _popup("res://game/popups/select_floor_popup.tscn", [B.card(20), B.card(21)])


func _kookjin() -> PopupBase:
	return _popup("res://game/popups/kookjin_popup.tscn", null)


func _go_stop() -> PopupBase:
	return _popup("res://game/popups/go_stop_popup.tscn", {"score": 8, "opp_score": 2, "go_count": 0, "stop_points": 8})


func _menu() -> PopupBase:
	return _popup("res://game/popups/menu_popup.tscn", null)


func _shake() -> PopupBase:
	return _popup("res://game/popups/shake_popup.tscn", [
		{"label": "그냥 내기", "action": null}, {"label": "흔들기 선언", "action": null}])


func _bankrupt(can_claim: bool = true, wait: int = -1) -> PopupBase:
	return _popup("res://meta/bankrupt_popup.tscn", {"can_claim": can_claim, "fallback_in": wait, "quote": Recharge.quote(500, true, 1, 1, true)})


func _result(r: Dictionary, extra: Dictionary = {}) -> PopupBase:
	var d := {"result": r, "my_seat": 0, "can_again": true, "point_value": 30}
	d.merge(extra, true)
	return _popup("res://game/popups/result_popup.tscn", d)


func _win(points: int, base: int, items: Dictionary = {}, mult: Dictionary = {}) -> Dictionary:
	return {"type": "stop", "winner": 0, "score": base, "base": base, "points": points, "items": items, "go_count": 0, "multipliers": mult}


func _kinds(p: PopupBase) -> Array:
	return p.buttons.map(func(b: Button) -> String: return b.get_meta("kind", ""))


func _texts(p: PopupBase) -> Array:
	return p.buttons.map(func(b: Button) -> String: return b.text)


func _free_all(list: Array) -> void:
	for p in list:
		p.free()


# ---------------------------------------------------------------- 공통 스타일

func test_UI_popup_panel_style() -> void:
	var all := [_select(), _kookjin(), _go_stop(), _menu(), _shake(), _bankrupt(), _result(_win(14, 7))]
	for p in all:
		var st: StyleBox = p.panel.get_theme_stylebox("panel")
		assert_true(st is StyleBoxFlat, "패널은 StyleBoxFlat")
		var bg: Color = st.bg_color
		assert_true(bg.v < 0.25, "패널 배경은 어두워야 함 (명도 %s)" % str(bg.v))
		assert_true(bg.g >= bg.r, "어두운 청록 계열(녹색 성분 ≥ 빨강)")
		var edge: Color = st.border_color
		assert_true(edge.g >= edge.r and edge.v < 0.45, "낮은 대비의 청록 테두리 (%s)" % str(edge))
		assert_eq(st.border_width_left, 2, "얇은 단일 테두리")
		assert_true(p.panel.get_combined_minimum_size().x >= 560.0, "패널 폭이 충분")
		assert_true(p.panel.get_combined_minimum_size().x <= W and p.panel.get_combined_minimum_size().y <= H, "패널이 화면 안")
		assert_not_null(p.title_label, "흰 큰 제목이 있음")
		assert_eq(p.title_label.get_theme_color("font_color"), UiTheme.TEXT)
		assert_true(p.title_label.get_theme_font_size("font_size") >= 36, "제목은 크게")
	_free_all(all)


func test_UI_popup_buttons_share_existing_red_gold_style() -> void:
	var p := _kookjin()
	var no: Button = p.buttons[0]
	var yes: Button = p.buttons[1]
	var no_style: StyleBoxTexture = no.get_theme_stylebox("normal")
	var yes_style: StyleBoxTexture = yes.get_theme_stylebox("normal")
	assert_true(no_style.texture != yes_style.texture, "주·보조 동작 표면색은 서로 다름")
	var primary := yes_style.texture.get_image().get_pixel(192, 60)
	var alternate := no_style.texture.get_image().get_pixel(192, 60)
	var third := UiTheme.dialog_button_style("neutral").texture.get_image().get_pixel(192, 60)
	assert_true(primary.r > primary.g * 2, "진행은 홍색")
	assert_true(alternate.g > alternate.r * 2, "대안은 청록")
	assert_true(third.r > third.g and third.g > third.b * 2, "추가 선택은 호박색")
	assert_eq(no_style.texture.get_image().get_pixel(16, 56), yes_style.texture.get_image().get_pixel(16, 56), "금색 테두리 유지")
	assert_true(yes_style.modulate_color.r > no_style.modulate_color.r, "주 동작을 밝게 구분")
	assert_eq(yes.get_theme_color("font_color"), UiTheme.DIALOG_BUTTON_TEXT, "붉은 표면에 크림색 글씨")
	assert_true(yes.get_theme_stylebox("disabled").modulate_color.v < 0.5, "비활성 상태 구분")
	assert_true(yes.get_theme_stylebox("pressed").modulate_color.r < yes_style.modulate_color.r, "누름 상태 구분")
	assert_eq(yes_style.texture_margin_left, no_style.texture_margin_left, "같은 테두리 형태")
	assert_true(no.get_theme_font_size("font_size") >= 28, "버튼 글씨는 크게")
	assert_true(no.custom_minimum_size.y >= 96, "540×960에서 72px 클릭 높이 유지")
	p.free()


# ---------------------------------------------------------------- 바닥 선택

func test_UI_popup_select_floor_cards() -> void:
	var p := _select()
	assert_eq(p.title_label.text, "어떤 것을 먹을까요?")
	assert_eq(p.buttons.size(), 2, "카드 두 장")
	assert_eq(p.values, [20, 21], "값은 카드 id")
	for i in 2:
		var b: Button = p.buttons[i]
		assert_eq(b.text, "", "글자 버튼이 아니라 카드 그림만")
		assert_eq(b.icon, CardView.texture_for(B.card(p.values[i])), "카드 그림이 버튼 아이콘")
		assert_true(b.custom_minimum_size.x >= 150.0, "카드는 크게 (폭 %s)" % str(b.custom_minimum_size.x))
		assert_true(b.get_theme_stylebox("normal") is StyleBoxEmpty, "테두리·배경 없이 카드만")
	var got := []
	p.chosen.connect(func(v: Variant) -> void: got.append(v))
	p.buttons[1].pressed.emit()
	assert_eq(got, [21], "카드를 탭하면 그 카드 id 가 선택됨")
	p.free()


# ---------------------------------------------------------------- 국진

func test_UI_popup_kookjin_yes_no() -> void:
	var p := _kookjin()
	assert_eq(p.title_label.text, "국진을 피로 쓸까요?")
	assert_eq(_texts(p), ["아니요", "예"])
	assert_eq(p.values, [false, true], "예 = 쌍피(true)")
	assert_eq(_kinds(p), ["red", "green"], "아니요는 빨강, 예는 초록")
	var has_card := false
	for n in p.find_children("*", "TextureRect", true, false):
		if n.texture == CardView.texture_for(B.card(32)):
			has_card = true
	assert_true(has_card, "국진 카드 그림이 보임")
	var got := []
	p.chosen.connect(func(v: Variant) -> void: got.append(v))
	p.buttons[1].pressed.emit()
	p.buttons[0].pressed.emit()
	assert_eq(got, [true, false])
	p.free()


# ---------------------------------------------------------------- 결과

func test_UI_popup_result_formula() -> void:
	# 실제 Settlement 결과로 수식을 검증한다: 승자 3광+고도리 8점, 패자 광 없음(광박 ×2).
	var s := B.make([[4], [5]], [], [], {"captured": [[0, 8, 28, 4, 12, 29], [2, 3, 6, 7, 10, 11]]})
	var r := Settlement.points(s, 0, "stop")
	assert_eq(r["points"], 16, "전제: 8점 × 광박 2")
	var p := _result(r)
	assert_eq(p.formula_label.text, "점당 30냥 × 8점 × 2배")
	# 곱이 정산 점수와 맞아야 한다.
	var base: int = r["base"]
	assert_eq(base * (r["points"] / base), r["points"])
	p.free()
	# 3고 + 흔들기 1: 배수는 고(×2) × 흔들기(×2) = 4배, 기본 점수에 고 횟수가 더해진다.
	var s2 := B.make([[4], [5]], [], [], {"captured": [[0, 8, 28, 4, 12, 29], [44, 2, 3, 6, 7, 10, 11]]})
	s2.go_count[0] = 3
	s2.shake_count[0] = 1
	var r2 := Settlement.points(s2, 0, "stop")
	var p2 := _result(r2)
	var mult: int = r2["points"] / r2["base"]
	assert_eq(mult, 4)
	assert_eq(p2.formula_label.text, "점당 30냥 × %d점 × 4배" % r2["base"])
	p2.free()


func test_UI_popup_result_formula_matches_reference_example() -> void:
	# 참고 구성의 예: 점30냥 × 7점 × 2배 = +420냥
	var p := _result(_win(14, 7), {"delta": 420})
	assert_eq(p.title_label.text, "이겼습니다!")
	assert_eq(p.formula_label.text, "점당 30냥 × 7점 × 2배")
	assert_eq(p.amount_label.text, "+420냥")
	p.free()


func test_UI_popup_result_amount() -> void:
	var win := _result(_win(14, 7), {"delta": 420})
	assert_eq(win.amount_label.text, "+420냥")
	assert_eq(win.amount_label.get_theme_color("font_color"), UiTheme.GOLD, "이기면 금색")
	assert_true(win.amount_label.get_theme_font_size("font_size") >= 56, "금액은 아주 크게")
	var lose_r := _win(14, 7)
	lose_r["winner"] = 1
	var lose := _result(lose_r, {"delta": -420})
	assert_eq(lose.title_label.text, "졌습니다")
	assert_eq(lose.amount_label.text, "-420냥")
	assert_eq(lose.amount_label.get_theme_color("font_color"), UiTheme.LOSS, "지면 빨강 계열")
	# 올인: 실제로 낸 금액(delta)이 보이고, 수식은 원래 점수를 보여 준다.
	var allin := _result(lose_r, {"delta": -300})
	assert_eq(allin.amount_label.text, "-300냥")
	assert_eq(allin.formula_label.text, "점당 30냥 × 7점 × 2배")
	# delta 를 주지 않으면 점수 × 점당으로 계산한다.
	var none := _result(_win(14, 7))
	assert_eq(none.amount_label.text, "+420냥")
	# 큰 금액은 만 단위로.
	var big := _result(_win(40, 10), {"delta": 12000, "point_value": 300})
	assert_eq(big.amount_label.text, "+1만2000냥")
	_free_all([win, lose, allin, none, big])


func test_UI_popup_result_nagari_has_no_amount() -> void:
	var p := _result({"type": "nagari", "winner": -1, "points": 0, "multipliers": {}})
	assert_eq(p.title_label.text, "나가리")
	assert_true(p.amount_label == null and p.formula_label == null, "나가리에는 금액 표시가 없음")
	p.free()


func test_UI_popup_result_buttons_contract() -> void:
	var p := _result(_win(14, 7))
	assert_eq(_texts(p), ["확인", "로비로"])
	assert_eq(p.values, ["again", "lobby"], "확인=다시하기, 마지막은 항상 로비")
	assert_eq(_kinds(p)[0], "green", "확인은 초록")
	p.free()
	var broke := _result(_win(14, 7), {"can_again": false})
	assert_eq(_texts(broke), ["확인"])
	assert_eq(broke.values, ["lobby"], "다시할 돈이 없으면 확인이 로비로 간다")
	broke.free()


func test_UI_popup_result_details_button_toggles_without_choosing() -> void:
	var r := _win(16, 8, {"kwang": 3, "godori": 5}, {"go": 1, "shake": 1, "pee_bak": false, "kwang_bak": true, "meong_bak": false, "go_bak": false, "nagari": 1})
	var p := _result(r)
	var got := []
	p.chosen.connect(func(v: Variant) -> void: got.append(v))
	assert_false(p.detail_label.visible, "내역은 처음엔 접혀 있음")
	assert_true(p.detail_label.text.contains("광 3") and p.detail_label.text.contains("광박"), p.detail_label.text)
	p.details_button.pressed.emit()
	assert_true(p.detail_label.visible)
	p.details_button.pressed.emit()
	assert_false(p.detail_label.visible)
	assert_eq(got, [], "내역 버튼은 선택으로 치지 않음")
	assert_false(p.buttons.has(p.details_button), "buttons 계약에 섞이지 않음")
	p.free()


# ---------------------------------------------------------------- 나머지 팝업

func test_UI_popup_go_stop_style() -> void:
	var p := _go_stop()
	assert_eq(p.title_label.text, "고 / 스톱")
	assert_eq(_texts(p), ["고 (1고)", "스톱"])
	assert_eq(p.values, ["go", "stop"])
	assert_eq(_kinds(p), ["green", "red"])
	assert_true(p.all_text().contains("내 점수 8점 · 상대 2점"))
	assert_true(p.all_text().contains("지금 스톱하면 8점"))
	p.free()


func test_UI_popup_menu_popup() -> void:
	var p := _menu()
	assert_eq(p.title_label.text, "메뉴")
	assert_eq(_texts(p), ["계속하기", "나가기 (패배 처리)"])
	assert_eq(p.values, ["continue", "leave"])
	assert_eq(_kinds(p), ["green", "red"])
	p.free()


func test_UI_popup_bankrupt_style() -> void:
	var p := _bankrupt(true, -1)
	assert_eq(p.title_label.text, "게임 머니가 부족해요")
	assert_eq(p.values, ["claim", "close"], "충전할 수 있으면 대체 지원금 버튼은 숨김")
	assert_eq(_kinds(p), ["green", "red"])
	assert_false(p.buttons[0].disabled)
	var off := _bankrupt(false, -1)
	assert_eq(off.values, ["claim", "fallback_start", "close"], "충전할 수 없으면 대체 지원금이 나옴")
	assert_true(off.buttons[0].disabled, "충전 버튼 비활성")
	assert_eq(_kinds(off)[1], "neutral", "대체 경로는 눈에 덜 띄게")
	var wait := _bankrupt(false, 125)
	assert_true(wait.buttons[1].disabled)
	assert_true(wait.buttons[1].text.contains("2분 05초"), wait.buttons[1].text)
	var ready := _bankrupt(false, 0)
	assert_eq(ready.values, ["claim", "fallback_claim", "close"])
	assert_eq(_kinds(ready)[1], "neutral")
	_free_all([p, off, wait, ready])


func test_UI_popup_shake_option_kinds() -> void:
	var p := _shake()
	assert_eq(_texts(p), ["그냥 내기", "흔들기 선언"])
	assert_eq(p.values, [0, 1])
	assert_eq(_kinds(p), ["red", "green"], "그냥 내기는 청록, 선언은 홍색")
	p.free()


func test_UI_popup_reopen_replaces_content() -> void:
	var p := _bankrupt(true, -1)
	p.open({"can_claim": false, "fallback_in": -1, "quote": Recharge.quote(500, true, 1, 1, true)})
	assert_eq(p.values, ["claim", "fallback_start", "close"], "다시 열면 내용이 새로 만들어짐(쌓이지 않음)")
	p.free()


func test_UI_popup_shake_preview_rows_and_three_options() -> void:
	var p := _popup("res://game/popups/shake_popup.tscn", [
		{"label":"그냥 내기","card_ids":[4],"action":null},
		{"label":"흔들기 선언","action":null},
		{"label":"폭탄 (3장)","action":null}])
	assert_eq(p.values, [0,1,2], "3선택지 순서와 값 보존")
	assert_eq(_kinds(p), ["red", "green", "neutral"], "청록·홍색·호박색 세 선택지 구분")
	assert_eq(p.buttons[0].get_parent(), p.buttons[1].get_parent(), "기본 두 선택지는 좌우")
	assert_true(p.buttons[2].get_parent() != p.buttons[1].get_parent(), "추가 선택지는 다음 줄에 누락 없이")
	var cards := p.find_children("*", "TextureRect", true, false).filter(func(n: Node) -> bool: return n is TextureRect and n.texture != null)
	assert_eq(cards.size(), 1)
	assert_eq(cards[0].texture, CardView.texture_for(B.card(4)), "탭한 패 원본 그림")
	var got := []
	p.chosen.connect(func(v: Variant) -> void: got.append(v))
	for button in p.buttons: button.pressed.emit()
	assert_eq(got, [0,1,2], "콜백 계약 보존")
	p.free()


func test_UI_popup_all_types_resize_reopen_and_long_scroll() -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var holder := Control.new()
	tree.root.add_child(holder)
	for viewport_size in [Vector2(540,960),Vector2(720,960),Vector2(1110,1280)]:
		holder.size = viewport_size
		var all := [_select(),_kookjin(),_go_stop(),_menu(),_shake(),_bankrupt(false,-1),_result(_win(14,7))]
		for p in all:
			holder.add_child(p)
			for frame in 6: await tree.process_frame
			assert_true(Rect2(Vector2.ZERO,viewport_size).encloses(p.panel.get_global_rect()), "다이얼로그가 세로 화면 안: %s" % p.panel.get_global_rect())
			assert_true(p.title_label.get_theme_font_size("font_size") >= 34, "작은 화면 제목 가독성")
			assert_true(p.content_scroll.clip_contents)
			for b in p.buttons:
				assert_true(b.size.x <= p.content_scroll.size.x + 1, "버튼 가로 넘침 없음")
				if b.has_meta("kind"):
					assert_true(b.size.y >= PopupBase.CHOICE_HEIGHT * 0.85, "보이는 버튼과 실제 클릭 영역 높이 확대")
					assert_true(b.mouse_filter == Control.MOUSE_FILTER_STOP)
			p.queue_free()
			await tree.process_frame
	var long_popup := _menu()
	holder.size = Vector2(540,960)
	holder.add_child(long_popup)
	long_popup.add_text("긴 설명도 글씨를 줄이거나 생략하지 않고 스크롤해서 읽습니다. ".repeat(40))
	long_popup.add_choice("긴 문구를 가진 선택지를 끝까지 읽고 선택하기", "long", null, "neutral")
	for frame in 8: await tree.process_frame
	assert_true(Rect2(Vector2.ZERO,holder.size).encloses(long_popup.panel.get_global_rect()))
	assert_true(long_popup._box.size.y > long_popup.content_scroll.size.y, "긴 내용은 세로 스크롤")
	long_popup.content_scroll.scroll_vertical = 10000
	await tree.process_frame
	assert_true(long_popup.content_scroll.scroll_vertical > 0)
	long_popup.open(null)
	for frame in 6: await tree.process_frame
	assert_eq(long_popup.values, ["continue","leave"], "반복 열기에서 이전 긴 선택지 제거")
	assert_eq(long_popup.content_scroll.scroll_vertical, 0)
	holder.queue_free()
	await tree.process_frame
