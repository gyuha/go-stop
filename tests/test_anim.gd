extends "res://tests/test_case.gd"
## 카드 이동 연출: 들어올림 → 내리꽂음(모션 블러) → 착지 충격. 시간 대신 트윈을 직접 진행시켜 결정적으로 본다.

const Z := GameEvent.Zone

var eng := RuleEngine.new()


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## 애니메이션이 켜진 보드(트윈은 멈춰 두고 step_anim 으로만 진행).
func _rig(speed: float = 1.0) -> BoardView:
	var board := BoardView.new()
	board.speed = speed
	board.manual_step = true
	_tree().root.add_child(board)
	board.build_from_state(eng.new_game(5, 0), 0)
	await _tree().process_frame  # 첫 프레임이 지나야 트리 안(is_inside_tree)으로 인정된다
	return board


func _done(board: BoardView) -> void:
	board.finish_animations()
	board.get_parent().remove_child(board)
	board.free()


func _target(board: BoardView, id: int) -> Vector2:
	var t: Dictionary = board.targets[id]
	return t["pos"]


## 손패 한 장을 바닥으로 낸다(연출 시작까지만). 반환: [id, 시작 위치, 시작 배율, 도착 위치]
func _play_first(board: BoardView) -> Array:
	var id: int = board.zone_ids(Z.HAND, 0)[0]
	var v: CardView = board.views[id]
	var start := v.position
	var sc := v.scale
	board.move_card(id, Z.FLOOR, -1)
	return [id, start, sc, _target(board, id)]


func test_ANIM_windup_lift() -> void:
	var b := await _rig()
	var r := _play_first(b)
	var v: CardView = b.views[r[0]]
	b.step_anim(BoardView.WINDUP_SEC)
	assert_true(v.position.y < (r[1] as Vector2).y - BoardView.WINDUP_LIFT * 0.9, "들어올리면 시작보다 위: %s vs %s" % [v.position, r[1]])
	assert_true(v.scale.x > (r[2] as Vector2).x * 1.1, "들어올리면 커진다")
	assert_true(not is_equal_approx(v.rotation, 0.0), "살짝 기울어진다")
	assert_eq(v.blur_amount(), 0.0, "들어올리는 동안엔 번지지 않는다")
	_done(b)


func test_ANIM_blur_during_flight() -> void:
	var b := await _rig()
	var r := _play_first(b)
	var v: CardView = b.views[r[0]]
	b.step_anim(BoardView.WINDUP_SEC + BoardView.SLAM_SEC * 0.8)
	assert_true(v.blur_amount() > 0.05, "내리꽂는 중엔 번진다: %f" % v.blur_amount())
	assert_not_null(v.material, "블러 셰이더가 붙어 있다")
	assert_true(v.position.distance_to(r[3]) > 1.0, "아직 도착 전")
	_done(b)


func test_ANIM_blur_cleared_on_land() -> void:
	var b := await _rig()
	var r := _play_first(b)
	var v: CardView = b.views[r[0]]
	b.step_anim(BoardView.WINDUP_SEC + BoardView.SLAM_SEC + BoardView.IMPACT_SEC + 0.01)
	assert_eq(v.blur_amount(), 0.0, "착지하면 선명")
	assert_null(v.material, "셰이더 해제")
	assert_true(v.position.distance_to(r[3]) < 0.01, "제자리")
	_done(b)


func test_ANIM_blur_scales_with_distance() -> void:
	var b := await _rig()
	var ids: Array = b.zone_ids(Z.HAND, 0)
	var far: CardView = b.views[ids[0]]
	var near: CardView = b.views[ids[1]]
	var goal := Vector2(300.0, 500.0)
	far.position = goal + Vector2(0.0, 600.0)
	near.position = goal + Vector2(0.0, 80.0)
	b._fly(far, goal, Vector2.ONE, 0.0, 10, false)
	b._fly(near, goal, Vector2.ONE, 0.0, 10, false)
	b.step_anim(BoardView.SLAM_SEC * 0.95)
	assert_true(far.blur_amount() > near.blur_amount() * 1.5, "멀수록 세게 번진다: far=%f near=%f" % [far.blur_amount(), near.blur_amount()])
	_done(b)


func test_ANIM_slam_impact() -> void:
	var b := await _rig()
	var r := _play_first(b)
	var v: CardView = b.views[r[0]]
	var kids := b.get_child_count()
	b.step_anim(BoardView.WINDUP_SEC + BoardView.SLAM_SEC - 0.001)
	assert_eq(b.get_child_count(), kids, "착지 전엔 먼지 없음")
	b.step_anim(BoardView.IMPACT_SEC * 0.4 + 0.002)
	assert_eq(b.get_child_count(), kids + 1, "착지하면 먼지 효과가 생긴다")
	var sc: Vector2 = r[2]
	var t: Dictionary = b.targets[r[0]]
	var end_sc := Vector2(t["scale"], t["scale"])
	assert_true(v.scale.y < end_sc.y * 0.95 and v.scale.x > end_sc.x * 1.05, "충격으로 납작해진다: %s vs %s" % [v.scale, end_sc])
	assert_true(sc.x > 0.0)
	b.step_anim(0.05)
	assert_eq(b.position, Vector2.ZERO, "평범한 한 수에는 바닥이 흔들리지 않는다")
	assert_eq(b.shake_count, 0)
	_done(b)


func test_ANIM_shake_only_when_asked() -> void:
	var b := await _rig()
	var id: int = b.zone_ids(Z.HAND, 0)[0]
	b.move_card(id, Z.FLOOR, -1, BoardView.GO_SHAKE)  # 고 상태에서 치는 수
	b.step_anim(BoardView.WINDUP_SEC + BoardView.SLAM_SEC + 0.002)
	b.step_anim(0.02)
	assert_eq(b.shake_count, 1, "착지 순간 한 번 흔든다")
	assert_true(b.position != Vector2.ZERO, "보드가 흔들린다")
	b.step_anim(0.5)
	assert_eq(b.position, Vector2.ZERO, "흔들림이 끝나면 제자리")
	_done(b)


func test_ANIM_capture_sweep_has_blur_but_no_windup() -> void:
	var b := await _rig()
	var fid: int = b.zone_ids(Z.FLOOR)[0]
	var v: CardView = b.views[fid]
	var start := v.position
	b.move_card(fid, Z.CAPTURED, 0)
	b.step_anim(0.02)
	assert_true(v.position.y >= start.y - 1.0 or v.position.distance_to(_target(b, fid)) < start.distance_to(_target(b, fid)), "획득은 들어올리지 않고 곧장 쓸려 간다")
	b.step_anim(BoardView.SLAM_SEC * 0.8)
	assert_true(v.blur_amount() > 0.0, "쓸려 가는 동안 번진다")
	_done(b)


func test_ANIM_speed_zero_instant() -> void:
	var b := await _rig(0.0)
	var r := _play_first(b)
	var v: CardView = b.views[r[0]]
	assert_true(v.position.distance_to(r[3]) < 0.01, "즉시 제자리")
	assert_eq(v.blur_amount(), 0.0)
	assert_eq(b._tweens.size(), 0, "트윈을 만들지 않는다")
	assert_eq(b.position, Vector2.ZERO)
	_done(b)


func test_ANIM_skip_clears_blur() -> void:
	var b := await _rig()
	var r := _play_first(b)
	var v: CardView = b.views[r[0]]
	b.step_anim(BoardView.WINDUP_SEC + BoardView.SLAM_SEC * 0.8)
	assert_true(v.blur_amount() > 0.0, "전제: 번지는 중")
	b.finish_animations()
	assert_eq(v.blur_amount(), 0.0, "건너뛰면 블러 해제")
	assert_true(v.position.distance_to(r[3]) < 0.01, "최종 자리")
	for id in b.views:
		assert_true((b.views[id] as CardView).position.distance_to(_target(b, id)) < 0.01, "카드 %d 최종 자리" % id)
	_done(b)


func test_ANIM_final_layout_unchanged() -> void:
	var a := await _rig(0.0)
	var b := await _rig(1.0)
	var ids: Array = a.zone_ids(Z.HAND, 0)
	for i in 2:
		a.move_card(ids[i], Z.FLOOR, -1)
		b.move_card(ids[i], Z.FLOOR, -1)
		b.step_anim(1.0)
	var fid: int = a.zone_ids(Z.FLOOR)[0]  # 바닥 → 획득패(들어올림 없는 경로)도 같아야 한다
	a.move_card(fid, Z.CAPTURED, 0)
	b.move_card(fid, Z.CAPTURED, 0)
	b.step_anim(1.0)
	var bad := ""
	for id in a.views:
		var va: CardView = a.views[id]
		var vb: CardView = b.views[id]
		if va.position.distance_to(vb.position) > 0.01 or not va.scale.is_equal_approx(vb.scale) \
				or not is_equal_approx(va.rotation, vb.rotation) or va.z_index != vb.z_index:
			bad = "카드 %d: %s/%s vs %s/%s" % [id, va.position, va.scale, vb.position, vb.scale]
	assert_eq(bad, "", "연출 유무와 최종 배치가 같다")
	assert_eq(b.position, Vector2.ZERO)
	_done(a)
	_done(b)


func test_ANIM_time_budget() -> void:
	var total := BoardView.WINDUP_SEC + BoardView.SLAM_SEC + BoardView.IMPACT_SEC
	assert_true(total <= 0.45, "한 장 총 연출 %.2f초" % total)
