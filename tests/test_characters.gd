extends "res://tests/test_case.gd"
## 캐릭터 15명(assets/avatars/characters.json)이 곧 방이다: 명단·판돈·AI 구간·그림 크기·옛 얼굴 제거.

const STAKES := [10, 20, 30, 50, 100, 150, 250, 400, 600, 1000, 1500, 2500, 4000, 6000, 10000]


func _characters() -> Array:
	var f := FileAccess.open("res://assets/avatars/characters.json", FileAccess.READ)
	return JSON.parse_string(f.get_as_text())["characters"]


func _source_files(dir_path: String, out: Array) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for f in dir.get_files():
		if f.ends_with(".gd") or f.ends_with(".json") or f.ends_with(".tscn"):
			out.append(dir_path.path_join(f))
	for d in dir.get_directories():
		_source_files(dir_path.path_join(d), out)


func test_CHAR_roster_matches_characters_json() -> void:
	var chars := _characters()
	var rooms := Rooms.all()
	assert_eq(chars.size(), 15)
	assert_eq(rooms.size(), 15, "캐릭터 수 = 방 수")
	var levels := {}
	for i in rooms.size():
		var r: Dictionary = rooms[i]
		var c: Dictionary = {}
		for x in chars:
			if x["id"] == r["character"]:
				c = x
		assert_false(c.is_empty(), "방 %s 의 캐릭터 %s 가 characters.json 에 있다" % [r["id"], r["character"]])
		assert_eq(r["name"], c["name"])
		assert_eq(int(r["level"]), int(c["level"]))
		assert_eq(r["grade"], c["archetype"])
		assert_eq(r["signature_line"], c["signature_line"])
		assert_true(FileAccess.file_exists("res://assets/avatars/" + str(c["image"])), "원본 %s" % c["image"])
		assert_true(FileAccess.file_exists(r["avatar"]) and FileAccess.file_exists(r["portrait"]), "줄인 그림 %s" % r["id"])
		levels[int(r["level"])] = true
	for lv in range(1, 16):
		assert_true(levels.has(lv), "레벨 %d 캐릭터가 있다" % lv)


func test_CHAR_no_old_avatars() -> void:
	for i in 12:
		assert_false(FileAccess.file_exists("res://assets/avatars/%02d.webp" % i), "옛 얼굴 %02d.webp 는 지웠다" % i)
	var re := RegEx.new()
	re.compile("avatars/[0-9]{2}\\.webp")
	var files: Array = []
	for d in ["res://game", "res://meta", "res://data", "res://services"]:
		_source_files(d, files)
	for p in files:
		var text := FileAccess.get_file_as_string(p)
		assert_null(re.search(text), "%s 가 옛 얼굴을 가리킨다" % p)


func test_CHAR_stakes_monotonic() -> void:
	var rooms := Rooms.all()
	var prev_point := 0
	var prev_money := 0
	var prev_gap := 0
	var prev_ratio := 0.0
	for i in rooms.size():
		var r: Dictionary = rooms[i]
		assert_eq(int(r["point"]), STAKES[i], "레벨 %d 점당" % (i + 1))
		assert_true(int(r["point"]) > prev_point and int(r["money"]) > prev_money, "레벨이 오르면 판돈도 엄격히 오른다")
		var gap := int(r["money"]) - prev_money
		var ratio := float(r["money"]) / float(r["point"])
		assert_true(ratio >= 100.0 and ratio >= prev_ratio, "입장금은 점당의 100배 이상이고 뒤로 갈수록 점당 대비 비율이 줄지 않는다")
		assert_true(i < 2 or gap > prev_gap, "다음 레벨까지 필요한 입장금 간격이 뒤로 갈수록 넓어진다 (레벨 %d)" % (i + 1))
		prev_point = int(r["point"])
		prev_money = int(r["money"])
		prev_gap = gap
		prev_ratio = ratio
	assert_eq(Rooms.cheapest_entry(), 1000, "파산 기준 유지")


func test_CHAR_ai_level_bands() -> void:
	var expect := {1: 1, 5: 1, 6: 2, 10: 2, 11: 3, 15: 3}
	for lv in expect:
		assert_eq(Rooms.ai_level(Rooms.by_id("lv%d" % lv)), expect[lv], "캐릭터 Lv.%d → AI L%d" % [lv, expect[lv]])
	for r in Rooms.all():
		var a := Rooms.ai_level(r)
		assert_true(a >= 1 and a <= 3, "구현된 AI(L1~L3) 안")


func test_CHAR_runtime_images_small() -> void:
	for r in Rooms.all():
		for key in ["avatar", "portrait"]:
			var img := Image.load_from_file(ProjectSettings.globalize_path(r[key]))
			assert_not_null(img, "%s 를 읽을 수 있다" % r[key])
			if img == null:
				continue
			assert_true(maxi(img.get_width(), img.get_height()) <= 640, "%s 크기 %s" % [r[key], str(img.get_size())])
			assert_true(img.detect_alpha() != Image.ALPHA_NONE, "%s 는 투명 배경" % r[key])
			var w := img.get_width() - 1
			var h := img.get_height() - 1
			for pt in [Vector2i(0, 0), Vector2i(w, 0), Vector2i(0, h), Vector2i(w, h)]:
				assert_eq(img.get_pixelv(pt).a, 0.0, "%s 모서리 투명" % r[key])
	# 코드는 1254 원본을 직접 읽지 않는다(모바일 메모리).
	var re := RegEx.new()
	re.compile("avatars/[a-z_]+\\.webp")
	var files: Array = []
	for d in ["res://game", "res://meta", "res://services"]:
		_source_files(d, files)
	for p in files:
		assert_null(re.search(FileAccess.get_file_as_string(p)), "%s 가 원본 그림 경로를 쓴다" % p)


func test_CHAR_unlock_at_first_grant() -> void:
	var ids: Array = Rooms.unlocked(WalletService.FIRST_GRANT).map(func(r: Dictionary) -> String: return r["id"])
	assert_eq(ids, ["lv1", "lv2"], "첫 지급으로는 Lv.1~2 까지만 도전할 수 있다")
	assert_eq(Rooms.unlocked(999).size(), 0)
	assert_eq(Rooms.unlocked(15_000_000).size(), 15)


func test_CHAR_rooms_ids_stable() -> void:
	for i in 15:
		assert_eq(Rooms.all()[i]["id"], "lv%d" % (i + 1), "방 id 는 lv1~lv15 (저장·통계 호환)")
		assert_eq(Rooms.by_id("lv%d" % (i + 1)), Rooms.all()[i])
	assert_eq(Rooms.by_id("nope"), {})


func test_CHAR_old_save_room_ids_resolve() -> void:
	# 옛 저장 파일의 방 id(lv1~lv7)는 새 표에서도 찾아진다(판돈 값은 새 표를 따른다).
	for i in range(1, 8):
		assert_false(Rooms.by_id("lv%d" % i).is_empty(), "lv%d" % i)


# ---------------------------------------------------------------- 승리·패배 대사

const LINE_MAX := 20  # 결과 화면 대사 자리(가로 500px·글씨 40px)에서 두 줄에 들어가는 길이
## 게임 머니는 현금 가치가 없다는 원칙(docs/06)에 맞춰 실제 돈·내기를 연상시키는 말은 쓰지 않는다.
const CASH_WORDS := ["돈", "냥", "내기", "판돈", "딴 ", "잃"]


func _line_chars() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://assets/avatars/characters.json"))["characters"]


func test_CHAR_win_lose_lines_exactly_ten_each() -> void:
	var chars := _line_chars()
	assert_eq(chars.size(), 15)
	for c in chars:
		for key in ["win_lines", "lose_lines"]:
			assert_true(c.has(key) and c[key] is Array, "%s 에 %s 배열이 있다" % [c["id"], key])
			assert_eq((c.get(key, []) as Array).size(), 10, "%s 의 %s 는 정확히 10개" % [c["id"], key])


func test_CHAR_win_lose_lines_are_short_trimmed_and_unquoted() -> void:
	for c in _line_chars():
		for key in ["win_lines", "lose_lines"]:
			for line in c.get(key, []):
				var t := str(line)
				assert_true(t != "", "%s %s 에 빈 대사" % [c["id"], key])
				assert_true(t.length() <= LINE_MAX, "%s %s 는 %d자 이하: '%s'(%d자)" % [c["id"], key, LINE_MAX, t, t.length()])
				assert_eq(t, t.strip_edges(), "%s %s 앞뒤 공백 없음: '%s'" % [c["id"], key, t])
				assert_false(t.contains("“") or t.contains("”") or t.contains("\""), "따옴표는 화면에서 붙인다: '%s'" % t)


func test_CHAR_win_lose_lines_are_unique_within_and_across_characters() -> void:
	var seen := {}
	for c in _line_chars():
		for key in ["win_lines", "lose_lines"]:
			for line in c.get(key, []):
				var t := str(line)
				assert_false(seen.has(t), "같은 문장이 겹친다: '%s' (%s %s / %s)" % [t, c["id"], key, str(seen.get(t, ""))])
				seen[t] = "%s %s" % [c["id"], key]


func test_CHAR_win_lose_lines_have_no_cash_words() -> void:
	for c in _line_chars():
		for key in ["win_lines", "lose_lines"]:
			for line in c.get(key, []):
				for w in CASH_WORDS:
					assert_false(str(line).contains(w), "'%s' 에 현금 연상 표현 '%s' (%s %s)" % [line, w, c["id"], key])


func test_CHAR_win_lose_lines_reach_the_room_table() -> void:
	var by_id := {}
	for c in _line_chars():
		by_id[c["id"]] = c
	for r in Rooms.all():
		var c: Dictionary = by_id[r["character"]]
		assert_eq(r["win_lines"], c["win_lines"], "%s 승리 대사가 방 사전에 실린다" % r["id"])
		assert_eq(r["lose_lines"], c["lose_lines"], "%s 패배 대사가 방 사전에 실린다" % r["id"])
