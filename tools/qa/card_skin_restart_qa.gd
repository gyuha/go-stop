extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var save := SaveService.new()
	save.root = "/tmp/matgo-skin-qa/process-restart-save/"
	DirAccess.make_dir_recursive_absolute(save.root)
	var a: App = load("res://meta/app.tscn").instantiate()
	a.autostart = false
	root.add_child(a)
	a.configure(save)
	if OS.get_cmdline_user_args().has("--write"):
		a.wallet.set_setting("sfx", 0.45)
		a.wallet.set_setting("card_skin", "flower_friends")
		a.apply_settings()
		print("PROCESS_RESTART_WRITE ", CardSkinService.current)
	else:
		assert(a.wallet.get_setting("card_skin") == "flower_friends")
		assert(CardSkinService.current == "flower_friends")
		assert(is_equal_approx(a.wallet.get_setting("sfx"), 0.45))
		print("PROCESS_RESTART_READ PASS flower_friends sfx=0.45")
	a.queue_free()
	await process_frame
	quit()
