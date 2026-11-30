<!-- forge-slug: simulator-observation-replay -->
<!-- task: 5 -->
<!-- part: 5/9 -->
<!-- tdd: off -->
# Observation·합법 수·스냅숏/리플레이·무작위 시뮬레이터

## Goal / Non-goals
- Goal: 규칙 엔진을 **NPC와 이어하기가 안전하게 쓰도록** 완성한다. `observe`(정보 은닉), `legal_actions`, 스냅숏 직렬화와 액션 로그 복원, 헤드리스 무작위 시뮬레이터와 불변식 검사(`docs/09-testing-and-qa.md` 3절).
- Non-goals: NPC 전략(plan 6), 파일 저장·`user://` 입출력(plan 8), 화면.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고 문서: `docs/04-architecture.md` 3·4절, `docs/05-npc-ai.md` 5절(공정성), `docs/09-testing-and-qa.md` 3절(불변식 표)
- Definition of Done:
  1. `bash tests/gd.sh -s res://tests/simulate.gd -- --games 2000 --seed 20261002 --policy random` → 종료코드 0, 출력에 `SIM games=2000 finished=2000 unfinished=0 violations=0` (사전 상태: 스크립트 없음 → 실패)
  2. `bash tests/gd.sh -s res://tests/run_all.gd | grep -cE '^PASS.*::(test_DET_replay|test_DET_resume|test_FAIR_observation)'` → `3`
  3. 불변식 7종(카드 보존, 진행 보장, 합법 수 존재, 정보 은닉, 결정론, 이어하기, 머니 보존 = 정산 합 0 단 올인 상한 예외)이 시뮬레이터의 검사 함수 이름(`inv_card_conservation` 등)으로 각각 존재 — `grep -c 'func inv_' tests/support/invariants.gd` → `7`
  4. **시뮬레이터가 가짜로 통과하지 않음을 증명하는 음성 테스트**: 일부러 카드 한 장을 지운 상태에 `inv_card_conservation`이 위반을 보고한다 (`test_invariant_detects_missing_card` 통과)
  5. `grep -rlE 'extends +(Node|Control|CanvasItem|Node2D)' core | wc -l` → `0`

## Work slices
- [ ] S1. `core/observation.gd` + `RuleEngine.observe(state, seat)` — 내 손패, 바닥, 양쪽 획득패, 더미 **남은 장수**, 공개된 카드, 점수·고·흔들기·뻑 기록. **상대 손패·더미 순서 필드가 존재하지 않는다**(타입으로 강제) — completion criterion: `test_FAIR_observation`(필드 목록 단언 + 두 상태를 상대 손패만 바꿔도 observation이 동일)
- [ ] S2. `RuleEngine.legal_actions(state)` — 현재 결정에 대한 모든 합법 액션(손패 내기, 흔들기/폭탄 선택, 바닥 선택, 국진, 고/스톱). 판이 끝나지 않았다면 항상 비어 있지 않음 — completion criterion: `test_legal_actions_nonempty_until_end`, `test_legal_actions_all_apply_ok` 통과
- [ ] S3. `core/snapshot.gd` — `{version, rules_version, room, seed, dealer, nagari_streak, actions[]}` JSON 직렬화와 복원(시드로 재분배 후 액션 재적용, 연출 생략). 아무 지점에서 저장·복원한 결과가 무중단 진행 결과와 같다 — completion criterion: `test_DET_replay`, `test_DET_resume` 통과 (depends: S1)
- [ ] S4. `tests/support/invariants.gd`(불변식 7종) + `tests/simulate.gd`(인자 `--games N --seed S --policy random`, 한 판 액션 수 ≤ 100 보장, 위반 시 판 시드와 마지막 액션 10개를 출력하고 종료코드 1) — completion criterion: DoD 1, 3 (depends: S2, S3)
- [ ] S5. `tests/test_simulator.gd` — 음성 테스트(DoD 4)와 소규모 시뮬레이션(200판) 회귀 — completion criterion: DoD 4 (depends: S4)
