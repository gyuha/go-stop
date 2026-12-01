extends PopupBase
## 충전(docs/06 6절): 받기 전에 최종 금액·배율·이유·오늘 횟수·행운 배율 확률을 보여 준다.
## 버튼 순서 [충전 받기, 닫기]. value = "claim" | "close".

var amount_label: Label
var badge_label: Label
var detail_label: Label
var count_label: Label
var odds_label: Label
var mascot: TextureRect
var _choice_pending := false
const GoldView := preload("res://meta/recharge_gold_view.gd")
var gold_view: Control


## data: {quote: Recharge.quote 의 결과}
func open(data: Variant) -> void:
	clear_content()
	_choice_pending = false
	if gold_view != null:
		remove_child(gold_view)
		gold_view.queue_free()
		gold_view = null
	if GoldView.assets_ready():
		# Existing center panel is kept hidden; generated gold assets own the visible design.
		content_scroll.get_parent().get_parent().hide()
		gold_view = GoldView.new()
		add_child(gold_view)
		gold_view.build(self,data)
		_wire_choices()
		return
	_box.add_theme_constant_override("separation", 14)
	var q: Dictionary = data["quote"]
	var left: int = int(q["left"])
	var usable: bool = left > 0 or bool(q.get("limit_lifted", false))
	add_title("충전")
	var hero := HBoxContainer.new()
	hero.alignment = BoxContainer.ALIGNMENT_CENTER
	hero.add_theme_constant_override("separation", 8)
	mascot = TextureRect.new()
	mascot.name = "BokSun"
	var portrait := AtlasTexture.new()
	portrait.atlas = preload("res://assets/avatars/ui/bok_sun.webp")
	# 얼굴과 두 손이 잘 보이도록 투명 원본의 상반신만 표시한다.
	portrait.region = Rect2(64, 0, 384, 320)
	mascot.texture = portrait
	mascot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mascot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mascot.custom_minimum_size = Vector2(160, 160)
	mascot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(mascot)
	var greeting := Label.new()
	greeting.text = "복순 이모와\n다시 한 판 준비해요!"
	greeting.add_theme_font_size_override("font_size", UiTheme.FONT_NORMAL)
	greeting.add_theme_color_override("font_color", UiTheme.TEXT)
	greeting.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	greeting.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	greeting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(greeting)
	add_control(hero)
	add_text("받을 금액", UiTheme.TEXT_DIM, UiTheme.FONT_SMALL)
	amount_label = add_text("+%s냥" % UI.money(int(q["amount"])), UiTheme.GOLD, 64)
	badge_label = add_text("×%d · %s" % [int(q["mult"]), str(q["reason_text"])], UiTheme.YELLOW, UiTheme.FONT_BIG)
	badge_label.visible = int(q["mult"]) > 1
	detail_label = add_text("기본 %s냥 ×%d" % [UI.money(int(q["base"])), int(q["mult"])], UiTheme.TEXT_DIM, UiTheme.FONT_SMALL)
	detail_label.visible = int(q["mult"]) > 1
	var count_text := "오늘 %d / %d회" % [Recharge.DAILY_LIMIT - left, Recharge.DAILY_LIMIT]
	if bool(q.get("limit_lifted", false)):
		count_text = "보유금이 적어 횟수 제한 없이 충전돼요"
	count_label = add_text(count_text, UiTheme.TEXT, UiTheme.FONT_NORMAL)
	var button := add_choice("충전 받기", "claim", null, "green")
	button.disabled = not usable
	if not usable:
		add_text("오늘 충전을 모두 했어요.", UiTheme.TEXT_DIM)
	add_choice("닫기", "close", null, "red")
	odds_label = add_text(_odds_text(), UiTheme.TEXT_DIM, UiTheme.FONT_SMALL)
	_wire_choices()


func _wire_choices() -> void:
	# 선택을 전달하는 동안 합성 입력·빠른 재클릭도 한 번만 처리한다.
	# 실패/취소 후 open()이 다시 불리면 기존 견적과 버튼 상태를 복구한다.
	for b in buttons:
		for connection in b.pressed.get_connections():
			b.pressed.disconnect(connection["callable"])
		var value: Variant = values[buttons.find(b)]
		b.pressed.connect(func() -> void:
			if _choice_pending or b.disabled:
				return
			_choice_pending = true
			for choice in buttons:
				choice.disabled = true
			chosen.emit(value))


func _layout_content() -> void:
	if gold_view != null:
		_layout_pending = false
		gold_view.fit()
		return
	super._layout_content()


## 행운 배율 확률(Recharge.LUCKY_TABLE 에서 만든다): "행운 배율 확률  ×2 18% · ×3 8% · ×5 3% · ×10 1%"
static func _odds_text() -> String:
	var parts: Array = []
	for entry in Recharge.LUCKY_TABLE:
		if int(entry[0]) > 1:
			parts.append("×%d %d%%" % [int(entry[0]), int(entry[1])])
	return "행운 배율 확률  " + " · ".join(parts)
