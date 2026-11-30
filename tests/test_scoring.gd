extends "res://tests/test_case.gd"

const B := preload("res://tests/support/deck_builder.gd")


func _score(cap0: Array, kookjin: int = -1, config: RuleConfig = null) -> Dictionary:
	var opts := {"captured": [cap0, []]}
	if config != null:
		opts["config"] = config
	var s := B.make([[4], [5]], [], [], opts)
	s.kookjin_choice[0] = kookjin
	return Scoring.score(s, 0)


# ---------------------------------------------------------------- S13 조합 점수

func test_S13_empty_is_zero() -> void:
	assert_eq(_score([])["total"], 0)


func test_S13_godori_five_points() -> void:
	var sc := _score([4, 12, 29])
	assert_eq(sc["items"]["godori"], 5)
	assert_eq(sc["total"], 5)


func test_S13_godori_needs_all_three() -> void:
	assert_eq(_score([4, 12])["total"], 0)


func test_S13_dan_three_points_each() -> void:
	assert_eq(_score([1, 5, 9])["items"]["hong"], 3)
	assert_eq(_score([21, 33, 37])["items"]["cheong"], 3)
	assert_eq(_score([13, 17, 25])["items"]["cho"], 3)
	assert_eq(_score([1, 5, 9, 21, 33, 37])["total"], 6 + 2, "홍단+청단 6점 + 띠 6장 2점")


func test_S13_yeol_from_five() -> void:
	assert_eq(_score([16, 20, 24, 36])["total"], 0, "4장은 0점")
	assert_eq(_score([16, 20, 24, 36, 45])["items"]["yeol"], 1)
	assert_eq(_score([16, 20, 24, 36, 45, 4])["items"]["yeol"], 2)


func test_S13_tee_from_five() -> void:
	var sc := _score([1, 5, 13, 21, 37])
	assert_eq(sc["items"]["tee"], 1)
	assert_eq(sc["total"], 1, "단 조합은 아님")


func test_S13_pee_from_ten() -> void:
	assert_eq(_score([2, 3, 6, 7, 10, 11, 14, 15, 18])["total"], 0, "9장은 0점")
	assert_eq(_score([2, 3, 6, 7, 10, 11, 14, 15, 18, 19])["items"]["pee"], 1)


func test_S13_double_pee_counts_two() -> void:
	assert_eq(_score([2, 3, 6, 7, 10, 11, 14, 15, 18, 41])["items"]["pee"], 2, "쌍피 포함 11장 환산")


func test_S13_bonus_counts_as_double_pee() -> void:
	assert_eq(_score([2, 3, 6, 7, 10, 11, 14, 15, 48])["items"]["pee"], 1, "8장 + 보너스(2) = 10")


func test_S13_kookjin_as_pee_counts_double_in_pee() -> void:
	var eight := [2, 3, 6, 7, 10, 11, 14, 15]
	assert_eq(_score(eight + [32], 1)["items"]["pee"], 1, "쌍피로 쓰면 10장 환산")
	assert_eq(_score(eight + [32], 0)["items"]["pee"], 0, "열로 쓰면 피 8")
	assert_eq(_score(eight + [32], 0)["tally"]["yeol"], 1)
	assert_eq(_score(eight + [32], 1)["tally"]["yeol"], 0)
	assert_eq(_score(eight + [32], -1)["tally"]["yeol"], 1, "미정이면 열")


# ---------------------------------------------------------------- S14 광

func test_S14_three_kwang_without_bee_is_three() -> void:
	assert_eq(_score([0, 8, 28])["items"]["kwang"], 3)


func test_S14_three_kwang_with_bee_is_two() -> void:
	assert_eq(_score([0, 8, 44])["items"]["kwang"], 2)


func test_S14_four_kwang_is_four() -> void:
	assert_eq(_score([0, 8, 28, 40])["items"]["kwang"], 4)
	assert_eq(_score([0, 8, 28, 44])["items"]["kwang"], 4, "비광이 끼어도 4광은 4점")


func test_S14_five_kwang_15() -> void:
	assert_eq(_score([0, 8, 28, 40, 44])["items"]["kwang"], 15, "기존 서버는 5점이었음")


func test_S14_five_kwang_follows_config() -> void:
	var cfg := RuleConfig.new()
	cfg.five_kwang_score = 5
	assert_eq(_score([0, 8, 28, 40, 44], -1, cfg)["items"]["kwang"], 5)


func test_S14_totals_add_up() -> void:
	assert_eq(_score([0, 8, 28, 4, 12, 29])["total"], 8, "3광 + 고도리")


func test_S13_all_three_double_pees_count_two_each() -> void:
	# 쌍피는 세 장: 11월 쌍피(41), 12월 비 쌍피(47), 국진(32, 쌍피로 고른 경우)
	assert_eq(_score([41])["tally"]["pee_value"], 2, "11월 쌍피")
	assert_eq(_score([47])["tally"]["pee_value"], 2, "12월 비 쌍피")
	assert_eq(_score([32], 1)["tally"]["pee_value"], 2, "국진을 쌍피로 고르면")
	assert_eq(_score([32], 0)["tally"]["pee_value"], 0, "국진을 열로 쓰면 피가 아니다")
	assert_eq(_score([41, 47, 32], 1)["tally"]["pee_value"], 6, "세 장 모두 쌍피로 6장 환산")
	# 같은 월의 일반 피는 1장으로 센다
	assert_eq(_score([42, 43, 2, 3])["tally"]["pee_value"], 4, "일반 피 4장")
	# 열 장 환산: 일반 피 4장 + 쌍피 3장 = 10
	assert_eq(_score([42, 43, 2, 3, 41, 47, 32], 1)["items"]["pee"], 1, "피 10장 환산이면 1점")
