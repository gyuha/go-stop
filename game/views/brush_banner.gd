class_name BrushBanner
extends TextureRect
## 완성 PNG의 글자 영역을 각각 띄운다. 간격은 고정하고 글자만 튀어 오르게 한다.
const MANIFEST := preload("res://assets/banners/manifest.json")
var glyphs: Array[TextureRect] = []
var _tweens: Array[Tween] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visibility_changed.connect(_on_visibility_changed)


func play(path: String, speed: float) -> void:
	cancel()
	texture = load(path)
	modulate = Color(0.72, 0.8, 0.86) if path.ends_with("_other.webp") else Color.WHITE
	var entry: Dictionary = MANIFEST.data.get(path.get_file(), {})
	visible = speed > 0.0
	if not visible or entry.is_empty():
		return
	self_modulate.a = 0.0
	var factor := minf(size.x / texture.get_width(), size.y / texture.get_height())
	var origin := (size - texture.get_size() * factor) * 0.5
	var regions: Array = entry["regions"]
	for i in range(regions.size()):
		var r: Array = regions[i]
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(r[0], r[1], r[2], r[3])
		atlas.filter_clip = true
		var glyph := TextureRect.new()
		glyph.texture = atlas
		glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glyph.size = atlas.region.size * factor
		var resting := origin + atlas.region.position * factor
		glyph.position = resting + Vector2(0, 12)
		glyph.pivot_offset = Vector2(glyph.size.x * 0.5, glyph.size.y)
		glyph.scale = Vector2.ONE * 0.72
		glyph.modulate.a = 0.0
		add_child(glyph)
		glyphs.append(glyph)
		var delay := minf(i * 0.045, 0.18)
		var tween := create_tween()
		_tweens.append(tween)
		tween.tween_interval(delay * speed)
		tween.tween_property(glyph, "scale", Vector2.ONE * 1.10, 0.12 * speed).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(glyph, "position", resting - Vector2(0, 7), 0.12 * speed).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(glyph, "modulate:a", 1.0, 0.07 * speed)
		tween.tween_property(glyph, "scale", Vector2.ONE, 0.12 * speed).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.parallel().tween_property(glyph, "position", resting, 0.12 * speed)
		tween.tween_interval((0.66 - delay - 0.24) * speed)
		tween.tween_property(glyph, "modulate:a", 0.0, 0.20 * speed)


func cancel() -> void:
	for tween in _tweens:
		if tween.is_valid():
			tween.kill()
	_tweens.clear()
	for glyph in glyphs:
		remove_child(glyph)
		glyph.queue_free()
	glyphs.clear()
	self_modulate.a = 1.0


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		cancel()


func _exit_tree() -> void:
	cancel()
