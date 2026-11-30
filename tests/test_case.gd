extends RefCounted
## 모든 테스트 파일의 부모. test_ 로 시작하는 메서드를 러너가 실행한다.

var failures: Array[String] = []


func assert_true(cond: bool, msg: String = "") -> void:
	if not cond:
		failures.append("expected true. %s" % msg)


func assert_false(cond: bool, msg: String = "") -> void:
	if cond:
		failures.append("expected false. %s" % msg)


func assert_eq(actual: Variant, expected: Variant, msg: String = "") -> void:
	if actual != expected:
		failures.append("expected %s but got %s. %s" % [str(expected), str(actual), msg])


func assert_ne(actual: Variant, unexpected: Variant, msg: String = "") -> void:
	if actual == unexpected:
		failures.append("expected not %s. %s" % [str(unexpected), msg])


func assert_null(value: Variant, msg: String = "") -> void:
	if value != null:
		failures.append("expected null but got %s. %s" % [str(value), msg])


func assert_not_null(value: Variant, msg: String = "") -> void:
	if value == null:
		failures.append("expected non-null. %s" % msg)
