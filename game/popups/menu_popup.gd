extends PopupBase
## 메뉴: 설정(첫 화면 설정과 같은 6개) + 계속하기(초록) / 나가기(빨강, 패배 처리).
## 버튼 순서 [계속하기, 나가기]. value = "continue" | "leave". 설정을 바꾸면 setting_changed(key, value) 를 낸다.
## open(data): data 가 null 이면 설정 없이 예전 모양, {"settings": {키: 값}} 이면 설정 줄을 보여 준다.

signal setting_changed(key: String, value: Variant)

const GOLD := Color("f8cc45")
const TRACK := Color("163c3d")
const CREAM := Color("fff3cc")
const ROW_HEIGHT := 58.0
const LABEL_WIDTH := 150.0
const SELECT_ON := Color("f8cc45")
const SELECT_OFF := Color("1d4b4c")

## 항목 → 이름, 고를 수 있는 값들(첫 화면 설정과 같은 값·같은 순서의 이름)
const CHOICES := {
	"vibration": {"name": "진동", "options": [["켜짐", true], ["꺼짐", false]]},
	"floor_shake": {"name": "바닥 흔들림", "options": [["켜짐", true], ["꺼짐", false]]},
	"speed": {"name": "게임 속도", "options": [["보통", "normal"], ["빠름", "fast"]]},
	"tap_mode": {"name": "카드 내기", "options": [["탭 후 탭", "double"], ["한 번 탭", "single"]]},
}
const SLIDERS := {"bgm": "배경음악", "sfx": "효과음"}

var sliders: Dictionary = {}  # 키 → HSlider
var value_labels: Dictionary = {}  # 키 → Label (슬라이더 값 %)
var choice_buttons: Dictionary = {}  # 키 → [Button, Button]
var skin_preview_buttons: Dictionary = {}  # skin key → full preview click target
var _settings: Dictionary = {}


func open(data: Variant) -> void:
	clear_content()
	sliders.clear()
	value_labels.clear()
	choice_buttons.clear()
	skin_preview_buttons.clear()
	var options_only: bool = data is Dictionary and data.get("options_only", false)
	add_title("옵션" if options_only else "메뉴")
	if data is Dictionary and data.has("settings"):
		_settings = data["settings"]
		_add_settings()
	if options_only:
		add_choice("닫기", "continue", null, "green")
		return
	add_text("나가면 이번 판은 패배로 처리돼요.", UiTheme.TEXT_DIM)
	add_choice("계속하기", "continue", null, "green")
	add_choice("나가기 (패배 처리)", "leave", null, "red")


func _add_settings() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	for key in SLIDERS:
		box.add_child(_slider_row(key))
	for key in CHOICES:
		box.add_child(_choice_row(key))
	add_control(box)
	_add_skin_picker()


func _row(name: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	var l := Label.new()
	l.text = name
	l.custom_minimum_size = Vector2(LABEL_WIDTH, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", UiTheme.FONT_NORMAL)
	l.add_theme_color_override("font_color", UiTheme.TEXT)
	row.add_child(l)
	return row


func _slider_row(key: String) -> HBoxContainer:
	var row := _row(str(SLIDERS[key]))
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size = Vector2(0, 40)
	s.add_theme_stylebox_override("slider", _flat(TRACK, 7, 14.0))  # 막대 굵기 = 세로 여백 합(14px)
	s.add_theme_stylebox_override("grabber_area", _flat(GOLD, 7, 14.0))
	s.add_theme_stylebox_override("grabber_area_highlight", _flat(GOLD, 7, 14.0))
	var knob := _knob_texture()
	for ic in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(ic, knob)
	s.focus_mode = Control.FOCUS_NONE
	row.add_child(s)
	var v := Label.new()
	v.custom_minimum_size = Vector2(76, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v.add_theme_font_size_override("font_size", UiTheme.FONT_NORMAL)
	v.add_theme_color_override("font_color", CREAM)
	row.add_child(v)
	s.set_value_no_signal(float(_settings.get(key, 0.0)))  # 열 때 값을 채우면서는 저장하지 않는다
	v.text = "%d%%" % roundi(s.value * 100.0)
	s.value_changed.connect(func(x: float) -> void:
		v.text = "%d%%" % roundi(x * 100.0)
		setting_changed.emit(key, x))
	sliders[key] = s
	value_labels[key] = v
	return row


func _choice_row(key: String) -> HBoxContainer:
	var info: Dictionary = CHOICES[key]
	var row := _row(str(info["name"]))
	var btns: Array = []
	for opt in info["options"]:
		var b := Button.new()
		b.text = str(opt[0])
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, ROW_HEIGHT - 6.0)
		b.add_theme_font_size_override("font_size", UiTheme.FONT_NORMAL)
		var value: Variant = opt[1]
		b.pressed.connect(func() -> void:
			_select(key, value)
			setting_changed.emit(key, value))
		row.add_child(b)
		btns.append(b)
	choice_buttons[key] = btns
	_select(key, _settings.get(key))
	return row


## 고른 값 쪽 버튼을 금색으로, 나머지는 어둡게 보여 준다.
func _select(key: String, value: Variant) -> void:
	var opts: Array = CHOICES[key]["options"]
	var btns: Array = choice_buttons[key]
	for i in btns.size():
		var on: bool = opts[i][1] == value
		var b: Button = btns[i]
		b.set_pressed_no_signal(on)
		var st := _flat(SELECT_ON if on else SELECT_OFF, 12)
		for name in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(name, st)
		var col := Color("2a1a00") if on else CREAM
		for name in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(name, col)


## 지금 고른 값(테스트용).
func selected_value(key: String) -> Variant:
	if key == "card_skin":
		var keys := CardSkinService.SKINS.keys()
		for i in keys.size():
			if choice_buttons[key][i].button_pressed:
				return keys[i]
		return null
	var opts: Array = CHOICES[key]["options"]
	var btns: Array = choice_buttons[key]
	for i in btns.size():
		if (btns[i] as Button).button_pressed:
			return opts[i][1]
	return null


static func _flat(color: Color, radius: int, height: float = 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.content_margin_top = height * 0.5
	s.content_margin_bottom = height * 0.5
	return s


## 손잡이 원. 정적 캐시를 두면 종료할 때 리소스가 남았다는 오류가 나서(린트 실패) 팝업마다 만든다.
static func _knob_texture() -> ImageTexture:
	var img := Image.create(40, 40, false, Image.FORMAT_RGBA8)
	for y in 40:
		for x in 40:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(20, 20))
			img.set_pixel(x, y, Color(CREAM, clampf(20.0 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _add_skin_picker() -> void:
	add_text("카드 디자인 · 선택하면 바로 적용돼요")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	var skin_buttons: Array = []
	choice_buttons["card_skin"] = skin_buttons
	for key in CardSkinService.SKINS:
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var preview_button := Button.new()
		preview_button.custom_minimum_size.y = 84
		preview_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		preview_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		preview_button.toggle_mode = true
		preview_button.disabled = not CardSkinService.available(key)
		preview_button.tooltip_text = str(CardSkinService.SKINS[key]) + " 선택"
		for state in ["normal", "pressed", "disabled"]:
			preview_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for state in ["hover", "hover_pressed", "focus"]:
			preview_button.add_theme_stylebox_override(state, _flat(Color(1, 1, 1, 0.08), 8))
		var previews := HBoxContainer.new()
		previews.mouse_filter = Control.MOUSE_FILTER_IGNORE
		previews.alignment = BoxContainer.ALIGNMENT_CENTER
		for filename in ["01.webp", "06.webp", "29.webp"]:
			var image := TextureRect.new()
			image.mouse_filter = Control.MOUSE_FILTER_IGNORE
			image.texture = CardSkinService.texture(key, filename)
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			image.custom_minimum_size = Vector2(54, 84)
			previews.add_child(image)
		preview_button.add_child(previews)
		previews.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.add_child(preview_button)
		skin_preview_buttons[key] = preview_button
		preview_button.pressed.connect(_choose_skin.bind(key))
		var button := Button.new()
		button.text = CardSkinService.SKINS[key]
		button.toggle_mode = true
		button.custom_minimum_size.y = 48
		button.add_theme_font_size_override("font_size", 22)
		button.disabled = not CardSkinService.available(key)
		if button.disabled:
			button.text += " (준비 중)"
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(_choose_skin.bind(key))
		box.add_child(button)
		skin_buttons.append(button)
		grid.add_child(box)
	add_control(grid)
	_select_skin(CardSkinService.normalize(_settings.get("card_skin")))


func _choose_skin(key: String) -> void:
	if not CardSkinService.available(key):
		return
	_select_skin(key)
	setting_changed.emit("card_skin", key)


func _select_skin(value: String) -> void:
	var keys := CardSkinService.SKINS.keys()
	var btns: Array = choice_buttons["card_skin"]
	for i in btns.size():
		var button: Button = btns[i]
		var selected: bool = keys[i] == value
		button.set_pressed_no_signal(selected)
		skin_preview_buttons[keys[i]].set_pressed_no_signal(selected)
		button.text = ("✓ " if selected else "") + str(CardSkinService.SKINS[keys[i]]) + (" (준비 중)" if button.disabled else "")
