class_name Card
extends RefCounted
## 화투 카드 한 장. 데이터는 data/cards.json (docs/03-game-rules.md 1절).

enum Type { KWANG = 0, YEOL = 1, TEE = 2, PEE = 3, BOMB = 4 }  # BOMB: 폭탄 더미 카드(실제 패 50장에 포함되지 않음)
enum Tag { NONE = 0, GODORI = 1, TWO_PEE = 2, CHEONG_DAN = 3, HONG_DAN = 4, CHO_DAN = 5, KOOKJIN = 6, BEE_KWANG = 7, BONUS = 8 }

var id: int
var month: int
var type: int
var tag: int
var image: int


static func from_dict(d: Dictionary) -> Card:
	var c := Card.new()
	c.id = int(d["id"])
	c.month = int(d["num"])
	c.type = int(d["cardType"])
	c.tag = int(d["tag"])
	c.image = int(d["image"])
	return c


## 피 장수 환산: 일반 피 1, 쌍피·보너스 2, 피가 아니면 0.
func pee_value() -> int:
	if type != Type.PEE:
		return 0
	if tag == Tag.TWO_PEE or tag == Tag.BONUS:
		return 2
	return 1


func is_bonus() -> bool:
	return tag == Tag.BONUS


func is_bomb_dummy() -> bool:
	return type == Type.BOMB


## 폭탄 더미 카드. index 0,1,2… 마다 id 100,101,102…
static func make_bomb_dummy(index: int) -> Card:
	return from_dict({"id": 100 + index, "num": 14, "cardType": Type.BOMB, "tag": Tag.NONE, "image": 100})
