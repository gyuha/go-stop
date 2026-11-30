# RUN — 점수·고/스톱·박·나가리·정산

## 슬라이스별 결과
- S1 `core/scoring.gd`(광·고도리·단·열·띠·피, 국진 열/쌍피 반영) — ✅ as planned
- S2 고/스톱: `_finish_turn`에 점수 판정을 끼움, `GO`/`STOP`, 직전 고 점수 초과 시에만 재질문, 마지막 턴 자동 스톱 — ✅ as planned
- S3 `core/settlement.gd`(공식 전체, 피박·광박·멍박(옵션)·고박, 나가리 배수 3모드, 올인 `payout`) — ✅ as planned
- S4 판 종료: 스톱·소진·나가리, `next_game_params`, `first_pick_deck`/`dealer_for` — ⚠ 문서에 없는 규칙을 하나 정했다(아래)
- S5 `tests/test_scoring.gd`(15)·`test_settlement.gd`(27) — ✅ as planned

## DoD baseline → after
1. `RESULT`: `passed=58` → `passed=100 failed=0`
2. S13~S23 접두 종류: 0 → 11
3. 회귀 키워드 7종 PASS: 0 → 7종 모두(PASS 10줄)
4. `test_S22_all_in_cap`: 없음 → PASS
5. `GameState.result`에 승자·점수·배수 내역·지불액·나가리 여부: 없음 → `{type, winner, score, items, go_count, base, points, multipliers}` (지불액은 `Settlement.payout`이 점당 금액과 보유금을 받아 계산)

## 결정·발견
- **docs/03에 없던 규칙(`[중간]`)**: 고를 부른 뒤 점수가 늘지 못한 채 양쪽 패가 소진되면, 고를 부른 쪽(7점 이상 유지)이 이긴다. 문서의 "승자 없음 = 나가리"만 따르면 이미 7점 이상 낸 사람이 나가리를 맞아 고가 손해가 된다. `docs/03` 6절 표에 한 줄 추가했다.
- 총통·삼뻑은 고정 점수라 배수·박을 적용하지 않는다(`Settlement.fixed`). 옛 서버도 `점당 × 7`이었다.
- `Settlement.points`는 `kind`("stop"/"go_exhausted")만 달라지고 계산은 같다.
- 첫뻑 지불(`side_payments`)은 아직 정산 금액으로 바뀌지 않았다. 지갑을 아는 plan 8이 `Settlement.payout(score, point_value, payer_balance)`로 처리한다.
- 순진한 자동 진행 300판의 종료 사유: 스톱 293, 총통 7, 나가리 0. 판마다 최고 점수 중앙값 8. 나가리가 드물어 스캔형 테스트는 포기하고 나가리를 직접 만드는 결정적 테스트로 바꿨다. 이후 난이도 튜닝(plan 6의 NPC)과 경제 시뮬레이션에서 "순진한 플레이어의 스톱 비율이 매우 높다"는 점을 감안할 것.
- 회귀 가드로 고정한 옛 서버 버그: B1(5광 15), B2(고 배수), B3(흔들기 배수), B4(피박 경계·쌍피 환산), B5(나가리 0원), B6(고 이후 재질문), B7(선 결정 월 비교), B8(총통 보유자 승리, plan 3).
- 타입 추론: 상태 배열(Variant) 산술은 `var x: int = …`으로 명시해야 파싱된다.
