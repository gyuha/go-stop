<!-- forge-slug: npc-ai-l1-l3 -->
<!-- task: 6 -->
<!-- part: 6/9 -->
<!-- tdd: off -->
# NPC AI L1~L3와 PlayerController 인터페이스

## Goal / Non-goals
- Goal: `docs/05-npc-ai.md`의 L1(실수 섞인 무작위), L2(휴리스틱 평가), L3(미공개 카드 기대값)를 구현하고, 사람과 NPC가 같은 `PlayerController` 인터페이스를 쓰게 한다.
- Non-goals: L4(결정화 몬테카를로), 화면의 생각 연출(plan 7), 레벨별 NPC 얼굴·이름(plan 8).

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고 문서: `docs/05-npc-ai.md` 전체, `docs/04-architecture.md` 3.3절(턴 루프), `docs/06-economy-and-ads.md` 1.2절(방↔레벨 매핑)
- Definition of Done:
  1. `bash tests/gd.sh -s res://tests/ai_bench.gd -- --games 2000 --seed 7` → 종료코드 0, 출력에 `LADDER L2>L1 ok`, `LADDER L3>L2 ok`, `BENCH ok` (사전 상태: 스크립트 없음 → 실패). 정의: 같은 시드의 같은 패를 좌석을 바꿔 두 번씩 두어, 상위 레벨의 **평균 정산 점수 차 > 0**
  2. **AI가 치팅하지 않음**: NPC는 `Observation`만 받는다. `grep -rn 'GameState' ai | grep -v 'preload\|#' | wc -l` → `0` (AI 폴더가 GameState를 직접 참조하지 않음). 동시에 `ls ai/npc_controller.gd` 성공
  3. 레벨별 같은 시드·같은 관찰이면 같은 수 (`test_AI_deterministic` 통과)
  4. AI가 고른 액션은 항상 `legal_actions`에 포함 — 시뮬레이터 1000판에서 위반 0 (`bash tests/gd.sh -s res://tests/simulate.gd -- --games 1000 --seed 5 --policy npc:L3` → `violations=0`)
  5. 성능: `bash tests/gd.sh -s res://tests/ai_bench.gd -- --timing` → `AI_TIMING L3 p95_ms=X` 이고 X < 100 (PC 기준)
  6. `bash tests/gd.sh -s res://tests/run_all.gd | tail -1` → `failed=0`

## Work slices
- [ ] S1. `core/player_controller.gd`(`decide(observation, pending) -> Action` 인터페이스), `ai/npc_controller.gd`(레벨 선택, 시드 파생 RNG), `ai/human_controller_stub`은 만들지 않는다(사람은 plan 7) — completion criterion: `test_AI_controller_interface`
- [ ] S2. L1: 맞는 패가 있으면 그중 무작위, 없으면 무작위, 30% 실수, 8점 이상 50% 고, 국진 무작위 — completion criterion: `test_AI_L1_*` 통과 (depends: S1)
- [ ] S3. L2: `ai/heuristic.gd`의 평가 함수(05문서 3.1절 가중치. 가중치는 `data/ai_weights.json`으로 분리), 고/스톱 규칙표(4절), 국진 평가 — completion criterion: `test_AI_L2_*` 통과 (depends: S1)
- [ ] S4. L3: 미공개 카드 집합 `U` 계산(내 손패·바닥·양쪽 획득패 제외), 뻑·쪽 확률 기대값을 평가에 반영 — completion criterion: `test_AI_L3_*` 통과 (depends: S3)
- [ ] S5. `tests/ai_bench.gd`(`--games N --seed S` 서열 검사, `--timing` p95 측정), `tests/simulate.gd`에 `--policy npc:L1|L2|L3|mixed` 추가, `tests/test_ai.gd` — completion criterion: DoD 1~6 (depends: S2, S3, S4)
