class_name Rooms
extends RefCounted
## 방(판돈) 테이블. 캐릭터가 곧 방이다.
## data/rooms.json 의 레벨별 판돈(점당·입장금)에 assets/avatars/characters.json 의 같은 레벨 캐릭터를 합친다.
## 항목: id(lv1~lv15) level point money · name(캐릭터 이름) grade(archetype) character appearance personality
##       pose signature_line(대표 대사) win_lines·lose_lines(승리·패배 대사 각 10개) · avatar(작은 그림 256) portrait(큰 그림 512)

const STAKES_PATH := "res://data/rooms.json"
const CHARACTERS_PATH := "res://assets/avatars/characters.json"
const UI_DIR := "res://assets/avatars/ui/"

static var _rooms: Array = []


static func all() -> Array:
	if _rooms.is_empty():
		var stakes: Array = JSON.parse_string(FileAccess.open(STAKES_PATH, FileAccess.READ).get_as_text())
		var chars: Array = JSON.parse_string(FileAccess.open(CHARACTERS_PATH, FileAccess.READ).get_as_text())["characters"]
		var by_level := {}
		for c in chars:
			by_level[int(c["level"])] = c
		for st in stakes:
			var c: Dictionary = by_level[int(st["level"])]
			var r: Dictionary = st.duplicate()
			r["name"] = c["name"]
			r["grade"] = c["archetype"]
			r["character"] = c["id"]
			r["appearance"] = c["appearance"]
			r["personality"] = c["personality"]
			r["pose"] = c["pose"]
			r["signature_line"] = c["signature_line"]
			r["win_lines"] = c.get("win_lines", [])
			r["lose_lines"] = c.get("lose_lines", [])
			r["avatar"] = UI_DIR + "%s_s.webp" % c["id"]
			r["portrait"] = UI_DIR + "%s.webp" % c["id"]
			_rooms.append(r)
	return _rooms


## 캐릭터 레벨(1~15) → 실제 AI 레벨. 캐릭터 레벨은 연출용이라 구간으로 묶는다(L4 가 생기기 전까지 최대 L3).
static func ai_level(room: Dictionary) -> int:
	var lv := int(room["level"])
	if lv <= 5:
		return 1
	if lv <= 10:
		return 2
	return 3


static func by_id(id: String) -> Dictionary:
	for r in all():
		if r["id"] == id:
			return r
	return {}


## 보유금으로 들어갈 수 있는 방(최소 입장금 이하).
static func unlocked(balance: int) -> Array:
	return all().filter(func(r: Dictionary) -> bool: return balance >= int(r["money"]))


static func is_unlocked(room: Dictionary, balance: int) -> bool:
	return balance >= int(room["money"])


## 이미 들어온 방에서 판을 이어 갈 수 있는가: 입장금이 모자라도 보유금이 남아 있으면(0 초과) 계속할 수 있다.
## 지는 판은 보유금까지만 내므로(올인) 높은 방에서도 자금을 소진할 수 있다. 다른 방에 새로 들어갈 때는 입장금이 필요하다(is_unlocked).
## 가장 싼 방 입장금 미만의 파산 팝업(충전)은 이것과 별개로 그대로 뜬다(WalletService.is_bankrupt).
static func can_continue(balance: int) -> bool:
	return balance > 0


## 가장 싼 방의 입장금. 파산 기준이다.
static func cheapest_entry() -> int:
	return int(all()[0]["money"])
