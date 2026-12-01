extends RefCounted
## 충전 그림의 표시 데이터만 만든다. 지갑/대사에 관여하지 않는다.
const CALIBRATION := "res://assets/recharge_dialog/resource_pack_v1/characters.json"
const POSES := "res://assets/avatars/results/display.json"
const PLACEMENTS := "res://assets/recharge_dialog/resource_pack_v2/portrait_placements.json"

static func resolve(data: Dictionary, result_root: String = "res://assets/avatars/results/") -> Dictionary:
	var room: Dictionary = data.get("room", Rooms.all()[0])
	var id := str(room.get("character", ""))
	var normal := "res://assets/avatars/%s.webp" % id
	var won := bool(data.get("opponent_won", false))
	if not ResourceLoader.exists(normal):
		room = Rooms.all()[0]
		id = str(room["character"])
		normal = "res://assets/avatars/%s.webp" % id
		won = false
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string(CALIBRATION))["characters"]
	var head := Rect2(0, 0, 512, 512)
	for record in records:
		if str(record["id"]) == id:
			var r: Array = record["head_bbox_xywh"]
			head = Rect2(r[0],r[1],r[2],r[3])
			break
	var path := normal
	var pose := "normal"
	var target_width := 410.0
	var result_path := "%s%s/player_lose.webp" % [result_root,id]
	if won and ResourceLoader.exists(result_path):
		var all_poses: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(POSES))["poses"]
		if all_poses.has(id) and all_poses[id].has("player_lose"):
			var r: Array = all_poses[id]["player_lose"]["source_face_rect"]
			head = Rect2(r[0],r[1],r[2],r[3])
			path = result_path
			pose = "player_lose"
			target_width = 300.0  # 결과 포즈 metadata는 머리카락이 아닌 얼굴 폭 기준
	var texture: Texture2D = load(path)
	var scale_value := target_width / maxf(head.size.x, 1.0)
	var position_value := Vector2(568.5,515)-head.get_center()*scale_value
	var fits: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PLACEMENTS))["placements"]
	var key := "%s/%s" % [id,pose]
	if fits.has(key):
		var fit: Dictionary = fits[key]
		scale_value = float(fit["scale"])
		position_value = Vector2(fit["position"][0],fit["position"][1])
	return {"character":id,"pose":pose,"texture":texture,"path":path,"head":head,
		"size":texture.get_size()*scale_value,"position":position_value}
