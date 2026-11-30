extends SceneTree
## 헤드리스 무작위 시뮬레이터.
## 사용: bash tests/gd.sh -s res://tests/simulate.gd -- --games 2000 --seed 20261002 --policy random
## 출력 마지막 줄: SIM games=N finished=N unfinished=0 violations=0 max_actions=X

const Sim := preload("res://tests/support/sim.gd")


func _args() -> Dictionary:
	var out := {"games": 1000, "seed": 1, "policy": "random"}
	var a := OS.get_cmdline_user_args()
	var i := 0
	while i < a.size():
		var key: String = a[i].trim_prefix("--")
		if out.has(key) and i + 1 < a.size():
			out[key] = a[i + 1] if key == "policy" else int(a[i + 1])
			i += 1
		i += 1
	return out


func _initialize() -> void:
	var args := _args()
	var engine := RuleEngine.new()
	var policy_rng := GameRng.new(int(args["seed"])).derive("sim-policy")
	var policy := Sim.make_policy(str(args["policy"]), policy_rng)
	if not policy.is_valid():
		print("SIM unknown policy %s" % str(args["policy"]))
		quit(2)
		return
	var finished := 0
	var unfinished := 0
	var violations := 0
	var max_actions := 0
	var reasons := {}
	for i in int(args["games"]):
		var seed_value: int = int(args["seed"]) + i
		var rep := Sim.run_game(engine, seed_value, i % 2, policy)
		max_actions = maxi(max_actions, rep["actions"])
		if rep["finished"]:
			finished += 1
			reasons[rep["end_reason"]] = reasons.get(rep["end_reason"], 0) + 1
		else:
			unfinished += 1
		if not rep["violations"].is_empty():
			violations += rep["violations"].size()
			print("VIOLATION game=%d seed=%d %s recent=%s" % [i, seed_value, str(rep["violations"]), str(rep["recent"])])
	print("REASONS %s" % str(reasons))
	print("SIM games=%d finished=%d unfinished=%d violations=%d max_actions=%d" % [
		int(args["games"]), finished, unfinished, violations, max_actions])
	quit(0 if (violations == 0 and unfinished == 0) else 1)
