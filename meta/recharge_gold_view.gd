extends Control
## 새 imagegen 금장 PNG가 모두 준비됐을 때만 사용하는 충전 표시 레이어.
const ROOT := "res://assets/recharge_dialog/resource_pack_v2/"
const DESIGN := Vector2(1137,2048)
const Portrait := preload("res://meta/recharge_portrait.gd")
const REQUIRED := ["ui/panel_gold.webp","ui/decor_left.webp","ui/decor_right.webp","ui/title_plaque_gold.webp"]
var stage: Control
var portrait_data: Dictionary

static func assets_ready() -> bool:
	for path in REQUIRED:
		if not ResourceLoader.exists(ROOT+path):
			return false
	return true

func build(host: PopupBase, data: Dictionary) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage = Control.new()
	stage.size = DESIGN
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"layout.json"))
	for layer in layout["layers"]:
		if int(layer["z"]) == 10:
			_picture(str(layer["image"]),layer["bbox"],stage)
	portrait_data = Portrait.resolve(data.get("opponent", {}))
	var clip := Control.new()
	# Lower clip lies well inside the panel, so no flat cut shows near its shoulders.
	clip.size = Vector2(1137,1000)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(clip)
	host.mascot = TextureRect.new()
	host.mascot.texture = portrait_data["texture"]
	host.mascot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host.mascot.stretch_mode = TextureRect.STRETCH_SCALE
	host.mascot.position = portrait_data["position"]
	host.mascot.size = portrait_data["size"]
	host.mascot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(host.mascot)
	# geometry/test handle; actual panel is the faithful transparent PNG, no old border.
	host.panel = PanelContainer.new()
	host.panel.position = Vector2(28,835)
	host.panel.size = Vector2(1080,1040)
	host.panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	host.panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(host.panel)
	_picture("ui/panel_gold.webp",[0,0,1080,1040],host.panel)
	_picture("ui/title_plaque_gold.webp",[215,879,710,132],stage)
	var q: Dictionary = data["quote"]
	var left := int(q["left"])
	var copy := {"title":"충전","hint":"받을 금액",
		"amount":"+%s냥" % UI.money(int(q["amount"])),
		"multiplier":"×%d · %s" % [int(q["mult"]),str(q["reason_text"])],
		"base":"기본 %s냥 ×%d" % [UI.money(int(q["base"])),int(q["mult"])],
		"count":"보유금이 적어 횟수 제한 없이 충전돼요" if bool(q.get("limit_lifted", false)) else "오늘 %d / %d회" % [Recharge.DAILY_LIMIT-left,Recharge.DAILY_LIMIT],
		"odds":host._odds_text()}
	for entry in layout["text_layers"]:
		var id := str(entry["id"])
		if id in ["ad_label","close_label"]:
			continue
		var text := _label(copy[id],entry["bbox"],int(entry["font_size"]),Color(str(entry["color"])))
		if id == "title": host.title_label = text
		else: host.texts.append(text)
		match id:
			"amount":
				host.amount_label = text
				text.add_theme_color_override("font_color",UiTheme.GOLD)
			"multiplier":
				host.badge_label = text
				text.visible = int(q["mult"])>1
			"base":
				host.detail_label = text
				text.visible = int(q["mult"])>1
			"count": host.count_label = text
			"odds": host.odds_label = text
	var claim_button := _button(host,"충전 받기","claim","green",[80,1431,977,176])
	claim_button.disabled = left<=0 and not bool(q.get("limit_lifted", false))
	_button(host,"닫기","close","red",[80,1610,977,176])
	if claim_button.disabled:
		var status := _label("오늘 충전을 모두 했어요.",[110,1320,916,52],32,UiTheme.TEXT_DIM)
		host.texts.append(status)
		host.detail_label.visible = false
	resized.connect(fit)
	fit.call_deferred()

func _picture(path: String, bbox: Array, parent: Node) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(ROOT+path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.position = Vector2(bbox[0],bbox[1])
	t.size = Vector2(bbox[2],bbox[3])
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t

func _label(copy: String,bbox: Array,font_size: int,color: Color) -> Label:
	var label := Label.new()
	label.text = copy
	label.position = Vector2(bbox[0],bbox[1])
	label.size = Vector2(bbox[2],bbox[3])
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(label)
	return label

func _button(host: PopupBase,copy: String,value: String,kind: String,bbox: Array) -> Button:
	var button := host._make_button(copy,value,kind)
	button.position = Vector2(bbox[0],bbox[1])
	button.size = Vector2(bbox[2],bbox[3])
	button.custom_minimum_size.y = bbox[3]
	button.add_theme_font_size_override("font_size",53)
	# Whole blank button artwork preserves round end caps and flower proportions.
	var art := "button_primary" if kind == "green" else "button_secondary"
	var texture: Texture2D = load("res://assets/recharge_dialog/resource_pack_v1/ui/%s.webp" % art)
	for state in ["normal","hover","pressed","focus","disabled"]:
		var style := StyleBoxTexture.new()
		style.texture = texture
		if state == "disabled": style.modulate_color = Color(1,1,1,0.45)
		elif state == "pressed": style.modulate_color = Color(0.85,0.85,0.85)
		elif state in ["hover","focus"]: style.modulate_color = Color(1.08,1.08,1.04)
		button.add_theme_stylebox_override(state,style)
	stage.add_child(button)
	return button

func fit() -> void:
	if stage == null or size.x<=0 or size.y<=0:
		return
	var k := minf(size.x/DESIGN.x,size.y/DESIGN.y)
	stage.scale = Vector2(k,k)
	stage.position = (size-DESIGN*k)*0.5
