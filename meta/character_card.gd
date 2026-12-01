class_name CharacterCard
extends Button
## 선택 화면의 카드 한 칸(디자인 좌표 288×350, assets/stage_select/layout.json):
## 틀·Lv 배지·초상·이름·점당, 선택하면 금색 테두리. 입장금이 모자라면 틀·초상·글자를 흐리게(0.45) 하고 "잠김"을 보인다.
## 잠긴 카드도 탭해서 살펴볼 수 있다.

const CARD_SIZE := Vector2(288, 350)
const FRAME_PATH := "res://assets/stage_select/ui/card_frame.webp"
const LOCKED_ALPHA := 0.45
const GOLD := Color("f8cc45")
const SELECTION_SHADER := preload("res://game/shaders/character_card_selection.gdshader")
const CREAM := Color("fff3cc")

var room: Dictionary
var locked := false
var selected := false
var frame: TextureRect
var portrait: TextureRect
var portrait_animation: CharacterPortrait
var outline: TextureRect
var level_label: Label
var name_label: Label
var stake_label: Label
var lock_label: Label
var selection_badge: Panel
var selection_label: Label


func setup(r: Dictionary) -> void:
	room = r
	custom_minimum_size = CARD_SIZE
	size = CARD_SIZE
	flat = true
	mouse_filter = Control.MOUSE_FILTER_PASS  # 스크롤 컨테이너 안에서 터치 드래그가 부모로 전달되게 한다
	focus_mode = Control.FOCUS_NONE
	frame = _picture(load(FRAME_PATH), Rect2(0, 0, 288, 350))
	# Same texture, rect and contain transform: no separate rectangular border.
	outline = _picture(frame.texture, Rect2(frame.position, frame.size))
	var selection_material := ShaderMaterial.new()
	selection_material.shader = SELECTION_SHADER
	outline.material = selection_material
	level_label = _label("Lv.%d" % int(r["level"]), 26, Rect2(24, 10, 66, 40))
	portrait = _picture(load(r["avatar"]), Rect2(18, 48, 252, 228))
	portrait_animation = CharacterPortrait.attach(portrait, str(r["character"]))
	name_label = _label(str(r["name"]), 34, Rect2(12, 263, 264, 44))
	stake_label = _label("", 24, Rect2(12, 298, 264, 34))
	lock_label = _label("잠김", 22, Rect2(204, 12, 60, 36))
	lock_label.visible = false
	selection_badge = Panel.new()
	selection_badge.position = Vector2(94, 12)
	selection_badge.size = Vector2(106, 36)
	selection_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = GOLD
	badge_style.set_corner_radius_all(10)
	selection_badge.add_theme_stylebox_override("panel", badge_style)
	add_child(selection_badge)
	selection_label = _label("선택", 24, Rect2(94, 12, 106, 36))
	selection_label.add_theme_color_override("font_color", Color("163e34"))
	selection_label.add_theme_constant_override("outline_size", 0)
	_apply_outline()


func _picture(tex: Texture2D, rect: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = rect.position
	t.size = rect.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t


func _label(text: String, font: int, rect: Rect2) -> Label:
	var l := Label.new()
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", CREAM)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", 5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func set_locked(on: bool) -> void:
	locked = on
	stake_label.text = ("입장 %s냥" % UI.money(int(room["money"]))) if on else ("점당 %s냥" % UI.money(int(room["point"])))
	stake_label.add_theme_font_size_override("font_size", UI.fit_font_size(stake_label.text, 24, 14, stake_label.size.x - 36))  # 큰 금액이 틀 밖으로 나가지 않게
	var a := LOCKED_ALPHA if on else 1.0
	for c in [frame, portrait, name_label, stake_label]:
		(c as CanvasItem).modulate.a = a
	lock_label.visible = on


func set_selected(on: bool) -> void:
	selected = on
	if portrait_animation != null:
		portrait_animation.set_playing(on)
	_apply_outline()


## 원본 금색 윤곽만 강조한다. 잠긴 카드도 선택 윤곽은 흐려지지 않는다.
func _apply_outline() -> void:
	outline.visible = selected
	selection_badge.visible = selected
	selection_label.visible = selected
