extends "res://tests/test_case.gd"
## 타이틀 화면: assets/title_screen/menu_v2/layout.json 의 배치를 그대로 따르고, 이어하기 버튼은 없다.

const K := 1.0 / 1.5  # 1080 기준 → 720 캔버스


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _layout() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://assets/title_screen/menu_v2/layout.json"))["layers"]


func _layer(id: String) -> Dictionary:
	for l in _layout():
		if l["id"] == id:
			return l
	return {}


func _title() -> Control:
	var holder := Control.new()  # 720×1280 캔버스를 흉내 낸다(창 크기와 무관하게 결정적)
	holder.size = Vector2(720, 1280)
	_tree().root.add_child(holder)
	var t: Control = load("res://meta/title.tscn").instantiate()
	holder.add_child(t)
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.setup({})
	return t


func _drop(t: Control) -> void:
	t.get_parent().queue_free()
	await _tree().process_frame


func test_TITLE_buttons_start_stats_only_no_settings_no_resume() -> void:
	var t := _title()
	assert_not_null(t.start_button)
	assert_not_null(t.stats_button)
	assert_not_null(t.options_button)
	assert_false("settings_button" in t, "설정 버튼은 게임 안 [메뉴]로 옮겼다")
	assert_false("resume_button" in t, "이어하기 버튼 없음")
	for b in t.find_children("*", "Button", true, false):
		assert_ne((b as Button).text, "이어하기")
	var texts := []
	for l in t.find_children("*", "Label", true, false):
		texts.append(l.text)
	assert_false(" ".join(texts).contains("이어하기"), "화면 어디에도 이어하기 글자가 없다")
	assert_eq(t.find_children("*", "Button", true, false).size(), 3, "시작·전적·옵션 카드 디자인")
	await _drop(t)


func test_TITLE_labels_and_disclaimer() -> void:
	var t := _title()
	assert_eq(t.labels["start_label"].text, "시작")
	assert_eq(t.labels["stats_label"].text, "전적")
	assert_false(t.labels.has("settings_label"), "설정 글자 없음")
	assert_eq(t.labels["subtitle"].text, "혼자 즐기는 맞고")
	assert_true(t.labels["disclaimer"].text.contains("현금 가치가 없습니다"))
	await _drop(t)


func test_TITLE_layout_follows_layout_json() -> void:
	var t := _title()
	assert_true(is_equal_approx(t.stage.scale.x, 720.0 / 1080.0), "720×1280 캔버스에서 2/3 배")
	for id in ["start_button", "stats_button"]:
		var l := _layer(id)
		var b: Button = t.get(id)
		var r := b.get_global_rect()
		var want_x := float(l["x"])
		if id == "stats_button":
			want_x = (1080.0 - float(l["width"])) * 0.5  # 설정 버튼이 없어져 전적 버튼을 가운데로 옮겼다
		assert_true(absf(r.position.x - want_x * K) < 0.6 and absf(r.position.y - float(l["y"]) * K) < 0.6, "%s 위치 %s" % [id, str(r.position)])
		assert_true(absf(r.size.x - float(l["width"]) * K) < 0.6 and absf(r.size.y - float(l["height"]) * K) < 0.6, "%s 크기 %s" % [id, str(r.size)])
	var lg: Rect2 = t.logo.get_global_rect()
	var ll := _layer("title_logo")
	assert_true(absf(lg.position.y - float(ll["y"]) * K) < 0.6 and absf(lg.size.x - float(ll["width"]) * K) < 0.6, "로고 %s" % str(lg))
	await _drop(t)


func test_TITLE_characters_five_fit_above_buttons() -> void:
	var t := _title()
	assert_eq(t.characters.size(), 5, "캐릭터 5명")
	for c in t.characters:
		assert_false(c.get_parent().clip_contents, "원본 인물은 자르지 않는다")
	for visible_rect in t.character_visible_rects.values():
		assert_true(t.hero_rect.grow(0.01).encloses(visible_rect), "투명 여백 제외 몸 전체가 hero 안에 있다")
	var boundary: float = t.hero_rect.end.y * K
	assert_true(boundary <= t.start_button.get_global_rect().position.y, "몸 영역이 시작 버튼 위")
	var ids := ["park_boss", "bok_sun", "kang_coach", "choi_master", "wang_queen"]
	var z := []
	for id in ids:
		z.append(int(_layer(id)["z"]))
	assert_eq(z.max(), int(_layer("wang_queen")["z"]), "왕언니가 가장 앞")
	await _drop(t)


func test_TITLE_buttons_navigate() -> void:
	var save := SaveService.new()
	save.root = "user://tests/title_nav/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	save.delete("profile.json")
	var a: App = load("res://meta/app.tscn").instantiate()
	a.autostart = false
	_tree().root.add_child(a)
	a.configure(save)
	a.boot()
	a.current.start_button.pressed.emit()
	assert_eq(a.current_name, "lobby")
	a.go("title")
	a.current.stats_button.pressed.emit()
	assert_eq(a.current_name, "stats")
	a.queue_free()
	await _tree().process_frame


func test_TITLE_images_are_runtime_sized() -> void:
	for l in _layout():
		if l["type"] != "image" or l["id"] == "settings_button":  # 설정 버튼은 만들지 않는다(타이틀에서 제거)
			continue
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/title_screen/ui/%s.webp" % l["id"]))
		assert_not_null(img, "%s 줄인 그림" % l["id"])
		if img == null:
			continue
		var limit := 1700 if l["id"] == "background" else 1100  # 배경은 팩의 원본 크기(941×1672) 그대로
		assert_true(maxi(img.get_width(), img.get_height()) <= limit, "%s 크기 %s" % [l["id"], str(img.get_size())])
	# 코드는 원본(menu_v2 의 큰 그림)을 직접 읽지 않는다
	assert_false(FileAccess.get_file_as_string("res://meta/title.gd").contains("menu_v2/characters"), "원본 캐릭터 직접 참조 금지")


func test_TITLE_skeletons_animate_five_characters_and_follow_resize() -> void:
	var t := _title()
	assert_eq(t.character_animations.size(), 5)
	for id in t.character_animations:
		var rig: CharacterPortrait = t.character_animations[id]
		assert_true(rig.playing and rig.is_processing(), id + " 타이틀 진입 시 재생")
		assert_eq(rig.character_id, id)
		assert_eq(rig.skeleton.get_bone_count(), 4)
		assert_eq(rig.mesh.texture, rig.host.texture, "타이틀용 고해상도 그림 유지")
		assert_eq(rig.mesh.uv[-1], rig.host.texture.get_size())
		rig._process(0.8)
		assert_true(absf(rig.torso.rotation) > 0.005, id + " 실제 뼈 이동")
	t.hide()
	for rig: CharacterPortrait in t.character_animations.values():
		var elapsed := rig.elapsed
		rig._process(1.0)
		assert_eq(rig.elapsed, elapsed, "숨겨진 타이틀에서는 움직임 갱신 중지")
	t.show()
	t.get_parent().size = Vector2(960, 1280)
	await _tree().process_frame
	await _tree().process_frame
	t._fit()
	for rig: CharacterPortrait in t.character_animations.values():
		var factor := minf(rig.host.size.x / 512.0, rig.host.size.y / 512.0)
		assert_true(rig.scale.is_equal_approx(Vector2.ONE * factor), "리사이즈 시 그림에 맞춰 스켈레톤 확대")
		assert_true(rig.position.is_equal_approx((rig.host.size - Vector2(512, 512) * factor) * 0.5))
	var old_rigs: Array = t.character_animations.values()
	await _drop(t)
	for rig in old_rigs:
		assert_false(is_instance_valid(rig), "타이틀 종료 시 애니메이션 해제")
