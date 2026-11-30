class_name Hints
extends RefCounted
## 화면에 이미 보이는 정보만으로 계산하는 안내(임박 태그, 피박 경고). 상대 손패·더미 순서는 쓰지 않는다.

## 세트 이름 → [카드 태그, 표시 그룹(0 광·1 열·2 띠·3 피), 태그 색]
const SETS := {
	"고도리": [Card.Tag.GODORI, 1],
	"홍단": [Card.Tag.HONG_DAN, 2],
	"청단": [Card.Tag.CHEONG_DAN, 2],
	"초단": [Card.Tag.CHO_DAN, 2],
}
const PEE_BAK_OPP_MIN := 6  # 상대 피가 이만큼 쌓이면 내가 피박 위험을 느낄 만하다

static var _ids_by_tag: Dictionary = {}


static func _ids_for(tag: int) -> Array:
	if _ids_by_tag.is_empty():
		for c in CardDB.load_all():
			if not _ids_by_tag.has(c.tag):
				_ids_by_tag[c.tag] = []
			_ids_by_tag[c.tag].append(c.id)
	return _ids_by_tag.get(tag, [])


static func _has(cards: Array, id: int) -> bool:
	for c in cards:
		if c.id == id:
			return true
	return false


## 한 장만 더 모으면 완성되는 세트 목록. 반환: [{text, group, color}]
## mine: 보는 쪽(owner)의 획득패, other: 반대편 획득패, my_hand: 내 손패(내가 볼 수 있다).
## owner_is_me=false 면 상대의 임박 태그다. 내 손에 있는 카드는 상대가 가져갈 수 없으니 제외한다.
static func imminent(mine: Array, other: Array, my_hand: Array, owner_is_me: bool) -> Array:
	var out: Array = []
	for name in SETS:
		var tag: int = SETS[name][0]
		var group: int = SETS[name][1]
		var ids := _ids_for(tag)
		var have := 0
		var missing := -1
		for id in ids:
			if _has(mine, id):
				have += 1
			else:
				missing = id
		if have != 2 or missing < 0:
			continue
		if _has(other, missing):
			continue  # 이미 상대가 가져갔다
		if not owner_is_me and _has(my_hand, missing):
			continue  # 내 손에 있어 상대는 얻을 수 없다
		out.append({"text": "%s 임박" % name, "group": group, "color": _color_of(name)})
	# 광: 두 장이면 3광 임박. 나머지 광이 모두 반대편 획득패(또는 상대 입장에서 내 손)에 있으면 만들 수 없으니 뜨지 않는다.
	var kwang := 0
	for c in mine:
		if c.type == Card.Type.KWANG:
			kwang += 1
	if kwang == 2 and _kwang_left(mine, other, my_hand, owner_is_me):
		out.append({"text": "광 임박", "group": 0, "color": UiTheme.TAG_ORANGE})
	return out


## 아직 가져올 수 있는 광이 한 장이라도 남아 있는가(내 획득패도, 반대편 획득패도 아니고 상대 입장에서는 내 손도 아닌 광).
static func _kwang_left(mine: Array, other: Array, my_hand: Array, owner_is_me: bool) -> bool:
	for c in CardDB.load_all():
		if c.type != Card.Type.KWANG or _has(mine, c.id) or _has(other, c.id):
			continue
		if not owner_is_me and _has(my_hand, c.id):
			continue
		return true
	return false


static func _color_of(name: String) -> Color:
	match name:
		"홍단":
			return UiTheme.TAG_RED
		"청단":
			return UiTheme.TAG_BLUE
		"초단":
			return UiTheme.TAG_GREEN
	return UiTheme.TAG_ORANGE


## 피박 위험(경고 스탬프): 내 피가 피박 기준 이하이고 상대 피가 어느 정도 쌓였을 때.
static func pee_bak_risk(mine_pee_value: int, opp_pee_value: int, threshold: int) -> bool:
	return mine_pee_value <= threshold and opp_pee_value >= PEE_BAK_OPP_MIN
