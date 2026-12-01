class_name CardView
extends TextureRect
## 카드 한 장의 그림. 탭하면 tapped(card_id) 를 낸다.

signal tapped(card_id: int)

const SIZE := Vector2(102, 158)
const ART_PATH := "res://data/card_art.json"

static var _art: Dictionary = {}

var card: Card
var card_id: int = -1
var face_up: bool = true
var zone: int = -1
var seat: int = -1
var order: int = 0
var lift: bool = false  # 선택되어 위로 올라온 상태

const BLUR_SHADER := "res://game/shaders/card_motion_blur.gdshader"

var _marker: Polygon2D  # 바닥과 맞는 카드 위에 띄우는 삼각 표시(회색 = 굳은 패, 초록 = 같은 월 패가 숨어 있음)
var _icon: TextureRect  # 흔들 수 있으면 종, 폭탄을 낼 수 있으면 폭탄 그림을 카드 위에 띄운다
var _icon_kind := 0
var _blur := Vector2.ZERO  # 모션 블러 번짐(카드 UV 기준). 0 이면 선명


func _init() -> void:
	set_meta("skin_card_view", true)
	custom_minimum_size = SIZE
	size = SIZE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker = Polygon2D.new()
	_marker.polygon = PackedVector2Array([Vector2(-16, 0), Vector2(16, 0), Vector2(0, 20)])
	_marker.color = UiTheme.MARKER
	_marker.position = Vector2(SIZE.x * 0.5, -28.0)
	_marker.visible = false
	add_child(_marker)
	_icon = TextureRect.new()
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.size = Vector2(36, 36)
	_icon.position = Vector2(SIZE.x * 0.5 - 18.0, -44.0)
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.visible = false
	add_child(_icon)


static func _load_art() -> void:
	if _art.is_empty():
		var f := FileAccess.open(ART_PATH, FileAccess.READ)
		_art = JSON.parse_string(f.get_as_text())


static func back_texture() -> Texture2D:
	_load_art()
	return CardSkinService.texture(CardSkinService.current, "back.webp")


static func texture_for(c: Card) -> Texture2D:
	_load_art()
	var path: String = _art["dummy"] if c.is_bomb_dummy() else _art["cards"][str(c.id)]
	return CardSkinService.texture(CardSkinService.current, path.get_file())


func setup(c: Card, up: bool) -> void:
	card = c
	card_id = c.id
	set_face_up(up)


func set_face_up(up: bool) -> void:
	face_up = up
	texture = texture_for(card) if up else back_texture()


## 0 보통 · 1 바닥과 맞음(회색 삼각) · 2 낼 수 없음(흐리게) · 3 바닥과 맞고 같은 월 패가 아직 숨어 있음(초록 삼각)
## · 4 흔들 수 있음(종) · 5 폭탄을 낼 수 있음(폭탄)
func set_marker(kind: int) -> void:
	_marker.visible = kind == 1 or kind == 3
	_icon_kind = kind
	_icon.visible = kind == 4 or kind == 5
	if _icon.visible:
		_icon.texture = load("res://assets/ui/icon_bell.webp" if kind == 4 else "res://assets/ui/icon_bomb.webp")
		var side := 36.0 if kind == 4 else 46.0  # 폭탄은 몸통이 작아 보여 조금 키운다
		_icon.size = Vector2(side, side)
		_icon.position = Vector2(SIZE.x * 0.5 - side * 0.5, -8.0 - side)
	_marker.color = UiTheme.MARKER_OPEN if kind == 3 else UiTheme.MARKER
	modulate = UiTheme.DIM if kind == 2 else Color.WHITE


func marker_visible() -> bool:
	return _marker.visible


func bell_visible() -> bool:
	return _icon.visible and _icon_kind == 4


func bomb_visible() -> bool:
	return _icon.visible and _icon_kind == 5


func marker_color() -> Color:
	return _marker.color


## 카드 좌표계에서 삼각 표시의 위치(테스트용).
func marker_local_position() -> Vector2:
	return _marker.position


## 이동 방향으로 번지게 한다. uv_extent 는 카드 UV 기준 번짐 길이(방향 포함).
func set_motion_blur(uv_extent: Vector2) -> void:
	_blur = uv_extent
	if uv_extent == Vector2.ZERO:
		clear_motion_blur()
		return
	if material == null:
		var m := ShaderMaterial.new()
		m.shader = load(BLUR_SHADER)
		material = m
	(material as ShaderMaterial).set_shader_parameter("blur", uv_extent)


func clear_motion_blur() -> void:
	_blur = Vector2.ZERO
	material = null


## 지금 번짐의 세기(UV 길이). 선명하면 정확히 0.
func blur_amount() -> float:
	return _blur.length()


func set_interactive(on: bool) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE


## 사람의 탭과 같은 효과(테스트에서 합성 입력으로도 쓴다).
func tap() -> void:
	tapped.emit(card_id)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tap()
		accept_event()
