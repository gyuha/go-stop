extends "res://tests/test_case.gd"

const B := preload("res://tests/support/deck_builder.gd")
const Sim := preload("res://tests/support/sim.gd")
const AutoPlay := preload("res://tests/support/auto_play.gd")

var eng := RuleEngine.new()

const OPP := [4]


func _obs(s: GameState, seat: int = -1) -> Observation:
	return eng.observe(s, s.pending.seat if seat < 0 else seat)


func _decide(level: int, s: GameState, seed_value: int = 1) -> GameAction:
	var npc := NpcController.new(level, GameRng.new(seed_value))
	return npc.decide(_obs(s), s.pending)


# ---------------------------------------------------------------- 인터페이스

func test_AI_controller_interface() -> void:
	var npc := NpcController.new(2, GameRng.new(1))
	assert_true(npc is PlayerController)
	assert_false(npc.is_human())
	var s := eng.new_game(5, 0)
	var a := npc.decide(_obs(s), s.pending)
	assert_true(a != null)
	assert_true(eng.apply(s, a).ok())


func test_AI_returns_null_when_nothing_to_decide() -> void:
	var s := eng.new_game(5, 0)
	var other := eng.observe(s, 1 - s.pending.seat)
	assert_true(NpcController.new(2, GameRng.new(1)).decide(other, s.pending) == null, "내 차례가 아니면 결정하지 않음")


func test_AI_level_for_room() -> void:
	assert_eq(NpcController.level_for_room(1), 1)
	assert_eq(NpcController.level_for_room(2), 1)
	assert_eq(NpcController.level_for_room(3), 2)
	assert_eq(NpcController.level_for_room(4), 2)
	assert_eq(NpcController.level_for_room(5), 3)
	assert_eq(NpcController.level_for_room(6), 3)
	assert_eq(NpcController.level_for_room(7), 3, "신(7)은 L4 전까지 L3")


func test_AI_weights_file_has_all_keys() -> void:
	for k in ["kwang", "godori", "dan", "score_point", "defense", "l1_mistake_rate", "l3_flip", "l3_go_ev",
			"w_jjok", "w_ppuk", "w_ddadak", "w_const", "opp_chance"]:
		assert_true(Heuristic.w().has(k), "ai_weights.json 에 %s 없음" % k)


# ---------------------------------------------------------------- 결정론

func test_AI_deterministic() -> void:
	for level in [1, 2, 3]:
		for seed_value in range(1, 16):
			var s := eng.new_game(seed_value, seed_value % 2)
			for i in seed_value % 6:
				if s.finished:
					break
				eng.apply(s, AutoPlay.next_action(eng, s))
			if s.finished:
				continue
			var a := _decide(level, s, 77)
			var b := _decide(level, s, 77)
			assert_eq(a.to_dict(), b.to_dict(), "L%d 시드 %d: 같은 관찰·같은 RNG 는 같은 수" % [level, seed_value])


# ---------------------------------------------------------------- 합법성 (시뮬레이션)

func test_AI_L1_plays_legal_games() -> void:
	_legal_games("npc:L1")


func test_AI_L2_plays_legal_games() -> void:
	_legal_games("npc:L2")


func test_AI_L3_plays_legal_games() -> void:
	_legal_games("npc:L3")


func test_AI_mixed_plays_legal_games() -> void:
	_legal_games("npc:mixed")


func _legal_games(policy_name: String) -> void:
	var policy := Sim.make_policy(policy_name, GameRng.new(3))
	for i in 120:
		var rep := Sim.run_game(eng, 2000 + i, i % 2, policy)
		assert_true(rep["finished"], "%s 판 %d 안 끝남" % [policy_name, i])
		assert_eq(rep["violations"], [], "%s 판 %d 위반 %s" % [policy_name, i, str(rep["violations"])])


# ---------------------------------------------------------------- L1

func test_AI_L1_prefers_matching_card() -> void:
	# 손패 2장 중 0(1월)만 바닥과 맞는다. 실수율 30% 를 감안해도 과반은 맞는 패를 낸다.
	var hits := 0
	for sd in 100:
		var s := B.make([[0, 24], OPP], [2], [28])
		if _decide(1, s, sd).card_id == 0:
			hits += 1
	assert_true(hits >= 60, "맞는 패 선택 %d/100" % hits)
	assert_true(hits < 100, "L1 은 가끔 실수해야 함")


func test_AI_L1_never_uses_shake_or_bomb() -> void:
	for sd in 30:
		var s := B.make([[0, 1, 2, 24], OPP], [3, 16], [28])
		var a := _decide(1, s, sd)
		assert_true(a.kind == GameAction.Kind.PLAY_CARD or a.kind == GameAction.Kind.PLAY_BOMB_DUMMY)


# ---------------------------------------------------------------- L2

func test_AI_L2_captures_instead_of_dumping() -> void:
	for sd in 20:
		var s := B.make([[0, 24], OPP], [2], [28])
		var a := _decide(2, s, sd)
		assert_eq(a.card_id, 0, "짝이 맞는 카드를 먼저")


func test_AI_L2_prefers_valuable_capture() -> void:
	# 3월 광(8)과 같은 월 피(10)가 모두 바닥에 있다면 광 쪽 짝을 선택하는 수를 더 높게 본다.
	var s := B.make([[0, 4], OPP], [2, 5], [28])
	# 0(1월 광)은 2(1월 피)와, 4(2월 열 고도리)는 5(2월 홍단 띠)와 짝이 된다.
	var a := _decide(2, s, 1)
	assert_eq(a.card_id, 4, "고도리 열 + 홍단 띠 쪽이 더 값짐")


func test_AI_L2_selects_more_valuable_floor_card() -> void:
	var s := B.make([[0], OPP], [1, 2], [28])
	eng.apply(s, GameAction.play_card(0, 0))
	assert_eq(s.pending.kind, PendingDecision.Kind.SELECT_FLOOR)
	var a := _decide(2, s, 1)
	assert_eq(a.kind, GameAction.Kind.SELECT_FLOOR)
	assert_eq(a.card_id, 1, "홍단 띠가 일반 피보다 값짐")


func test_AI_L2_kookjin_chooses_pee_when_it_completes_ten() -> void:
	var s := B.make([[34], OPP], [32], [24], {"captured": [[2, 3, 6, 7, 10, 11, 14, 15], []]})
	eng.apply(s, GameAction.play_card(0, 34))
	assert_eq(s.pending.kind, PendingDecision.Kind.CHOOSE_KOOKJIN)
	assert_true(_decide(2, s, 1).flag, "쌍피로 써서 피 10장을 채움")


func test_AI_L2_kookjin_chooses_yeol_when_it_makes_five() -> void:
	var s := B.make([[34], OPP], [32], [24], {"captured": [[4, 12, 16, 20], []]})
	eng.apply(s, GameAction.play_card(0, 34))
	assert_eq(s.pending.kind, PendingDecision.Kind.CHOOSE_KOOKJIN)
	assert_false(_decide(2, s, 1).flag, "열로 써서 열 5장(+1점)")


func _go_stop_state(my_cap: Array, opp_cap: Array, hand: Array = [24, 25, 26, 27]) -> GameState:
	var s := B.make([hand, [4, 5, 6, 7]], [], [28, 29, 30], {"captured": [my_cap, opp_cap]})
	s.pending = PendingDecision.make(PendingDecision.Kind.GO_STOP, 0, [8])
	return s


func test_AI_L2_stops_when_opponent_is_strong() -> void:
	# 내 점수 8(3광+고도리). 상대도 5점 이상이면 스톱.
	var mine := [0, 8, 28, 4, 12, 29]
	var opp := [2, 3, 6, 7, 10, 11, 14, 15, 18, 19, 22, 23, 26, 27]  # 피 14장 → 5점
	var s := _go_stop_state(mine, opp)
	assert_eq(_decide(2, s, 1).kind, GameAction.Kind.STOP)


func test_AI_L2_stops_when_hand_is_nearly_empty() -> void:
	var s := _go_stop_state([0, 8, 28, 4, 12, 29], [], [24, 25])
	assert_eq(_decide(2, s, 1).kind, GameAction.Kind.STOP)


func test_AI_L2_goes_when_opponent_is_weak_and_hand_is_long() -> void:
	var s := _go_stop_state([0, 8, 28, 4, 12, 29], [], [24, 25, 26, 27, 20, 21])
	assert_eq(_decide(2, s, 1).kind, GameAction.Kind.GO, "상대 점수 0, 손패 6장이면 고")


func test_AI_L1_go_stop_is_stop_below_eight() -> void:
	var s := _go_stop_state([0, 8, 28, 2, 3, 6, 7, 10, 11, 14, 15, 18], [])  # 3광 3점 + 피 12장 4점 = 7
	for sd in 20:
		assert_eq(_decide(1, s, sd).kind, GameAction.Kind.STOP)


# ---------------------------------------------------------------- L3

func test_AI_L3_uses_only_unseen_cards() -> void:
	var s := eng.new_game(13, 0)
	var o := _obs(s)
	var ctx := Heuristic.make_ctx(o, 3)
	assert_eq(ctx.unseen.size(), o.opp_hand_count + o.stock_count)
	for c in ctx.unseen:
		assert_false(o.hand.has(c))
		assert_false(o.floor_cards.has(c))


func test_AI_L3_decision_does_not_depend_on_hidden_cards() -> void:
	# 상대 손패와 더미 카드를 맞바꿔도(내 관찰은 같다) L3 의 결정은 같다.
	for seed_value in range(1, 12):
		var s := eng.new_game(seed_value, 0)
		var t := s.duplicate_state()
		var opp := 1 - s.pending.seat
		var tmp: Card = t.hands[opp][0]
		t.hands[opp][0] = t.stock[0]
		t.stock[0] = tmp
		var a := _decide(3, s, 5)
		var b := _decide(3, t, 5)
		assert_eq(a.to_dict(), b.to_dict(), "시드 %d: 비공개 정보가 결정에 영향" % seed_value)
