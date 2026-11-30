extends PopupBase
## 판이 끝난 이유를 알려 준다(총통·삼뻑·자동 스톱·손패 소진·나가리). 확인을 누르면 chosen("ok").
## data: EndNotice.describe 의 결과 {title, lines, cards}


func open(data: Variant) -> void:
	clear_content()
	add_title(str(data["title"]))
	if not data["cards"].is_empty():
		add_card_preview(data["cards"])
	for line in data["lines"]:
		add_text(str(line))
	add_choice("확인", "ok", null, "green")
