# RUN — Observation·합법 수·스냅숏/리플레이·무작위 시뮬레이터

## 슬라이스별 결과
- S1 `core/observation.gd` + `RuleEngine.observe` — ✅ as planned (필드 화이트리스트 `PUBLIC_FIELDS`와 정확히 일치하는지 테스트로 강제)
- S2 `RuleEngine.legal_actions` — ✅ as planned (흔들기·폭탄 조합 포함. 4장 보유 시 폭탄 조합 4가지)
- S3 `core/snapshot.gd`(저장·복원, JSON 왕복) — ✅ as planned (⚠ `RuleConfig.from_dict`가 JSON의 실수→정수 복원을 하도록 고침)
- S4 `tests/support/invariants.gd`(7종)·`sim.gd`·`tests/simulate.gd` — ✅ as planned
- S5 `tests/test_simulator.gd` 21개 — ✅ as planned

## DoD baseline → after
1. 2000판 시뮬레이션: 스크립트 없음 → 종료코드 0, `SIM games=2000 finished=2000 unfinished=0 violations=0 max_actions=29`
2. `test_DET_replay|test_DET_resume|test_FAIR_observation` PASS 줄: 0 → **6** (계획은 `→ 3`이라 적었지만 `test_FAIR_observation`이 접두 패턴이라 FAIR 테스트 4개가 모두 잡힘. 세 이름이 모두 존재하는 의도는 충족. loop.md C4는 ≥1 ×3이라 영향 없음)
3. `func inv_` 개수: 파일 없음 → 7
4. `test_invariant_detects_missing_card`: 없음 → PASS (불변식이 가짜로 통과하지 않음)
5. `core`의 Node 상속: 0 → 0 (회귀 가드)

## 음성 테스트(불변식이 실제로 위반을 잡는지)
카드 사라짐·카드 중복·막다른 길(합법 수 없음)·액션 로그 훼손(결정론)·진행 초과·정보 누수(일부러 `observe`를 망가뜨린 `LeakyEngine`)·잘못된 머니 결과·불법 수를 내는 정책 — 각각 위반을 보고한다.

## 결정·발견
- 시뮬레이션 종료 사유(무작위 정책, 2000판): 스톱 1959 · 총통 37 · 삼뻑 4 · 나가리 0. 무작위 정책은 고/스톱도 무작위로 고르는데 거의 항상 스톱으로 끝난다. 즉 "나가리가 거의 안 난다"는 규칙 엔진의 성질이다. 경제 시뮬레이션(plan 6 이후)에서 고려할 것.
- 정보 은닉 검사는 "내가 못 보는 카드(상대 손패 한 장 ↔ 더미 한 장)를 맞바꿔도 관찰이 같다"로 구현했다. 필드 화이트리스트와 이중으로 막는다.
- `JSON.parse_string`은 실패하면 엔진 `ERROR`를 출력해 테스트 로그를 더럽히므로 `JSON.new().parse()`를 쓴다.
- 2000판이 약 4초. CI에서 `--games 2000`을 커밋마다 돌려도 부담이 없다.
