class_name UiTheme
extends RefCounted
## 화면 전체가 쓰는 색·글자 크기·스타일. 새 색은 여기에만 둔다.

# 바탕·패널
const BG := Color("3d7f80")
const BAR := Color("1a1214")
const PANEL := Color("0f2a2c")
const PANEL_BORDER := Color("41645e")
const DIALOG_BUTTON_TEXT := Color("fff2ce")
const SCORE_BOX := Color("1f4b50")

# 버튼
const GREEN_TOP := Color("7fd35a")
const GREEN := Color("3f9b36")
const GREEN_DARK := Color("2b6d27")
const RED_TOP := Color("f0705f")
const RED := Color("cf3427")
const RED_DARK := Color("8c2018")

# 글자
const TEXT := Color("ffffff")
const TEXT_DIM := Color("b9c9c9")
const GOLD := Color("f6c933")
const YELLOW := Color("ffe14a")
const LOSS := Color("ff5a6e")
const OUTLINE := Color("000000")

# 태그
const TAG_ORANGE := Color("f08a1c")
const TAG_GREEN := Color("6cc04a")
const TAG_RED := Color("c93a3a")
const TAG_BLUE := Color("3f7fd0")
const TAG_DEALER := Color("a42a2a")

# 카드 표시
const MARKER := Color("c9cdd2")  # 같은 월 네 장이 모두 보이는 패(굳은 패)
const MARKER_OPEN := Color("5fd068")  # 같은 월 패가 아직 상대 손·더미에 남아 있을 수 있는 패
const DIM := Color("8c8c8c")
const BADGE_BG := Color("14181a")

const FONT_TITLE := 40
const FONT_BIG := 34
const FONT_NORMAL := 26
const FONT_SMALL := 20

const BORDER_WIDTH := 4
const RADIUS := 22


## 다이얼로그: 어두운 청록 배경과 같은 계열의 낮은 대비 테두리.
static func panel_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL
	s.border_color = PANEL_BORDER
	s.set_border_width_all(2)
	s.set_corner_radius_all(RADIUS)
	s.content_margin_left = 28
	s.content_margin_right = 28
	s.content_margin_top = 28
	s.content_margin_bottom = 28
	s.shadow_color = Color(0, 0, 0, 0.28)
	s.shadow_size = 16
	return s


## 점수 상자·정보 상자.
static func box_style(color: Color = SCORE_BOX) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(6)
	s.content_margin_left = 10
	s.content_margin_right = 10
	return s


## 작은 태그("임박", "선").
static func tag_style(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(4)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	return s


static var _slices: Dictionary = {}


static func _slice_table() -> Dictionary:
	if _slices.is_empty():
		var f := FileAccess.open("res://data/ui_slices.json", FileAccess.READ)
		if f != null:
			_slices = JSON.parse_string(f.get_as_text())
	return _slices


## 생성한 이미지(assets/ui/<이름>)를 data/ui_slices.json 의 경계로 9-slice 한 스타일. 없으면 null.
static func texture_style(file_name: String) -> StyleBoxTexture:
	var table := _slice_table()
	var path := "res://assets/ui/" + file_name
	if not table.has(file_name) or not ResourceLoader.exists(path):
		return null
	var m: Dictionary = table[file_name]
	var s := StyleBoxTexture.new()
	s.texture = load(path)
	s.texture_margin_left = float(m["l"])
	s.texture_margin_top = float(m["t"])
	s.texture_margin_right = float(m["r"])
	s.texture_margin_bottom = float(m["b"])
	s.content_margin_top = 8
	s.content_margin_bottom = 12
	return s


## 버튼 스타일. kind: "green" | "red" | "neutral". 생성 이미지가 있으면 그것을, 없으면 코드로 그린 광택 버튼을 쓴다.
static func button_style(kind: String, pressed: bool = false) -> StyleBox:
	if kind != "neutral":
		var tex := texture_style("btn_%s.webp" % kind)
		if tex != null:
			if pressed:
				tex.modulate_color = Color(0.85, 0.85, 0.85)
			return tex
	return flat_button_style(kind, pressed)


static func flat_button_style(kind: String, pressed: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	var base := GREEN
	var edge := GREEN_DARK
	if kind == "red":
		base = RED
		edge = RED_DARK
	elif kind == "neutral":
		base = SCORE_BOX
		edge = PANEL
	s.bg_color = base.darkened(0.15) if pressed else base
	s.border_color = edge
	s.set_border_width_all(3)
	s.border_width_bottom = 6
	s.set_corner_radius_all(14)
	s.content_margin_top = 10
	s.content_margin_bottom = 14
	return s


## 1만2300냥 형식. 만 단위가 없으면 그냥 숫자.
static func money_text(n: int) -> String:
	var v := absi(n)
	var sign_text := "-" if n < 0 else ""
	var man := v / 10000
	var rem := v % 10000
	if man == 0:
		return "%s%d냥" % [sign_text, v]
	if rem == 0:
		return "%s%d만냥" % [sign_text, man]
	return "%s%d만%04d냥" % [sign_text, man, rem]


## 기존 스테이지·결과의 붉은 금장 버튼을 메모리에서 9-slice 크기로 맞춘다.
## 원본 PNG는 그대로 보존하고 투명 여백만 렌더링 영역에서 제외한다.
static var _dialog_button_textures: Dictionary = {}


## kind 계약은 유지한다: green=진행 홍색, red=대안 청록, neutral=추가 선택 호박.
static func _dialog_texture(kind: String) -> ImageTexture:
	if not _dialog_button_textures.has(kind):
		var source: Texture2D = load("res://assets/stage_select/ui/action_button.webp")
		var image := source.get_image().get_region(Rect2i(10, 25, 760, 204))
		image.resize(384, 112, Image.INTERPOLATE_LANCZOS)
		if kind != "green":
			for y in image.get_height():
				for x in image.get_width():
					var c := image.get_pixel(x, y)
					# 붉은 표면만 바꿔 금장·명암·투명도와 원본 PNG를 보존한다.
					if c.a > 0 and c.s > 0.35 and (c.h < 0.035 or c.h > 0.94):
						var hue := 0.49 if kind == "red" else 0.095
						var value := 0.16 + c.v * 0.43 if kind == "red" else 0.17 + c.v * 0.53
						image.set_pixel(x, y, Color.from_hsv(hue, c.s * 0.90, value, c.a))
		_dialog_button_textures[kind] = ImageTexture.create_from_image(image)
	return _dialog_button_textures[kind]


static func dialog_button_style(kind: String, state: String = "normal") -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = _dialog_texture(kind)
	s.texture_margin_left = 48
	s.texture_margin_right = 48
	s.texture_margin_top = 26
	s.texture_margin_bottom = 20
	s.expand_margin_top = 10
	s.expand_margin_bottom = 6
	# 같은 금장 형태 안에서 각 동작을 다른 색상으로 구분한다.
	var tint := Color(1.08, 1.08, 1.04) if kind == "green" else Color(1, 1, 1)
	if state == "disabled":
		tint = Color(0.40, 0.44, 0.44)
	elif state == "pressed":
		tint = tint.darkened(0.22)
	elif state == "hover":
		tint = tint.lightened(0.12)
	elif state == "focus":
		tint = Color(1.14, 1.14, 1.08) if kind == "green" else Color(1.04, 1.04, 1.02)
		s.expand_margin_left = 2
		s.expand_margin_right = 2
		s.expand_margin_top = 12
		s.expand_margin_bottom = 8
	s.modulate_color = tint
	s.content_margin_left = 40
	s.content_margin_right = 40
	s.content_margin_top = 18
	s.content_margin_bottom = 18
	return s
