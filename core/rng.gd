class_name GameRng
extends RefCounted
## 시드 기반 RNG. 전역 난수 함수를 쓰지 않고, 상태를 저장·복원할 수 있다.

var _rng := RandomNumberGenerator.new()
var _seed: int = 0


func _init(seed_value: int = 0) -> void:
	_seed = seed_value
	_rng.seed = seed_value


func range_int(lo: int, hi: int) -> int:
	return _rng.randi_range(lo, hi)


## Fisher–Yates. 원본은 바꾸지 않고 섞인 복사본을 돌려준다.
func shuffled(arr: Array) -> Array:
	var out := arr.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp: Variant = out[i]
		out[i] = out[j]
		out[j] = tmp
	return out


func chance(p: float) -> bool:
	return _rng.randi_range(0, 9999) < int(p * 10000.0)


func pick(arr: Array) -> Variant:
	return arr[_rng.randi_range(0, arr.size() - 1)]


func get_state() -> Dictionary:
	return {"seed": _seed, "state": _rng.state}


func set_state(s: Dictionary) -> void:
	_seed = int(s["seed"])
	_rng.seed = _seed
	_rng.state = int(s["state"])


## 라벨별로 독립된 하위 RNG를 만든다. 같은 시드·라벨이면 항상 같은 결과.
func derive(label: String) -> GameRng:
	return GameRng.new(("%d:%s" % [_seed, label]).hash())
