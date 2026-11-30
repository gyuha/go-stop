<!-- forge-slug: rule-engine-special-moves -->
<!-- task: 3 -->
<!-- part: 3/9 -->
<!-- tdd: off -->
# 규칙 엔진 특수 수: 흔들기·폭탄·총통·바닥 4장·첫뻑·삼뻑

## Goal / Non-goals
- Goal: `docs/03-game-rules.md` 2.3·3.3·3.4절의 특수 수를 구현한다. 시나리오 S07, S08, S10, S11과 S03(첫뻑·삼뻑)을 통과시킨다.
- Non-goals: 점수·정산(plan 4)의 배수 계산 자체. 이 계획은 흔들기 횟수·폭탄 횟수·첫뻑 지불 점수·즉시 승리 사유를 **상태에 기록**하기만 한다. 연뻑 옵션 구현(기본 off 필드만 둠).

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고 문서: `docs/03-game-rules.md` 2.3, 3.3, 3.4절. **기존 서버 버그 B8(총통 승자가 현재 턴 플레이어로 처리됨)을 반복하지 않는다**
- Definition of Done:
  1. `bash tests/gd.sh -s res://tests/run_all.gd | tail -1` → `RESULT passed=N failed=0`
  2. `bash tests/gd.sh -s res://tests/run_all.gd | grep '^PASS' | grep -oE 'test_S(07|08|10|11)_' | sort -u | wc -l` → `4` (사전 상태: 0)
  3. `bash tests/gd.sh -s res://tests/run_all.gd | grep -c '^PASS.*test_S03_.*\(first\|three\)'` → `2` 이상 (첫뻑, 삼뻑)
  4. 총통 시나리오는 **NPC 좌석(선이 아닌 쪽)이 총통일 때 그 좌석이 승자**임을 단언하는 테스트가 있다 (`test_S10_chongtong_owner_wins_not_dealer` 통과)
  5. `grep -rn '\.shuffle()\|randi()\|randf()' core | wc -l` → `0`

## Work slices
- [ ] S1. 흔들기: 손패 같은 월 3장 + 바닥에 그 월 0장일 때만 `DeclareShake` 합법. 선언 시 `shake_count` 증가, 이벤트 방출 — completion criterion: `test_S07_shake_*` 통과(3장 미보유 시 선언 불가 포함)
- [ ] S2. 폭탄: 손패 같은 월 3장 + 바닥 1장일 때 3장을 한 번에 내 4장 획득, 상대 피 1장, `bomb_count`·흔들기 +1, 손에 폭탄 더미 카드 2장 추가. 더미 카드를 내는 턴은 손패 없이 뒤집기만 — completion criterion: `test_S08_bomb_*` 통과 (depends: S1)
- [ ] S3. 총통: 분배 직후 손패 같은 월 4장 → 그 좌석 즉시 승리(기본 7점). 바닥 같은 월 4장 → `RuleConfig.floor_four_of_kind` 기본 `redeal`로 재분배(시드에서 파생해 결정론 유지), `dealerWins`는 옵션 — completion criterion: `test_S10_*`, `test_S11_*` 통과
- [ ] S4. 첫뻑: 자기 첫 턴의 뻑이면 상대에게 `first_ppuk_pay_score`(기본 7)를 즉시 지불하도록 **정산 요청 이벤트**를 방출(실제 머니 이동은 plan 4). 삼뻑: 한 판에 같은 좌석이 3번 뻑하면 `three_ppuk_wins` 기본 on으로 즉시 승리 — completion criterion: `test_S03_first_ppuk_*`, `test_S03_three_ppuk_*` 통과 (depends: S1)
- [ ] S5. `tests/test_special_moves.gd` — 위 시나리오를 고정 덱으로 작성(plan 2의 `tests/support/deck_builder.gd` 재사용) — completion criterion: DoD 1~5 (depends: S2, S3, S4)
