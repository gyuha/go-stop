extends "res://tests/test_case.gd"

const B := preload("res://tests/support/deck_builder.gd")
const AutoPlay := preload("res://tests/support/auto_play.gd")

var eng := RuleEngine.new()


func _play(s: GameState, card_id: int) -> ApplyResult:
	return eng.apply(s, GameAction.play_card(s.turn_seat, card_id))


func _has_special(r: ApplyResult, sp: int) -> bool:
	for e in r.events:
		if e.kind == GameEvent.Kind.SPECIAL and e.special == sp:
			return true
	return false


# 상대(seat 1)가 계속 둘 수 있게 손패 한 장을 둔다.
const OPP := [4]


# ---------------------------------------------------------------- S01 기본 매칭

func test_S01_no_match_card_stays_on_floor() -> void:
	var s := B.make([[0], OPP], [16], [24])
	var r := _play(s, 0)
	assert_true(r.ok(), r.error)
	assert_eq(B.ids(s.floor_cards), [0, 16, 24], "낸 카드와 뒤집은 카드가 바닥에 남음")
	assert_eq(s.captured[0].size(), 0)
	assert_eq(s.turn_seat, 1, "턴이 넘어감")
	assert_eq(s.pending.kind, PendingDecision.Kind.PLAY)


func test_S01_one_match_captures_pair() -> void:
	var s := B.make([[0], OPP], [2], [28])
	_play(s, 0)
	assert_eq(B.ids(s.captured[0]), [0, 2])
	assert_eq(B.ids(s.floor_cards), [28])


func test_S01_two_match_different_types_asks_selection() -> void:
	var s := B.make([[0], OPP], [1, 2], [28])
	var r := _play(s, 0)
	assert_true(r.ok(), r.error)
	assert_eq(s.pending.kind, PendingDecision.Kind.SELECT_FLOOR)
	assert_eq(s.pending.seat, 0)
	var opts: Array = s.pending.options.duplicate()
	opts.sort()
	assert_eq(opts, [1, 2])
	var r2 := eng.apply(s, GameAction.select_floor(0, 2))
	assert_true(r2.ok(), r2.error)
	assert_eq(B.ids(s.captured[0]), [0, 2])
	assert_true(s.floor_cards.has(B.card(1)), "고르지 않은 카드는 바닥에 남음")
	assert_eq(s.turn_seat, 1)


func test_S01_two_match_same_type_auto_prefers_ssangpee() -> void:
	var s := B.make([[40], OPP], [41, 42], [28])
	var r := _play(s, 40)
	assert_true(r.ok(), r.error)
	assert_eq(s.pending.kind, PendingDecision.Kind.PLAY, "고를 필요 없이 턴이 끝남")
	assert_eq(B.ids(s.captured[0]), [40, 41], "쌍피 우선")


func test_S01_three_on_floor_eat_ppuk_captures_four() -> void:
	var s := B.make([[0], OPP], [1, 2, 3], [28], {"captured": [[], [6]]})
	var r := _play(s, 0)
	assert_true(r.ok(), r.error)
	assert_true(_has_special(r, GameEvent.Special.EAT_PPUK))
	assert_eq(B.ids(s.captured[0]), [0, 1, 2, 3, 6], "4장 + 상대 피 1장")
	assert_eq(s.captured[1].size(), 0)


# ---------------------------------------------------------------- S02 쪽

func test_S02_jjok_two_cards_plus_pee() -> void:
	var s := B.make([[0], OPP], [16], [2, 24], {"captured": [[], [6]]})
	var r := _play(s, 0)
	assert_true(_has_special(r, GameEvent.Special.JJOK))
	assert_eq(B.ids(s.captured[0]), [0, 2, 6])
	assert_eq(B.ids(s.floor_cards), [16])


func test_S02_jjok_steal_skipped_when_opponent_has_no_pee() -> void:
	var s := B.make([[0], OPP], [16], [2, 24])
	_play(s, 0)
	assert_eq(B.ids(s.captured[0]), [0, 2])


# ---------------------------------------------------------------- S03 뻑

func test_S03_ppuk_nothing_captured_and_recorded() -> void:
	var s := B.make([[0], OPP], [1], [2, 24])
	var r := _play(s, 0)
	assert_true(_has_special(r, GameEvent.Special.PPUK))
	assert_eq(s.captured[0].size(), 0)
	assert_eq(B.ids(s.floor_cards), [0, 1, 2])
	assert_eq(s.ppuk_months[0], [1])
	assert_eq(s.ppuk_count[0], 1)
	assert_eq(s.turn_seat, 1)


# ---------------------------------------------------------------- S04 자뻑

func test_S04_self_eat_ppuk_steals_two_pee() -> void:
	var s := B.make([[3], OPP], [0, 1, 2], [28], {
		"captured": [[], [6, 7, 10]], "ppuk_months": [[1], []]})
	var r := _play(s, 3)
	assert_true(_has_special(r, GameEvent.Special.SELF_EAT_PPUK))
	assert_eq(B.ids(s.captured[0]), [0, 1, 2, 3, 6, 7])
	assert_eq(B.ids(s.captured[1]), [10])


# ---------------------------------------------------------------- S05 따닥

func test_S05_ddadak_four_cards_plus_pee() -> void:
	var s := B.make([[0], OPP], [2, 3], [1, 24], {"captured": [[], [6]]})
	var r := _play(s, 0)
	assert_true(_has_special(r, GameEvent.Special.DDADAK))
	assert_eq(B.ids(s.captured[0]), [0, 1, 2, 3, 6])


# ---------------------------------------------------------------- S06 싹쓸이

func test_S06_clean_sweep_steals_pee() -> void:
	var s := B.make([[0], OPP], [2, 28], [29, 24], {"captured": [[], [6]]})
	var r := _play(s, 0)
	assert_true(_has_special(r, GameEvent.Special.CLEAN))
	assert_eq(B.ids(s.captured[0]), [0, 2, 6, 28, 29])
	assert_eq(s.floor_cards.size(), 0)


func test_S06_no_clean_sweep_on_last_stock_card() -> void:
	var s := B.make([[0], OPP], [2, 28], [29])
	var r := _play(s, 0)
	assert_false(_has_special(r, GameEvent.Special.CLEAN), "더미가 비면 싹쓸이 없음")
	assert_eq(B.ids(s.captured[0]), [0, 2, 28, 29])


# ---------------------------------------------------------------- S09 보너스

func test_S09_floor_bonus_dealer_takes_and_refills() -> void:
	var s := B.make([[0], OPP], [48, 16], [24, 28], {"dealer": 0})
	eng.resolve_initial_bonus(s)
	assert_eq(B.ids(s.captured[0]), [48])
	assert_eq(B.ids(s.floor_cards), [16, 24], "더미 맨 위(먼저 뒤집히는 카드)로 채움")


func test_S09_floor_bonus_refill_bonus_repeats() -> void:
	var s := B.make([[0], OPP], [48, 16], [49, 24], {"dealer": 1, "seat": 1})
	eng.resolve_initial_bonus(s)
	assert_eq(B.ids(s.captured[1]), [48, 49])
	assert_false(s.floor_cards.any(func(c): return c.is_bonus()))
	assert_eq(B.ids(s.floor_cards), [16, 24], "보너스가 연달아 나오면 계속 채움")


func test_S09_hand_bonus_draws_and_turn_continues() -> void:
	var s := B.make([[48, 0], OPP], [16], [24, 28])
	var r := _play(s, 48)
	assert_true(r.ok(), r.error)
	assert_eq(B.ids(s.captured[0]), [48])
	assert_eq(s.hands[0].size(), 2, "내 손패: 0 + 더미에서 온 한 장")
	assert_eq(s.turn_seat, 0, "같은 턴 계속")
	assert_eq(s.pending.kind, PendingDecision.Kind.PLAY)


func test_S09_flipped_bonus_captured_and_reflip() -> void:
	var s := B.make([[0], OPP], [16], [49, 28])
	_play(s, 0)
	assert_eq(B.ids(s.captured[0]), [49])
	assert_true(s.floor_cards.has(B.card(28)), "보너스 다음 카드가 뒤집힘")


# ---------------------------------------------------------------- S12 국진

func test_S12_kookjin_asks_and_choice_as_pee() -> void:
	var s := B.make([[34], OPP], [32], [24])
	_play(s, 34)
	assert_eq(s.pending.kind, PendingDecision.Kind.CHOOSE_KOOKJIN)
	assert_eq(s.turn_seat, 0, "선택 전에는 턴이 안 넘어감")
	var r := eng.apply(s, GameAction.choose_kookjin(0, true))
	assert_true(r.ok(), r.error)
	assert_eq(s.kookjin_choice[0], 1)
	assert_eq(s.turn_seat, 1)


func test_S12_kookjin_choice_as_yeol() -> void:
	var s := B.make([[34], OPP], [32], [24])
	_play(s, 34)
	eng.apply(s, GameAction.choose_kookjin(0, false))
	assert_eq(s.kookjin_choice[0], 0)


func test_S12_no_second_kookjin_prompt_after_choice() -> void:
	var s := B.make([[34, 0], OPP], [32], [24, 28], {})
	s.kookjin_choice[0] = 1
	_play(s, 34)
	assert_eq(s.pending.kind, PendingDecision.Kind.PLAY, "이미 정했으면 다시 묻지 않음")
	assert_eq(s.turn_seat, 1)


# ---------------------------------------------------------------- 결정론·오류

func test_DET_same_actions_same_hash() -> void:
	var a := eng.new_game(424242, 0)
	var b := eng.new_game(424242, 0)
	assert_eq(a.fingerprint(), b.fingerprint(), "같은 시드는 같은 분배")
	AutoPlay.run(eng, a)
	AutoPlay.run(eng, b)
	assert_eq(a.fingerprint(), b.fingerprint(), "같은 액션열은 같은 최종 상태")
	var c := eng.new_game(424243, 0)
	assert_ne(a.fingerprint(), c.fingerprint())


func test_deal_sizes_and_conservation() -> void:
	var s := eng.new_game(7, 1)
	assert_eq(s.hands[0].size(), 10)
	assert_eq(s.hands[1].size(), 10)
	assert_eq(s.stock.size() + s.floor_cards.size() + s.captured[0].size() + s.captured[1].size(), 30)
	assert_eq(s.card_count_total(), 50)
	assert_eq(s.turn_seat, 1, "선이 먼저")


func test_full_naive_game_finishes_and_conserves_cards() -> void:
	for seed_value in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]:
		var s := eng.new_game(seed_value, seed_value % 2)
		var n := AutoPlay.run(eng, s)
		assert_true(s.finished, "시드 %d 가 끝나지 않음 (%d 액션)" % [seed_value, n])
		assert_true(n <= 100, "액션 수 %d" % n)
		assert_eq(s.card_count_total(), 50, "시드 %d 카드 보존" % seed_value)


func test_invalid_action_no_mutation() -> void:
	var s := B.make([[0, 2], [4]], [16], [24])
	var before := s.fingerprint()
	assert_false(eng.apply(s, GameAction.play_card(1, 4)).ok(), "내 턴이 아님")
	assert_false(eng.apply(s, GameAction.play_card(0, 99)).ok(), "손에 없는 카드")
	assert_false(eng.apply(s, GameAction.play_card(0, 4)).ok(), "상대 카드")
	assert_false(eng.apply(s, GameAction.select_floor(0, 16)).ok(), "선택 단계가 아님")
	assert_false(eng.apply(s, GameAction.choose_kookjin(0, true)).ok(), "국진 단계가 아님")
	assert_eq(s.fingerprint(), before, "오류 액션은 상태를 바꾸지 않음")
	assert_eq(s.action_log.size(), 0, "오류 액션은 로그에도 남지 않음")


func test_pending_blocks_other_actions() -> void:
	var s := B.make([[0], OPP], [1, 2], [28])
	_play(s, 0)
	assert_eq(s.pending.kind, PendingDecision.Kind.SELECT_FLOOR)
	var before := s.fingerprint()
	assert_false(eng.apply(s, GameAction.play_card(0, 0)).ok())
	assert_false(eng.apply(s, GameAction.select_floor(0, 99)).ok(), "후보가 아닌 카드")
	assert_eq(s.fingerprint(), before)


func test_duplicate_state_is_independent() -> void:
	var s := eng.new_game(11, 0)
	var copy := s.duplicate_state()
	assert_eq(copy.fingerprint(), s.fingerprint())
	AutoPlay.run(eng, copy)
	assert_ne(copy.fingerprint(), s.fingerprint(), "복제본을 진행해도 원본은 그대로")
	assert_eq(s.hands[0].size(), 10)
