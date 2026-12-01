class_name UI
extends RefCounted
## 메타 화면 공통 위젯 도우미.


static func label(parent: Node, text: String, size: int = 24, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", UiTheme.TEXT)
	l.add_theme_color_override("font_outline_color", UiTheme.OUTLINE)
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l


## 광택 버튼 모양을 입힌다. kind: "green" | "red" | "neutral". 잠긴(disabled) 버튼은 중립 모양으로 바뀐다.
static func style_button(b: Button, kind: String) -> void:
	b.set_meta("kind", kind)
	for st in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(st, UiTheme.button_style(kind))
	b.add_theme_stylebox_override("pressed", UiTheme.button_style(kind, true))
	b.add_theme_stylebox_override("disabled", UiTheme.button_style("neutral"))
	b.add_theme_color_override("font_color", UiTheme.TEXT)
	b.add_theme_color_override("font_hover_color", UiTheme.TEXT)
	b.add_theme_color_override("font_pressed_color", UiTheme.TEXT)
	b.add_theme_color_override("font_disabled_color", UiTheme.TEXT_DIM)
	b.add_theme_color_override("font_outline_color", UiTheme.OUTLINE)
	b.add_theme_constant_override("outline_size", 5)


static func button(parent: Node, text: String, size: int = 28, height: float = 84.0, kind: String = "green") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_size_override("font_size", size)
	style_button(b, kind)
	parent.add_child(b)
	return b


## 세로 배치 기본 틀: 펠트 배경 + 여백 + VBox. VBox 를 돌려준다.
static func page(root: Control) -> VBoxContainer:
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	if ResourceLoader.exists("res://assets/ui/bg_felt.webp"):
		bg.texture = load("res://assets/ui/bg_felt.webp")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	root.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	margin.add_child(box)
	return box


static func money(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## 띄어쓰기에서만 줄을 바꾼다. Godot 자동 줄바꿈은 한글을 글자 중간에서도 끊는다(승부한/다).
static func wrap_words(text: String, font_size: int, width: float) -> String:
	var font: Font = ThemeDB.fallback_font
	if ThemeDB.get_project_theme() != null and ThemeDB.get_project_theme().default_font != null:
		font = ThemeDB.get_project_theme().default_font
	var lines: Array[String] = []
	var line := ""
	for word in text.split(" ", false):
		var tryout := word if line == "" else line + " " + word
		if line != "" and font.get_string_size(tryout, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
			lines.append(line)
			line = word
		else:
			line = tryout
	lines.append(line)
	return "\n".join(lines)


## 글자 크기 max_size 에서 width 에 안 들어가면 min_size 까지 줄인다(그래도 넘치면 min_size 로 둔다).
static func fit_font_size(text: String, max_size: int, min_size: int, width: float) -> int:
	var font: Font = ThemeDB.fallback_font
	if ThemeDB.get_project_theme() != null and ThemeDB.get_project_theme().default_font != null:
		font = ThemeDB.get_project_theme().default_font
	var size := max_size
	while size > min_size and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 2
	return maxi(size, min_size)
