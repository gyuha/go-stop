extends "res://tests/test_case.gd"

const B := preload("res://tests/support/deck_builder.gd")
const AutoPlay := preload("res://tests/support/auto_play.gd")

var eng := RuleEngine.new()

const OPP := [4]


func _special_count(r: ApplyResult, sp: int) -> int:
	var n := 0
	for e in r.events:
		if e.kind == GameEvent.Kind.SPECIAL and e.special == sp:
			n += 1
	return n


func _dummy_count(s: GameState, seat: int) -> int:
	return s.hands[seat].filter(func(c): return c.is_bomb_dummy()).size()


# ---------------------------------------------------------------- S07 흔들기

func test_S07_shake_declares_and_plays_card() -> void:
	var s := B.make([[0, 1, 2], OPP], [16], [24])
	var r := eng.apply(s, GameAction.declare_shake(0, 0))
	assert_true(r.ok(), r.error)
	assert_eq(s.shake_count[0], 1)
	assert_eq(_special_count(r, GameEvent.Special.SHAKE), 1)
	assert_true(s.floor_cards.has(B.card(0)), "선언과 함께 그 카드를 냄")
	assert_eq(s.hands[0].size(), 2)
	assert_eq(s.turn_seat, 1)


func test_S07_shake_not_allowed_with_two_cards() -> void:
	var s := B.make([[0, 1, 24], OPP], [16], [28])
	var before := s.fingerprint()
	assert_false(eng.apply(s, GameAction.declare_shake(0, 0)).ok())
	assert_eq(s.fingerprint(), before)


func test_S07_shake_not_allowed_when_floor_has_month() -> void:
	var s := B.make([[0, 1, 2], OPP], [3], [28])
	assert_false(eng.apply(s, GameAction.declare_shake(0, 0)).ok(), "바닥에 같은 월이 있으면 폭탄 상황")


func test_S07_plain_play_without_declaring_does_not_count() -> void:
	var s := B.make([[0, 1, 2], OPP], [16], [24])
	eng.apply(s, GameAction.play_card(0, 0))
	assert_eq(s.shake_count[0], 0, "선언은 선택 사항")


# ---------------------------------------------------------------- S08 폭탄

func test_S08_bomb_captures_four_steals_pee_and_gives_dummies() -> void:
	var s := B.make([[0, 1, 2, 24], OPP], [3, 16], [28], {"captured": [[], [6]]})
	var r := eng.apply(s, GameAction.play_bomb(0, [0, 1, 2]))
	assert_true(r.ok(), r.error)
	assert_eq(_special_count(r, GameEvent.Special.BOMB), 1)
	assert_eq(B.ids(s.captured[0]), [0, 1, 2, 3, 6], "4장 + 상대 피 1장")
	assert_eq(s.bomb_count[0], 1)
	assert_eq(s.shake_count[0], 0, "배수는 정산에서 흔들기+폭탄을 합산")
	assert_eq(_dummy_count(s, 0), 2, "폭탄 더미 카드 2장")
	assert_eq(B.ids(s.floor_cards), [16, 28])
	assert_eq(s.turn_seat, 1)


func test_S08_dummy_turn_only_flips() -> void:
	var s := B.make([[0, 1, 2, 24], [4, 5]], [3, 16], [28, 29, 25, 26])
	eng.apply(s, GameAction.play_bomb(0, [0, 1, 2]))
	eng.apply(s, GameAction.play_card(1, 4))  # 상대 턴
	assert_eq(s.turn_seat, 0)
	var hand_before: int = s.hands[0].size()
	var stock_before: int = s.stock.size()
	var r := eng.apply(s, GameAction.play_bomb_dummy(0))
	assert_true(r.ok(), r.error)
	assert_eq(s.stock.size(), stock_before - 1, "뒤집기만 한다")
	assert_eq(s.hands[0].size(), hand_before - 1)
	assert_eq(_dummy_count(s, 0), 1)
	assert_eq(s.turn_seat, 1)


func test_S08_dummy_can_be_played_as_a_card() -> void:
	var s := B.make([[0, 1, 2, 24], [4, 5]], [3, 16], [28, 29])
	eng.apply(s, GameAction.play_bomb(0, [0, 1, 2]))
	eng.apply(s, GameAction.play_card(1, 4))
	var dummy: Card = s.hands[0].filter(func(c): return c.is_bomb_dummy())[0]
	assert_true(eng.apply(s, GameAction.play_card(0, dummy.id)).ok())
	assert_eq(_dummy_count(s, 0), 1)


func test_S08_bomb_rejected_without_exactly_one_on_floor() -> void:
	var s := B.make([[0, 1, 2, 24], OPP], [16], [28])
	var before := s.fingerprint()
	assert_false(eng.apply(s, GameAction.play_bomb(0, [0, 1, 2])).ok(), "바닥에 그 월이 없음")
	assert_false(eng.apply(s, GameAction.play_bomb(0, [0, 1])).ok(), "2장")
	assert_false(eng.apply(s, GameAction.play_bomb(0, [0, 1, 24])).ok(), "월이 섞임")
	assert_eq(s.fingerprint(), before)


func test_S08_bomb_turn_parity_keeps_game_length() -> void:
	# 폭탄을 쓴 판도 양쪽이 같은 턴 수로 끝나야 한다(더미 카드 2장이 손패 3장분의 턴을 메운다).
	var s := B.make([[0, 1, 2, 24, 25, 26, 27, 28, 29, 30], [4, 5, 6, 7, 8, 9, 10, 11, 12, 13]],
		[3, 16], [34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 14, 15, 17, 18, 19, 20])
	eng.apply(s, GameAction.play_bomb(0, [0, 1, 2]))
	var n := AutoPlay.run(eng, s)
	assert_true(s.finished, "끝나야 함 (%d)" % n)
	assert_eq(s.turns_taken[0], s.turns_taken[1], "양쪽 턴 수가 같음")


# ---------------------------------------------------------------- S10 총통

func _hand_four_state(seat_with_four: int, dealer: int) -> GameState:
	# 필러 손패는 같은 월이 3장을 넘지 않게, 바닥에도 4장이 생기지 않게 고른다.
	var hands := [[4, 8, 12, 20, 24], [5, 9, 13, 21, 25]]
	hands[seat_with_four] = [0, 1, 2, 3, 16]
	return B.make(hands, [34, 35, 36, 38, 39, 42, 43, 46], [47, 22], {"dealer": dealer, "seat": dealer})


func test_S10_chongtong_owner_wins_not_dealer() -> void:
	var s := _hand_four_state(1, 0)
	var ev := eng.check_start_wins(s)
	assert_true(s.finished)
	assert_eq(s.winner, 1, "총통을 가진 NPC 좌석이 승자, 선(0)이 아님")
	assert_eq(s.end_reason, "chongtong")
	assert_eq(s.result["score"], 7)
	assert_eq(ev.size(), 2, "총통 특수 이벤트 + 종료 이벤트")
	assert_eq(ev[1].kind, GameEvent.Kind.END)


func test_S10_chongtong_dealer_hand() -> void:
	var s := _hand_four_state(0, 0)
	eng.check_start_wins(s)
	assert_eq(s.winner, 0)


func test_S10_chongtong_score_follows_config() -> void:
	var cfg := RuleConfig.new()
	cfg.chong_tong_score = 10
	var s := _hand_four_state(0, 0)
	s.config = cfg
	eng.check_start_wins(s)
	assert_eq(s.result["score"], 10)


func test_S10_finished_state_rejects_actions() -> void:
	var s := _hand_four_state(0, 0)
	eng.check_start_wins(s)
	assert_false(eng.apply(s, GameAction.play_card(0, 0)).ok())


func test_S10_new_game_scan_winner_holds_four() -> void:
	var found := 0
	var non_dealer := 0
	for seed_value in range(1, 3001):
		var dealer := seed_value % 2
		var s := eng.new_game(seed_value, dealer)
		if s.finished and s.end_reason == "chongtong":
			found += 1
			if s.winner != dealer:
				non_dealer += 1
			var per := {}
			for c in s.hands[s.winner]:
				per[c.month] = per.get(c.month, 0) + 1
			assert_true(per.values().any(func(n): return n >= 4), "시드 %d: 승자 손에 4장이 있어야 함" % seed_value)
	assert_true(found > 0, "스캔에서 손패 총통이 한 번도 안 나옴(테스트가 무의미)")
	assert_true(non_dealer > 0, "선이 아닌 좌석의 총통도 나와야 함")


# ---------------------------------------------------------------- S11 바닥 4장

func test_S11_floor_four_detected() -> void:
	var s := B.make([[4], OPP], [0, 1, 2, 3, 16], [24])
	assert_true(RuleEngine.floor_has_four(s))
	var t := B.make([[4], OPP], [0, 1, 2, 16], [24])
	assert_false(RuleEngine.floor_has_four(t))


func test_S11_dealer_wins_option() -> void:
	var cfg := RuleConfig.new()
	cfg.floor_four_of_kind = "dealerWins"
	var s := B.make([[4], OPP], [0, 1, 2, 3, 16], [24], {"config": cfg, "dealer": 1, "seat": 1})
	eng.check_start_wins(s)
	assert_true(s.finished)
	assert_eq(s.winner, 1)


func test_S11_redeal_is_default_and_deterministic() -> void:
	var cfg_win := RuleConfig.new()
	cfg_win.floor_four_of_kind = "dealerWins"
	var seed_hit := -1
	for seed_value in range(1, 40001):
		var probe := eng.new_game(seed_value, 0, cfg_win)
		if probe.finished and RuleEngine.floor_has_four(probe):
			seed_hit = seed_value
			break
	assert_true(seed_hit > 0, "바닥 4장이 나오는 시드를 못 찾음")
	var a := eng.new_game(seed_hit, 0)
	var b := eng.new_game(seed_hit, 0)
	assert_false(RuleEngine.floor_has_four(a), "기본 규칙은 재분배")
	assert_true(a.redeal_count >= 1)
	assert_eq(a.fingerprint(), b.fingerprint(), "재분배도 결정론적")


func test_S11_redeal_also_when_bonus_refill_makes_floor_four() -> void:
	# 바닥 보너스패를 치우고 더미에서 채운 카드 때문에 뒤늦게 같은 월 4장이 되는 판도 재분배한다.
	var hits := 0
	for seed_value in range(1, 60001):
		var probe := GameState.new()
		probe.config = RuleConfig.new()
		probe.seed_value = seed_value
		eng._deal(probe, 0)
		if RuleEngine.floor_has_four(probe):
			continue
		eng.resolve_initial_bonus(probe)
		if not RuleEngine.floor_has_four(probe):
			continue
		hits += 1
		var g := eng.new_game(seed_value, 0)
		assert_false(RuleEngine.floor_has_four(g), "seed %d: 보너스 처리 뒤 4장이면 재분배" % seed_value)
		assert_true(g.redeal_count >= 1, "seed %d: 재분배 횟수 기록" % seed_value)
		if hits >= 5:
			break
	assert_true(hits >= 1, "보너스 채움으로 바닥 4장이 되는 시드를 못 찾음")


func test_S11_no_game_starts_with_floor_four() -> void:
	for seed_value in range(1, 20001):
		assert_false(RuleEngine.floor_has_four(eng.new_game(seed_value, seed_value % 2)), "seed %d" % seed_value)


# ---------------------------------------------------------------- S03 첫뻑·삼뻑

func test_S03_first_ppuk_pays_immediately() -> void:
	var s := B.make([[0], OPP], [1], [2, 24])
	var r := eng.apply(s, GameAction.play_card(0, 0))
	assert_eq(_special_count(r, GameEvent.Special.FIRST_PPUK), 1)
	assert_eq(s.side_payments.size(), 1)
	assert_eq(s.side_payments[0]["from"], 1)
	assert_eq(s.side_payments[0]["to"], 0)
	assert_eq(s.side_payments[0]["score"], 7)


func test_S03_not_first_ppuk_no_payment() -> void:
	var s := B.make([[0], OPP], [1], [2, 24], {"turns_taken": [1, 0]})
	var r := eng.apply(s, GameAction.play_card(0, 0))
	assert_eq(_special_count(r, GameEvent.Special.PPUK), 1)
	assert_eq(_special_count(r, GameEvent.Special.FIRST_PPUK), 0)
	assert_eq(s.side_payments.size(), 0)


func test_S03_first_ppuk_score_follows_config() -> void:
	var cfg := RuleConfig.new()
	cfg.first_ppuk_pay_score = 3
	var s := B.make([[0], OPP], [1], [2, 24], {"config": cfg})
	eng.apply(s, GameAction.play_card(0, 0))
	assert_eq(s.side_payments[0]["score"], 3)


func test_S03_three_ppuk_wins_immediately() -> void:
	var s := B.make([[0], OPP], [1], [2, 24], {"turns_taken": [2, 2]})
	s.ppuk_count = [2, 0]
	var r := eng.apply(s, GameAction.play_card(0, 0))
	assert_true(r.ok(), r.error)
	assert_true(s.finished)
	assert_eq(s.winner, 0)
	assert_eq(s.end_reason, "three_ppuk")
	assert_eq(s.result["score"], 7)
	assert_eq(_special_count(r, GameEvent.Special.THREE_PPUK), 1)


func test_S03_three_ppuk_option_off_continues() -> void:
	var cfg := RuleConfig.new()
	cfg.three_ppuk_wins = false
	var s := B.make([[0], OPP], [1], [2, 24], {"turns_taken": [2, 2], "config": cfg})
	s.ppuk_count = [2, 0]
	eng.apply(s, GameAction.play_card(0, 0))
	assert_false(s.finished)
	assert_eq(s.turn_seat, 1)
