extends SceneTree

func _initialize() -> void:
	await process_frame
	var save := SaveService.new()
	save.root = "/tmp/matgo-lobby-design-save"
	DirAccess.make_dir_recursive_absolute(save.root)
	save.delete("profile.json")
	var app: App = load("res://meta/app.tscn").instantiate()
	app.autostart = false
	root.add_child(app)
	app.configure(save)
	app.boot()
	app.wallet.profile["balance"] = 38970
	app.go("lobby")
	for dimensions in [Vector2i(360, 640), Vector2i(412, 915), Vector2i(600, 960), Vector2i(720, 1280)]:
		root.size = dimensions
		await process_frame
		await process_frame
		app.current.select("lv4")
		await process_frame
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png("res://assets/stage_select/preview_%dx%d.png" % [dimensions.x, dimensions.y])
		app.current.scroll.scroll_vertical = 100000
		app.current.select("lv15")
		await process_frame
		await process_frame
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png("res://assets/stage_select/preview_locked_%dx%d.png" % [dimensions.x, dimensions.y])
		app.current.scroll.scroll_vertical = 0
	app.current.scroll.scroll_vertical = 0
	app.current.select("lv4")
	for amount in [38970, 15000000, 1234567890, 9223372036854775807]:
		app.wallet.profile["balance"] = amount
		app.current.refresh()
		await process_frame
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png("res://assets/stage_select/preview_money_%d.png" % amount)
	app.queue_free()
	await process_frame
	quit()
