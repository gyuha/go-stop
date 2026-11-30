extends "res://tests/test_case.gd"
const Portrait := preload("res://meta/recharge_portrait.gd")
const Gold := preload("res://meta/recharge_gold_view.gd")

func _wallet(label: String) -> WalletService:
	var save := SaveService.new()
	save.root = "user://tests/recharge_portrait_"+label+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	save.delete("profile.json")
	return WalletService.new(save)

func test_recharge_last_played_persists_and_uses_winner() -> void:
	var wallet := _wallet("winner")
	wallet.remember_match("lv6")
	assert_eq(wallet.recharge_opponent().room.character,"bok_sun")
	assert_false(wallet.recharge_opponent().opponent_won)
	# 상대 승리인데 내 즉시정산 이득이 커 delta는 양수: 결과 winner만 따라야 한다.
	wallet.settle_result({"winner":1,"points":1},[{"from":1,"to":0,"score":20}],0,10,"lv6")
	assert_true(wallet.recharge_opponent().opponent_won)
	var loaded := WalletService.new(wallet.save)
	assert_eq(loaded.profile.version,1,"기존 저장 버전 유지")
	assert_true(loaded.recharge_opponent().opponent_won)
	assert_eq(Portrait.resolve(loaded.recharge_opponent()).pose,"player_lose")
	# 내가 이겼는데 delta는 음수여도 일반 포즈.
	wallet.settle_result({"winner":0,"points":1},[{"from":0,"to":1,"score":20}],0,10,"lv6")
	assert_eq(Portrait.resolve(wallet.recharge_opponent()).pose,"normal")
	wallet.settle_result({"winner":-1,"points":0},[],0,10,"lv6")
	assert_false(wallet.recharge_opponent().opponent_won,"나가리는 일반 포즈")
	wallet.remember_match("lv3")
	assert_eq(wallet.recharge_opponent().room.character,"na_rocker")
	assert_false(wallet.recharge_opponent().opponent_won,"새 실제 판 시작은 일반 포즈")

func test_recharge_missing_and_legacy_profile_fallback() -> void:
	var wallet := _wallet("legacy")
	assert_eq(wallet.recharge_opponent().room.id,"lv1")
	wallet.profile.erase("last_match")
	wallet.remember_room("lv2")
	var loaded := WalletService.new(wallet.save)
	assert_eq(loaded.recharge_opponent().room.id,"lv2")
	assert_false(loaded.recharge_opponent().opponent_won)
	loaded.profile.last_match = {"room_id":"bad","opponent_won":true}
	assert_eq(loaded.recharge_opponent().room.id,"lv1")
	assert_false(loaded.recharge_opponent().opponent_won)
	var missing = Portrait.resolve({"room":{"character":"missing"},"opponent_won":true})
	assert_eq(missing.character,"min_jun")
	assert_eq(missing.pose,"normal")
	assert_true(missing.texture != null)
	var missing_pose = Portrait.resolve({"room":Rooms.by_id("lv6"),"opponent_won":true},"res://missing_poses/")
	assert_eq(missing_pose.character,"bok_sun")
	assert_eq(missing_pose.pose,"normal","승리 자산 누락이면 같은 상대 일반 포즈")

func test_recharge_all_normal_and_opponent_win_pose_assets() -> void:
	for room in Rooms.all():
		for won in [false,true]:
			var art = Portrait.resolve({"room":room,"opponent_won":won})
			assert_eq(art.character,room.character)
			assert_eq(art.pose,"player_lose" if won else "normal")
			assert_true(art.texture != null)
			var head: Rect2 = art.head
			var scale_value: float = art.size.x/art.texture.get_width()
			var visible_head := Rect2(art.position+head.position*scale_value,head.size*scale_value)
			assert_true(Rect2(0,0,1137,879).encloses(visible_head),"머리 표시 영역: "+room.character)


func test_recharge_all_30_alpha_contents_avoid_side_clip_and_hide_bottom() -> void:
	var measured: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/recharge_dialog/portrait_fit/source_bounds.json"))
	var count := 0
	for room in Rooms.all():
		for won in [false,true]:
			var art: Dictionary = Portrait.resolve({"room":room,"opponent_won":won})
			var key := "%s/%s" % [room.character,art.pose]
			var a: Array = measured[key]["alpha_bbox"]
			var k: float = art.size.x/art.texture.get_width()
			var content := Rect2(art.position+Vector2(a[0],a[1])*k,Vector2(a[2],a[3])*k)
			assert_true(content.position.x>=109.99 and content.end.x<=1027.01,key+" 팔/손 좌우 여백")
			assert_true(content.position.y>=119.99,key+" 머리/손 상단 여백")
			assert_true(content.end.y>=999.99,key+" 아래 컷은 패널 뒤")
			var head: Rect2 = art.head
			assert_true(art.position.y+head.end.y*k<835,key+" 얼굴은 패널 위")
			count+=1
	assert_eq(count,30)

func test_recharge_lobby_selection_does_not_replace_played_opponent() -> void:
	var wallet := _wallet("selection")
	wallet.remember_match("lv6")
	var before = wallet.recharge_opponent().duplicate(true)
	# Lobby selection changes local selected index only; app connection still reads wallet.
	var app: App = load("res://meta/app.tscn").instantiate()
	app.autostart = false
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(app)
	app.configure(wallet.save)
	app.boot()
	app.go("lobby")
	app.current.room_buttons["lv3"].pressed.emit()
	assert_eq(app.wallet.recharge_opponent(),before)
	app.show_recharge()
	assert_eq(app.recharge_popup.gold_view.portrait_data.character,"bok_sun")
	app.queue_free()
	await tree.process_frame


func test_recharge_gold_double_click_pays_once() -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var wallet := _wallet("double_click")
	var app: App = load("res://meta/app.tscn").instantiate()
	app.autostart = false
	tree.root.add_child(app)
	app.configure(wallet.save)
	app.boot()
	app.go("lobby")
	app.show_recharge()
	var popup = app.recharge_popup
	assert_true(popup.gold_view != null,"새 금장 자산 연결")
	var balance := app.wallet.balance
	var amount: int = app._recharge_quote.amount
	popup.buttons[0].pressed.emit()
	popup.buttons[0].pressed.emit()
	popup.buttons[1].pressed.emit()
	for frame in 8: await tree.process_frame
	assert_null(app.recharge_popup)
	assert_eq(app.wallet.balance,balance+amount,"빠른 중복 클릭에도 표시 견적을 한 번만 지급")
	assert_eq(app.wallet.profile["ads"]["claims_today"],1)
	app.queue_free()
	await tree.process_frame
