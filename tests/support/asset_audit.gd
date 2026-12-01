extends RefCounted
## assets/ui 이미지 감사: 읽을 수 있는가, 빈/단색이 아닌가, 코드가 참조하는가, SOURCES.md 에 기록됐는가.


## dir_path 안의 PNG 를 검사한다. code_paths: 참조를 찾을 .gd/.tscn 폴더 목록.
## 반환: {files, used, bad:[이름], undocumented:[이름], unused:[이름]}
static func audit(dir_path: String, code_paths: Array, sources_text: String) -> Dictionary:
	var out := {"files": 0, "used": 0, "bad": [], "undocumented": [], "unused": []}
	var code := ""
	for cp in code_paths:
		code += _read_code(cp)
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	var names := Array(dir.get_files())
	names.sort()
	for n in names:
		if not (n.ends_with(".png") or n.ends_with(".webp")):
			continue
		out["files"] += 1
		var img := Image.load_from_file(ProjectSettings.globalize_path(dir_path.path_join(n)))
		if img == null or img.is_empty() or not _looks_real(img):
			out["bad"].append(n)
		if code.contains("assets/ui/" + n) or _matches_template(code, n):
			out["used"] += 1
		else:
			out["unused"].append(n)
		if not sources_text.contains(n):
			out["undocumented"].append(n)
	return out


## 코드에 "btn_%s.png" 같은 형식 문자열이 있고 파일 이름이 그 틀에 맞으면 참조로 본다.
static func _matches_template(code: String, file_name: String) -> bool:
	var finder := RegEx.new()
	finder.compile("\"([A-Za-z0-9_]*%s[A-Za-z0-9_]*\\.(?:png|webp))\"")
	for m in finder.search_all(code):
		var tmpl: String = m.get_string(1)
		var pattern := "^" + tmpl.replace(".", "\\.").replace("%s", "[A-Za-z0-9_]+") + "$"
		var rx := RegEx.new()
		if rx.compile(pattern) == OK and rx.search(file_name) != null:
			return true
	return false


static func _read_code(path: String) -> String:
	var text := ""
	var dir := DirAccess.open(path)
	if dir == null:
		return text
	for f in dir.get_files():
		if f.ends_with(".gd") or f.ends_with(".tscn"):
			var fa := FileAccess.open(path.path_join(f), FileAccess.READ)
			if fa != null:
				text += fa.get_as_text() + "\n"
	for d in dir.get_directories():
		text += _read_code(path.path_join(d))
	return text


## 크기가 합리적이고, 표본 픽셀의 서로 다른 색이 충분하며(단색·빈 이미지가 아님), 완전 투명이 아니다.
static func _looks_real(img: Image) -> bool:
	var w := img.get_width()
	var h := img.get_height()
	if w < 16 or h < 16 or w > 4096 or h > 4096:
		return false
	var colors := {}
	var visible := 0
	var samples := 0
	for yi in 32:
		for xi in 32:
			var c := img.get_pixel(mini(w - 1, xi * w / 32), mini(h - 1, yi * h / 32))
			samples += 1
			if c.a > 0.02:
				visible += 1
			colors["%d,%d,%d,%d" % [int(c.r * 31.0), int(c.g * 31.0), int(c.b * 31.0), int(c.a * 7.0)]] = true
	return visible > 0 and colors.size() >= 6
