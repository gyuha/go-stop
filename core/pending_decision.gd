class_name PendingDecision
extends RefCounted
## 지금 누가 어떤 결정을 해야 하는지.

enum Kind { PLAY, SELECT_FLOOR, CHOOSE_KOOKJIN, GO_STOP, NONE }

var kind: int = Kind.NONE
var seat: int = -1
var options: Array = []  # SELECT_FLOOR: 후보 카드 id


static func make(k: int, s: int, opts: Array = []) -> PendingDecision:
	var p := PendingDecision.new()
	p.kind = k
	p.seat = s
	p.options = opts.duplicate()
	return p


func copy() -> PendingDecision:
	return PendingDecision.make(kind, seat, options)
