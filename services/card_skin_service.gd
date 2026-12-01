class_name CardSkinService
extends RefCounted
## One shared, immutable texture cache. A skin is activated only after its entire deck loads.
const SKINS := {"original": "기본 화투", "flower_play": "동글 꽃놀이", "hanji": "한지 채색", "flower_friends": "꽃패 친구들"}
const ROOT := "res://assets/cards/skins/"
static var current := "original"
static var _cache: Dictionary = {}

static func normalize(value: Variant) -> String:
	return str(value) if value is String and SKINS.has(value) else "original"

static func path_for(key: String, filename: String) -> String:
	key = normalize(key)
	return "res://assets/cards/" + filename if key == "original" else ROOT + key + "/" + filename

static func available(key: String) -> bool:
	if not SKINS.has(key):
		return false
	for i in range(1, 52):
		if not ResourceLoader.exists(path_for(key, "%02d.webp" % i)):
			return false
	return ResourceLoader.exists(path_for(key, "back.webp"))

static func texture(key: String, filename: String) -> Texture2D:
	var path := path_for(key, filename)
	if not _cache.has(path) and ResourceLoader.exists(path):
		_cache[path] = load(path)
	return _cache.get(path) as Texture2D

static func _prepare(key: String) -> bool:
	if not available(key):
		return false
	for i in range(1, 52):
		if texture(key, "%02d.webp" % i) == null:
			return false
	return texture(key, "back.webp") != null

static func activate(value: Variant) -> String:
	var key := normalize(value)
	# Publish only after every face, bonus, dummy and back has decoded successfully.
	if not _prepare(key):
		key = "original"
		_prepare(key)
	current = key
	return key

static func refresh_tree(node: Node) -> void:
	if node.has_meta("skin_card_view") and node.card != null:
		node.set_face_up(node.face_up)
	elif node.has_meta("skin_card_filename") and node is Button:
		node.icon = texture(current, str(node.get_meta("skin_card_filename")))
	elif node.has_meta("skin_card_filename") and node is TextureRect:
		node.texture = texture(current, str(node.get_meta("skin_card_filename")))
	for child in node.get_children():
		refresh_tree(child)
