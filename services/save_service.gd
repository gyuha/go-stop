class_name SaveService
extends RefCounted
## 파일 저장. 임시 파일에 쓴 뒤 이름을 바꿔 원자적으로 교체하고, 손상된 파일은 기본값으로 대체한다.
## docs/04-architecture.md 4·6절.

var root: String = "user://"
## 테스트용: true 면 임시 파일을 쓴 직후 교체 단계에서 실패한 것처럼 동작한다.
var simulate_rename_failure: bool = false


func _path(name: String) -> String:
	return root.path_join(name)


func exists(name: String) -> bool:
	return FileAccess.file_exists(_path(name)) or FileAccess.file_exists(_path(name) + ".bak")


## 텍스트를 원자적으로 쓴다. 성공하면 true.
func write_text(name: String, text: String) -> bool:
	var target := _path(name)
	var tmp := target + ".tmp"
	var bak := target + ".bak"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	if simulate_rename_failure:
		return false  # tmp 만 남고 원본은 그대로
	if FileAccess.file_exists(target):
		if DirAccess.rename_absolute(target, bak) != OK:
			DirAccess.remove_absolute(tmp)
			return false
	if DirAccess.rename_absolute(tmp, target) != OK:
		if FileAccess.file_exists(bak):
			DirAccess.rename_absolute(bak, target)  # 되돌림
		return false
	if FileAccess.file_exists(bak):
		DirAccess.remove_absolute(bak)
	return true


## 본 파일 → 없거나 비면 .bak 순서로 읽는다. 없으면 null.
func read_text(name: String) -> Variant:
	for p in [_path(name), _path(name) + ".bak"]:
		if FileAccess.file_exists(p):
			var f := FileAccess.open(p, FileAccess.READ)
			if f != null:
				var t := f.get_as_text()
				if t != "":
					return t
	return null


func write_json(name: String, data: Variant) -> bool:
	return write_text(name, JSON.stringify(data))


## JSON 딕셔너리를 읽는다. 없거나 손상됐으면 null.
func read_json(name: String) -> Variant:
	var t: Variant = read_text(name)
	if t == null:
		return null
	var json := JSON.new()
	if json.parse(t) != OK:
		return null
	return json.data


func delete(name: String) -> void:
	for p in [_path(name), _path(name) + ".bak", _path(name) + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
