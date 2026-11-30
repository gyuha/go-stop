extends SceneTree
func _initialize() -> void:
	var script: Script = load("res://tests/test_recharge_coin.gd")
	var passed := 0
	var failed := 0
	for item in script.get_script_method_list():
		var name := str(item.name)
		if not name.begins_with("test_COIN_"):
			continue
		var test = script.new()
		await test.call(name)
		if test.failures.is_empty():
			passed += 1
			print("COIN_PASS ",name)
		else:
			failed += 1
			print("COIN_FAIL ",name," ",test.failures)
	print("COIN_RESULT passed=%d failed=%d" % [passed,failed])
	quit(0 if failed == 0 and passed == 4 else 1)
