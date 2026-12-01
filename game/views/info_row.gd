class_name InfoRow
extends Control
## 정보줄: 이름/보유 냥, 선 태그, 흔들기 종·뻑 연기 횟수, 점수 상자.

var tag_label: Label
var name_label: Label
var sub_label: Label
var bell_icon: TextureRect
var bell_label: Label
var puff_icon: TextureRect
var puff_label: Label
var score_label: Label


func _init() -> void:
	size = Vector2(LayoutSpec.CANVAS.x, LayoutSpec.INFO_H)
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_label = Label.new()
	tag_label.text = "선"
	tag_label.position = Vector2(4, 4)
	tag_label.add_theme_font_size_override("font_size", UiTheme.FONT_SMALL)
	tag_label.add_theme_color_override("font_color", UiTheme.TEXT)
	tag_label.add_theme_stylebox_override("normal", UiTheme.tag_style(UiTheme.TAG_DEALER))
	tag_label.visible = false
	add_child(tag_label)
	name_label = _text(Vector2(8, 0), UiTheme.FONT_BIG, UiTheme.TEXT)
	# 한 줄(46px)에 이름과 보조 글을 나란히 둔다. 두 줄로 쌓으면 겹친다.
	sub_label = _text(Vector2(8, 12), UiTheme.FONT_SMALL, UiTheme.TEXT_DIM)
	bell_icon = _icon("res://assets/ui/icon_bell.webp", Vector2(440, 5))
	bell_label = _text(Vector2(478, 4), UiTheme.FONT_NORMAL, UiTheme.TEXT)
	puff_icon = _icon("res://assets/ui/icon_puff.webp", Vector2(520, 5))
	puff_label = _text(Vector2(560, 4), UiTheme.FONT_NORMAL, UiTheme.TEXT)
	score_label = Label.new()
	score_label.position = Vector2(607, 0)
	score_label.size = Vector2(106, LayoutSpec.INFO_H)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score_label.add_theme_font_size_override("font_size", UiTheme.FONT_BIG)
	score_label.add_theme_color_override("font_color", UiTheme.GOLD)
	score_label.add_theme_stylebox_override("normal", UiTheme.box_style())
	add_child(score_label)


func _text(pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", UiTheme.OUTLINE)
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _icon(path: String, pos: Vector2) -> TextureRect:
	var t := TextureRect.new()
	if ResourceLoader.exists(path):
		t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = pos
	t.size = Vector2(34, 36)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t


## title: 내 줄이면 보유 냥, 상대 줄이면 이름. sub: 작은 보조 글(상대 손패 장수 등).
func show_state(title: String, sub: String, is_dealer: bool, score: int, shake: int, ppuk: int) -> void:
	name_label.text = title
	sub_label.text = sub
	tag_label.visible = is_dealer
	name_label.position.x = 46.0 if is_dealer else 8.0
	# 보조 글은 이름 오른쪽 끝에서 시작한다(이름 길이에 맞춰 이동).
	var font := name_label.get_theme_default_font()
	var name_w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.FONT_BIG).x if font != null else 0.0
	sub_label.position.x = name_label.position.x + name_w + 14.0
	score_label.text = "%d점" % score
	bell_label.text = str(shake)
	puff_label.text = str(ppuk)
