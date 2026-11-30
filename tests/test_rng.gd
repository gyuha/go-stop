extends "res://tests/test_case.gd"

const RngScript := preload("res://core/rng.gd")


func test_rng_same_seed_same_shuffle() -> void:
	var a = RngScript.new(12345).shuffled(range(50))
	var b = RngScript.new(12345).shuffled(range(50))
	assert_eq(a, b)
	var c = RngScript.new(54321).shuffled(range(50))
	assert_ne(a, c, "다른 시드는 다른 결과")


func test_rng_shuffle_is_permutation() -> void:
	var src := range(50)
	var out: Array = RngScript.new(1).shuffled(src)
	var sorted := out.duplicate()
	sorted.sort()
	assert_eq(sorted, src)
	assert_eq(src, range(50), "원본 불변")


func test_rng_state_restore() -> void:
	var r = RngScript.new(99)
	r.range_int(0, 1000)
	var saved: Dictionary = r.get_state()
	var next_a: int = r.range_int(0, 1000000)
	var r2 = RngScript.new(0)
	r2.set_state(saved)
	assert_eq(r2.range_int(0, 1000000), next_a)


func test_rng_derive_is_stable_and_independent() -> void:
	var base = RngScript.new(7)
	var d1 = base.derive("npc")
	var d2 = RngScript.new(7).derive("npc")
	assert_eq(d1.range_int(0, 1000000), d2.range_int(0, 1000000))
	var other = base.derive("deal")
	assert_ne(RngScript.new(7).derive("npc").range_int(0, 1000000000), other.range_int(0, 1000000000))
