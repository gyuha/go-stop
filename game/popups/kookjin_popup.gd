extends PopupBase
## 국진(9월 열)을 피(쌍피)로 쓸지 묻는다. 아니요(빨강)=열, 예(초록)=쌍피. value = true 면 쌍피.
## 버튼 순서는 [아니요, 예] 이다.

const KOOKJIN_ID := 32


func open(_data: Variant) -> void:
	clear_content()
	add_title("국진을 피로 쓸까요?")
	add_card_image(BoardView.card_by_id(KOOKJIN_ID))
	add_choice_row([
		{"text": "아니요", "value": false, "kind": "red"},
		{"text": "예", "value": true, "kind": "green"},
	])
