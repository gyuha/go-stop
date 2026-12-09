extends PopupBase
## 판 결과: "이겼습니다!" · 노란 수식 "점N냥 × M점 × K배" · 큰 금색 "+N냥" · 초록 "확인".
## 버튼 순서 [확인(다시하기), 로비로]. value = "again" | "lobby". 내역 버튼은 값을 내지 않고 펼치기만 한다.

const ITEM_NAMES := {
	"kwang": "광", "godori": "고도리", "hong": "홍단", "cheong": "청단", "cho": "초단",
	"yeol": "열", "tee": "띠", "pee": "피",
}

var formula_label: Label
var amount_label: Label
var detail_label: Label
var details_button: Button


## data: {result, my_seat, can_again, point_value(점당 냥, 없으면 수식·금액 생략), delta(실제 증감, 없으면 점수×점당)}
func open(data: Variant) -> void:
	clear_content()
	formula_label = null
	amount_label = null
	detail_label = null
	details_button = null
	var r: Dictionary = data["result"]
	var my_seat: int = data["my_seat"]
	var winner: int = r.get("winner", -1)
	var won: bool = winner == my_seat
	if winner < 0:
		add_title("나가리")
	elif won:
		add_title("이겼습니다!")
	else:
		add_title("졌습니다")
	var pv: int = int(data.get("point_value", 0))
	if winner >= 0 and pv > 0:
		var points: int = int(r.get("points", 0))
		var base: int = maxi(int(r.get("base", points)), 1)
		var mult: int = maxi(points / base, 1)
		formula_label = add_text("점당 %s × %d점 × %d배" % [UiTheme.money_text(pv), base, mult], UiTheme.YELLOW, UiTheme.FONT_BIG)
		var delta: int = int(data.get("delta", points * pv * (1 if won else -1)))
		amount_label = add_text("%s%s" % ["+" if delta > 0 else ("-" if delta < 0 else ""), UiTheme.money_text(absi(delta))],
			UiTheme.GOLD if delta >= 0 else UiTheme.LOSS, 64)
	elif winner >= 0:
		add_text("%d점" % int(r.get("points", 0)), UiTheme.YELLOW, UiTheme.FONT_BIG)
	# 내역은 버튼으로 펼친다.
	detail_label = add_text(_detail_text(r), UiTheme.TEXT_DIM, UiTheme.FONT_SMALL)
	detail_label.visible = false
	if winner >= 0:
		details_button = Button.new()
		details_button.text = "내역"
		details_button.flat = true
		details_button.set_meta("dialog_font", UiTheme.FONT_SMALL)
		details_button.add_theme_font_size_override("font_size", UiTheme.FONT_SMALL)
		details_button.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
		details_button.pressed.connect(func() -> void: detail_label.visible = not detail_label.visible)
		_box.add_child(details_button)
	if data.get("can_again", true):
		add_choice("확인", "again", null, "green")
		add_choice("로비로", "lobby", null, "red")
	else:
		add_choice("확인", "lobby", null, "green")


func _detail_text(r: Dictionary) -> String:
	return detail_text(r)


## 피박·광박·멍박·고박 중 하나라도 걸렸는가(결과 dict 의 multipliers 키).
static func has_bak(r: Dictionary) -> bool:
	var mult: Dictionary = r.get("multipliers", {})
	for k in ["pee_bak", "kwang_bak", "meong_bak", "go_bak"]:
		if mult.get(k, false):
			return true
	return false


## 점수·배수 내역 문구(결과 팝업과 결과 화면이 같이 쓴다). 없으면 "내역 없음".
static func detail_text(r: Dictionary) -> String:
	var parts: Array = []
	var items: Dictionary = r.get("items", {})
	for k in items:
		if int(items[k]) > 0:
			parts.append("%s %d" % [ITEM_NAMES.get(k, k), int(items[k])])
	var lines: Array = []
	if not parts.is_empty():
		lines.append("점수 내역: " + ", ".join(parts))
	var mult: Dictionary = r.get("multipliers", {})
	var notes: Array = []
	if int(r.get("go_count", 0)) > 0:
		notes.append("%d고" % int(r["go_count"]))
	if int(mult.get("shake", 1)) > 1:
		notes.append("흔들기·폭탄 ×%d" % int(mult["shake"]))
	for k in ["pee_bak", "kwang_bak", "meong_bak", "go_bak"]:
		if mult.get(k, false):
			notes.append({"pee_bak": "피박", "kwang_bak": "광박", "meong_bak": "멍박", "go_bak": "고박"}[k])
	if int(mult.get("nagari", 1)) > 1:
		notes.append("나가리 ×%d" % int(mult["nagari"]))
	if not notes.is_empty():
		lines.append("배수: " + " · ".join(notes))
	return "\n".join(lines) if not lines.is_empty() else "내역 없음"
