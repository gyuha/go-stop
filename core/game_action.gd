class_name GameAction
extends RefCounted
## 플레이어(사람/NPC)가 엔진에 내리는 결정. 직렬화 가능.

enum Kind { PLAY_CARD, SELECT_FLOOR, CHOOSE_KOOKJIN, DECLARE_SHAKE, PLAY_BOMB, PLAY_BOMB_DUMMY, GO, STOP }

var kind: int
var seat: int
var card_id: int = -1
var card_ids: Array = []
var flag: bool = false


static func _make(k: int, s: int) -> GameAction:
	var a := GameAction.new()
	a.kind = k
	a.seat = s
	return a


static func play_card(seat: int, card_id: int) -> GameAction:
	var a := _make(Kind.PLAY_CARD, seat)
	a.card_id = card_id
	return a


static func select_floor(seat: int, card_id: int) -> GameAction:
	var a := _make(Kind.SELECT_FLOOR, seat)
	a.card_id = card_id
	return a


## as_pee=true 면 쌍피로, false 면 열로 쓴다.
static func choose_kookjin(seat: int, as_pee: bool) -> GameAction:
	var a := _make(Kind.CHOOSE_KOOKJIN, seat)
	a.flag = as_pee
	return a


## 흔들기 선언과 함께 카드 한 장을 낸다(같은 월 3장 보유, 바닥 0장).
static func declare_shake(seat: int, card_id: int) -> GameAction:
	var a := _make(Kind.DECLARE_SHAKE, seat)
	a.card_id = card_id
	return a


## 폭탄: 같은 월 3장을 한꺼번에 낸다.
static func play_bomb(seat: int, card_ids: Array) -> GameAction:
	var a := _make(Kind.PLAY_BOMB, seat)
	a.card_ids = card_ids.duplicate()
	return a


## 폭탄 더미 카드를 낸다(손패 없이 뒤집기만).
static func play_bomb_dummy(seat: int) -> GameAction:
	return _make(Kind.PLAY_BOMB_DUMMY, seat)


static func go(seat: int) -> GameAction:
	return _make(Kind.GO, seat)


static func stop(seat: int) -> GameAction:
	return _make(Kind.STOP, seat)


func to_dict() -> Dictionary:
	return {"k": kind, "s": seat, "c": card_id, "cs": card_ids.duplicate(), "f": flag}


static func from_dict(d: Dictionary) -> GameAction:
	var a := _make(int(d["k"]), int(d["s"]))
	a.card_id = int(d.get("c", -1))
	a.card_ids = Array(d.get("cs", [])).map(func(x): return int(x))
	a.flag = bool(d.get("f", false))
	return a
