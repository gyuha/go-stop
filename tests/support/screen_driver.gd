extends RefCounted
## 실제 match_screen.tscn 을 인스턴스화해 한 판을 끝까지 두고, 보드 뷰와 엔진 상태가 같은지 검증한다.
## human=true 면 좌석 0 에 합성 입력(카드 탭 → 재탭 → 팝업 버튼)을 주입한다.

const Screen := preload("res://game/match_screen.tscn")
const Z := GameEvent.Zone


## 반환: {completed, errors:[String], state, popups:[이름...]}
static func run_match(tree: SceneTree, seed_value: int, dealer: int, human: bool, seat_kinds: Array = []) -> Dictionary:
	var errors: Array = []
	var popups: Array = []
	var screen: MatchScreen = Screen.instantiate()
	tree.root.add_child(screen)
	screen.build_ui()  # SceneTree 초기화 중에는 _ready 가 늦으므로 직접 만든다
	var done := {"v": false, "chosen": ""}
	screen.match_finished.connect(func(_r: Dictionary, _s: GameState) -> void: done["v"] = true)
	screen.result_chosen.connect(func(c: String) -> void: done["chosen"] = c)
	screen.match_controller.rejected.connect(func(e: String) -> void: errors.append("엔진이 입력을 거부: " + e))
	var kinds: Array = seat_kinds
	if kinds.is_empty():
		kinds = ["human", "npc:2"] if human else ["npc:2", "npc:3"]
	screen.setup({"seed": seed_value, "dealer": dealer, "speed": 0.0, "seat_kinds": kinds, "tap_mode": "double"})
	var frames := 0
	var injected := 0
	while not done["v"] and frames < 2000:
		if screen.waiting_for_human():
			_inject(screen, injected, popups)
			injected += 1
		await tree.process_frame
		frames += 1
	var completed: bool = done["v"]
	if not completed:
		errors.append("판이 끝나지 않음 (프레임 %d, 입력 %d)" % [frames, injected])
	else:
		errors.append_array(verify(screen))
		var rp := screen.active_popup
		if rp == null or not (rp is PopupBase) or rp.buttons.is_empty():
			errors.append("결과 팝업이 없음")
		else:
			screen.press_popup(rp.buttons.size() - 1)  # '로비로'
			if done["chosen"] != "lobby":
				errors.append("결과 팝업 선택이 전달되지 않음: '%s'" % done["chosen"])
	var final_state: GameState = screen.state
	screen.queue_free()
	await tree.process_frame
	return {"completed": completed, "errors": errors, "state": final_state, "popups": popups, "injected": injected}


static func _inject(screen: MatchScreen, n: int, popups: Array) -> void:
	var p := screen._pending
	match p.kind:
		PendingDecision.Kind.PLAY:
			var ids: Array = []
			for id in screen.board.zone_ids(Z.HAND, screen.my_seat):
				if not screen._actions_for(id).is_empty():
					ids.append(id)
			var id: int = ids[n % ids.size()]
			screen.tap_card(id)  # 선택(올라옴)
			screen.tap_card(id)  # 확인
			if screen.active_popup != null:
				popups.append("shake")
				screen.press_popup(screen.popup_buttons().size() - 1)  # 흔들기/폭탄 쪽
		PendingDecision.Kind.SELECT_FLOOR:
			popups.append("select_floor")
			screen.press_popup(n % screen.popup_buttons().size())
		PendingDecision.Kind.CHOOSE_KOOKJIN:
			popups.append("kookjin")
			screen.press_popup(n % 2)
		PendingDecision.Kind.GO_STOP:
			popups.append("go_stop")
			screen.press_popup(n % 2)


## 보드 뷰와 엔진 상태가 같은지. 어긋난 항목을 문자열로 돌려준다.
static func verify(screen: MatchScreen) -> Array:
	var errs: Array = []
	var s := screen.state
	var b := screen.board
	var total := 0
	for seat in 2:
		var hand: Array = s.hands[seat].map(func(c: Card) -> int: return c.id)
		hand.sort()
		if b.zone_ids(Z.HAND, seat) != hand:
			errs.append("좌석 %d 손패 뷰가 다름 %s / %s" % [seat, str(b.zone_ids(Z.HAND, seat)), str(hand)])
		var cap: Array = s.captured[seat].map(func(c: Card) -> int: return c.id)
		cap.sort()
		if b.zone_ids(Z.CAPTURED, seat) != cap:
			errs.append("좌석 %d 획득패 뷰가 다름" % seat)
		total += hand.size() + cap.size()
	var fl: Array = s.floor_cards.map(func(c: Card) -> int: return c.id)
	fl.sort()
	if b.zone_ids(Z.FLOOR) != fl:
		errs.append("바닥 뷰가 다름 %s / %s" % [str(b.zone_ids(Z.FLOOR)), str(fl)])
	total += fl.size()
	if b.stock_count != s.stock.size():
		errs.append("더미 장수 표시가 다름 %d / %d" % [b.stock_count, s.stock.size()])
	if b.views.size() != total:
		errs.append("카드 뷰 수 %d ≠ 상태의 카드 수 %d (남은 뷰 또는 누락)" % [b.views.size(), total])
	return errs
