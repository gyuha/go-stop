extends SceneTree
## 헤드리스 테스트 러너. 사용: bash tests/gd.sh -s res://tests/run_all.gd
## 출력: 'PASS <경로>::<함수>' / 'FAIL <경로>::<함수>: <사유>', 마지막 줄 'RESULT passed=N failed=M'

const TestCase := preload("res://tests/test_case.gd")


func _initialize() -> void:
	var code := await _run()
	quit(code)


func _find_tests(dir_path: String, out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	var files := Array(dir.get_files())
	files.sort()
	for f in files:
		if f.begins_with("test_") and f.ends_with(".gd") and f != "test_case.gd":
			out.append(dir_path.path_join(f))
	var dirs := Array(dir.get_directories())
	dirs.sort()
	for d in dirs:
		_find_tests(dir_path.path_join(d), out)


func _run() -> int:
	var paths: Array[String] = []
	_find_tests("res://tests", paths)
	var passed := 0
	var failed := 0
	for p in paths:
		var script: Script = load(p)
		# 컴파일에 실패한 스크립트는 null 이 아니라 '인스턴스를 못 만드는 스크립트'로 돌아온다.
		# 이걸 건너뛰면 깨진 테스트 파일이 있어도 초록불이 켜진다.
		if script == null or not script.can_instantiate():
			print("FAIL %s::<load>: 스크립트를 불러오지 못함(컴파일 오류)" % p.trim_prefix("res://"))
			failed += 1
			continue
		var names: Array[String] = []
		for m in script.get_script_method_list():
			if String(m["name"]).begins_with("test_"):
				names.append(m["name"])
		names.sort()
		if names.is_empty():
			print("FAIL %s::<load>: test_ 로 시작하는 함수가 하나도 없음" % p.trim_prefix("res://"))
			failed += 1
			continue
		for n in names:
			var obj: Object = script.new()
			await obj.call(n)
			var label := "%s::%s" % [p.trim_prefix("res://"), n]
			if obj.failures.is_empty():
				print("PASS " + label)
				passed += 1
			else:
				print("FAIL %s: %s" % [label, " | ".join(obj.failures)])
				failed += 1
	_rm_rf("user://tests")  # 테스트가 쓴 저장 폴더는 사용자 데이터에 남기지 않는다
	print("RESULT passed=%d failed=%d" % [passed, failed])
	return 1 if (failed > 0 or passed == 0) else 0


func _rm_rf(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for f in dir.get_files():
		dir.remove(f)
	for d in dir.get_directories():
		_rm_rf(path.path_join(d))
	DirAccess.remove_absolute(path)
