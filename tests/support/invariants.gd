extends RefCounted
## 모든 무작위 판에서 항상 참이어야 하는 불변식 7종 (docs/09-testing-and-qa.md 3절).
## 각 함수는 위반 메시지를 돌려주고, 통과하면 빈 문자열.

const Snap := preload("res://core/snapshot.gd")


## 1. 카드 보존: 실제 패 50장이 어디엔가 정확히 한 번씩 있다.
static func inv_card_conservation(s: GameState) -> String:
	var seen := {}
	var groups: Array = [s.floor_cards, s.stock, s.hands[0], s.hands[1], s.captured[0], s.captured[1]]
	for g in groups:
		for c in g:
			if c.is_bomb_dummy():
				continue
			if seen.has(c.id):
				return "카드 %d 중복" % c.id
			seen[c.id] = true
	if seen.size() != 50:
		return "카드 %d장(50장이어야 함)" % seen.size()
	return ""


## 2. 진행 보장: 한 판은 유한한 액션(≤100) 안에 끝난다.
static func inv_progress(s: GameState, action_count: int) -> String:
	if action_count > 100:
		return "액션 %d개(100 초과)" % action_count
	if not s.finished and action_count >= 100:
		return "100 액션 안에 끝나지 않음"
	return ""


## 3. 합법 수 존재: 끝나지 않았다면 합법 수가 비어 있지 않다.
static func inv_legal_actions_exist(engine: RuleEngine, s: GameState) -> String:
	if s.finished:
		return ""
	if engine.legal_actions(s).is_empty():
		return "합법 수 없음 (pending=%d seat=%d)" % [s.pending.kind, s.pending.seat]
	return ""


## 4. 정보 은닉: 내가 못 보는 카드(상대 손패·더미)를 서로 바꿔도 내 관찰은 그대로다.
static func inv_info_hiding(engine: RuleEngine, s: GameState) -> String:
	for seat in 2:
		var opp := 1 - seat
		var a := engine.observe(s, seat).fingerprint()
		var t := s.duplicate_state()
		t.stock.reverse()
		var opp_real: Array = []
		for i in t.hands[opp].size():
			if not t.hands[opp][i].is_bomb_dummy():
				opp_real.append(i)
		if not opp_real.is_empty() and not t.stock.is_empty():
			var i: int = opp_real[0]
			var tmp: Card = t.hands[opp][i]
			t.hands[opp][i] = t.stock[0]
			t.stock[0] = tmp
		t.hands[opp].reverse()
		if engine.observe(t, seat).fingerprint() != a:
			return "좌석 %d 의 관찰이 비공개 정보에 의존함" % seat
	return ""


## 5. 결정론: 액션 로그로 처음부터 재현하면 같은 최종 상태가 된다.
static func inv_determinism(engine: RuleEngine, s: GameState) -> String:
	var r := Snap.restore(Snap.to_dict(s), engine)
	if r == null:
		return "스냅숏 복원 실패"
	if r.fingerprint() != s.fingerprint():
		return "재현한 상태가 다름"
	return ""


## 6. 이어하기: 직렬화(JSON)를 거친 복원 뒤 같은 정책으로 끝까지 가도 결과가 같다.
## policy: Callable(engine, state) -> GameAction.
static func inv_resume(engine: RuleEngine, s: GameState, policy: Callable) -> String:
	var r := Snap.restore_json(Snap.to_json(s), engine)
	if r == null:
		return "JSON 복원 실패"
	if r.fingerprint() != s.fingerprint():
		return "복원 직후 상태가 다름"
	var a := s.duplicate_state()
	var n := 0
	while not a.finished and not r.finished and n < 200:
		var act: GameAction = policy.call(engine, a)
		var ra := engine.apply(a, act)
		var rb := engine.apply(r, act)
		if ra.ok() != rb.ok():
			return "같은 액션의 결과가 다름"
		n += 1
	if a.fingerprint() != r.fingerprint():
		return "이어서 진행한 결과가 다름"
	return ""


## 7. 머니 보존: 지불은 항상 승자 +x / 패자 −x 이고, 요청액을 넘지 않으며 올인일 때만 상한에 걸린다.
static func inv_money_conservation(s: GameState) -> String:
	if not s.finished:
		return ""
	if s.winner < 0:
		return "" if int(s.result.get("points", -1)) == 0 else "나가리인데 점수가 0이 아님"
	if int(s.result.get("points", 0)) < 1:
		return "승자가 있는데 점수가 1 미만"
	for balance in [0, 50, 10000, -1]:
		var p := Settlement.payout(int(s.result["points"]), 100, balance)
		if p["paid"] < 0 or p["paid"] > p["requested"]:
			return "지불액이 범위를 벗어남"
		if p["all_in"] != (balance >= 0 and p["requested"] > balance):
			return "올인 판정이 틀림"
	for sp in s.side_payments:
		if sp["score"] <= 0 or sp["from"] == sp["to"]:
			return "즉시 정산 항목이 잘못됨"
	return ""
