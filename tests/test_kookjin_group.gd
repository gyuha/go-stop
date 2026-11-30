extends "res://tests/test_case.gd"
## 국진(9월 열, 카드 32)을 쌍피로 쓰면 획득패 화면에서도 열이 아니라 피 묶음에 놓인다.

const B := preload("res://tests/support/deck_builder.gd")
const Z := GameEvent.Zone
const KOOKJIN := 32

var eng := RuleEngine.new()


func _make(s: GameState, seat: int = 0) -> Dictionary:
	var board := BoardView.new()
	board.speed = 0.0
	var pres := Presenter.new()
	pres.board = board
	pres.speed = 0.0
	pres.my_seat = seat
	board.build_from_state(s, seat)
	pres.prime(s)
	return {"board": board, "pres": pres}


func _free(p: Dictionary) -> void:
	p["pres"].free()
	p["board"].free()


## 카드가 놓인 묶음(0 광 · 1 열 · 2 띠 · 3 피). x 좌표로 가린다.
func _group_of(b: BoardView, id: int) -> int:
	var x: float = (b.targets[id] as Dictionary)["pos"].x
	var g := 0
	for i in 4:
		if x >= LayoutSpec.GROUP_X[i] - 0.5:
			g = i
	return g


func test_KOOKJIN_pee_choice_goes_to_pee_group_on_build() -> void:
	for seat in 2:
		var cap := [[], []]
		cap[seat] = [KOOKJIN, 2, 3]
		var s := B.make([[0], [8]], [], [], {"captured": cap})
		s.kookjin_choice[seat] = 1
		var p := _make(s)
		assert_eq(_group_of(p["board"], KOOKJIN), 3, "좌석 %d: 쌍피로 쓴 국진은 피 묶음" % seat)
		assert_eq(p["board"].badges["%d:3" % seat].text, "4", "피 묶음 장수에 국진이 쌍피(2)로 들어간다: 국진 2 + 피 1 + 피 1")
		assert_false(p["board"].badges.has("%d:1" % seat) and p["board"].badges["%d:1" % seat].visible, "열 묶음은 비어 있다")
		_free(p)


func test_KOOKJIN_yeol_choice_stays_in_yeol_group() -> void:
	var s := B.make([[0], [8]], [], [], {"captured": [[KOOKJIN, 2], []]})
	s.kookjin_choice[0] = 0
	var p := _make(s)
	assert_eq(_group_of(p["board"], KOOKJIN), 1, "열로 쓴 국진은 열 묶음")
	_free(p)
	var q := B.make([[0], [8]], [], [], {"captured": [[KOOKJIN, 2], []]})  # 아직 안 정함(-1)
	var p2 := _make(q)
	assert_eq(_group_of(p2["board"], KOOKJIN), 1, "고르기 전에는 열 묶음")
	_free(p2)


func test_KOOKJIN_event_moves_card_to_pee_group() -> void:
	var s := B.make([[0], [8]], [], [], {"captured": [[KOOKJIN, 2], []]})
	var p := _make(s)
	assert_eq(_group_of(p["board"], KOOKJIN), 1, "고르기 전")
	await p["pres"].play([GameEvent.special_event(0, GameEvent.Special.KOOKJIN, [], 1)])
	assert_eq(_group_of(p["board"], KOOKJIN), 3, "쌍피를 고르면 피 묶음으로 옮겨진다")
	assert_eq(p["board"].badges["0:3"].text, "3", "국진 쌍피 2 + 피 1")
	await p["pres"].play([GameEvent.special_event(1, GameEvent.Special.KOOKJIN, [], 0)])
	assert_eq(_group_of(p["board"], KOOKJIN), 3, "상대의 선택은 내 국진에 영향이 없다")
	_free(p)


func test_KOOKJIN_real_engine_choice_flow() -> void:
	for as_pee in [true, false]:
		# 바닥의 국진(32)을 9월 피(34)로 맞춰 먹고 국진 선택을 한다.
		var s := B.make([[34, 0], [8]], [32], [10, 11])
		var p := _make(s)
		var r := eng.apply(s, GameAction.play_card(0, 34))
		assert_true(r.ok(), r.error)
		await p["pres"].play(r.events)
		assert_eq(s.pending.kind, PendingDecision.Kind.CHOOSE_KOOKJIN, "국진을 먹으면 선택을 묻는다")
		assert_eq(_group_of(p["board"], KOOKJIN), 1, "고르기 전엔 열 묶음")
		var r2 := eng.apply(s, GameAction.choose_kookjin(0, as_pee))
		assert_true(r2.ok(), r2.error)
		await p["pres"].play(r2.events)
		assert_eq(_group_of(p["board"], KOOKJIN), 3 if as_pee else 1, "고른 대로 놓인다 (쌍피=%s)" % str(as_pee))
		assert_eq(Scoring.tally(s, 0)["pee_value"] >= 3 if as_pee else true, true, "점수 쪽도 쌍피로 센다")
		_free(p)
