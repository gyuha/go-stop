extends SceneTree
## Built-in imagegen painted the glyphs. This only slices, proportionally scales and packs their alpha.
const SOURCE := "res://assets/banners/source/"
var glyphs: Dictionary = {}

func _initialize() -> void:
	_atlas("atlas_a.png", "싹쓸이뻑첫자쪽따", 4)
	_atlas("atlas_b.png", "닥총통두폭탄상파", 4)
	_atlas("atlas_c.png", "산나박멍피!", 3)
	glyphs["싹"] = _trim(Image.load_from_file(SOURCE + "ssak.png"))
	glyphs["가"] = _trim(Image.load_from_file(SOURCE + "ga.png"))
	var existing := {"고":"go", "도":"do", "리":"ri", "초":"cho", "단":"dan", "청":"cheong", "홍":"hong", "삼":"sam", "비":"bi", "광":"gwang"}
	for letter in existing:
		glyphs[letter] = _trim(Image.load_from_file("res://assets/combo_effect/event_character_%s.png" % existing[letter]))
	for digit in ["3", "4", "5"]:
		glyphs[digit] = _trim(Image.load_from_file("res://assets/go_effect/go_digit_%s.png" % digit))
	var files: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOURCE + "files.json"))
	var manifest := {}
	for filename in files:
		if filename.begins_with("bisang_"):
			continue  # 패 아래 비상 글씨·아이콘은 기존 디자인 유지
		var word: String = files[filename]
		var images: Array[Image] = []
		var width := 32
		for letter in word:
			var im: Image = glyphs[letter].duplicate()
			im.resize(maxi(1, roundi(im.get_width() * 192.0 / im.get_height())), 192, Image.INTERPOLATE_LANCZOS)
			images.append(im)
			width += im.get_width() + 10
		var out := Image.create(width - 10, 224, false, Image.FORMAT_RGBA8)
		var x := 16
		var regions := []
		for im in images:
			out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, 16))
			regions.append([x, 16, im.get_width(), im.get_height()])
			x += im.get_width() + 10
		assert(out.save_png("res://assets/banners/" + filename) == OK)
		manifest[filename] = {"text": word, "regions": regions}
	FileAccess.open("res://assets/banners/manifest.json", FileAccess.WRITE).store_string(JSON.stringify(manifest, "\t") + "\n")
	print("BANNERS packed=", manifest.size(), " preserved=8")
	quit()

func _atlas(filename: String, letters: String, columns: int) -> void:
	var atlas := Image.load_from_file(SOURCE + filename)
	for i in range(letters.length()):
		var x0 := roundi(float(i % columns) * atlas.get_width() / columns)
		var x1 := roundi(float(i % columns + 1) * atlas.get_width() / columns)
		var y0 := roundi(float(i / columns) * atlas.get_height() / 2.0)
		var y1 := roundi(float(i / columns + 1) * atlas.get_height() / 2.0)
		glyphs[letters[i]] = _trim(atlas.get_region(Rect2i(x0, y0, x1 - x0, y1 - y0)))

func _trim(im: Image) -> Image:
	im.convert(Image.FORMAT_RGBA8)
	return im.get_region(im.get_used_rect())
