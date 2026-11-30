extends "res://tests/test_case.gd"
## 상대에게 피를 가져오는 모든 경우(폭탄·뻑 먹기·자뻑·쪽·따닥·싹쓸이)에서, 상대의 피가 쌍피 하나뿐이어도 그 쌍피를 가져온다.
## 국진을 쌍피로 쓴 경우도 쌍피이므로 가져온다(열로 쓴 국진은 가져오지 않는다).

const B := preload("res://tests/support/deck_builder.gd")

var eng := RuleEngine.new()

const OPP := [4]
const TWO_PEE := 41  # 11월 쌍피
const KOOKJIN := 32  # 9월 국진(열끗)
const BONUS := 48  # 보너스 쌍피


func _play(s: GameState, id: int) -> ApplyResult:
	return eng.apply(s, GameAction.play_card(s.turn_seat, id))


func test_STEAL_bomb_steals_lone_two_pee() -> void:
	var s := B.make([[0, 1, 2, 24], OPP], [3, 16], [28], {"captured": [[], [TWO_PEE]]})
	eng.apply(s, GameAction.play_bomb(0, [0, 1, 2]))
	assert_eq(B.ids(s.captured[0]), [0, 1, 2, 3, TWO_PEE], "폭탄: 상대 쌍피 한 장을 가져온다")
	assert_eq(B.ids(s.captured[1]), [])


func test_STEAL_ppuk_eat_steals_lone_two_pee() -> void:
	var s := B.make([[3], OPP], [0, 1, 2], [28], {"captured": [[], [TWO_PEE]]})
	_play(s, 3)
	assert_eq(B.ids(s.captured[0]), [0, 1, 2, 3, TWO_PEE], "뻑 먹기: 바닥 3장을 먹고 쌍피를 가져온다")
	assert_eq(B.ids(s.captured[1]), [])


func test_STEAL_self_eat_ppuk_steals_lone_two_pee_once() -> void:
	var s := B.make([[3], OPP], [0, 1, 2], [28], {"captured": [[], [TWO_PEE]], "ppuk_months": [[1], []]})
	_play(s, 3)
	assert_eq(B.ids(s.captured[0]), [0, 1, 2, 3, TWO_PEE], "자뻑: 2장을 가져오되 상대에게 쌍피 한 장뿐이면 그 한 장")
	assert_eq(B.ids(s.captured[1]), [])


func test_STEAL_jjok_steals_lone_two_pee() -> void:
	var s := B.make([[0], OPP], [16], [2, 24], {"captured": [[], [TWO_PEE]]})
	_play(s, 0)
	assert_eq(B.ids(s.captured[0]), [0, 2, TWO_PEE], "쪽")
	assert_eq(B.ids(s.captured[1]), [])


func test_STEAL_ddadak_steals_lone_two_pee() -> void:
	var s := B.make([[0], OPP], [2, 3], [1, 24], {"captured": [[], [TWO_PEE]]})
	_play(s, 0)
	assert_eq(B.ids(s.captured[0]), [0, 1, 2, 3, TWO_PEE], "따닥")
	assert_eq(B.ids(s.captured[1]), [])


func test_STEAL_clean_sweep_steals_lone_two_pee() -> void:
	var s := B.make([[0], OPP], [2, 28], [29, 24], {"captured": [[], [TWO_PEE]]})
	_play(s, 0)
	assert_eq(B.ids(s.captured[0]), [0, 2, 28, 29, TWO_PEE], "싹쓸이")
	assert_eq(B.ids(s.captured[1]), [])


func test_STEAL_bomb_steals_kookjin_used_as_two_pee() -> void:
	var s := B.make([[0, 1, 2, 24], OPP], [3, 16], [28], {"captured": [[], [KOOKJIN]]})
	s.kookjin_choice[1] = 1
	eng.apply(s, GameAction.play_bomb(0, [0, 1, 2]))
	assert_eq(B.ids(s.captured[0]), [0, 1, 2, 3, KOOKJIN], "쌍피로 쓴 국진도 가져온다")
	assert_eq(B.ids(s.captured[1]), [])
	assert_eq(s.kookjin_choice, [1, -1], "쌍피 선택도 가져간 쪽으로 넘어간다")
	assert_eq(Scoring.tally(s, 0)["pee_value"], 4, "가져간 쪽에서 쌍피로 센다: 일반 피 2 + 국진 2")


func test_STEAL_kookjin_used_as_yeol_is_not_stolen() -> void:
	var s := B.make([[0, 1, 2, 24], OPP], [3, 16], [28], {"captured": [[], [KOOKJIN]]})
	s.kookjin_choice[1] = 0
	eng.apply(s, GameAction.play_bomb(0, [0, 1, 2]))
	assert_eq(B.ids(s.captured[0]), [0, 1, 2, 3], "열로 쓴 국진은 피가 아니라 가져오지 않는다")
	assert_eq(B.ids(s.captured[1]), [KOOKJIN])
	assert_eq(s.kookjin_choice, [-1, 0])


func test_STEAL_ordinary_pee_still_goes_before_two_pee_and_kookjin() -> void:
	var s := B.make([[0, 1, 2, 24], OPP], [3, 16], [28], {"captured": [[], [KOOKJIN, TWO_PEE, 6]]})
	s.kookjin_choice[1] = 1
	eng.apply(s, GameAction.play_bomb(0, [0, 1, 2]))
	assert_eq(B.ids(s.captured[0]), [0, 1, 2, 3, 6], "일반 피가 있으면 그것부터")
	assert_eq(B.ids(s.captured[1]), [KOOKJIN, TWO_PEE], "쌍피·국진은 남는다")


# ---------------------------------------------------------------- 보너스 쌍피

func test_STEAL_bomb_steals_lone_bonus() -> void:
	var s := B.make([[0, 1, 2, 24], OPP], [3, 16], [28], {"captured": [[], [BONUS]]})
	eng.apply(s, GameAction.play_bomb(0, [0, 1, 2]))
	assert_eq(B.ids(s.captured[0]), [0, 1, 2, 3, BONUS], "폭탄: 상대 보너스 쌍피 한 장을 가져온다")
	assert_eq(B.ids(s.captured[1]), [])


func test_STEAL_ppuk_eat_steals_lone_bonus() -> void:
	var s := B.make([[3], OPP], [0, 1, 2], [28], {"captured": [[], [BONUS]]})
	_play(s, 3)
	assert_eq(B.ids(s.captured[0]), [0, 1, 2, 3, BONUS], "뻑 먹기")
	assert_eq(B.ids(s.captured[1]), [])


func test_STEAL_self_eat_ppuk_steals_lone_bonus() -> void:
	var s := B.make([[3], OPP], [0, 1, 2], [28], {"captured": [[], [BONUS]], "ppuk_months": [[1], []]})
	_play(s, 3)
	assert_eq(B.ids(s.captured[0]), [0, 1, 2, 3, BONUS], "자뻑: 보너스 한 장뿐이면 그 한 장")
	assert_eq(B.ids(s.captured[1]), [])


func test_STEAL_jjok_steals_lone_bonus() -> void:
	var s := B.make([[0], OPP], [16], [2, 24], {"captured": [[], [BONUS]]})
	_play(s, 0)
	assert_eq(B.ids(s.captured[0]), [0, 2, BONUS], "쪽")
	assert_eq(B.ids(s.captured[1]), [])


func test_STEAL_ddadak_steals_lone_bonus() -> void:
	var s := B.make([[0], OPP], [2, 3], [1, 24], {"captured": [[], [BONUS]]})
	_play(s, 0)
	assert_eq(B.ids(s.captured[0]), [0, 1, 2, 3, BONUS], "따닥")
	assert_eq(B.ids(s.captured[1]), [])


func test_STEAL_clean_sweep_steals_lone_bonus() -> void:
	var s := B.make([[0], OPP], [2, 28], [29, 24], {"captured": [[], [BONUS]]})
	_play(s, 0)
	assert_eq(B.ids(s.captured[0]), [0, 2, 28, 29, BONUS], "싹쓸이")
	assert_eq(B.ids(s.captured[1]), [])


func test_STEAL_bonus_goes_last_after_ordinary_two_pee_and_kookjin() -> void:
	var s := B.make([[3], OPP], [0, 1, 2], [28], {"captured": [[], [BONUS, KOOKJIN, TWO_PEE, 6]], "ppuk_months": [[1], []]})
	s.kookjin_choice[1] = 1
	_play(s, 3)  # 자뻑: 2장 → 일반 피, 쌍피
	assert_eq(B.ids(s.captured[0]), [0, 1, 2, 3, 6, TWO_PEE], "일반 피 → 쌍피 순")
	assert_eq(B.ids(s.captured[1]), [KOOKJIN, BONUS], "국진·보너스는 뒤로 남는다(id 순 정렬)")
