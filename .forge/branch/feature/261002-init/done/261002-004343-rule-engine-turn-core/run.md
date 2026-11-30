# RUN — 규칙 엔진 핵심: 분배·손패 내기·뒤집기·뻑·쪽·따닥·싹쓸이·보너스·국진

## 슬라이스별 결과
- S1 `RuleConfig`·`GameState`·`GameAction`·`GameEvent`·`PendingDecision`·`TurnContext`·`ApplyResult` — ✅ as planned
- S2 `RuleEngine.new_game/apply/pending_decision`, 매칭 0/1/2/3장, 보너스(분배·손패·뒤집기) — ✅ as planned
- S3 쪽·뻑·따닥·뻑 먹기·자뻑·싹쓸이·피 가져오기 — ✅ as planned
- S4 국진 선택(`kookjin_choice`) — ⚠ 카드 객체를 바꾸지 않고 상태에 선택값만 저장(카드는 공유 불변 객체이기 때문). 점수 계산(plan 4)이 이 값을 읽어야 한다
- S5 `tests/test_turn_core.gd` 25개 + `tests/support/deck_builder.gd`·`auto_play.gd` — ✅ as planned

## DoD baseline → after
1. `RESULT`: 이 계획 테스트 없음 → `passed=36 failed=0`
2. S01·S02·S03·S04·S05·S06·S09·S12 접두 종류: 0 → 8
3. `core`의 Node 상속: 0 → 0 (회귀 가드), `core/rule_engine.gd` 존재
4. `test_DET_same_actions_same_hash`: 없음 → PASS
5. `test_invalid_action_no_mutation`: 없음 → PASS (지문 불변 + 액션 로그 불변)

## 결정·발견
- 설계: 예약(reserved) 카드는 턴이 끝날 때까지 바닥에 남겨 두고 `_resolve_end`에서 한꺼번에 획득한다. 이 방식이어야 뒤집은 카드와의 쪽/뻑/따닥 판정이 서버와 같은 개수를 센다.
- 첫뻑·삼뻑 지불, 총통, 흔들기, 폭탄은 plan 3, 점수·고/스톱·정산·나가리는 plan 4. `_make_ppuk`와 `_finish_turn`이 확장 지점이다. 판이 끝나는 조건은 임시로 "다음 좌석의 손패가 없으면 exhausted"이다.
- 빌더의 `stock` 인자는 **첫 원소가 먼저 뒤집힌다**. 처음에 반대로 알고 테스트 2개를 잘못 썼다가 고쳤다(엔진은 정상).
- 더미 소모량은 보너스가 최대 2장이라 22장이면 항상 충분하다(20 뒤집기 + 보너스당 1장).
