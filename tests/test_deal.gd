extends "res://tests/test_case.gd"
## 판 시작 분배 연출: 모든 카드가 더미에서 시작해 한 장씩 날아가 손패·바닥에 놓인다.

const Z := GameEvent.Zone

var eng := RuleEngine.new()


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## 분배 연출이 켜진(트윈은 멈춰 두고 step_anim 으로만 진행) 빈 보드.
func _rig(seat: int = 0) -> BoardView:
	var b := BoardView.new()
	b.speed = 1.0
	b.manual_step = true
	_tree().root.add_child(b)
	b.begin_deal(seat)
	await _tree().process_frame
	return b


func _done(b: BoardView) -> void:
	b.finish_animations()
	b.get_parent().remove_child(b)
	b.free()


func _total_time() -> float:
	return 27.0 * BoardView.DEAL_STAGGER + BoardView.DEAL_FLIGHT


func _ids(cards: Array) -> Array:
	var out: Array = cards.map(func(c: Card) -> int: return c.id)
	out.sort()
	return out


func _bonus_seed() -> int:
	for sd in range(1, 400):
		var s := eng.new_game(sd, 0)
		if not s.captured[0].is_empty():
			return sd
	return -1


func test_DEAL_starts_empty_with_full_deck() -> void:
	var b := await _rig()
	assert_eq(b.views.size(), 0, "분배 전엔 손패·바닥·획득패 카드가 없다")
	assert_eq(b.stock_count, 50, "더미는 50장")
	await _done(b)


func test_DEAL_all_cards_land_where_state_says() -> void:
	assert_true(_bonus_seed() > 0, "바닥에 보너스 패가 깔리는 시드가 있어야 그 경로를 시험한다")
	for sd in [5, 6, 7, 8, _bonus_seed()]:
		var s := eng.new_game(sd, 0)
		var b := await _rig()
		b.deal(s)  # 기다리지 않고 시작만(트윈은 수동 진행)
		b.step_anim(_total_time() + 0.01)
		for n in 8:  # 보너스 가져가기·채우기는 하나씩 이어진다
			b.step_anim(1.0)
		for seat in 2:
			assert_eq(b.zone_ids(Z.HAND, seat), _ids(s.hands[seat]), "시드 %d 좌석 %d 손패" % [sd, seat])
			assert_eq(b.zone_ids(Z.CAPTURED, seat), _ids(s.captured[seat]), "시드 %d 좌석 %d 획득패" % [sd, seat])
		assert_eq(b.zone_ids(Z.FLOOR), _ids(s.floor_cards), "시드 %d 바닥" % sd)
		for id in b.views:
			var v: CardView = b.views[id]
			var t: Dictionary = b.targets[id]
			assert_true(v.position.distance_to(t["pos"]) < 0.01, "카드 %d 제자리 %s vs %s" % [id, str(v.position), str(t["pos"])])
			assert_eq(v.blur_amount(), 0.0, "착지하면 선명")
		assert_eq(b.stock_count, s.stock.size(), "더미 장수")
		await _done(b)


func test_DEAL_order_packs_of_five_floor_four() -> void:
	var s := eng.new_game(5, 0)
	var b := await _rig()
	var order: Array = []
	b.card_dealt.connect(func(id: int) -> void: order.append(id))
	b.deal(s)
	b.step_anim(_total_time() + 0.01)
	assert_eq(order.size(), 28, "카드 28장을 나눠 준다")
	var other := 1 - s.dealer
	var expect: Array = []
	var hand_o: Array = s.hands[other].map(func(c: Card) -> int: return c.id)
	var hand_d: Array = s.hands[s.dealer].map(func(c: Card) -> int: return c.id)
	var floor_ids: Array = s.floor_cards.map(func(c: Card) -> int: return c.id)
	for r in 2:
		expect.append_array(hand_o.slice(r * 5, r * 5 + 5))
		expect.append_array(floor_ids.slice(r * 4, r * 4 + 4))
		expect.append_array(hand_d.slice(r * 5, r * 5 + 5))
	assert_eq(order, expect, "선이 아닌 쪽 5 → 바닥 4 → 선 5, 두 번")
	await _done(b)


func test_DEAL_cards_leave_deck_one_by_one_with_blur() -> void:
	var s := eng.new_game(5, 0)
	var b := await _rig()
	b.deal(s)
	var first_id: int = s.hands[1 - s.dealer][0].id
	var last_id: int = s.hands[s.dealer][9].id
	var first: CardView = b.views[first_id]
	var last: CardView = b.views[last_id]
	var deck := first.position
	b.step_anim(BoardView.DEAL_FLIGHT * 0.5)
	assert_true(first.position.distance_to(deck) > 20.0, "첫 카드는 이미 날아가는 중")
	assert_true(first.blur_amount() > 0.05, "날아가는 동안 번진다: %f" % first.blur_amount())
	assert_eq(first.face_up, false, "날아가는 동안엔 뒷면")
	assert_true(last.position.distance_to(deck) < 0.01, "마지막 카드는 아직 더미에 있다")
	assert_true(b.stock_count < 50 and b.stock_count > 22, "더미 장수가 줄어드는 중: %d" % b.stock_count)
	b.step_anim(_total_time())
	assert_eq(first.blur_amount(), 0.0)
	await _done(b)


func test_DEAL_my_cards_face_up_and_opponent_backs_after_landing() -> void:
	var s := eng.new_game(5, 0)
	var b := await _rig(0)
	b.deal(s)
	b.step_anim(_total_time() + 0.01)
	for c in s.hands[0]:
		var v: CardView = b.views[c.id]
		assert_true(v.face_up and v.visible, "내 패는 앞면으로 보인다")
	for c in s.hands[1]:
		var v: CardView = b.views[c.id]
		assert_true(v.visible and not v.face_up, "상대 손패는 뒷면으로 보인다")
	for c in s.floor_cards:
		assert_true(b.views[c.id].face_up, "바닥 패는 앞면")
	await _done(b)


func test_DEAL_skip_finishes_instantly() -> void:
	var s := eng.new_game(6, 0)
	var b := await _rig()
	b.deal(s)
	b.step_anim(0.2)
	b.speed = 0.0
	b.finish_animations()
	b.step_anim(5.0)
	for seat in 2:
		assert_eq(b.zone_ids(Z.HAND, seat), _ids(s.hands[seat]))
	assert_eq(b.zone_ids(Z.FLOOR), _ids(s.floor_cards))
	for id in b.views:
		assert_eq((b.views[id] as CardView).blur_amount(), 0.0)
	await _done(b)


func test_DEAL_speed_zero_is_instant() -> void:
	var s := eng.new_game(6, 0)
	var b := BoardView.new()
	b.speed = 0.0
	_tree().root.add_child(b)
	b.begin_deal(0)
	await b.deal(s)
	assert_eq(b.zone_ids(Z.HAND, 0), _ids(s.hands[0]))
	assert_eq(b.zone_ids(Z.FLOOR), _ids(s.floor_cards))
	assert_eq(b._tweens.size(), 0, "트윈 없이 곧바로")
	b.get_parent().remove_child(b)
	b.free()


func test_DEAL_screen_deals_before_first_turn() -> void:
	var scr: MatchScreen = load("res://game/match_screen.tscn").instantiate()
	_tree().root.add_child(scr)
	scr.build_ui()
	scr.board.manual_step = true
	scr.setup({"seed": 5, "dealer": 0, "seat_kinds": ["human", "npc:1"], "speed": 1.0})
	await _tree().process_frame
	assert_true(scr.dealing, "새 판은 분배 연출부터")
	assert_false(scr.waiting_for_human(), "분배 중엔 입력을 받지 않는다")
	assert_eq(scr.board.zone_ids(Z.HAND, 0).size(), 10, "카드를 만들어 날리는 중")
	scr.board.step_anim(_total_time() + 0.01)
	scr.board.step_anim(2.0)
	await _tree().process_frame
	assert_false(scr.dealing, "분배가 끝났다")
	assert_true(scr.waiting_for_human() or scr.state.turn_seat != 0, "분배 뒤 첫 턴으로 넘어간다")
	scr.queue_free()
	await _tree().process_frame


func test_DEAL_screen_tap_does_not_skip_dealing() -> void:
	# 탁자를 탭하면 연출을 건너뛰던 기능은 없앴다(터치할 일이 많은 아래쪽 화면에서 의도치 않게 눌려 상대의 고·스톱 연출이 사라졌다).
	var scr: MatchScreen = load("res://game/match_screen.tscn").instantiate()
	_tree().root.add_child(scr)
	scr.build_ui()
	scr.board.manual_step = true
	scr.setup({"seed": 5, "dealer": 0, "seat_kinds": ["human", "npc:1"], "speed": 1.0})
	await _tree().process_frame
	var ev := InputEventMouseButton.new()
	ev.pressed = true
	ev.button_index = MOUSE_BUTTON_LEFT
	for node in scr.get_children():
		if node is TextureRect:
			node.gui_input.emit(ev)  # 배경(가장 먼저 만든 TextureRect)을 포함해 어느 배경 노드에 탭이 가도
	await _tree().process_frame
	await _tree().process_frame
	assert_true(scr.dealing, "탭해도 분배는 계속된다")
	assert_eq(scr.board.speed, 1.0, "속도는 그대로")
	assert_false(scr.has_method("_on_background_input"), "탭으로 연출을 건너뛰는 처리는 없다")
	scr.queue_free()
	await _tree().process_frame


func test_DEAL_restored_or_instant_matches_start_in_place() -> void:
	var s := eng.new_game(5, 0)
	var scr: MatchScreen = load("res://game/match_screen.tscn").instantiate()
	_tree().root.add_child(scr)
	scr.setup({"state": s, "seat_kinds": ["human", "npc:1"], "speed": 1.0})  # 이어하기: 분배 연출 없음
	assert_false(scr.dealing, "복원한 판은 분배하지 않는다")
	assert_eq(scr.board.zone_ids(Z.HAND, 0).size(), 10, "곧바로 놓여 있다")
	scr.queue_free()
	var fast: MatchScreen = load("res://game/match_screen.tscn").instantiate()
	_tree().root.add_child(fast)
	fast.setup({"seed": 5, "dealer": 0, "seat_kinds": ["human", "npc:1"], "speed": 0.0})  # 즉시 모드
	assert_false(fast.dealing)
	assert_eq(fast.board.zone_ids(Z.HAND, 0).size(), 10)
	fast.queue_free()
	await _tree().process_frame
