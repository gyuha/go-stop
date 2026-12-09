extends "res://tests/test_case.gd"
## 결과 화면(meta/result.gd): assets/result_screen/layout.json 배치, 승/패/나가리, 실제 증감·보유금, 상대, 다시하기 규칙.

func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _layers() -> Dictionary:
	var d := {}
	for l in JSON.parse_string(FileAccess.get_file_as_string("res://assets/result_screen/layout.json"))["layers"]:
		d[l["id"]] = l
	return d


func _win(points: int = 8) -> Dictionary:
	return {"type": "stop", "winner": 0, "points": points, "base": 4, "items": {"kwang": 3}, "multipliers": {"go": 2}}


func _lose() -> Dictionary:
	return {"type": "stop", "winner": 1, "points": 5, "base": 5, "items": {}, "multipliers": {}}


func _nagari() -> Dictionary:
	return {"type": "nagari", "winner": -1, "points": 0, "items": {}, "multipliers": {}}


## 결과 화면을 연다(720×1280 부모 안). params 에 result/delta/balance/room 등을 준다.
func _open(params: Dictionary, balance_override: int = -1) -> Array:
	var save := SaveService.new()
	save.root = "user://tests/result_screen/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	save.delete("profile.json")
	var holder := Control.new()
	holder.size = Vector2(720, 1280)
	_tree().root.add_child(holder)
	var a: App = load("res://meta/app.tscn").instantiate()
	a.autostart = false
	holder.add_child(a)
	a.configure(save)
	a.boot()
	if balance_override >= 0:
		a.wallet.profile["balance"] = balance_override
	a.room = params.get("room", {})
	var s: Control = a.go("result", params)
	await _tree().process_frame
	return [holder, a, s]


func _close(h: Control) -> void:
	h.queue_free()
	await _tree().process_frame


func _p(result: Dictionary, delta: int, balance: int, room_id: String = "lv1", all_in: bool = false) -> Dictionary:
	return {"result": result, "delta": delta, "balance": balance, "all_in": all_in, "room": Rooms.by_id(room_id)}


func test_RESULT_layout_and_buttons() -> void:
	var o := await _open(_p(_win(), 800, 30800))
	var s: Control = o[2]
	var k: float = s.stage.scale.x
	assert_true(absf(k - 720.0 / 1080.0) < 0.001, "1080×1920 을 720×1280 에 균등 축소")
	var L := _layers()
	# 하단: 좌우 반반으로 [그만하기(로비로)] [확인 · 다시하기]. 두 버튼은 같은 크기, 같은 줄.
	assert_eq(s.lobby_button.size, Vector2(504, 290), "그만하기 버튼 영역(왼쪽 절반, 화면 폭 가득, 높이는 타이틀 시작 버튼과 같은 290)")
	assert_eq(s.lobby_button.position, Vector2(24, 1540))
	assert_eq(s.lobby_button.position, Vector2(float(L["lobby_button"]["hit_target"]["x"]), float(L["lobby_button"]["hit_target"]["y"])), "레이아웃 계약의 터치 영역과 같다")
	assert_eq(s.again_button.size, Vector2(504, 290), "확인·다시하기 버튼 영역(오른쪽 절반)")
	assert_eq(s.again_button.position, Vector2(552, 1540))
	assert_true(s.lobby_button.position.x + s.lobby_button.size.x <= s.again_button.position.x, "왼쪽 버튼이 오른쪽 버튼과 겹치지 않는다")
	assert_eq(s.lobby_button.size, s.again_button.size, "두 버튼은 같은 크기")
	assert_eq(s.lobby_label.text, "그만하기")
	assert_eq(s.again_label.text, "확인\n다시하기", "장식이 양 끝을 차지해 글자 자리가 좁아 두 줄로 크게 쓴다")
	# 위쪽의 '로비로' 버튼과 '대결 결과' 제목은 없다. 내용은 그만큼 위로 올라가 있다.
	assert_false("heading_label" in s, "'대결 결과' 제목 라벨이 없다")
	for lab in s.find_children("*", "Label", true, false):
		assert_false(lab.text == "대결 결과" or lab.text == "로비로", "위쪽 문구가 남아 있다: %s" % lab.text)
	assert_true(s.hero.position.y >= 150.0, "위쪽에 노치·펀치홀 여유(150 이상)를 둔다")
	assert_eq(s.panel.position, Vector2(50, 750), "정산 패널")
	assert_eq(s.panel.size, Vector2(980, 760), "정산 패널은 원래 크기라 그림이 늘어나지 않는다")
	assert_true(s.panel.position.y + s.panel.size.y + 20.0 <= s.lobby_button.position.y, "정산 패널과 버튼 줄이 겹치지 않는다(그림 위쪽 투명 여백까지 합쳐 여유가 더 있다)")
	assert_true(s.lobby_button.position.y + s.lobby_button.size.y <= 1920.0 - 80.0, "버튼 줄 아래 여백 80 이상")
	# 상대 그림은 패널 아래(먼저 그려짐)
	assert_true(s.portrait_clip.get_index() < s.panel.get_index(), "상대 그림은 정산 패널보다 아래")
	await _close(o[0])


func test_RESULT_states_win_lose_nagari() -> void:
	var o := await _open(_p(_win(), 800, 30800))
	assert_eq(o[2].title_label.text, "이겼습니다!")
	assert_eq(o[2].title_label.get_theme_font_size("font_size"), 88, "승리 제목은 88")
	assert_eq(o[2].title_label.get_theme_color("font_color"), Color("f7d970"))
	await _close(o[0])
	o = await _open(_p(_lose(), -1000, 29000))
	assert_eq(o[2].title_label.text, "졌습니다")
	assert_eq(o[2].title_label.get_theme_font_size("font_size"), 104)
	assert_eq(o[2].title_label.get_theme_color("font_color"), Color("ff999c"))
	await _close(o[0])
	o = await _open(_p(_nagari(), 0, 30000))
	assert_eq(o[2].title_label.text, "나가리")
	assert_eq(o[2].title_label.get_theme_color("font_color"), Color("bbdcdf"))
	assert_false(o[2].formula_label.visible, "나가리는 공식 숨김")
	assert_false(o[2].detail_toggle.visible, "나가리는 내역 토글 숨김")
	await _close(o[0])


func test_RESULT_amount_is_actual_delta() -> void:
	# 이겼지만 실제 증감이 0 이거나(전액 상쇄), 졌지만 +인 경우도 부호는 delta 를 따른다.
	var o := await _open(_p(_win(), 1200, 31200))
	assert_eq(o[2].delta_label.text, "+1,200냥")
	assert_eq(o[2].delta_label.get_theme_color("font_color"), Color("f7d970"))
	await _close(o[0])
	o = await _open(_p(_lose(), -1200, 28800))
	assert_eq(o[2].delta_label.text, "-1,200냥", "웹 폰트에 있는 ASCII 마이너스")
	assert_eq(o[2].delta_label.get_theme_color("font_color"), Color("ff999c"))
	await _close(o[0])
	o = await _open(_p(_win(), 0, 30000))
	assert_eq(o[2].delta_label.text, "0냥")
	assert_eq(o[2].delta_label.get_theme_color("font_color"), Color("fff3cc"))
	await _close(o[0])
	o = await _open(_p(_nagari(), -300, 29700))
	assert_eq(o[2].delta_label.text, "-300냥", "나가리여도 실제 증감을 보여 준다")
	await _close(o[0])


func test_RESULT_balance_and_all_in() -> void:
	var o := await _open(_p(_lose(), -5000, 0, "lv1", true), 0)
	assert_eq(o[2].balance_label.text, "0냥")
	assert_true(o[2].all_in_label.text.begins_with("보유금이 부족해 가진 만큼만 냈어요\n"), "전액 냈다는 안내가 먼저")
	assert_true(o[2].all_in_label.text.contains("방을 나가야"), "이어서 방을 나가야 한다는 안내")
	await _close(o[0])
	o = await _open(_p(_win(), 800, 30800))
	assert_eq(o[2].balance_label.text, "30,800냥")
	assert_eq(o[2].all_in_label.text, "")
	await _close(o[0])


func test_RESULT_details_toggle_and_scroll() -> void:
	var o := await _open(_p(_win(), 800, 30800))
	var s: Control = o[2]
	assert_true(s.details_expanded and s.detail_area.visible, "기본 펼침")
	assert_eq(s.detail_toggle_label.text, "접기  ▲")
	s.detail_toggle.pressed.emit()
	assert_false(s.detail_area.visible)
	assert_eq(s.detail_toggle_label.text, "내역  ▼")
	s.detail_toggle.pressed.emit()
	assert_true(s.detail_area.visible)
	assert_true(s.detail_label.text.contains("광") or s.detail_label.text.contains("점"), "내역 문구: " + s.detail_label.text)
	assert_eq(s.detail_scroll.horizontal_scroll_mode, ScrollContainer.SCROLL_MODE_DISABLED)
	await _close(o[0])


func test_RESULT_opponent_from_room() -> void:
	var room := Rooms.by_id("lv3")
	var o := await _open(_p(_win(), 800, 30800, "lv3"))
	var s: Control = o[2]
	assert_true(s.opponent_name_label.text.contains(str(room["name"])), "상대 이름")
	assert_true(s.portrait_clip.visible and s.portrait.texture != null, "상대 그림")
	assert_true(s.portrait.texture.resource_path.contains("/%s_" % str(room["character"])), "room 의 캐릭터 그림")
	assert_true((room["lose_lines"] as Array).has(_shown(s.opponent_line_label)), "내가 이겼으니 상대의 패배 대사")
	await _close(o[0])
	# 상대를 모르면 다른 캐릭터로 대체하지 않고 숨긴다.
	var p := _p(_win(), 800, 30800)
	p["room"] = {}
	o = await _open(p)
	assert_false(o[2].portrait_clip.visible)
	assert_true(o[2].portrait.texture == null)
	assert_false(o[2].opponent_line_label.visible)
	assert_false(o[2].again_button.visible)
	await _close(o[0])


func test_RESULT_can_again_rules() -> void:
	var room := Rooms.by_id("lv1")
	var need: int = int(room["money"])
	var o := await _open(_p(_win(), 800, need))
	assert_true(o[2].can_again and o[2].again_button.visible, "보유금이 남아 있으면 다시하기 가능")
	assert_true(o[2].lobby_button.visible)
	assert_eq(o[2].all_in_label.text, "", "다시하기가 가능하면 방을 나가라는 안내가 없다")
	assert_eq(o[2].lobby_button.position.x, 24.0, "다시하기가 있으면 그만하기는 왼쪽 절반")
	await _close(o[0])
	o = await _open(_p(_lose(), -800, 0), 0)
	assert_false(o[2].can_again, "보유금이 0 이면 다시하기 불가")
	assert_false(o[2].again_button.visible)
	assert_true(o[2].lobby_button.visible and not o[2].lobby_button.disabled, "그만하기는 항상 보임")
	assert_true(o[2].all_in_label.text.contains("방을 나가야"), "보유금이 0 이면 방을 나가야 한다고 안내한다")
	var lb: Button = o[2].lobby_button
	assert_true(absf(lb.position.x + lb.size.x * 0.5 - 540.0) < 0.5, "다시하기가 없으면 그만하기가 가운데로 온다")
	assert_eq(lb.position.y, 1540.0, "줄(세로 위치)은 그대로")
	await _close(o[0])


func test_RESULT_can_again_below_entry_fee_until_money_runs_out() -> void:
	# 입장금(최소 보유금)이 모자라도 이미 들어온 방에서는 보유금이 0 이 될 때까지 계속할 수 있다.
	var cheapest := Rooms.cheapest_entry()
	var lv3 := Rooms.by_id("lv3")
	assert_true(cheapest < int(lv3["money"]), "전제: 3단계 방의 입장금이 가장 싼 방보다 크다")
	var o := await _open(_p(_lose(), -800, cheapest + 1, "lv3"), cheapest + 1)
	assert_true(o[2].can_again and o[2].again_button.visible, "입장금 미만이어도 다시하기 가능")
	assert_eq(o[2].all_in_label.text, "", "방을 나가라는 안내가 없다")
	assert_eq(o[2].lobby_button.position.x, 24.0, "그만하기는 왼쪽 절반")
	await _close(o[0])
	# 가장 싼 방 입장금 미만(파산 팝업이 뜨는 구간)이어도 보유금이 남아 있으면 다시하기는 가능하다. 팝업은 그대로 뜬다.
	o = await _open(_p(_lose(), -800, cheapest - 1, "lv3"), cheapest - 1)
	assert_true(o[2].can_again and o[2].again_button.visible, "1,000냥 미만이어도 0 이 아니면 다시하기 가능")
	assert_not_null(o[1].bankrupt_popup, "파산 팝업(충전)은 지금처럼 뜬다")
	await _close(o[0])
	o = await _open(_p(_lose(), -800, 0, "lv3"), 0)
	assert_false(o[2].can_again, "보유금이 0 이면 다시하기 불가")
	assert_true(o[2].all_in_label.text.contains("방을 나가야"), "보유금이 0 이면 방을 나가야 한다고 안내")
	await _close(o[0])


func test_RESULT_long_amount_keeps_all_digits() -> void:
	var big := 123456789012
	var o := await _open(_p(_win(), big, big))
	var s: Control = o[2]
	assert_eq(s.delta_label.text, "+123,456,789,012냥", "금액을 줄여 쓰지 않는다")
	assert_true(s.delta_label.get_theme_font_size("font_size") >= 72, "72 아래로 줄이지 않는다")
	assert_true(s.delta_label.get_theme_font_size("font_size") < 94, "길면 94 에서 줄인다")
	await _close(o[0])


func test_RESULT_bankrupt_flow_preserved() -> void:
	var o := await _open(_p(_lose(), -30000, 0, "lv1", true), 0)
	assert_not_null(o[1].bankrupt_popup, "보유금이 0 이면 파산 팝업")
	await _close(o[0])


func test_RESULT_pose_follows_outcome() -> void:
	var room := Rooms.by_id("lv3")
	var base := "res://assets/avatars/results/ui/%s_" % str(room["character"])
	var o := await _open(_p(_win(), 800, 30800, "lv3"))
	assert_eq(o[2].portrait.texture.resource_path, base + "player_win.webp", "내가 이기면 상대의 패배 포즈")
	await _close(o[0])
	o = await _open(_p(_lose(), -800, 29200, "lv3"))
	assert_eq(o[2].portrait.texture.resource_path, base + "player_lose.webp", "내가 지면 상대의 승리 포즈")
	await _close(o[0])
	o = await _open(_p(_nagari(), 0, 30000, "lv3"))
	assert_eq(o[2].portrait.texture.resource_path, str(room["portrait"]), "나가리는 소개 그림")
	await _close(o[0])


func test_RESULT_every_character_has_both_poses() -> void:
	for r in Rooms.all():
		for state in ["player_win", "player_lose"]:
			var path := "res://assets/avatars/results/ui/%s_%s.webp" % [str(r["character"]), state]
			assert_true(ResourceLoader.exists(path), "%s 결과 그림 %s" % [str(r["name"]), state])
			var tex: Texture2D = load(path)
			assert_true(tex != null and tex.get_width() == 512 and tex.get_height() == 512, "512 정사각 %s" % path)


func test_RESULT_all_pose_mapping_sign_independence_and_fallback() -> void:
	var o := await _open(_p(_win(), -123, 30000))
	var screen: Control = o[2]
	for room in Rooms.all():
		var base := "res://assets/avatars/results/ui/%s_" % room["character"]
		for pair in [[_win(),-123,"player_win"],[_lose(),123,"player_lose"]]:
			screen.setup({"result":pair[0],"delta":pair[1],"balance":30000,"room":room})
			assert_eq(screen.portrait.texture.resource_path,base+pair[2]+".webp", "금액 부호가 반대여도 result.winner 기준")
			assert_eq(screen.portrait.stretch_mode,TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
			var face: Array = screen._pose_layout[room["character"]][pair[2]]["face_rect"]
			var face_rect := Rect2(float(face[0]),float(face[1]),float(face[2]),float(face[3]))
			assert_true(Rect2(screen.portrait_clip.position,screen.portrait_clip.size).encloses(face_rect),"얼굴이 마스킹 영역 안")
			screen.setup({"result":_nagari(),"delta":-123,"balance":30000,"room":room})
			assert_eq(screen.portrait.texture.resource_path,str(room["portrait"]),"나가리는 소개 아바타")
	var missing := Rooms.by_id("lv1").duplicate()
	missing["character"] = "missing_pose"
	screen.setup({"result":_win(),"delta":123,"balance":30000,"room":missing})
	assert_eq(screen.portrait.texture.resource_path,str(missing["portrait"]),"결과 포즈가 없으면 같은 상대 소개 그림")
	await _close(o[0])


func test_RESULT_face_clear_of_text_and_not_cut_above_panel() -> void:
	# 모든 캐릭터·승/패에서 얼굴이 글씨(제목·금액·상대 이름·대사) 오른쪽에 있고, 크기는 포즈 설정 그대로이며,
	# 그림이 초록 영역 안에서만 보이고 정산 패널과 사이가 비지 않는다.
	var poses: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/avatars/results/display.json"))["poses"]
	for r in Rooms.all():
		for case in [[_win(), "player_win"], [_lose(), "player_lose"]]:
			var room_id: String = str(r["id"])
			var o := await _open(_p(case[0], 12000345, 30000, room_id))
			var s: Control = o[2]
			var tag := "%s/%s" % [room_id, case[1]]
			var info: Dictionary = poses[str(r["character"])][case[1]]
			var want: Array = info["rect"]
			var face: Array = info["face_rect"]
			var origin: Vector2 = s.portrait_clip.position + s.portrait.position
			var face_center := origin + (Vector2(float(face[0]) + float(face[2]) * 0.5, float(face[1]) + float(face[3]) * 0.5) - Vector2(float(want[0]), float(want[1])))
			assert_true(face_center.distance_to(Vector2(760.0, 407.0)) < 0.5, "%s 얼굴 중심이 모든 캐릭터에서 같은 자리여야 함 (%s)" % [tag, str(face_center)])
			assert_true(absf(s.portrait.size.x - float(want[2])) < 0.5, "%s 크기 유지" % tag)
			var text_right := 0.0
			for lab in [s.title_label, s.delta_label, s.opponent_name_label, s.opponent_line_label, s.perspective_label]:
				if lab.visible:
					text_right = maxf(text_right, lab.position.x + lab.get_minimum_size().x)
			assert_true(face_center.x - float(face[2]) * 0.5 >= text_right + 8.0, "%s 얼굴이 글씨에 가림 (얼굴 왼쪽 %.0f / 글씨 오른쪽 %.0f)" % [tag, face_center.x - float(face[2]) * 0.5, text_right])
			assert_true(face_center.x + float(face[2]) * 0.5 <= 1080.0, "%s 얼굴이 캔버스 안" % tag)
			var hero: Rect2 = Rect2(s.hero.position, s.hero.size)
			var clip_rect: Rect2 = Rect2(s.portrait_clip.position, s.portrait_clip.size)
			assert_eq(clip_rect, hero, "%s 그림은 초록 영역으로 자른다(삐져나오지 않음)" % tag)
			assert_true(clip_rect.end.y >= s.panel.position.y + 36.0, "%s 아래가 정산 패널의 보이는 윗변까지 이어짐" % tag)
			assert_true(clip_rect.encloses(Rect2(face_center - Vector2(float(face[2]), float(face[3])) * 0.5, Vector2(float(face[2]), float(face[3])))), "%s 얼굴이 초록 영역 안" % tag)
			await _close(o[0])


# ---------------------------------------------------------------- 승리·패배 대사

func _shown(label: Label) -> String:
	return label.text.replace("\n", " ").trim_prefix("“").trim_suffix("”")


func test_RESULT_line_follows_outcome() -> void:
	var room := Rooms.by_id("lv1")
	var cases := [
		["내가 이김 → 상대 패배 대사", _win(), room["lose_lines"]],
		["내가 짐 → 상대 승리 대사", _lose(), room["win_lines"]],
		["중도 포기(내 패배) → 상대 승리 대사", {"type": "forfeit", "winner": 1, "points": 7, "base": 7, "items": {}, "multipliers": {}}, room["win_lines"]],
	]
	for cs in cases:
		var o := await _open(_p(cs[1], 0, 1000))
		var s: Control = o[2]
		var seen := {}
		for i in 40:  # 완전 무작위라 여러 번 보면 풀 안의 대사가 여러 가지 나온다
			s.setup(_p(cs[1], 0, 1000))
			var t := _shown(s.opponent_line_label)
			assert_true((cs[2] as Array).has(t), "%s: '%s' 는 해당 대사 풀의 문장" % [cs[0], t])
			seen[t] = true
		assert_true(seen.size() >= 2, "%s: 10개 중 무작위로 고른다(%d가지)" % [cs[0], seen.size()])
		assert_true(s.opponent_line_label.visible)
		await _close(o[0])
	var n := await _open(_p(_nagari(), 0, 1000))
	assert_eq(_shown(n[2].opponent_line_label), str(room["signature_line"]), "나가리는 기존 대표 대사")
	await _close(n[0])


func test_RESULT_line_falls_back_to_signature() -> void:
	for strip in ["missing", "empty"]:
		var room := Rooms.by_id("lv1").duplicate(true)
		if strip == "missing":
			room.erase("win_lines")
			room.erase("lose_lines")
		else:
			room["win_lines"] = []
			room["lose_lines"] = []
		for result in [_win(), _lose()]:
			var o := await _open({"result": result, "delta": 0, "balance": 1000, "all_in": false, "room": room})
			assert_eq(_shown(o[2].opponent_line_label), str(room["signature_line"]), "%s 이면 대표 대사로 되돌아간다" % strip)
			await _close(o[0])


func test_RESULT_all_lines_fit_two_lines() -> void:
	var font_size := 40  # assets/result_screen/layout.json opponent_line
	var width := 500.0
	for r in Rooms.all():
		for key in ["win_lines", "lose_lines"]:
			for line in r[key]:
				var wrapped := UI.wrap_words("“%s”" % line, font_size, width)
				assert_true(wrapped.split("\n").size() <= 2, "%s %s 가 두 줄을 넘는다: '%s'" % [r["id"], key, line])


## 패널 그림(784×261)의 코너 꽃·꽃봉오리·소용돌이 장식은 모서리에서 가로 약 80px, 세로 약 90px 까지 온다.
## 고정되는 모서리 영역이 그보다 작으면 장식 아래쪽이 가장자리와 함께 늘어나 보인다.
func test_RESULT_panel_corners_cover_the_ornaments_so_nothing_stretches() -> void:
	var o := await _open(_p(_win(), 800, 30800))
	var s: Control = o[2]
	assert_true(s.panel.patch_margin_left >= 80 and s.panel.patch_margin_right >= 80, "좌우 고정 영역이 장식 폭 이상: %d" % s.panel.patch_margin_left)
	assert_true(s.panel.patch_margin_top >= 90 and s.panel.patch_margin_bottom >= 90, "위아래 고정 영역이 장식 높이 이상: %d" % s.panel.patch_margin_top)
	var m: Dictionary = _layers()["settlement_panel"]["nine_patch"]["destination_margins"]
	assert_eq(s.panel.patch_margin_left, int(m["left"]), "레이아웃 계약의 값을 따른다")
	assert_eq(s.panel.patch_margin_top, int(m["top"]))
	await _close(o[0])


## 버튼 그림은 버튼 크기(504×290)와 같은 크기로 만들어 두었다 — 화면에서 늘리거나 줄이지 않으니 늘어나 보이지 않는다.
## 그만하기는 초록(청록), 확인 · 다시하기는 붉은색.
func test_RESULT_button_art_fits_without_stretch_and_quit_is_green() -> void:
	var o := await _open(_p(_win(), 800, 30800))
	var s: Control = o[2]
	var again_tex: Texture2D = load("res://assets/result_screen/ui/primary_button.webp")
	var quit_tex: Texture2D = load("res://assets/result_screen/ui/lobby_button.webp")
	assert_eq(Vector2(again_tex.get_size()), s.again_button.size, "확인·다시하기 그림 크기 = 버튼 크기(늘리지 않는다)")
	assert_eq(Vector2(quit_tex.get_size()), s.lobby_button.size, "그만하기 그림 크기 = 버튼 크기")
	# 몸통 한가운데(글자 자리) 색: 확인 · 다시하기는 붉고, 그만하기는 초록 쪽이다.
	var a: Color = again_tex.get_image().get_pixel(252, 150)
	var q: Color = quit_tex.get_image().get_pixel(252, 150)
	assert_true(a.r > a.g * 1.8 and a.r > a.b * 1.8, "확인 · 다시하기는 붉은색: %s" % str(a))
	assert_true(q.g > q.r * 1.3 and q.b > q.r, "그만하기는 초록(청록): %s" % str(q))
	await _close(o[0])


func test_RESULT_skeleton_all_characters_and_outcomes() -> void:
	var o := await _open(_p(_nagari(), 0, 30800))
	var screen: Control = o[2]
	for room in Rooms.all():
		for outcome in [_win(), _lose(), _nagari()]:
			screen.setup({"result": outcome, "delta": 0, "balance": 30000, "room": room})
			var rig: CharacterPortrait = screen.portrait_animation
			var state := "player_win" if outcome.winner == 0 else ("player_lose" if outcome.winner > 0 else "")
			assert_eq(rig.character_id, room.character)
			assert_eq(rig.pose_variant, state)
			assert_eq(rig.mesh.texture, screen.portrait.texture)
			assert_true(rig.playing and rig.visible)
			assert_true(rig.blink_enabled, "결과 화면에서만 눈 깜빡임 사용")
			assert_eq(rig.mesh.material, rig.blink_material)
			var variant_key := "intro" if state.is_empty() else state
			assert_true(CharacterPortrait.BLINK_LAYOUT.data.poses[room.character].has(variant_key), "모든 포즈의 눈 위치 또는 감은 눈 상태 명시")
			assert_eq(rig.elapsed, 0.0, "포즈 전환은 처음부터 재생")
			rig._process(0.8)
			assert_true(absf(rig.torso.rotation) > 0.001, "결과 초상의 뼈가 움직인다")
			assert_eq(rig.get_parent(), screen.portrait, "기존 클리핑과 얼굴 배치 유지")
			assert_eq(rig.mesh.uv[-1], screen.portrait.texture.get_size())
	screen.setup({"result": _nagari(), "delta": 0, "balance": 30000, "room": {}})
	assert_false(screen.portrait_animation.playing)
	assert_false(screen.portrait_animation.is_processing())
	assert_false(screen.portrait_clip.visible)
	var missing: Dictionary = Rooms.by_id("lv1").duplicate()
	missing["character"] = "missing_result_art"
	screen.setup({"result": _win(), "delta": 0, "balance": 30000, "room": missing})
	assert_true(screen.portrait_animation.playing)
	assert_eq(screen.portrait_animation.character_id, "min_jun")
	assert_eq(screen.portrait_animation.pose_variant, "")
	await _close(o[0])


func test_RESULT_blink_closes_reopens_and_resets_without_touching_bones() -> void:
	var o := await _open(_p(_win(), 800, 30800))
	var rig: CharacterPortrait = o[2].portrait_animation
	rig.set_process(false)
	var rest := rig.head.transform
	rig._blink_wait = 0.0
	rig._advance_blink(0.0)
	rig._advance_blink(0.08)
	assert_true(rig.blink_amount > 0.99, "짧게 눈을 감는다")
	assert_eq(rig.head.transform, rest, "깜빡임은 뼈 움직임과 독립적")
	rig._advance_blink(0.13)
	assert_eq(rig.blink_amount, 0.0, "눈을 다시 뜬다")
	assert_true(rig._blink_wait >= 3.0 and rig._blink_wait <= 5.2)
	rig._blink_wait = 0.0
	rig._advance_blink(0.0)
	rig._advance_blink(0.08)
	rig.set_playing(false)
	assert_eq(rig.blink_amount, 0.0, "정지 시 눈을 뜬 원본으로 복귀")
	assert_eq(rig.blink_material.get_shader_parameter("blink"), 0.0)
	rig.set_blink_enabled(false)
	assert_null(rig.mesh.material, "비활성화 시 원본 렌더 유지")
	await _close(o[0])


func test_RESULT_requested_blink_exclusions_use_player_outcome() -> void:
	var excluded := {
		"sun_hee": [0, 1], "jin_chef": [0, 1], "park_boss": [0, 1],
		"bae_gentleman": [0, 1, -1], "hong_player": [0, 1], "yoon_madam": [0, 1],
		"choi_master": [0, 1], "wang_queen": [0, 1, -1], "na_rocker": [0],
	}
	var o := await _open(_p(_win(), 800, 30800))
	var screen: Control = o[2]
	var removed := 0
	for room in Rooms.all():
		for outcome in [_win(), _lose(), _nagari()]:
			screen.setup({"result": outcome, "delta": 0, "balance": 30800, "room": room})
			var rig: CharacterPortrait = screen.portrait_animation
			rig.set_process(false)
			var key := "intro" if outcome.winner < 0 else ("player_win" if outcome.winner == 0 else "player_lose")
			var should_disable: bool = excluded.get(room.character, []).has(outcome.winner)
			var originally_open: bool = not CharacterPortrait.BLINK_LAYOUT.data.poses[room.character][key].is_empty()
			assert_eq(rig._has_open_eyes, originally_open and not should_disable, "%s %s" % [room.character, key])
			rig._blink_wait = 0.0
			rig._blink_time = -1.0
			rig._advance_blink(0.0)
			rig._advance_blink(0.08)
			if should_disable:
				removed += 1
				assert_eq(rig.blink_amount, 0.0)
				assert_eq(rig.blink_material.get_shader_parameter("eye_left"), Vector4.ZERO)
				assert_eq(rig.blink_material.get_shader_parameter("eye_right"), Vector4.ZERO)
			elif originally_open:
				assert_true(rig.blink_amount > 0.99, "요청하지 않은 포즈는 계속 깜빡임")
			assert_true(rig.playing, "몸과 머리 애니메이션 유지")
	assert_eq(removed, 19)
	await _close(o[0])
