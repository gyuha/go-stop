class_name TurnContext
extends RefCounted
## 한 턴이 여러 결정(바닥 선택, 국진)에 걸쳐 진행될 때의 중간 상태.

var seat: int = 0
var played: Card = null
var flipped: Card = null
var reserved: Array = []  # 이번 턴에 획득하기로 예약한 바닥 카드
var steal: int = 0  # 상대에게서 가져올 피 장수
var took: bool = true  # false 면 이번 턴 획득 없음(뻑)
var stage: String = ""  # "select_hand" | "select_flip" | "kookjin"
var select_options: Array = []  # Card 목록
var captured_now: Array = []  # 이번 턴에 획득한 카드


func copy() -> TurnContext:
	var c := TurnContext.new()
	c.seat = seat
	c.played = played
	c.flipped = flipped
	c.reserved = reserved.duplicate()
	c.steal = steal
	c.took = took
	c.stage = stage
	c.select_options = select_options.duplicate()
	c.captured_now = captured_now.duplicate()
	return c
