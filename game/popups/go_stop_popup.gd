extends PopupBase
## 고/스톱. value = "go" | "stop". 판단에 필요한 정보(점수·예상 점수)를 한 화면에 모은다.


## data: {score, opp_score, go_count, stop_points}
func open(data: Variant) -> void:
	clear_content()
	add_title("고 / 스톱")
	add_text("내 점수 %d점 · 상대 %d점" % [data["score"], data["opp_score"]], UiTheme.YELLOW)
	add_text("지금 스톱하면 %d점 (고 %d회)" % [data["stop_points"], data["go_count"]])
	add_choice_row([
		{"text": "고 (%d고)" % (int(data["go_count"]) + 1), "value": "go", "kind": "green"},
		{"text": "스톱", "value": "stop", "kind": "red"},
	])
