extends SceneTree
## UI 자산 검사. 사용: bash tests/gd.sh -s res://tests/asset_check.gd
## 출력: ASSETS used=N bad=0 undocumented=0 (files=M)

const Audit := preload("res://tests/support/asset_audit.gd")


func _initialize() -> void:
	var f := FileAccess.open("res://assets/SOURCES.md", FileAccess.READ)
	var sources := f.get_as_text() if f != null else ""
	var r := Audit.audit("res://assets/ui", ["res://game", "res://meta"], sources)
	for n in r["bad"]:
		print("ASSET-BAD %s (읽을 수 없거나 빈/단색 이미지)" % n)
	for n in r["undocumented"]:
		print("ASSET-UNDOCUMENTED %s (SOURCES.md 에 생성 기록이 없음)" % n)
	print("ASSETS used=%d bad=%d undocumented=%d (files=%d unused=%s)" % [
		r["used"], r["bad"].size(), r["undocumented"].size(), r["files"], str(r["unused"])])
	quit(0 if (r["bad"].is_empty() and r["undocumented"].is_empty() and r["files"] > 0) else 1)
