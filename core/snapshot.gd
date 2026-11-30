class_name Snapshot
extends RefCounted
## 이어하기용 스냅숏. 시드로 분배를 재현한 뒤 액션 로그를 다시 적용한다(연출 생략).
## 형식은 docs/04-architecture.md 4절.

const VERSION := 1
const RULES_VERSION := 1


static func to_dict(state: GameState, room: String = "lv1") -> Dictionary:
	return {
		"version": VERSION, "rules_version": RULES_VERSION, "room": room,
		"seed": state.seed_value, "dealer": state.dealer,
		"nagari_streak": state.nagari_streak,
		"config": state.config.to_dict(),
		"actions": state.action_log.duplicate(true),
	}


static func to_json(state: GameState, room: String = "lv1") -> String:
	return JSON.stringify(to_dict(state, room))


## 실패하면 null. JSON 을 거친 데이터(정수가 실수)도 받는다.
static func restore(d: Dictionary, engine: RuleEngine) -> GameState:
	if int(d.get("version", -1)) != VERSION or int(d.get("rules_version", -1)) != RULES_VERSION:
		return null
	var cfg := RuleConfig.from_dict(d.get("config", {}))
	var s := engine.new_game(int(d["seed"]), int(d["dealer"]), cfg, int(d.get("nagari_streak", 0)))
	for a in d.get("actions", []):
		var r := engine.apply(s, GameAction.from_dict(a))
		if not r.ok():
			return null
	return s


static func restore_json(text: String, engine: RuleEngine) -> GameState:
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return null
	return restore(json.data, engine)
