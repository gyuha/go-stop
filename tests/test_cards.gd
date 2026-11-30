extends "res://tests/test_case.gd"

const CardDBScript := preload("res://core/card_db.gd")
const CardScript := preload("res://core/card.gd")


func _deck() -> Array:
	return CardDBScript.load_all()


func _count_type(deck: Array, t: int) -> int:
	var n := 0
	for c in deck:
		if c.type == t:
			n += 1
	return n


func _ids_with_tag(deck: Array, tg: int) -> Array:
	var out := []
	for c in deck:
		if c.tag == tg:
			out.append(c.month)
	out.sort()
	return out


func test_deck_composition() -> void:
	var deck := _deck()
	assert_eq(deck.size(), 50, "총 50장")
	assert_eq(_count_type(deck, CardScript.Type.KWANG), 5, "광 5")
	assert_eq(_count_type(deck, CardScript.Type.YEOL), 9, "열 9")
	assert_eq(_count_type(deck, CardScript.Type.TEE), 10, "띠 10")
	assert_eq(_count_type(deck, CardScript.Type.PEE), 26, "피 26(쌍피·보너스 포함)")


func test_unique_ids() -> void:
	var seen := {}
	for c in _deck():
		assert_false(seen.has(c.id), "중복 id %d" % c.id)
		seen[c.id] = true


func test_godori_months() -> void:
	assert_eq(_ids_with_tag(_deck(), CardScript.Tag.GODORI), [2, 4, 8])


func test_dan_months() -> void:
	var deck := _deck()
	assert_eq(_ids_with_tag(deck, CardScript.Tag.HONG_DAN), [1, 2, 3])
	assert_eq(_ids_with_tag(deck, CardScript.Tag.CHO_DAN), [4, 5, 7])
	assert_eq(_ids_with_tag(deck, CardScript.Tag.CHEONG_DAN), [6, 9, 10])


func test_special_singletons() -> void:
	var deck := _deck()
	assert_eq(_ids_with_tag(deck, CardScript.Tag.BEE_KWANG), [12], "비광")
	assert_eq(_ids_with_tag(deck, CardScript.Tag.KOOKJIN), [9], "국진")
	assert_eq(_ids_with_tag(deck, CardScript.Tag.TWO_PEE), [11, 12], "쌍피")
	assert_eq(_ids_with_tag(deck, CardScript.Tag.BONUS), [13, 13], "보너스")


func test_pee_value_total() -> void:
	var total := 0
	for c in _deck():
		total += c.pee_value()
	# 일반 피 22장(1) + 쌍피 2장(2) + 보너스 2장(2) = 22 + 4 + 4 = 30
	assert_eq(total, 30)


func test_each_month_has_four_cards() -> void:
	var per := {}
	for c in _deck():
		if c.month <= 12:
			per[c.month] = per.get(c.month, 0) + 1
	for m in range(1, 13):
		assert_eq(per.get(m, 0), 4, "월 %d" % m)


func test_nov_double_pee_is_the_red_background_card() -> void:
	# 11월 피 세 장 중 쌍피는 그림 아래쪽 배경이 빨간 한 장뿐이다(id 41). 나머지 둘(42, 43)은 흰 배경 일반 피.
	var art: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/card_art.json"))["cards"]
	var reds := {}
	for id in [41, 42, 43]:
		var img: Image = (load(str(art[str(id)])) as Texture2D).get_image()
		var w := img.get_width()
		var h := img.get_height()
		var n := 0
		var red := 0
		for y in range(int(h * 0.75), int(h * 0.88)):
			for x in range(int(w * 0.2), int(w * 0.8)):
				var c := img.get_pixel(x, y)
				n += 1
				if c.r > 0.75 and c.g < 0.25 and c.b < 0.25:
					red += 1
		reds[id] = float(red) / float(n)
	assert_true(reds[41] > 0.5, "id 41 은 아래쪽이 빨간 배경: %s" % str(reds))
	assert_true(reds[42] < 0.1 and reds[43] < 0.1, "id 42, 43 은 흰 배경: %s" % str(reds))
	var deck := _deck()
	for c in deck:
		if c.month == 11 and c.type == CardScript.Type.PEE:
			assert_eq(c.pee_value(), 2 if c.id == 41 else 1, "11월 피 %d" % c.id)
