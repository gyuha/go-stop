# RUN — NPC AI L1~L3와 PlayerController 인터페이스

## 슬라이스별 결과
- S1 `core/player_controller.gd`, `ai/npc_controller.gd`(레벨·시드 RNG, `level_for_room`) — ✅ as planned (⚠ 계획은 `ai/human_controller_stub`을 만들지 않기로 했고 그대로 지켰다)
- S2 L1 — ✅ as planned
- S3 L2: `ai/heuristic.gd` + `data/ai_weights.json`, 고/스톱 규칙표, 국진 평가 — ✅ as planned
- S4 L3: 미공개 카드 집합 기대값, 고/스톱 EV — ⚠ **그대로는 L2보다 약했다.** 튜닝했고 아래에 기록
- S5 `tests/ai_bench.gd`·`simulate.gd --policy npc:*`·`tests/test_ai.gd`(22개) — ✅ as planned

## DoD baseline → after
1. `ai_bench` 서열: 스크립트 없음 → `LADDER L2>L1 ok mean=+7.460`, `LADDER L3>L2 ok mean=+0.828`, `BENCH ok` (2000판×좌석 교대, 시드 7)
2. `ai/`의 `GameState` 참조: 0 → 0, `ai/npc_controller.gd` 존재
3. `test_AI_deterministic` PASS: 없음 → PASS
4. `simulate.gd --policy npc:L3` 1000판: → `violations=0` (합법 수 위반 0)
5. L3 결정 시간: → `AI_TIMING L3 p95_ms=0.77` (< 100)
6. `failed=0`: 사전 121 → 143 통과

## L3 튜닝 기록 (중요)
- 처음 L3(뒤집기 기대값 + 고/스톱 EV 전부 켬)는 **L2보다 약했다**: 2000판에서 `L3>L2 = -0.671`. 300판으로 먼저 돌렸을 때는 `+0.525`가 나와 통과처럼 보였는데 **노이즈**였다. 판 수가 적은 벤치로 합격 판정을 하지 말 것(점수 표준편차가 커서 2000판×2 에서도 오차가 약 ±0.2).
- 구성요소 분리 측정(2000판, 시드 7):
  - 둘 다 끔: -0.14(= L2와 같은 전략이라 노이즈 수준)
  - 뒤집기 기대값만: -1.10 / 고·스톱 EV만: **+0.36**
  - 뒤집기 안: `opp_chance`(상대가 가져갈 위험 패널티)는 이득(약 +0.6~0.9), **쪽(jjok) 보너스 항은 해로움**(끄면 -1.1 → -0.14).
- 최종 가중치(`data/ai_weights.json`): `w_jjok=0, w_ppuk=1, w_ddadak=1, w_const=0, opp_chance=1, l3_go_ev=1`. 튜닝 시드 7에서 `+0.828`, 검증 시드 99에서 `+0.784`로 둘 다 양수.
- 해석은 `[낮음]`: 쪽 확률을 낙관적으로 잡아 "일부러 안 맞는 패를 내는" 쪽으로 기울인 것으로 추정하지만 원인을 증명하지는 못했다. `w_const=0`(뒤집기 평균 이득을 일반 수에는 더하지 않음)이 더 좋았던 이유도 불명이다. 폭탄·더미에는 평균 뒤집기 이득이 더해지므로 L3는 더미를 상대적으로 빨리 낸다.
- 이 서열 검증은 **L2·L3 격차가 작다(약 +0.8점, 한 판 평균 점수의 10%)**. 사람이 체감하는 L3의 강함은 이 수치로 보장되지 않는다. 사람 테스트(L1 승률 60~70%, L3 40~50% `[낮음]`)는 이 루프의 완료 조건이 아니다.

## 결정·발견
- **합법 수 생성을 `Observation.legal_actions()`로 옮겼다**(엔진의 `legal_actions`가 이를 호출). NPC가 `GameState` 없이 합법 수를 얻어야 공정성 가드(`ai/`에 GameState 참조 0)가 성립하기 때문이다.
- `Scoring`에 카드 배열 기반 `tally_cards`/`score_cards`를 열어 AI가 "이 카드를 먹으면 점수가 몇 오르는가"를 관찰만으로 계산한다.
- **`tests/gd.sh` 워치독 버그 2건을 잡았다**: ① 스크립트에 컴파일 오류가 있으면 `SceneTree`가 `quit()` 없이 살아남아 CI가 영원히 매달린다 → `GD_TIMEOUT`(기본 900초) 워치독 추가(종료 코드 137). ② 첫 구현의 감시용 `sleep`이 stdout 파이프를 붙잡아 `| tail` 같은 파이프에서 godot이 끝나도 최대 900초 대기했다 → `trap`으로 정리하고 fd를 닫음. 둘 다 재현 후 수정·확인했다.
- 돌연변이 확인: 가중치를 일부러 망가뜨리면 AI 행동 테스트 3개가 실패하고, 복원하면 모두 통과한다(테스트가 AI 판단에 민감함).
- 변경 후에도 무작위 시뮬레이션 2000판 `violations=0`, 린트 `files=34 errors=0`.
