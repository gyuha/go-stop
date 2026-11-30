class_name GameEvent
extends RefCounted
## 엔진이 방출하는 사건. 화면은 이 목록을 순서대로 재생한다(docs/04-architecture.md 3.2절).

enum Kind { DEAL, MOVE, FLIP, SPECIAL, STEAL_PEE, SCORE, DECISION, GO, END }
enum Zone { HAND, FLOOR, STOCK, CAPTURED }
enum Special {
	JJOK, PPUK, FIRST_PPUK, DDADAK, EAT_PPUK, SELF_EAT_PPUK, BOMB, SHAKE, CLEAN,
	CHONG_TONG, THREE_PPUK, KOOKJIN, BONUS,
}

var kind: int
var seat: int = -1
var cards: Array = []  # 카드 id 목록
var from_zone: int = -1
var to_zone: int = -1
var special: int = -1
var value: int = 0
var data: Dictionary = {}


static func _make(k: int, s: int) -> GameEvent:
	var e := GameEvent.new()
	e.kind = k
	e.seat = s
	return e


static func deal(hands: Array, floor_ids: Array, stock_count: int) -> GameEvent:
	var e := _make(Kind.DEAL, -1)
	e.data = {"hands": hands, "floor": floor_ids, "stock": stock_count}
	return e


static func move(seat: int, card_id: int, from_zone: int, to_zone: int) -> GameEvent:
	var e := _make(Kind.MOVE, seat)
	e.cards = [card_id]
	e.from_zone = from_zone
	e.to_zone = to_zone
	return e


static func flip(seat: int, card_id: int) -> GameEvent:
	var e := _make(Kind.FLIP, seat)
	e.cards = [card_id]
	return e


static func special_event(seat: int, sp: int, card_ids: Array = [], v: int = 0) -> GameEvent:
	var e := _make(Kind.SPECIAL, seat)
	e.special = sp
	e.cards = card_ids.duplicate()
	e.value = v
	return e


static func steal_pee(seat: int, card_ids: Array) -> GameEvent:
	var e := _make(Kind.STEAL_PEE, seat)
	e.cards = card_ids.duplicate()
	return e


static func score_event(seat: int, total: int, items: Dictionary) -> GameEvent:
	var e := _make(Kind.SCORE, seat)
	e.value = total
	e.data = items.duplicate()
	return e


static func go_event(seat: int, go_count: int, score: int) -> GameEvent:
	var e := _make(Kind.GO, seat)
	e.value = go_count
	e.data = {"score": score}
	return e


static func end_event(result: Dictionary) -> GameEvent:
	var e := _make(Kind.END, int(result.get("winner", -1)))
	e.data = result.duplicate(true)
	return e


static func decision(seat: int, decision_kind: int, options: Array) -> GameEvent:
	var e := _make(Kind.DECISION, seat)
	e.value = decision_kind
	e.cards = options.duplicate()
	return e
