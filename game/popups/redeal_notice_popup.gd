extends PopupBase
## 바닥에 같은 월 4장이 깔려 패를 다시 나눌 때 잠깐 보여 주는 안내. 버튼 없이 탭하면 chosen("ok") 로 바로 닫힌다.
## data: 재분배 횟수(int)


func open(data: Variant) -> void:
	clear_content()
	add_title("패를 다시 나눠요")
	var text := "바닥에 같은 월 패가 4장 깔려서 다시 나눕니다."
	if int(data) > 1:
		text += " (%d번째)" % int(data)
	add_text(text)
	gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			chosen.emit("ok"))
