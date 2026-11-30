class_name CompletedSetBadges
extends Control
## 완성된 족보를 획득패 윗부분에 표시한다. 영역 안에서 줄바꿈하고 아래 끝은 고정한다.

const ORDER := ["samgwang", "bisamgwang", "sagwang", "ogwang", "godori", "hongdan", "cheongdan", "chodan"]
const HEIGHT := 26.0
const GAP := 4.0
const OVERLAP := 9.0
const COLORS := {"hongdan": Color("f0988a"), "cheongdan": Color("83c7e5"), "chodan": Color("96cc9e")}


func setup(keys: Array, available_width: float) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 110
	var x := 0.0
	var y := 0.0
	for key in ORDER:
		if not keys.has(key):
			continue
		var label := Label.new()
		label.name = key
		label.text = ComboCatalog.LABELS[key]
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 15)
		label.add_theme_color_override("font_color", Color("fff2d1"))
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		label.add_theme_constant_override("shadow_offset_y", 1)
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.024, 0.118, 0.106, 0.24)
		box.border_color = COLORS.get(key, Color("e5c779"))
		box.set_border_width_all(2)
		box.set_corner_radius_all(3)
		box.content_margin_left = 5
		box.content_margin_right = 5
		label.add_theme_stylebox_override("normal", box)
		add_child(label)
		var w := maxf(54.0, label.get_combined_minimum_size().x)
		if x > 0.0 and x + w > available_width:
			x = 0.0
			y += HEIGHT + GAP
		label.position = Vector2(x, y)
		label.size = Vector2(w, HEIGHT)
		x += w + GAP
	size = Vector2(available_width, y + HEIGHT if get_child_count() > 0 else 0.0)
