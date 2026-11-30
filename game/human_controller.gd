class_name HumanController
extends PlayerController
## 사람: UI 가 결정을 요청받고(requested) 입력을 submit 으로 돌려준다.

signal requested(observation: Observation, pending: PendingDecision, legal: Array)
signal submitted(action: GameAction)


func is_human() -> bool:
	return true


func decide(observation: Observation, pending: PendingDecision) -> GameAction:
	requested.emit(observation, pending, observation.legal_actions())
	var action: GameAction = await submitted
	return action


func submit(action: GameAction) -> void:
	submitted.emit(action)
