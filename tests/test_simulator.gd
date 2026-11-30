extends "res://tests/test_case.gd"

const B := preload("res://tests/support/deck_builder.gd")
const Inv := preload("res://tests/support/invariants.gd")
const Sim := preload("res://tests/support/sim.gd")
const AutoPlay := preload("res://tests/support/auto_play.gd")
const Snap := preload("res://core/snapshot.gd")

var eng := RuleEngine.new()


func _naive(engine: RuleEngine, s: GameState) -> GameAction:
	return AutoPlay.next_action(engine, s)


# ---------------------------------------------------------------- 음성 테스트: 불변식이 실제로 잡는다

func test_invariant_detects_missing_card() -> void:
	var s := eng.new_game(3, 0)
	assert_eq(Inv.inv_card_conservation(s), "", "정상 상태는 통과")
	s.floor_cards.pop_back()
	assert_ne(Inv.inv_card_conservation(s), "", "카드 한 장이 사라지면 잡아야 함")


func test_invariant_detects_duplicate_card() -> void:
	var s := eng.new_game(3, 0)
	s.captured[0].append(s.floor_cards[0])
	assert_ne(Inv.inv_card_conservation(s), "")


func test_invariant_detects_dead_end_without_legal_actions() -> void:
	var s := eng.new_game(3, 0)
	s.hands[s.turn_seat] = []
	assert_ne(Inv.inv_legal_actions_exist(eng, s), "", "손패가 없는데 PLAY 를 기다리면 막다른 길")


func test_invariant_detects_tampered_action_log() -> void:
	var s := eng.new_game(5, 0)
	for i in 4:
		eng.apply(s, AutoPlay.next_action(eng, s))
	assert_eq(Inv.inv_determinism(eng, s), "")
	s.action_log.pop_back()
	assert_ne(Inv.inv_determinism(eng, s), "", "로그가 상태와 다르면 잡아야 함")


func test_invariant_detects_progress_overrun() -> void:
	var s := eng.new_game(5, 0)
	assert_ne(Inv.inv_progress(s, 101), "")
	assert_eq(Inv.inv_progress(s, 10), "")


func test_invariant_detects_info_leak() -> void:
	# 관찰이 상대 손패 순서에 의존하도록 일부러 망가뜨린 엔진.
	var leaky := LeakyEngine.new()
	var s := leaky.new_game(9, 0)
	assert_ne(Inv.inv_info_hiding(leaky, s), "", "누수하는 observe 를 잡아야 함")
	assert_eq(Inv.inv_info_hiding(eng, eng.new_game(9, 0)), "", "정상 엔진은 통과")


func test_invariant_detects_bad_money() -> void:
	var s := B.make([[], []], [], [])
	s.finished = true
	s.winner = 0
	s.result = {"points": 0}
	assert_ne(Inv.inv_money_conservation(s), "", "승자가 있는데 점수 0")
	s.winner = -1
	s.result = {"points": 3}
	assert_ne(Inv.inv_money_conservation(s), "", "나가리인데 점수 있음")


class LeakyEngine:
	extends RuleEngine

	func observe(s: GameState, seat: int) -> Observation:
		var o := super.observe(s, seat)
		# 상대 손패 첫 장의 id 를 stock_count 에 섞어 넣는다(비공개 정보 누수).
		var opp_hand: Array = s.hands[1 - seat]
		if not opp_hand.is_empty():
			o.stock_count += opp_hand[0].id
		return o


# ---------------------------------------------------------------- FAIR

func test_FAIR_observation_has_only_public_fields() -> void:
	var s := eng.new_game(11, 0)
	var o := eng.observe(s, 0)
	var names: Array = []
	for p in o.get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			names.append(p["name"])
	names.sort()
	var allowed: Array = Observation.PUBLIC_FIELDS.duplicate()
	allowed.sort()
	assert_eq(names, allowed, "Observation 필드는 화이트리스트와 정확히 같아야 함")


func test_FAIR_observation_ignores_hidden_cards() -> void:
	for seed_value in range(1, 30):
		var s := eng.new_game(seed_value, seed_value % 2)
		if s.finished:
			continue
		for i in seed_value % 7:
			if s.finished:
				break
			eng.apply(s, AutoPlay.next_action(eng, s))
		if s.finished:
			continue
		assert_eq(Inv.inv_info_hiding(eng, s), "", "시드 %d" % seed_value)


func test_FAIR_observation_unseen_cards_match_counts() -> void:
	var s := eng.new_game(21, 0)
	for i in 6:
		eng.apply(s, AutoPlay.next_action(eng, s))
	for seat in 2:
		var o := eng.observe(s, seat)
		assert_eq(o.unseen_cards().size(), o.opp_hand_count + o.stock_count, "좌석 %d: 미공개 = 상대 손패 + 더미" % seat)


func test_FAIR_observation_hides_exact_opponent_hand() -> void:
	var s := eng.new_game(33, 0)
	var o := eng.observe(s, 0)
	for c in o.unseen_cards():
		assert_false(o.hand.has(c), "내 카드는 미공개에 없음")
	assert_eq(o.opp_hand_count, 10)


# ---------------------------------------------------------------- 합법 수

func test_legal_actions_nonempty_until_end() -> void:
	for seed_value in range(1, 40):
		var s := eng.new_game(seed_value, seed_value % 2)
		var guard := 0
		while not s.finished and guard < 100:
			assert_true(eng.legal_actions(s).size() > 0, "시드 %d 에서 합법 수 없음" % seed_value)
			eng.apply(s, AutoPlay.next_action(eng, s))
			guard += 1
		assert_eq(eng.legal_actions(s).size(), 0, "끝난 판은 합법 수 없음")


func test_legal_actions_all_apply_ok() -> void:
	for seed_value in range(1, 25):
		var s := eng.new_game(seed_value, seed_value % 2)
		var guard := 0
		while not s.finished and guard < 100:
			for a in eng.legal_actions(s):
				var copy := s.duplicate_state()
				var r := eng.apply(copy, a)
				assert_true(r.ok(), "시드 %d: 합법이라던 액션이 거부됨 %s" % [seed_value, r.error])
			eng.apply(s, AutoPlay.next_action(eng, s))
			guard += 1


func test_legal_actions_include_shake_and_bomb() -> void:
	var shake := B.make([[0, 1, 2], [4]], [16], [24])
	var kinds := eng.legal_actions(shake).map(func(a): return a.kind)
	assert_true(kinds.has(GameAction.Kind.DECLARE_SHAKE))
	assert_false(kinds.has(GameAction.Kind.PLAY_BOMB))
	var bomb := B.make([[0, 1, 2], [4]], [3, 16], [24])
	var kinds2 := eng.legal_actions(bomb).map(func(a): return a.kind)
	assert_true(kinds2.has(GameAction.Kind.PLAY_BOMB))
	assert_false(kinds2.has(GameAction.Kind.DECLARE_SHAKE))


# ---------------------------------------------------------------- 결정론·이어하기

func test_DET_replay() -> void:
	for seed_value in range(1, 31):
		var s := eng.new_game(seed_value, seed_value % 2)
		AutoPlay.run(eng, s)
		var r := Snap.restore(Snap.to_dict(s), eng)
		assert_true(r != null, "시드 %d 복원 실패" % seed_value)
		assert_eq(r.fingerprint(), s.fingerprint(), "시드 %d" % seed_value)
		var j := Snap.restore_json(Snap.to_json(s), eng)
		assert_true(j != null)
		assert_eq(j.fingerprint(), s.fingerprint(), "JSON 을 거쳐도 같음 (시드 %d)" % seed_value)


func test_DET_resume() -> void:
	for seed_value in range(1, 31):
		var s := eng.new_game(seed_value, seed_value % 2)
		for i in (seed_value * 3) % 15:
			if s.finished:
				break
			eng.apply(s, AutoPlay.next_action(eng, s))
		if s.finished:
			continue
		assert_eq(Inv.inv_resume(eng, s, _naive), "", "시드 %d" % seed_value)


func test_DET_snapshot_rejects_bad_version_and_actions() -> void:
	var s := eng.new_game(4, 0)
	eng.apply(s, AutoPlay.next_action(eng, s))
	var d := Snap.to_dict(s)
	var bad_version := d.duplicate(true)
	bad_version["version"] = 99
	assert_true(Snap.restore(bad_version, eng) == null)
	var bad_action := d.duplicate(true)
	bad_action["actions"][0]["c"] = 9999
	assert_true(Snap.restore(bad_action, eng) == null, "적용 불가능한 액션이 있으면 복원 실패")
	assert_true(Snap.restore_json("not json", eng) == null)


func test_DET_snapshot_keeps_config() -> void:
	var cfg := RuleConfig.new()
	cfg.go_bak = false
	cfg.five_kwang_score = 9
	var s := eng.new_game(8, 1, cfg, 2)
	var r := Snap.restore_json(Snap.to_json(s), eng)
	assert_false(r.config.go_bak)
	assert_eq(r.config.five_kwang_score, 9)
	assert_eq(r.nagari_streak, 2)
	assert_eq(r.dealer, 1)


# ---------------------------------------------------------------- 시뮬레이터 회귀

func test_simulator_random_policy_regression() -> void:
	var policy := Sim.make_policy("random", GameRng.new(42))
	for i in 200:
		var rep := Sim.run_game(eng, 1000 + i, i % 2, policy)
		assert_true(rep["finished"], "판 %d 가 안 끝남" % i)
		assert_eq(rep["violations"], [], "판 %d 위반: %s" % [i, str(rep["violations"])])


func test_simulator_naive_policy_regression() -> void:
	var policy := Sim.make_policy("naive", GameRng.new(1))
	for i in 100:
		var rep := Sim.run_game(eng, 5000 + i, i % 2, policy)
		assert_true(rep["finished"])
		assert_eq(rep["violations"], [])


func test_simulator_reports_violation_with_context() -> void:
	# 정책이 불법 수를 내면 거부 사실이 보고서에 남는다.
	var bad := func(_e, s: GameState) -> GameAction:
		return GameAction.play_card(s.pending.seat, 9999)
	var rep := Sim.run_game(eng, 77, 0, bad)
	assert_false(rep["violations"].is_empty())
	assert_eq(rep["violations"][0]["inv"], "apply_ok")
