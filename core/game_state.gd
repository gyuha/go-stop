class_name GameState
extends RefCounted
## 한 판의 전체 상태. 카드 객체는 불변이므로 복제 시 공유한다.

var config: RuleConfig
var seed_value: int = 0
var dealer: int = 0
var hands: Array = [[], []]
var captured: Array = [[], []]
var floor_cards: Array = []
var stock: Array = []  # 끝이 맨 위(pop_back 으로 뒤집는다)
var turn_seat: int = 0
var turn_count: int = 0
var turns_taken: Array = [0, 0]
var ppuk_months: Array = [[], []]
var ppuk_count: Array = [0, 0]
var shake_count: Array = [0, 0]
var bomb_count: Array = [0, 0]
var go_count: Array = [0, 0]
var last_go_score: Array = [0, 0]
var kookjin_choice: Array = [-1, -1]  # -1 미정, 0 열, 1 쌍피
var nagari_streak: int = 0
var pending: PendingDecision = PendingDecision.new()
var ctx: TurnContext = null
var finished: bool = false
var end_reason: String = ""
var winner: int = -1
var result: Dictionary = {}
var action_log: Array = []
var side_payments: Array = []  # 판 도중 즉시 정산: {from, to, score, reason}
var redeal_count: int = 0


static func _ids(cards: Array) -> String:
	var parts: Array = []
	for c in cards:
		parts.append(str(c.id))
	return ",".join(parts)


## 상태를 문자열로 요약한 해시. 결정론·무변경 테스트에 쓴다.
func fingerprint() -> int:
	var s := PackedStringArray()
	for seat in 2:
		s.append("H%d:%s" % [seat, _ids(hands[seat])])
		s.append("C%d:%s" % [seat, _ids(captured[seat])])
	s.append("F:" + _ids(floor_cards))
	s.append("S:" + _ids(stock))
	s.append("T:%d/%d/%s/%s" % [turn_seat, turn_count, str(turns_taken), str(ppuk_months)])
	s.append("X:%s/%s/%s/%s/%s" % [str(shake_count), str(bomb_count), str(go_count), str(last_go_score), str(kookjin_choice)])
	s.append("P:%d/%d/%s" % [pending.kind, pending.seat, str(pending.options)])
	s.append("E:%s/%s/%d/%d/%s/%d" % [str(finished), end_reason, winner, nagari_streak, str(side_payments), redeal_count])
	s.append("R:%s/%s" % [str(ppuk_count), str(result)])
	if ctx != null:
		s.append("K:%s/%s/%s/%d/%s/%s" % [
			ctx.played.id if ctx.played else -1,
			ctx.flipped.id if ctx.flipped else -1,
			_ids(ctx.reserved), ctx.steal, str(ctx.took), ctx.stage])
	return "|".join(s).hash()


func duplicate_state() -> GameState:
	var g := GameState.new()
	g.config = config
	g.seed_value = seed_value
	g.dealer = dealer
	for seat in 2:
		g.hands[seat] = hands[seat].duplicate()
		g.captured[seat] = captured[seat].duplicate()
		g.ppuk_months[seat] = ppuk_months[seat].duplicate()
	g.floor_cards = floor_cards.duplicate()
	g.stock = stock.duplicate()
	g.turn_seat = turn_seat
	g.turn_count = turn_count
	g.turns_taken = turns_taken.duplicate()
	g.ppuk_count = ppuk_count.duplicate()
	g.shake_count = shake_count.duplicate()
	g.bomb_count = bomb_count.duplicate()
	g.go_count = go_count.duplicate()
	g.last_go_score = last_go_score.duplicate()
	g.kookjin_choice = kookjin_choice.duplicate()
	g.nagari_streak = nagari_streak
	g.pending = pending.copy()
	g.ctx = ctx.copy() if ctx != null else null
	g.finished = finished
	g.end_reason = end_reason
	g.winner = winner
	g.result = result.duplicate(true)
	g.action_log = action_log.duplicate()
	g.side_payments = side_payments.duplicate(true)
	g.redeal_count = redeal_count
	return g


## 실제 패 50장 기준의 카드 수(폭탄 더미 카드는 세지 않는다).
func card_count_total() -> int:
	var n := floor_cards.size() + stock.size()
	for seat in 2:
		n += captured[seat].size()
		for c in hands[seat]:
			if not c.is_bomb_dummy():
				n += 1
	return n
