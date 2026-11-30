extends SceneTree
## 화면 통합 E2E. 실제 res://game/match_screen.tscn 을 로드해 끝까지 둔다.
## 사용: bash tests/gd.sh -s res://tests/e2e_autoplay.gd -- --matches 10
##       bash tests/gd.sh -s res://tests/e2e_autoplay.gd -- --human-script --matches 3
## 출력: E2E matches=N completed=N errors=0  /  E2E human_matches=N completed=N errors=0

const Driver := preload("res://tests/support/screen_driver.gd")


func _initialize() -> void:
	var matches := 10
	var human := false
	var a := OS.get_cmdline_user_args()
	var i := 0
	while i < a.size():
		if a[i] == "--human-script":
			human = true
		elif a[i] == "--matches" and i + 1 < a.size():
			matches = int(a[i + 1])
			i += 1
		i += 1
	var completed := 0
	var errors := 0
	var popups := {}
	for m in matches:
		var r: Dictionary = await Driver.run_match(self, 100 + m, m % 2, human)
		if r["completed"]:
			completed += 1
		for e in r["errors"]:
			errors += 1
			print("E2E-ERROR match=%d %s" % [m, e])
		for p in r["popups"]:
			popups[p] = popups.get(p, 0) + 1
	if human:
		print("E2E popups used: %s" % str(popups))
		print("E2E human_matches=%d completed=%d errors=%d" % [matches, completed, errors])
	else:
		print("E2E matches=%d completed=%d errors=%d" % [matches, completed, errors])
	quit(0 if (completed == matches and errors == 0) else 1)
