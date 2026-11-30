extends "res://tests/test_case.gd"
## 충전 v2(docs/06 6절): 현재 방 수준에 비례한 기본 보상 × 이벤트 배율(가장 큰 하나, 상한 ×10), 하루 5회, 행운 배율 유지.

const KST := 540  # 분 단위 시간대 오프셋(UTC+9)

var _clock := [1_000_000.0]


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _wallet(label: String, now: Array = []) -> WalletService:
	var save := SaveService.new()
	save.root = "user://tests/ad_%s/" % label
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	for f in ["profile.json", "profile.json.bak", "profile.json.tmp"]:
		save.delete(f)
	var t: Array = now if not now.is_empty() else _clock
	var w := WalletService.new(save, func() -> float: return t[0])
	w.tz_offset_minutes = KST
	w.rng.seed = 12345
	return w


# ---------------------------------------------------------------- S1 계산(순수)

func test_RECHARGE_base_reward_has_a_floor_and_scales_with_the_room() -> void:
	assert_eq(Recharge.base_reward(2500), 2500, "초반(점당이 작은 방)은 2,500냥 하한")
	assert_eq(Recharge.base_reward(80_000), 4600, "Lv.7(점당 250): 10 × 1.82 × 250 = 4,550 → 100냥 단위 반올림")
	assert_eq(Recharge.base_reward(600_000), 18_200, "Lv.10(점당 1,000)")
	assert_eq(Recharge.base_reward(15_000_000), 182_000, "Lv.15(점당 10,000)")


func test_RECHARGE_base_reward_follows_the_highest_unlocked_room() -> void:
	assert_eq(Recharge.base_reward(159_999), 4600, "Lv.8(160,000)은 아직 못 연다 → Lv.7 기준")
	assert_eq(Recharge.base_reward(160_000), 7300, "Lv.8 이 열리면 점당 400: 7,280 → 7,300")
	assert_eq(Recharge.base_reward(0), 2500, "보유금이 0 이어도 하한")


func test_RECHARGE_lucky_roll_boundaries_match_the_probability_table() -> void:
	# 0~99 를 70/18/8/3/1 로 나눈다: ×1 0~69, ×2 70~87, ×3 88~95, ×5 96~98, ×10 99
	for pair in [[0, 1], [69, 1], [70, 2], [87, 2], [88, 3], [95, 3], [96, 5], [98, 5], [99, 10]]:
		assert_eq(Recharge.lucky_for_roll(pair[0]), pair[1], "roll %d" % pair[0])


func test_RECHARGE_lucky_draw_frequencies_are_close_to_the_table() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var counts := {1: 0, 2: 0, 3: 0, 5: 0, 10: 0}
	var n := 20000
	for i in n:
		counts[Recharge.draw_lucky(rng)] += 1
	var expect := {1: 0.70, 2: 0.18, 3: 0.08, 5: 0.03, 10: 0.01}
	for m in expect:
		assert_true(absf(float(counts[m]) / n - float(expect[m])) < 0.012, "×%d 빈도 %.3f (기대 %.2f)" % [m, float(counts[m]) / n, expect[m]])


func test_RECHARGE_event_welcome_then_daily_first_then_lucky_in_order() -> void:
	# 처음이면 ×3(첫 충전 환영)
	var q := Recharge.quote(80_000, false, 0, 1, false)
	assert_eq([q["mult"], q["reason"], q["amount"]], [3, "welcome", 4600 * 3])
	# 환영을 받은 뒤 그날 첫 충전이면 ×2(오늘의 첫 충전)
	q = Recharge.quote(80_000, true, 0, 1, false)
	assert_eq([q["mult"], q["reason"], q["amount"]], [2, "daily_first", 4600 * 2])
	# 환영도 받았고 그날 첫 충전도 아니면 행운 배율만(×1 이면 기본)
	q = Recharge.quote(80_000, true, 1, 1, false)
	assert_eq([q["mult"], q["reason"], q["amount"]], [1, "base", 4600])
	q = Recharge.quote(80_000, true, 1, 5, false)
	assert_eq([q["mult"], q["reason"]], [5, "lucky"])


func test_RECHARGE_event_only_the_biggest_multiplier_applies_never_multiplied() -> void:
	var q := Recharge.quote(80_000, false, 0, 5, false)  # 환영 ×3 vs 행운 ×5 → ×5 하나만
	assert_eq([q["mult"], q["reason"]], [5, "lucky"], "곱하지 않고 가장 큰 하나(×15 가 아니다)")
	q = Recharge.quote(80_000, false, 0, 3, false)  # 같으면 앞선 이벤트(환영)가 이유
	assert_eq([q["mult"], q["reason"]], [3, "welcome"], "같은 배율이면 환영이 이유로 남는다")
	q = Recharge.quote(80_000, true, 0, 2, false)  # 오늘의 첫 ×2 와 행운 ×2 → 오늘의 첫 충전
	assert_eq([q["mult"], q["reason"]], [2, "daily_first"])


func test_RECHARGE_event_multiplier_never_exceeds_x10() -> void:
	for welcomed in [false, true]:
		for claims in [0, 1, 4]:
			for lucky in [1, 2, 3, 5, 10]:
				for bankrupt in [false, true]:
					var q := Recharge.quote(600_000, welcomed, claims, lucky, bankrupt)
					assert_true(q["mult"] >= 1 and q["mult"] <= 10, "배율 범위: %s" % str(q["mult"]))
					assert_eq(q["amount"], q["base"] * q["mult"], "금액 = 기본 × 배율")


func test_RECHARGE_event_bankrupt_relief_is_x2() -> void:
	var q := Recharge.quote(500, true, 1, 1, true)  # 환영·오늘의 첫 충전이 이미 지나갔어도 파산이면 ×2
	assert_eq([q["mult"], q["reason"], q["amount"]], [2, "relief", 5000], "파산 구제 ×2")
	q = Recharge.quote(500, true, 1, 1, false)
	assert_eq(q["mult"], 1, "파산이 아니면 구제가 없다")
	q = Recharge.quote(500, false, 0, 1, true)  # 환영 ×3 이 구제 ×2 보다 크다
	assert_eq([q["mult"], q["reason"]], [3, "welcome"])


func test_RECHARGE_day_key_changes_at_local_midnight() -> void:
	var before := 1_791_039_599.0  # 2026-10-03T14:59:59Z = 23:59:59 KST
	assert_eq(Recharge.day_key(before + 1.0, KST), Recharge.day_key(before, KST) + 1, "자정(현지)에 날짜가 바뀐다")
	assert_eq(Recharge.day_key(before, KST), Recharge.day_key(before - 3600.0, KST), "같은 날")


# ---------------------------------------------------------------- S2 지갑 상태·지급

func test_RECHARGE_wallet_quote_keeps_the_lucky_draw_until_claimed() -> void:
	var w := _wallet("lucky")
	w.profile["ads"]["welcomed"] = true  # 환영 ×3 이 가리지 않게
	w.profile["ads"]["claims_today"] = 1
	var q1 := w.recharge_quote()
	var q2 := w.recharge_quote()
	assert_eq(q1["lucky"], q2["lucky"], "닫았다 다시 열어도 같은 행운 배율")
	assert_eq(WalletService.new(w.save).profile["ads"]["lucky"], q1["lucky"], "저장되어 앱을 다시 켜도 유지")
	w.claim_recharge(q1)
	assert_eq(w.profile["ads"]["lucky"], 0, "보상을 받으면 지워진다(다음에 새로 추첨)")


func test_RECHARGE_wallet_claim_pays_the_shown_amount() -> void:
	var w := _wallet("earned")
	var q := w.recharge_quote()
	var before := w.balance
	assert_eq(w.profile["ads"]["claims_today"], 0)
	assert_true(w.claim_recharge(q))
	assert_eq(w.balance, before + int(q["amount"]), "받기 전에 보여 준 금액 그대로 지급")
	assert_eq(w.profile["ads"]["claims_today"], 1)
	assert_true(w.profile["ads"]["welcomed"], "환영을 받았다고 기록")


func test_RECHARGE_wallet_first_ever_claim_is_welcome_x3_then_the_rest_of_the_day_is_lucky_only() -> void:
	var w := _wallet("seq")
	var q := w.recharge_quote()
	assert_eq([q["mult"], q["reason"]], [3, "welcome"], "처음 보상은 환영 ×3")
	w.claim_recharge(q)
	q = w.recharge_quote()
	assert_true(q["reason"] != "welcome" and q["reason"] != "daily_first", "같은 날 두 번째는 환영도 오늘의 첫 충전도 아니다: %s" % q["reason"])


func test_RECHARGE_wallet_daily_limit_is_five_claims() -> void:
	var w := _wallet("limit")
	assert_eq(w.recharges_left(), 5)
	for i in 5:
		var q := w.recharge_quote()
		assert_true(w.claim_recharge(q), "%d번째" % (i + 1))
		assert_eq(w.recharges_left(), 4 - i)
	var before := w.balance
	var q6 := w.recharge_quote()
	assert_eq(q6["left"], 0, "견적도 남은 횟수 0")
	assert_false(w.claim_recharge(q6), "상한을 넘으면 거절")
	assert_eq(w.balance, before, "지급 없음")


func test_RECHARGE_wallet_daily_limit_is_lifted_while_under_the_cheapest_entry() -> void:
	# 보유금이 가장 싼 방 입장금(1,000냥) 미만이면 하루 5회 제한 없이 충전을 받는다. 게임을 못 하게 막는 것이 목적이 아니다.
	var w := _wallet("lifted")
	w.recharges_left()  # 날짜 기록
	w.profile["ads"]["claims_today"] = 5
	w.profile["balance"] = 500
	assert_eq(w.recharges_left(), 0, "횟수 자체는 다 썼다")
	assert_true(w.can_recharge(), "그래도 보유금이 적으면 충전할 수 있다")
	var q := w.recharge_quote(true)
	assert_true(bool(q.get("limit_lifted", false)), "견적이 제한이 풀렸음을 알린다")
	assert_true(int(q["left"]) >= 1)
	assert_true(w.bankrupt_options()["can_claim"], "파산 팝업의 충전 버튼이 켜진다")
	assert_false(w.bankrupt_options()["limit_reached"])
	assert_true(w.claim_recharge(q), "제한을 넘어도 받는다")
	assert_eq(w.balance, 500 + int(q["amount"]))
	assert_eq(w.profile["ads"]["claims_today"], 6, "횟수는 계속 센다")
	# 입장금 이상이 되면 다시 하루 제한이 적용된다.
	assert_true(w.balance >= Rooms.cheapest_entry())
	assert_false(w.can_recharge(), "보유금이 충분하면 5회 제한 그대로")
	assert_false(w.claim_recharge(w.recharge_quote()))


func test_RECHARGE_wallet_new_day_resets_the_count_and_brings_back_daily_first() -> void:
	var now := [1_791_000_000.0]
	var w := _wallet("newday", now)
	for i in 5:
		w.claim_recharge(w.recharge_quote())
	assert_eq(w.recharges_left(), 0)
	now[0] += 86400.0  # 다음 날
	assert_eq(w.recharges_left(), 5, "날짜가 바뀌면 횟수가 돌아온다")
	var q := w.recharge_quote()
	assert_eq([q["mult"], q["reason"]], [2, "daily_first"], "환영은 한 번뿐이고, 그날 첫 충전은 ×2")
	assert_true(w.profile["ads"]["welcomed"], "환영 기록은 날짜가 바뀌어도 유지")


func test_RECHARGE_wallet_old_profile_gets_ads_defaults() -> void:
	var save := SaveService.new()
	save.root = "user://tests/ad_old/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	var f := FileAccess.open(save.root + "profile.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": WalletService.VERSION, "balance": 4321, "fallback_ready_at": 0.0,
		"stats": {}, "settings": {}, "dealer": 0, "nagari_streak": 0, "last_room": ""}))
	f.close()
	var w := WalletService.new(save)
	assert_eq(w.balance, 4321, "옛 프로필의 잔액은 그대로")
	assert_eq(w.profile["ads"], {"day_key": -1, "claims_today": 0, "welcomed": false, "lucky": 0})
	assert_eq(w.recharges_left(), 5)


# ---------------------------------------------------------------- S3 충전 팝업·로비 버튼

func _popup(quote: Dictionary) -> PopupBase:
	var p: PopupBase = (load("res://meta/recharge_popup.tscn") as PackedScene).instantiate()
	_tree().root.add_child(p)
	p.open({"quote": quote})
	return p


func _app(label: String) -> App:
	var save := SaveService.new()
	save.root = "user://tests/ad_app_%s/" % label
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save.root))
	for f in ["profile.json", "profile.json.bak", "profile.json.tmp", "match.json", "match.json.bak"]:
		save.delete(f)
	var a: App = load("res://meta/app.tscn").instantiate()
	a.autostart = false
	_tree().root.add_child(a)
	a.configure(save, func() -> float: return _clock[0])
	a.boot()
	a.wallet.tz_offset_minutes = KST
	a.wallet.rng.seed = 99
	return a


func _frames(n: int = 2) -> void:
	for i in n:
		await _tree().process_frame


func _drop(a: App) -> void:
	a.queue_free()
	await _frames(1)


func test_RECHARGE_popup_shows_amount_badge_detail_count_and_odds() -> void:
	var p := _popup(Recharge.quote(80_000, false, 0, 1, false))
	assert_eq(p.amount_label.text, "+13,800냥", "받기 전에 최종 금액을 보여 준다")
	assert_true(p.badge_label.visible and p.badge_label.text.contains("×3") and p.badge_label.text.contains("첫 충전 환영"), "배율과 이유: %s" % p.badge_label.text)
	assert_true(p.detail_label.text.contains("4,600") and p.detail_label.text.contains("×3"), "기본 금액 × 배율: %s" % p.detail_label.text)
	assert_eq(p.count_label.text, "오늘 0 / 5회")
	for needle in ["×2 18%", "×3 8%", "×5 3%", "×10 1%"]:
		assert_true(p.odds_label.text.contains(needle), "행운 배율 확률 공개: %s" % needle)
	p.queue_free()
	await _frames(1)


func test_RECHARGE_popup_hides_badge_when_there_is_no_multiplier() -> void:
	var p := _popup(Recharge.quote(80_000, true, 1, 1, false))
	assert_eq(p.amount_label.text, "+4,600냥")
	assert_false(p.badge_label.visible, "×1 이면 배지가 없다")
	assert_eq(p.count_label.text, "오늘 1 / 5회")
	p.queue_free()
	await _frames(1)


func test_RECHARGE_popup_claim_button_states() -> void:
	var ok := _popup(Recharge.quote(80_000, false, 0, 1, false))
	assert_eq(ok.values, ["claim", "close"])
	assert_false(ok.buttons[0].disabled, "횟수가 남으면 활성")
	ok.queue_free()
	var used := _popup(Recharge.quote(80_000, true, 5, 1, false))
	assert_true(used.buttons[0].disabled and used.all_text().contains("모두 했어요"), "하루 횟수를 다 썼으면 비활성 + 이유")
	used.queue_free()
	await _frames(1)


func test_RECHARGE_lobby_button_sits_right_of_the_balance_and_opens_the_popup() -> void:
	var a := _app("lobby")
	a.go("lobby")
	await _frames()
	var lobby = a.current
	assert_not_null(lobby.recharge_button, "'＋ 충전' 버튼")
	assert_true(lobby.recharge_button.position.x >= lobby.balance_label.position.x + lobby.balance_label.size.x, "보유금 오른쪽 큰 버튼")
	assert_true(lobby.recharge_button.position.x + lobby.recharge_button.size.x <= 1080.0, "화면 안")
	assert_eq(lobby.recharge_label.text, "＋ 충전")
	lobby.recharge_button.pressed.emit()
	await _frames()
	assert_not_null(a.recharge_popup, "충전 팝업이 열린다")
	assert_eq(a.recharge_popup.amount_label.text, "+%s냥" % UI.money(int(a.wallet.recharge_quote()["amount"])), "팝업 금액 = 지갑 견적")
	await _drop(a)


## 기기 상단 중앙에는 펀치홀·노치가 있어 거기 놓인 글자는 가려진다. 보유금·충전 버튼은 그 영역 밖,
## 캐릭터 그리드와 설명 패널 사이의 한 줄에 둔다(설명 패널의 캐릭터 그림이 왼쪽을 쓰므로 오른쪽 절반).
func test_RECHARGE_lobby_balance_and_charge_avoid_the_top_center_camera_area() -> void:
	var a := _app("camera")
	a.go("lobby")
	await _frames()
	var lobby = a.current
	var camera_zone := Rect2(380, 0, 320, 150)  # 상단 중앙(디자인 좌표)
	for pair in [["보유금", lobby.balance_label], ["충전 버튼", lobby.recharge_button], ["배지", lobby.recharge_badge]]:
		var c: Control = pair[1]
		assert_false(Rect2(c.position, c.size).intersects(camera_zone), "%s 가 상단 중앙(펀치홀)에 걸친다: %s" % [pair[0], str(Rect2(c.position, c.size))])
	var grid_top: float = lobby.scroll.position.y
	assert_true(lobby.balance_label.position.y + lobby.balance_label.size.y < grid_top and lobby.recharge_button.position.y == lobby.balance_label.position.y, "툴바, 보유 카드, 그리드 순서")
	assert_true(lobby.balance_label.position.y + lobby.balance_label.size.y <= lobby.detail_panel.position.y and lobby.recharge_button.position.y + lobby.recharge_button.size.y <= lobby.detail_panel.position.y, "설명 패널 위")
	# 설명 패널 위로 걸친 캐릭터 그림(왼쪽)과 겹치지 않는다
	var portrait := Rect2(lobby.detail_portrait.position, lobby.detail_portrait.size)
	assert_false(Rect2(lobby.balance_label.position, lobby.balance_label.size).intersects(portrait), "캐릭터 그림과 겹치지 않는다")
	await _drop(a)


func test_RECHARGE_lobby_long_balance_still_fits_its_box() -> void:
	var a := _app("longbal")
	a.wallet.profile["balance"] = 15_000_000
	a.go("lobby")
	await _frames()
	var lobby = a.current
	var font_size: int = lobby.balance_label.get_theme_font_size("font_size")
	var font: Font = lobby.balance_label.get_theme_font("font")
	assert_true(font.get_string_size(lobby.balance_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= lobby.balance_label.size.x, "긴 금액도 칸 안에 들어간다(글자 크기 %d)" % font_size)
	await _drop(a)


func test_RECHARGE_lobby_flow_pays_the_shown_amount_and_closes() -> void:
	var a := _app("flow")
	a.go("lobby")
	await _frames()
	a.current.recharge_button.pressed.emit()
	await _frames()
	var shown: int = int(a.wallet.recharge_quote()["amount"])
	var before := a.wallet.balance
	a.recharge_popup.buttons[0].pressed.emit()  # 충전 받기
	await _frames(3)
	assert_eq(a.wallet.balance, before + shown, "받기 전에 본 금액 그대로 지급")
	assert_null(a.recharge_popup, "충전하면 팝업이 닫힌다")
	assert_true(a.current.balance_label.text.contains(UI.money(a.wallet.balance)), "로비 보유금 표시가 갱신된다")
	assert_eq(a.wallet.profile["ads"]["claims_today"], 1)
	await _drop(a)


func test_RECHARGE_lobby_button_is_disabled_after_the_daily_limit() -> void:
	var a := _app("limit")
	a.wallet.recharges_left()  # 날짜 기록
	a.wallet.profile["ads"]["claims_today"] = 5
	a.go("lobby")
	await _frames()
	assert_true(a.current.recharge_button.disabled, "오늘 5회를 다 썼으면 비활성")
	assert_eq(a.current.recharge_label.text, "오늘 완료")
	await _drop(a)


func test_RECHARGE_lobby_button_is_emphasized_when_the_selected_room_is_locked() -> void:
	var a := _app("emph")
	a.wallet.profile["balance"] = 2500
	a.go("lobby")
	await _frames()
	var lobby = a.current
	lobby.select("lv1")
	assert_false(lobby.recharge_emphasis, "입장 가능한 상대면 강조하지 않는다")
	lobby.select("lv9")
	assert_true(lobby.recharge_emphasis, "입장금이 모자라는 상대를 고르면 강조한다")
	await _drop(a)


func test_RECHARGE_lobby_badge_shows_the_event_multiplier() -> void:
	var a := _app("badge")
	a.go("lobby")
	await _frames()
	assert_true(a.current.recharge_badge.visible and a.current.recharge_badge.text == "×3", "처음이면 환영 ×3 배지")
	a.wallet.recharges_left()
	a.wallet.profile["ads"]["welcomed"] = true
	a.wallet.profile["ads"]["claims_today"] = 1
	a.wallet.profile["ads"]["lucky"] = 1
	a.current.refresh()
	assert_false(a.current.recharge_badge.visible, "이벤트가 없으면 배지가 없다")
	await _drop(a)


# ---------------------------------------------------------------- S4 파산 흐름

func _bankrupt_app(label: String) -> App:
	var a := _app(label)
	a.wallet.profile["balance"] = 500
	a.wallet.recharges_left()  # 오늘 날짜를 먼저 기록해 두어야 아래 횟수가 초기화되지 않는다
	a.wallet.profile["ads"]["welcomed"] = true  # 환영 ×3 이 가리지 않게
	a.wallet.profile["ads"]["claims_today"] = 1
	a.go("lobby")
	return a


func test_RECHARGE_bankrupt_popup_uses_the_same_quote_with_relief_x2() -> void:
	var a := _bankrupt_app("b_relief")
	await _frames()
	assert_not_null(a.bankrupt_popup)
	var claim_button: Button = a.bankrupt_popup.buttons[a.bankrupt_popup.values.find("claim")]
	assert_true(claim_button.text.contains("5,000"), "파산 구제 ×2: 2,500 × 2 = 5,000 — %s" % claim_button.text)
	assert_true(a.bankrupt_popup.all_text().contains("파산 구제"), "이유도 보여 준다")
	claim_button.pressed.emit()
	await _frames(3)
	assert_eq(a.wallet.balance, 500 + 5000)
	assert_eq(a.wallet.profile["ads"]["claims_today"], 2, "파산 충전도 하루 횟수에 들어간다")
	await _drop(a)


func test_RECHARGE_bankrupt_with_the_daily_limit_used_still_allows_the_claim() -> void:
	var a := _app("b_limit")
	a.wallet.profile["balance"] = 500
	a.wallet.recharges_left()
	a.wallet.profile["ads"]["claims_today"] = 5
	a.go("lobby")
	await _frames()
	var p = a.bankrupt_popup
	assert_not_null(p)
	assert_false(p.buttons[p.values.find("claim")].disabled, "횟수를 다 써도 파산 구간이면 충전 버튼이 켜져 있다")
	assert_false(p.all_text().contains("모두 썼어요"), "횟수를 다 썼다는 안내가 없다")
	assert_false(p.values.has("fallback_start"), "충전할 수 있으니 대체 지원금 경로는 숨는다")
	await _drop(a)


func test_RECHARGE_lobby_button_stays_enabled_after_the_limit_while_under_the_cheapest_entry() -> void:
	var a := _app("lobby_lifted")
	a.wallet.recharges_left()
	a.wallet.profile["ads"]["claims_today"] = 5
	a.wallet.profile["balance"] = 500
	a.go("lobby")
	await _frames()
	if a.bankrupt_popup != null:
		a.bankrupt_popup.chosen.emit("close")
		await _frames()
	assert_false(a.current.recharge_button.disabled, "파산 구간이면 5회를 다 써도 충전 버튼이 켜져 있다")
	assert_eq(a.current.recharge_label.text, "＋ 충전")
	await _drop(a)


func test_RECHARGE_popup_says_the_limit_is_lifted() -> void:
	var q := Recharge.quote(500, true, 5, 1, false)
	q["limit_lifted"] = true
	q["left"] = 1
	var p := _popup(q)
	assert_true(p.all_text().contains("제한 없이"), "횟수 제한이 풀렸음을 알린다: %s" % p.all_text())
	assert_false(p.buttons[p.values.find("claim")].disabled)
	p.free()
