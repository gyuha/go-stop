extends SceneTree

func _initialize() -> void:
	var directory := "res://resource/recharge_coin/previews"
	DirAccess.make_dir_recursive_absolute(directory)
	var save := SaveService.new()
	save.root = "/tmp/matgo-coin-render-save"
	DirAccess.make_dir_recursive_absolute(save.root)
	save.delete("profile.json")
	var app: App = load("res://meta/app.tscn").instantiate()
	app.autostart = false
	root.add_child(app)
	app.configure(save)
	app.boot()
	app.wallet.profile.balance = 38970
	app.go("lobby")
	for dimensions in [Vector2i(360,640),Vector2i(412,915),Vector2i(600,960)]:
		root.size = dimensions
		await process_frame
		await process_frame
		var lobby: Control = app.current
		for mult in [1,2,3,5,10,99,100,1000,9223372036854775807]:
			for state in ["normal","pressed","focus","disabled"]:
				lobby.recharge_button.disabled = false
				lobby.recharge_button.modulate = Color.WHITE
				lobby.recharge_button.release_focus()
				lobby.recharge_coin.set_multiplier(mult,true)
				if state == "pressed":
					lobby.recharge_button.button_down.emit()
				elif state == "focus":
					lobby.recharge_button.grab_focus()
				elif state == "disabled":
					lobby.recharge_button.disabled = true
					lobby.recharge_button.modulate.a = 0.45
				await process_frame
				RenderingServer.force_draw()
				var img := root.get_texture().get_image()
				var crop: Rect2 = lobby.recharge_button.get_global_rect().merge(lobby.recharge_coin.get_global_rect()).grow(8)
				var ratio := Vector2(img.get_size()) / root.get_visible_rect().size
				var pixels := Rect2i(crop.position * ratio,crop.size * ratio).intersection(Rect2i(Vector2i.ZERO,img.get_size()))
				img.get_region(pixels).save_png(directory.path_join("%dx%d_x%d_%s.png" % [dimensions.x,dimensions.y,mult,state]))
				if mult == 3 and state == "normal":
					img.save_png(directory.path_join("screen_%dx%d.png" % [dimensions.x,dimensions.y]))
	app.queue_free()
	await process_frame
	print("COIN_RENDER images=111")
	quit()
