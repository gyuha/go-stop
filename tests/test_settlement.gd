extends "res://tests/test_case.gd"

const B := preload("res://tests/support/deck_builder.gd")
const AutoPlay := preload("res://tests/support/auto_play.gd")

var eng := RuleEngine.new()

# 승자: 3광 + 고도리 = 8점 (피 0). 패자: 광 1 + 피 6 → 박 조건에 안 걸린다.
const W := [0, 8, 28, 4, 12, 29]
const L := [44, 2, 3, 6, 7, 10, 11]
const OPP := [4]


func _settle(winner_cap: Array, loser_cap: Array, setup: Callable = Callable()) -> Dictionary:
	var s := B.make([[4], [5]], [], [], {"captured": [winner_cap, loser_cap]})
	if setup.is_valid():
		setup.call(s)
	return Settlement.points(s, 0, "stop")


func _special(r: ApplyResult, sp: int) -> bool:
	for e in r.events:
		if e.kind == GameEvent.Kind.SPECIAL and e.special == sp:
			return true
	return false


func _has_event(r: ApplyResult, k: int) -> bool:
	for e in r.events:
		if e.kind == k:
			return true
	return false


# ---------------------------------------------------------------- S15 고·흔들기 배수

func test_S15_go_multiplier_values() -> void:
	var expected := {0: 8, 1: 9, 2: 10, 3: 22, 4: 48, 5: 104}
	for go in expected:
		var r := _settle(W, L, func(s): s.go_count[0] = go)
		assert_eq(r["points"], expected[go], "%d고" % go)


func test_S15_shake_multiplier() -> void:
	assert_eq(_settle(W, L, func(s): s.shake_count[0] = 1)["points"], 16)
	assert_eq(_settle(W, L, func(s): s.shake_count[0] = 3)["points"], 64, "기존 서버는 흔들기×2라 48이었음")
	assert_eq(_settle(W, L, func(s):
		s.shake_count[0] = 1
		s.bomb_count[0] = 1)["points"], 32, "흔들기+폭탄 합산")


# ---------------------------------------------------------------- S16 고 이후 정체

func _go_stop_state() -> GameState:
	# 시드0 이 한 턴 뒤 8점이 되어 고/스톱을 묻는 판.
	return B.make([[24, 22], [4, 5, 6]], [], [14, 10, 15, 11, 18], {"captured": [W + [16], L]})


func test_S16_go_requires_higher_score() -> void:
	var s := _go_stop_state()
	eng.apply(s, GameAction.play_card(0, 24))
	assert_eq(s.pending.kind, PendingDecision.Kind.GO_STOP, "8점이면 묻는다")
	assert_true(eng.apply(s, GameAction.go(0)).ok())
	assert_eq(s.go_count[0], 1)
	assert_eq(s.last_go_score[0], 8)
	eng.apply(s, GameAction.play_card(1, 4))
	eng.apply(s, GameAction.play_card(0, 22))
	assert_eq(s.pending.kind, PendingDecision.Kind.PLAY, "점수가 그대로면 다시 묻지 않음(옛 서버 B6)")
	assert_eq(s.pending.seat, 1)
	assert_false(s.finished)


func test_S16_go_asks_again_when_score_improves() -> void:
	var s := B.make([[22, 25], [4, 5]], [20], [24], {"captured": [W + [16], L]})
	s.go_count[0] = 1
	s.last_go_score[0] = 8
	eng.apply(s, GameAction.play_card(0, 22))
	assert_eq(Scoring.score(s, 0)["total"], 9, "열 5장째로 9점")
	assert_eq(s.pending.kind, PendingDecision.Kind.GO_STOP)


func test_S16_go_and_stop_rejected_when_not_asked() -> void:
	var s := B.make([[24, 22], [4]], [], [14], {"captured": [[], []]})
	var before := s.fingerprint()
	assert_false(eng.apply(s, GameAction.go(0)).ok())
	assert_false(eng.apply(s, GameAction.stop(0)).ok())
	assert_eq(s.fingerprint(), before)


func test_S16_below_seven_never_asks() -> void:
	var s := B.make([[24, 22], [4]], [], [14], {"captured": [[0, 8], []]})
	eng.apply(s, GameAction.play_card(0, 24))
	assert_eq(s.pending.kind, PendingDecision.Kind.PLAY)


# ---------------------------------------------------------------- S17 피박

const W_PEE10 := [2, 3, 6, 7, 10, 11, 14, 15, 18, 19]


func test_S17_pee_bak_boundary_winner_ten_loser_five_with_double() -> void:
	# 패자: 피 3장 + 쌍피 1장 = 환산 5 → 피박(옛 서버는 쌍피를 1장으로 셌음)
	var r := _settle(W_PEE10, [22, 23, 26, 41, 44])
	assert_true(r["multipliers"]["pee_bak"])
	assert_eq(r["points"], 2, "피 1점 × 피박 2")


func test_S17_pee_bak_boundary_loser_six_no_bak() -> void:
	var r := _settle(W_PEE10, [22, 23, 26, 27, 42, 43, 44])
	assert_false(r["multipliers"]["pee_bak"])
	assert_eq(r["points"], 1)


func test_S17_pee_bak_boundary_winner_nine_no_bak() -> void:
	var r := _settle([2, 3, 6, 7, 10, 11, 14, 15, 18], [44])
	assert_false(r["multipliers"]["pee_bak"], "승자 피 환산 9는 피 점수 없음(옛 서버는 10장 경계를 놓쳤음)")


func test_S17_pee_bak_boundary_winner_exactly_ten_counts() -> void:
	assert_true(_settle(W_PEE10, [44])["multipliers"]["pee_bak"], "정확히 10장도 피박 대상")


func test_S17_pee_bak_exempt_zero_option() -> void:
	var cfg := RuleConfig.new()
	cfg.pee_bak_exempt_zero = true
	assert_false(_settle(W_PEE10, [44], func(s): s.config = cfg)["multipliers"]["pee_bak"])
	assert_true(_settle(W_PEE10, [44])["multipliers"]["pee_bak"], "기본은 면제 없음")


# ---------------------------------------------------------------- S18 광박·고박

func test_S18_kwang_bak_and_go_bak() -> void:
	var no_kwang := [2, 3, 6, 7, 10, 11]
	assert_eq(_settle(W, no_kwang)["points"], 16, "광박 ×2")
	assert_eq(_settle(W, no_kwang, func(s): s.go_count[1] = 1)["points"], 32, "광박 ×2 + 고박 ×2")
	var cfg := RuleConfig.new()
	cfg.go_bak = false
	assert_eq(_settle(W, L, func(s):
		s.config = cfg
		s.go_count[1] = 1)["points"], 8, "고박 옵션 off")


func test_S18_kwang_bak_needs_winner_kwang_score() -> void:
	var r := _settle([2, 3, 6, 7], [2])
	assert_false(r["multipliers"]["kwang_bak"])


# ---------------------------------------------------------------- S19 나가리

func test_S19_nagari_multiplier_accumulates() -> void:
	var cfg := RuleConfig.new()
	assert_eq(Settlement.nagari_multiplier(cfg, 0), 1)
	assert_eq(Settlement.nagari_multiplier(cfg, 1), 2)
	assert_eq(Settlement.nagari_multiplier(cfg, 2), 4)
	assert_eq(Settlement.nagari_multiplier(cfg, 3), 8)
	assert_eq(_settle(W, L, func(s): s.nagari_streak = 2)["points"], 32, "직전 2연속 나가리 ×4 (0원이 아님, 옛 서버 B5)")
	cfg.nagari_multiplier = "cap2"
	assert_eq(Settlement.nagari_multiplier(cfg, 5), 2)
	cfg.nagari_multiplier = "none"
	assert_eq(Settlement.nagari_multiplier(cfg, 5), 1)


func test_S19_exhausted_without_winner_is_nagari() -> void:
	# 둘 다 한 장씩 남은 판. 아무도 7점에 못 닿고 패가 떨어진다.
	var s := B.make([[24], [25]], [], [], {})
	eng.apply(s, GameAction.play_card(0, 24))
	assert_false(s.finished)
	var r := eng.apply(s, GameAction.play_card(1, 25))
	assert_true(r.ok(), r.error)
	assert_true(s.finished)
	assert_eq(s.end_reason, "nagari")
	assert_eq(s.winner, -1)
	assert_eq(s.result["points"], 0)
	assert_eq(s.pending.kind, PendingDecision.Kind.NONE)
	assert_true(_has_event(r, GameEvent.Kind.END))


func test_S19_every_naive_game_ends_with_a_known_reason() -> void:
	var known := ["stop", "chongtong", "nagari", "go_exhausted", "three_ppuk"]
	for seed_value in range(1, 101):
		var s := eng.new_game(seed_value, seed_value % 2)
		AutoPlay.run(eng, s)
		assert_true(s.finished, "시드 %d" % seed_value)
		assert_true(known.has(s.end_reason), "시드 %d: %s" % [seed_value, s.end_reason])
		assert_eq(s.card_count_total(), 50)
		if s.winner >= 0:
			assert_true(s.result["points"] >= 1, "승자가 있으면 점수 1 이상")


func test_S19_go_caller_wins_when_cards_run_out() -> void:
	var s := B.make([[24], [4]], [16], [28, 25], {"captured": [W, L]})
	s.go_count[0] = 1
	s.last_go_score[0] = 8
	eng.apply(s, GameAction.play_card(0, 24))
	assert_false(s.finished, "상대에게 마지막 턴이 남음")
	eng.apply(s, GameAction.play_card(1, 4))
	assert_true(s.finished)
	assert_eq(s.end_reason, "go_exhausted")
	assert_eq(s.winner, 0)
	assert_eq(s.result["points"], 9, "8점 + 1고")


func test_S19_next_game_params() -> void:
	var nagari := eng.new_game(5, 1)
	nagari.finished = true
	nagari.end_reason = "nagari"
	nagari.nagari_streak = 1
	var p := eng.next_game_params(nagari)
	assert_eq(p["dealer"], 1, "나가리면 선 유지")
	assert_eq(p["nagari_streak"], 2)
	var won := eng.new_game(5, 1)
	won.finished = true
	won.end_reason = "stop"
	won.winner = 0
	var q := eng.next_game_params(won)
	assert_eq(q["dealer"], 0, "승자가 선")
	assert_eq(q["nagari_streak"], 0)


# ---------------------------------------------------------------- S20 마지막 턴

func test_S20_last_turn_auto_stop() -> void:
	var s := B.make([[24], OPP], [16], [28], {"captured": [W, L]})
	var r := eng.apply(s, GameAction.play_card(0, 24))
	assert_true(r.ok(), r.error)
	assert_true(s.finished)
	assert_eq(s.winner, 0)
	assert_eq(s.end_reason, "stop")
	assert_eq(s.result["points"], 8)
	assert_true(_has_event(r, GameEvent.Kind.END))
	assert_eq(s.pending.kind, PendingDecision.Kind.NONE, "고/스톱을 묻지 않음")


func test_S20_not_last_turn_asks() -> void:
	var s := B.make([[24, 25], OPP], [16], [28], {"captured": [W, L]})
	eng.apply(s, GameAction.play_card(0, 24))
	assert_false(s.finished)
	assert_eq(s.pending.kind, PendingDecision.Kind.GO_STOP)


# ---------------------------------------------------------------- S21 역전

func test_S21_comeback_stop_applies_go_bak() -> void:
	var s := B.make([[4, 5], [24, 25]], [16], [14], {"seat": 1, "captured": [L, W]})
	s.go_count[0] = 1
	s.last_go_score[0] = 7
	eng.apply(s, GameAction.play_card(1, 24))
	assert_eq(s.pending.kind, PendingDecision.Kind.GO_STOP)
	assert_eq(s.pending.seat, 1)
	var r := eng.apply(s, GameAction.stop(1))
	assert_true(r.ok(), r.error)
	assert_true(s.finished)
	assert_eq(s.winner, 1)
	assert_true(s.result["multipliers"]["go_bak"], "고를 부른 쪽이 역전패")
	assert_eq(s.result["points"], 16)


func test_S21_go_event_and_score_events() -> void:
	var s := _go_stop_state()
	var r1 := eng.apply(s, GameAction.play_card(0, 24))
	assert_true(_has_event(r1, GameEvent.Kind.SCORE))
	assert_true(_has_event(r1, GameEvent.Kind.DECISION))
	var r2 := eng.apply(s, GameAction.go(0))
	assert_true(_has_event(r2, GameEvent.Kind.GO))


# ---------------------------------------------------------------- S22 올인 상한

func test_S22_all_in_cap() -> void:
	var p := Settlement.payout(16, 100, 1000)
	assert_eq(p["requested"], 1600)
	assert_eq(p["paid"], 1000)
	assert_true(p["all_in"])
	var q := Settlement.payout(16, 100, 5000)
	assert_eq(q["paid"], 1600)
	assert_false(q["all_in"])
	assert_eq(Settlement.payout(16, 100)["paid"], 1600, "상한 없음")
	assert_eq(Settlement.payout(0, 100, 0)["paid"], 0)


func test_S22_fixed_score_win_has_no_multipliers() -> void:
	var r := Settlement.fixed(1, "chongtong", 7)
	assert_eq(r["points"], 7)
	assert_eq(Settlement.payout(r["points"], 10, 40)["paid"], 40)


# ---------------------------------------------------------------- S23 선 결정

func test_S23_dealer_by_month() -> void:
	var m12 := B.card(44)
	var m1 := B.card(0)
	assert_eq(RuleEngine.dealer_for(m1, m12), 0, "좌석0이 낮은 월이면 좌석0이 선(옛 서버 B7은 항상 2번째가 선)")
	assert_eq(RuleEngine.dealer_for(m12, m1), 1)
	assert_eq(RuleEngine.dealer_for(B.card(8), B.card(28)), 0, "3월 대 8월")


func test_S23_first_pick_deck_is_five_distinct_kwang() -> void:
	var deck := RuleEngine.first_pick_deck(77)
	assert_eq(deck.size(), 5)
	var months := {}
	for c in deck:
		assert_eq(c.type, Card.Type.KWANG)
		months[c.month] = true
	assert_eq(months.size(), 5, "월이 모두 달라 동점이 없음")
	var again := RuleEngine.first_pick_deck(77)
	assert_eq(B.ids(deck), B.ids(again))
	assert_eq(deck.map(func(c): return c.id), again.map(func(c): return c.id), "순서까지 결정론")
