class_name Scoring
extends RefCounted
## 획득패 → 점수. docs/03-game-rules.md 4절. 카드 객체는 건드리지 않고
## 국진은 state.kookjin_choice 로 열/쌍피를 가른다.


## 획득패 집계(상태 기반).
static func tally(s: GameState, seat: int) -> Dictionary:
	return tally_cards(s.captured[seat], s.kookjin_choice[seat])


## 카드 배열 기반 집계. AI 가 관찰만으로 점수를 계산할 때 쓴다.
static func tally_cards(cards: Array, kookjin_choice: int) -> Dictionary:
	var t := {
		"kwang": 0, "bee_kwang": false, "yeol": 0, "tee": 0, "pee_value": 0,
		"godori": 0, "hong": 0, "cheong": 0, "cho": 0,
	}
	for c in cards:
		match c.type:
			Card.Type.KWANG:
				t["kwang"] += 1
				if c.tag == Card.Tag.BEE_KWANG:
					t["bee_kwang"] = true
			Card.Type.YEOL:
				if c.tag == Card.Tag.KOOKJIN and kookjin_choice == 1:
					t["pee_value"] += 2
				else:
					t["yeol"] += 1
			Card.Type.TEE:
				t["tee"] += 1
			Card.Type.PEE:
				t["pee_value"] += c.pee_value()
		match c.tag:
			Card.Tag.GODORI:
				t["godori"] += 1
			Card.Tag.HONG_DAN:
				t["hong"] += 1
			Card.Tag.CHEONG_DAN:
				t["cheong"] += 1
			Card.Tag.CHO_DAN:
				t["cho"] += 1
	return t


## {"total": 합계, "items": {kwang, godori, hong, cheong, cho, yeol, tee, pee}, "tally": 집계}
static func score(s: GameState, seat: int) -> Dictionary:
	return score_cards(s.captured[seat], s.kookjin_choice[seat], s.config)


static func score_cards(cards: Array, kookjin_choice: int, config: RuleConfig) -> Dictionary:
	var t := tally_cards(cards, kookjin_choice)
	var items := {"kwang": 0, "godori": 0, "hong": 0, "cheong": 0, "cho": 0, "yeol": 0, "tee": 0, "pee": 0}
	match t["kwang"]:
		3:
			items["kwang"] = 2 if t["bee_kwang"] else 3
		4:
			items["kwang"] = 4
		5:
			items["kwang"] = config.five_kwang_score
	if t["godori"] == 3:
		items["godori"] = 5
	if t["hong"] == 3:
		items["hong"] = 3
	if t["cheong"] == 3:
		items["cheong"] = 3
	if t["cho"] == 3:
		items["cho"] = 3
	if t["yeol"] >= 5:
		items["yeol"] = t["yeol"] - 4
	if t["tee"] >= 5:
		items["tee"] = t["tee"] - 4
	if t["pee_value"] >= 10:
		items["pee"] = t["pee_value"] - 9
	var total := 0
	for v in items.values():
		total += v
	return {"total": total, "items": items, "tally": t}
