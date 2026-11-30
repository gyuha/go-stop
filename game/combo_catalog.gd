class_name ComboCatalog
extends RefCounted
## 획득패 조합의 표시·음원 이름. 점수 계산은 기존 Scoring에 맡긴다.

const ORDER := ["samgwang", "bisamgwang", "sagwang", "ogwang", "godori", "chodan", "hongdan", "cheongdan"]
const LABELS := {"godori": "고도리", "chodan": "초단", "hongdan": "홍단", "cheongdan": "청단",
	"samgwang": "삼광", "bisamgwang": "비삼광", "sagwang": "사광", "ogwang": "오광"}
const LETTERS := {"godori": ["go", "do", "ri"], "chodan": ["cho", "dan"], "hongdan": ["hong", "dan"], "cheongdan": ["cheong", "dan"],
	"samgwang": ["sam", "gwang"], "bisamgwang": ["bi", "sam", "gwang"], "sagwang": ["sa", "gwang"], "ogwang": ["o", "gwang"]}
const TAGS := {"godori": Card.Tag.GODORI, "chodan": Card.Tag.CHO_DAN, "hongdan": Card.Tag.HONG_DAN, "cheongdan": Card.Tag.CHEONG_DAN}


static func group(key: String) -> int:
	if key == "godori":
		return 1
	return 2 if TAGS.has(key) else 0


static func sound(key: String) -> String:
	return "snd_combo_" + key


## 광은 실제 장수와 비광 유무를 기준으로 구분한다(설정에 따른 광 점수와 독립적).
static func completed(cards: Array, kookjin_pee: bool = false) -> Array[String]:
	var tally := Scoring.tally_cards(cards, 1 if kookjin_pee else 0)
	var done: Array[String] = []
	var lights := int(tally["kwang"])
	if lights == 3:
		done.append("bisamgwang" if tally["bee_kwang"] else "samgwang")
	elif lights == 4:
		done.append("sagwang")
	elif lights == 5:
		done.append("ogwang")
	for pair in [["godori", "godori"], ["chodan", "cho"], ["hongdan", "hong"], ["cheongdan", "cheong"]]:
		if int(tally[pair[1]]) == 3:
			done.append(pair[0])
	return done


static func matches(card: Card, key: String) -> bool:
	return card.tag == int(TAGS[key]) if TAGS.has(key) else card.type == Card.Type.KWANG
