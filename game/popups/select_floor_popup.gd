extends PopupBase
## 바닥에 같은 월이 두 장일 때 어느 쪽을 가져갈지 고른다. 버튼 없이 큰 카드를 탭한다. value = 카드 id.


func open(data: Variant) -> void:
	clear_content()
	add_title("어떤 것을 먹을까요?")
	add_card_choices(data)
