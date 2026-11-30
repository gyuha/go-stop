extends SceneTree
## 조합 + 기존 GO/STOP에 관련된 실제 회귀 결과를 짧게 확인한다.


func _initialize() -> void:
	var passed := 0
	var failed := 0
	for path in ["res://tests/test_combo_effect.gd", "res://tests/test_opponent_effect.gd", "res://tests/test_go_effect.gd", "res://tests/test_stop_effect.gd", "res://tests/test_presenter.gd", "res://tests/test_floor_shake.gd"]:
		var script: Script = load(path)
		if script == null or not script.can_instantiate():
			print("FAIL " + path + "::<load>")
			failed += 1
			continue
		for method in script.get_script_method_list():
			var name: String = method.name
			if not name.begins_with("test_"):
				continue
			var test: Object = script.new()
			await test.call(name)
			if test.failures.is_empty():
				passed += 1
				print("PASS " + path + "::" + name)
			else:
				failed += 1
				print("FAIL " + path + "::" + name + ": " + " | ".join(test.failures))
	await create_timer(0.15).timeout
	print("COMBO_CHECKS passed=%d failed=%d" % [passed, failed])
	quit(0 if failed == 0 else 1)
