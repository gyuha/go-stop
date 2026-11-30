extends SceneTree

func _initialize() -> void:
	await process_frame
	var app = load("res://meta/app.tscn").instantiate()
	var save := SaveService.new()
	save.root = "user://tests/recharge_preview/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	save.delete("profile.json")
	app.configure(save)
	root.add_child(app)
	app.go("lobby")
	app.show_recharge()
	for pair in [["small", Vector2i(540,960)], ["long",Vector2i(720,1600)], ["wide",Vector2i(900,1280)]]:
		root.size = pair[1]
		root.content_scale_size = pair[1]
		app.recharge_popup.open({"quote":Recharge.quote(30000,true,2,2,false)})
		for frame in 12: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://assets/recharge_dialog/after_%s.png" % pair[0])
	app.queue_free()
	await process_frame
	quit()
