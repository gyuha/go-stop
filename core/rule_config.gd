class_name RuleConfig
extends RefCounted
## 로컬룰 옵션. 기본값은 docs/03-game-rules.md 7절.

var win_score: int = 7
var five_kwang_score: int = 15
var chong_tong_score: int = 7
var floor_four_of_kind: String = "redeal"  # "redeal" | "dealerWins"
var first_ppuk_pay_score: int = 7
var consecutive_ppuk: bool = false
var three_ppuk_wins: bool = true
var three_ppuk_score: int = 7
var pee_bak_threshold: int = 5
var pee_bak_exempt_zero: bool = false
var meong_bak: bool = false
var go_bak: bool = true
var nagari_multiplier: String = "accumulate"  # "accumulate" | "cap2" | "none"
var bonus_card_count: int = 2

const FIELDS := [
	"win_score", "five_kwang_score", "chong_tong_score", "floor_four_of_kind",
	"first_ppuk_pay_score", "consecutive_ppuk", "three_ppuk_wins", "three_ppuk_score",
	"pee_bak_threshold", "pee_bak_exempt_zero", "meong_bak", "go_bak",
	"nagari_multiplier", "bonus_card_count",
]


func to_dict() -> Dictionary:
	var d := {}
	for f in FIELDS:
		d[f] = get(f)
	return d


static func from_dict(d: Dictionary) -> RuleConfig:
	var c := RuleConfig.new()
	for f in FIELDS:
		if d.has(f):
			var cur: Variant = c.get(f)
			# JSON 을 거치면 정수가 실수로 돌아오므로 원래 타입에 맞춘다.
			c.set(f, int(d[f]) if typeof(cur) == TYPE_INT else d[f])
	return c
