class_name PopupBase
extends Control
## 팝업 공통: 어두운 배경 + 청록 패널·은은한 같은 계열 테두리·기존 화면과 같은 붉은 금장 버튼·반응형 스크롤.
## 선택하면 chosen(value) 를 낸다. 테스트는 buttons[i].pressed.emit() 으로 합성 입력을 넣는다.

signal chosen(value: Variant)

const PANEL_WIDTH := 580.0
const CHOICE_HEIGHT := 96.0
const CHOICE_FONT := 30

var buttons: Array[Button] = []
var values: Array = []
var panel: PanelContainer
var title_label: Label
var texts: Array = []  # 본문 Label 들

var _box: VBoxContainer
var content_scroll: ScrollContainer
var _layout_pending := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.panel_style())
	center.add_child(panel)
	content_scroll = ScrollContainer.new()
	content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	content_scroll.custom_minimum_size.x = PANEL_WIDTH
	panel.add_child(content_scroll)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 22)
	_box.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_scroll.add_child(_box)
	resized.connect(_schedule_layout)
	_box.minimum_size_changed.connect(_schedule_layout)


func clear_content() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	buttons.clear()
	values.clear()
	texts.clear()
	title_label = null
	content_scroll.scroll_vertical = 0
	_schedule_layout()


func add_title(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.set_meta("dialog_font", UiTheme.FONT_TITLE)
	l.add_theme_font_size_override("font_size", UiTheme.FONT_TITLE)
	l.add_theme_color_override("font_color", UiTheme.TEXT)
	l.add_theme_color_override("font_outline_color", UiTheme.OUTLINE)
	l.add_theme_constant_override("outline_size", 0)
	_box.add_child(l)
	if title_label == null:
		title_label = l
	return l


func add_text(text: String, color: Color = UiTheme.TEXT, size: int = UiTheme.FONT_NORMAL) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.set_meta("dialog_font", size)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", UiTheme.OUTLINE)
	l.add_theme_constant_override("outline_size", 0)
	_box.add_child(l)
	texts.append(l)
	return l


## 직접 만든 컨트롤을 본문에 세로로 이어 붙인다(메뉴 팝업의 설정 줄 등).
func add_control(c: Control) -> void:
	_box.add_child(c)


func add_card_image(card: Card, scale: float = 1.6) -> TextureRect:
	var t := TextureRect.new()
	t.texture = CardView.texture_for(card)
	t.set_meta("skin_card_filename", "51.webp" if card.is_bomb_dummy() else "%02d.webp" % (card.id + 1))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = CardView.SIZE * scale
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_box.add_child(t)
	return t


## 붉은 금장 버튼 하나(세로로 쌓임). kind: "green" | "red" | "neutral"
func add_choice(text: String, value: Variant, icon: Texture2D = null, kind: String = "green") -> Button:
	var b := _make_button(text, value, kind)
	if icon != null:
		b.icon = icon
		b.expand_icon = true
	_box.add_child(b)
	return b


## 버튼 여러 개를 가로 한 줄로(예: 아니요 | 예). 버튼 순서 = items 순서. items: [{text, value, kind}]
func add_choice_row(items: Array) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_box.add_child(row)
	var out: Array = []
	for it in items:
		var b := _make_button(it["text"], it["value"], it.get("kind", "green"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		out.append(b)
	return out


## 버튼 없이 큰 카드를 탭해서 고르는 줄(바닥 선택). 각 카드가 버튼이다. value = card.id
func add_card_choices(cards: Array, scale: float = 1.75) -> Array:
	var row := HBoxContainer.new()
	row.set_meta("card_row", true)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	_box.add_child(row)
	var out: Array = []
	for c in cards:
		var b := Button.new()
		b.icon = CardView.texture_for(c)
		b.set_meta("skin_card_filename", "51.webp" if c.is_bomb_dummy() else "%02d.webp" % (c.id + 1))
		b.expand_icon = true
		b.custom_minimum_size = CardView.SIZE * scale
		b.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		var value: int = c.id
		b.pressed.connect(func() -> void: chosen.emit(value))
		row.add_child(b)
		buttons.append(b)
		values.append(value)
		out.append(b)
	return out


func _make_button(text: String, value: Variant, kind: String) -> Button:
	var b := Button.new()
	b.text = text
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(0, CHOICE_HEIGHT)
	b.set_meta("kind", kind)
	b.set_meta("dialog_font", CHOICE_FONT)
	b.add_theme_font_size_override("font_size", CHOICE_FONT)
	b.add_theme_color_override("font_color", UiTheme.DIALOG_BUTTON_TEXT)
	b.add_theme_color_override("font_hover_color", UiTheme.DIALOG_BUTTON_TEXT)
	b.add_theme_color_override("font_pressed_color", UiTheme.DIALOG_BUTTON_TEXT)
	b.add_theme_color_override("font_focus_color", UiTheme.DIALOG_BUTTON_TEXT)
	b.add_theme_color_override("font_hover_pressed_color", UiTheme.DIALOG_BUTTON_TEXT)
	b.add_theme_color_override("font_disabled_color", UiTheme.TEXT_DIM)
	b.add_theme_color_override("font_outline_color", UiTheme.OUTLINE)
	b.add_theme_constant_override("outline_size", 2)
	b.add_theme_stylebox_override("normal", UiTheme.dialog_button_style(kind, "normal"))
	b.add_theme_stylebox_override("hover", UiTheme.dialog_button_style(kind, "hover"))
	b.add_theme_stylebox_override("pressed", UiTheme.dialog_button_style(kind, "pressed"))
	b.add_theme_stylebox_override("focus", UiTheme.dialog_button_style(kind, "focus"))
	b.add_theme_stylebox_override("disabled", UiTheme.dialog_button_style(kind, "disabled"))
	b.pressed.connect(func() -> void: chosen.emit(value))
	buttons.append(b)
	values.append(value)
	return b


## 팝업에 보이는 모든 글(제목·본문·버튼). 테스트용.
func all_text() -> String:
	var parts: Array = []
	if title_label != null:
		parts.append(title_label.text)
	for t in texts:
		parts.append(t.text)
	for b in buttons:
		parts.append(b.text)
	return " | ".join(parts)


## 서브클래스가 data 로 내용을 채운다.
func open(_data: Variant) -> void:
	pass


func _ready() -> void:
	_schedule_layout()


func _schedule_layout() -> void:
	if not is_inside_tree() or _layout_pending:
		return
	_layout_pending = true
	_layout_content.call_deferred()


## 긴 내용은 글씨를 줄이지 않고 본문·선택지를 함께 스크롤한다.
func _layout_content() -> void:
	# 배치 중 발생한 minimum_size_changed는 같은 배치를 다시 예약하지 않는다.
	if not is_inside_tree() or size.x <= 0 or size.y <= 0:
		_layout_pending = false
		return
	var width := minf(660.0, size.x - 40.0)
	var content_width := maxf(width - 56.0, 200.0)
	var font_scale := clampf(size.x / 720.0, 0.85, 1.1)
	_box.custom_minimum_size.x = content_width
	content_scroll.custom_minimum_size.x = content_width
	for n in _box.find_children("*", "Control", true, false):
		if n.has_meta("dialog_font"):
			var font_size := roundi(float(n.get_meta("dialog_font")) * font_scale)
			# 먼저 최종 크기를 계산해 크기 변경 신호가 반복되는 것을 막는다.
			if n is Button and n.has_meta("kind") and n.get_parent() is HBoxContainer and n.text.length() <= 12 and n.size.x > 0:
				var font: Font = n.get_theme_font("font")
				while font_size > 22 and font.get_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > n.size.x - 96:
					font_size -= 1
			if n.get_theme_font_size("font_size") != font_size:
				n.add_theme_font_size_override("font_size", font_size)
		if n is Button and n.has_meta("kind"):
			n.custom_minimum_size.y = CHOICE_HEIGHT * font_scale
	for row in _box.get_children():
		if row.has_meta("card_row"):
			var count := row.get_child_count()
			var card_width := minf(178.5, (content_width - 18.0 * (count - 1)) / maxf(count, 1))
			for card in row.get_children():
				card.custom_minimum_size = Vector2(card_width, card_width * CardView.SIZE.y / CardView.SIZE.x)
	var height := minf(_box.get_combined_minimum_size().y, maxf(size.y - 96.0, 200.0))
	content_scroll.custom_minimum_size.y = height
	_layout_pending = false


func add_card_preview(cards: Array) -> void:
	var row := HBoxContainer.new()
	row.set_meta("card_row", true)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	_box.add_child(row)
	for card in cards:
		var image := TextureRect.new()
		image.texture = CardView.texture_for(card)
		image.set_meta("skin_card_filename", "51.webp" if card.is_bomb_dummy() else "%02d.webp" % (card.id + 1))
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.custom_minimum_size = CardView.SIZE * 1.35
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(image)
