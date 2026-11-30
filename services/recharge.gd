class_name Recharge
extends RefCounted
## 충전의 계산(docs/06 6절). 상태·저장은 모르고, 시계와 난수는 호출하는 쪽이 넣는다.
## 기본 보상 = max(2,500냥, G × 1.82 × 현재 방 점당) 을 100냥 단위로 반올림(G = 충전 1회가 주는 판 분량).
## 최종 보상 = 기본 보상 × 충전 배율. 배율은 여러 이벤트 중 가장 큰 하나만 쓰고(곱하지 않는다) 상한은 ×10 이다.

const MIN_REWARD := 2500
const GAMES_WORTH := 10  # G
const GAME_VALUE := 1.82  # 한 판의 기대 순이득 = 점당 × 1.82 (승률 56%, 평균 15.2점)
const DAILY_LIMIT := 5
const MAX_MULT := 10
const WELCOME_MULT := 3  # 처음 보상을 받을 때 1회
const DAILY_FIRST_MULT := 2  # 그날 첫 보상
const RELIEF_MULT := 2  # 파산 팝업에서 하는 충전
## 행운 배율: [배율, 가중치(%)]. roll 0~99 를 위에서부터 나눈다.
const LUCKY_TABLE := [[1, 70], [2, 18], [3, 8], [5, 3], [10, 1]]
const REASON_TEXT := {
	"welcome": "첫 충전 환영", "relief": "파산 구제", "daily_first": "오늘의 첫 충전", "lucky": "행운 배율", "base": "기본 충전",
}


## 입장 가능한 가장 높은 방(보유금 ≥ 입장금). 하나도 못 열면 가장 작은 방.
static func current_room(balance: int) -> Dictionary:
	var open := Rooms.unlocked(balance)
	return open[open.size() - 1] if not open.is_empty() else Rooms.all()[0]


static func base_reward(balance: int) -> int:
	var point: int = int(current_room(balance)["point"])
	var raw := float(GAMES_WORTH) * GAME_VALUE * float(point)
	return maxi(MIN_REWARD, roundi(raw / 100.0) * 100)


## roll(0~99) → 행운 배율.
static func lucky_for_roll(roll: int) -> int:
	var acc := 0
	for entry in LUCKY_TABLE:
		acc += int(entry[1])
		if roll < acc:
			return int(entry[0])
	return int(LUCKY_TABLE[LUCKY_TABLE.size() - 1][0])


static func draw_lucky(rng: RandomNumberGenerator) -> int:
	return lucky_for_roll(rng.randi_range(0, 99))


## 견적: 받기 전에 보여 줄 금액·배율·이유.
## welcomed: 이미 첫 충전 환영을 받았는가 · claims_today: 오늘 받은 횟수 · lucky: 추첨해 둔 행운 배율(1~10) · bankrupt: 파산 팝업에서의 충전인가
static func quote(balance: int, welcomed: bool, claims_today: int, lucky: int, bankrupt: bool) -> Dictionary:
	var base := base_reward(balance)
	# 같은 배율이면 앞선 것이 이유로 남는다: 환영 > 파산 구제 > 오늘의 첫 충전 > 행운
	var candidates: Array = []
	if not welcomed:
		candidates.append(["welcome", WELCOME_MULT])
	if bankrupt:
		candidates.append(["relief", RELIEF_MULT])
	if claims_today == 0:
		candidates.append(["daily_first", DAILY_FIRST_MULT])
	if lucky > 1:
		candidates.append(["lucky", lucky])
	var reason := "base"
	var mult := 1
	for c in candidates:
		if int(c[1]) > mult:
			reason = str(c[0])
			mult = int(c[1])
	mult = mini(mult, MAX_MULT)
	return {
		"base": base, "mult": mult, "reason": reason, "reason_text": REASON_TEXT[reason], "amount": base * mult,
		"left": maxi(DAILY_LIMIT - claims_today, 0), "lucky": lucky,
	}


## 현지 날짜 번호(현지 자정에 바뀐다). tz_offset_minutes: 기기 시간대의 UTC 오프셋(분).
static func day_key(unix_seconds: float, tz_offset_minutes: int) -> int:
	return floori((unix_seconds + float(tz_offset_minutes) * 60.0) / 86400.0)
