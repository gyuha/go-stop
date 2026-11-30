extends "res://tests/test_case.gd"

func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _open(label: String = "default") -> App:
	var save := SaveService.new()
	save.root = "user://tests/coin_%s/" % label
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	save.delete("profile.json")
	save.delete("match.json")
	var app: App = load("res://meta/app.tscn").instantiate()
	app.autostart = false
	_tree().root.add_child(app)
	app.configure(save)
	app.boot()
	app.wallet.profile["balance"] = 38970
	app.go("lobby")
	return app


func _frames() -> void:
	await _tree().process_frame
	await _tree().process_frame


func test_COIN_exact_multiplier_layout_matrix_and_input_passthrough() -> void:
	var app := _open()
	var lobby: Control = app.current
	var coin: RechargeMultiplierBadge = lobby.recharge_coin
	for dimensions in [Vector2(360,640),Vector2(412,915),Vector2(600,960)]:
		lobby._fit_available(Rect2(Vector2(0,48),dimensions-Vector2(0,72)))
		for mult in [1,2,3,5,10,99,100,1000,9223372036854775807]:
			coin.set_multiplier(mult,true)
			await _frames()
			assert_eq(coin.value_label.text,"×%d" % mult)
			assert_true(coin.size.x <= 390 and coin.size.y <= 196)
			assert_true(Rect2(0,0,1080,1920).encloses(Rect2(coin.position,coin.size).grow(5)), "배지와 그림자는 화면 안쪽")
			assert_true(coin.value_label.get_theme_font_size("font_size") >= 34)
			assert_true(Rect2(Vector2.ZERO,coin.size).encloses(Rect2(coin.value_label.position,coin.value_label.size)), "배율 Label은 배지 내부")
			assert_false(coin.get_global_rect().intersects(lobby.balance_label.get_global_rect()), "보유금 침범 없음")
			assert_false(Rect2(coin.position,coin.size).intersects(_charge_ink_rect(lobby)), "충전 글자 영역 침범 없음")
			assert_false(Rect2(coin.position,coin.size).intersects(Rect2(380,0,320,150)), "펀치홀 공간 침범 없음")
			if mult <= 10:
				assert_eq(coin.size,Vector2(136,136),"현재 정책 범위는 동일 크기")
			if not coin.capsule:
				var width := coin.value_label.get_theme_font("font").get_string_size(coin.value_label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,coin.value_label.get_theme_font_size("font_size")).x
				assert_true(width <= coin.size.x * RechargeMultiplierBadge.SAFE_WIDTH, "고정 배정 폭에서 글자 맞춤")
	assert_eq(coin.mouse_filter,Control.MOUSE_FILTER_IGNORE)
	assert_eq(coin.art.mouse_filter,Control.MOUSE_FILTER_IGNORE)
	assert_eq(coin.value_label.mouse_filter,Control.MOUSE_FILTER_IGNORE)
	assert_false(coin.clip_contents)
	assert_false(lobby.stage.clip_contents)
	app.queue_free()
	await _frames()


func test_COIN_press_disabled_and_focus_keep_number_contrast() -> void:
	var app := _open()
	var lobby: Control = app.current
	var coin: RechargeMultiplierBadge = lobby.recharge_coin
	coin.set_multiplier(10,true)
	lobby.recharge_button.button_down.emit()
	assert_eq(coin.modulate.a,1.0)
	assert_eq(coin.modulate.v,1.0)
	lobby.recharge_button.button_up.emit()
	lobby.recharge_button.grab_focus()
	assert_true(lobby.recharge_button.has_focus())
	assert_eq(coin.value_label.get_theme_color("font_color"),Color("8c0713"))
	lobby.recharge_button.disabled = true
	lobby.recharge_button.modulate.a = 0.45
	assert_eq(coin.value_label.modulate.a,1.0)
	assert_eq(coin.value_label.text,"×10")
	app.queue_free()
	await _frames()


func test_COIN_quote_refresh_after_cancel_reward_and_limit() -> void:
	var app := _open("claim")
	await _frames()
	var lobby: Control = app.current
	var before := app.wallet.balance
	assert_eq(lobby.recharge_badge.text,"×%d" % int(app.wallet.recharge_quote(false).mult))
	lobby.recharge_button.pressed.emit()
	await _frames()
	app._close_recharge()
	assert_eq(app.wallet.balance,before)
	assert_eq(lobby.recharge_badge.text,"×%d" % int(app.wallet.recharge_quote(false).mult))
	lobby.recharge_button.pressed.emit()
	await _frames()
	app.recharge_popup.buttons[0].pressed.emit()
	await _frames()
	assert_eq(lobby.recharge_badge.text,"×%d" % int(app.wallet.recharge_quote(false).mult))
	assert_null(app.recharge_popup, "받으면 팝업이 닫힌다")
	app.wallet.profile.ads.claims_today = Recharge.DAILY_LIMIT
	lobby.refresh()
	assert_true(lobby.recharge_button.disabled)
	assert_false(lobby.recharge_coin.visible)
	assert_false(lobby.recharge_badge.visible)
	app.queue_free()
	await _frames()


func test_COIN_charge_label_centers_on_red_face_not_coin_union() -> void:
	var app := _open()
	var lobby: Control = app.current
	await _frames()
	var label_center: Vector2 = lobby.recharge_label.position + lobby.recharge_label.size / 2.0
	assert_true(absf(label_center.x - 187.5) < 0.5,"x center=%s" % label_center)
	assert_true(absf(label_center.y - 82.0) < 0.5,"y center=%s" % label_center)
	for mult in [2,10,1000,9223372036854775807]:
		lobby.recharge_coin.set_multiplier(mult,true)
		if mult > 10:
			assert_true(lobby.recharge_coin.position.y + lobby.recharge_coin.size.y <= lobby.recharge_button.position.y + lobby.recharge_label.position.y - 7.9)
		assert_false(Rect2(lobby.recharge_coin.position,lobby.recharge_coin.size).intersects(_charge_ink_rect(lobby)))
		if mult <= 10:
			var coin = lobby.recharge_coin
			var art_size := Vector2(coin.size.x, coin.size.x * 330.0 / 360.0)
			var center: Vector2 = coin.position + (coin.size-art_size)/2.0 + art_size*RechargeMultiplierBadge.VISUAL_CENTER
			assert_true(center.distance_to(Vector2(1002.5,241.5)) < 0.5,"금화 시각 중심은 버튼 오른쪽 위 모서리")
	app.queue_free()
	await _frames()


func _charge_ink_rect(lobby: Control) -> Rect2:
	var label: Label = lobby.recharge_label
	var ink := label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,52)
	var center: Vector2 = lobby.recharge_button.position + label.position + label.size/2.0
	return Rect2(center-ink/2.0,ink).grow(3)
