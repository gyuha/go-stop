extends Control
## 타이틀: 시작 · 전적. 실제 돈을 걸 수 없다는 고지를 항상 보인다(docs/10 §5).
## 좁은 세로는 layout.json(1080×1920 기준), 넓은 화면은 반응형 배치를 쓴다. 개별 ui/ 원본 비율은 유지한다.

const LAYOUT_PATH := "res://assets/title_screen/menu_v2/layout.json"
const IMAGE_DIR := "res://assets/title_screen/ui/"
const DESIGN := Vector2(1080, 1920)
const LABEL_OUTLINE := 6
## 설정은 게임 안 [메뉴]에서만 바꾼다. 레이아웃 팩(layout.json)에는 설정 버튼 층이 있지만 만들지 않는다.
const HIDDEN_LAYERS := ["settings_button", "settings_label"]

var app: App
var start_button: Button
var options_button: Button
var options_popup: PopupBase
var stats_button: Button
var stage: Control  # 1080×1920 기준 좌표계. 화면에 맞춰 균등 확대·가운데 정렬한다.
var background: TextureRect
var characters: Array[TextureRect] = []  # z 순서대로
var character_animations: Dictionary = {}  # 캐릭터 id → CharacterPortrait
var logo: TextureRect
var labels: Dictionary = {}  # 층 id → Label
var _built := false
var _visual_nodes: Dictionary = {}
var _layers: Dictionary = {}
var title_layout_mode := "portrait"
var hero_rect := Rect2()
var character_visible_rects: Dictionary = {}
var character_face_widths: Dictionary = {}
var _character_balance: Dictionary = {}
var _clips: Dictionary = {}  # 사각형 문자열 → 자르기 Control


func build_ui() -> void:
	if _built:
		return
	_built = true
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))
	var layers: Array = config["layers"]
	_character_balance = config["character_balance"]["profiles"]
	for layer in layers:
		_layers[layer["id"]] = layer
	layers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["z"]) < int(b["z"]))
	stage = Control.new()
	stage.size = DESIGN
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for layer in layers:
		if layer["id"] == "background":
			background = _image(layer)
			background.set_anchors_preset(Control.PRESET_FULL_RECT)
			background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			add_child(background)
	add_child(stage)
	var buttons := {}
	for layer in layers:
		if str(layer["id"]) in HIDDEN_LAYERS:
			continue
		match str(layer["type"]):
			"image":
				if layer["id"] == "background":
					continue
				if layer.has("action"):
					buttons[layer["id"]] = _button(layer)
					_visual_nodes[layer["id"]] = buttons[layer["id"]]
				else:
					var tr := _image(layer)
					_place(tr, layer)
					_visual_nodes[layer["id"]] = tr
					if str(layer["id"]) == "title_logo":
						logo = tr
					elif layer.get("clipping") is Dictionary:
						characters.append(tr)
						var rig := CharacterPortrait.attach(tr, str(layer["id"]))
						character_animations[layer["id"]] = rig
						rig.motion_strength = 0.7
						rig.set_playing(true)
			"text":
				var l := _text(layer)
				labels[layer["id"]] = l
				_visual_nodes[layer["id"]] = l
				var owner_id := str(layer["id"]).replace("_label", "_button")
				if buttons.has(owner_id):
					buttons[owner_id].add_child(l)
					l.position -= buttons[owner_id].position  # 버튼 안쪽 좌표로
				else:
					stage.add_child(l)
	start_button = buttons["start_button"]
	stats_button = buttons["stats_button"]
	start_button.pressed.connect(func() -> void: app.go("lobby"))
	stats_button.pressed.connect(func() -> void: app.go("stats"))
	options_button = Button.new()
	options_button.text = "옵션 · 카드 디자인"
	options_button.add_theme_font_size_override("font_size", 22)
	options_button.position = Vector2(16, 16)
	options_button.size = Vector2(225, 52)
	options_button.pressed.connect(_open_options)
	add_child(options_button)
	resized.connect(_fit)
	_fit()


## 세로 화면만 지원한다. 좁은 세로는 기존 메뉴 배치, 넓은 세로는 가용 폭을 사용한다.
## 배경만 cover이며 인물/로고/버튼은 원본 비율을 유지한다.
func _fit() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var ratio := size.x / size.y
	title_layout_mode = "wide_portrait" if ratio > 0.68 and ratio < 1.0 else "portrait"
	var design := DESIGN
	if title_layout_mode == "wide_portrait":
		design = Vector2(DESIGN.y * ratio, DESIGN.y)
	stage.size = design
	var k := minf(size.x / design.x, size.y / design.y)
	stage.scale = Vector2(k, k)
	stage.position = (size - design * k) * 0.5
	# 메뉴의 기본 좌표/글꼴을 복원한 뒤 공통 인물 균형 배치를 적용한다.
	for c in _clips.values():
		c.position = Vector2(0, 510)
		c.size = Vector2(1080, 900)
		c.clip_contents = false
	for id in _visual_nodes:
		var l: Dictionary = _layers[id]
		if l.has("font_size"):
			(labels[id] as Label).add_theme_font_size_override("font_size", int(l["font_size"]))
		_rect(id, Rect2(float(l["x"]), float(l["y"]), float(l["width"]), float(l["height"])))
	hero_rect = Rect2(60, 535, design.x - 120, 850)
	if title_layout_mode == "portrait":
		var sb: Dictionary = _layers["stats_button"]
		var sl: Dictionary = _layers["stats_label"]
		var bx := (design.x - float(sb["width"])) * 0.5  # 설정 버튼이 없으니 전적 버튼을 가운데로
		_rect("stats_button", Rect2(bx, float(sb["y"]), float(sb["width"]), float(sb["height"])))
		_rect("stats_label", Rect2(bx + float(sl["x"]) - float(sb["x"]), float(sl["y"]), float(sl["width"]), float(sl["height"])))
		_compose_characters()
		return
	var w := design.x
	_rect("title_logo", Rect2((w - 780) / 2, 75, 780, 380))
	_rect("subtitle", Rect2(60, 460, w - 120, 55))
	hero_rect = Rect2(60, 535, w - 120, 850)
	var zone := minf(1100, w - 180)
	var left := (w - zone) / 2
	_rect("start_button", Rect2(left, 1400, zone, 260))
	_rect("start_label", Rect2(left + zone * 0.16, 1483, zone * 0.68, 95))
	var secondary := (zone - 50) / 2
	var sx := (w - secondary) * 0.5  # 전적 버튼 하나를 가운데에
	_rect("stats_button", Rect2(sx, 1680, secondary, 130))
	_rect("stats_label", Rect2(sx + 25, 1718, secondary - 50, 62))
	_rect("disclaimer", Rect2(90, 1820, w - 180, 95))
	labels["disclaimer"].add_theme_font_size_override("font_size", 28)
	_compose_characters()


## PNG의 투명 여백과 포즈 대신 머리카락 부피를 제외한 얼굴 폭으로 배율을 맞춘다.
## 몸의 알파 유효 영역만 hero 안으로 옮기며 원본 그림을 자르지 않는다.
func _compose_characters() -> void:
	var unit := minf(hero_rect.size.y * 0.146, hero_rect.size.x * 0.13)
	for id in _character_balance:
		var profile: Dictionary = _character_balance[id]
		var side := unit * float(profile["depth"]) / float(profile["face_width"])
		var head: Array = profile["face_center"]
		var anchor: Array = profile["anchor"]
		var position := hero_rect.position + hero_rect.size * Vector2(anchor[0], anchor[1]) - Vector2(head[0], head[1]) * side
		var bounds: Array = profile["visible_bounds"]
		var offset := Vector2(bounds[0], bounds[1]) * side
		var extent := Vector2(bounds[2], bounds[3]) * side
		position.x = clampf(position.x, hero_rect.position.x - offset.x, hero_rect.end.x - offset.x - extent.x)
		position.y = clampf(position.y, hero_rect.position.y - offset.y, hero_rect.end.y - offset.y - extent.y)
		_rect(id, Rect2(position, Vector2(side, side)))
		character_visible_rects[id] = Rect2(position + offset, extent)
		character_face_widths[id] = unit * float(profile["depth"])


func _rect(id: String, rect: Rect2) -> void:
	var node: Control = _visual_nodes[id]
	var origin := Vector2.ZERO
	if node.get_parent() is Button:
		origin = (node.get_parent() as Control).position
	elif node is TextureRect and node.get_parent() != stage:
		origin = (node.get_parent() as Control).position
	node.position = rect.position - origin
	node.size = rect.size


func _image(layer: Dictionary) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load(IMAGE_DIR + "%s.webp" % layer["id"])
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


## 층의 사각형으로 놓는다. clipping 이 사각형이면 그 사각형 안에서만 보이게 공통 자르기 Control 에 넣는다.
func _place(tr: TextureRect, layer: Dictionary) -> void:
	tr.position = Vector2(float(layer["x"]), float(layer["y"]))
	tr.size = Vector2(float(layer["width"]), float(layer["height"]))
	var clip: Variant = layer.get("clipping")
	if clip is Dictionary:
		var rect := Rect2(float(clip["x"]), float(clip["y"]), float(clip["width"]), float(clip["height"]))
		var key := str(rect)
		if not _clips.has(key):
			var c := Control.new()
			c.position = rect.position
			c.size = rect.size
			c.clip_contents = true
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stage.add_child(c)
			_clips[key] = c
		tr.position -= rect.position
		(_clips[key] as Control).add_child(tr)
	else:
		stage.add_child(tr)


func _button(layer: Dictionary) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.position = Vector2(float(layer["x"]), float(layer["y"]))
	b.size = Vector2(float(layer["width"]), float(layer["height"]))
	var art := _image(layer)
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(art)
	# 눌림 표시: 그림이 따로 없어 어둡게 한다.
	b.button_down.connect(func() -> void: b.modulate = Color(0.78, 0.78, 0.78))
	b.button_up.connect(func() -> void: b.modulate = Color.WHITE)
	stage.add_child(b)
	return b


func _text(layer: Dictionary) -> Label:
	var l := Label.new()
	l.text = str(layer["text"])
	l.position = Vector2(float(layer["x"]), float(layer["y"]))
	l.size = Vector2(float(layer["width"]), float(layer["height"]))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", int(layer["font_size"]))
	l.add_theme_color_override("font_color", Color(str(layer["color"])))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", LABEL_OUTLINE)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func setup(_params: Dictionary) -> void:
	build_ui()


func _open_options() -> void:
	if options_popup != null or app == null:
		return
	options_popup = load("res://game/popups/menu_popup.tscn").instantiate()
	add_child(options_popup)
	options_popup.open({"settings": app.wallet.profile["settings"].duplicate(), "options_only": true})
	options_popup.setting_changed.connect(func(key: String, value: Variant) -> void:
		app.wallet.set_setting(key, value)
		app.apply_settings())
	options_popup.chosen.connect(func(value: Variant) -> void:
		options_popup.queue_free()
		options_popup = null)
