extends SceneTree
## Google Play 스토어 등록용 스크린샷 원본(세로 1080×1920) 8장을 output/store/raw/ 에 만든다.
## 실제 창을 띄워 그린다(헤드리스는 화면을 못 그린다). 화면이 있는 환경에서만 돈다.
##
## 재실행:
##   godot --path . --resolution 1080x1920 --position 0,0 -s res://tools/capture_store_shots.gd
##   (PROBE=1 을 앞에 붙이면 연출 장면의 시점별 후보 프레임을 output/store/raw/_probe/ 에도 저장한다)
##
## 장면은 모두 core 엔진이 고정 시드로 만든 실제 상태다. 시드·수는 tools 밖 탐색(시드 1~400 을
## 단순 자동 진행으로 훑어 조건에 맞는 곳을 찾음)에서 얻은 값을 아래 SCENE_* 상수에 적어 두었다.
## 판 위 장면은 그 수까지 자동 진행한 상태에서 사람 차례가 된 뒤, 실제 탭 입력으로 연출을 일으킨다.

const AutoPlay := preload("res://tests/support/auto_play.gd")
const OUT_DIR := "res://output/store/raw/"
const SIZE := Vector2i(1080, 1920)

## [시드, 자동 진행 수, 낼 카드 id]
const SCENE_MID := [12, 10]  # 평범한 중반: 사람 차례 직전까지(손패 5장, 바닥·획득패가 찬 상태)
const SCENE_COMBO := [8, 17, 41]  # 홍단 완성
const SCENE_SPECIAL := [267, 20, 47]  # 싹쓸이
const SCENE_GOSTOP := [2, 19]  # 7점에서 고/스톱 선택
const SCENE_RESULT_SEED := 1  # 사람이 이기는 판(끝까지 자동 진행)
const ROOM_ID := "lv5"

var _app: App
var _probe := false
var _dir := ""
var _opponent := "중수 NPC"


func _initialize() -> void:
	_probe = OS.get_environment("PROBE") == "1"
	_dir = ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(_dir)
	if _probe:
		DirAccess.make_dir_recursive_absolute(_dir + "_probe/")
	await _run()


func _run() -> void:
	var room := Rooms.by_id(ROOM_ID)
	_opponent = str(room.get("name", _opponent))
	await _boot_app()
	# 1. 타이틀
	await _wait(2.0)
	await _shot("01_title")
	# 2. 로비
	_app.go("lobby")
	await _wait(1.5)
	await _shot("02_lobby")
	# 8. 충전 팝업(로비의 ＋ 충전). 충전이 필요한 잔액으로 만든다.
	_app.wallet.profile["balance"] = 1200
	_app.current.call("refresh")
	_app.show_recharge()
	await _wait(1.5)
	await _shot("08_recharge")
	_app.recharge_popup.queue_free()
	_app.recharge_popup = null
	# 7. 결과 화면: 실제로 끝까지 진행한 판의 정산을 그대로 넘긴다.
	_app.wallet.profile["balance"] = 52300
	_app.room = room
	var fin := _play_to_end(SCENE_RESULT_SEED)
	_app._on_match_finished(fin.result, fin)
	await _wait(2.5)
	await _shot("07_result")
	_app.queue_free()
	await process_frame

	# 3~6. 대국 장면
	await _scene_mid()
	await _scene_combo()
	await _scene_special()
	await _scene_gostop()
	print("STORE-SHOTS done -> ", _dir)
	quit()


# ---------------------------------------------------------------- 메타 화면

func _boot_app() -> void:
	var save := SaveService.new()
	save.root = "user://store_shots/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	for f in ["profile.json", "profile.json.bak", "profile.json.tmp", "match.json", "match.json.bak"]:
		save.delete(f)
	_app = load("res://meta/app.tscn").instantiate()
	_app.autostart = false
	root.add_child(_app)
	_app.configure(save)
	_app.boot()


# ---------------------------------------------------------------- 대국 장면

## 시드 seed 로 n 번 자동 진행한 상태(사람 차례).
func _state_at(seed_value: int, n: int) -> GameState:
	var eng := RuleEngine.new()
	var s := eng.new_game(seed_value, 0)
	for i in n:
		eng.apply(s, AutoPlay.next_action(eng, s))
	return s


func _play_to_end(seed_value: int) -> GameState:
	var eng := RuleEngine.new()
	var s := eng.new_game(seed_value, 0)
	AutoPlay.run(eng, s)
	return s


func _screen(s: GameState) -> MatchScreen:
	var scr: MatchScreen = load("res://game/match_screen.tscn").instantiate()
	root.add_child(scr)
	scr.build_ui()
	scr.setup({
		"state": s, "seat_kinds": ["human", "npc:2"], "speed": 1.0, "room": Rooms.by_id(ROOM_ID),
		"game_no": 3, "my_balance": 52300, "names": ["나", _opponent],
	})
	return scr


func _scene_mid() -> void:
	var scr := _screen(_state_at(SCENE_MID[0], SCENE_MID[1]))
	await _wait(1.5)
	await _shot("03_play")
	scr.queue_free()
	await process_frame


## 사람이 카드를 내는 탭 두 번(고르기 → 내기).
func _play(scr: MatchScreen, card_id: int) -> void:
	scr.tap_card(card_id)
	await process_frame
	scr.tap_card(card_id)


func _scene_combo() -> void:
	var scr := _screen(_state_at(SCENE_COMBO[0], SCENE_COMBO[1]))
	await _wait(1.0)
	var hit := [false]
	scr.presenter.combo_announced.connect(func(_k: String, _s: int) -> void: hit[0] = true)
	await _play(scr, SCENE_COMBO[2])
	await _until(hit)
	await _frames_after("04_combo", [0.10, 0.16, 0.22, 0.30], 0.16)
	scr.queue_free()
	await process_frame


func _scene_special() -> void:
	var scr := _screen(_state_at(SCENE_SPECIAL[0], SCENE_SPECIAL[1]))
	await _wait(1.0)
	var hit := [false]
	scr.presenter.banner.connect(func(_t: String, _p: String) -> void: hit[0] = true)
	await _play(scr, SCENE_SPECIAL[2])
	await _until(hit)
	await _frames_after("05_special", [0.20, 0.30, 0.40], 0.30)
	scr.queue_free()
	await process_frame


func _scene_gostop() -> void:
	var scr := _screen(_state_at(SCENE_GOSTOP[0], SCENE_GOSTOP[1]))
	await _wait(1.5)
	await _shot("06_gostop")
	scr.queue_free()
	await process_frame


# ---------------------------------------------------------------- 캡처 도구

func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _until(flag: Array, timeout: float = 15.0) -> void:
	var t := 0.0
	while not flag[0] and t < timeout:
		await process_frame
		t += 0.016


func _grab() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img.get_size() != Vector2i(SIZE):
		push_error("캡처 크기 %s (기대 %s): 창이 요청한 해상도로 열리지 않았다" % [str(img.get_size()), str(SIZE)])
		img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	return img


func _shot(name: String) -> void:
	var img := await _grab()
	img.save_png(_dir + name + ".png")
	print("STORE-SHOT ", name)


## 신호를 받은 시점부터 offsets 초 뒤마다 프레임을 잡아 둔다. keep 초 뒤 프레임이 최종 파일이 된다.
func _frames_after(name: String, offsets: Array, keep: float) -> void:
	var t0 := Time.get_ticks_msec() / 1000.0
	var best: Image = null
	var best_d := 1e9
	for off in offsets:
		var rest: float = float(off) - (Time.get_ticks_msec() / 1000.0 - t0)
		if rest > 0.0:
			await _wait(rest)
		var img := await _grab()
		if _probe:
			img.save_png(_dir + "_probe/%s_%03d.png" % [name, int(float(off) * 1000.0)])
		var d := absf(float(off) - keep)
		if d < best_d:
			best_d = d
			best = img
	best.save_png(_dir + name + ".png")
	print("STORE-SHOT ", name)
