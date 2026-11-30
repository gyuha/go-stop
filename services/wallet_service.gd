class_name WalletService
extends RefCounted
## 게임 머니·전적·설정. 모든 잔액 변경은 이 서비스를 거친다(docs/06-economy-and-ads.md).

const PROFILE_FILE := "profile.json"
const VERSION := 1
const FIRST_GRANT := 2500
const FALLBACK_REWARD := 1500
const FALLBACK_WAIT_SEC := 600
const DEFAULT_SETTINGS := {
	"bgm": 0.2, "sfx": 0.9, "vibration": true, "floor_shake": true, "speed": "normal", "tap_mode": "single", "card_skin": "original",
}

var save: SaveService
var profile: Dictionary
## 현재 시각(초). 테스트에서 가짜 시계를 넣는다.
var clock: Callable = func() -> float: return Time.get_unix_time_from_system()
## 날짜 경계(현지 자정)용 시간대 오프셋(분). 테스트에서 고정한다.
var tz_offset_minutes: int = int(Time.get_time_zone_from_system().get("bias", 0))
## 행운 배율 추첨용 난수. 테스트에서 시드를 넣는다.
var rng := RandomNumberGenerator.new()


func _init(save_service: SaveService, clock_fn: Callable = Callable()) -> void:
	save = save_service
	rng.randomize()
	if clock_fn.is_valid():
		clock = clock_fn
	var loaded: Variant = save.read_json(PROFILE_FILE)
	if typeof(loaded) == TYPE_DICTIONARY and int(loaded.get("version", 0)) == VERSION:
		profile = loaded
		_fill_defaults()
	else:
		profile = _new_profile()
		_persist()


static func _new_profile() -> Dictionary:
	return {
		"version": VERSION, "balance": FIRST_GRANT, "fallback_ready_at": 0.0,
		"stats": {"games": 0, "wins": 0, "losses": 0, "nagari": 0, "best_go": 0, "max_win": 0, "won_total": 0, "lost_total": 0, "by_room": {}},
		"settings": DEFAULT_SETTINGS.duplicate(),
		"dealer": 0, "nagari_streak": 0, "last_room": "",
		"last_match": {"room_id": "", "opponent_won": false},
		"ads": {"day_key": -1, "claims_today": 0, "welcomed": false, "lucky": 0},
	}


func _fill_defaults() -> void:
	var base := _new_profile()
	for k in base:
		if not profile.has(k):
			profile[k] = base[k]
	for k in base["ads"]:
		if not profile["ads"].has(k):
			profile["ads"][k] = base["ads"][k]
	if not profile["settings"] is Dictionary:
		profile["settings"] = DEFAULT_SETTINGS.duplicate()
	for k in DEFAULT_SETTINGS:
		if not profile["settings"].has(k):
			profile["settings"][k] = DEFAULT_SETTINGS[k]
	var saved_skin: Variant = profile["settings"]["card_skin"]
	profile["settings"]["card_skin"] = CardSkinService.normalize(saved_skin)
	if not saved_skin is String or saved_skin != profile["settings"]["card_skin"]:
		_persist()
	for k in base["stats"]:
		if not profile["stats"].has(k):
			profile["stats"][k] = base["stats"][k]


func _persist() -> bool:
	return save.write_json(PROFILE_FILE, profile)


var balance: int:
	get:
		return int(profile["balance"])


## 더 이상 어떤 판도 시작할 수 없는 상태(최저 방 입장금 미만).
func is_bankrupt() -> bool:
	return balance < Rooms.cheapest_entry()


func add(amount: int) -> void:
	profile["balance"] = maxi(0, balance + amount)
	_persist()


# ---------------------------------------------------------------- 정산

func settle(state: GameState, my_seat: int, point_value: int, room_id: String = "") -> Dictionary:
	return settle_result(state.result, state.side_payments, my_seat, point_value, room_id, int(state.go_count[my_seat]))


## 판 결과와 판 도중 즉시 정산(첫뻑)을 잔액에 반영한다. 내가 지는 쪽이면 보유금 상한(올인)이 걸린다.
## 반환: {delta, all_in, balance}
## my_go 는 이 판에서 내가 부른 고 횟수(이기든 지든 센다). 모르면(-1) 내가 이긴 판의 결과에 적힌 고 횟수만 쓴다.
func settle_result(result: Dictionary, side_payments: Array, my_seat: int, point_value: int, room_id: String = "", my_go: int = -1) -> Dictionary:
	var bal := balance
	var delta := 0
	var all_in := false
	for sp in side_payments:
		var amount := int(sp["score"]) * point_value
		if sp["from"] == my_seat:
			var p := Settlement.payout(int(sp["score"]), point_value, bal)
			bal -= p["paid"]
			delta -= p["paid"]
			all_in = all_in or p["all_in"]
		elif sp["to"] == my_seat:
			bal += amount
			delta += amount
	var winner: int = int(result.get("winner", -1))
	var points: int = int(result.get("points", 0))
	if winner == my_seat:
		var gain := points * point_value
		bal += gain
		delta += gain
	elif winner >= 0:
		var p := Settlement.payout(points, point_value, bal)
		bal -= p["paid"]
		delta -= p["paid"]
		all_in = all_in or p["all_in"]
	profile["balance"] = maxi(0, bal)
	# 승패는 결과의 좌석 관점으로 기록한다. 즉시 정산을 포함한 delta 부호는 쓰지 않는다.
	if room_id != "":
		profile["last_match"] = {"room_id": room_id, "opponent_won": winner >= 0 and winner != my_seat}
	_record_stats(result, my_seat, delta, room_id, my_go)
	_persist()
	return {"delta": delta, "all_in": all_in, "balance": balance}


func _record_stats(result: Dictionary, my_seat: int, delta: int, room_id: String, my_go: int = -1) -> void:
	var st: Dictionary = profile["stats"]
	st["games"] += 1
	st["won_total"] += maxi(delta, 0)
	st["lost_total"] += maxi(-delta, 0)
	var winner: int = int(result.get("winner", -1))
	if my_go < 0:
		my_go = int(result.get("go_count", 0)) if winner == my_seat else 0
	st["best_go"] = maxi(int(st["best_go"]), my_go)  # 진 판·나가리 판에서 부른 고도 센다
	if winner < 0:
		st["nagari"] += 1
	elif winner == my_seat:
		st["wins"] += 1
		st["max_win"] = maxi(int(st["max_win"]), delta)
	else:
		st["losses"] += 1
	if room_id != "":
		var by_room: Dictionary = st["by_room"]
		if not by_room.has(room_id):
			by_room[room_id] = {"games": 0, "wins": 0}
		by_room[room_id]["games"] += 1
		if winner == my_seat:
			by_room[room_id]["wins"] += 1


# ---------------------------------------------------------------- 파산 충전

## 오늘 남은 충전 횟수(날짜가 바뀌었으면 5회로 돌아온다).
func recharges_left() -> int:
	_roll_day()
	return maxi(Recharge.DAILY_LIMIT - int(profile["ads"]["claims_today"]), 0)


## 지금 충전을 할 수 있는가: 오늘 횟수가 남았거나, 보유금이 가장 싼 방 입장금 미만(파산 구간)이면 횟수와 상관없이 가능하다.
## 돈이 없어 게임을 못 하게 막는 것이 목적이 아니므로 파산 구간에서는 하루 5회 제한을 풀어 둔다.
func can_recharge() -> bool:
	return is_bankrupt() or recharges_left() > 0


## 충전 견적(금액·배율·이유·남은 횟수). 행운 배율은 처음 열 때 추첨해 저장하고, 보상을 받을 때까지 같은 값을 유지한다.
## bankrupt: 파산 팝업에서의 충전이면 파산 구제 ×2 후보가 들어간다.
## 파산 구간이면 limit_lifted 가 true 이고 남은 횟수는 최소 1 로 보인다(횟수 제한이 풀렸다).
func recharge_quote(bankrupt: bool = false) -> Dictionary:
	_roll_day()
	var ads: Dictionary = profile["ads"]
	if int(ads["lucky"]) == 0:
		ads["lucky"] = Recharge.draw_lucky(rng)
		_persist()
	var q := Recharge.quote(balance, bool(ads["welcomed"]), int(ads["claims_today"]), int(ads["lucky"]), bankrupt)
	if is_bankrupt():
		q["limit_lifted"] = true
		q["left"] = maxi(int(q["left"]), 1)
	return q


## 견적(quote)의 금액을 받는다. 하루 상한을 넘었으면 지급하지 않고 false.
## 저장 키 "ads" 는 기존 저장 파일과의 호환을 위해 이름을 유지한다.
func claim_recharge(quote: Dictionary) -> bool:
	if not can_recharge():
		return false
	var ads: Dictionary = profile["ads"]
	ads["claims_today"] = int(ads["claims_today"]) + 1
	ads["welcomed"] = true
	ads["lucky"] = 0
	add(int(quote["amount"]))  # 지급과 같은 저장에 횟수·환영 기록이 함께 들어간다
	return true


## 날짜(현지 자정)가 바뀌었으면 오늘 횟수를 0 으로 돌린다. 환영 기록과 추첨해 둔 행운 배율은 그대로.
func _roll_day() -> void:
	var today := Recharge.day_key(float(clock.call()), tz_offset_minutes)
	var ads: Dictionary = profile["ads"]
	if int(ads["day_key"]) != today:
		ads["day_key"] = today
		ads["claims_today"] = 0


## 파산 팝업에 보여 줄 선택지. fallback_in: 대체 지원금까지 남은 초(-1 이면 아직 시작 안 함).
## can_claim: 충전 버튼 활성 여부 · limit_reached: 횟수를 다 써서 못 받는가(파산 구간이면 제한이 풀려 항상 false) · quote: 파산 구제가 반영된 견적.
func bankrupt_options() -> Dictionary:
	var can := can_recharge()
	return {"can_claim": can, "limit_reached": not can, "fallback_in": fallback_remaining(), "quote": recharge_quote(true)}


## 대체 지원금 타이머를 시작한다(이미 돌고 있으면 그대로).
func start_fallback() -> void:
	if float(profile["fallback_ready_at"]) <= 0.0:
		profile["fallback_ready_at"] = float(clock.call()) + FALLBACK_WAIT_SEC
		_persist()


## 남은 초. 시작 전이면 -1, 이미 지났으면 0.
func fallback_remaining() -> int:
	var ready := float(profile["fallback_ready_at"])
	if ready <= 0.0:
		return -1
	return maxi(0, int(ceil(ready - float(clock.call()))))


func claim_fallback() -> bool:
	if fallback_remaining() != 0:
		return false
	profile["fallback_ready_at"] = 0.0
	add(FALLBACK_REWARD)
	return true


# ---------------------------------------------------------------- 설정

func get_setting(key: String) -> Variant:
	return profile["settings"][key]


func set_setting(key: String, value: Variant) -> void:
	profile["settings"][key] = CardSkinService.normalize(value) if key == "card_skin" else value
	_persist()


## 게임 속도 설정 → 연출 배율. 0 은 즉시.
func speed_factor() -> float:
	return 0.6 if get_setting("speed") == "fast" else 1.0


# ---------------------------------------------------------------- 다음 판

## 마지막에 플레이한 상대(방 id). 로비가 다시 열릴 때 그 상대를 고른 채로 보여 준다.
func remember_room(room_id: String) -> void:
	if str(profile["last_room"]) == room_id:
		return
	profile["last_room"] = room_id
	_persist()


## 실제 판 시작/이어하기에서만 호출한다. 로비에서 고른 상대는 이 기록을 바꾸지 않는다.
func remember_match(room_id: String) -> void:
	profile["last_room"] = room_id
	profile["last_match"] = {"room_id": room_id, "opponent_won": false}
	_persist()


func recharge_opponent() -> Dictionary:
	var recent: Variant = profile.get("last_match", {})
	var id := ""
	var opponent_won := false
	if recent is Dictionary:
		id = str(recent.get("room_id", ""))
		opponent_won = bool(recent.get("opponent_won", false))
	if id == "":
		id = str(profile.get("last_room", ""))  # 옛 v1 저장: 일반 포즈로만 복구
	var opponent := Rooms.by_id(id)
	if opponent.is_empty():
		opponent = Rooms.all()[0]
		opponent_won = false
	return {"room": opponent, "opponent_won": opponent_won}


func remember_next(params: Dictionary) -> void:
	profile["dealer"] = int(params["dealer"])
	profile["nagari_streak"] = int(params["nagari_streak"])
	_persist()
