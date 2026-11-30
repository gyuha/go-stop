extends RefCounted
## 패를 고정한 테스트용 판을 만든다.
## 카드 id 규칙(data/cards.json): 월 m(1~12)의 카드는 4*(m-1)+0..3, 보너스 48·49.
##  1월: 0 광,1 홍단띠,2 피,3 피   2월: 4 고도리열,5 홍단띠,6 피,7 피
##  3월: 8 광,9 홍단띠,10 피,11 피   4월: 12 고도리열,13 초단띠,14 피,15 피
##  5월: 16 열,17 초단띠,18 피,19 피   6월: 20 열,21 청단띠,22 피,23 피
##  7월: 24 열,25 초단띠,26 피,27 피   8월: 28 광,29 고도리열,30 피,31 피
##  9월: 32 국진열,33 청단띠,34 피,35 피  10월: 36 열,37 청단띠,38 피,39 피
## 11월: 40 광,41 쌍피,42 피,43 피    12월: 44 비광,45 열,46 띠,47 쌍피

const CardDBScript := preload("res://core/card_db.gd")

static var _by_id: Dictionary = {}


static func card(id: int) -> Card:
	if _by_id.is_empty():
		for c in CardDBScript.load_all():
			_by_id[c.id] = c
	return _by_id[id]


static func cards(ids: Array) -> Array:
	return ids.map(func(i): return card(i))


## hands: [seat0 ids, seat1 ids], floor: ids, stock: 뒤집는 순서대로의 ids (첫 원소가 먼저 뒤집힘).
## opts: seat(현재 턴), dealer, captured:[ids,ids], ppuk_months:[[],[]], config
static func make(hands: Array, floor_ids: Array, stock_ids: Array, opts: Dictionary = {}) -> GameState:
	var s := GameState.new()
	s.config = opts.get("config", RuleConfig.new())
	s.hands[0] = cards(hands[0])
	s.hands[1] = cards(hands[1])
	s.floor_cards = cards(floor_ids)
	var st := cards(stock_ids)
	st.reverse()
	s.stock = st
	if opts.has("captured"):
		s.captured[0] = cards(opts["captured"][0])
		s.captured[1] = cards(opts["captured"][1])
	if opts.has("ppuk_months"):
		s.ppuk_months = opts["ppuk_months"]
	if opts.has("turns_taken"):
		s.turns_taken = opts["turns_taken"]
	var seat: int = opts.get("seat", 0)
	s.turn_seat = seat
	s.dealer = opts.get("dealer", seat)
	s.pending = PendingDecision.make(PendingDecision.Kind.PLAY, seat)
	return s


static func ids(cards_arr: Array) -> Array:
	var out := cards_arr.map(func(c): return c.id)
	out.sort()
	return out
