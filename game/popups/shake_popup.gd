extends PopupBase
## 낼 카드에 선택지가 여러 개일 때(그냥 내기 / 흔들기 / 폭탄) 고른다. value = 선택지의 인덱스.


## data: [{"label": String, "action": GameAction}, ...]. 그냥 내기는 청록, 선언은 홍색, 추가 선택은 호박색.
func open(data: Variant) -> void:
	clear_content()
	add_title("어떻게 낼까요?")
	var cards: Array = []
	if not data.is_empty():
		for id in data[0].get("card_ids", []):
			cards.append(BoardView.card_by_id(int(id)))
	if not cards.is_empty():
		add_text("선택한 패", UiTheme.TEXT_DIM, UiTheme.FONT_SMALL)
		add_card_preview(cards)
	var items: Array = []
	for i in data.size():
		items.append({"text": data[i]["label"], "value": i, "kind": "red" if i == 0 else ("green" if i == 1 else "neutral")})
	if items.size() <= 2:
		add_choice_row(items)
	else:
		add_choice_row(items.slice(0, 2))
		for item in items.slice(2):
			add_choice(item["text"], item["value"], null, item["kind"])
