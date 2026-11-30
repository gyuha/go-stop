class_name EndNotice
extends RefCounted
## 판이 "사람이 직접 고른 스톱"이 아닌 방식으로 끝났을 때 보여 줄 안내를 만든다.
## 반환: {} (안내 없음) 또는 {title: String, lines: Array[String], cards: Array[Card]}
## 안내가 필요한 경우: 총통 · 삼뻑 · 마지막 패까지 내서 생긴 자동 스톱 · 손패 소진 승리 · 손패 소진 나가리.
## 직접 고른 스톱(스톱 버튼·NPC 의 스톱)과 나가기(중도 포기)는 안내하지 않는다.


static func describe(s: GameState, names: Array) -> Dictionary:
	if not s.finished:
		return {}
	var winner := s.winner
	var who: String = str(names[winner]) if winner >= 0 else ""
	match s.end_reason:
		"chongtong":
			var cards := _chongtong_cards(s, winner)
			var month: int = cards[0].month if not cards.is_empty() else 0
			var from_floor: bool = not cards.is_empty() and not s.hands[winner].has(cards[0])
			var first := "바닥에 같은 월(%d월) 패가 4장 깔려 있어 %s이 바로 이겼어요." % [month, who] if from_floor \
				else "%s의 손패에 같은 월(%d월) 패가 4장 있어 총통으로 바로 끝났어요." % [who, month]
			return {"title": "총통!", "lines": [first, _winner_line(s, who)], "cards": cards}
		"three_ppuk":
			return {"title": "삼뻑!", "lines": ["%s의 뻑이 한 판에 세 번 나와 삼뻑으로 바로 끝났어요." % who, _winner_line(s, who)], "cards": []}
		"stop":
			if winner >= 0 and s.hands[winner].is_empty():  # 스톱을 묻지 않고 끝났다 = 마지막 패를 내서 자동 스톱
				var score: int = Scoring.score(s, winner)["total"]
				return {"title": "마지막 패", "lines": ["패를 모두 냈고 %s의 점수가 %d점이라 자동으로 스톱됐어요." % [who, score], "승자: %s" % who], "cards": []}
		"go_exhausted":
			var total: int = Scoring.score(s, winner)["total"]
			return {"title": "손패 소진", "lines": [
				"양쪽 손패가 모두 떨어졌어요.",
				"고를 부른 %s의 점수(%d점)가 %d점 이상이라 이겼어요." % [who, total, s.config.win_score],
			], "cards": []}
		"nagari":
			return {"title": "나가리", "lines": ["양쪽 손패가 모두 떨어졌지만 이긴 사람이 없어요.", _nagari_reason(s)], "cards": []}
	return {}


static func _winner_line(s: GameState, who: String) -> String:
	return "승자: %s · %d점" % [who, int(s.result.get("points", 0))]


## 총통을 만든 같은 월 4장. 손패에 있으면 그 손패, 없으면 바닥에서 찾는다(바닥 4장 규칙).
static func _chongtong_cards(s: GameState, winner: int) -> Array:
	for pool in [s.hands[winner], s.floor_cards]:
		var per := {}
		for c in pool:
			if not c.is_bonus() and not c.is_bomb_dummy():
				per[c.month] = per.get(c.month, 0) + 1
		for month in per:
			if per[month] >= 4:
				var cards: Array = pool.filter(func(c: Card) -> bool: return c.month == month and not c.is_bonus())
				cards.sort_custom(func(a: Card, b: Card) -> bool: return a.id < b.id)
				return cards
	return []


static func _nagari_reason(s: GameState) -> String:
	var both_go := 0
	for seat in 2:
		if s.go_count[seat] > 0 and int(Scoring.score(s, seat)["total"]) >= s.config.win_score:
			both_go += 1
	if both_go == 2:
		return "두 사람 모두 고를 부르고 점수가 같아 나가리예요."
	return "고를 부르고 %d점 이상을 지킨 사람이 없어 나가리예요." % s.config.win_score
