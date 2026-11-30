# RUN — 판 시작 분배 애니메이션

## 정직하게 적어 둘 것
- 이번 작업은 **구현을 먼저 하고 loop.md(정지 조건)를 나중에 적었다.** 정지 조건 7개는 구현 중에 검증하던 것들과 같지만, 사전에 못 박은 것은 아니다. 대신 변이 확인으로 검사가 실제로 잡는지 보았다.

## 슬라이스별 결과
- S1 `BoardView.begin_deal(seat)`(빈 판, 더미 50장)·`deal(state)`: 선이 아닌 쪽 5 → 바닥 4 → 선 5 를 두 번. 카드는 `DEAL_STAGGER` 0.05초 간격으로 더미에서 날아가(`DEAL_FLIGHT` 0.28초, 번짐 90px 이 점점 풀림) 착지하면 블러 해제·내 패는 앞면·상대 손패는 숨김. 상대 손패는 보이지 않는 구역이라 화면 위(`OPP_HAND_FLY_TO`)로 날려 보낸다. 시작 때 바닥의 보너스 패는 `move_card` 로 선이 가져가고 채움 카드는 더미에서 바닥으로 — 엔진이 이미 반영한 최종 상태를 이어 보여 준다. 합계 약 1.7초(speed 1) — ✅
- S2 `MatchScreen.setup` 이 새 판이고 `speed>0`·트리 안이면 빈 판에서 시작해 `_deal_then_run()` 으로 분배 뒤에 `match_controller.run()`. 이어하기(state 지정)·`speed 0`·트리 밖은 지금처럼 곧바로. 탭은 기존 `presenter.skip()`(→`board.finish_animations()`)로 분배도 끝내고 끝나면 속도를 되돌린다. 분배 소리 `snd_card_up` 을 카드 3장에 한 번 — ✅
- S3 렌더 `10_deal`, `ev_c23`(+자체 시험), docs/07, README·Taskfile, 변이 — ✅

## 발견
- 처음 테스트 한 건이 실패했다: 보너스 패가 깔린 시드에서 분배 뒤 보너스 가져가기·채우기 이동은 앞 이동이 끝나야 다음이 만들어져(연쇄) 한 번의 `step_anim` 으로는 끝까지 못 간다. 테스트가 여러 번 진행하도록 고쳤고, 보너스 시드가 실제로 있는지도 단언한다.
- 탭 건너뛰기용으로 따로 둔 `dealing` 분기가 기존 `presenter.skip()` 과 같은 효과라 변이(분기 제거)가 아무 테스트도 안 깨뜨렸다 → 중복 분기를 지우고 기존 경로만 쓰게 했다. 속도 복원 줄의 변이는 `screen_tap_skips_dealing` 이 잡는다.
- 눈으로 확인(`10_deal`): 도중 프레임에 위로 날아가는 번진 상대 카드, 더미에서 막 나온 카드, 일부만 놓인 내 손패와 바닥.

## DoD 결과 (loop.md C1~C7)
1. `--self-test` → `SELFTEST ok`, `check_all` → `ALL CHECKS PASS (23/23)`, ev_c1~c22 유지(총 23)
2. `test_DEAL_` 10개(필수 이름 10종). 시드 5·6·7·8과 보너스 시드 모두 분배 뒤 카드 위치가 상태와 일치, 더미 장수 일치
3. 렌더 `RENDER shots=15 errors=0`. 측정: 손패 구역 시작 0.00 → 도중 0.09 → 끝 0.21, 바닥 도중 0.03 → 끝 0.07, 번진 카드 5장
4. `core/ai` diff 0줄. E2E·시뮬레이션 등 기존 검사 통과(전체 검증 안)

## 변이 확인
| 변이 | 잡은 검사 |
|---|---|
| 간격 0(전부 동시에) | `cards_leave_deck_one_by_one_with_blur` |
| 비행 중 블러 제거 | 같은 테스트 |
| 선 먼저 분배 | `order_packs_of_five_floor_four` 외 2건 |
| 새 판도 곧바로 놓기 | `screen_deals_before_first_turn`, `screen_tap_skips_dealing` |
| 내 카드 앞면 전환 제거 | `my_cards_face_up_and_opponent_hidden_after_landing` |
| 속도 복원 제거 | `screen_tap_skips_dealing` |

## 남은 한계
- 렌더 검사의 "일부만 차 있다"는 구간(80% 이하, 0.02 이상)이 넓다. 정확한 장수는 보드 테스트가 본다.
- 분배 길이 1.7초는 체감으로 정했다(설정의 연출 속도를 따름). 끄는 설정은 범위 밖.
- 분배 소리는 기존 `snd_card_up` 을 재사용했다.
