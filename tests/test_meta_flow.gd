extends "res://tests/test_case.gd"
## App 을 통한 화면 흐름: 타이틀 → 로비 → 판 → 결과 정산 · 파산 충전 · 이어하기 · 중도 포기 · 설정.

const Driver := preload("res://tests/support/screen_driver.gd")

var _clock := [10000.0]


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _save(label: String) -> SaveService:
	var s := SaveService.new()
	s.root = "user://tests/meta_%s/" % label
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(s.root))
	for f in ["profile.json", "profile.json.bak", "profile.json.tmp", "match.json", "match.json.bak"]:
		s.delete(f)
	return s


func _app(save: SaveService) -> App:
	var a: App = load("res://meta/app.tscn").instantiate()
	a.autostart = false  # 실제 사용자 저장소로 부팅하지 않도록
	_tree().root.add_child(a)
	a.configure(save, func() -> float: return _clock[0])
	a.boot()
	return a


func _frames(n: int = 2) -> void:
	for i in n:
		await _tree().process_frame


func _drop(a: App) -> void:
	a.queue_free()
	await _frames(1)


func _popup_values(a: App) -> Array:
	return a.bankrupt_popup.values if a.bankrupt_popup != null else []


# ---------------------------------------------------------------- 타이틀·로비

func test_META_title_disclaimer_and_no_resume_button() -> void:
	var a := _app(_save("title"))
	assert_eq(a.current_name, "title")
	assert_false("resume_button" in a.current, "타이틀에는 이어하기 버튼이 없다")
	assert_false(a.has_resume(), "저장된 판이 없다")
	var texts := []
	for c in a.current.find_children("*", "Label", true, false):
		texts.append(c.text)
	assert_true(" ".join(texts).contains("현금 가치가 없습니다"), "실제 돈이 아니라는 고지")
	await _drop(a)


func test_META_title_start_goes_to_lobby_with_room_lock() -> void:
	var a := _app(_save("lobby"))
	a.current.start_button.pressed.emit()
	assert_eq(a.current_name, "lobby")
	var lobby = a.current
	assert_true(lobby.balance_label.text.contains("2,500"))
	for i in range(1, 3):
		assert_false(lobby.room_buttons["lv%d" % i].locked, "lv%d" % i)
	for i in range(3, 16):
		assert_true(lobby.room_buttons["lv%d" % i].locked, "lv%d 는 입장금 미달로 잠김" % i)
	assert_true(lobby.room_buttons["lv3"].stake_label.text.contains("입장"), "잠긴 카드는 입장금을 보여 준다")
	assert_null(a.bankrupt_popup, "잔액이 충분하면 파산 팝업 없음")
	await _drop(a)


func test_META_title_buttons_navigate() -> void:
	var a := _app(_save("nav"))
	a.current.stats_button.pressed.emit()
	assert_eq(a.current_name, "stats")
	a.current.back_button.pressed.emit()
	assert_eq(a.current_name, "title", "전적에서 돌아가면 처음(타이틀) 화면")
	await _drop(a)


# ---------------------------------------------------------------- 판 → 결과 → 정산

func test_META_npc_match_flows_to_result_and_settles() -> void:
	var save := _save("flow")
	var a := _app(save)
	a.test_seat_kinds = ["npc:2", "npc:2"]
	a.test_speed = 0.0
	a.go("lobby")
	a.current.select("lv1")
	a.current.start_button.pressed.emit()
	await _frames()
	assert_eq(a.current_name, "result", "판이 끝나면 결과 화면")
	assert_eq(a.wallet.profile["stats"]["games"], 1)
	assert_false(save.exists("match.json"), "끝난 판의 저장 파일은 지운다")
	assert_true(a.current.balance_label.text.ends_with("냥"), "정산 후 보유금을 보여 준다")
	assert_true(a.current.delta_label.text.ends_with("냥"), "실제 증감을 보여 준다")
	var s := a.state
	assert_true(s.finished)
	await _drop(a)


func test_META_result_again_restarts_only_while_money_remains() -> void:
	var a := _app(_save("again"))
	a.test_seat_kinds = ["npc:2", "npc:2"]
	a.test_speed = 0.0
	a.go("lobby")
	a.current.select("lv1")
	a.current.start_button.pressed.emit()
	await _frames()
	assert_eq(a.current_name, "result")
	a.wallet.profile["balance"] = 0  # 보유금이 모두 떨어졌다
	a.again()
	await _frames()
	assert_eq(a.current_name, "lobby", "보유금이 0 이면 다시하기가 로비로 간다")
	assert_not_null(a.bankrupt_popup, "그리고 파산 팝업")
	await _drop(a)


func test_META_result_again_continues_in_room_below_entry_fee() -> void:
	var a := _app(_save("again_below_entry"))
	a.test_seat_kinds = ["npc:2", "npc:2"]
	a.test_speed = 0.0
	a.go("lobby")
	a.current.select("lv3")
	a.wallet.profile["balance"] = int(Rooms.by_id("lv3")["money"])  # 들어올 만큼은 있다
	a.current.refresh()
	a.current.start_button.pressed.emit()
	await _frames()
	assert_eq(a.current_name, "result")
	for left in [Rooms.cheapest_entry() + 1, 500]:  # 입장금(4,500)보다 적다. 500 은 가장 싼 방 입장금(1,000)보다도 적다
		a.wallet.profile["balance"] = left
		a.again()
		await _frames()
		assert_eq(a.room["id"], "lv3", "같은 방에서 계속한다: 보유금 %d" % left)
		assert_eq(a.current_name, "result", "새 판이 끝나 결과 화면으로: 보유금 %d" % left)
	await _drop(a)


func test_META_next_dealer_is_remembered() -> void:
	var save := _save("dealer")
	var a := _app(save)
	a.test_seat_kinds = ["npc:2", "npc:2"]
	a.test_speed = 0.0
	a.go("lobby")
	a.current.select("lv1")
	a.current.start_button.pressed.emit()
	await _frames()
	var s := a.state
	var expected := a.engine.next_game_params(s)
	var again := WalletService.new(save)
	assert_eq(again.profile["dealer"], expected["dealer"])
	assert_eq(again.profile["nagari_streak"], expected["nagari_streak"])
	await _drop(a)


# ---------------------------------------------------------------- 파산 충전

func _bankrupt_app(label: String) -> App:
	var a := _app(_save(label))
	a.wallet.profile["balance"] = 500
	a.wallet.profile["ads"]["lucky"] = 1  # 행운 배율 추첨(×5·×10)이 기대 금액을 바꾸지 않게
	a.go("lobby")
	return a


func test_META_bankrupt_claim_refills_and_closes() -> void:
	var a := _bankrupt_app("b_earned")
	assert_not_null(a.bankrupt_popup)
	assert_true(_popup_values(a).has("claim"))
	assert_false(a.bankrupt_popup.buttons[_popup_values(a).find("claim")].disabled, "파산이면 충전 버튼 활성")
	assert_false(_popup_values(a).has("fallback_start"), "바로 충전할 수 있으면 대체 지원금은 숨김")
	a.bankrupt_popup.buttons[_popup_values(a).find("claim")].pressed.emit()
	await _frames()
	assert_eq(a.wallet.balance, 500 + 7500, "처음 충전이라 환영 ×3: 2,500 × 3 = 7,500")
	assert_null(a.bankrupt_popup, "충전되면 팝업이 닫힘")
	assert_true(a.current.balance_label.text.contains("8,000"), "로비 표시가 갱신됨")
	await _drop(a)


func test_META_bankrupt_close_returns_to_lobby() -> void:
	var a := _bankrupt_app("b_close")
	a.bankrupt_popup.buttons[_popup_values(a).find("close")].pressed.emit()
	await _frames()
	assert_null(a.bankrupt_popup)
	assert_eq(a.current_name, "lobby")
	assert_true(a.current.room_buttons["lv1"].locked, "여전히 파산이라 방은 잠김")
	assert_true(a.current.start_button.disabled, "잠긴 캐릭터는 시작할 수 없다")
	await _drop(a)


# ---------------------------------------------------------------- 이어하기

func test_META_resume_restores_the_exact_position() -> void:
	var save := _save("resume")
	var a := _app(save)
	a.test_speed = 0.0
	a.test_seed = 1234
	a.go("lobby")
	a.current.select("lv1")
	a.current.start_button.pressed.emit()
	await _frames()
	var screen: MatchScreen = a.current
	assert_true(screen.waiting_for_human(), "고정 시드 1234 는 사람이 둘 수 있는 판이어야 함")
	for n in 3:
		Driver._inject(screen, n, [])
		await _frames(1)
	assert_false(screen.finished, "3수 뒤에도 진행 중이어야 이어하기 대상이 됨")
	var fp := a.state.fingerprint()
	assert_true(save.exists("match.json"), "액션마다 저장됨")
	await _drop(a)  # 앱 종료
	var b := _app(save)
	assert_true(b.has_resume(), "저장된 판이 있으면 이어하기 가능")
	b.resume_match()  # 타이틀 버튼은 없앴지만 복원 기능 자체는 그대로 검증한다
	await _frames()
	assert_eq(b.current_name, "match")
	assert_eq(b.state.fingerprint(), fp, "종료 직전과 같은 위치")
	assert_true(b.current.waiting_for_human(), "내 차례를 다시 기다림")
	await _drop(b)


func test_META_pause_notification_saves_match() -> void:
	var save := _save("pause")
	var a := _app(save)
	a.test_speed = 0.0
	a.test_seed = 1234
	a.go("lobby")
	a.current.select("lv1")
	a.current.start_button.pressed.emit()
	await _frames()
	assert_eq(a.current_name, "match", "고정 시드는 진행 중인 판")
	save.delete("match.json")
	a._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_true(save.exists("match.json"), "백그라운드로 가면 저장")
	await _drop(a)


func test_META_resume_ignores_corrupt_or_finished_snapshot() -> void:
	var save := _save("corrupt_resume")
	var f := FileAccess.open(save.root + "match.json", FileAccess.WRITE)
	f.store_string("not a snapshot")
	f.close()
	var a := _app(save)
	assert_false(a.has_resume(), "손상된 저장은 이어하기 대상이 아님")
	await _drop(a)


func test_META_starting_a_match_remembers_the_opponent() -> void:
	var save := _save("lastroom")
	var a := _app(save)
	a.test_speed = 0.0
	a.test_seed = 1234
	a.go("lobby")
	assert_eq(a.wallet.profile["last_room"], "", "아직 플레이한 상대가 없다")
	a.current.select("lv2")
	a.current.start_button.pressed.emit()
	await _frames()
	assert_eq(a.wallet.profile["last_room"], "lv2", "판을 시작하면 그 상대를 기억한다")
	await _drop(a)
	var b := _app(save)
	assert_eq(b.wallet.profile["last_room"], "lv2", "앱을 다시 켜도 유지")
	await _drop(b)


# ---------------------------------------------------------------- 중도 포기

func test_META_forfeit_counts_as_loss() -> void:
	var save := _save("forfeit")
	var a := _app(save)
	a.test_speed = 0.0
	a.test_seed = 1234
	a.go("lobby")
	a.current.select("lv1")
	a.current.start_button.pressed.emit()
	await _frames()
	var screen: MatchScreen = a.current
	assert_eq(a.current_name, "match", "고정 시드는 진행 중인 판")
	screen.leave_button.pressed.emit()
	await _frames(1)
	assert_not_null(screen.active_popup, "확인 팝업")
	screen.press_popup(0)  # 계속하기
	await _frames(1)
	assert_eq(a.current_name, "match", "계속하기는 판을 유지")
	screen.leave_button.pressed.emit()
	await _frames(1)
	screen.press_popup(1)  # 나가기
	await _frames()
	assert_eq(a.current_name, "result")
	assert_eq(a.wallet.profile["stats"]["losses"], 1)
	assert_true(a.wallet.balance <= WalletService.FIRST_GRANT - 70, "최소 7점 × 점당 10 = 70냥 이상 차감")
	assert_false(save.exists("match.json"))
	await _drop(a)


# ---------------------------------------------------------------- 설정·전적·오디오

func test_META_settings_persist_and_apply() -> void:
	# 설정은 저장 서비스에 쓰면 곧바로 적용되고 다시 켜도 유지된다(화면은 게임 안 메뉴 팝업만 있다: test_MENUSET_*).
	var save := _save("settings")
	var a := _app(save)
	a.wallet.set_setting("bgm", 0.3)
	a.wallet.set_setting("speed", "fast")
	a.wallet.set_setting("tap_mode", "single")
	a.apply_settings()
	assert_eq(a.theme.default_font_size, 22, "글자 크기는 하나로 고정")
	assert_eq(a.audio.get_volume("BGM"), 0.3)
	await _drop(a)
	var b := _app(save)
	assert_eq(b.wallet.get_setting("speed"), "fast", "다시 켜도 유지")
	assert_eq(b.wallet.get_setting("bgm"), 0.3)
	assert_eq(b.audio.get_volume("BGM"), 0.3, "켜면서 저장된 소리 크기를 적용")
	await _drop(b)


func test_META_stats_screen_shows_recorded_games() -> void:
	var a := _app(_save("stats"))
	a.wallet.settle_result({"winner": 0, "points": 8, "go_count": 2}, [], 0, 10, "lv1")
	a.go("stats")
	assert_eq(a.current.games_label.text, "1판")
	assert_eq(a.current.best_go_label.text, "최고 2고")
	var rows: Array = a.current.rows_box.get_children().map(func(l: Label) -> String: return l.text)
	assert_true(str(rows).contains(str(Rooms.by_id("lv1")["name"])), "방 이름은 캐릭터 이름")
	await _drop(a)


func test_META_audio_service_volume_and_buses() -> void:
	var au := AudioService.new()
	au.set_volume("BGM", 1.7)
	assert_eq(au.get_volume("BGM"), 1.0, "범위를 벗어나면 잘라냄")
	au.set_volume("SFX", -1.0)
	assert_eq(au.get_volume("SFX"), 0.0)
	assert_true(AudioServer.get_bus_index("BGM") != -1)
	assert_true(AudioServer.get_bus_index("SFX") != -1)
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "0 이면 음소거")
	au.set_volume("SFX", 0.9)
	au.free()


func test_META_screens_get_services_injected() -> void:
	var a := _app(_save("inject"))
	for n in ["title", "lobby", "stats"]:
		a.go(n)
		assert_eq(a.current.app, a, "%s 에 app 이 주입됨" % n)
	await _drop(a)


func test_META_boot_respects_save_root_env() -> void:
	var dir := ProjectSettings.globalize_path("user://tests/env_root")
	OS.set_environment("MATGO_SAVE_ROOT", dir)
	var a: App = load("res://meta/app.tscn").instantiate()
	a.autostart = false
	_tree().root.add_child(a)
	a.boot()  # 서비스 없이 기본 구성으로 부팅
	OS.unset_environment("MATGO_SAVE_ROOT")
	assert_true(FileAccess.file_exists(dir.path_join("profile.json")), "환경 변수로 지정한 폴더에 프로필이 생김")
	assert_eq(a.current_name, "title")
	await _drop(a)
