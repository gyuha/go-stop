class_name BoardView
extends Control
## 보드: 카드 뷰를 구역(손패·바닥·획득패·더미)별로 배치한다. 구성은 LayoutSpec(참고 화면에서 측정).

const Z := GameEvent.Zone
const CANVAS := LayoutSpec.CANVAS

var my_seat: int = 0
var speed: float = 1.0  # 0 이면 즉시
var views: Dictionary = {}  # 카드 id → CardView
var targets: Dictionary = {}  # 카드 id → {pos, scale, rot, z, visible}
var stock_count: int = 0
var layout_offsets := {"top": 0.0, "mid": 0.0, "bottom": 0.0}  # 높은 화면: 구역별 y 이동량(LayoutSpec.offsets)
var badges: Dictionary = {}  # "seat:그룹" → Label (획득패 장수)

## 카드 한 장이 날아가는 연출: 들어올림 → 내리꽂음(블러) → 착지 충격. 합계가 0.45초(speed 1) 이하여야 한다.
const WINDUP_SEC := 0.10
const SLAM_SEC := 0.14
const IMPACT_SEC := 0.07
const WINDUP_LIFT := 36.0  # 들어올릴 때 위로 뜨는 높이(px)
const WINDUP_GROW := 1.2
const WINDUP_TILT := 0.12  # 라디안
const BLUR_MAX_PX := 160.0  # 가장 빠를 때 번짐 길이(카드 좌표 px)
const BLUR_REF_DIST := 500.0  # 이 거리 이상이면 번짐이 최대
const FLY_MIN_DIST := 24.0  # 이보다 짧게 움직이면 연출 없이 미끄러진다
const DUST_SEC := 0.25
const DUST_ALPHA := 0.7
## 바닥 흔들림 세기(5px × 세기만큼 튕긴다). 한 수에는 가장 센 하나만 쓴다(Presenter).
const GO_SHAKE := 1.0  # 고 상태에서 고를 부른 사람이 칠 때(1고 기준)
const GO_SHAKE_STEP := 0.25  # 고가 하나 늘 때마다 더해지는 세기
const GO_SHAKE_MAX := 2.0
const PPUK_SHAKE := 1.0  # 뻑이 났을 때
const STEAL_SHAKE := 2.0  # 피를 가져오는 이벤트(쪽·따닥·뻑 먹기·자뻑·싹쓸이)
const COMBO_SHAKE := 2.0  # 족보가 새로 완성될 때
const BOMB_SHAKE := 3.0  # 폭탄
const END_SHAKE := 3.0  # 판이 끝날 때

## 판 시작 분배: 더미에서 카드가 한 장씩 날아가 손패·바닥에 놓인다(상대 손패는 위쪽 바 밑에 뒷면으로 놓인다).
const DEAL_STAGGER := 0.05  # 카드 사이 간격
const DEAL_FLIGHT := 0.28
const DEAL_BLUR_PX := 90.0

const DECK_LAYERS := 10  # 더미 두께 층 수(최대)
const DECK_CARDS_PER_LAYER := 5.0  # 한 층이 나타내는 카드 수
const DECK_STEP := Vector2(1.6, 1.8)  # 층 하나당 아래로 밀리는 거리

signal card_dealt(card_id: int)

## true 이면 트윈을 멈춰 두고 step_anim() 으로만 진행한다(결정적 테스트·캡처용).
var manual_step := false

var _order: int = 0
var _tweens: Array[Tween] = []
var _fly_id: int = -1  # 이번 layout() 에서 연출을 받을 카드
var _fly_shake := 0.0  # 0 보다 크면 이번 이동이 바닥에 닿을 때 그 세기로 보드를 흔든다
var _fly_full := false  # 들어올림까지 하는 '내려치기'인지(손패·더미 → 바닥)
## 국진을 쌍피로 쓰기로 한 좌석. 그 좌석의 국진(9월 열)은 열이 아니라 피 묶음에 놓는다.
var kookjin_pee: Array = [false, false]
var shake_count := 0  # 규칙상 일어난 바닥 흔들림 횟수(테스트·확인용)
var shake_log: Array = []  # 일어난 흔들림의 세기를 차례로(테스트·확인용)
var visual_shake_count := 0  # 그중 실제로 화면을 흔든 횟수(바닥 흔들림 설정이 꺼지면 늘지 않는다)
var floor_shake_enabled := true  # 설정 "바닥 흔들림"
var vibrate_enabled := true  # 설정 "진동"
var vibrate_fn: Callable = func(ms: int) -> void: Input.vibrate_handheld(ms)  # 테스트는 기록용 함수를 넣는다
var _home := Vector2.ZERO
var _home_set := false
var _floor_slot: Dictionary = {}  # 월 → 슬롯 번호
var _deck_nodes: Array = []  # 더미 모양(겹친 뒷면, 남은 장수에 따라 층 수가 달라진다)
var _deck_shadow: ColorRect

static var _cards: Dictionary = {}


static func card_by_id(id: int) -> Card:
	if id >= 100:
		return Card.make_bomb_dummy(id - 100)
	if _cards.is_empty():
		for c in CardDB.load_all():
			_cards[c.id] = c
	return _cards[id]


func _init() -> void:
	size = CANVAS
	custom_minimum_size = CANVAS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 더미: 남은 장수에 비례해 두꺼워지는 뒷면 더미. 맨 위 장은 DECK_POS 에 두고, 아래 장들은 오른쪽 아래로 조금씩 밀어
	# 옆면 두께를 만든다. 아래로 갈수록 어둡게 하고 바닥에 그림자를 깐다.
	_deck_shadow = ColorRect.new()
	_deck_shadow.color = Color(0, 0, 0, 0.3)
	_deck_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_deck_shadow)
	for i in DECK_LAYERS:  # i = 0 이 맨 아래
		var t := TextureRect.new()
		t.texture = CardView.back_texture()
		t.set_meta("skin_card_filename", "back.webp")
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.size = CardView.SIZE
		t.scale = Vector2(LayoutSpec.DECK_SCALE, LayoutSpec.DECK_SCALE)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(t)
		_deck_nodes.append(t)
	set_stock_count(0)


func clear() -> void:
	for id in views:
		views[id].queue_free()
	views.clear()
	targets.clear()
	_floor_slot.clear()


func set_stock_count(n: int) -> void:
	stock_count = n
	var layers := clampi(ceili(float(n) / DECK_CARDS_PER_LAYER), 1 if n > 0 else 0, DECK_LAYERS)
	for i in DECK_LAYERS:
		var t: TextureRect = _deck_nodes[i]
		t.visible = i < layers
		if i >= layers:
			continue
		var depth := layers - 1 - i  # 맨 위 장이 0
		var jitter := 1.0 if depth % 2 == 1 else 0.0  # 옆면이 살짝 어긋나 보이게
		t.position = _deck_pos() + Vector2(float(depth) * DECK_STEP.x + jitter, float(depth) * DECK_STEP.y)
		var shade := 1.0 - 0.38 * float(depth) / float(maxi(layers - 1, 1))
		t.modulate = Color(shade, shade, shade)
	_deck_shadow.visible = layers > 0
	if layers > 0:
		var ext := CardView.SIZE * LayoutSpec.DECK_SCALE
		_deck_shadow.position = _deck_pos() + Vector2(float(layers) * DECK_STEP.x + 5.0, float(layers) * DECK_STEP.y + 6.0)
		_deck_shadow.size = ext


## 기준 좌표 y 를 높은 화면의 구역 이동량만큼 옮긴다.
func _shift(y: float) -> float:
	return LayoutSpec.shift_y(y, layout_offsets)


func _deck_pos() -> Vector2:
	return Vector2(LayoutSpec.DECK_POS.x, _shift(LayoutSpec.DECK_POS.y))


## 구역별 y 이동량을 바꾸고 이미 놓인 카드·더미·배지를 새 자리로 옮긴다.
func set_layout_offsets(off: Dictionary) -> void:
	layout_offsets = off
	set_stock_count(stock_count)
	for id in views:
		if views[id].zone == Z.STOCK:
			views[id].position = _deck_pos()
	_compute_targets()
	_apply_targets(false)


## 덱 가운데 위치(카드 크기 반영, 화면 좌표).
func deck_rect() -> Rect2:
	return Rect2(_deck_pos(), CardView.SIZE * LayoutSpec.DECK_SCALE)


## 상태 전체로 보드를 새로 만든다(새 판·이어하기). 애니메이션 없이 곧바로 제자리에 놓는다.
func build_from_state(s: GameState, seat: int) -> void:
	clear()
	my_seat = seat
	kookjin_pee = [s.kookjin_choice[0] == 1, s.kookjin_choice[1] == 1]
	for sd in 2:
		for c in s.hands[sd]:
			add_card(c, Z.HAND, sd)
		for c in s.captured[sd]:
			add_card(c, Z.CAPTURED, sd)
	for c in s.floor_cards:
		add_card(c, Z.FLOOR, -1)
	set_stock_count(s.stock.size())
	_compute_targets()  # 이 줄이 없으면 첫 이동 전까지 모든 카드가 좌상단에 겹쳐 있다
	_apply_targets(false)


## 분배 연출 전의 빈 판: 카드는 모두 더미에 있다(뷰는 날아갈 때 만든다).
func begin_deal(seat: int) -> void:
	clear()
	my_seat = seat
	kookjin_pee = [false, false]
	set_stock_count(50)


## 새 판의 분배를 보여 준다. 선이 아닌 쪽에 5장 → 바닥 4장 → 선에 5장, 이를 두 번(10+8+10).
## 시작 때 바닥에 깔린 보너스 패는 선이 가져가고 바닥은 더미에서 채운다(엔진이 이미 반영한 결과를 이어서 보여 준다).
## 카드 수가 맞지 않는 상태(손으로 만든 판)는 연출 없이 그대로 놓는다.
func deal(s: GameState) -> void:
	var dealer := s.dealer
	var other := 1 - dealer
	var bonus: Array = s.captured[dealer].duplicate()
	var refills: Array = s.floor_cards.slice(s.floor_cards.size() - bonus.size()) if not bonus.is_empty() else []
	var floor_dealt: Array = s.floor_cards.slice(0, s.floor_cards.size() - bonus.size()) + bonus
	if s.hands[0].size() != 10 or s.hands[1].size() != 10 or floor_dealt.size() != 8 or not s.captured[other].is_empty():
		build_from_state(s, my_seat)
		return
	var plan: Array = []  # [카드, 구역, 좌석]
	for r in 2:
		for c in s.hands[other].slice(r * 5, r * 5 + 5):
			plan.append([c, Z.HAND, other])
		for c in floor_dealt.slice(r * 4, r * 4 + 4):
			plan.append([c, Z.FLOOR, -1])
		for c in s.hands[dealer].slice(r * 5, r * 5 + 5):
			plan.append([c, Z.HAND, dealer])
	for e in plan:
		var v := add_card(e[0], Z.STOCK, -1)
		v.zone = e[1]
		v.seat = e[2] if e[1] != Z.FLOOR else -1
	_compute_targets()
	if speed <= 0.0 or not is_inside_tree():
		for e in plan:
			_deal_land(views[e[0].id], false)
		await _finish_deal(s, bonus, refills, dealer)
		return
	var last: Tween = null
	for i in plan.size():
		last = _deal_one(views[plan[i][0].id], i)
	await last.finished
	await _finish_deal(s, bonus, refills, dealer)


func _deal_one(v: CardView, i: int) -> Tween:
	var t: Dictionary = targets[v.card_id]
	var dest: Vector2 = t["pos"]
	var d := (dest - v.position).normalized()
	var uv := Vector2(d.x / CardView.SIZE.x, d.y / CardView.SIZE.y) * DEAL_BLUR_PX
	var k := speed
	var tw := _new_tween().set_parallel(false)
	tw.tween_interval(float(i) * DEAL_STAGGER * k)
	tw.tween_callback(func() -> void:
		v.z_index = 70 + i
		set_stock_count(maxi(stock_count - 1, 0))
		card_dealt.emit(v.card_id))
	tw.tween_property(v, "position", dest, DEAL_FLIGHT * k).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(v, "scale", Vector2(float(t["scale"]), float(t["scale"])), DEAL_FLIGHT * k)
	tw.parallel().tween_property(v, "rotation", float(t["rot"]), DEAL_FLIGHT * k)
	tw.parallel().tween_method(_deal_blur_step.bind(v, uv), 0.0, 1.0, DEAL_FLIGHT * k)
	tw.tween_callback(_deal_land.bind(v, true))
	return tw


func _deal_blur_step(p: float, v: CardView, full: Vector2) -> void:
	if is_instance_valid(v):
		v.set_motion_blur(full * (1.0 - p))


## 카드가 자리에 닿았다: 블러를 풀고 내 카드는 앞면, 상대 손패는 뒷면.
func _deal_land(v: CardView, flew: bool) -> void:
	if not is_instance_valid(v):
		return
	var t: Dictionary = targets[v.card_id]
	v.clear_motion_blur()
	v.position = t["pos"]
	v.scale = Vector2(float(t["scale"]), float(t["scale"]))
	v.rotation = t["rot"]
	v.z_index = t["z"]
	v.set_face_up(_face_up(v.zone, v.seat))
	v.visible = t["visible"]
	if not flew:
		set_stock_count(maxi(stock_count - 1, 0))


## 분배 뒤: 바닥의 보너스 패를 선이 가져가고, 빈자리를 더미에서 채운다.
func _finish_deal(s: GameState, bonus: Array, refills: Array, dealer: int) -> void:
	for c in bonus:
		await move_card(c.id, Z.CAPTURED, dealer)
	for c in refills:
		set_stock_count(stock_count)
		await move_card(c.id, Z.FLOOR, -1)
	set_stock_count(s.stock.size())


func add_card(c: Card, zone: int, seat: int) -> CardView:
	var v := CardView.new()
	v.setup(c, _face_up(zone, seat))
	v.zone = zone
	v.seat = seat
	_order += 1
	v.order = _order
	views[c.id] = v
	add_child(v)
	if zone == Z.STOCK:
		v.position = _deck_pos()
		v.scale = Vector2(LayoutSpec.DECK_SCALE, LayoutSpec.DECK_SCALE)
	return v


func _face_up(zone: int, seat: int) -> bool:
	match zone:
		Z.HAND:
			return seat == my_seat
		Z.STOCK:
			return false
	return true


func ensure_view(id: int) -> CardView:
	if not views.has(id):
		add_card(card_by_id(id), Z.STOCK, -1)
	return views[id]


func captured_cards(seat: int) -> Array:
	var cards: Array = []
	for id in zone_ids(Z.CAPTURED, seat):
		cards.append(views[id].card)
	return cards


## 조합 카드들의 실제 목표 배치 중앙. 캡처 이동·재배치가 끝난 SCORE에서 사용한다.
func combo_anchor(key: String, seat: int) -> Vector2:
	var group := ComboCatalog.group(key)
	var left := LayoutSpec.CANVAS.x
	var right := 0.0
	var top := _shift(LayoutSpec.MY_CAP_Y if seat == my_seat else LayoutSpec.OPP_CAP_Y)
	for id in zone_ids(Z.CAPTURED, seat):
		if not ComboCatalog.matches(views[id].card, key) or not targets.has(id):
			continue
		var target: Dictionary = targets[id]
		var pos: Vector2 = target["pos"]
		left = minf(left, pos.x)
		right = maxf(right, pos.x + CardView.SIZE.x * float(target["scale"]))
		top = minf(top, pos.y)
	var center: float = (left + right) * 0.5 if right > left else LayoutSpec.GROUP_X[group] + LayoutSpec.GROUP_W[group] * 0.5
	return Vector2(center, top)


func zone_ids(zone: int, seat: int = -1) -> Array:
	var out: Array = []
	for id in views:
		var v: CardView = views[id]
		if v.zone == zone and (seat == -1 or v.seat == seat):
			out.append(id)
	out.sort()
	return out


## 카드를 다른 구역으로 옮기고 새 위치까지 보여 준다.
## shake 가 0 보다 크면 이 카드가 바닥에 닿는 순간 그 세기로 보드를 흔든다(특별한 때만: Presenter 가 정한다).
func move_card(id: int, zone: int, seat: int, shake: float = 0.0) -> void:
	var v := ensure_view(id)
	var from_zone := v.zone
	_order += 1
	v.order = _order
	v.zone = zone
	v.seat = seat if zone != Z.FLOOR else -1
	v.set_face_up(_face_up(zone, v.seat))
	v.lift = false
	_fly_id = id
	_fly_shake = shake
	_fly_full = zone == Z.FLOOR and from_zone in [Z.HAND, Z.STOCK]
	if v.card.is_bomb_dummy() and zone == Z.FLOOR:
		views.erase(id)  # 폭탄 더미는 내면 사라진다
		v.queue_free()
		await layout()
		return
	await layout()


func layout() -> void:
	_compute_targets()
	await _apply_targets(speed > 0.0 and is_inside_tree())


func _apply_targets(animate: bool) -> void:
	var tw: Tween = null
	var fly: Tween = null
	for id in targets:
		var v: CardView = views[id]
		var t: Dictionary = targets[id]
		var pos: Vector2 = t["pos"]
		var sc := Vector2(t["scale"], t["scale"])
		var rot: float = t["rot"]
		v.visible = t["visible"]
		var changed := v.position != pos or v.scale != sc or v.rotation != rot
		if animate and changed and id == _fly_id and v.position.distance_to(pos) >= FLY_MIN_DIST:
			fly = _fly(v, pos, sc, rot, t["z"], _fly_full, _fly_shake)
		elif animate and changed:
			v.z_index = t["z"]
			if tw == null:
				tw = _new_tween().set_parallel(true)
			tw.tween_property(v, "position", pos, 0.2 * speed)
			tw.tween_property(v, "scale", sc, 0.2 * speed)
			tw.tween_property(v, "rotation", rot, 0.2 * speed)
		else:
			v.z_index = t["z"]
			v.clear_motion_blur()
			v.position = pos
			v.scale = sc
			v.rotation = rot
	if _fly_shake > 0.0 and fly == null:
		shake_floor(_fly_shake)  # 날아가는 연출이 없으면(즉시 모드 등) 바로
	_fly_id = -1
	_fly_shake = 0.0
	if fly != null:
		await fly.finished
	elif tw != null:
		await tw.finished


func _new_tween() -> Tween:
	_tweens = _tweens.filter(func(t: Tween) -> bool: return t.is_valid())
	var tw := create_tween()
	if manual_step:
		tw.pause()
	_tweens.append(tw)
	return tw


## 한 장이 날아가는 연출. 들어올림(full 일 때) → 가속해 내리꽂음(이동 방향 블러) → 착지 충격(찌그러짐·먼지·흔들림).
func _fly(v: CardView, pos: Vector2, sc: Vector2, rot: float, z: int, full: bool, shake: float = 0.0) -> Tween:
	var k := speed
	var start := v.position
	var tw := _new_tween().set_parallel(false)
	v.z_index = 90
	var from_pos := start
	if full:
		from_pos = start + Vector2(0.0, -WINDUP_LIFT)
		tw.tween_property(v, "position", from_pos, WINDUP_SEC * k).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(v, "scale", v.scale * WINDUP_GROW, WINDUP_SEC * k)
		tw.parallel().tween_property(v, "rotation", v.rotation + WINDUP_TILT, WINDUP_SEC * k)
	var dir := (pos - from_pos).normalized()
	var peak := clampf(from_pos.distance_to(pos) / BLUR_REF_DIST, 0.3, 1.0)
	var local := dir.rotated(-rot)
	var uv_dir := Vector2(local.x / CardView.SIZE.x, local.y / CardView.SIZE.y)
	tw.tween_property(v, "position", pos, SLAM_SEC * k).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(v, "scale", sc, SLAM_SEC * k).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(v, "rotation", rot, SLAM_SEC * k)
	tw.parallel().tween_method(_blur_step.bind(v, uv_dir * BLUR_MAX_PX * peak), 0.0, 1.0, SLAM_SEC * k)
	var squash := Vector2(sc.x * 1.1, sc.y * 0.88)
	tw.tween_callback(func() -> void:
		v.clear_motion_blur()
		v.z_index = z
		if full:
			_dust(pos + CardView.SIZE * sc * 0.5 + Vector2(0.0, CardView.SIZE.y * sc.y * 0.4))
			if shake > 0.0:
				shake_floor(shake))
	if full:
		tw.tween_property(v, "scale", squash, IMPACT_SEC * 0.4 * k)
		tw.tween_property(v, "scale", sc, IMPACT_SEC * 0.6 * k).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tw


## 착지 먼지: 작은 원 몇 개가 옆으로 퍼지며 사라진다.
func _dust(at: Vector2) -> void:
	var d := Node2D.new()
	d.position = at
	d.z_index = 95
	add_child(d)
	var puffs: Array = []
	for i in 6:
		var p := Polygon2D.new()
		var pts := PackedVector2Array()
		for j in 12:
			var a := TAU * float(j) / 12.0
			pts.append(Vector2(cos(a), sin(a)) * 12.0)
		p.polygon = pts
		p.color = Color(1.0, 1.0, 1.0, DUST_ALPHA)
		d.add_child(p)
		puffs.append(p)
	var tw := _new_tween()
	tw.tween_method(_dust_step.bind(puffs), 0.0, 1.0, DUST_SEC * speed)
	tw.tween_callback(d.queue_free)


func _blur_step(p: float, v: CardView, full_blur_px: Vector2) -> void:
	if is_instance_valid(v):
		v.set_motion_blur(full_blur_px * pow(p, 1.5))


func _dust_step(t: float, puffs: Array) -> void:
	for i in puffs.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		var reach := 50.0 + 30.0 * float(i / 2)
		var puff: Polygon2D = puffs[i]
		puff.position = Vector2(side * reach * t, -10.0 * t * float(1 + i / 2))
		puff.scale = Vector2.ONE * (1.0 + 1.2 * t)
		puff.color.a = DUST_ALPHA * (1.0 - t)


## 국진을 열로 쓸지 쌍피로 쓸지 정해졌다. 쌍피면 획득패의 피 묶음으로 옮겨 놓는다.
func set_kookjin(seat: int, as_pee: bool) -> void:
	kookjin_pee[seat] = as_pee
	await layout()


## 고 상태에서 고를 부른 사람이 칠 때의 세기: 1고 1.0 에서 고마다 0.25 씩 늘어 최대 2.0.
static func go_shake(go_count: int) -> float:
	return minf(GO_SHAKE + GO_SHAKE_STEP * float(maxi(go_count - 1, 0)), GO_SHAKE_MAX)


## 세기 → 진동 길이(ms): 1.0 이하 20, 2.0 이 40, 3.0 이상 80 이고 사이는 선으로 잇는다.
static func vibration_ms(strength: float) -> int:
	if strength <= 1.0:
		return 20
	if strength <= 2.0:
		return roundi(20.0 + 20.0 * (strength - 1.0))
	return roundi(minf(40.0 + 40.0 * (strength - 2.0), 80.0))


## 보드(바닥)를 흔든다(특별한 때만 쓴다). 설정에 따라 화면은 흔들지 않아도 진동은 울릴 수 있다.
func shake_floor(strength: float = 1.0) -> void:
	shake_count += 1
	shake_log.append(strength)
	if vibrate_enabled and vibrate_fn.is_valid():
		vibrate_fn.call(vibration_ms(strength))
	if not floor_shake_enabled:
		return
	visual_shake_count += 1
	if speed <= 0.0 or not is_inside_tree():
		return  # 즉시 모드·테스트: 세기만 센다
	if not _home_set:
		_home = position
		_home_set = true
	var k := speed
	var tw := _new_tween()
	tw.tween_property(self, "position", _home + Vector2(0.0, 5.0 * strength), 0.03 * k)
	tw.tween_property(self, "position", _home + Vector2(0.0, -2.0 * strength), 0.04 * k)
	tw.tween_property(self, "position", _home, 0.04 * k)


## manual_step 모드에서 연출을 sec 초만큼 진행한다.
func step_anim(sec: float) -> void:
	for tw in _tweens:
		if tw.is_valid():
			tw.custom_step(sec)
	_tweens = _tweens.filter(func(t: Tween) -> bool: return t.is_valid())


## 진행 중인 연출을 모두 끝낸다(건너뛰기). 블러는 풀리고 카드는 최종 자리에 선다.
func finish_animations() -> void:
	for tw in _tweens:
		if tw.is_valid():
			tw.custom_step(60.0)
	_tweens.clear()
	for id in views:
		views[id].clear_motion_blur()
	if _home_set:
		position = _home
	_compute_targets()
	_apply_targets(false)


func _put(v: CardView, pos: Vector2, sc: float, z: int, rot: float = 0.0, shown: bool = true) -> void:
	targets[v.card_id] = {"pos": Vector2(pos.x, _shift(pos.y)), "scale": sc, "rot": rot, "z": z, "visible": shown}


func _compute_targets() -> void:
	targets.clear()
	var opp := 1 - my_seat
	var hand_mine: Array = []
	var hand_opp: Array = []
	var floor_cards: Array = []
	var cap := {my_seat: [], opp: []}
	for id in views:
		var v: CardView = views[id]
		match v.zone:
			Z.HAND:
				(hand_mine if v.seat == my_seat else hand_opp).append(v)
			Z.FLOOR:
				floor_cards.append(v)
			Z.CAPTURED:
				cap[v.seat].append(v)
			_:
				_put(v, LayoutSpec.DECK_POS, LayoutSpec.DECK_SCALE, 50)
	_layout_my_hand(hand_mine)
	_layout_opp_hand(hand_opp)
	_layout_floor(floor_cards)
	_layout_captured(cap[my_seat], my_seat, LayoutSpec.MY_CAP_Y)
	_layout_captured(cap[opp], opp, LayoutSpec.OPP_CAP_Y)


## 손패: 한 줄. 카드가 많으면 겹쳐서 화면 폭 안에 들어간다. 아래 가장자리에 걸친다.
func _layout_my_hand(items: Array) -> void:
	items.sort_custom(func(a: CardView, b: CardView) -> bool:
		return a.card.month < b.card.month or (a.card.month == b.card.month and a.card_id < b.card_id))
	var w := CardView.SIZE.x * LayoutSpec.HAND_SCALE
	var margin := LayoutSpec.HAND_SIDE_MARGIN
	var pitch := w + 3.0
	if items.size() > 1:
		pitch = minf(w + 3.0, (CANVAS.x - 2.0 * margin - w) / float(items.size() - 1))
	for i in items.size():
		var v: CardView = items[i]
		var pos := Vector2(margin + float(i) * pitch, LayoutSpec.HAND_Y)
		if v.lift:
			pos.y -= LayoutSpec.HAND_LIFT
		_put(v, pos, LayoutSpec.HAND_SCALE, 20 + i)


## 상대 손패는 상단 바 밑으로 뒷면 아랫부분만 살짝 보인다. 장수만큼 가운데에 겹쳐 놓아 몇 장 냈는지 알 수 있다.
func _layout_opp_hand(items: Array) -> void:
	items.sort_custom(func(a: CardView, b: CardView) -> bool: return a.order < b.order)
	var n := items.size()
	var step := minf(LayoutSpec.OPP_HAND_STEP, (LayoutSpec.CANVAS.x - 80.0) / maxf(n, 1))
	var w := CardView.SIZE.x * LayoutSpec.OPP_HAND_SCALE
	var x0 := (LayoutSpec.CANVAS.x - (step * (n - 1) + w)) * 0.5
	for i in n:
		_put(items[i], Vector2(x0 + step * i, LayoutSpec.OPP_HAND_Y), LayoutSpec.OPP_HAND_SCALE, 1 + i)


## 바닥: 월 그룹을 더미 둘레의 정해진 칸에 흩어 놓고 카드마다 작게 기울인다.
func _layout_floor(items: Array) -> void:
	var present := {}
	for v in items:
		present[v.card.month] = true
	for m in _floor_slot.keys():
		if not present.has(m):
			_floor_slot.erase(m)
	for m in present:
		if not _floor_slot.has(m):
			var used: Array = _floor_slot.values()
			var slot := 0
			while used.has(slot) and slot < LayoutSpec.FLOOR_SLOTS.size() - 1:
				slot += 1
			_floor_slot[m] = slot
	var by_month := {}
	for v in items:
		if not by_month.has(v.card.month):
			by_month[v.card.month] = []
		by_month[v.card.month].append(v)
	for m in by_month:
		var group: Array = by_month[m]
		group.sort_custom(func(a: CardView, b: CardView) -> bool: return a.order < b.order)
		var base: Vector2 = LayoutSpec.FLOOR_SLOTS[_floor_slot[m]]
		for k in group.size():
			var v: CardView = group[k]
			_put(v, base + Vector2(float(k) * 12.0, float(k) * 10.0), LayoutSpec.FLOOR_SCALE, 30 + k, LayoutSpec.tilt_of(v.card_id))


## 획득패: 광·열·띠·피 네 그룹이 가로로 나란히. 그룹 안에서는 겹치고 마지막 카드 모서리에 장수 배지(피는 쌍피를 2장으로 센 환산 장수).
func _layout_captured(items: Array, seat: int, y: float) -> void:
	var groups: Array = [[], [], [], []]
	for v in items:
		var g := 3
		if v.card.tag == Card.Tag.KOOKJIN and kookjin_pee[seat]:
			groups[g].append(v)  # 쌍피로 쓴 국진은 피 묶음으로
			continue
		match v.card.type:
			Card.Type.KWANG:
				g = 0
			Card.Type.YEOL:
				g = 1
			Card.Type.TEE:
				g = 2
		groups[g].append(v)
	var cw := CardView.SIZE.x * LayoutSpec.CAP_SCALE
	var ch := CardView.SIZE.y * LayoutSpec.CAP_SCALE
	for g in 4:
		var row: Array = groups[g]
		row.sort_custom(func(a: CardView, b: CardView) -> bool: return a.order < b.order)
		var x0: float = LayoutSpec.GROUP_X[g]
		var gw: float = LayoutSpec.GROUP_W[g]
		var pitch := 0.0
		if row.size() > 1:
			pitch = minf(cw * 0.6, (gw - cw) / float(row.size() - 1))
		for i in row.size():
			_put(row[i], Vector2(x0 + float(i) * pitch, y), LayoutSpec.CAP_SCALE, 40 + i)
		_update_badge(seat, g, row, x0 + pitch * float(maxi(row.size() - 1, 0)), y, cw, ch)


## 배지 숫자: 광·열·띠는 장수, 피는 피 환산 장수(일반 피 1, 쌍피·보너스·쌍피로 쓴 국진 2). 점수 계산과 같은 기준이다.
func _badge_value(g: int, row: Array, seat: int) -> int:
	if g != 3:
		return row.size()
	var total := 0
	for v in row:
		var c: Card = v.card
		total += 2 if (c.tag == Card.Tag.KOOKJIN and kookjin_pee[seat]) else c.pee_value()
	return total


func _update_badge(seat: int, g: int, row: Array, last_x: float, y: float, cw: float, ch: float) -> void:
	var key := "%d:%d" % [seat, g]
	if not badges.has(key):
		var l := Label.new()
		l.add_theme_font_size_override("font_size", UiTheme.FONT_SMALL)
		l.add_theme_color_override("font_color", UiTheme.TEXT)
		l.add_theme_stylebox_override("normal", UiTheme.box_style(UiTheme.BADGE_BG))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.z_index = 100
		add_child(l)
		badges[key] = l
	var b: Label = badges[key]
	b.visible = not row.is_empty()
	b.text = str(_badge_value(g, row, seat))
	b.position = Vector2(last_x + cw - 26.0, _shift(y) + ch - 28.0)


## 손패 카드의 표시 상태: 낼 수 있는 카드 id 목록을 받아 맞는 카드 위에 삼각 표시, 낼 수 없는 카드는 흐리게.
## open_ids 는 matching_ids 중 같은 월 패가 아직 숨어 있는 카드(초록 삼각). 비우면 모두 회색.
## shake_ids 는 바닥에 짝이 없어 흔들 수 있는 카드(종), dead_ids 는 바닥에 짝이 없는 두 장 짝인데 나머지 두 장이 이미 먹힌 카드(회색 삼각).
## bomb_ids 는 같은 월 3장을 들고 바닥에 1장이 남아 폭탄을 낼 수 있는 카드(폭탄).
## 비우면 모두 원래대로.
func mark_hand(playable_ids: Array, matching_ids: Array, open_ids: Array = [], shake_ids: Array = [], dead_ids: Array = [], bomb_ids: Array = []) -> void:
	for id in views:
		var v: CardView = views[id]
		if v.zone != Z.HAND or v.seat != my_seat:
			continue
		if playable_ids.is_empty():
			v.set_marker(0)
			v.set_interactive(false)
		elif matching_ids.has(id):
			v.set_marker(5 if bomb_ids.has(id) else (3 if open_ids.has(id) else 1))
			v.set_interactive(true)
		elif playable_ids.has(id):
			v.set_marker(4 if shake_ids.has(id) else (1 if dead_ids.has(id) else 0))
			v.set_interactive(true)
		else:
			v.set_marker(2)
			v.set_interactive(false)


func set_lift(id: int) -> void:
	for k in views:
		views[k].lift = (k == id)
	_compute_targets()
	_apply_targets(false)
