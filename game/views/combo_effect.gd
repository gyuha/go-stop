class_name ComboEffect
extends Control
## 획득패 위의 짧은 글자별 붓 연출. 입력과 게임 상태는 건드리지 않는다.

const ASSET_DIR := "res://assets/combo_effect/"
const HEIGHT := 32.0
const PEAK := 1.16
const STAGGER := 0.045
const GROW := 0.12
const LAND := 0.10
const SETTLE := 0.08
const HOLD := 0.45
const FADE := 0.18
const DURATION := 2.0 * STAGGER + GROW + LAND + SETTLE + HOLD + FADE
const GAP := 2.5
const CLEARANCE := 4.0

var glyphs: Array[TextureRect] = []
var _tween: Tween
var _manifest: Dictionary = {}
var _textures: Dictionary = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 205
	visible = false
	for i in 3:
		var glyph := TextureRect.new()
		glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glyph.stretch_mode = TextureRect.STRETCH_SCALE
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(glyph)
		glyphs.append(glyph)


func _texture(letter: String) -> Texture2D:
	if _textures.has(letter):
		return _textures[letter]
	var file := "event_character_%s.webp" % letter
	if not ResourceLoader.exists(ASSET_DIR + file):
		return null
	if _manifest.is_empty():
		_manifest = JSON.parse_string(FileAccess.get_file_as_string(ASSET_DIR + "manifest.json"))
	var source := load(ASSET_DIR + file) as Texture2D
	var region := source.get_image().get_used_rect()
	var baseline := float(_manifest.get("visible_baseline_y", 928.0))
	var height := float(_manifest.get("reference_visible_height", 832.0))
	var optical_scale := 1.0
	for item in _manifest.get("glyphs", []):
		if item["file"] != file:
			continue
		var b: Array = item["alpha_bounds_xyxy"]
		region = Rect2i(int(b[0]), int(b[1]), int(b[2]) - int(b[0]), int(b[3]) - int(b[1]))
		optical_scale = float(item["optical_scale"])
		break
	if region.size.x <= 0 or region.size.y <= 0:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = source
	atlas.region = region
	atlas.filter_clip = true
	atlas.set_meta("baseline", baseline - region.position.y)
	atlas.set_meta("source_height", height / optical_scale)
	_textures[letter] = atlas
	return atlas


## anchor는 해당 조합 카드들의 중앙 x와 획득패 상단 y다.
func play_combo(key: String, anchor: Vector2, speed: float) -> bool:
	cancel()
	if speed <= 0.0 or not is_inside_tree() or not ComboCatalog.LETTERS.has(key):
		return false
	var letters: Array = ComboCatalog.LETTERS[key]
	var width := GAP * (letters.size() - 1)
	for i in letters.size():
		var glyph := glyphs[i]
		glyph.texture = _texture(letters[i])
		if glyph.texture == null:
			return false
		var scale := HEIGHT / float(glyph.texture.get_meta("source_height"))
		glyph.size = glyph.texture.get_size() * scale
		width += glyph.size.x
	var fit := minf(1.0, 116.0 / width)
	width *= fit
	# 가장 큰 프레임도 패·정보줄·화면 가장자리를 가리지 않는다.
	position = Vector2(clampf(anchor.x, width * PEAK * 0.5 + 4.0, LayoutSpec.CANVAS.x - width * PEAK * 0.5 - 4.0),
		anchor.y - HEIGHT * PEAK * 0.5 - CLEARANCE)
	var x := -width * 0.5
	visible = true
	_tween = create_tween().set_parallel(true)
	for i in glyphs.size():
		var glyph := glyphs[i]
		glyph.visible = i < letters.size()
		if not glyph.visible:
			continue
		glyph.size *= fit
		var source_scale := glyph.size.y / glyph.texture.get_height()
		var at := Vector2(x, HEIGHT * fit * 0.5 - float(glyph.texture.get_meta("baseline")) * source_scale)
		glyph.position = at + Vector2(0, 2)
		glyph.pivot_offset = glyph.size * 0.5
		glyph.scale = Vector2.ONE * 0.55
		glyph.modulate.a = 0.0
		var delay := i * STAGGER
		_tween.tween_property(glyph, "modulate:a", 1.0, 0.06 * speed).set_delay(delay * speed)
		_tween.tween_property(glyph, "scale", Vector2.ONE * PEAK, GROW * speed).set_delay(delay * speed).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_property(glyph, "scale", Vector2.ONE * 0.97, LAND * speed).from(Vector2.ONE * PEAK).set_delay((delay + GROW) * speed).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_tween.tween_property(glyph, "scale", Vector2.ONE, SETTLE * speed).from(Vector2.ONE * 0.97).set_delay((delay + GROW + LAND) * speed)
		_tween.tween_property(glyph, "position", at, (GROW + LAND) * speed).set_delay(delay * speed).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_property(glyph, "modulate:a", 0.0, FADE * speed).from(1.0).set_delay((DURATION - FADE) * speed)
		x += glyph.size.x + GAP * fit
	_tween.chain().tween_callback(cancel)
	return true


func cancel() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	visible = false


func _exit_tree() -> void:
	cancel()
