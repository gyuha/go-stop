class_name Observation
extends RefCounted
## 한 좌석이 볼 수 있는 정보만 담는다. 상대 손패와 더미 순서는 필드 자체가 없다
## (docs/05-npc-ai.md 5절: 공정성을 타입으로 강제).

const PUBLIC_FIELDS := [
	"seat", "turn_seat", "pending_kind", "pending_seat", "pending_options",
	"hand", "floor_cards", "captured_mine", "captured_opp",
	"stock_count", "opp_hand_count", "opp_dummy_count",
	"score_mine", "score_opp", "go_mine", "go_opp", "last_go_mine", "last_go_opp",
	"shake_mine", "shake_opp", "bomb_mine", "bomb_opp",
	"ppuk_months_mine", "ppuk_months_opp", "kookjin_mine", "kookjin_opp",
	"turns_taken_mine", "turns_taken_opp", "nagari_streak", "config",
]

var seat: int = 0
var turn_seat: int = 0
var pending_kind: int = PendingDecision.Kind.NONE
var pending_seat: int = -1
var pending_options: Array = []
var hand: Array = []
var floor_cards: Array = []
var captured_mine: Array = []
var captured_opp: Array = []
var stock_count: int = 0
var opp_hand_count: int = 0  # 상대 손패의 실제 카드 장수(폭탄 더미 제외)
var opp_dummy_count: int = 0
var score_mine: int = 0
var score_opp: int = 0
var go_mine: int = 0
var go_opp: int = 0
var last_go_mine: int = 0
var last_go_opp: int = 0
var shake_mine: int = 0
var shake_opp: int = 0
var bomb_mine: int = 0
var bomb_opp: int = 0
var ppuk_months_mine: Array = []
var ppuk_months_opp: Array = []
var kookjin_mine: int = -1
var kookjin_opp: int = -1
var turns_taken_mine: int = 0
var turns_taken_opp: int = 0
var nagari_streak: int = 0
var config: RuleConfig


## 아직 보이지 않은 실제 카드(상대 손패 + 더미). 크기는 opp_hand_count + stock_count 와 같다.
func unseen_cards() -> Array:
	var seen := {}
	for group in [hand, floor_cards, captured_mine, captured_opp]:
		for c in group:
			seen[c.id] = true
	var out: Array = []
	for c in RuleEngine._deck():
		if not seen.has(c.id):
			out.append(c)
	return out


func fingerprint() -> int:
	var parts := PackedStringArray()
	for f in PUBLIC_FIELDS:
		if f == "config":
			continue
		var v: Variant = get(f)
		if typeof(v) == TYPE_ARRAY:
			var ids := []
			for x in v:
				ids.append(x.id if x is Card else x)
			parts.append("%s=%s" % [f, str(ids)])
		else:
			parts.append("%s=%s" % [f, str(v)])
	return "|".join(parts).hash()


static func _month_cards(cards: Array, month: int) -> Array:
	return cards.filter(func(c: Card) -> bool: return c.month == month and not c.is_bonus() and not c.is_bomb_dummy())


## 이 관찰만으로 만든 합법 액션(결정해야 하는 좌석이 나일 때). RuleEngine.legal_actions 가 같은 코드를 쓴다.
func legal_actions() -> Array:
	var out: Array = []
	if pending_kind == PendingDecision.Kind.NONE or pending_seat != seat:
		return out
	match pending_kind:
		PendingDecision.Kind.PLAY:
			var dummy_added := false
			var months := {}
			for c in hand:
				if c.is_bomb_dummy():
					if not dummy_added:
						out.append(GameAction.play_bomb_dummy(seat))
						dummy_added = true
					continue
				out.append(GameAction.play_card(seat, c.id))
				if not c.is_bonus():
					months[c.month] = true
			for month in months:
				var mine := _month_cards(hand, month)
				var on_floor := _month_cards(floor_cards, month).size()
				if mine.size() >= 3 and on_floor == 0:
					for c in mine:
						out.append(GameAction.declare_shake(seat, c.id))
				if mine.size() >= 3 and on_floor == 1:
					var ids: Array = mine.map(func(c: Card) -> int: return c.id)
					if ids.size() == 3:
						out.append(GameAction.play_bomb(seat, ids))
					else:
						for skip in ids.size():
							var combo := ids.duplicate()
							combo.remove_at(skip)
							out.append(GameAction.play_bomb(seat, combo))
		PendingDecision.Kind.SELECT_FLOOR:
			for id in pending_options:
				out.append(GameAction.select_floor(seat, id))
		PendingDecision.Kind.CHOOSE_KOOKJIN:
			out.append(GameAction.choose_kookjin(seat, true))
			out.append(GameAction.choose_kookjin(seat, false))
		PendingDecision.Kind.GO_STOP:
			out.append(GameAction.go(seat))
			out.append(GameAction.stop(seat))
	return out
