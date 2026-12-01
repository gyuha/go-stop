class_name ScreenWipe
extends Control
## 화면 전환: 현재 카드 스킨의 뒷면 한 장이 위에서 기울어진 채 내려와 화면을 탁 치듯 덮고,
## 덮인 순간 화면이 바뀌며 카드가 넘어가 새 화면을 드러낸다(페이지를 넘기는 느낌).
## 전환의 의미 그룹(시작·판 시작·결과·되돌아가기)마다 들어오는 방향·충격·기울기·나가는 방향이 다르다.
## 기록 화면만 카드 없이 슬라이드다: 타이틀 → 기록은 새 화면이 오른쪽에서 밀려 들어오고,
## 기록 → 타이틀은 반대로 이전 화면(기록)이 오른쪽으로 밀려 나가며 뒤의 타이틀이 드러난다.
## App 이 화면을 먼저 교체해 두고(go 의 반환값 계약 유지), 이 가림막이 이전 화면의 스냅샷을 깔고 시작한다.
## 0 ~ 0.5 = 치기(덮기), 0.5 ~ 1 = 넘기기(열기). 슬라이드는 0 ~ 1 내내 새 화면이 들어온다.

const COVER_MARGIN := 1.06  # 카드가 화면 가장자리까지 확실히 덮도록 조금 더 키운다
const START_SCALE := 0.18
const SLIDE := "slide"  # 새 화면이 오른쪽에서 들어온다
const SLIDE_BACK := "slide_back"  # 이전 화면이 오른쪽으로 나가며 새 화면이 드러난다
const SLIDE_PARALLAX := 0.3  # 슬라이드에서 이전 화면이 왼쪽으로 밀리는 비율(화면 폭 기준)

## 카드 그룹별 궤적. enter/exit 는 화면 크기에 대한 카드 중심의 이동 비율(화면 중심 기준), tilt 는 라디안,
## impact 는 친 순간 카드가 커졌다 자리를 잡는 비율. 값은 시안 캡처로 확정했다.
const GROUPS := {
	"start": {"enter": Vector2(-0.75, -0.75), "tilt": -0.5, "impact": 0.05, "exit": Vector2(1.1, 0.9), "exit_tilt": 0.45},
	"match": {"enter": Vector2(0.0, -0.85), "tilt": -0.06, "impact": 0.08, "exit": Vector2(0.0, -1.1), "exit_tilt": 0.0},
	"result": {"enter": Vector2(1.15, 0.0), "tilt": 0.18, "impact": 0.03, "exit": Vector2(-1.1, 0.0), "exit_tilt": -0.2},
	"back": {"enter": Vector2(0.0, 1.0), "tilt": 0.08, "impact": 0.03, "exit": Vector2(0.0, 1.1), "exit_tilt": 0.0},
}

var group := "match"
var blocker: Control  # 연출 중 입력을 막는 맨 위 투명 판(슬라이드에서는 가림막 자체가 화면들 뒤에 있다)
var _target: Control  # 슬라이드에서 밀려 들어오는 새 화면
var card: TextureRect
var active := false
var back_texture_override: Texture2D = null  # 테스트가 뒷면을 바꿔 끼운다
var force_no_texture := false  # 테스트: 뒷면을 못 구한 경우를 흉내 낸다

var _t := 0.0  # 진행도 0~1
var _duration := 0.5
var _snapshot: TextureRect
var _snapshot_cleared := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 4000
	visible = false
	clip_contents = true
	_snapshot = TextureRect.new()
	_snapshot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_snapshot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_snapshot.stretch_mode = TextureRect.STRETCH_SCALE
	_snapshot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_snapshot)
	blocker = Control.new()
	blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blocker.z_as_relative = false
	blocker.z_index = 4000
	add_child(blocker)
	card = TextureRect.new()
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_SCALE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.visible = false
	add_child(card)


func _back() -> Texture2D:
	if force_no_texture:
		return null
	if back_texture_override != null:
		return back_texture_override
	return CardSkinService.texture(CardSkinService.current, "back.webp")


func _area() -> Vector2:
	return size if size.x > 0.0 and size.y > 0.0 else Vector2(720, 1280)


## 전환(from → to)이 속한 연출 그룹. 표에 없는 전환은 판 시작 그룹 기본값.
static func group_for(from_name: String, to_name: String) -> String:
	match [from_name, to_name]:
		["title", "lobby"]:
			return "start"
		["lobby", "match"], ["result", "match"]:
			return "match"
		["match", "result"]:
			return "result"
		["result", "lobby"], ["lobby", "title"]:
			return "back"
		["title", "stats"]:
			return SLIDE
		["stats", "title"]:
			return SLIDE_BACK
	return "match"


## 이전 화면 스냅샷(없으면 null)을 깔고 시작한다. 카드 뒷면을 못 구하면 false(연출 없이 전환).
## 슬라이드는 카드를 쓰지 않으므로 뒷면이 없어도 돌며, 새 화면(target)을 오른쪽에서 밀어 넣는다.
func start(duration: float, snapshot: Texture2D = null, group_name: String = "match", target: Control = null) -> bool:
	group = group_name
	if duration <= 0.0:
		return false
	var sliding := group == SLIDE or group == SLIDE_BACK
	if sliding:
		if target == null:
			return false
		_target = target
	else:
		var back := _back()
		if back == null:
			return false
		card.texture = back
		card.size = back.get_size()
		card.pivot_offset = card.size * 0.5
	_duration = duration
	_snapshot.texture = snapshot
	_snapshot.visible = snapshot != null
	_snapshot_cleared = false
	active = true
	visible = true
	z_index = -1 if group == SLIDE else 4000  # 들어오는 슬라이드는 새 화면 뒤에서 이전 화면을 보여 주고, 나가는 슬라이드는 새 화면 위에서 밀려 나간다
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP  # 연출 중에는 입력을 막는다
	seek(0.0)
	return true


func progress() -> float:
	return _t


func _full_scale() -> float:
	var a := _area()
	var base := card.size if card.size.x > 0.0 else Vector2(102, 158)
	return maxf(a.x / base.x, a.y / base.y) * COVER_MARGIN


func is_covered() -> bool:
	return absf(_t - 0.5) < 0.0001


## 카드가 지금 화면에서 차지하는 영역(회전은 무시한 중심 기준 크기).
func card_rect() -> Rect2:
	var sz := card.size * card.scale.x
	return Rect2(card.position + card.size * 0.5 - sz * 0.5, sz)


func _ease_in(x: float) -> float:
	return x * x * x


## 진행도를 직접 정한다(테스트·캡처용).
func seek(t: float) -> void:
	_t = clampf(t, 0.0, 1.0)
	if group == SLIDE or group == SLIDE_BACK:
		_seek_slide()
	else:
		_seek_card()
	if _t >= 1.0:
		_finish()


## 카드: 그룹 표의 방향에서 가속하며 와 탁 치고(충격), 덮인 순간 화면이 바뀌며 표의 방향으로 빠진다.
func _seek_card() -> void:
	var g: Dictionary = GROUPS.get(group, GROUPS["match"])
	var a := _area()
	var full := _full_scale()
	var center := a * 0.5
	var sc: float
	var pos_center: Vector2
	var rot: float
	if _t <= 0.5:
		var k := _t / 0.5
		var fall := _ease_in(k)  # 가속하며 와서 탁 친다
		sc = lerpf(full * START_SCALE, full, fall)
		pos_center = (center + a * (g["enter"] as Vector2)).lerp(center, fall)
		rot = lerpf(float(g["tilt"]), 0.0, fall)
		if k > 0.85:
			var hit := (k - 0.85) / 0.15
			sc *= 1.0 + float(g["impact"]) * sin(hit * PI)  # 친 순간 커졌다 자리를 잡는다
	else:
		var turn := _ease_in((_t - 0.5) / 0.5)  # 천천히 떼였다가 휙 빠진다
		sc = full
		pos_center = center.lerp(center + a * (g["exit"] as Vector2), turn)
		rot = lerpf(0.0, float(g["exit_tilt"]), turn)
	card.scale = Vector2(sc, sc)
	card.rotation = rot
	card.position = pos_center - card.size * 0.5
	card.visible = true
	if _t >= 0.5 and not _snapshot_cleared:
		_snapshot_cleared = true
		_snapshot.visible = false  # 완전히 덮인 순간 이전 화면 스냅샷을 치우면 아래에 새 화면이 있다


## 슬라이드(카드 없음). SLIDE: 새 화면이 오른쪽 화면 밖에서 제자리로 밀려 들어오고 뒤의 이전 화면은 왼쪽으로 조금 밀린다.
## SLIDE_BACK: 위에 있는 이전 화면이 오른쪽으로 밀려 나가고 뒤의 새 화면이 왼쪽에서 조금 밀려 제자리로 온다.
func _seek_slide() -> void:
	card.visible = false
	var a := _area()
	var p := 1.0 - pow(1.0 - _t, 3.0)  # 빠르게 움직여 부드럽게 선다
	if group == SLIDE:
		if _target != null and is_instance_valid(_target):
			_target.position.x = a.x * (1.0 - p)
		_snapshot.position.x = -a.x * SLIDE_PARALLAX * p
	else:
		if _target != null and is_instance_valid(_target):
			_target.position.x = -a.x * SLIDE_PARALLAX * (1.0 - p)
		_snapshot.position.x = a.x * p


func step(sec: float) -> void:
	if not active:
		return
	seek(_t + sec / _duration)


func _process(delta: float) -> void:
	if active:
		step(delta)


func _finish() -> void:
	if _target != null and is_instance_valid(_target):
		_target.position.x = 0.0
	_target = null
	active = false
	visible = false
	z_index = 4000
	blocker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_snapshot.texture = null
	_snapshot.position.x = 0.0
	card.visible = false
