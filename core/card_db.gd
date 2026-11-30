class_name CardDB
extends RefCounted
## data/cards.json 로더.

const DEFAULT_PATH := "res://data/cards.json"


static func load_all(path: String = DEFAULT_PATH) -> Array[Card]:
	var cards: Array[Card] = []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("CardDB: cannot open %s" % path)
		return cards
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_ARRAY:
		push_error("CardDB: %s is not a JSON array" % path)
		return cards
	for d in parsed:
		cards.append(Card.from_dict(d))
	return cards
