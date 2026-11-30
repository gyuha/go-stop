extends "res://tests/test_case.gd"
## 자산 감사기가 가짜로 통과하지 않는지(음성 테스트)와 9-slice 설정 검증.

const Audit := preload("res://tests/support/asset_audit.gd")
const DIR := "user://tests/asset_audit/"


func _prep() -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var d := DirAccess.open(DIR)
	for f in d.get_files():
		d.remove(f)
	return DIR


func _noise(path: String, w: int = 64, h: int = 64) -> void:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			img.set_pixel(x, y, Color(float(x) / w, float(y) / h, float((x + y) % 7) / 7.0, 1.0))
	img.save_png(ProjectSettings.globalize_path(path))


func test_UI_asset_check_detects_blank() -> void:
	var dir := _prep()
	var blank := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	blank.fill(Color(0.2, 0.5, 0.5, 1.0))
	blank.save_png(ProjectSettings.globalize_path(dir + "blank.png"))
	var clear := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	clear.save_png(ProjectSettings.globalize_path(dir + "clear.png"))
	_noise(dir + "good.png")
	var r := Audit.audit(dir, [], "blank.png clear.png good.png")
	assert_eq(r["bad"], ["blank.png", "clear.png"], "단색·완전 투명 이미지는 불량")
	assert_eq(r["files"], 3)


func test_UI_asset_check_detects_undocumented() -> void:
	var dir := _prep()
	_noise(dir + "a.png")
	_noise(dir + "b.png")
	var r := Audit.audit(dir, [], "a.png 는 codex-image 로 생성")
	assert_eq(r["undocumented"], ["b.png"], "SOURCES.md 에 없는 파일")
	assert_eq(r["bad"], [])


func test_UI_asset_check_counts_used_by_code() -> void:
	var dir := _prep()
	_noise(dir + "used.png")
	_noise(dir + "orphan.png")
	var code_dir := "user://tests/asset_audit_code/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(code_dir))
	var f := FileAccess.open(code_dir + "x.gd", FileAccess.WRITE)
	f.store_string('var t = load("res://assets/ui/used.png")\n')
	f.close()
	var r := Audit.audit(dir, [code_dir], "used.png orphan.png")
	assert_eq(r["used"], 1)
	assert_eq(r["unused"], ["orphan.png"])
	DirAccess.remove_absolute(code_dir + "x.gd")
	DirAccess.remove_absolute(code_dir)


func test_UI_asset_check_rejects_tiny_and_huge() -> void:
	var dir := _prep()
	_noise(dir + "tiny.png", 8, 8)
	var r := Audit.audit(dir, [], "tiny.png")
	assert_eq(r["bad"], ["tiny.png"])


func test_UI_asset_nine_slice_margins() -> void:
	var f := FileAccess.open("res://data/ui_slices.json", FileAccess.READ)
	assert_not_null(f, "data/ui_slices.json 이 있어야 함")
	if f == null:
		return
	var slices: Dictionary = JSON.parse_string(f.get_as_text())
	assert_true(slices.size() >= 2, "초록·빨강 버튼의 9-slice 경계가 있어야 함")
	for name in slices:
		var m: Dictionary = slices[name]
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/ui/" + name))
		assert_false(img.is_empty(), name)
		for k in ["l", "t", "r", "b"]:
			assert_true(int(m[k]) >= 4, "%s 의 %s 경계가 너무 작음" % [name, k])
		assert_true(int(m["l"]) + int(m["r"]) <= img.get_width() * 0.8, "%s: 가로 경계가 이미지를 거의 다 차지함" % name)
		assert_true(int(m["t"]) + int(m["b"]) <= img.get_height() * 0.8, "%s: 세로 경계가 이미지를 거의 다 차지함" % name)
		# 테마가 이 경계를 실제로 쓴다.
		var style := UiTheme.texture_style(name)
		assert_true(style is StyleBoxTexture, "%s 는 StyleBoxTexture 로 만들어져야 함" % name)
		assert_eq(int(style.texture_margin_left), int(m["l"]))
		assert_eq(int(style.texture_margin_bottom), int(m["b"]))


func test_UI_asset_check_counts_format_string_references() -> void:
	var dir := _prep()
	_noise(dir + "btn_green.png")
	_noise(dir + "btn_red.png")
	_noise(dir + "other.png")
	var code_dir := "user://tests/asset_audit_code2/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(code_dir))
	var f := FileAccess.open(code_dir + "x.gd", FileAccess.WRITE)
	f.store_string('var s = texture_style("btn_%s.png" % kind)\n')
	f.close()
	var r := Audit.audit(dir, [code_dir], "btn_green.png btn_red.png other.png")
	assert_eq(r["used"], 2, "형식 문자열이 가리키는 두 버튼은 사용 중")
	assert_eq(r["unused"], ["other.png"], "틀에 맞지 않는 파일은 미사용")
	DirAccess.remove_absolute(code_dir + "x.gd")
	DirAccess.remove_absolute(code_dir)
