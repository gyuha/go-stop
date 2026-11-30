class_name TopBar
extends Control
## 상단 바: 레벨 · 점당 금액 · N판째 · 메뉴(오른쪽).

var level_label: Label
var point_label: Label
var game_label: Label
var menu_button: Button


func _init() -> void:
	size = Vector2(LayoutSpec.CANVAS.x, LayoutSpec.TOPBAR_H)
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := ColorRect.new()
	bar.color = UiTheme.BAR
	bar.size = size
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	level_label = _label(Vector2(20, 8))
	point_label = _label(Vector2(190, 8))
	game_label = _label(Vector2(380, 8))
	menu_button = Button.new()
	menu_button.text = "메뉴"
	menu_button.flat = true
	menu_button.position = Vector2(598, 2)
	menu_button.size = Vector2(116, 44)
	menu_button.add_theme_font_size_override("font_size", UiTheme.FONT_NORMAL)
	menu_button.add_theme_color_override("font_color", UiTheme.TEXT)
	add_child(menu_button)


func _label(pos: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", UiTheme.FONT_NORMAL)
	l.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func setup(room: Dictionary, game_no: int) -> void:
	level_label.text = "레벨%d" % int(room.get("level", 1))
	point_label.text = "점" + UiTheme.money_text(int(room.get("point", 10)))
	game_label.text = "%d판째" % maxi(game_no, 1)
