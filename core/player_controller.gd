class_name PlayerController
extends RefCounted
## 사람과 NPC 가 같은 방식으로 엔진에 결정을 낸다(docs/04-architecture.md 3.3절).
## decide 는 코루틴일 수 있다(사람은 UI 입력을 기다린다). 호출자는 await 한다.


func decide(_observation: Observation, _pending: PendingDecision) -> GameAction:
	return null


func is_human() -> bool:
	return false
