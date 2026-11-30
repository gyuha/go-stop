extends SceneTree
## 실제로 그려 본 화면을 캡처해 구역별 픽셀을 검사한다(창 모드. tests/render_check.sh 가 실행).
##   -- --save DIR      캡처 PNG 를 DIR 에도 저장(docs/ui-shots 갱신용)
##   -- --measure       검사 대신 측정값을 출력(문턱값 보정용)
## 출력 마지막 줄: RENDER shots=N errors=M

const Px := preload("res://tests/support/pixels.gd")
const B := preload("res://tests/support/deck_builder.gd")
const AutoPlay := preload("res://tests/support/auto_play.gd")

const W_ := LayoutSpec.CANVAS.x
const H_ := LayoutSpec.CANVAS.y

var _errors: Array = []
var _shots := 0
var _save_dir := ""
var _measure := false
var _tmp_dir := ""


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var i := 0
	while i < a.size():
		if a[i] == "--save" and i + 1 < a.size():
			_save_dir = a[i + 1]
			i += 1
		elif a[i] == "--measure":
			_measure = true
		i += 1
	_tmp_dir = ProjectSettings.globalize_path("user://tests/render/")
	DirAccess.make_dir_recursive_absolute(_tmp_dir)
	if _save_dir != "":
		DirAccess.make_dir_recursive_absolute(_save_dir)
	await _run()


func _fail(shot: String, msg: String) -> void:
	_errors.append("%s: %s" % [shot, msg])
	print("RENDER-ERROR %s: %s" % [shot, msg])


func _expect(shot: String, ok: bool, msg: String) -> void:
	if not ok:
		_fail(shot, msg)


func _capture(shot: String) -> Image:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	_shots += 1
	img.save_png(_tmp_dir + shot + ".png")
	if _save_dir != "":
		img.save_png(_save_dir.path_join(shot + ".png"))
	return img


func _lum(c: Color) -> float:
	return c.r * 0.3 + c.g * 0.59 + c.b * 0.11


## 캡처하되 검사한 장수에는 넣지 않는다(비교 기준 프레임).
func _snap() -> Image:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_viewport().get_texture().get_image()


## 캔버스 좌표 사각형 → 이미지 비율 구역.
func _frac(pos: Vector2, sz: Vector2) -> Array:
	return [clampf(pos.x / W_, 0.0, 1.0), clampf(pos.y / H_, 0.0, 1.0), clampf((pos.x + sz.x) / W_, 0.0, 1.0), clampf((pos.y + sz.y) / H_, 0.0, 1.0)]


func _screen(s: GameState, extra: Dictionary = {}) -> MatchScreen:
	var scr: MatchScreen = load("res://game/match_screen.tscn").instantiate()
	root.add_child(scr)
	scr.build_ui()
	var p := {
		"state": s, "seat_kinds": ["human", "npc:2"], "speed": 0.0, "room": Rooms.by_id("lv5"),
		"game_no": 5, "my_balance": 12300, "names": ["나", "중수 NPC"],
	}
	p.merge(extra, true)
	scr.setup(p)
	return scr


func _drop(node: Node) -> void:
	node.queue_free()
	await process_frame


func _hands() -> Array:
	return [[26, 27, 31, 32, 33, 35, 36, 37, 39, 41], [43, 47, 48, 49]]


# ---------------------------------------------------------------- 공통 검사

func _check_board(shot: String, img: Image, expect_captured: bool) -> void:
	var L := Callable(Px, "light")
	var hand := Px.ratio(img, [0.0, 0.86, 1.0, 1.0], L)
	var gap := Px.ratio(img, [0.0, 0.80, 1.0, 0.855], L)
	var floor_r := Px.ratio(img, [0.0, 0.26, 1.0, 0.52], L)
	var bg := Px.average(img, [0.0, 0.56, 0.1, 0.58])
	var bar := Px.average(img, [0.0, 0.0, 0.02, 0.05])
	if _measure:
		print("MEASURE %s hand=%.2f gap=%.2f floor=%.2f bg=%s bar=%s" % [shot, hand, gap, floor_r, str(bg), str(bar)])
	_expect(shot, bg.g > 0.25 and bg.g < 0.55 and absf(bg.g - bg.b) < 0.12 and bg.r < bg.g * 0.6, "배경이 청록 펠트가 아님 %s" % str(bg))
	_expect(shot, (bar.r + bar.g + bar.b) / 3.0 < 0.2, "상단 바가 어둡지 않음 %s" % str(bar))
	_expect(shot, hand >= 0.10, "손패 구역(86~100%%)에 카드가 없음 (밝은 픽셀 %.2f)" % hand)
	_expect(shot, gap <= 0.03, "손패와 획득패 사이 틈에 카드가 걸쳐 있음 (밝은 픽셀 %.2f)" % gap)
	_expect(shot, floor_r >= 0.03, "바닥 구역(26~52%%)에 카드가 없음 (밝은 픽셀 %.2f)" % floor_r)
	if not expect_captured:
		# 옛 버그 가드: 획득패가 없는 시작 화면의 좌상단에 카드가 몰려 있으면 안 된다.
		var tl := Px.ratio(img, [0.0, 0.07, 0.2, 0.14], L)
		if _measure:
			print("MEASURE %s topleft=%.2f" % [shot, tl])
		_expect(shot, tl <= 0.05, "좌상단에 카드가 몰려 있음 (밝은 픽셀 %.2f)" % tl)
	else:
		var oc := Px.ratio(img, [0.0, 0.07, 1.0, 0.17], L)
		var mc := Px.ratio(img, [0.0, 0.68, 1.0, 0.79], L)
		if _measure:
			print("MEASURE %s oppcap=%.2f mycap=%.2f" % [shot, oc, mc])
		_expect(shot, oc >= 0.05, "상대 획득패 구역에 카드가 없음 (%.2f)" % oc)
		_expect(shot, mc >= 0.04, "내 획득패 구역에 카드가 없음 (%.2f)" % mc)


## 팝업 패널: 청록 테두리의 경계 상자가 화면 가운데에 넓게 있고, 안쪽이 어둡다.
func _check_popup(shot: String, img: Image) -> Rect2:
	var box := Px.bbox_of(img, UiTheme.PANEL_BORDER, 0.025)
	if _measure:
		print("MEASURE %s popup_box=%s" % [shot, str(box)])
	_expect(shot, box.size.x >= 0.7, "팝업 패널(청록 테두리)이 보이지 않거나 좁음 %s" % str(box))
	_expect(shot, absf((box.position.x + box.size.x * 0.5) - 0.5) < 0.05, "팝업이 가운데가 아님 %s" % str(box))
	var inner := [box.position.x + 0.03, box.position.y + 0.01, box.position.x + 0.1, box.position.y + 0.03]
	var avg := Px.average(img, inner)
	_expect(shot, (avg.r + avg.g + avg.b) / 3.0 < 0.25, "팝업 안쪽이 어둡지 않음 %s" % str(avg))
	return box


func _count(img: Image, band: Array, color: Color, tol: float = 0.1) -> int:
	return Px.count_near(img, band, color, tol)


## 노드의 화면(캔버스) 사각형 → 이미지 비율 구역.
func _rect_frac(c: Variant) -> Array:
	var r: Rect2 = c.get_global_rect()
	return _frac(r.position, r.size)


## 선택 화면 공통 검사: 보이는 카드마다 그림이 있고, 잠긴 카드는 더 어둡고, 칸 사이엔 그림이 넘치지 않고,
## 상세 패널에 큰 그림이 있다. first=true 면(스크롤 맨 위, 해금 상태) 시작 버튼이 초록이어야 한다.
func _check_select(shot: String, img: Image, lobby: Variant, first: bool, need_mixed: bool = false) -> void:
	var view: Rect2 = lobby.scroll.get_global_rect()
	var ink := func(c: Color) -> bool: return not Px.near(c, UiTheme.PANEL, 0.12)
	var open_lum: Array = []
	var locked_lum: Array = []
	var seen := 0
	var rects: Array = []
	for id in lobby.room_buttons:
		var card: CharacterCard = lobby.room_buttons[id]
		var cr: Rect2 = card.get_global_rect()
		var pr: Rect2 = card.portrait.get_global_rect()
		var clipped_portrait := pr.intersection(view)
		if clipped_portrait.size.y < pr.size.y * 0.6:
			continue
		pr = clipped_portrait  # 시안처럼 두 번째 행 하단은 일부 클리핑한다; 보이는 초상 픽셀만 검사한다
		seen += 1
		rects.append(cr)
		var band := _frac(pr.position, pr.size)
		var ratio := Px.ratio(img, band, ink)
		var lum := _lum(Px.average(img, band))
		(locked_lum if card.locked else open_lum).append(lum)
		if _measure:
			print("MEASURE %s %s locked=%s ink=%.2f lum=%.3f" % [shot, id, str(card.locked), ratio, lum])
		_expect(shot, ratio >= 0.06, "%s 카드의 그림 칸이 비어 있음 (%.2f)" % [id, ratio])
	_expect(shot, seen >= 3, "완전히 보이는 초상이 한 행 미만 (%d)" % seen)
	var visible_cards := 0
	for card in lobby.room_buttons.values():
		if view.intersects(card.get_global_rect()):
			visible_cards += 1
	_expect(shot, visible_cards >= 6, "스크롤판에 두 행이 보이지 않음 (%d)" % visible_cards)
	if need_mixed:
		_expect(shot, not open_lum.is_empty() and not locked_lum.is_empty(), "안 잠긴 카드와 잠긴 카드가 한 화면에 함께 보이지 않음 (열림 %d / 잠김 %d)" % [open_lum.size(), locked_lum.size()])
	if need_mixed:
		# 같은 카드를 잠금/해제로 바꿔 그려 견준다(카드마다 그림 밝기가 달라 다른 카드끼리 비교하면 흐려진 정도가 묻힌다).
		var target: CharacterCard = null
		for id in lobby.room_buttons:
			var c: CharacterCard = lobby.room_buttons[id]
			var pr2: Rect2 = c.portrait.get_global_rect()
			if c.locked and pr2.intersection(view).size.y >= pr2.size.y * 0.6:
				target = c
				break
		var pr3: Rect2 = target.portrait.get_global_rect().intersection(view)
		var band3 := _frac(pr3.position, pr3.size)
		var lum_locked := _lum(Px.average(img, band3))
		target.set_locked(false)
		var lum_open := _lum(Px.average(await _snap(), band3))
		target.set_locked(true)
		if _measure:
			print("MEASURE %s %s same-card lum locked=%.3f open=%.3f" % [shot, target.room["id"], lum_locked, lum_open])
		_expect(shot, lum_locked < lum_open * 0.85, "%s 가 잠겼을 때 해제 때보다 충분히 어둡지 않음 (%.3f vs %.3f)" % [target.room["id"], lum_locked, lum_open])
	# 열 사이 틈: 그림이 칸 밖으로 넘치면 밝은 픽셀이 생긴다.
	if rects.size() >= 2:
		var r0: Rect2 = rects[0]
		var r1: Rect2 = rects[1]
		if absf(r0.position.y - r1.position.y) < 1.0:
			var gap := _frac(Vector2(r0.end.x + 2.0, r0.position.y), Vector2(r1.position.x - r0.end.x - 4.0, r0.size.y))
			var spill := Px.ratio(img, gap, Callable(Px, "light"))
			if _measure:
				print("MEASURE %s gap_spill=%.3f" % [shot, spill])
			_expect(shot, spill <= 0.02, "카드 사이 틈에 그림이 넘침 (%.3f)" % spill)
	var dr: Rect2 = lobby.detail_portrait.get_global_rect()
	var dp := _frac(dr.position, dr.size)
	var dratio := Px.ratio(img, dp, ink)
	if _measure:
		print("MEASURE %s detail_ink=%.2f" % [shot, dratio])
	_expect(shot, dratio >= 0.12, "상세 패널의 큰 그림이 비어 있음 (%.2f)" % dratio)
	if first:
		var g := Px.count_pred(img, _rect_frac(lobby.start_button), Callable(Px, "reddish"))
		if _measure:
			print("MEASURE %s start_red=%d" % [shot, g])
		_expect(shot, g >= 1200, "시작 버튼(붉은 그림)이 그려지지 않음 (%d)" % g)


# ---------------------------------------------------------------- 시나리오

func _run() -> void:
	var eng := RuleEngine.new()
	# 1. 시작 화면
	var s1 := eng.new_game(1234, 0)
	var scr := _screen(s1)
	_check_board("01_start", await _capture("01_start"), false)
	await _drop(scr)

	# 2. 진행 중(손패 표시·획득패)
	var s2 := eng.new_game(1234, 0)
	for k in 9:
		if s2.finished:
			break
		eng.apply(s2, AutoPlay.next_action(eng, s2))
	scr = _screen(s2)
	_check_board("02_mid", await _capture("02_mid"), true)
	await _drop(scr)

	# 3. 임박 태그·피박 스탬프
	var s3 := B.make(_hands(), [23, 25, 30], [], {"captured": [[1, 5, 2, 3], [4, 12, 6, 7, 10, 11, 14, 15, 18]]})
	scr = _screen(s3)
	var img3 := await _capture("03_hints")
	_check_board("03_hints", img3, true)
	var red_tag := _count(img3, [0.0, 0.76, 1.0, 0.82], UiTheme.TAG_RED)
	var orange_tag := _count(img3, [0.0, 0.155, 1.0, 0.20], UiTheme.TAG_ORANGE)
	var stamp := _count(img3, [0.3, 0.68, 1.0, 0.80], UiTheme.GOLD, 0.08)
	if _measure:
		print("MEASURE 03_hints red_tag=%d orange_tag=%d stamp=%d" % [red_tag, orange_tag, stamp])
	_expect("03_hints", red_tag >= 100, "내 홍단 임박 태그(빨강)가 그려지지 않음 (%d)" % red_tag)
	_expect("03_hints", orange_tag >= 100, "상대 고도리 임박 태그(주황)가 그려지지 않음 (%d)" % orange_tag)
	_expect("03_hints", stamp >= 60, "피박 경고 스탬프(금색 글자)가 그려지지 않음 (%d)" % stamp)
	await _drop(scr)

	# 4. 바닥 선택 팝업
	var s4 := B.make([[0, 24], [4]], [1, 2], [28, 25])
	scr = _screen(s4)
	scr.tap_card(0)
	scr.tap_card(0)
	var img4 := await _capture("04_select_floor")
	var box4 := _check_popup("04_select_floor", img4)
	var cards := Px.ratio(img4, [box4.position.x + 0.1, box4.position.y + 0.08, box4.position.x + box4.size.x - 0.1, box4.position.y + box4.size.y - 0.02], Callable(Px, "light"))
	if _measure:
		print("MEASURE 04_select_floor card_ratio=%.2f green=%d" % [cards, Px.count_pred(img4, [box4.position.x, box4.position.y, box4.position.x + box4.size.x, box4.position.y + box4.size.y], Callable(Px, "greenish"))])
	_expect("04_select_floor", cards >= 0.15, "바닥 선택 팝업에 큰 카드가 보이지 않음 (%.2f)" % cards)
	var stray_green := Px.count_pred(img4, [box4.position.x, box4.position.y, box4.position.x + box4.size.x, box4.position.y + box4.size.y], Callable(Px, "greenish"))
	_expect("04_select_floor", stray_green <= 100, "바닥 선택은 버튼 없이 카드만 탭해야 하는데 초록 버튼이 보임 (%d)" % stray_green)
	await _drop(scr)

	# 5. 국진 팝업
	var s5 := B.make([[34, 24], [4]], [32], [25, 26])
	scr = _screen(s5)
	scr.tap_card(34)
	scr.tap_card(34)
	var img5 := await _capture("05_kookjin")
	var box5 := _check_popup("05_kookjin", img5)
	# 버튼 줄은 패널 아래쪽 32%. 위쪽의 카드 그림 빨강이 섞이지 않게 아래쪽만 본다.
	var area5 := [box5.position.x, box5.position.y + box5.size.y * 0.68, box5.position.x + box5.size.x, box5.position.y + box5.size.y]
	var green5 := Px.count_pred(img5, _rect_frac(scr.active_popup.buttons[1]), Callable(Px, "reddish"))
	var red5 := Px.count_pred(img5, _rect_frac(scr.active_popup.buttons[0]), func(c: Color) -> bool: return c.g > 0.22 and c.b > 0.20 and c.g > c.r * 2)
	if _measure:
		print("MEASURE 05_kookjin green=%d red=%d" % [green5, red5])
	_expect("05_kookjin", green5 >= 300, "붉은 금장 '예' 버튼이 그려지지 않음 (%d)" % green5)
	_expect("05_kookjin", red5 >= 300, "청록 금장 '아니요' 버튼이 그려지지 않음 (%d)" % red5)
	await _drop(scr)

	# 6. 결과 팝업
	var s6 := B.make([[24, 25], [4, 5]], [16], [14, 15], {"captured": [[0, 8, 28, 4, 12, 29], [44, 2, 3, 6, 7, 10, 11]]})
	scr = _screen(s6)
	scr.tap_card(24)
	scr.tap_card(24)
	await process_frame
	if scr.active_popup != null:
		scr.press_popup(1)  # 스톱
	var img6 := await _capture("06_result")
	var box6 := _check_popup("06_result", img6)
	var area6 := [box6.position.x, box6.position.y, box6.position.x + box6.size.x, box6.position.y + box6.size.y]
	var gold6 := _count(img6, area6, UiTheme.GOLD, 0.1)
	var green6 := Px.count_pred(img6, _rect_frac(scr.active_popup.buttons[0]), Callable(Px, "reddish"))
	if _measure:
		print("MEASURE 06_result gold=%d green=%d" % [gold6, green6])
	_expect("06_result", gold6 >= 150, "결과 팝업의 큰 금색 금액이 그려지지 않음 (%d)" % gold6)
	_expect("06_result", green6 >= 500, "붉은 금장 '확인' 버튼이 그려지지 않음 (%d)" % green6)
	await _drop(scr)

	# 9~11. 카드 연출: 들어올림 · 내리꽂는 중(모션 블러) · 착지(먼지). 트윈을 직접 진행시켜 정해진 프레임을 잡는다.
	var s9 := B.make(_hands(), [23, 25, 30], [])
	scr = _screen(s9)
	var bd: BoardView = scr.board
	bd.speed = 1.0
	bd.manual_step = true
	var cid := 26
	var cv: CardView = bd.views[cid]
	var start := cv.position
	var start_sc := cv.scale
	var strip := _frac(start + Vector2(0.0, -34.0), Vector2(CardView.SIZE.x * start_sc.x, 30.0))
	var base_img := await _snap()
	var strip_before := Px.ratio(base_img, strip, Callable(Px, "light"))
	bd.move_card(cid, GameEvent.Zone.FLOOR, -1)
	bd.step_anim(BoardView.WINDUP_SEC)
	var img9 := await _capture("anim_01_windup")
	var strip_now := Px.ratio(img9, strip, Callable(Px, "light"))
	if _measure:
		print("MEASURE anim_01_windup strip_before=%.2f strip_now=%.2f pos=%s scale=%s" % [strip_before, strip_now, str(cv.position), str(cv.scale)])
	_expect("anim_01_windup", cv.position.y < start.y - BoardView.WINDUP_LIFT * 0.9 and cv.scale.x > start_sc.x * 1.1, "카드가 들어올려지지 않음 %s %s" % [str(cv.position), str(cv.scale)])
	_expect("anim_01_windup", strip_now >= strip_before + 0.3, "들어올린 카드가 손패 위쪽 띠에 그려지지 않음 (%.2f → %.2f)" % [strip_before, strip_now])
	bd.step_anim(BoardView.SLAM_SEC * 0.97)
	var img10 := await _capture("anim_02_flight")
	# 카드 가장자리(테두리)는 블러에도 남으므로 안쪽 그림만 본다.
	var fly_band := _frac(cv.position + CardView.SIZE * cv.scale.x * 0.2, CardView.SIZE * cv.scale.x * 0.6)
	var sharp_fly := Px.edge_energy(img10, fly_band, true)  # 카드는 거의 세로로 날아가므로 세로 선명도
	var blur_amt := cv.blur_amount()
	# 같은 프레임(같은 위치·배율·기울기)에서 블러만 끈 모습과 견준다. 크기·각도 차이가 섞이지 않게.
	cv.clear_motion_blur()
	var sharp_still := Px.edge_energy(await _snap(), fly_band, true)
	bd.step_anim(BoardView.SLAM_SEC * 0.03 + 0.001)
	bd.step_anim(BoardView.IMPACT_SEC + 0.1)
	var img11 := await _capture("anim_03_land")
	var land_pos := cv.position
	var cw := CardView.SIZE.x * cv.scale.x
	var ch := CardView.SIZE.y * cv.scale.y
	var band_l := _frac(land_pos + Vector2(-90.0, ch - 50.0), Vector2(88.0, 60.0))
	var band_r := _frac(land_pos + Vector2(cw + 2.0, ch - 50.0), Vector2(88.0, 60.0))
	var dust_now := _lum(Px.average(img11, band_l)) + _lum(Px.average(img11, band_r))
	bd.step_anim(1.0)
	var img12 := await _snap()
	var dust_after := _lum(Px.average(img12, band_l)) + _lum(Px.average(img12, band_r))
	if _measure:
		print("MEASURE anim sharp_fly=%.4f sharp_still=%.4f ratio=%.2f blur=%.3f dust_now=%.3f dust_after=%.3f" % [sharp_fly, sharp_still, sharp_fly / maxf(sharp_still, 0.0001), blur_amt, dust_now, dust_after])
	_expect("anim_02_flight", blur_amt > 0.05, "날아가는 카드에 블러가 걸리지 않음 (%.3f)" % blur_amt)
	_expect("anim_02_flight", sharp_fly <= sharp_still * 0.75, "블러를 끈 같은 프레임보다 25%% 이상 흐려지지 않음 (선명도 %.4f vs %.4f)" % [sharp_fly, sharp_still])
	_expect("anim_03_land", dust_now >= dust_after + 0.04, "착지 직후 먼지가 보이지 않음 (밝기 %.3f vs 이후 %.3f)" % [dust_now, dust_after])
	await _drop(scr)

	# 10. 분배 연출 도중: 새 판은 빈 판에서 시작해 카드가 한 장씩 날아간다. 도중 프레임과 끝난 프레임을 견준다.
	var scr_d: MatchScreen = load("res://game/match_screen.tscn").instantiate()
	root.add_child(scr_d)
	scr_d.build_ui()
	scr_d.board.manual_step = true
	scr_d.setup({
		"seed": 1234, "dealer": 0, "seat_kinds": ["human", "npc:2"], "speed": 1.0, "room": Rooms.by_id("lv5"),
		"game_no": 5, "my_balance": 12300, "names": ["나", "중수 NPC"],
	})
	var empty_hand := Px.ratio(await _snap(), [0.0, 0.86, 1.0, 1.0], Callable(Px, "light"))
	var span: float = 27.0 * BoardView.DEAL_STAGGER + BoardView.DEAL_FLIGHT
	scr_d.board.step_anim(span * 0.55)
	var img_deal := await _capture("10_deal")
	var hand_mid := Px.ratio(img_deal, [0.0, 0.86, 1.0, 1.0], Callable(Px, "light"))
	var floor_mid := Px.ratio(img_deal, [0.0, 0.26, 1.0, 0.52], Callable(Px, "light"))
	var flying := 0
	var blurred := 0
	for id in scr_d.board.views:
		var v: CardView = scr_d.board.views[id]
		if v.blur_amount() > 0.0:
			blurred += 1
		if v.visible and v.position.distance_to(LayoutSpec.DECK_POS) > 30.0:
			flying += 1
	scr_d.board.step_anim(span)
	for n in 8:
		scr_d.board.step_anim(1.0)
	var img_after := await _snap()
	var hand_end := Px.ratio(img_after, [0.0, 0.86, 1.0, 1.0], Callable(Px, "light"))
	var floor_end := Px.ratio(img_after, [0.0, 0.26, 1.0, 0.52], Callable(Px, "light"))
	if _measure:
		print("MEASURE 10_deal hand empty=%.2f mid=%.2f end=%.2f floor mid=%.2f end=%.2f blurred=%d visible_off_deck=%d" % [empty_hand, hand_mid, hand_end, floor_mid, floor_end, blurred, flying])
	_expect("10_deal", empty_hand <= 0.02, "분배 시작 때 손패 구역이 비어 있지 않음 (%.2f)" % empty_hand)
	_expect("10_deal", hand_mid >= 0.02 and hand_mid <= hand_end * 0.8, "분배 도중 손패가 일부만 차 있지 않음 (%.2f / 끝 %.2f)" % [hand_mid, hand_end])
	_expect("10_deal", floor_mid <= floor_end * 0.8, "분배 도중 바닥이 일부만 차 있지 않음 (%.2f / 끝 %.2f)" % [floor_mid, floor_end])
	_expect("10_deal", blurred >= 1, "날아가는 카드에 블러가 걸리지 않음 (%d)" % blurred)
	_expect("10_deal", hand_end >= 0.10, "분배가 끝났는데 손패가 놓이지 않음 (%.2f)" % hand_end)
	await _drop(scr_d)

	# 7·8. 로비와 타이틀(메타 화면도 같은 테마인지)
	var save := SaveService.new()
	save.root = "user://tests/render_save/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	save.delete("profile.json")
	var app: App = load("res://meta/app.tscn").instantiate()
	app.autostart = false
	root.add_child(app)
	app.configure(save)
	app.boot()
	app.wallet.profile["balance"] = 80000  # Lv.1~7 이 열려 있어야 열린 카드와 잠긴 카드가 한 화면에 함께 보인다
	app.go("lobby")
	var lobby = app.current
	await process_frame
	var img7 := await _capture("07_lobby")
	var bg7 := Px.average(img7, [0.0, 0.5, 0.02, 0.52])
	_expect("07_lobby", bg7.r >= bg7.b and _lum(bg7) < 0.3, "선택 화면 배경이 어두운 한옥 배경이 아님 %s" % str(bg7))
	await _check_select("07_lobby", img7, lobby, true)
	var red_first := Px.count_pred(img7, _rect_frac(lobby.start_button), Callable(Px, "reddish"))
	# 한 줄 내려서 안 잠긴 카드와 잠긴 카드를 한 화면에 보인다.
	lobby.scroll.scroll_vertical = int(CharacterCard.CARD_SIZE.y + 14.0)  # 2~3째 줄이 온전히 보이게: 안 잠긴 카드와 잠긴 카드가 함께 보인다
	await process_frame
	await process_frame
	var img_g := await _capture("select_01_grid")
	await _check_select("select_01_grid", img_g, lobby, false, true)
	# 잠긴 캐릭터를 골라 상세·비활성 시작 버튼을 본다.
	lobby.select("lv8")
	var img_d := await _capture("select_02_detail")
	await _check_select("select_02_detail", img_d, lobby, false)
	var red_locked := Px.count_pred(img_d, _rect_frac(lobby.start_button), Callable(Px, "reddish"))
	if _measure:
		print("MEASURE select_02_detail start_red=%d alpha=%.2f" % [red_locked, lobby.start_button.modulate.a])
	_expect("select_02_detail", lobby.start_button.disabled and lobby.start_button.modulate.a < 0.5, "잠긴 상대인데 시작 버튼이 흐려지지 않음")
	_expect("select_02_detail", red_locked < red_first * 0.6, "잠긴 상대의 시작 버튼이 안 잠긴 때만큼 선명함 (붉은 픽셀 %d vs %d)" % [red_locked, red_first])
	app.go("title")
	var title = app.current
	var img8 := await _capture("08_title")
	var gold8 := Px.count_pred(img8, _rect_frac(title.logo), func(c: Color) -> bool: return Px.near(c, UiTheme.GOLD, 0.12))
	var red_start := Px.count_pred(img8, _rect_frac(title.start_button), Callable(Px, "reddish"))
	var red_stats := Px.count_pred(img8, _rect_frac(title.stats_button), Callable(Px, "reddish"))
	var chars := Px.average(img8, [0.0, 0.40, 1.0, 0.70])
	var felt := Px.average(img8, [0.35, 0.745, 0.65, 0.76])
	if _measure:
		print("MEASURE 08_title gold=%d red_start=%d red_stats=%d chars=%s felt=%s" % [gold8, red_start, red_stats, str(chars), str(felt)])
	_expect("08_title", gold8 >= 300, "타이틀 로고(금색)가 그려지지 않음 (%d)" % gold8)
	_expect("08_title", red_start >= 1500, "시작 버튼(붉은 그림)이 그려지지 않음 (%d)" % red_start)
	_expect("08_title", red_stats >= 300, "전적 버튼이 그려지지 않음 (%d)" % red_stats)
	var stats_r: Rect2 = title.stats_button.get_global_rect()
	_expect("08_title", absf(stats_r.get_center().x - W_ * 0.5) <= 2.0, "전적 버튼이 가운데에 있지 않음 (가운데 x %.0f / 화면 %.0f)" % [stats_r.get_center().x, W_ * 0.5])
	_expect("08_title", felt.g > felt.r and felt.g > 0.1, "하단이 초록 펠트가 아님 %s" % str(felt))
	# 9. 전적 화면: 실제 통계(미리보기 숫자와 같은 값)로 그려 본다.
	var stats: Dictionary = app.wallet.profile["stats"]
	stats["games"] = 38
	stats["wins"] = 19
	stats["losses"] = 19
	stats["nagari"] = 0
	stats["best_go"] = 2
	stats["max_win"] = 1600
	stats["won_total"] = 12800
	stats["lost_total"] = 9400
	stats["by_room"] = {"lv1": {"games": 33, "wins": 16}, "lv3": {"games": 5, "wins": 3}}
	app.go("stats")
	var rec = app.current
	await process_frame
	var img_rec := await _capture("09_records")
	var gold_h := Px.count_pred(img_rec, _rect_frac(rec.heading), func(c: Color) -> bool: return Px.near(c, UiTheme.GOLD, 0.12))
	var pr: Rect2 = rec.panel.get_global_rect()
	var panel_in := Px.average(img_rec, _frac(pr.position + pr.size * 0.1, pr.size * 0.1))
	var ink := {}
	for lab in [rec.balance_label, rec.games_label, rec.outcomes_label, rec.winrate_value, rec.best_go_label, rec.max_win_label, rec.won_total_label, rec.lost_total_label, rec.rows_box.get_child(0)]:
		var own: Color = lab.get_theme_color("font_color")  # 금색·초록·분홍 등 라벨마다 글자색이 다르다
		ink[lab.text] = Px.count_pred(img_rec, _rect_frac(lab), func(c: Color) -> bool: return Px.near(c, own, 0.12))
	var red_back := Px.count_pred(img_rec, _rect_frac(rec.back_button), Callable(Px, "reddish"))
	var edge := _frac(Vector2(0.0, 400.0), Vector2(60.0, 400.0))
	var dark_edge := _lum(Px.average(img_rec, edge))
	rec.dim.visible = false
	var lit_edge := _lum(Px.average(await _snap(), edge))
	rec.dim.visible = true
	if _measure:
		print("MEASURE 09_records gold_heading=%d panel_in=%s ink=%s red_back=%d edge_dim=%.3f edge_lit=%.3f" % [gold_h, str(panel_in), str(ink), red_back, dark_edge, lit_edge])
	_expect("09_records", gold_h >= 200, "전적 제목(금색)이 그려지지 않음 (%d)" % gold_h)
	_expect("09_records", panel_in.g > panel_in.r and (panel_in.r + panel_in.g + panel_in.b) / 3.0 < 0.3, "패널 안쪽이 어두운 청록이 아님 %s" % str(panel_in))
	for k in ink:
		_expect("09_records", ink[k] >= 60, "'%s' 글자가 그려지지 않음 (%d)" % [k, ink[k]])
	_expect("09_records", red_back >= 150, "돌아가기 버튼(붉은 그림)이 그려지지 않음 (%d)" % red_back)
	_expect("09_records", dark_edge < lit_edge * 0.7, "배경 덮개가 배경을 충분히 어둡게 하지 않음 (%.3f vs %.3f)" % [dark_edge, lit_edge])
	var s11_cream_pred := func(c: Color) -> bool: return Px.near(c, Color("fff3cc"), 0.12)
	# 13~14. 결과 화면: 패배(분홍)·승리(금색) — 제목·증감 글자 색이 상태를 따르고, 상대 그림과 버튼이 그려진다.
	var s13_res := {"type": "stop", "winner": 1, "points": 5, "base": 5, "items": {}, "multipliers": {}}
	app.go("result", {"result": s13_res, "delta": -1200, "all_in": false, "balance": 28800, "room": Rooms.by_id("lv3")})
	var s13_sc = app.current
	await process_frame
	var s13_img := await _capture("13_result_lose")
	var s13_pink := func(c: Color) -> bool: return Px.near(c, Color("ff999c"), 0.12)
	var s13_gold := func(c: Color) -> bool: return Px.near(c, Color("f7d970"), 0.12)
	var s13_title_pink := Px.count_pred(s13_img, _rect_frac(s13_sc.title_label), s13_pink)
	var s13_delta_pink := Px.count_pred(s13_img, _rect_frac(s13_sc.delta_label), s13_pink)
	var s13_delta_gold := Px.count_pred(s13_img, _rect_frac(s13_sc.delta_label), s13_gold)
	var s13_bal_ink := Px.count_pred(s13_img, _rect_frac(s13_sc.balance_label), s11_cream_pred)
	var s13_btn_ink := Px.count_pred(s13_img, _rect_frac(s13_sc.again_label), s11_cream_pred)
	var s13_quit_green := Px.count_pred(s13_img, _rect_frac(s13_sc.lobby_button), func(c: Color) -> bool: return c.g > c.r * 1.3 and c.b > c.r)  # 그만하기는 초록(청록) 그림
	var s13_again_red := Px.count_pred(s13_img, _rect_frac(s13_sc.again_button), Callable(Px, "reddish"))
	var s13_por := Px.average(s13_img, _rect_frac(s13_sc.portrait_clip))
	if _measure:
		print("MEASURE 13_result_lose title_pink=%d delta_pink=%d delta_gold=%d bal=%d btn=%d quit_green=%d again_red=%d portrait=%s" % [s13_title_pink, s13_delta_pink, s13_delta_gold, s13_bal_ink, s13_btn_ink, s13_quit_green, s13_again_red, str(s13_por)])
	_expect("13_result_lose", s13_title_pink >= 300, "'졌습니다' 제목이 분홍으로 안 그려짐 (%d)" % s13_title_pink)
	_expect("13_result_lose", s13_delta_pink >= 300 and s13_delta_gold * 5 < s13_delta_pink, "손실 금액이 분홍이 아님 (분홍 %d / 금색 %d)" % [s13_delta_pink, s13_delta_gold])
	_expect("13_result_lose", s13_por.r > 0.12, "상대 그림 영역이 청록 배경 그대로임(그림 없음) %s" % str(s13_por))
	_expect("13_result_lose", s13_bal_ink >= 100, "정산 후 보유금 글자가 안 그려짐 (%d)" % s13_bal_ink)
	_expect("13_result_lose", s13_btn_ink >= 150, "'확인 · 다시하기' 글자가 안 그려짐 (%d)" % s13_btn_ink)
	_expect("13_result_lose", s13_quit_green >= 3000, "그만하기 버튼(초록 그림)이 안 그려짐 (%d)" % s13_quit_green)
	_expect("13_result_lose", s13_again_red >= 600, "확인 · 다시하기 버튼(붉은 그림)이 안 그려짐 (%d)" % s13_again_red)
	var s14_res := {"type": "stop", "winner": 0, "points": 8, "base": 4, "items": {"kwang": 3}, "multipliers": {"go": 2}}
	app.go("result", {"result": s14_res, "delta": 3200, "all_in": false, "balance": 33200, "room": Rooms.by_id("lv3")})
	var s14_sc = app.current
	await process_frame
	var s14_img := await _capture("14_result_win")
	var s14_title_gold := Px.count_pred(s14_img, _rect_frac(s14_sc.title_label), s13_gold)
	var s14_delta_gold := Px.count_pred(s14_img, _rect_frac(s14_sc.delta_label), s13_gold)
	var s14_delta_pink := Px.count_pred(s14_img, _rect_frac(s14_sc.delta_label), s13_pink)
	var s14_formula := Px.count_pred(s14_img, _rect_frac(s14_sc.formula_label), s13_gold)
	if _measure:
		print("MEASURE 14_result_win title_gold=%d delta_gold=%d delta_pink=%d formula=%d" % [s14_title_gold, s14_delta_gold, s14_delta_pink, s14_formula])
	_expect("14_result_win", s14_title_gold >= 300, "'이겼습니다!' 제목이 금색으로 안 그려짐 (%d)" % s14_title_gold)
	_expect("14_result_win", s14_delta_gold >= 300 and s14_delta_pink * 5 < s14_delta_gold, "이득 금액이 금색이 아님 (금색 %d / 분홍 %d)" % [s14_delta_gold, s14_delta_pink])
	_expect("14_result_win", s14_formula >= 100, "정산 공식 글자가 안 그려짐 (%d)" % s14_formula)
	# 15. 게임 중 메뉴 팝업의 설정: 슬라이더 채움 = 값, 고른 선택 버튼은 금색, 계속하기·나가기 버튼이 보이고 패널이 화면 안.
	app.wallet.set_setting("bgm", 0.4)
	app.wallet.set_setting("sfx", 0.8)
	app.wallet.set_setting("speed", "fast")
	app.wallet.set_setting("tap_mode", "double")
	app.test_seat_kinds = ["human", "npc:1"]
	app.test_seed = 11
	app.test_speed = 0.0
	app.start_match(Rooms.all()[0])
	var s15_scr: MatchScreen = app.current
	await process_frame
	await process_frame
	s15_scr._on_leave_pressed()
	for s15_i in 4:
		await process_frame
	var s15_p = s15_scr.active_popup
	var s15_img := await _capture("15_menu_settings")
	var s15_gold := func(c: Color) -> bool: return Px.near(c, Color("f8cc45"), 0.1)
	var s15_fills := []
	for s15_k in ["bgm", "sfx"]:
		var s15_sl: HSlider = s15_p.sliders[s15_k]
		var s15_gr: Rect2 = s15_sl.get_global_rect()
		var s15_band := _frac(Vector2(s15_gr.position.x + 20.0 * s15_gr.size.x / 560.0, s15_gr.position.y + s15_gr.size.y * 0.5 - 3.0), Vector2(s15_gr.size.x - 40.0 * s15_gr.size.x / 560.0, 6.0))
		s15_fills.append(Px.ratio(s15_img, s15_band, s15_gold))
	var s15_on: Array = []
	var s15_off: Array = []
	for s15_k in ["speed", "tap_mode"]:
		for s15_b in s15_p.choice_buttons[s15_k]:
			var s15_avg: Color = Px.average(s15_img, _rect_frac(s15_b))
			(s15_on if s15_b.button_pressed else s15_off).append(s15_avg)
	var s15_continue := Px.count_pred(s15_img, _rect_frac(s15_p.buttons[0]), Callable(Px, "reddish"))  # 계속하기(kind green)는 붉은 금장 그림
	var s15_leave := Px.count_pred(s15_img, _rect_frac(s15_p.buttons[1]), func(c: Color) -> bool: return c.g > c.r * 1.3 and c.b > c.r)  # 나가기(kind red)는 청록 그림
	var s15_pr: Rect2 = s15_p.panel.get_global_rect()
	if _measure:
		print("MEASURE 15_menu_settings fills=%s on=%s off=%s continue=%d leave=%d panel=%s" % [str(s15_fills), str(s15_on), str(s15_off), s15_continue, s15_leave, str(s15_pr)])
	_expect("15_menu_settings", absf(s15_fills[0] - 0.4) < 0.1 and absf(s15_fills[1] - 0.8) < 0.1, "슬라이더 채움이 값(40%%/80%%)과 다름 %s" % str(s15_fills))
	for s15_c in s15_on:
		_expect("15_menu_settings", s15_c.r > 0.6 and s15_c.g > 0.5 and s15_c.b < 0.5, "고른 선택 버튼이 금색이 아님 %s" % str(s15_c))
	for s15_c in s15_off:
		_expect("15_menu_settings", s15_c.g > s15_c.r and (s15_c.r + s15_c.g + s15_c.b) / 3.0 < 0.4, "고르지 않은 선택 버튼이 어두운 청록이 아님 %s" % str(s15_c))
	_expect("15_menu_settings", s15_continue >= 300, "계속하기 버튼(붉은 금장 그림)이 그려지지 않음 (%d)" % s15_continue)
	_expect("15_menu_settings", s15_leave >= 300, "나가기 버튼(청록 그림)이 그려지지 않음 (%d)" % s15_leave)
	_expect("15_menu_settings", s15_pr.position.x >= 0.0 and s15_pr.position.y >= 0.0 and s15_pr.end.x <= W_ and s15_pr.end.y <= H_, "패널이 화면 밖으로 나감 %s" % str(s15_pr))
	# 16. 판이 끝난 이유 다이얼로그(총통): 총통으로 나온 같은 월 4장과 확인 버튼이 보이고 패널이 화면 안.
	var s16_state := B.make([[0, 1, 2, 3, 12], [4, 8, 13, 17, 21]], [24, 28], [29, 30, 31])
	RuleEngine.new().check_start_wins(s16_state)
	app._launch_match({"state": s16_state, "names": ["나", "민준"], "seat_kinds": ["human", "npc:1"]})
	var s16_scr: MatchScreen = app.current
	for s16_i in 4:
		await process_frame
	var s16_p = s16_scr.active_popup
	var s16_img := await _capture("16_end_notice")
	var s16_cards: Array = []
	for s16_row in s16_p.find_children("*", "HBoxContainer", true, false):
		if s16_row.has_meta("card_row"):
			s16_cards = s16_row.get_children()
	var s16_lum: Array = s16_cards.map(func(t: TextureRect) -> float: return _lum(Px.average(s16_img, _rect_frac(t))))
	var s16_btn := Px.count_pred(s16_img, _rect_frac(s16_p.buttons[0]), Callable(Px, "reddish"))
	var s16_pr: Rect2 = s16_p.panel.get_global_rect()
	if _measure:
		print("MEASURE 16_end_notice cards=%d lum=%s button=%d panel=%s" % [s16_cards.size(), str(s16_lum), s16_btn, str(s16_pr)])
	_expect("16_end_notice", s16_cards.size() == 4, "총통 패 4장이 보이지 않음 (%d)" % s16_cards.size())
	for s16_l in s16_lum:
		_expect("16_end_notice", s16_l > 0.12, "총통 패 그림이 그려지지 않음 (밝기 %.2f)" % s16_l)
	_expect("16_end_notice", s16_btn >= 300, "확인 버튼(붉은 금장 그림)이 그려지지 않음 (%d)" % s16_btn)
	_expect("16_end_notice", s16_pr.position.x >= 0.0 and s16_pr.position.y >= 0.0 and s16_pr.end.x <= W_ and s16_pr.end.y <= H_, "패널이 화면 밖으로 나감 %s" % str(s16_pr))
	# 17. 충전 팝업: 금액(금색)·배율 배지·확률 줄이 그려지고, 받기 버튼(붉은 그림)이 보이며 패널이 화면 안.
	app.wallet.profile["balance"] = 80000
	app.go("lobby")
	await process_frame
	app.show_recharge()
	for s17_i in 4:
		await process_frame
	var s17_p = app.recharge_popup
	var s17_img := await _capture("17_recharge_popup")
	var s17_gold := Px.count_pred(s17_img, _rect_frac(s17_p.amount_label), func(c: Color) -> bool: return Px.near(c, Color("f6c933"), 0.12))
	var s17_btn := Px.count_pred(s17_img, _rect_frac(s17_p.buttons[0]), Callable(Px, "reddish"))
	var s17_odds := Px.count_pred(s17_img, _rect_frac(s17_p.odds_label), func(c: Color) -> bool: return c.r > 0.5 and c.g > 0.5)
	var s17_pr: Rect2 = s17_p.panel.get_global_rect()
	if _measure:
		print("MEASURE 17_recharge_popup gold=%d button=%d odds=%d panel=%s" % [s17_gold, s17_btn, s17_odds, str(s17_pr)])
	_expect("17_recharge_popup", s17_gold >= 300, "충전 금액이 금색으로 안 그려짐 (%d)" % s17_gold)
	_expect("17_recharge_popup", s17_btn >= 300, "받기 버튼(붉은 그림)이 안 그려짐 (%d)" % s17_btn)
	_expect("17_recharge_popup", s17_odds >= 50, "행운 배율 확률 줄이 안 그려짐 (%d)" % s17_odds)
	_expect("17_recharge_popup", s17_pr.position.x >= 0.0 and s17_pr.position.y >= 0.0 and s17_pr.end.x <= W_ and s17_pr.end.y <= H_, "패널이 화면 밖으로 나감 %s" % str(s17_pr))
	await _drop(app)

	var errs := _errors.size()
	print("RENDER shots=%d errors=%d" % [_shots, errs])
	quit(0 if errs == 0 else 1)
