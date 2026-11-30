# RUN — 규칙 엔진 특수 수: 흔들기·폭탄·총통·바닥 4장·첫뻑·삼뻑

## 슬라이스별 결과
- S1 흔들기(`DECLARE_SHAKE`, `can_shake`) — ✅ as planned
- S2 폭탄(`PLAY_BOMB`, `can_bomb`), 폭탄 더미 카드 2장(`Card.make_bomb_dummy`), `PLAY_BOMB_DUMMY` — ✅ as planned (⚠ 더미를 `PLAY_CARD`로 내도 같은 동작으로 받아 준다. UI가 둘 중 편한 쪽을 쓰게)
- S3 손패 총통(보유 좌석 승리)·바닥 4장(기본 재분배, `dealerWins` 옵션) — ✅ as planned
- S4 첫뻑 즉시 지불 요청(`side_payments`), 삼뻑 즉시 승리 — ✅ as planned
- S5 `tests/test_special_moves.gd` 22개 — ✅ as planned

## DoD baseline → after
1. `RESULT`: `passed=36` → `passed=58 failed=0`
2. S07·S08·S10·S11 접두 종류: 0 → 4
3. `test_S03_*first*|*three*` PASS 줄: 0 → 5 (첫뻑 3 + 삼뻑 2)
4. `test_S10_chongtong_owner_wins_not_dealer` PASS: 없음 → PASS (기존 서버 B8 회귀 가드)
5. 금지 패턴(core): 0 → 0 (회귀 가드)

## 결정·발견
- **폭탄/흔들기 카운트**: 폭탄은 `bomb_count`만 올리고 `shake_count`는 올리지 않는다. 정산(plan 4)이 `2^(흔들기+폭탄)`으로 합산한다. 옛 서버는 폭탄 때 shake도 올렸지만 문서 5.1 공식은 합산이라 이중 계산을 피했다.
- **폭탄 더미 카드 id**: 좌석 0은 100,101,…, 좌석 1은 1100,1101,… 로 겹치지 않게 했다. `GameState.card_count_total()`은 더미를 세지 않는다(실제 패 50장 기준). plan 5의 카드 보존 불변식은 이 함수를 쓰면 된다.
- **재분배**: 시도 0은 라벨 `deal`(기존 시드 결과 유지), 1 이상은 `deal<N>`으로 파생. 재분배 횟수는 `redeal_count`.
- **손패 총통 동시 보유**: 선(dealer)부터 순서대로 보아 먼저 걸린 좌석이 승리한다. 양쪽 동시 보유는 확률이 무시할 수준(약 0.05%)이라 별도 규칙을 두지 않았다.
- **첫뻑 지불 방향 `[낮음]`**: 문서(03 §3.3)와 옛 서버 모두 "뻑을 낸 사람이 상대에게서 받는다"로 읽힌다(`giveAward(현재 플레이어, …)`). 실제 주류 맞고 규칙과 일치하는지는 확인하지 못했다. 방향은 `side_payments`의 `from/to`로만 정해지므로 바꾸려면 `_make_ppuk` 한 곳이다.
- **픽스처 실수 2건**(엔진은 정상): 필러 손패가 우연히 같은 월 4장을 이뤘고, 더미가 모자랐다. 테스트 필러는 같은 월 3장 이하로 고를 것.
