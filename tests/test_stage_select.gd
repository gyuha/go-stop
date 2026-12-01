extends "res://tests/test_case.gd"
## 상대(방) 선택 화면의 배치: assets/stage_select/layout.json(1080×1920 기준)을 그대로 따른다.

const K := 1.0 / 1.5  # 1080 기준 → 720 캔버스


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _layout() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://assets/stage_select/layout.json"))


func _layer(id: String) -> Dictionary:
	for l in _layout()["layers"]:
		if l["id"] == id:
			return l
	return {}


## 720×1280 캔버스 크기 부모 안에서 선택 화면을 연다.
func _open(balance: int = 80000) -> Array:
	var save := SaveService.new()
	save.root = "user://tests/stage_%d/" % balance
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	save.delete("profile.json")
	save.delete("match.json")
	var holder := Control.new()
	holder.size = Vector2(720, 1280)
	_tree().root.add_child(holder)
	var a: App = load("res://meta/app.tscn").instantiate()
	a.autostart = false
	holder.add_child(a)
	a.configure(save)
	a.boot()
	a.wallet.profile["balance"] = balance
	a.go("lobby")
	await _tree().process_frame
	return [a, holder]


func _close(parts: Array) -> void:
	(parts[1] as Node).queue_free()
	await _tree().process_frame


func _near(r: Rect2, x: float, y: float, w: float, h: float, tol: float = 0.7) -> bool:
	return absf(r.position.x - x * K) < tol and absf(r.position.y - y * K) < tol and absf(r.size.x - w * K) < tol and absf(r.size.y - h * K) < tol


func test_STAGE_layout_follows_layout_json() -> void:
	var p := await _open()
	var s = p[0].current
	assert_true(is_equal_approx(s.stage.scale.x, 720.0 / 1080.0), "720×1280 에서 2/3 배")
	assert_true(is_equal_approx(s.dim.color.a, float(_layer("dim")["opacity"])), "덮개 alpha")
	assert_eq(s.dim.color.to_html(false), "000000")
	for pair in [["wallet", s.balance_label], ["detail_name", s.detail_name], ["point_value", s.point_value], ["entry_value", s.entry_value]]:
		var l: Dictionary = _layer(pair[0])
		assert_true(_near((pair[1] as Control).get_global_rect(), l["x"], l["y"], l["width"], l["height"]), "%s %s" % [pair[0], str((pair[1] as Control).get_global_rect())])
	var sl := _layer("start_button")
	assert_true(_near(s.start_button.get_global_rect(), sl["x"], sl["y"], sl["width"], sl["height"]), "시작 버튼")
	var d := _layer("detail_panel")
	assert_true(_near(s.detail_panel.get_global_rect(), d["x"], d["y"], d["width"], d["height"]), "상세 패널")
	var dp := _layer("detail_portrait")
	assert_true(_near(s.detail_portrait.get_global_rect(), dp["x"], dp["y"], dp["width"], dp["height"]), "상세 초상(패널 위로 걸침)")
	assert_true(s.detail_portrait.get_global_rect().position.y < s.detail_panel.get_global_rect().position.y, "초상이 패널 위로 걸쳐 있다")
	await _close(p)


func test_STAGE_card_geometry() -> void:
	var p := await _open()
	var s = p[0].current
	var chars: Array = _layout()["characters"]
	assert_eq(chars.size(), 15)
	for c in chars:
		var card: CharacterCard = s.room_buttons[c["id"]]
		var cr: Dictionary = c["content_rect"]
		var g := card.get_global_rect()
		# 스크롤 0 이면 카드 위치 = 레이아웃 값(뷰포트 안 y 는 그대로)
		assert_true(_near(g, cr["x"], cr["y"], cr["width"], cr["height"], 1.0), "%s 카드 %s vs %s" % [c["id"], str(g), str(cr)])
		assert_eq(card.room["id"], c["id"])
		assert_eq(card.name_label.text, c["name"])
	assert_eq(s.grid.columns, 3)
	await _close(p)


func test_STAGE_grid_viewport_and_scroll_thumb() -> void:
	var p := await _open()
	var s = p[0].current
	var gv: Dictionary = _layout()["grid"]
	assert_eq(int(gv["columns"]), 3)
	assert_eq(int(gv["gap"]), 18)
	assert_true(_near(s.scroll.get_global_rect(), 90, 490, 900, 625), "그리드 뷰포트")
	assert_true(s.scroll.clip_contents, "뷰포트 밖은 잘린다")
	assert_true(absf(s.grid.get_combined_minimum_size().y - float(gv["content_height"])) < 1.0, "내용 높이 %s" % str(s.grid.get_combined_minimum_size().y))
	var track := _layer("scroll_track")
	var thumb := _layer("scroll_thumb")
	assert_true(_near(s.scroll_track.get_global_rect(), track["x"], track["y"], track["width"], track["height"]), "금색 막대 트랙")
	assert_true(absf(s.scroll_thumb.size.y - float(thumb["height"])) < 6.0, "막대 길이 = 뷰포트/내용 비율 (%s vs %s)" % [str(s.scroll_thumb.size.y), str(thumb["height"])])
	assert_eq(s.scroll_thumb.position.y, 512.0, "맨 위에서 막대도 맨 위")
	s.scroll.scroll_vertical = 100000
	await _tree().process_frame
	await _tree().process_frame
	assert_true(s.scroll_thumb.position.y > 512.0 + 300.0, "스크롤하면 막대가 따라 내려간다: %s" % str(s.scroll_thumb.position.y))
	assert_true(s.scroll_thumb.position.y + s.scroll_thumb.size.y <= 1070.5, "막대가 트랙 밖으로 안 나간다")
	await _close(p)


func test_STAGE_detail_panel_states() -> void:
	var p := await _open(80000)
	var s = p[0].current
	s.select("lv7")  # 입장금 80,000 ≤ 80,000
	assert_eq(s.detail_panel.size.y, 480.0, "안 잠긴 상대는 패널 높이 600")
	assert_false(s.deficit_label.visible)
	assert_eq(s.start_button.size, Vector2(820, 260))
	s.select("lv8")  # 160,000 > 80,000
	assert_eq(s.detail_panel.size.y, 530.0, "잠긴 상대는 패널 650")
	assert_true(s.deficit_label.visible)
	assert_true(s.deficit_label.position.y >= 1578.0 and s.deficit_label.position.y + s.deficit_label.size.y <= 1632.0, "부족 금액 줄은 점당 줄 아래, 패널 아래 테두리 위: %s" % str(s.deficit_label.position.y))
	assert_eq(s.start_button.position.y, 1700.0, "시작 버튼은 y=1700")
	assert_eq(s.start_button.size.y, 205.0, "시작 버튼 높이 205")
	s.select("lv1")
	assert_eq(s.detail_panel.size.y, 480.0, "다시 안 잠긴 상대를 고르면 원래대로")
	await _close(p)


func test_STAGE_detail_fields() -> void:
	var p := await _open()
	var s = p[0].current
	for id in ["lv1", "lv5", "lv12"]:
		s.select(id)
		var r := Rooms.by_id(id)
		assert_eq(s.detail_name.text, str(r["name"]))
		assert_eq(s.detail_level.text, "Lv.%d" % int(r["level"]))
		assert_eq(s.detail_archetype.text, str(r["grade"]))
		assert_eq(s.detail_traits.text.replace("\n", " "), str(r["personality"]), "성격(줄바꿈은 띄어쓰기에서만)")
		assert_eq(s.detail_line.text.replace("\n", " "), "“%s”" % r["signature_line"])
		assert_eq(s.point_value.text, "%s냥" % UI.money(int(r["point"])))
		assert_eq(s.entry_value.text, "%s냥" % UI.money(int(r["money"])))
		assert_eq(s.point_label.text, "점당")
		assert_eq(s.entry_label.text, "입장료")
	for t in [s.detail_traits.text, s.detail_line.text]:
		for line in t.split("\n"):
			assert_false(line.begins_with(" ") or line.ends_with(" "), "줄 끝에 공백이 없다")
	assert_true(s.detail_scroll is ScrollContainer and s.detail_traits.get_parent().get_parent() == s.detail_scroll, "본문만 스크롤")
	await _close(p)


func test_STAGE_deficit_and_disabled_start() -> void:
	var p := await _open(80000)
	var s = p[0].current
	s.select("lv8")
	assert_true(s.start_button.disabled)
	assert_eq(s.start_label.text, "입장금 부족")
	assert_true(is_equal_approx(s.start_button.modulate.a, 0.45), "버튼 불투명도 0.45")
	assert_eq(s.deficit_label.text, "입장금이 80,000냥 모자라요", "160,000 − 80,000")
	s.select("lv15")
	assert_eq(s.deficit_label.text, "입장금이 %s냥 모자라요" % UI.money(15_000_000 - 80000))
	s.select("lv1")
	assert_false(s.start_button.disabled)
	assert_eq(s.start_label.text, "대결 시작")
	assert_eq(s.start_button.modulate.a, 1.0)
	await _close(p)
	var q := await _open(160000)  # 같은 금액이면 입장 가능
	q[0].current.select("lv8")
	assert_false(q[0].current.start_button.disabled, "balance == 입장금 이면 가능")
	assert_false(q[0].current.deficit_label.visible)
	await _close(q)


func test_STAGE_back_and_wallet() -> void:
	var p := await _open(12345)
	var s = p[0].current
	assert_eq(s.balance_label.text, "12,345냥")
	assert_eq(s.back_label.text, "처음으로")
	var b := _layer("back_button")
	assert_true(_near(s.back_button.get_global_rect(), b["x"], b["y"], b["width"], b["height"]), "처음으로는 왼쪽 위")
	assert_true(s.back_button.position.y < s.wallet_panel.position.y, "상단 툴바 아래 보유 카드")
	s.back_button.pressed.emit()
	assert_eq(p[0].current_name, "title")
	await _close(p)


func test_STAGE_runtime_images_small() -> void:
	for f in ["background", "card_frame", "detail_panel", "action_button"]:
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/stage_select/ui/%s.webp" % f))
		assert_not_null(img, "%s 줄인 그림" % f)
		if img == null:
			continue
		var limit := 1700 if f == "background" else 1000
		assert_true(maxi(img.get_width(), img.get_height()) <= limit, "%s 크기 %s" % [f, str(img.get_size())])
	for path in ["res://meta/lobby.gd", "res://meta/character_card.gd"]:
		var t := FileAccess.get_file_as_string(path)
		assert_false(t.contains("stage_select/card_frame") or t.contains("stage_select/detail_panel") or t.contains("stage_select/action_button") or t.contains("stage_select/background"), "%s 가 원본 그림을 직접 읽는다" % path)
