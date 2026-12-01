extends "res://tests/test_case.gd"

func test_SKIN_catalog_and_invalid_value_recovery() -> void:
	assert_eq(CardSkinService.SKINS.size(), 4)
	for value in [null, 12, "deleted_skin", {}, ""]:
		assert_eq(CardSkinService.normalize(value), "original")
	assert_false(CardSkinService.available("missing"))
	assert_eq(CardSkinService.activate("missing"), "original")
	assert_not_null(CardSkinService.texture("original", "51.webp"))
	assert_not_null(CardSkinService.texture("original", "back.webp"))


func test_SKIN_setting_roundtrip_and_old_profile() -> void:
	var save := SaveService.new()
	save.root = "user://tests/skin_settings/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	save.delete("profile.json")
	var wallet := WalletService.new(save)
	wallet.set_setting("sfx", 0.35)
	wallet.set_setting("card_skin", "hanji")
	var again := WalletService.new(save)
	assert_eq(again.get_setting("card_skin"), "hanji")
	assert_eq(again.get_setting("sfx"), 0.35)
	again.profile["settings"]["card_skin"] = "broken"
	save.write_json("profile.json", again.profile)
	var repaired := WalletService.new(save)
	assert_eq(repaired.get_setting("card_skin"), "original")
	assert_eq(repaired.get_setting("sfx"), 0.35)
	repaired.profile["settings"].erase("card_skin")
	save.write_json("profile.json", repaired.profile)
	assert_eq(WalletService.new(save).get_setting("card_skin"), "original")


func test_SKIN_full_decks_cache_and_immediate_refresh() -> void:
	var card := Card.from_dict({"id": 0, "num": 1, "cardType": 0, "tag": 0, "image": 1})
	var root := Node.new()
	var face := CardView.new()
	var back := CardView.new()
	root.add_child(face)
	root.add_child(back)
	face.setup(card, true)
	back.setup(card, false)
	for key in CardSkinService.SKINS:
		var actual := CardSkinService.activate(key)
		# Incomplete assets must fall back for the entire deck, never individual cards.
		assert_eq(actual, key if CardSkinService.available(key) else "original")
		CardSkinService.refresh_tree(root)
		assert_eq(face.texture, CardSkinService.texture(actual, "01.webp"))
		assert_eq(back.texture, CardSkinService.texture(actual, "back.webp"))
		assert_eq(CardSkinService.texture(actual, "01.webp"), CardSkinService.texture(actual, "01.webp"))
		for i in range(1, 52):
			assert_not_null(CardSkinService.texture(actual, "%02d.webp" % i))
	root.free()
	CardSkinService.activate("original")


func test_SKIN_options_names_previews_and_selection() -> void:
	var popup = load("res://game/popups/menu_popup.tscn").instantiate()
	popup.open({"settings": WalletService.DEFAULT_SETTINGS.duplicate(), "options_only": true})
	assert_eq(popup.choice_buttons["card_skin"].size(), 4)
	assert_eq(popup.selected_value("card_skin"), "original")
	assert_eq(popup.buttons.size(), 1)
	assert_eq(popup.buttons[0].text, "닫기")
	for key in CardSkinService.SKINS:
		var index := CardSkinService.SKINS.keys().find(key)
		var button: Button = popup.choice_buttons["card_skin"][index]
		assert_true(button.text.contains(CardSkinService.SKINS[key]))
		assert_eq(button.disabled, not CardSkinService.available(key))
		if not button.disabled:
			button.pressed.emit()
			assert_eq(popup.selected_value("card_skin"), key)
	popup.free()


func test_SKIN_installed_decks_are_complete() -> void:
	for key in CardSkinService.SKINS:
		assert_true(CardSkinService.available(key), "%s: all 51 faces and back must be installed" % key)
		if not CardSkinService.available(key):
			continue
		assert_eq(CardSkinService.activate(key), key, "%s: every texture must decode" % key)
		for i in range(1, 52):
			assert_not_null(CardSkinService.texture(key, "%02d.webp" % i), "%s/%02d.webp" % [key, i])
		assert_not_null(CardSkinService.texture(key, "back.webp"), "%s/back.webp" % key)
	CardSkinService.activate("original")


func test_SKIN_removed_theme_recovers_without_losing_settings() -> void:
	assert_false(CardSkinService.SKINS.has("night"))
	assert_false(CardSkinService.available("night"))
	assert_eq(CardSkinService.activate("night"), "original")
	assert_eq(CardSkinService.path_for("night", "01.webp"), CardSkinService.path_for("original", "01.webp"))
	var save := SaveService.new()
	save.root = "user://tests/removed_skin/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	save.delete("profile.json")
	var wallet := WalletService.new(save)
	wallet.set_setting("sfx", 0.35)
	wallet.set_setting("bgm", 0.15)
	wallet.set_setting("vibration", false)
	for old_value in ["night", "03-night", "밤빛 그래픽", 3]:
		wallet.profile["settings"]["card_skin"] = old_value
		save.write_json("profile.json", wallet.profile)
		var repaired := WalletService.new(save)
		assert_eq(repaired.get_setting("card_skin"), "original")
		assert_eq(repaired.get_setting("sfx"), 0.35)
		assert_eq(repaired.get_setting("bgm"), 0.15)
		assert_eq(repaired.get_setting("vibration"), false)
		assert_eq(WalletService.new(save).get_setting("card_skin"), "original")
