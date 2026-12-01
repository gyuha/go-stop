extends "res://tests/test_case.gd"

func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

func _banner() -> BrushBanner:
	var b := BrushBanner.new()
	b.size = Vector2(500, 220)
	_tree().root.add_child(b)
	return b

func test_BANNER_staggers_letters_and_cancels_on_hide() -> void:
	var b := _banner()
	b.play("res://assets/banners/ssakss.webp", 1.0)
	assert_eq(b.glyphs.size(), 3)
	assert_eq(b.self_modulate.a, 0.0, "합쳐진 PNG는 숨기고 글자만 재생")
	await _tree().create_timer(0.07).timeout
	assert_true(b.glyphs[0].modulate.a > b.glyphs[2].modulate.a, "싹과 이가 시간차로 등장")
	b.hide()
	assert_eq(b.glyphs.size(), 0)
	assert_eq(b._tweens.size(), 0)
	b.queue_free()
	await _tree().process_frame

func test_BANNER_replace_reset_and_zero_speed() -> void:
	var b := _banner()
	b.play("res://assets/banners/first_bbuk_other.webp", 1.0)
	assert_eq(b.glyphs.size(), 2)
	assert_ne(b.modulate, Color.WHITE)
	b.play("res://assets/banners/bbuk.webp", 1.0)
	assert_eq(b.glyphs.size(), 1, "이전 글자는 제거")
	assert_eq(b.modulate, Color.WHITE)
	b.play("res://assets/banners/ssakss.webp", 0.0)
	assert_false(b.visible)
	assert_eq(b.glyphs.size(), 0)
	b.queue_free()
	await _tree().process_frame

func test_BANNER_manifest_preserves_alerts_and_covers_brush_assets() -> void:
	var manifest: Dictionary = BrushBanner.MANIFEST.data
	assert_eq(manifest.size(), 46)
	for filename in manifest:
		assert_false(filename.begins_with("bisang_"))
		var entry: Dictionary = manifest[filename]
		assert_eq(entry.regions.size(), str(entry.text).length())
		var texture: Texture2D = load("res://assets/banners/" + filename)
		for r in entry.regions:
			assert_true(Rect2(Vector2.ZERO, texture.get_size()).encloses(Rect2(r[0], r[1], r[2], r[3])))
