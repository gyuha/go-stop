extends "res://tests/test_case.gd"

const B := preload("res://tests/support/deck_builder.gd")
const AutoPlay := preload("res://tests/support/auto_play.gd")

var eng := RuleEngine.new()
var _dirs: Array = []


func _fresh_save(label: String) -> SaveService:
	var dir := "user://tests/econ_%s/" % label
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var s := SaveService.new()
	s.root = dir
	for f in ["profile.json", "profile.json.bak", "profile.json.tmp", "match.json", "match.json.bak", "x.json", "x.json.bak", "x.json.tmp"]:
		s.delete(f)
	_dirs.append(dir)
	return s


func _wallet(label: String, now: Array = [1000.0]) -> WalletService:
	var save := _fresh_save(label)
	return WalletService.new(save, func() -> float: return now[0])


func _result(winner: int, points: int, go_count: int = 0) -> Dictionary:
	return {"type": "stop", "winner": winner, "points": points, "go_count": go_count}


# ---------------------------------------------------------------- 첫 지급·파산

func test_ECON_first_grant() -> void:
	var w := _wallet("first")
	assert_eq(w.balance, 2500)
	assert_false(w.is_bankrupt())


func test_ECON_first_grant_only_once() -> void:
	var save := _fresh_save("once")
	var w := WalletService.new(save)
	w.add(-1234)
	var again := WalletService.new(save)
	assert_eq(again.balance, WalletService.FIRST_GRANT - 1234, "다시 열어도 첫 지급을 또 주지 않음")


func test_ECON_remembers_last_room() -> void:
	var save := _fresh_save("lastroom")
	var w := WalletService.new(save)
	assert_eq(w.profile["last_room"], "", "처음엔 기록이 없다")
	w.remember_room("lv4")
	assert_eq(WalletService.new(save).profile["last_room"], "lv4", "다시 열어도 마지막 상대가 남는다")
	# last_room 이 없던 옛 저장 파일도 기본값("")으로 채워 열린다
	var old := _fresh_save("lastroom_old")
	var f := FileAccess.open(old.root + "profile.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": WalletService.VERSION, "balance": 1234, "fallback_ready_at": 0.0,
		"stats": {}, "settings": {}, "dealer": 0, "nagari_streak": 0}))
	f.close()
	var o := WalletService.new(old)
	assert_eq(o.balance, 1234, "옛 프로필의 잔액은 그대로")
	assert_eq(o.profile["last_room"], "")


func test_ECON_bankrupt_threshold() -> void:
	var w := _wallet("bankrupt")
	w.profile["balance"] = 1000
	assert_false(w.is_bankrupt(), "1,000냥이면 Lv.1 방에 들어갈 수 있음")
	w.profile["balance"] = 999
	assert_true(w.is_bankrupt(), "999냥은 어느 방도 못 들어감")
	w.profile["balance"] = 0
	assert_true(w.is_bankrupt())
	assert_eq(Rooms.cheapest_entry(), 1000)


# ---------------------------------------------------------------- 정산·올인

func test_ECON_all_in_cap() -> void:
	var w := _wallet("allin")
	w.profile["balance"] = 1000
	var r := w.settle_result(_result(1, 16), [], 0, 100)
	assert_eq(r["delta"], -1000, "1,600 을 내야 하지만 보유금 1,000 만 냄")
	assert_true(r["all_in"])
	assert_eq(w.balance, 0)
	w.profile["balance"] = 5000
	var r2 := w.settle_result(_result(1, 16), [], 0, 100)
	assert_eq(r2["delta"], -1600)
	assert_false(r2["all_in"])
	assert_eq(w.balance, 3400)


func test_ECON_all_in_cap_never_negative() -> void:
	var w := _wallet("neg")
	w.profile["balance"] = 50
	w.settle_result(_result(1, 999), [], 0, 10000)
	assert_eq(w.balance, 0)


func test_ECON_win_adds_full_payout() -> void:
	var w := _wallet("win")
	var r := w.settle_result(_result(0, 8), [], 0, 100)
	assert_eq(r["delta"], 800, "NPC 는 보유금 한도가 없다")
	assert_eq(w.balance, 3300)
	assert_false(r["all_in"])


func test_ECON_nagari_changes_nothing_but_stats() -> void:
	var w := _wallet("nagari")
	var r := w.settle_result({"type": "nagari", "winner": -1, "points": 0}, [], 0, 100)
	assert_eq(r["delta"], 0)
	assert_eq(w.balance, 2500)
	assert_eq(w.profile["stats"]["nagari"], 1)
	assert_eq(w.profile["stats"]["games"], 1)


func test_ECON_side_payment_first_ppuk() -> void:
	var w := _wallet("ppuk")
	var sp := [{"from": 1, "to": 0, "score": 7, "reason": "first_ppuk"}]
	var r := w.settle_result(_result(0, 8), sp, 0, 100)
	assert_eq(r["delta"], 700 + 800, "첫뻑 7점 + 승리 8점")
	# 내가 상대에게 내는 쪽이면 보유금 상한이 걸린다.
	w.profile["balance"] = 300
	var sp2 := [{"from": 0, "to": 1, "score": 7, "reason": "first_ppuk"}]
	var r2 := w.settle_result({"winner": -1, "points": 0}, sp2, 0, 100)
	assert_eq(r2["delta"], -300)
	assert_true(r2["all_in"])
	assert_eq(w.balance, 0)


func test_ECON_stats_and_by_room() -> void:
	var w := _wallet("stats")
	w.settle_result(_result(0, 8, 2), [], 0, 100, "lv1")
	w.settle_result(_result(1, 3), [], 0, 100, "lv1")
	w.settle_result(_result(0, 40, 4), [], 0, 100, "lv3")
	var st: Dictionary = w.profile["stats"]
	assert_eq(st["games"], 3)
	assert_eq(st["wins"], 2)
	assert_eq(st["losses"], 1)
	assert_eq(st["best_go"], 4)
	assert_eq(st["max_win"], 4000)
	assert_eq(st["won_total"], 4800, "딴 판의 합: 800 + 4,000")
	assert_eq(st["lost_total"], 300, "진 판의 합: 3점 × 100")
	assert_eq(st["by_room"]["lv1"], {"games": 2, "wins": 1})
	assert_eq(st["by_room"]["lv3"], {"games": 1, "wins": 1})


func test_ECON_settle_uses_engine_result_and_side_payments() -> void:
	var w := _wallet("engine")
	var s := B.make([[0], [4]], [1], [2, 24], {"captured": [[], []]})
	eng.apply(s, GameAction.play_card(0, 0))  # 첫뻑
	s.finished = true
	s.winner = -1
	s.result = {"type": "nagari", "winner": -1, "points": 0}
	var r := w.settle(s, 0, 100, "lv1")
	assert_eq(r["delta"], 700, "첫뻑 7점 × 100")


func test_ECON_forfeit_points() -> void:
	var s := B.make([[0], [4]], [], [], {"captured": [[], [0, 8, 28, 4, 12, 29]]})
	var f := Settlement.forfeit(s, 0)
	assert_eq(f["winner"], 1)
	assert_eq(f["points"], 8, "상대 현재 점수 8 > 7")
	var low := B.make([[0], [4]], [], [], {"captured": [[], [0]]})
	assert_eq(Settlement.forfeit(low, 0)["points"], 7, "최소 7점")
	var w := _wallet("forfeit")
	var r := w.settle_result(f, [], 0, 100)
	assert_eq(r["delta"], -800)


# ---------------------------------------------------------------- 저장

## JSON 을 거치면 정수가 실수로 돌아오므로 값은 int 로 비교한다.
func _v(s: SaveService) -> int:
	var d: Variant = s.read_json("x.json")
	return int(d["v"]) if typeof(d) == TYPE_DICTIONARY else -1


func test_ECON_save_atomic() -> void:
	var s := _fresh_save("atomic")
	assert_true(s.write_json("x.json", {"v": 1}))
	assert_eq(_v(s), 1)
	# 교체 단계에서 실패해도 이전 파일이 그대로여야 한다.
	s.simulate_rename_failure = true
	assert_false(s.write_json("x.json", {"v": 2}))
	s.simulate_rename_failure = false
	assert_eq(_v(s), 1, "실패한 저장이 이전 파일을 망가뜨리면 안 됨")
	# 성공하면 새 값, 임시·백업 파일이 남지 않는다.
	assert_true(s.write_json("x.json", {"v": 3}))
	assert_eq(_v(s), 3)
	assert_false(FileAccess.file_exists(s.root + "x.json.tmp"))
	assert_false(FileAccess.file_exists(s.root + "x.json.bak"))
	s.delete("x.json")
	assert_true(s.read_json("x.json") == null)


func test_ECON_save_atomic_recovers_from_backup() -> void:
	var s := _fresh_save("bak")
	s.write_json("x.json", {"v": 1})
	# 교체 도중 크래시한 상태: 본 파일이 없고 .bak 만 있다.
	DirAccess.rename_absolute(s.root + "x.json", s.root + "x.json.bak")
	assert_eq(_v(s), 1, "본 파일이 없으면 .bak 에서 복구")
	s.delete("x.json")


func test_ECON_corrupt_profile_falls_back_to_defaults() -> void:
	var save := _fresh_save("corrupt")
	var f := FileAccess.open(save.root + "profile.json", FileAccess.WRITE)
	f.store_string("{ this is not json")
	f.close()
	var w := WalletService.new(save)
	assert_eq(w.balance, 2500, "손상된 프로필은 기본값(첫 지급)으로 시작")
	assert_eq(w.profile["stats"]["games"], 0)


func test_ECON_settings_persist() -> void:
	var save := _fresh_save("settings")
	var w := WalletService.new(save)
	assert_eq(w.get_setting("tap_mode"), "single")
	w.set_setting("bgm", 0.25)
	w.set_setting("speed", "fast")
	var again := WalletService.new(save)
	assert_eq(again.get_setting("bgm"), 0.25)
	assert_eq(again.speed_factor(), 0.6)


func test_ECON_next_params_persist() -> void:
	var save := _fresh_save("next")
	var w := WalletService.new(save)
	w.remember_next({"dealer": 1, "nagari_streak": 2})
	var again := WalletService.new(save)
	assert_eq(again.profile["dealer"], 1)
	assert_eq(again.profile["nagari_streak"], 2)


func test_ECON_resume_matches_uninterrupted() -> void:
	for seed_value in [3, 8, 15, 22]:
		var save := _fresh_save("resume")
		var a := eng.new_game(seed_value, seed_value % 2)
		var cut: int = 4 + seed_value % 6
		for i in cut:
			if a.finished:
				break
			eng.apply(a, AutoPlay.next_action(eng, a))
			save.write_text("match.json", Snapshot.to_json(a, "lv1"))  # 액션마다 저장
		if a.finished:
			continue
		var text: Variant = save.read_text("match.json")
		var b := Snapshot.restore_json(text, eng)
		assert_true(b != null, "시드 %d 복원" % seed_value)
		assert_eq(b.fingerprint(), a.fingerprint(), "복원 직후 같음")
		AutoPlay.run(eng, a)
		AutoPlay.run(eng, b)
		assert_eq(b.fingerprint(), a.fingerprint(), "시드 %d: 이어서 한 결과 = 중단 없이 한 결과" % seed_value)
		save.delete("match.json")


# ---------------------------------------------------------------- 충전

func test_ECON_recharge_pays_the_quote_once() -> void:
	var w := _wallet("ad1")
	var q := w.recharge_quote()
	assert_true(w.claim_recharge(q))
	assert_eq(w.balance, 2500 + 7500, "처음이라 환영 ×3 → 2,500 × 3")
	assert_eq(w.recharges_left(), Recharge.DAILY_LIMIT - 1, "한 번 받으면 횟수가 줄어든다")


func test_ECON_recharge_refused_after_the_daily_limit() -> void:
	var w := _wallet("ad2")
	w.profile["balance"] = 100000  # 파산 구간이 아니어야 하루 제한이 걸린다
	for i in Recharge.DAILY_LIMIT:
		assert_true(w.claim_recharge(w.recharge_quote()), "%d번째" % (i + 1))
	var before := w.balance
	assert_false(w.claim_recharge(w.recharge_quote()), "상한을 넘으면 거절")
	assert_eq(w.balance, before, "중복 지급 없음")


func test_ECON_offline_fallback() -> void:
	var now := [1000.0]
	var save := _fresh_save("fallback")
	var w := WalletService.new(save, func() -> float: return now[0])
	w.profile["balance"] = 100
	assert_false(w.claim_fallback(), "시작 전에는 받을 수 없음")
	w.start_fallback()
	assert_eq(w.fallback_remaining(), 600)
	now[0] = 1599.0
	assert_false(w.claim_fallback(), "10분 전에는 거부")
	assert_eq(w.balance, 100)
	# 앱을 껐다 켜도 타이머가 유지된다.
	now[0] = 1200.0
	var again := WalletService.new(save, func() -> float: return now[0])
	assert_eq(again.fallback_remaining(), 400)
	now[0] = 1600.0
	assert_true(again.claim_fallback())
	assert_eq(again.balance, 1600, "+1,500")
	assert_eq(again.fallback_remaining(), -1, "받은 뒤에는 타이머가 초기화됨")
	assert_false(again.claim_fallback(), "연속으로 받을 수 없음")


func test_ECON_fallback_start_is_idempotent() -> void:
	var now := [1000.0]
	var w := _wallet("idem", now)
	w.start_fallback()
	now[0] = 1300.0
	w.start_fallback()
	assert_eq(w.fallback_remaining(), 300, "다시 눌러도 타이머가 리셋되지 않음")


# ---------------------------------------------------------------- 방

func test_ECON_lobby_room_lock() -> void:
	assert_eq(Rooms.all().size(), 15)
	assert_eq(Rooms.unlocked(999).size(), 0)
	assert_eq(Rooms.unlocked(1000).map(func(r): return r["id"]), ["lv1"])
	assert_eq(Rooms.unlocked(WalletService.FIRST_GRANT).map(func(r): return r["id"]), ["lv1", "lv2"], "첫 지급으로 Lv.1~2")
	assert_eq(Rooms.unlocked(15000000).size(), 15, "1,500만 냥이면 모두 입장")
	assert_true(Rooms.is_unlocked(Rooms.by_id("lv5"), 18000))
	assert_false(Rooms.is_unlocked(Rooms.by_id("lv8"), 159999))
	assert_true(Rooms.is_unlocked(Rooms.by_id("lv8"), 160000))
	assert_eq(Rooms.by_id("lv15")["point"], 10000)
	assert_eq(Rooms.by_id("nope"), {})


func test_ECON_best_go_counts_go_called_even_when_losing_or_nagari() -> void:
	var w := _wallet("best_go_lose")
	# 내가 3고를 부르고도 상대가 이긴 판 / 고를 부른 뒤 나가리 / 이긴 판은 결과에 적힌 고 횟수
	w.settle_result(_result(1, 6), [], 0, 100, "lv1", 3)
	assert_eq(w.profile["stats"]["best_go"], 3, "진 판에서 부른 3고도 기록")
	w.settle_result({"winner": -1, "points": 0}, [], 0, 100, "lv1", 4)
	assert_eq(w.profile["stats"]["best_go"], 4, "나가리 판에서 부른 고도 기록")
	w.settle_result(_result(0, 8, 2), [], 0, 100, "lv1", 2)
	assert_eq(w.profile["stats"]["best_go"], 4, "더 낮은 고는 최고를 낮추지 않는다")
	w.settle_result(_result(1, 3), [], 0, 100, "lv1")
	assert_eq(w.profile["stats"]["best_go"], 4, "고 횟수를 모르는 진 판은 0 으로 센다")


func test_ECON_settle_uses_my_go_count_from_state() -> void:
	var w := _wallet("best_go_state")
	var s := GameState.new()
	s.go_count = [3, 0]
	s.result = _result(1, 6)  # 내가 3고 뒤에 상대가 이김
	w.settle(s, 0, 100, "lv1")
	assert_eq(w.profile["stats"]["best_go"], 3)
