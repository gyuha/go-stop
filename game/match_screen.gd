class_name MatchScreen
extends Control
## 게임 화면: 보드·점수·팝업을 조립하고 MatchController 를 돌린다.
## 사람 입력 흐름: 카드 탭 → (재탭으로 확인) → 선택지가 여럿이면 팝업 → HumanController.submit.

signal match_finished(result: Dictionary, state: GameState)
signal result_chosen(choice: String)
signal leave_requested

const SelectFloorPopup := preload("res://game/popups/select_floor_popup.tscn")
const ShakePopup := preload("res://game/popups/shake_popup.tscn")
const MenuPopup := preload("res://game/popups/menu_popup.tscn")
const KookjinPopup := preload("res://game/popups/kookjin_popup.tscn")
const GoStopPopup := preload("res://game/popups/go_stop_popup.tscn")
const ResultPopup := preload("res://game/popups/result_popup.tscn")
const ResultPopupScript := preload("res://game/popups/result_popup.gd")
const EndNoticePopup := preload("res://game/popups/end_notice_popup.tscn")
const RedealNoticePopup := preload("res://game/popups/redeal_notice_popup.tscn")
const REDEAL_NOTICE_SEC := 2.0

var engine := RuleEngine.new()
var state: GameState
var board: BoardView
var presenter: Presenter
var match_controller: MatchController
var human: HumanController
var my_seat: int = 0
var tap_mode: String = "double"  # "double": 탭으로 선택 → 다시 탭으로 내기 · "single": 한 번에 내기
var show_result: bool = true
var active_popup: PopupBase = null
var selected_card_id: int = -1
var dealing := false  # 판 시작 분배 연출 중
var _deal_count := 0
var finished: bool = false
var _started_finished := false  # 시작하자마자 끝난 판(총통)이면 재생할 이벤트가 없어 끝 연출을 따로 한다
var _has_human := true  # 사람 좌석이 있는 판만 끝난 이유 안내를 띄운다(NPC 끼리의 자동 판은 건너뜀)
var leave_button: Button  # = top_bar.menu_button (메뉴)
var top_bar: TopBar
var opp_row: InfoRow
var my_row: InfoRow
var tag_labels: Array = []  # 임박 태그(Label)
var completed_badges: Array[CompletedSetBadges] = []
var stamps: Dictionary = {}  # 피박 경고 스탬프: seat → Label
var room: Dictionary = {}
var app: Node = null  # (App 타입으로 쓰면 App↔MatchScreen 순환 참조가 생겨 린트가 실패한다) App 이 화면을 열 때 넣어 준다. 있으면 메뉴 팝업에서 설정을 바꿀 수 있다
var game_no: int = 1
var my_balance: int = -1  # 음수면 표시하지 않는다

var _legal: Array = []
var _pending: PendingDecision = null
var _turn_label: Label
var _banner_rect: BrushBanner
var _banner_label: Label
var _payment_label: Label
var safe_insets_override := Vector2(-1, -1)  # 위·아래 안전 영역을 직접 정한다(테스트용). 음수면 기기에서 읽는다
var layout_offsets := {"top": 0.0, "mid": 0.0, "bottom": 0.0}  # 구역별 y 이동량(LayoutSpec.offsets)
var _banner_version: int = 0
var _popup_layer: Control
var _bar_fill: ColorRect  # 상단 바 색을 창 전체 너비로 잇는 띠
var stage: Control  # 720×1280 기준 화면. 창이 더 크면 가운데에 놓는다(배경과 팝업은 창 전체)
var _sfx: Dictionary = {}
var _names: Array = ["나", "상대"]
var go_effect: GoEffect
var combo_effect: ComboEffect
var _event_seat_label: Label  # 중앙 GO/STOP의 주체를 짧게 표시한다. 글자와 함께 숨는다.


## 판 가운데(바닥판 쪽) 요소의 기준 y(720×1280). 높은 화면에서는 가운데 이동량만큼 내려간다.
const TURN_LABEL_Y := 700.0
const BANNER_RECT_Y := 430.0
const BANNER_LABEL_Y := 500.0
const PAYMENT_LABEL_Y := 622.0


func _ready() -> void:
	build_ui()


## 멱등. _ready 보다 먼저 호출해도 되고(테스트·SceneTree 초기화 중), 여러 번 불러도 한 번만 만든다.
func build_ui() -> void:
	if board != null:
		return
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	if ResourceLoader.exists("res://assets/ui/bg_felt.webp"):
		bg.texture = load("res://assets/ui/bg_felt.webp")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)
	_bar_fill = ColorRect.new()
	_bar_fill.color = UiTheme.BAR
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar_fill)
	stage = Control.new()
	stage.size = LayoutSpec.CANVAS
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	resized.connect(_fit)
	_fit()
	board = BoardView.new()
	stage.add_child(board)
	presenter = Presenter.new()
	presenter.board = board
	add_child(presenter)
	match_controller = MatchController.new()
	add_child(match_controller)
	human = HumanController.new()
	top_bar = TopBar.new()
	top_bar.z_index = 150
	stage.add_child(top_bar)
	leave_button = top_bar.menu_button
	leave_button.pressed.connect(_on_leave_pressed)
	opp_row = InfoRow.new()
	opp_row.position = Vector2(0, LayoutSpec.OPP_INFO_Y)
	stage.add_child(opp_row)
	my_row = InfoRow.new()
	my_row.position = Vector2(0, LayoutSpec.MY_INFO_Y)
	stage.add_child(my_row)
	_turn_label = _make_label(Vector2(250, TURN_LABEL_Y), UiTheme.FONT_NORMAL)
	_turn_label.size = Vector2(220, 40)
	_turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_rect = BrushBanner.new()
	_banner_rect.position = Vector2(110, BANNER_RECT_Y)
	_banner_rect.size = Vector2(500, 220)
	_banner_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_banner_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_banner_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_rect.z_index = 200
	_banner_rect.visible = false
	stage.add_child(_banner_rect)
	_banner_label = _make_label(Vector2(110, BANNER_LABEL_Y), 64)
	_banner_label.size = Vector2(500, 90)
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.z_index = 200
	_banner_label.visible = false
	_payment_label = _make_label(Vector2(110, PAYMENT_LABEL_Y), 48)
	_payment_label.size = Vector2(500, 64)
	_payment_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_payment_label.add_theme_color_override("font_color", UiTheme.GOLD)
	_payment_label.z_index = 200
	_payment_label.visible = false
	go_effect = GoEffect.new()
	stage.add_child(go_effect)
	_event_seat_label = Label.new()
	_event_seat_label.position = Vector2(-220, 152)
	_event_seat_label.size = Vector2(440, 40)
	_event_seat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_event_seat_label.add_theme_font_size_override("font_size", UiTheme.FONT_NORMAL)
	_event_seat_label.add_theme_color_override("font_color", UiTheme.TEXT)
	_event_seat_label.add_theme_color_override("font_outline_color", UiTheme.OUTLINE)
	_event_seat_label.add_theme_constant_override("outline_size", 3)
	_event_seat_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	go_effect.add_child(_event_seat_label)
	combo_effect = ComboEffect.new()
	stage.add_child(combo_effect)
	_popup_layer = Control.new()
	_popup_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup_layer.z_index = 300
	add_child(_popup_layer)
	human.requested.connect(_on_human_request)
	presenter.banner.connect(_on_banner)
	presenter.side_payment.connect(_on_side_payment)
	presenter.go_announced.connect(_on_go_announced)
	presenter.stop_announced.connect(_on_stop_announced)
	presenter.combo_announced.connect(_on_combo_announced)
	presenter.foreground_sound_delay = _foreground_sound_delay
	presenter.effects_skipped.connect(_cancel_go_effect)
	presenter.sfx.connect(_on_sfx)
	board.card_dealt.connect(_on_card_dealt)
	presenter.score_changed.connect(_on_score)
	match_controller.applied.connect(_on_applied)
	match_controller.played.connect(_on_played)
	match_controller.thinking.connect(_on_thinking)
	match_controller.finished.connect(_on_finished)
	_fit()  # 위에서 만든 요소를 현재 창 높이에 맞춰 놓는다


## 창이 720×1280보다 크면(stretch=expand) 남는 폭은 양쪽에 똑같이 나눠 가운데에 놓는다.
## 남는 높이는 위 묶음은 맨 위, 아래 묶음은 맨 아래에 붙이고 가운데 바닥판 쪽에 쓴다(LayoutSpec.offsets).
## 상단 바의 색 띠는 화면 맨 위부터 창 너비로 잇는다.
func _fit() -> void:
	var insets := _safe_insets()
	layout_offsets = LayoutSpec.offsets(size.y, insets.x, insets.y)
	stage.position = Vector2(floorf(maxf(size.x - LayoutSpec.CANVAS.x, 0.0) * 0.5), 0.0)
	_apply_layout()


## 위·아래 안전 영역(노치·상태 바·제스처 바)의 높이를 창 좌표로 돌려준다. 모바일이 아니면 0.
func _safe_insets() -> Vector2:
	if safe_insets_override.x >= 0.0:
		return safe_insets_override
	if not OS.has_feature("mobile") or size.y <= 0.0:
		return Vector2.ZERO
	var safe := DisplayServer.get_display_safe_area()
	var screen_h := float(DisplayServer.screen_get_size().y)
	if safe.size.y <= 0 or screen_h <= 0.0:
		return Vector2.ZERO
	var ratio := size.y / screen_h
	return Vector2(float(safe.position.y) * ratio, maxf(screen_h - float(safe.end.y), 0.0) * ratio)


func _shift(y: float) -> float:
	return LayoutSpec.shift_y(y, layout_offsets)


## 구역별 y 이동량을 화면 요소에 반영한다. 창 크기가 바뀔 때마다 부른다.
func _apply_layout() -> void:
	if board == null or go_effect == null:
		return
	var top_dy: float = layout_offsets["top"]
	_bar_fill.position = Vector2.ZERO
	_bar_fill.size = Vector2(maxf(size.x, LayoutSpec.CANVAS.x), top_dy + LayoutSpec.TOPBAR_H)
	top_bar.position.y = _shift(0.0)
	opp_row.position.y = _shift(LayoutSpec.OPP_INFO_Y)
	my_row.position.y = _shift(LayoutSpec.MY_INFO_Y)
	_turn_label.position.y = _shift(TURN_LABEL_Y)
	_banner_rect.position.y = _shift(BANNER_RECT_Y)
	_banner_label.position.y = _shift(BANNER_LABEL_Y)
	_payment_label.position.y = _shift(PAYMENT_LABEL_Y)
	go_effect.position = GoEffect.CENTER + Vector2(0.0, float(layout_offsets["mid"]))
	board.set_layout_offsets(layout_offsets)
	if state != null:
		refresh_hints()


func _make_label(pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", UiTheme.TEXT)
	l.add_theme_color_override("font_outline_color", UiTheme.OUTLINE)
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(l)
	return l


## params: seed, dealer, config, nagari_streak, state(복원), my_seat, speed, tap_mode,
##         controllers([PlayerController, PlayerController]) 또는 seat_kinds(["human","npc:2"]), names, show_result,
##         room(방 사전), game_no(N판째), my_balance(보유 냥, 음수면 표시 안 함)
func setup(params: Dictionary) -> void:
	build_ui()
	_cancel_go_effect()
	finished = false
	my_seat = params.get("my_seat", 0)
	tap_mode = params.get("tap_mode", "double")
	board.floor_shake_enabled = params.get("floor_shake", true)
	board.vibrate_enabled = params.get("vibration", true)
	show_result = params.get("show_result", true)
	_names = params.get("names", ["나", "상대"])
	room = params.get("room", {})
	game_no = int(params.get("game_no", 1))
	my_balance = int(params.get("my_balance", -1))
	top_bar.setup(room, game_no)
	state = params.get("state", null)
	if state == null:
		state = engine.new_game(params.get("seed", 1), params.get("dealer", 0),
			params.get("config", RuleConfig.new()), params.get("nagari_streak", 0))
	set_speed(params.get("speed", 1.0))
	# 새 판이고 연출이 켜져 있으면 빈 판에서 시작해 분배를 보여 준다(이어하기·즉시 모드는 곧바로 놓는다).
	var deal_it: bool = not params.has("state") and board.speed > 0.0 and is_inside_tree()
	if deal_it:
		board.begin_deal(my_seat)
	else:
		board.build_from_state(state, my_seat)
	refresh_info()
	var controllers: Array = params.get("controllers", _controllers_from_kinds(
		params.get("seat_kinds", ["human", "npc:2"]), int(state.seed_value)))
	_has_human = controllers.has(human)
	_started_finished = state.finished
	match_controller.start(state, controllers, presenter)
	if params.has("save_hook"):
		match_controller.save_hook = params["save_hook"]
	presenter.my_seat = my_seat
	presenter.prime(state)
	if deal_it:
		if state.redeal_count > 0:
			await _show_redeal_notice()
		await _deal_then_run()
	else:
		match_controller.run()


## 바닥에 같은 월 4장이 깔려 이미 다시 나눈 판이면, 분배 연출 전에 그 사실을 잠깐 알린다(탭하면 바로 넘어간다).
func _show_redeal_notice() -> void:
	var done := [false]
	var p := _open_popup(RedealNoticePopup, state.redeal_count, func(_v: Variant) -> void: done[0] = true)
	get_tree().create_timer(REDEAL_NOTICE_SEC).timeout.connect(func() -> void: done[0] = true)
	while not done[0] and is_inside_tree():
		await get_tree().process_frame
	if active_popup == p:
		_close_popup()


## 분배 연출이 끝난 뒤 첫 결정으로 넘어간다.
func _deal_then_run() -> void:
	dealing = true
	_deal_count = 0
	await board.deal(state)
	dealing = false
	board.speed = presenter.speed
	match_controller.run()


func set_speed(value: float) -> void:
	board.speed = value
	presenter.speed = value
	match_controller.speed = value
	if value <= 0.0:
		_cancel_go_effect()


func _controllers_from_kinds(kinds: Array, seed_value: int) -> Array:
	var out: Array = []
	for seat in 2:
		var kind: String = kinds[seat]
		if kind == "human":
			out.append(human)
		else:
			var level := int(kind.trim_prefix("npc:"))
			out.append(NpcController.new(level, GameRng.new(seed_value).derive("screen-npc%d" % seat)))
	return out


# ---------------------------------------------------------------- 사람 입력

func _on_human_request(_obs: Observation, pending: PendingDecision, legal: Array) -> void:
	_pending = pending
	_legal = legal
	selected_card_id = -1
	_turn_label.text = "내 차례"
	match pending.kind:
		PendingDecision.Kind.PLAY:
			_mark_playable()
		PendingDecision.Kind.SELECT_FLOOR:
			var cards: Array = []
			for id in pending.options:
				cards.append(board.views[id].card)
			_open_popup(SelectFloorPopup, cards, func(v: Variant) -> void:
				_submit(GameAction.select_floor(my_seat, int(v))))
		PendingDecision.Kind.CHOOSE_KOOKJIN:
			_open_popup(KookjinPopup, null, func(v: Variant) -> void:
				_submit(GameAction.choose_kookjin(my_seat, bool(v))))
		PendingDecision.Kind.GO_STOP:
			var me: int = Scoring.score(state, my_seat)["total"]
			var opp: int = Scoring.score(state, 1 - my_seat)["total"]
			var data := {
				"score": me, "opp_score": opp, "go_count": state.go_count[my_seat],
				"stop_points": Settlement.points(state, my_seat, "stop")["points"],
			}
			_open_popup(GoStopPopup, data, func(v: Variant) -> void:
				_submit(GameAction.go(my_seat) if v == "go" else GameAction.stop(my_seat)))


## 같은 월 네 장이 모두 보이는 곳(바닥·양쪽 획득패·내 손)에 있으면 상대 손이나 더미에 남은 게 없다(굳은 패).
## 상대 손은 보지 않고 화면에 보이는 패만 센다.
func _month_hidden(month: int) -> bool:
	var seen := 0
	var piles: Array = [state.floor_cards, state.captured[0], state.captured[1], state.hands[my_seat]]
	for pile in piles:
		for c in pile:
			if c.month == month and not c.is_bonus() and not c.is_bomb_dummy():
				seen += 1
	return seen < 4


func _mark_playable() -> void:
	var playable: Array = []
	for a in _legal:
		match a.kind:
			GameAction.Kind.PLAY_CARD, GameAction.Kind.DECLARE_SHAKE:
				playable.append(a.card_id)
			GameAction.Kind.PLAY_BOMB:
				for id in a.card_ids:
					playable.append(id)
			GameAction.Kind.PLAY_BOMB_DUMMY:
				for id in board.zone_ids(GameEvent.Zone.HAND, my_seat):
					if board.views[id].card.is_bomb_dummy():
						playable.append(id)
	var floor_months := {}
	for id in board.zone_ids(GameEvent.Zone.FLOOR):
		floor_months[board.views[id].card.month] = true
	var matching: Array = []
	var open: Array = []
	for id in playable:
		var c: Card = board.views[id].card
		if c.is_bonus() or floor_months.has(c.month):
			matching.append(id)
			if not c.is_bonus() and not c.is_bomb_dummy() and _month_hidden(c.month):
				open.append(id)
	var shake: Array = []
	for a in _legal:
		if a.kind == GameAction.Kind.DECLARE_SHAKE:
			shake.append(a.card_id)
	var bomb: Array = []
	for a in _legal:
		if a.kind == GameAction.Kind.PLAY_BOMB:
			bomb.append_array(a.card_ids)
	var can_capture := false  # 손패 중 바닥에서 먹을 수 있는 패(보너스 제외)가 하나라도 있는가
	for id in matching:
		if not (board.views[id] as CardView).card.is_bonus():
			can_capture = true
	var dead: Array = []  # 먹을 패가 하나도 없는 턴에, 두 장 짝인데 나머지 두 장이 이미 먹혔다(더 기다릴 패가 없음)
	for id in playable:
		if can_capture:
			break
		var c: Card = board.views[id].card
		if c.is_bonus() or c.is_bomb_dummy() or matching.has(id) or shake.has(id):
			continue
		var mine := 0
		for hid in board.zone_ids(GameEvent.Zone.HAND, my_seat):
			if (board.views[hid] as CardView).card.month == c.month:
				mine += 1
		if mine == 2 and not _month_hidden(c.month):
			dead.append(id)
	board.mark_hand(playable, matching, open, shake, dead, bomb)
	for id in board.zone_ids(GameEvent.Zone.HAND, my_seat):
		var v: CardView = board.views[id]
		if not v.tapped.is_connected(_on_card_tapped):
			v.tapped.connect(_on_card_tapped)


func _actions_for(id: int) -> Array:
	var out: Array = []
	var v: CardView = board.views.get(id)
	if v != null and v.card.is_bomb_dummy():
		for a in _legal:
			if a.kind == GameAction.Kind.PLAY_BOMB_DUMMY:
				out.append(a)
		return out
	for a in _legal:
		match a.kind:
			GameAction.Kind.PLAY_CARD, GameAction.Kind.DECLARE_SHAKE:
				if a.card_id == id:
					out.append(a)
			GameAction.Kind.PLAY_BOMB:
				if a.card_ids.has(id):
					out.append(a)
	return out


func _on_card_tapped(id: int) -> void:
	if _pending == null or _pending.kind != PendingDecision.Kind.PLAY or active_popup != null:
		return
	var acts := _actions_for(id)
	if acts.is_empty():
		return
	if tap_mode == "double" and selected_card_id != id:
		selected_card_id = id
		board.set_lift(id)
		return
	selected_card_id = -1
	board.set_lift(-1)
	if acts.size() == 1:
		_submit(acts[0])
		return
	var shown: Array = [id]  # 흔들기·폭탄이면 같은 월 손패를 모두 보여 준다
	var month: int = (board.views[id] as CardView).card.month
	for hid in board.zone_ids(GameEvent.Zone.HAND, my_seat):
		var hc: Card = (board.views[hid] as CardView).card
		if hid != id and hc.month == month and not hc.is_bonus() and not hc.is_bomb_dummy():
			shown.append(hid)
	var options: Array = []
	for a in acts:
		var label := "그냥 내기"
		if a.kind == GameAction.Kind.DECLARE_SHAKE:
			label = "흔들기 선언"
		elif a.kind == GameAction.Kind.PLAY_BOMB:
			label = "폭탄 (3장)"
		options.append({"label": label, "action": a, "card_ids": shown})
	_open_popup(ShakePopup, options, func(v: Variant) -> void:
		_submit(options[int(v)]["action"]))


func _submit(a: GameAction) -> void:
	if _pending == null:
		return  # 팝업이 닫히는 프레임의 중복 클릭은 이미 확정한 결정을 다시 제출하지 않는다
	_pending = null
	_legal = []
	board.mark_hand([], [])
	_close_popup()
	human.submit(a)


# ---------------------------------------------------------------- 팝업

func _on_leave_pressed() -> void:
	if finished or active_popup != null:
		return
	var data: Variant = {"settings": app.wallet.profile["settings"].duplicate()} if app != null and app.wallet != null else null
	var p := _open_popup(MenuPopup, data, func(v: Variant) -> void:
		_close_popup()
		if v == "leave":
			_cancel_go_effect()
			leave_requested.emit())
	p.setting_changed.connect(_on_menu_setting)


## 메뉴 팝업에서 설정을 바꿨다: 첫 화면 설정과 같은 저장값에 쓰고 곧바로 적용한다.
## 소리는 App 이 적용하고, 진행 중인 판에는 속도와 카드 내기 방식을 바로 반영한다.
func _on_menu_setting(key: String, value: Variant) -> void:
	if app == null:
		return
	app.wallet.set_setting(key, value)
	app.apply_settings()
	match key:
		"speed":
			if board.speed > 0.0:  # 0 은 즉시 모드(테스트·건너뛰기)라 건드리지 않는다
				set_speed(app.wallet.speed_factor())
		"floor_shake":
			board.floor_shake_enabled = bool(value)
		"vibration":
			board.vibrate_enabled = bool(value)
		"tap_mode":
			tap_mode = str(value)
			selected_card_id = -1  # 방식이 바뀌면 이전에 골라 둔 카드는 풀어 어정쩡한 상태를 막는다
			board.set_lift(-1)


func _open_popup(scene: PackedScene, data: Variant, on_chosen: Callable) -> PopupBase:
	_close_popup()
	var p: PopupBase = scene.instantiate()
	_popup_layer.add_child(p)
	p.open(data)
	p.chosen.connect(on_chosen)
	active_popup = p
	return p


func _close_popup() -> void:
	if active_popup != null:
		active_popup.queue_free()
		active_popup = null


# ---------------------------------------------------------------- 표시

func _on_applied(s: GameState) -> void:
	_turn_label.text = ""
	if app != null and app.audio != null and s.go_count[0] + s.go_count[1] > 0:
		app.audio.play_bgm("go")


func _on_played(s: GameState) -> void:
	board.set_stock_count(s.stock.size())
	refresh_info()


func _on_thinking(seat: int) -> void:
	if seat != my_seat:
		_turn_label.text = "상대 생각 중…"


func _on_score(_seat: int, _total: int, _items: Dictionary) -> void:
	refresh_info()


## 정보줄·임박 태그·피박 스탬프를 현재 상태로 다시 그린다.
func refresh_info() -> void:
	if state == null or my_row == null:
		return
	var opp := 1 - my_seat
	var bal := UiTheme.money_text(my_balance) if my_balance >= 0 else ""
	my_row.show_state(bal, "", state.dealer == my_seat, Scoring.score(state, my_seat)["total"],
		state.shake_count[my_seat] + state.bomb_count[my_seat], state.ppuk_count[my_seat])
	var opp_hand: int = state.hands[opp].filter(func(c: Card) -> bool: return not c.is_bomb_dummy()).size()
	opp_row.show_state(str(_names[opp]), "손패 %d장" % opp_hand, state.dealer == opp,
		Scoring.score(state, opp)["total"], state.shake_count[opp] + state.bomb_count[opp], state.ppuk_count[opp])
	refresh_hints()


func refresh_hints() -> void:
	_refresh_completed_badges()
	for l in tag_labels:
		l.queue_free()
	tag_labels.clear()
	var opp := 1 - my_seat
	_add_tags(Hints.imminent(state.captured[my_seat], state.captured[opp], state.hands[my_seat], true), LayoutSpec.MY_TAG_Y)
	_add_tags(Hints.imminent(state.captured[opp], state.captured[my_seat], state.hands[my_seat], false), LayoutSpec.OPP_TAG_Y)
	var th: int = state.config.pee_bak_threshold
	var mine_pee: int = Scoring.tally(state, my_seat)["pee_value"]
	var opp_pee: int = Scoring.tally(state, opp)["pee_value"]
	_set_stamp(my_seat, Hints.pee_bak_risk(mine_pee, opp_pee, th), LayoutSpec.MY_CAP_Y)
	_set_stamp(opp, Hints.pee_bak_risk(opp_pee, mine_pee, th), LayoutSpec.OPP_CAP_Y)


func _refresh_completed_badges() -> void:
	for badges in completed_badges:
		stage.remove_child(badges)
		badges.queue_free()
	completed_badges.clear()
	for seat in 2:
		var completed := ComboCatalog.completed(state.captured[seat])
		var cap_y := LayoutSpec.MY_CAP_Y if seat == my_seat else LayoutSpec.OPP_CAP_Y
		for group in 3:
			var keys := completed.filter(func(key: String) -> bool: return ComboCatalog.group(key) == group)
			if keys.is_empty():
				continue
			var badges := CompletedSetBadges.new()
			badges.name = "CompletedSets_%d_%d" % [seat, group]
			stage.add_child(badges)
			badges.setup(keys, LayoutSpec.GROUP_W[group])
			badges.position = Vector2(LayoutSpec.GROUP_X[group], _shift(cap_y) + CompletedSetBadges.OVERLAP - badges.size.y)
			completed_badges.append(badges)


func _add_tags(tags: Array, y: float) -> void:
	var next_x := {}  # 그룹별로 태그를 가로로 이어 붙인다
	for t in tags:
		var g: int = t["group"]
		var l := Label.new()
		l.text = t["text"]
		l.add_theme_font_size_override("font_size", UiTheme.FONT_SMALL)
		l.add_theme_color_override("font_color", UiTheme.TEXT)
		l.add_theme_stylebox_override("normal", UiTheme.tag_style(t["color"]))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.position = Vector2(next_x.get(g, LayoutSpec.GROUP_X[g]), _shift(y))
		l.z_index = 120
		stage.add_child(l)
		next_x[g] = l.position.x + 92.0
		tag_labels.append(l)


func _set_stamp(seat: int, on: bool, cap_y: float) -> void:
	if not stamps.has(seat):
		var l := Label.new()
		l.text = "피박"
		l.add_theme_font_size_override("font_size", 52)
		l.add_theme_color_override("font_color", UiTheme.GOLD)
		l.add_theme_color_override("font_outline_color", UiTheme.OUTLINE)
		l.add_theme_constant_override("outline_size", 12)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.rotation = deg_to_rad(-8.0)
		l.z_index = 130
		stage.add_child(l)
		stamps[seat] = l
	var st: Label = stamps[seat]
	st.visible = on
	st.position = Vector2(LayoutSpec.GROUP_X[3] + 40.0, _shift(cap_y) + 14.0)


func _on_banner(text: String, texture_path: String) -> void:
	if board.speed <= 0.0:
		return
	_banner_version += 1
	var version := _banner_version
	if texture_path != "":
		_banner_rect.play(texture_path, board.speed)
		_banner_label.visible = false
	else:
		_banner_label.text = text
		_banner_label.visible = true
		_banner_rect.visible = false
	await get_tree().create_timer(0.9 * board.speed).timeout
	if version == _banner_version:
		_banner_rect.visible = false
		_banner_label.visible = false


## 첫뻑 등 판 도중에 바로 오가는 점수를 배너 아래에 보인다. 내가 받으면 +, 내가 내면 −.
func _on_side_payment(seat: int, score: int) -> void:
	if board.speed <= 0.0:
		return
	var point: int = int(room.get("point", 0))
	var amount := "%s냥" % UI.money(score * point) if point > 0 else "%d점" % score
	var mine := seat == my_seat
	_payment_label.text = ("+%s 받았어요" if mine else "−%s 냈어요") % amount
	_payment_label.visible = true
	await get_tree().create_timer(1.5 * board.speed).timeout
	_payment_label.visible = false


func _on_go_announced(count: int, seat: int) -> void:
	if board.speed <= 0.0 or finished or not is_inside_tree():
		return
	_cancel_combo_effect()
	_banner_version += 1
	_banner_rect.hide()
	_banner_label.hide()
	_event_seat_label.text = "%s · %d고" % ["나" if seat == my_seat else "상대", count]
	# 상대도 확정된 횟수를 표시한다. 숫자·고 자산은 두 좌석에서 공통으로 쓴다.
	if not go_effect.play_count(count, board.speed):
		_on_banner("%d고" % count, "")  # 9고를 넘으면 그림 없이 글자로만


func _on_stop_announced(seat: int) -> void:
	if board.speed <= 0.0 or finished or not is_inside_tree():
		return
	_cancel_go_effect()  # 직전 GO 연출·음원을 정리하고 같은 두 글자 노드를 재사용한다.
	_event_seat_label.text = "%s · 스톱" % ("나" if seat == my_seat else "상대")
	if not go_effect.play_stop(board.speed):
		_on_banner("스톱", "")


func _cancel_go_effect() -> void:
	_cancel_combo_effect()
	_banner_version += 1
	if _banner_rect != null:
		_banner_rect.hide()
		_banner_label.hide()
	if go_effect != null:
		go_effect.cancel()
		_event_seat_label.text = ""
	for sound in ["snd_go", "snd_stop"]:
		if _sfx.has(sound):
			_sfx[sound].stop()


func _on_combo_announced(key: String, seat: int) -> void:
	if board.speed <= 0.0 or finished or not is_inside_tree():
		return
	combo_effect.play_combo(key, board.combo_anchor(key, seat), board.speed)


func _cancel_combo_effect() -> void:
	if presenter != null:
		presenter.cancel_combos()
	if combo_effect != null:
		combo_effect.cancel()
	for sound in _sfx:
		if String(sound).begins_with("snd_combo_"):
			_sfx[sound].stop()


## 애니메이션 속도와 음원 재생 속도는 별개다. 빠른 연출에서도 앞선 음원이 끝나야 다음 소리를 시작한다.
func _foreground_sound_delay(include_go_stop: bool) -> float:
	var remaining := 0.0
	for sound in _sfx:
		if not String(sound).begins_with("snd_combo_") and not (include_go_stop and sound in ["snd_go", "snd_stop"]):
			continue
		var player: AudioStreamPlayer = _sfx[sound]
		if player.playing:
			# 위치가 끝을 지나도 종료 상태가 믹서에서 반영되기 전에는 아직 사용 중이다.
			remaining = maxf(remaining, maxf(0.025, player.stream.get_length() - player.get_playback_position()))
	return remaining


func _exit_tree() -> void:
	_cancel_go_effect()


## 분배 소리: 카드 세 장에 한 번(매 장마다 울리면 시끄럽다).
func _on_card_dealt(card_id: int) -> void:
	_deal_count += 1
	if _deal_count % 3 == 1:
		_on_sfx("snd_card_up")


func _on_sfx(sound_name: String) -> void:
	if board.speed <= 0.0 or not is_inside_tree():
		return
	if sound_name.begins_with("snd_combo_"):
		if finished:
			return
		for sound in _sfx:
			if String(sound).begins_with("snd_combo_"):
				_sfx[sound].stop()
	if not _sfx.has(sound_name):
		var path := AudioService.sfx_path(sound_name)
		if not ResourceLoader.exists(path):
			return
		var player := AudioStreamPlayer.new()
		player.stream = load(path)
		player.bus = "SFX"  # 설정의 효과음 크기(0 이면 음소거)를 따른다. 지정하지 않으면 Master 로 나가 무시된다
		add_child(player)
		_sfx[sound_name] = player
	_sfx[sound_name].play()


func _on_finished(result: Dictionary) -> void:
	_cancel_go_effect()
	finished = true
	if _started_finished:
		board.shake_floor(BoardView.END_SHAKE)  # 시작하자마자 끝난 판(총통)은 이벤트가 없어 여기서 끝 연출
	_turn_label.text = ""
	board.mark_hand([], [])
	if show_result:
		var pv: int = int(room.get("point", 0))
		var popup := _open_popup(ResultPopup, {"result": result, "my_seat": my_seat, "can_again": true, "point_value": pv}, func(v: Variant) -> void:
			result_chosen.emit(str(v)))
		_on_sfx("snd_result_victory" if result.get("winner", -1) == my_seat else "snd_result_lose")
		if ResultPopupScript.has_bak(result) and is_inside_tree():
			# 승/패 징글과 겹치지 않게 늦춘다. 그 사이 팝업이 닫혔거나 화면이 사라지면 내지 않는다.
			get_tree().create_timer(0.4).timeout.connect(func() -> void:
				if is_instance_valid(popup) and popup == active_popup:
					_on_sfx("snd_eff_bak"))
		match_finished.emit(result, state)
		return
	var notice := EndNotice.describe(state, _names) if _has_human else {}
	if notice.is_empty():
		match_finished.emit(result, state)
		return
	# 직접 고른 스톱이 아닌 끝(총통·삼뻑 등)은 이유를 먼저 보여 주고, 확인을 누르면 결과 화면으로 넘어간다.
	_open_popup(EndNoticePopup, notice, func(_v: Variant) -> void:
		_close_popup()
		match_finished.emit(result, state))


# ---------------------------------------------------------------- 테스트·자동화용

func tap_card(id: int) -> void:
	board.views[id].tap()


func popup_buttons() -> Array:
	return active_popup.buttons if active_popup != null else []


func press_popup(index: int) -> void:
	active_popup.buttons[index].pressed.emit()


func waiting_for_human() -> bool:
	return _pending != null
