extends RefCounted
## 실제 포획으로 각 족보의 마지막 한 장을 완성하는 고정 판.
const B := preload("res://tests/support/deck_builder.gd")
const IDS := {"samgwang": [0, 8, 28], "bisamgwang": [0, 8, 44], "sagwang": [0, 8, 28, 40],
	"ogwang": [0, 8, 28, 40, 44], "godori": [4, 12, 29], "chodan": [13, 17, 25],
	"hongdan": [1, 5, 9], "cheongdan": [21, 33, 37]}


static func state(key: String, seat: int = 0) -> GameState:
	var ids: Array = IDS[key].duplicate()
	var last: int = ids.pop_back()
	var captured: Array = [[], []]
	captured[seat] = ids
	captured[1 - seat] = [22, 23, 26, 27]
	var hands: Array = [[], []]
	hands[seat] = [last ^ 1, 42]
	hands[1 - seat] = [38, 39]
	return B.make(hands, [last, 15], [14, 18, 19], {"seat": seat, "captured": captured})


static func action(key: String, seat: int = 0) -> GameAction:
	return GameAction.play_card(seat, int(IDS[key][-1]) ^ 1)
