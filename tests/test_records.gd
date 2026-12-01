extends "res://tests/test_case.gd"
## 전적 화면(meta/stats.gd): assets/records_screen/layout.json 배치, 실제 저장 통계, 상대별 기록.

const K := 1.0 / 1.5  # 1080 기준 → 720 캔버스


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _layout() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://assets/records_screen/layout.json"))


func _layer(id: String) -> Dictionary:
	for l in _layout()["layers"]:
		if l["id"] == id:
			return l
	return {}


## stats 를 지정해 전적 화면을 연다. 720×1280 캔버스 크기의 부모 안에 둔다.
func _open(stats: Dictionary) -> Array:
	var save := SaveService.new()
	save.root = "user://tests/records/"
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
	var st: Dictionary = a.wallet.profile["stats"]
	for k in stats:
		st[k] = stats[k]
	a.go("stats")
	await _tree().process_frame
	return [a, holder]


func _close(parts: Array) -> void:
	(parts[1] as Node).queue_free()
	await _tree().process_frame


func _all_text(node: Node) -> String:
	var out := []
	for l in node.find_children("*", "Label", true, false):
		out.append(l.text)
	return "\n".join(out)


func test_REC_values_from_profile() -> void:
	var p := await _open({"games": 38, "wins": 19, "losses": 19, "nagari": 0, "best_go": 2, "max_win": 1600, "won_total": 12800, "lost_total": 9400, "by_room": {}})
	var s = p[0].current
	assert_eq(s.balance_label.text, "%s냥" % UI.money(p[0].wallet.balance), "보유 금액")
	assert_eq(s.labels["balance_label"].text, "보유 금액")
	assert_eq(s.games_label.text, "38판")
	assert_eq(s.outcomes_label.text, "19승  19패  0나가리")
	assert_eq(s.winrate_value.text, "50%")
	assert_eq(s.labels["winrate_label"].text, "승률")
	assert_eq(s.best_go_label.text, "최고 2고")
	assert_eq(s.max_win_label.text, "최대 획득 1,600냥")
	assert_eq(s.won_total_label.text, "총 획득 12,800냥")
	assert_eq(s.lost_total_label.text, "총 손실 9,400냥")
	assert_eq(s.labels["opponents_title"].text, "상대별 기록")
	await _close(p)
	var q := await _open({"games": 3, "wins": 1, "losses": 2, "nagari": 0, "best_go": 0, "max_win": 0, "won_total": 0, "lost_total": 0, "by_room": {}})
	assert_eq(q[0].current.winrate_value.text, "33%", "1/3 은 %.0f%% 로 반올림")
	await _close(q)


func test_REC_zero_games_no_division() -> void:
	var p := await _open({"games": 0, "wins": 0, "losses": 0, "nagari": 0, "best_go": 0, "max_win": 0, "won_total": 0, "lost_total": 0, "by_room": {}})
	var s = p[0].current
	assert_eq(s.winrate_value.text, "0%", "판이 없으면 승률 0%")
	assert_eq(s.games_label.text, "0판")
	assert_eq(s.max_win_label.text, "최대 획득 0냥")
	assert_eq(s.won_total_label.text, "총 획득 0냥")
	assert_eq(s.lost_total_label.text, "총 손실 0냥")
	await _close(p)


func test_REC_opponent_rows_in_room_order() -> void:
	var by := {"lv3": {"games": 5, "wins": 3}, "lv1": {"games": 33, "wins": 16}}
	var p := await _open({"games": 38, "wins": 19, "by_room": by})
	var rows: Array = p[0].current.rows_box.get_children().map(func(l: Label) -> String: return l.text)
	assert_eq(rows, ["%s  33판 16승" % Rooms.by_id("lv1")["name"], "%s  5판 3승" % Rooms.by_id("lv3")["name"]], "방 순서(레벨순)로, 기록 있는 상대만")
	await _close(p)


func test_REC_empty_text() -> void:
	var p := await _open({"games": 0, "by_room": {}})
	var rows: Array = p[0].current.rows_box.get_children()
	assert_eq(rows.size(), 1)
	assert_eq((rows[0] as Label).text, "아직 기록이 없어요")
	await _close(p)


func test_REC_rows_scroll_all() -> void:
	var by := {}
	for r in Rooms.all():
		by[r["id"]] = {"games": 2, "wins": 1}
	var p := await _open({"games": 30, "by_room": by})
	var s = p[0].current
	assert_eq(s.rows_box.get_child_count(), 15, "15명 모두 행이 있다")
	assert_true(s.rows_scroll is ScrollContainer)
	assert_true(s.rows_box.get_combined_minimum_size().y > s.rows_scroll.size.y, "내용이 보이는 높이보다 길어 스크롤된다")
	var c: Dictionary = _layout()["data_binding"]["opponent_rows"]["container"]
	assert_eq(s.rows_scroll.size, Vector2(float(c["width"]), s.ROWS_HEIGHT), "스크롤 영역은 layout.json 컨테이너의 위치·폭, 높이는 늘린 값")
	assert_true(s.rows_scroll.size.y > float(c["height"]), "목록이 레이아웃 팩보다 길게 보인다")
	var panel_in: Rect2 = Rect2(s.panel.position, s.panel.size)
	var rows_rect: Rect2 = Rect2(s.rows_scroll.position, s.rows_scroll.size)
	assert_true(rows_rect.end.y <= panel_in.end.y - 60.0, "목록이 패널 테두리 안쪽에 들어 있다 (목록 아래 %.0f / 패널 아래 %.0f)" % [rows_rect.end.y, panel_in.end.y])
	assert_true(rows_rect.end.x <= panel_in.end.x - 60.0 and rows_rect.position.x >= panel_in.position.x + 60.0)
	var bar: VScrollBar = s.rows_scroll.get_v_scroll_bar()
	assert_true(bar.custom_minimum_size.x >= 16.0, "스크롤 막대가 굵다")
	var grab: StyleBoxFlat = bar.get_theme_stylebox("grabber")
	assert_true(grab.bg_color.r > 0.9 and grab.bg_color.g > 0.7 and grab.bg_color.b < 0.4, "손잡이는 눈에 띄는 금색")
	await _close(p)


func test_REC_back_top_left_to_title() -> void:
	var p := await _open({"games": 0})
	var s = p[0].current
	assert_eq(p[0].current_name, "stats")
	var r: Rect2 = s.back_button.get_global_rect()
	assert_true(r.position.y < 150.0 * K and r.position.x < 100.0 * K, "왼쪽 위에 있다: %s" % str(r))
	assert_true(_near_rect(r, 35, 30, 290, 97), "크기·위치 %s" % str(r))
	var h: Rect2 = s.heading.get_global_rect()
	assert_true(r.position.x >= h.position.x + h.size.x * 0.85 or r.end.y <= h.position.y + 22.0 * K, "제목 그림과 겹치지 않는다")
	for b in s.find_children("*", "Button", true, false):
		if b != s.back_button:
			assert_ne((b as Button).text, "돌아가기", "아래쪽 돌아가기 버튼은 없다")
	assert_true(r.get_center().y < 800.0 * K, "패널 아래가 아니다")
	s.back_button.pressed.emit()
	assert_eq(p[0].current_name, "title", "처음(타이틀) 화면으로 돌아간다")
	await _close(p)


func test_REC_title_to_records_and_back_round_trip() -> void:
	var p := await _open({"games": 0})
	var a: App = p[0]
	a.go("title")
	a.current.stats_button.pressed.emit()
	assert_eq(a.current_name, "stats", "타이틀의 전적 버튼으로 들어온다")
	a.current.back_button.pressed.emit()
	assert_eq(a.current_name, "title", "돌아가면 타이틀 — 선택 화면이 아니다")
	await _close(p)


func _near_rect(r: Rect2, x: float, y: float, w: float, h: float, tol: float = 0.8) -> bool:
	return absf(r.position.x - x * K) < tol and absf(r.position.y - y * K) < tol and absf(r.size.x - w * K) < tol and absf(r.size.y - h * K) < tol


func test_REC_layout_follows_layout_json() -> void:
	var p := await _open({"games": 1, "by_room": {}})
	var s = p[0].current
	assert_true(is_equal_approx(s.stage.scale.x, 720.0 / 1080.0))
	for pair in [["heading", s.heading], ["stats_panel", s.panel]]:  # 돌아가기는 왼쪽 위로 옮겼다(test_REC_back_top_left_to_title)
		var l: Dictionary = _layer(pair[0]).duplicate()
		if pair[0] == "stats_panel":
			l["height"] = s.PANEL_HEIGHT  # 패널(테두리)은 아래 공간을 써서 레이아웃 팩보다 길다
		var r: Rect2 = (pair[1] as Control).get_global_rect()
		assert_true(absf(r.position.x - float(l["x"]) * K) < 0.6 and absf(r.position.y - float(l["y"]) * K) < 0.6, "%s 위치 %s" % [pair[0], str(r.position)])
		assert_true(absf(r.size.x - float(l["width"]) * K) < 0.6 and absf(r.size.y - float(l["height"]) * K) < 0.6, "%s 크기 %s" % [pair[0], str(r.size)])
	var dl := _layer("background_dim")
	assert_true(is_equal_approx(s.dim.color.a, float(dl["opacity"])), "배경을 어둡게 하는 덮개 alpha")
	assert_eq(s.dim.color.to_html(false), "000000")
	assert_eq(s.labels["back_label"].text, "돌아가기")
	var gv: Rect2 = s.games_label.get_global_rect()
	assert_true(absf(gv.position.y - float(_layer("games_value")["y"]) * K) < 0.6, "값 Label 위치")
	await _close(p)


func test_REC_no_sample_numbers() -> void:
	var p := await _open({"games": 0, "wins": 0, "losses": 0, "nagari": 0, "best_go": 0, "max_win": 0, "won_total": 0, "lost_total": 0, "by_room": {}})
	var text := _all_text(p[0].current)
	for sample in ["38", "19승", "50%", "1,600", "민준  33판", "나 로커  5판"]:
		assert_false(text.contains(sample), "미리보기 값 '%s' 이 화면에 남아 있다" % sample)
	await _close(p)


func test_REC_runtime_images_small() -> void:
	for l in _layout()["layers"]:
		if l["type"] != "image":
			continue
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/records_screen/ui/%s.webp" % l["id"]))
		assert_not_null(img, "%s 줄인 그림" % l["id"])
		if img == null:
			continue
		var limit := 1700 if l["id"] == "background" else 1250
		assert_true(maxi(img.get_width(), img.get_height()) <= limit, "%s 크기 %s" % [l["id"], str(img.get_size())])
	assert_false(FileAccess.get_file_as_string("res://meta/stats.gd").contains("records_screen/stats_panel"), "원본 직접 참조 금지")
