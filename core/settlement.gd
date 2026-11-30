class_name Settlement
extends RefCounted
## 배수·박·정산. docs/03-game-rules.md 5절.
##   기본 = 점수 + 고 횟수
##   최종 점수 = 기본 × 고 배수 × 흔들기 배수 × 박 배수 × 나가리 배수 × 고박 배수


static func nagari_multiplier(config: RuleConfig, streak: int) -> int:
	match config.nagari_multiplier:
		"accumulate":
			return 1 << maxi(0, streak)
		"cap2":
			return 2 if streak > 0 else 1
	return 1


## 승자의 최종 점수와 내역. 지불할 돈은 payout() 이 계산한다.
static func points(s: GameState, winner: int, kind: String) -> Dictionary:
	var loser := 1 - winner
	var sc := Scoring.score(s, winner)
	var tw: Dictionary = sc["tally"]
	var tl: Dictionary = Scoring.tally(s, loser)
	var cfg := s.config
	var go: int = s.go_count[winner]
	var base: int = sc["total"] + go
	var go_mult := 1 << maxi(0, go - 2)
	var shake_mult: int = 1 << (int(s.shake_count[winner]) + int(s.bomb_count[winner]))

	var pee_bak: bool = tw["pee_value"] >= 10 and tl["pee_value"] <= cfg.pee_bak_threshold \
		and not (cfg.pee_bak_exempt_zero and tl["pee_value"] == 0)
	var kwang_bak: bool = tw["kwang"] >= 3 and tl["kwang"] == 0
	var meong_bak: bool = cfg.meong_bak and tw["yeol"] >= 7 and tl["yeol"] == 0
	var go_bak: bool = cfg.go_bak and s.go_count[loser] > 0
	var nagari_mult := nagari_multiplier(cfg, s.nagari_streak)

	var bak_mult := 1
	for b in [pee_bak, kwang_bak, meong_bak, go_bak]:
		if b:
			bak_mult *= 2
	var final_points: int = base * go_mult * shake_mult * bak_mult * nagari_mult
	return {
		"type": kind, "winner": winner, "score": sc["total"], "items": sc["items"],
		"go_count": go, "base": base, "points": final_points,
		"multipliers": {
			"go": go_mult, "shake": shake_mult, "pee_bak": pee_bak, "kwang_bak": kwang_bak,
			"meong_bak": meong_bak, "go_bak": go_bak, "nagari": nagari_mult,
		},
	}


## 고정 점수 승리(총통·삼뻑): 배수와 박을 적용하지 않는다.
static func fixed(winner: int, kind: String, score: int) -> Dictionary:
	return {"type": kind, "winner": winner, "score": score, "points": score, "multipliers": {}}


## 점수 × 점당 금액. 패자 보유금이 모자라면 보유금만 낸다(올인 상한).
## loser_balance < 0 이면 상한 없음.
static func payout(points_value: int, point_value: int, loser_balance: int = -1) -> Dictionary:
	var requested := points_value * point_value
	var paid := requested
	if loser_balance >= 0:
		paid = mini(requested, loser_balance)
	return {"requested": requested, "paid": paid, "all_in": paid < requested}


## 중도 포기: 나간 쪽이 패배한다. 상대 현재 점수와 7점 중 큰 값을 낸다(docs/04 4절 기본값).
static func forfeit(s: GameState, loser: int) -> Dictionary:
	var winner := 1 - loser
	var pts: int = maxi(int(Scoring.score(s, winner)["total"]), s.config.win_score)
	return {"type": "forfeit", "winner": winner, "score": pts, "points": pts, "multipliers": {}}
