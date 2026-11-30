extends SceneTree
## 모든 화면을 한 번씩 띄워 본다. 사용: bash tests/gd.sh -s res://tests/smoke_scenes.gd
## 출력: SMOKE scenes=N errors=M  (title·lobby·match·result·bankrupt·stats = 6)


func _initialize() -> void:
	var save := SaveService.new()
	save.root = "user://tests/smoke/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	for f in ["profile.json", "profile.json.bak", "match.json"]:
		save.delete(f)
	var app: App = load("res://meta/app.tscn").instantiate()
	app.autostart = false
	root.add_child(app)
	app.configure(save)
	app.boot()
	await process_frame

	var scenes := 0
	var errors := 0
	var cases := [
		["title", {}, func(s) -> bool: return s.start_button != null and s.stats_button != null and not ("settings_button" in s)],
		["lobby", {}, func(s) -> bool: return s.room_buttons.size() == 15 and s.balance_label.text.contains("2,500")],
		["match", {"seed": 1, "speed": 0.0, "seat_kinds": ["npc:1", "npc:1"]}, func(s) -> bool: return s.board != null and s.finished],
		["result", {"result": {"type": "stop", "winner": 0, "points": 8, "items": {"kwang": 3}, "multipliers": {}}, "delta": 800, "balance": 30800, "room": Rooms.by_id("lv1")}, func(s) -> bool: return s.lobby_button != null and s.title_label.text != ""],
		["stats", {}, func(s) -> bool: return s.games_label.text == "0판"],
	]
	for c in cases:
		var screen: Control = app.go(c[0], c[1])
		await process_frame
		scenes += 1
		if screen == null or app.current_name != c[0] or not c[2].call(screen):
			errors += 1
			print("SMOKE-ERROR scene=%s" % c[0])
	# 파산 팝업은 오버레이다.
	app.wallet.profile["balance"] = 100
	app.go("lobby")
	await process_frame
	scenes += 1
	if app.bankrupt_popup == null or app.bankrupt_popup.buttons.size() < 2:
		errors += 1
		print("SMOKE-ERROR scene=bankrupt")
	_rm_rf("user://tests")
	print("SMOKE scenes=%d errors=%d" % [scenes, errors])
	quit(0 if (errors == 0 and scenes >= 6) else 1)


func _rm_rf(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for f in dir.get_files():
		dir.remove(f)
	for d in dir.get_directories():
		_rm_rf(path.path_join(d))
	DirAccess.remove_absolute(path)
