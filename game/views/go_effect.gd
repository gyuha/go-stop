class_name GoEffect
extends Control
## 확정된 고/스톱의 두 글자를 각각 확대·축소 안착시킨다. 게임 상태와 입력은 건드리지 않는다.

const ASSET_DIR := "res://assets/go_effect/"
const STOP_ASSET_DIR := "res://assets/stop_effect/"
const MAX_COUNT := 9
const STAGGER := 0.07
const GROW := 0.16
const LAND := 0.14
const SETTLE := 0.10
const HOLD := 0.80
const FADE := 0.24
const DURATION := STAGGER + GROW + LAND + SETTLE + HOLD + FADE
const CENTER := Vector2(360, 555)
const HEIGHT := 210.0
const MAX_WIDTH := 470.0
const GAP := 14.0

var number: TextureRect
var go: TextureRect
var _tween: Tween
var _textures: Dictionary = {}
var _manifests: Dictionary = {}


func _init() -> void:
	position = CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 210
	visible = false
	number = _glyph()
	go = _glyph()
	add_child(number)
	add_child(go)


func _glyph() -> TextureRect:
	var glyph := TextureRect.new()
	glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glyph.stretch_mode = TextureRect.STRETCH_SCALE
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return glyph


## 투명 여백은 런타임 atlas로 제외하고 잉크 범위·기준선을 보존한다. 원본 픽셀은 그대로 둔다.
func _texture(file: String, asset_dir: String = ASSET_DIR) -> Texture2D:
	var path := asset_dir + file + ".webp"
	if _textures.has(path):
		return _textures[path]
	if not ResourceLoader.exists(path):
		return null
	var source := load(path) as Texture2D
	var image := source.get_image()
	var region := image.get_used_rect()
	if not _manifests.has(asset_dir):
		_manifests[asset_dir] = JSON.parse_string(FileAccess.get_file_as_string(asset_dir + "manifest.json"))
	var manifest: Dictionary = _manifests[asset_dir]
	var visible_bounds := Rect2i(region)
	# manifest의 alpha bounds로 여백만 제외한다. 안착 기준선은 별도로 보존한다.
	for item in manifest.get("files", []):
		if item["file"] == file + ".webp":
			var b: Array = item["alpha_bounds_xyxy"]
			region = Rect2i(int(b[0]), int(b[1]), int(b[2]) - int(b[0]), int(b[3]) - int(b[1]))
			var v: Array = item.get("visible_bounds_xyxy", b)
			visible_bounds = Rect2i(int(v[0]), int(v[1]), int(v[2]) - int(v[0]), int(v[3]) - int(v[1]))
			break
	if region.size.x <= 0 or region.size.y <= 0:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = source
	atlas.region = region
	atlas.filter_clip = true
	atlas.set_meta("baseline", float(manifest["visible_baseline_y"]) - region.position.y)
	atlas.set_meta("source_height", float(manifest.get("visible_height", manifest.get("visible_height_target", 832.0))))
	atlas.set_meta("visible_bounds", Rect2(visible_bounds.position - region.position, visible_bounds.size))
	_textures[path] = atlas
	return atlas


## speed는 기존 프레젠터의 시간 배수(0=즉시)이다. 새 붓글씨 자산은 1~9고를 표시한다.
func play_count(count: int, speed: float) -> bool:
	if count < 1 or count > MAX_COUNT:
		cancel()
		return false
	return _play_pair("go_digit_%d" % count, "go_character", speed, ASSET_DIR)


func play_stop(speed: float) -> bool:
	return _play_pair("stop_character_seu", "stop_character_top", speed, STOP_ASSET_DIR)


func _play_pair(left_file: String, right_file: String, speed: float, asset_dir: String) -> bool:
	cancel()
	if speed <= 0.0 or not is_inside_tree():
		return false
	number.texture = _texture(left_file, asset_dir)
	go.texture = _texture(right_file, asset_dir)
	if number.texture == null or go.texture == null:
		return false
	var source_scale := HEIGHT / float(number.texture.get_meta("source_height"))
	var spacing: Dictionary = _manifests[asset_dir].get("optical_spacing", {})
	var glyph_scales: Dictionary = spacing.get("glyph_scales", {})
	var first_scale := source_scale * float(glyph_scales.get(left_file, 1.0))
	var second_scale := source_scale * float(glyph_scales.get(right_file, 1.0))
	var nw := first_scale * number.texture.get_width()
	var gw := second_scale * go.texture.get_width()
	var natural_gap := GAP
	var first_visible: Rect2 = number.texture.get_meta("visible_bounds")
	var second_visible: Rect2 = go.texture.get_meta("visible_bounds")
	if spacing.has("suggested_visible_gap_px"):
		# visible gap은 잉크 끝 사이 거리다. Atlas에 남은 알파 여백을 빼서 배치한다.
		var margins := (float(number.texture.get_width()) - first_visible.end.x) * first_scale + second_visible.position.x * second_scale
		natural_gap = float(spacing["suggested_visible_gap_px"]) * source_scale - margins
	var fit := minf(1.0, MAX_WIDTH / (nw + natural_gap + gw))
	var height := HEIGHT * fit
	var gap := natural_gap * fit
	number.size = number.texture.get_size() * first_scale * fit
	go.size = go.texture.get_size() * second_scale * fit
	var width := number.size.x + gap + go.size.x
	var left_x := -width * 0.5
	if not glyph_scales.is_empty():
		var ink_left := left_x + first_visible.position.x * first_scale * fit
		var ink_right := left_x + number.size.x + gap + second_visible.end.x * second_scale * fit
		left_x -= (ink_left + ink_right) * 0.5
	var left := Vector2(left_x, height * 0.5 - float(number.texture.get_meta("baseline")) * first_scale * fit)
	var right := Vector2(left.x + number.size.x + gap, height * 0.5 - float(go.texture.get_meta("baseline")) * second_scale * fit)
	visible = true
	_tween = create_tween().set_parallel(true)
	_animate(number, left, 0.0, speed)
	_animate(go, right, STAGGER, speed)
	_tween.chain().tween_callback(cancel)
	return true


func _animate(glyph: TextureRect, at: Vector2, delay: float, speed: float) -> void:
	glyph.pivot_offset = glyph.size * 0.5
	glyph.position = at + Vector2(0, -22)
	glyph.scale = Vector2.ONE * 0.28
	glyph.modulate.a = 0.0
	_tween.tween_property(glyph, "modulate:a", 1.0, 0.08 * speed).set_delay(delay * speed)
	_tween.tween_property(glyph, "scale", Vector2.ONE * 1.22, GROW * speed).set_delay(delay * speed).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(glyph, "scale", Vector2.ONE * 0.96, LAND * speed).set_delay((delay + GROW) * speed).from(Vector2.ONE * 1.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(glyph, "scale", Vector2.ONE, SETTLE * speed).set_delay((delay + GROW + LAND) * speed).from(Vector2.ONE * 0.96).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(glyph, "position", at, (GROW + LAND) * speed).set_delay(delay * speed).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# 두 글자는 같은 시각에 사라진다. 안착까지는 각자 70ms 시차를 갖는다.
	_tween.tween_property(glyph, "modulate:a", 0.0, FADE * speed).set_delay((DURATION - FADE) * speed).from(1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func cancel() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	visible = false
	for glyph in [number, go]:
		glyph.scale = Vector2.ONE
		glyph.modulate.a = 1.0


func _exit_tree() -> void:
	cancel()
