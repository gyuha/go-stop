extends Control
## 결과 화면: 내 경기 결과와 실제 정산(증감·보유금)을 보여 주고 다시하기/로비 중 고른다.
## 배치·상태·동작은 assets/result_screen/layout.json 의 계약을 따른다(1080×1920 기준, 화면에 맞춰 균등 확대).
## 금액은 실제 params.delta 를 한 번만 보여 준다(점수로 다시 계산하지 않는다). 색은 부호를 따른다.

const ResultPopupScript := preload("res://game/popups/result_popup.gd")
const LAYOUT_PATH := "res://assets/result_screen/layout.json"
const IMAGE_DIR := "res://assets/result_screen/ui/"
const RESULT_AVATAR_DIR := "res://assets/avatars/results/ui/"  # 승패에 따른 상대 포즈 <캐릭터>_player_win|player_lose.webp
const DESIGN := Vector2(1080, 1920)
const POSE_LAYOUT_PATH := "res://assets/avatars/results/display.json"
const CREAM := Color("fff3cc")
const GOLD := Color("f7d970")
const PINK := Color("ff999c")
const SKY := Color("bbdcdf")
const SAND := Color("d5cba4")
const DELTA_MIN_FONT := 72
## 모든 상대의 얼굴 중심을 두는 자리(1080×1920 기준, 글씨 오른쪽). 높이는 진 셰프의 이긴 포즈에서 얼굴이 가장 잘 보인 자리.
const FACE_CENTER := Vector2(760.0, 407.0)

var app: App
var stage: Control
var background: TextureRect
var dim: ColorRect
var hero: Panel
var portrait: TextureRect
var portrait_animation: CharacterPortrait
var portrait_clip: Control
var _pose_layout: Dictionary = {}
var panel: NinePatchRect
var perspective_label: Label
var title_label: Label
var delta_label: Label
var opponent_name_label: Label
var opponent_line_label: Label
var balance_label: Label
var balance_caption: Label
var formula_label: Label
var detail_heading: Label
var detail_toggle: Button
var detail_toggle_label: Label
var detail_area: Panel
var detail_scroll: ScrollContainer
var detail_label: Label
var all_in_label: Label
var again_button: Button
var again_label: Label
var lobby_button: Button
var lobby_label: Label
var can_again := false
var details_expanded := true
var _layers: Dictionary = {}
var _built := false
var _params: Dictionary = {}
var line_rng := RandomNumberGenerator.new()  # 승리·패배 대사를 고르는 난수(테스트는 시드를 넣는다)


func build_ui() -> void:
	if _built:
		return
	_built = true
	line_rng.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for l in JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))["layers"]:
		_layers[l["id"]] = l
	background = _picture("background")
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(background)
	dim = ColorRect.new()
	dim.color = Color(0, 0, 0, float(_layers["dimmer"]["opacity"]))
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	stage = Control.new()
	stage.size = DESIGN
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	_build_hero()
	_build_panel()
	_build_buttons()
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var k := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	stage.scale = Vector2(k, k)
	stage.position = (size - DESIGN * k) * 0.5


func _r(id: String) -> Rect2:
	var l: Dictionary = _layers[id]
	return Rect2(float(l["x"]), float(l["y"]), float(l["width"]), float(l["height"]))


func _picture(id: String) -> TextureRect:
	var t := TextureRect.new()
	if id != "":
		t.texture = load(IMAGE_DIR + "%s.webp" % id)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _text(id: String, parent: Node, text: String = "") -> Label:
	var d: Dictionary = _layers[id]
	var l := Label.new()
	l.text = text if text != "" else str(d["text"])
	var r := _r(id)
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = {"left": HORIZONTAL_ALIGNMENT_LEFT, "right": HORIZONTAL_ALIGNMENT_RIGHT}.get(str(d["align"]), HORIZONTAL_ALIGNMENT_CENTER)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", int(d["font_size"]))
	l.add_theme_color_override("font_color", Color(str(d["color"])))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.45))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _box(color: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	return s


func _build_hero() -> void:
	hero = Panel.new()
	var hr := _r("hero_glow")
	hero.position = hr.position
	hero.size = hr.size
	var hd: Dictionary = _layers["hero_glow"]
	hero.add_theme_stylebox_override("panel", _box(Color(Color(str(hd["color"])), float(hd["opacity"])), int(hd["corner_radius"])))
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(hero)
	# 상대 그림: 캔버스 가장자리에서만 잘리고, 정산 패널(z14)보다 아래(z12)에 그려 하체를 패널이 가린다.
	var clip: Dictionary = _layers["opponent"]["clipping"]
	portrait_clip = Control.new()
	portrait_clip.position = Vector2(float(clip["x"]), float(clip["y"]))
	portrait_clip.size = Vector2(float(clip["width"]), float(clip["height"]))
	portrait_clip.clip_contents = true
	portrait_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(portrait_clip)
	portrait = _picture("")
	var pr := _r("opponent")
	portrait.position = pr.position - portrait_clip.position
	portrait.size = pr.size
	portrait_clip.add_child(portrait)
	portrait_animation = CharacterPortrait.attach(portrait, "min_jun")
	portrait_animation.set_blink_enabled(true)
	perspective_label = _text("perspective", stage)
	title_label = _text("result_title", stage)
	delta_label = _text("delta", stage)
	opponent_name_label = _text("opponent_name", stage)
	opponent_line_label = _text("opponent_line", stage)
	opponent_line_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP


func _build_panel() -> void:
	panel = NinePatchRect.new()
	panel.texture = load(IMAGE_DIR + "settlement_panel.webp")
	# 고정 모서리 영역은 레이아웃 계약의 값: 코너 꽃·꽃봉오리·소용돌이 장식 전체를 덮어 장식이 늘어나지 않게 한다.
	var pm: Dictionary = _layers["settlement_panel"]["nine_patch"]["destination_margins"]
	panel.patch_margin_left = int(pm["left"])
	panel.patch_margin_right = int(pm["right"])
	panel.patch_margin_top = int(pm["top"])
	panel.patch_margin_bottom = int(pm["bottom"])
	var r := _r("settlement_panel")
	panel.position = r.position
	panel.size = r.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(panel)
	balance_caption = _text("balance_label", stage)
	balance_label = _text("balance", stage)
	var dv := ColorRect.new()
	var dr := _r("divider")
	dv.position = dr.position
	dv.size = dr.size
	dv.color = Color(str(_layers["divider"]["color"]))
	dv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(dv)
	formula_label = _text("formula", stage)
	detail_heading = _text("detail_heading", stage)
	detail_toggle = Button.new()
	detail_toggle.flat = true
	detail_toggle.focus_mode = Control.FOCUS_NONE
	var tr: Dictionary = _layers["detail_toggle"]["hit_target"]
	detail_toggle.position = Vector2(float(tr["x"]), float(tr["y"]))
	detail_toggle.size = Vector2(float(tr["width"]), float(tr["height"]))
	stage.add_child(detail_toggle)
	detail_toggle_label = _text("detail_toggle", detail_toggle)
	detail_toggle_label.position -= detail_toggle.position
	detail_area = Panel.new()
	var ar := _r("detail_area")
	detail_area.position = ar.position
	detail_area.size = ar.size
	detail_area.add_theme_stylebox_override("panel", _box(Color(str(_layers["detail_area"]["color"])), int(_layers["detail_area"]["corner_radius"])))
	detail_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(detail_area)
	detail_scroll = ScrollContainer.new()
	detail_scroll.position = Vector2(28, 12)
	detail_scroll.size = ar.size - Vector2(56, 24)
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_area.add_child(detail_scroll)
	detail_label = Label.new()
	detail_label.custom_minimum_size.x = detail_scroll.size.x
	detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	detail_label.add_theme_font_size_override("font_size", int(_layers["detail_score"]["font_size"]))
	detail_label.add_theme_color_override("font_color", CREAM)
	detail_scroll.add_child(detail_label)
	all_in_label = _text("all_in", stage)
	detail_toggle.pressed.connect(func() -> void: _set_details(not details_expanded))


func _build_buttons() -> void:
	# 하단은 좌우 반반: 왼쪽 [그만하기](= 로비로), 오른쪽 [확인 · 다시하기]. 다시하기가 없으면 그만하기가 가운데로 온다.
	again_button = _image_button("primary", _r("primary"), "primary_button")
	again_label = _text("primary_text", again_button)
	again_label.position -= again_button.position
	var lr: Dictionary = _layers["lobby_button"]["hit_target"]
	lobby_button = _image_button("lobby_button", Rect2(float(lr["x"]), float(lr["y"]), float(lr["width"]), float(lr["height"])), "lobby_button")
	lobby_label = _text("lobby_label", lobby_button)
	lobby_label.position -= lobby_button.position
	again_button.pressed.connect(func() -> void: app.again())
	lobby_button.pressed.connect(func() -> void: app.go("lobby"))


## 그만하기 버튼: 다시하기와 나란히 왼쪽 절반에, 다시하기가 없으면 같은 줄의 가운데에 둔다.
func _place_quit_button() -> void:
	var lr: Dictionary = _layers["lobby_button"]["hit_target"]
	var x := float(lr["x"]) if can_again else (DESIGN.x - float(lr["width"])) * 0.5
	lobby_button.position = Vector2(x, float(lr["y"]))


func _image_button(layer_id: String, rect: Rect2, image: String) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.position = rect.position
	b.size = rect.size
	var art := _picture(image)
	var vr := _r(layer_id)
	art.position = vr.position - rect.position
	art.size = vr.size
	b.add_child(art)
	b.button_down.connect(func() -> void: b.modulate = Color(0.78, 0.78, 0.78))
	b.button_up.connect(func() -> void: b.modulate = Color.WHITE)
	stage.add_child(b)
	return b


func setup(params: Dictionary) -> void:
	build_ui()
	_params = params
	var result: Dictionary = params["result"]
	var delta: int = int(params.get("delta", 0))
	var balance: int = int(params.get("balance", 0))
	var room: Dictionary = params.get("room", {})
	var winner: int = int(result.get("winner", -1))
	var won := winner == 0
	# 제목: 승패 상태. 금액: 실제 부호(승패와 별개).
	if winner < 0:
		title_label.text = "나가리"
		title_label.add_theme_color_override("font_color", SKY)
	elif won:
		title_label.text = "이겼습니다!"
		title_label.add_theme_color_override("font_color", GOLD)
	else:
		title_label.text = "졌습니다"
		title_label.add_theme_color_override("font_color", PINK)
	title_label.add_theme_font_size_override("font_size", 88 if won else int(_layers["result_title"]["font_size"]))
	if winner >= 0:
		app.audio.play_sfx("snd_result_victory" if won else "snd_result_lose")
		if ResultPopupScript.has_bak(result) and is_inside_tree():
			# 승/패 징글과 겹치지 않게 늦춘다. 그 사이 화면이 바뀌면 내지 않는다.
			get_tree().create_timer(0.4).timeout.connect(func() -> void:
				if is_inside_tree():
					app.audio.play_sfx("snd_eff_bak"))
	_show_delta(delta)
	balance_label.text = "%s냥" % UI.money(balance)
	_show_formula(result, room, winner)
	_show_opponent(room, winner)
	detail_label.text = ResultPopupScript.detail_text(result)
	detail_scroll.scroll_vertical = 0
	var has_toggle := winner >= 0
	detail_toggle.visible = has_toggle
	_set_details(true)
	can_again = (not room.is_empty()) and Rooms.can_continue(balance)
	var notes: Array[String] = []
	if params.get("all_in", false):
		notes.append("보유금이 부족해 가진 만큼만 냈어요")
	if not room.is_empty() and not can_again:
		notes.append("가진 돈을 모두 잃었어요. 방을 나가야 해요")
	all_in_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	all_in_label.text = "\n".join(notes)
	again_button.visible = can_again
	_place_quit_button()
	if app.wallet.is_bankrupt():
		app.show_bankrupt()


## 실제 증감을 한 번만: +N냥(금색) / -N냥(분홍) / 0냥(크림). 길면 72px 까지 줄이고 그래도 길면 두 줄로 — 생략하지 않는다.
func _show_delta(delta: int) -> void:
	var sign_text := "+" if delta > 0 else ("-" if delta < 0 else "")
	var text := "%s%s냥" % [sign_text, UI.money(absi(delta))]
	delta_label.text = text
	var color := GOLD if delta > 0 else (PINK if delta < 0 else CREAM)
	delta_label.add_theme_color_override("font_color", color)
	var width := _r("delta").size.x
	var size_px := UI.fit_font_size(text, int(_layers["delta"]["font_size"]), DELTA_MIN_FONT, width)
	delta_label.add_theme_font_size_override("font_size", size_px)
	var font: Font = ThemeDB.fallback_font
	if ThemeDB.get_project_theme() != null and ThemeDB.get_project_theme().default_font != null:
		font = ThemeDB.get_project_theme().default_font
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x > width:
		delta_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY  # 숫자 중간에서라도 두 줄로 — 금액을 줄이지 않는다
		delta_label.size.y = _r("delta").size.y * 1.6
	else:
		delta_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		delta_label.size.y = _r("delta").size.y


func _show_formula(result: Dictionary, room: Dictionary, winner: int) -> void:
	var points: int = int(result.get("points", 0))
	var pv: int = int(room.get("point", 0))
	formula_label.visible = winner >= 0
	if winner < 0:
		return
	if pv > 0:
		var base: int = maxi(int(result.get("base", points)), 1)
		var mult: int = maxi(points / base, 1)
		formula_label.text = "점당 %s × %d점 × %d배" % [UiTheme.money_text(pv), base, mult]
	else:
		formula_label.text = "%d점" % points


## 상대는 room.character 로만 찾는다. 모르면 그림과 대사를 숨기고 이름만(다른 상대로 대체하지 않는다).
func _show_opponent(room: Dictionary, winner: int) -> void:
	var name_text := str(room.get("name", ""))
	opponent_name_label.visible = name_text != ""
	opponent_name_label.text = UI.wrap_words("상대  %s" % name_text, int(_layers["opponent_name"]["font_size"]), _r("opponent_name").size.x)
	var art := _portrait_path(room, winner)
	var has_character := art != ""
	portrait_clip.visible = has_character
	portrait.texture = load(art) if has_character else null
	var rect := _r("opponent")
	# UI 파생 이미지와 원본은 같은 정사각 비율. 얼굴 크기·상단 제스처를 포즈마다 보정한다.
	if art.begins_with(RESULT_AVATAR_DIR):
		if _pose_layout.is_empty():
			_pose_layout = JSON.parse_string(FileAccess.get_file_as_string(POSE_LAYOUT_PATH))["poses"]
		var id := str(room.get("character", ""))
		var state := "player_win" if winner == 0 else "player_lose"
		if _pose_layout.has(id):
			var bounds: Array = _pose_layout[id][state]["rect"]
			var face: Array = _pose_layout[id][state]["face_rect"]
			rect = Rect2(float(bounds[0]),float(bounds[1]),float(bounds[2]),float(bounds[3]))
			# 크기는 그대로 두고, 얼굴 중심이 모든 캐릭터에서 같은 자리에 오도록 옮긴다.
			rect.position += FACE_CENTER - Vector2(float(face[0]) + float(face[2]) * 0.5, float(face[1]) + float(face[3]) * 0.5)
	_place_portrait(rect)
	_animate_portrait(art)
	var line := _pick_line(room, winner)
	opponent_line_label.visible = has_character and line != ""
	opponent_line_label.text = UI.wrap_words("“%s”" % line, int(_layers["opponent_line"]["font_size"]), _r("opponent_line").size.x) if line != "" else ""


func _animate_portrait(art: String) -> void:
	# Derive the rig from the image actually displayed, including intro fallback.
	var id := art.get_file().get_basename()
	var variant := ""
	for state in ["player_win", "player_lose"]:
		if id.ends_with("_" + state):
			variant = state
			id = id.trim_suffix("_" + state)
			break
	if not CharacterPortrait.POSES.has(id):
		portrait_animation.set_playing(false)
		return
	portrait_animation.set_character(id, variant)
	portrait_animation.set_playing(true)


## 상대 대사: 내가 이기면(상대 패배) 패배 대사, 내가 지면·중도 포기하면(상대 승리) 승리 대사를 10개 중 무작위로 고른다.
## 나가리이거나 그 대사가 없으면 기존 대표 대사.
func _pick_line(room: Dictionary, winner: int) -> String:
	var pool: Array = []
	if winner == 0:
		pool = room.get("lose_lines", [])
	elif winner > 0:
		pool = room.get("win_lines", [])
	if pool.is_empty():
		return str(room.get("signature_line", ""))
	return str(pool[line_rng.randi_range(0, pool.size() - 1)])


## 그림은 포즈 설정(display.json)의 크기 그대로, 얼굴 중심을 FACE_CENTER 에 맞춰 놓는다(글씨 오른쪽).
## 초록 영웅 영역(hero_glow) 밖으로는 나가지 않게 그 사각형으로 자른다. 아래는 정산 패널이 이어서 덮는다.
func _place_portrait(rect: Rect2) -> void:
	var hero_rect := _r("hero_glow")
	portrait_clip.position = hero_rect.position
	portrait_clip.size = hero_rect.size
	portrait.position = rect.position - portrait_clip.position
	portrait.size = rect.size


## 내가 이기면 상대의 패배 포즈, 내가 지면 상대의 승리 포즈, 나가리는 소개 그림. 결과 그림이 없으면 소개 그림으로 대신한다.
func _portrait_path(room: Dictionary, winner: int) -> String:
	var intro := str(room.get("portrait", ""))
	var state := "player_win" if winner == 0 else ("player_lose" if winner > 0 else "")
	if state != "" and room.has("character"):
		var path := "%s%s_%s.webp" % [RESULT_AVATAR_DIR, str(room["character"]), state]
		if ResourceLoader.exists(path):
			return path
	return intro if ResourceLoader.exists(intro) else ""


func _set_details(expanded: bool) -> void:
	details_expanded = expanded
	detail_area.visible = expanded
	detail_toggle_label.text = "접기  ▲" if expanded else "내역  ▼"
