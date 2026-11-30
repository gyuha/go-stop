class_name RechargeMultiplierBadge
extends Control
## Decorative coin, never an independent input target. The value remains a dynamic Label.
const BASE_DIAMETER := 136.0
const MAX_DIAMETER := 196.0
const MAX_WIDTH := 390.0
const CAPSULE_HEIGHT := 112.0
const BASE_FONT := 44
const MIN_FONT := 34
const SAFE_WIDTH := 0.56
const SAFE_HEIGHT := 0.52
const CORNER_CENTER := Vector2(1002.5, 241.5)
# Coin body center measured in the cropped artwork, including transparent/floral margins.
const VISUAL_CENTER := Vector2(597.0 / 1193.0, 547.0 / 1092.0)

var corner_center := CORNER_CENTER
var large_badge_bottom := 274.0
var art: TextureRect
var value_label: Label
var extended: Panel
var multiplier := 1
var capsule := false


func build(texture: Texture2D) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	extended = Panel.new()
	extended.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("f6ce65")
	style.border_color = Color("c6840a")
	style.set_border_width_all(4)
	style.set_corner_radius_all(54)
	style.shadow_color = Color(0.15, 0.06, 0, 0.35)
	style.shadow_size = 5
	extended.add_theme_stylebox_override("panel", style)
	add_child(extended)
	art = TextureRect.new()
	art.texture = texture
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	value_label = Label.new()
	value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value_label.add_theme_font_override("font", load("res://assets/fonts/TmoneyRoundWindExtraBold.otf"))
	value_label.add_theme_color_override("font_color", Color("8c0713"))
	value_label.add_theme_color_override("font_outline_color", Color("fff0a2"))
	value_label.add_theme_constant_override("outline_size", 2)
	value_label.add_theme_color_override("font_shadow_color", Color("c17a16"))
	value_label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(value_label)
	set_multiplier(1, false)


func _width(font_size: int) -> float:
	return value_label.get_theme_font("font").get_string_size(value_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func set_multiplier(value: int, show_badge: bool = true) -> void:
	multiplier = maxi(1, value)
	value_label.text = "×%d" % multiplier
	visible = show_badge
	value_label.visible = show_badge
	var diameter := BASE_DIAMETER
	if multiplier > 10:
		diameter = clampf(ceil(_width(BASE_FONT) / SAFE_WIDTH), BASE_DIAMETER, MAX_DIAMETER)
	var font_size := BASE_FONT
	while font_size > MIN_FONT and _width(font_size) > diameter * SAFE_WIDTH:
		font_size -= 1
	capsule = _width(font_size) > diameter * SAFE_WIDTH
	if capsule:
		size = Vector2(MAX_WIDTH, CAPSULE_HEIGHT)
		art.position = Vector2(8, (CAPSULE_HEIGHT - 64) / 2.0)
		art.size = Vector2(64, 64)
		value_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		value_label.position = Vector2(78, 8)
		value_label.size = Vector2(MAX_WIDTH - 98, CAPSULE_HEIGHT - 16)
		font_size = MIN_FONT
	else:
		size = Vector2(diameter, diameter)
		art.position = Vector2.ZERO
		art.size = size
		value_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		value_label.position = size * Vector2((1.0 - SAFE_WIDTH) / 2.0, (1.0 - SAFE_HEIGHT) / 2.0)
		value_label.size = size * Vector2(SAFE_WIDTH, SAFE_HEIGHT)
	value_label.add_theme_font_size_override("font_size", font_size)
	# Reset after changing text/font: Label minimum-size growth must not escape its assigned area.
	if capsule:
		value_label.size = Vector2(MAX_WIDTH - 98, CAPSULE_HEIGHT - 16)
	else:
		value_label.size = size * Vector2(SAFE_WIDTH, SAFE_HEIGHT)
	extended.visible = capsule
	extended.size = size
	if multiplier <= 10:
		var rendered_art := Vector2(size.x, size.x * 330.0 / 360.0)
		var visual_offset := (size - rendered_art) / 2.0 + rendered_art * VISUAL_CENTER
		position = corner_center - visual_offset
	else:
		# Future wide values stay above the label and inside the 1080px design canvas.
		position = Vector2(1020, large_badge_bottom) - size
