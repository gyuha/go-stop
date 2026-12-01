extends Control
## 전적: 보유 금액, 판 수·승패·승률·최고 고·최대 획득·총 획득·총 손실, 상대별 기록.
## 배치는 assets/records_screen/layout.json(1080×1920 기준)을 읽어 만든다. 값은 실제 저장 통계이고 미리보기 숫자는 쓰지 않는다.

const LAYOUT_PATH := "res://assets/records_screen/layout.json"
const IMAGE_DIR := "res://assets/records_screen/ui/"
const DESIGN := Vector2(1080, 1920)
const ROW_HEIGHT := 90.0
## 돌아가기가 위로 올라가 아래 공간이 비었으므로, 패널(테두리)을 아래로 늘리고 상대별 목록을 그만큼 길게 보인다.
## 레이아웃 팩은 패널 1240·목록 220 이다. 패널은 나인패치라 모서리 꽃 장식은 그대로이고 가운데만 늘어난다.
const PANEL_HEIGHT := 1480.0
const ROWS_HEIGHT := 300.0
const PANEL_PATCH := 170
const SCROLL_WIDTH := 20.0
## 돌아가기는 레이아웃 팩의 아래쪽 큰 버튼 대신 왼쪽 위의 작은 버튼으로 둔다(설정 화면과 같은 크기). 누르면 처음(타이틀) 화면으로.
const BACK_RECT := Rect2(35, 30, 290, 97)
const BACK_LABEL_RECT := Rect2(60, 61, 240, 42)
const BACK_LABEL_FONT := 30
const SAMPLE_ROWS := ["opponent_1", "opponent_2"]  # 미리보기 행 층: 실제 행은 데이터로 만든다

var app: App
var stage: Control
var background: TextureRect
var dim: ColorRect
var heading: TextureRect
var panel: NinePatchRect
var balance_label: Label
var games_label: Label
var outcomes_label: Label
var winrate_value: Label
var best_go_label: Label
var max_win_label: Label
var won_total_label: Label
var lost_total_label: Label
var rows_scroll: ScrollContainer
var rows_box: VBoxContainer
var back_button: Button
var labels: Dictionary = {}  # 층 id → Label
var _layout: Dictionary
var _built := false


func build_ui() -> void:
	if _built:
		return
	_built = true
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_layout = JSON.parse_string(FileAccess.open(LAYOUT_PATH, FileAccess.READ).get_as_text())
	var layers: Array = _layout["layers"]
	layers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["z"]) < int(b["z"]))
	for layer in layers:
		if layer["id"] == "back_button":
			_set_rect(layer, BACK_RECT)
		elif layer["id"] == "stats_panel":
			layer["height"] = PANEL_HEIGHT
		elif layer["id"] == "back_label":
			_set_rect(layer, BACK_LABEL_RECT)
			layer["font_size"] = BACK_LABEL_FONT
	stage = Control.new()
	stage.size = DESIGN
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for layer in layers:  # 화면 전체를 덮는 층은 stage 밖에 둔다(길쭉한 화면에서도 가장자리까지)
		if layer["id"] == "background":
			background = _image(layer)
			background.set_anchors_preset(Control.PRESET_FULL_RECT)
			background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			add_child(background)
		elif layer["id"] == "background_dim":
			dim = ColorRect.new()
			dim.color = Color(str(layer["color"]), float(layer["opacity"]))
			dim.set_anchors_preset(Control.PRESET_FULL_RECT)
			dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(dim)
	add_child(stage)
	var back_art: Dictionary
	for layer in layers:
		match str(layer["type"]):
			"image":
				match str(layer["id"]):
					"background":
						pass
					"back_button":
						back_art = layer
						back_button = _button(layer)
					"stats_panel":
						panel = NinePatchRect.new()
						panel.texture = load(IMAGE_DIR + "stats_panel.webp")
						panel.patch_margin_left = PANEL_PATCH
						panel.patch_margin_right = PANEL_PATCH
						panel.patch_margin_top = PANEL_PATCH
						panel.patch_margin_bottom = PANEL_PATCH
						panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
						_rect(panel, layer)
						stage.add_child(panel)
					_:
						var tr := _image(layer)
						_rect(tr, layer)
						stage.add_child(tr)
						if layer["id"] == "heading":
							heading = tr
			"text":
				if layer["id"] in SAMPLE_ROWS:
					continue
				var l := _text(layer)
				labels[layer["id"]] = l
				if layer["id"] == "back_label":
					back_button.add_child(l)
					l.position -= back_button.position
				else:
					stage.add_child(l)
	balance_label = labels["balance_value"]
	games_label = labels["games_value"]
	outcomes_label = labels["outcomes"]
	winrate_value = labels["winrate_value"]
	best_go_label = labels["best_go"]
	max_win_label = labels["max_win"]
	won_total_label = labels["won_total"]
	lost_total_label = labels["lost_total"]
	_build_rows(_layout["data_binding"]["opponent_rows"]["container"])
	back_button.pressed.connect(func() -> void: app.go("title"))
	resized.connect(_fit)
	_fit()


func _set_rect(layer: Dictionary, r: Rect2) -> void:
	layer["x"] = r.position.x
	layer["y"] = r.position.y
	layer["width"] = r.size.x
	layer["height"] = r.size.y


func _fit() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var k := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	stage.scale = Vector2(k, k)
	stage.position = (size - DESIGN * k) * 0.5


func _image(layer: Dictionary) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load(IMAGE_DIR + "%s.webp" % layer["id"])
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _rect(c: Control, layer: Dictionary) -> void:
	c.position = Vector2(float(layer["x"]), float(layer["y"]))
	c.size = Vector2(float(layer["width"]), float(layer["height"]))


func _button(layer: Dictionary) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	_rect(b, layer)
	var art := _image(layer)
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(art)
	b.button_down.connect(func() -> void: b.modulate = Color(0.78, 0.78, 0.78))
	b.button_up.connect(func() -> void: b.modulate = Color.WHITE)
	stage.add_child(b)
	return b


func _text(layer: Dictionary) -> Label:
	var l := Label.new()
	l.text = str(layer["text"])
	_rect(l, layer)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", int(layer["font_size"]))
	l.add_theme_color_override("font_color", Color(str(layer["color"])))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_rows(container: Dictionary) -> void:
	rows_scroll = ScrollContainer.new()
	rows_scroll.position = Vector2(float(container["x"]), float(container["y"]))
	rows_scroll.size = Vector2(float(container["width"]), ROWS_HEIGHT)
	rows_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_style_scrollbar(rows_scroll.get_v_scroll_bar())
	stage.add_child(rows_scroll)
	rows_box = VBoxContainer.new()
	rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL  # 폭을 스크롤 영역에 맞춘다(최소 폭을 키우면 영역이 커진다)
	rows_box.add_theme_constant_override("separation", 0)
	rows_scroll.add_child(rows_box)


## 스크롤 막대: 어두운 청록 바탕 위에서 잘 보이도록 굵은 금색 손잡이와 어두운 홈을 쓴다.
func _style_scrollbar(bar: VScrollBar) -> void:
	bar.custom_minimum_size.x = SCROLL_WIDTH
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0, 0, 0, 0.38)
	track.set_corner_radius_all(int(SCROLL_WIDTH * 0.5))
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("scroll_focus", track)
	for name in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var g := StyleBoxFlat.new()
		g.bg_color = {"grabber": Color("f8cc45"), "grabber_highlight": Color("ffe27a"), "grabber_pressed": Color("ffffff")}[name]
		g.set_corner_radius_all(int(SCROLL_WIDTH * 0.5))
		bar.add_theme_stylebox_override(name, g)


func _row(text: String) -> Label:
	var proto: Dictionary = {}
	for layer in _layout["layers"]:
		if layer["id"] == SAMPLE_ROWS[0]:
			proto = layer
	var l := _text(proto)
	l.text = text
	l.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func setup(_params: Dictionary) -> void:
	build_ui()
	var st: Dictionary = app.wallet.profile["stats"]
	var games: int = int(st["games"])
	var rate := 0.0 if games == 0 else float(st["wins"]) / float(games) * 100.0
	balance_label.text = "%s냥" % UI.money(app.wallet.balance)
	games_label.text = "%d판" % games
	outcomes_label.text = "%d승  %d패  %d나가리" % [int(st["wins"]), int(st["losses"]), int(st["nagari"])]
	winrate_value.text = "%.0f%%" % rate
	best_go_label.text = "최고 %d고" % int(st["best_go"])
	max_win_label.text = "최대 획득 %s냥" % UI.money(int(st["max_win"]))
	won_total_label.text = "총 획득 %s냥" % UI.money(int(st["won_total"]))
	lost_total_label.text = "총 손실 %s냥" % UI.money(int(st["lost_total"]))
	for c in rows_box.get_children():
		rows_box.remove_child(c)
		c.queue_free()
	var any := false
	for r in Rooms.all():
		var by: Dictionary = st["by_room"].get(r["id"], {})
		if not by.is_empty():
			rows_box.add_child(_row("%s  %d판 %d승" % [r["name"], int(by["games"]), int(by["wins"])]))
			any = true
	if not any:
		rows_box.add_child(_row("아직 기록이 없어요"))
