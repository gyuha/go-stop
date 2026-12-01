extends Control
## 상대(방) 선택: 3열 카드 그리드(스크롤)와 고른 상대의 상세, [대결 시작]. 캐릭터가 곧 방이다.
## 카드를 탭하면 고르고 시작 버튼이 고른 상대로 한 판을 연다. 입장금이 모자란 상대는 살펴볼 수만 있다.
## 배치는 assets/stage_select/layout.json(1080×1920 기준)을 따른다. 그림은 줄인 복사본(ui/)을 쓴다.

const UI_DIR := "res://assets/stage_select/ui/"
const DESIGN := Vector2(1080, 1920)
const CREAM := Color("fff3cc")
const GOLD := Color("f8cc45")
const COLUMNS := 3
const GAP_X := 18
const GAP_Y := 15
const VIEWPORT := Rect2(90, 490, 900, 625)  # 카드 그리드가 보이는 사각형(디자인 좌표)
const TRACK := Rect2(995, 512, 10, 558)
const PANEL := Rect2(70, 1150, 940, 480)
const PANEL_LOCKED_H := 530.0
const PANEL_MARGIN := Vector2i(48, 48)  # 나인패치 여백(줄인 그림 기준)
const START_RECT := Rect2(130, 1645, 820, 260)
const BALANCE_RECT := Rect2(95, 235, 510, 132)  # 보유 N냥(글자는 칸에 맞춰 줄인다)
const BALANCE_FONT := 100
const RECHARGE_RECT := Rect2(630, 235, 375, 165)  # "＋ 충전" 버튼
const START_LOCKED_RECT := Rect2(130, 1700, 820, 205)
const DISABLED_ALPHA := 0.45

var app: App
var stage: Control
var background: TextureRect
var dim: ColorRect
var wallet_panel: NinePatchRect
var balance_exact: Label
var balance_caption: Label
var grid_panel: NinePatchRect
var balance_label: Label
var heading_label: Label
var back_button: Button
var back_label: Label
var recharge_button: Button  # 충전("＋ 충전")
var recharge_label: Label
var recharge_coin: RechargeMultiplierBadge
var recharge_badge: Label  # 적용된 충전 배율(×3 …)
var recharge_emphasis := false  # 입장금이 모자라는 상대를 골랐을 때 버튼을 강조한다
var scroll: ScrollContainer
var grid: GridContainer
var room_buttons: Dictionary = {}  # room id → CharacterCard
var scroll_track: ColorRect
var scroll_thumb: ColorRect
var selected_id := ""
var reveal_after_layout := false  # 마지막에 플레이한 상대로 열렸으면 그 카드가 보이도록 스크롤한다
var detail_panel: NinePatchRect
var detail_portrait: TextureRect
var portrait_animation: CharacterPortrait
var detail_name: Label
var detail_level: Label
var detail_archetype: Label
var detail_traits: Label  # 성격
var detail_line: Label  # 대사
var detail_scroll: ScrollContainer  # 성격·대사만 스크롤(이름·점당은 고정)
var detail_separator: ColorRect
var point_label: Label
var point_value: Label
var entry_label: Label
var entry_value: Label
var deficit_label: Label
var start_button: Button
var start_label: Label
var start_art: TextureRect
var _built := false


func build_ui() -> void:
	if _built:
		return
	_built = true
	set_anchors_preset(Control.PRESET_FULL_RECT)
	background = _picture(load(UI_DIR + "background.webp"))
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(background)
	dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.18)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	stage = Control.new()
	stage.size = DESIGN
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	back_button = _action_button(Rect2(35, 35, 300, 100))
	back_label = _text("처음으로", 32, Rect2(30, 31, 240, 45))
	back_label.position = Vector2(30, 28)
	back_button.add_child(back_label)
	# 최신 시안: 보유 라벨·금액·정확액은 왼쪽 한 묶음, 큰 충전 버튼은 같은 한지 카드 오른쪽.
	wallet_panel = _design_panel("wallet_paper.webp", Rect2(45, 175, 990, 245))
	stage.add_child(wallet_panel)
	balance_caption = _text("보유", 30, Rect2(95, 190, 510, 42), Color("143d37"))
	balance_caption.add_theme_constant_override("outline_size", 0)
	stage.add_child(balance_caption)
	balance_label = _text("", BALANCE_FONT, BALANCE_RECT, GOLD)
	balance_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	var numeric_font := FontVariation.new()
	numeric_font.base_font = load("res://assets/fonts/Fredoka.ttf")
	numeric_font.variation_opentype = {2003265652: 700.0}
	numeric_font.fallbacks = [load("res://assets/fonts/TmoneyRoundWindExtraBold.otf")]
	balance_label.add_theme_font_override("font", numeric_font)
	balance_label.add_theme_color_override("font_outline_color", Color("573000"))
	balance_label.add_theme_constant_override("outline_size", 12)
	balance_label.add_theme_color_override("font_shadow_color", Color("77410a"))
	balance_label.add_theme_constant_override("shadow_offset_y", 6)
	balance_exact = _text("", 28, Rect2(95, 355, 510, 42), Color("493019"))
	balance_exact.add_theme_constant_override("outline_size", 0)
	stage.add_child(balance_exact)
	stage.add_child(balance_label)
	recharge_button = _action_button(RECHARGE_RECT)
	recharge_button.focus_mode = Control.FOCUS_ALL
	var old_charge_art := recharge_button.get_child(0)
	recharge_button.remove_child(old_charge_art)
	old_charge_art.queue_free()
	var charge_art := NinePatchRect.new()
	charge_art.texture = load(UI_DIR + "recharge_button_coin.webp")
	charge_art.patch_margin_left = 300
	charge_art.patch_margin_right = 300
	charge_art.scale = Vector2(0.5, 0.5)
	charge_art.size = Vector2(RECHARGE_RECT.size.x * 2.0, 312)
	charge_art.position.y = (RECHARGE_RECT.size.y - 156) / 2.0
	charge_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	recharge_button.add_child(charge_art)
	recharge_label = _text("＋ 충전", 52, Rect2(20, 48, RECHARGE_RECT.size.x - 40.0, 68))
	recharge_button.add_child(recharge_label)
	# Visible red-face center: source bbox center(630,155), mapped through the 0.5 NinePatch.
	var red_center := Vector2(RECHARGE_RECT.size.x / 2.0, charge_art.position.y + 155.0 * 0.5)
	recharge_label.size = recharge_label.get_combined_minimum_size().max(Vector2(RECHARGE_RECT.size.x - 40.0, 68))
	recharge_label.position = red_center - recharge_label.size / 2.0
	recharge_coin = RechargeMultiplierBadge.new()
	recharge_coin.build(load(UI_DIR + "multiplier_coin.webp"))
	recharge_coin.corner_center = RECHARGE_RECT.position + Vector2(RECHARGE_RECT.size.x - 2.5, charge_art.position.y + 2.0)
	recharge_coin.large_badge_bottom = RECHARGE_RECT.position.y + recharge_label.position.y - 8.0
	stage.add_child(recharge_coin)
	recharge_badge = recharge_coin.value_label
	recharge_button.pressed.connect(func() -> void: app.show_recharge())
	heading_label = _text("", 40, Rect2(0, 0, 0, 0))
	heading_label.visible = false
	stage.add_child(heading_label)
	_build_grid()
	_build_detail()
	start_button = _action_button(START_RECT)
	start_art = start_button.get_child(0)
	start_label = _text("대결 시작", 54, Rect2(100, 95, 620, 86))
	start_button.add_child(start_label)
	back_button.pressed.connect(func() -> void: app.go("title"))
	start_button.pressed.connect(_start)
	resized.connect(_fit)
	_fit()


func _design_panel(filename: String, rect: Rect2) -> NinePatchRect:
	var panel := NinePatchRect.new()
	panel.texture = load(UI_DIR + filename)
	panel.position = rect.position
	panel.size = rect.size
	panel.patch_margin_left = 48
	panel.patch_margin_right = 48
	panel.patch_margin_top = 48
	panel.patch_margin_bottom = 48
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel


func _fit() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var available := Rect2(Vector2.ZERO, size)
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var screen_size := DisplayServer.screen_get_size()
		if safe.size.x > 0 and safe.size.y > 0 and screen_size.x > 0 and screen_size.y > 0:
			var ratio := size / Vector2(screen_size)
			available = Rect2(Vector2(safe.position) * ratio, Vector2(safe.size) * ratio)
	_fit_available(available)


func _fit_available(available: Rect2) -> void:
	var k := minf(available.size.x / DESIGN.x, available.size.y / DESIGN.y)
	stage.scale = Vector2(k, k)
	stage.position = available.position + (available.size - DESIGN * k) * 0.5


func _picture(tex: Texture2D) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _text(text: String, font: int, rect: Rect2, color: Color = CREAM) -> Label:
	var l := Label.new()
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD  # 띄어쓰기에서만 줄을 바꾼다(글자 중간에서 끊지 않음)
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## 광택 버튼 그림(원본 빈 버튼)을 깐 버튼. 글자는 따로 올린다.
func _action_button(rect: Rect2) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.position = rect.position
	b.size = rect.size
	var art := _picture(load(UI_DIR + "action_button.webp"))
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(art)
	b.button_down.connect(func() -> void: b.modulate.v = 0.78)
	b.button_up.connect(func() -> void: b.modulate.v = 1.0)
	stage.add_child(b)
	return b


func _build_grid() -> void:
	grid_panel = _design_panel("scroll_teal.webp", Rect2(45, 430, 990, 705))
	stage.add_child(grid_panel)
	scroll = ScrollContainer.new()
	scroll.position = VIEWPORT.position
	scroll.size = VIEWPORT.size
	scroll.clip_contents = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER  # 막대는 아래에서 금색으로 직접 그린다
	stage.add_child(scroll)
	grid = GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", GAP_X)
	grid.add_theme_constant_override("v_separation", GAP_Y)
	scroll.add_child(grid)
	for r in Rooms.all():
		var card := CharacterCard.new()
		card.setup(r)
		var id: String = r["id"]
		card.pressed.connect(func() -> void: select(id))
		grid.add_child(card)
		room_buttons[id] = card
	scroll_track = ColorRect.new()
	scroll_track.position = TRACK.position
	scroll_track.size = TRACK.size
	scroll_track.color = Color(CREAM, 0.2)
	scroll_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(scroll_track)
	scroll_thumb = ColorRect.new()
	scroll_thumb.color = Color(GOLD, 0.9)
	scroll_thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(scroll_thumb)
	scroll.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _update_thumb())
	scroll.resized.connect(_update_thumb)
	_update_thumb()


## 금색 막대: 길이는 보이는 높이/내용 높이, 위치는 스크롤 위치.
func _update_thumb() -> void:
	var content := maxf(grid.get_combined_minimum_size().y, 1.0)
	var view := scroll.size.y
	var h := clampf(TRACK.size.y * view / content, 20.0, TRACK.size.y)
	var span := maxf(content - view, 1.0)
	var t := clampf(float(scroll.scroll_vertical) / span, 0.0, 1.0)
	scroll_thumb.size = Vector2(TRACK.size.x, h)
	scroll_thumb.position = Vector2(TRACK.position.x, TRACK.position.y + (TRACK.size.y - h) * t)


func _build_detail() -> void:
	detail_panel = NinePatchRect.new()
	detail_panel.texture = load(UI_DIR + "detail_paper.webp")
	detail_panel.patch_margin_left = PANEL_MARGIN.x
	detail_panel.patch_margin_right = PANEL_MARGIN.x
	detail_panel.patch_margin_top = PANEL_MARGIN.y
	detail_panel.patch_margin_bottom = PANEL_MARGIN.y
	detail_panel.position = PANEL.position
	detail_panel.size = PANEL.size
	detail_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(detail_panel)
	detail_portrait = _picture(null)
	detail_portrait.position = Vector2(35, 1138)
	detail_portrait.size = Vector2(430, 457)
	stage.add_child(detail_portrait)  # 패널 위에 걸쳐 그린다(자르지 않음)
	portrait_animation = CharacterPortrait.attach(detail_portrait, "min_jun")
	detail_name = _text("", 52, Rect2(485, 1170, 465, 75))
	stage.add_child(detail_name)
	detail_level = _text("", 32, Rect2(485, 1250, 110, 45))
	stage.add_child(detail_level)
	detail_archetype = _text("", 32, Rect2(615, 1250, 335, 45), GOLD)
	stage.add_child(detail_archetype)
	detail_scroll = ScrollContainer.new()
	detail_scroll.position = Vector2(485, 1300)
	detail_scroll.size = Vector2(465, 150)
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stage.add_child(detail_scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	detail_scroll.add_child(col)
	detail_traits = _text("", 32, Rect2(0, 0, 465, 0))
	detail_traits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(detail_traits)
	detail_line = _text("", 34, Rect2(0, 0, 465, 0))
	detail_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(detail_line)
	detail_separator = ColorRect.new()
	detail_separator.position = Vector2(485, 1458)
	detail_separator.size = Vector2(465, 2)
	detail_separator.color = Color(GOLD, 0.35)
	detail_separator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(detail_separator)
	point_label = _text("점당", 32, Rect2(485, 1474, 215, 40))
	point_value = _text("", 42, Rect2(485, 1520, 215, 58))
	entry_label = _text("입장료", 32, Rect2(730, 1474, 220, 40))
	entry_value = _text("", 42, Rect2(730, 1520, 220, 58))
	deficit_label = _text("", 30, Rect2(150, 1584, 780, 40), Color("8b251b"))  # 잠긴 패널(1150~1680)의 아래 테두리(약 1632~)를 피해 점당 줄(~1578) 바로 아래 빈 칸에 둔다
	for l in [point_label, point_value, entry_label, entry_value, deficit_label]:
		l.add_theme_color_override("font_color", Color("34230e"))
		l.add_theme_constant_override("outline_size", 0)
		stage.add_child(l)
	for l in [detail_name, detail_level, detail_traits, detail_line]:
		l.add_theme_color_override("font_color", Color("34230e"))
		l.add_theme_constant_override("outline_size", 0)


func setup(_params: Dictionary) -> void:
	build_ui()
	app.game_no = 0  # 방에서 나왔으니 판 번호를 초기화한다
	if selected_id == "":
		var last := str(app.wallet.profile.get("last_room", ""))  # 마지막에 플레이한 상대, 모르면 첫 캐릭터
		if Rooms.by_id(last).is_empty():
			selected_id = Rooms.all()[0]["id"]
		else:
			selected_id = last
			reveal_after_layout = true
	refresh()
	if reveal_after_layout:
		reveal_after_layout = false
		_reveal(selected_id)  # 첫 캐릭터는 원래 맨 위에 보이니 마지막 상대가 있을 때만 스크롤한다
	if app.wallet.is_bankrupt():
		app.show_bankrupt()


func refresh() -> void:
	var bal := app.wallet.balance
	var display := LobbyMoney.display(bal, balance_label.get_theme_font("font"), BALANCE_FONT, BALANCE_RECT.size.x - 24)
	balance_label.text = display.text
	balance_label.add_theme_font_size_override("font_size", display.font_size)
	balance_label.size = BALANCE_RECT.size
	balance_exact.text = UI.money(maxi(0, bal)) + "냥"
	balance_exact.visible = display.abbreviated
	balance_exact.add_theme_font_size_override("font_size", UI.fit_font_size(balance_exact.text, 28, 22, 498))
	balance_exact.size = Vector2(510, 42)
	for r in Rooms.all():
		(room_buttons[r["id"]] as CharacterCard).set_locked(not Rooms.is_unlocked(r, bal))
	_update_recharge()
	select(selected_id)


## "＋ 충전" 버튼: 오늘 횟수를 다 쓰면 비활성("오늘 완료"). 단 보유금이 가장 싼 방 입장금 미만이면 횟수와 상관없이 켜 둔다.
## 적용되는 이벤트 배율이 있으면 배지로 보여 준다.
func _update_recharge() -> void:
	var can := app.wallet.can_recharge()
	recharge_button.disabled = not can
	recharge_label.text = "＋ 충전" if can else "오늘 완료"
	recharge_button.modulate.a = 1.0 if can else DISABLED_ALPHA
	var mult := int(app.wallet.recharge_quote(false)["mult"]) if can else 1
	recharge_coin.set_multiplier(mult, mult > 1)


## 입장금이 모자라는 상대를 골랐을 때(충전이 필요한 순간) 버튼 글자를 금색으로 강조한다.
func _set_recharge_emphasis(on: bool) -> void:
	recharge_emphasis = on
	recharge_label.add_theme_color_override("font_color", GOLD if on else CREAM)


## 고른 카드가 그리드 스크롤 안에서 보이도록 그 줄을 가운데로 가져온다(배치가 계산된 뒤인 다음 프레임에).
func _reveal(id: String) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var card := room_buttons.get(id) as CharacterCard
	if card == null or not is_instance_valid(card):
		return
	var target := card.position.y - (scroll.size.y - card.size.y) * 0.5
	scroll.scroll_vertical = int(clampf(target, 0.0, maxf(grid.get_combined_minimum_size().y - scroll.size.y, 0.0)))


## 상대를 고른다: 카드 테두리, 상세 패널, 시작 버튼 상태가 따라 바뀐다.
func select(id: String) -> void:
	var r := Rooms.by_id(id)
	if r.is_empty():
		return
	selected_id = id
	for k in room_buttons:
		(room_buttons[k] as CharacterCard).set_selected(k == id)
	detail_portrait.texture = load(r["portrait"])
	portrait_animation.set_character(str(r["character"]))
	portrait_animation.set_playing(true)
	detail_name.text = str(r["name"])
	detail_level.text = "Lv.%d" % int(r["level"])
	detail_archetype.text = str(r["grade"])
	detail_traits.text = _wrap(str(r["personality"]), 32, 465.0)
	detail_line.text = _wrap("“%s”" % r["signature_line"], 34, 465.0)
	detail_scroll.scroll_vertical = 0
	point_value.text = "%s냥" % UI.money(int(r["point"]))
	entry_value.text = "%s냥" % UI.money(int(r["money"]))
	for value in [point_value, entry_value]:
		value.autowrap_mode = TextServer.AUTOWRAP_OFF
		value.add_theme_font_size_override("font_size", UI.fit_font_size(value.text, 42, 26, value.size.x - 12))
	var open := Rooms.is_unlocked(r, app.wallet.balance)
	_set_recharge_emphasis(not open and not recharge_button.disabled)
	deficit_label.visible = not open
	deficit_label.text = "" if open else "입장금이 %s냥 모자라요" % UI.money(int(r["money"]) - app.wallet.balance)
	deficit_label.add_theme_font_size_override("font_size", UI.fit_font_size(deficit_label.text, 30, 20, deficit_label.size.x - 20))
	detail_panel.size.y = PANEL.size.y if open else PANEL_LOCKED_H
	start_button.disabled = not open
	start_button.modulate.a = 1.0 if open else DISABLED_ALPHA
	start_label.text = "대결 시작" if open else "입장금 부족"
	_place_start(open)


## 잠긴 상대를 고르면 패널이 늘어나는 만큼 시작 버튼을 내린다(높이 205).
func _place_start(open: bool) -> void:
	var rect := START_RECT if open else START_LOCKED_RECT
	start_button.position = rect.position
	start_button.size = rect.size
	start_label.position = Vector2(100, 95 if open else 70)


## 띄어쓰기에서만 줄을 바꾼다. Godot 의 자동 줄바꿈은 한글을 글자 중간에서도 끊어(승부한/다) 직접 나눈다.
func _wrap(text: String, font_size: int, width: float) -> String:
	var font := ThemeDB.fallback_font if ThemeDB.get_project_theme() == null else ThemeDB.get_project_theme().default_font
	if font == null:
		font = ThemeDB.fallback_font
	var lines: Array[String] = []
	var line := ""
	for word in text.split(" ", false):
		var tryout := word if line == "" else line + " " + word
		if line != "" and font.get_string_size(tryout, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
			lines.append(line)
			line = word
		else:
			line = tryout
	lines.append(line)
	return "\n".join(lines)


func _start() -> void:
	var r := Rooms.by_id(selected_id)
	if app.current != self or app.current_name != "lobby":
		return
	if not r.is_empty() and Rooms.is_unlocked(r, app.wallet.balance):
		app.start_match(r)
