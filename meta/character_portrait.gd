class_name CharacterPortrait
extends Node2D
## Selection and result portraits skinned to four bones, with pose-specific pivots and motion.
## Coordinates use the 512px source art so card and detail views share the same rig.

const ART_SIZE := Vector2(512, 512)
const GRID := 20
const BLINK_SHADER := preload("res://game/shaders/portrait_blink.gdshader")
const BLINK_LAYOUT := preload("res://assets/avatars/results/blink.json")
const BLINK_DURATION := 0.20
# torso pivot, neck pivot, moving hand center, sway (degrees), cycle (seconds).
# Source-art coordinates: seated poses keep their lap still; standing poses keep their feet still.
const POSES := {
	"min_jun": [Vector2(250, 270), Vector2(315, 140), Vector2(275, 214), 1.3, 3.2],
	"lee_professor": [Vector2(260, 325), Vector2(250, 170), Vector2(295, 326), 0.7, 4.2],
	"na_rocker": [Vector2(262, 285), Vector2(228, 167), Vector2(202, 255), 1.6, 2.8],
	"oh_driver": [Vector2(280, 310), Vector2(286, 164), Vector2(137, 93), 1.1, 3.6],
	"sun_hee": [Vector2(270, 322), Vector2(293, 165), Vector2(157, 204), 0.9, 3.8],
	"bok_sun": [Vector2(244, 306), Vector2(232, 168), Vector2(122, 105), 1.7, 2.7],
	"jin_chef": [Vector2(272, 277), Vector2(244, 170), Vector2(164, 157), 1.0, 3.3],
	"kang_coach": [Vector2(246, 300), Vector2(265, 151), Vector2(177, 203), 1.2, 3.0],
	"park_boss": [Vector2(255, 282), Vector2(256, 133), Vector2(300, 149), 0.7, 4.0],
	"bae_gentleman": [Vector2(259, 278), Vector2(236, 143), Vector2(346, 164), 0.8, 4.3],
	"jang_detective": [Vector2(258, 328), Vector2(229, 180), Vector2(168, 196), 0.8, 3.9],
	"hong_player": [Vector2(256, 302), Vector2(257, 171), Vector2(359, 156), 1.1, 3.4],
	"yoon_madam": [Vector2(255, 267), Vector2(252, 120), Vector2(213, 137), 0.6, 4.5],
	"choi_master": [Vector2(258, 300), Vector2(244, 151), Vector2(289, 233), 0.6, 4.6],
	"wang_queen": [Vector2(264, 328), Vector2(250, 191), Vector2(156, 199), 0.9, 3.7],
}
# Result art has different poses. Hand centers are in the same 512px space;
# neck pivots come from the face bounds already calibrated for the result screen.
const RESULT_HANDS := {
	"min_jun": [Vector2(341, 136), Vector2(170, 104)],
	"lee_professor": [Vector2(170, 189), Vector2(162, 165)],
	"na_rocker": [Vector2(193, 191), Vector2(338, 161)],
	"oh_driver": [Vector2(344, 125), Vector2(136, 161)],
	"sun_hee": [Vector2(244, 183), Vector2(333, 171)],
	"bok_sun": [Vector2(193, 143), Vector2(164, 94)],
	"jin_chef": [Vector2(192, 151), Vector2(198, 159)],
	"kang_coach": [Vector2(199, 130), Vector2(184, 112)],
	"park_boss": [Vector2(208, 166), Vector2(274, 197)],
	"bae_gentleman": [Vector2(219, 138), Vector2(150, 134)],
	"jang_detective": [Vector2(156, 160), Vector2(146, 174)],
	"hong_player": [Vector2(324, 267), Vector2(120, 81)],
	"yoon_madam": [Vector2(261, 131), Vector2(347, 146)],
	"choi_master": [Vector2(191, 128), Vector2(349, 151)],
	"wang_queen": [Vector2(277, 233), Vector2(369, 140)],
}
static var _result_layout: Dictionary = {}
var pose_variant := ""
var character_id := "min_jun"
var pose: Array
var skeleton: Skeleton2D
var mesh: Polygon2D
var torso: Bone2D
var head: Bone2D
var hand: Bone2D
var playing := false
var elapsed := 0.0
var motion_strength := 1.0  # 화면별 움직임 크기. 재생 속도는 유지한다.
var host: TextureRect
var blink_enabled := false
var blink_amount := 0.0
var blink_material: ShaderMaterial
var _blink_rng := RandomNumberGenerator.new()
var _blink_wait := 0.0
var _blink_time := -1.0
var _has_open_eyes := false


static func attach(target: TextureRect, character: String) -> CharacterPortrait:
	var rig := CharacterPortrait.new()
	rig.host = target
	rig.character_id = character
	target.add_child(rig)
	return rig


func _ready() -> void:
	_blink_rng.randomize()
	name = "CharacterSkeletonPortrait"
	skeleton = Skeleton2D.new()
	skeleton.name = "Skeleton2D"
	add_child(skeleton)
	pose = _pose_for_character()
	var base := _bone(skeleton, "Root", Vector2.ZERO)
	torso = _bone(base, "Torso", pose[0])
	head = _bone(torso, "Head", pose[1] - pose[0])
	hand = _bone(torso, "Hand", pose[2] - pose[0])
	mesh = Polygon2D.new()
	mesh.name = "SkinnedPortrait"
	mesh.texture = host.texture
	add_child(mesh)
	mesh.skeleton = mesh.get_path_to(skeleton)
	host.resized.connect(_fit)
	set_character(character_id, pose_variant)
	_fit()
	var requested := playing
	playing = not requested
	set_playing(requested)


func set_character(character: String, variant: String = "") -> void:
	var changed := character_id != character or pose_variant != variant
	pose_variant = variant
	character_id = character
	if mesh == null or host.texture == null:
		return
	if not changed and mesh.texture == host.texture and mesh.get_bone_count() > 0:
		return
	pose = _pose_for_character()
	mesh.texture = host.texture
	torso.rest = Transform2D(0.0, pose[0])
	head.rest = Transform2D(0.0, pose[1] - pose[0])
	hand.rest = Transform2D(0.0, pose[2] - pose[0])
	elapsed = 0.0
	for bone in [torso, head, hand]:
		bone.apply_rest()
	_build_mesh()
	_configure_blink()


## Only result screens opt in; selection/title portraits keep their existing animation.
func set_blink_enabled(on: bool) -> void:
	blink_enabled = on
	if mesh != null:
		_configure_blink()


func _configure_blink() -> void:
	_reset_blink()
	if not blink_enabled:
		mesh.material = null
		return
	if blink_material == null:
		blink_material = ShaderMaterial.new()
		blink_material.shader = BLINK_SHADER
	mesh.material = blink_material
	blink_material.set_shader_parameter("portrait_source", mesh.texture)
	var variants: Dictionary = BLINK_LAYOUT.data["poses"].get(character_id, {})
	var eyes: Array = variants.get("intro" if pose_variant.is_empty() else pose_variant, [])
	var disabled: Array = BLINK_LAYOUT.data.get("disabled_poses", {}).get(character_id, [])
	if disabled.has("intro" if pose_variant.is_empty() else pose_variant):
		eyes = []
	_has_open_eyes = not eyes.is_empty()
	for i in 2:
		var side := "left" if i == 0 else "right"
		var bounds := Vector4.ZERO
		var angle := 0.0
		var skin := Color.WHITE
		if i < eyes.size():
			var e: Array = eyes[i]
			bounds = Vector4(e[0], e[1], e[2], e[3])
			angle = deg_to_rad(float(e[4]))
			var rgb: Array = e[5]
			skin = Color(rgb[0], rgb[1], rgb[2])
		blink_material.set_shader_parameter("eye_" + side, bounds)
		blink_material.set_shader_parameter("angle_" + side, angle)
		blink_material.set_shader_parameter("skin_" + side, skin)


func _reset_blink() -> void:
	blink_amount = 0.0
	_blink_time = -1.0
	_blink_wait = _blink_rng.randf_range(1.2, 2.8)
	if blink_material != null:
		blink_material.set_shader_parameter("blink", 0.0)


func _advance_blink(delta: float) -> void:
	if not blink_enabled or not _has_open_eyes:
		return
	if _blink_time < 0.0:
		_blink_wait -= delta
		if _blink_wait > 0.0:
			return
		_blink_time = 0.0
	else:
		_blink_time += delta
	if _blink_time >= BLINK_DURATION:
		_blink_time = -1.0
		_blink_wait = _blink_rng.randf_range(3.0, 5.2)
		blink_amount = 0.0
	else:
		# Close quickly, hold briefly, then reopen gently.
		blink_amount = smoothstep(0.0, 0.065, _blink_time) * (1.0 - smoothstep(0.095, BLINK_DURATION, _blink_time))
	blink_material.set_shader_parameter("blink", blink_amount)


func _pose_for_character() -> Array:
	var intro: Array = POSES[character_id]
	if pose_variant.is_empty():
		return intro
	if _result_layout.is_empty():
		_result_layout = JSON.parse_string(FileAccess.get_file_as_string("res://assets/avatars/results/display.json"))["poses"]
	var face: Array = _result_layout[character_id][pose_variant]["ui_face_rect"]
	var neck := Vector2(float(face[0]) + float(face[2]) * 0.5, float(face[1]) + float(face[3]))
	var opponent_won := pose_variant == "player_lose"
	var wrist: Vector2 = RESULT_HANDS[character_id][1 if opponent_won else 0]
	# A restrained sigh for a defeated opponent, a brighter idle for the winner.
	return [Vector2(neck.x, minf(neck.y + 105.0, 350.0)), neck, wrist,
		float(intro[3]) * (1.1 if opponent_won else 0.65),
		float(intro[4]) * (0.9 if opponent_won else 1.2)]


func _build_mesh() -> void:
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var faces: Array[PackedInt32Array] = []
	var weights: Array[PackedFloat32Array] = []
	for i in range(4):
		weights.append(PackedFloat32Array())
	for y in range(GRID + 1):
		for x in range(GRID + 1):
			var p := Vector2(x, y) * ART_SIZE / float(GRID)
			vertices.append(p)
			uvs.append(p * mesh.texture.get_size() / ART_SIZE)
			var upper := 1.0 - smoothstep(pose[0].y - 35.0, pose[0].y + 90.0, p.y)
			# Blend neck and hand regions smoothly into the torso.
			var h := 1.0 - smoothstep(pose[1].y - 35.0, pose[1].y + 35.0, p.y)
			var wrist := (1.0 - smoothstep(25.0, 75.0, p.distance_to(pose[2]))) * upper
			h *= upper - wrist
			weights[0].append(1.0 - upper)
			weights[1].append(upper - h - wrist)
			weights[2].append(h)
			weights[3].append(wrist)
			if x < GRID and y < GRID:
				var a := y * (GRID + 1) + x
				faces.append(PackedInt32Array([a, a + 1, a + GRID + 2]))
				faces.append(PackedInt32Array([a, a + GRID + 2, a + GRID + 1]))
	mesh.polygon = vertices
	mesh.uv = uvs
	mesh.polygons = faces
	mesh.clear_bones()
	var bones := [skeleton.get_child(0), torso, head, hand]
	for i in range(bones.size()):
		mesh.add_bone(skeleton.get_path_to(bones[i]), weights[i])


func _bone(parent: Node, bone_name: String, origin: Vector2) -> Bone2D:
	var bone := Bone2D.new()
	bone.name = bone_name
	bone.position = origin
	bone.rest = bone.transform
	bone.set_autocalculate_length_and_angle(false)
	bone.set_length(50.0)
	parent.add_child(bone)
	return bone


func _fit() -> void:
	var factor := minf(host.size.x / ART_SIZE.x, host.size.y / ART_SIZE.y)
	scale = Vector2.ONE * factor
	position = (host.size - ART_SIZE * factor) * 0.5


func set_playing(on: bool) -> void:
	if torso == null:
		playing = on
		return
	if playing == on and visible == on:
		return
	playing = on
	visible = on
	set_process(on)
	# Only hide the static image itself; its children still inherit lock opacity.
	host.self_modulate.a = 0.0 if on else 1.0
	_reset_blink()
	elapsed = 0.0
	for bone in [torso, head, hand]:
		bone.apply_rest()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	elapsed += delta
	_advance_blink(delta)
	var phase := elapsed * TAU / float(pose[4])
	var ease_in := smoothstep(0.0, 0.4, elapsed) * motion_strength
	torso.rotation = deg_to_rad(float(pose[3])) * sin(phase) * ease_in
	torso.position.y = torso.rest.origin.y - (float(pose[3]) * 2.0) * sin(phase) * ease_in
	head.rotation = deg_to_rad(float(pose[3]) * 1.4) * sin(phase + 0.45) * ease_in
	hand.rotation = deg_to_rad(float(pose[3]) * 1.8) * sin(phase * 2.0) * ease_in
