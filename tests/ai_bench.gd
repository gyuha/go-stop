extends SceneTree
## NPC 서열·성능 벤치.
## 사용: bash tests/gd.sh -s res://tests/ai_bench.gd -- --games 2000 --seed 7
##       bash tests/gd.sh -s res://tests/ai_bench.gd -- --timing
## 같은 시드의 같은 패를 좌석을 바꿔 두 번 두어, 상위 레벨의 평균 정산 점수 차(상위 시점 +승 −패)를 잰다.

func _args() -> Dictionary:
	var out := {"games": 2000, "seed": 7, "timing": false}
	var a := OS.get_cmdline_user_args()
	var i := 0
	while i < a.size():
		var key: String = a[i].trim_prefix("--")
		if key == "timing":
			out["timing"] = true
		elif out.has(key) and i + 1 < a.size():
			out[key] = int(a[i + 1])
			i += 1
		i += 1
	return out


func _play(engine: RuleEngine, seed_value: int, dealer: int, lvl0: int, lvl1: int, base_seed: int, times: Array = []) -> GameState:
	var s := engine.new_game(seed_value, dealer)
	var rng := GameRng.new(base_seed).derive("g%d-%d-%d" % [seed_value, lvl0, lvl1])
	var ctrls := [NpcController.new(lvl0, rng.derive("a")), NpcController.new(lvl1, rng.derive("b"))]
	var guard := 0
	while not s.finished and guard < 200:
		var seat := s.pending.seat
		var t0 := Time.get_ticks_usec()
		var act: GameAction = ctrls[seat].decide(engine.observe(s, seat), s.pending)
		times.append(float(Time.get_ticks_usec() - t0) / 1000.0)
		if not engine.apply(s, act).ok():
			push_error("bench: NPC 가 불법 수를 냄")
			break
		guard += 1
	return s


## hi 시점의 점수 차: 이기면 +points, 지면 −points.
func _signed(s: GameState, hi_seat: int) -> float:
	if s.winner < 0:
		return 0.0
	var pts: float = float(s.result.get("points", 0))
	return pts if s.winner == hi_seat else -pts


func _ladder(engine: RuleEngine, hi: int, lo: int, games: int, base_seed: int) -> float:
	var total := 0.0
	var n := 0
	for i in games:
		var seed_value := base_seed + i
		var dealer := i % 2
		var a := _play(engine, seed_value, dealer, hi, lo, base_seed)  # hi = 좌석 0
		total += _signed(a, 0)
		var b := _play(engine, seed_value, dealer, lo, hi, base_seed)  # hi = 좌석 1
		total += _signed(b, 1)
		n += 2
	return total / float(n)


func _initialize() -> void:
	var args := _args()
	var engine := RuleEngine.new()
	if args["timing"]:
		var times: Array = []
		for i in 60:
			_play(engine, 100 + i, i % 2, 3, 3, 1, times)
		times.sort()
		var p95: float = times[int(float(times.size()) * 0.95)]
		print("AI_TIMING L3 p95_ms=%.2f n=%d max_ms=%.2f" % [p95, times.size(), times[-1]])
		quit(0 if p95 < 100.0 else 1)
		return
	var ok := true
	for pair in [[2, 1], [3, 2]]:
		var mean := _ladder(engine, pair[0], pair[1], int(args["games"]), int(args["seed"]))
		var good := mean > 0.0
		ok = ok and good
		print("LADDER L%d>L%d %s mean=%+.3f" % [pair[0], pair[1], "ok" if good else "FAIL", mean])
	print("BENCH %s" % ("ok" if ok else "FAIL"))
	quit(0 if ok else 1)
