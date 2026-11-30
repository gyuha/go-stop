# RUN — 조건부 바닥 흔들림

## 정직하게 적어 둘 것
- 이번에도 **구현을 먼저 하고 loop.md 를 나중에 적었다**(정지 조건은 구현 중 검증하던 것과 같음). 변이 확인으로 검사가 실제로 잡는지 보았다.

## 슬라이스별 결과
- S1 `BoardView`: 손패→바닥 착지마다 무조건 나던 `_shake()` 를 없애고 공개 `shake_floor(strength)` 로 바꿈(세기 `GO_SHAKE` 1.0 / `COMBO_SHAKE` 2.0, 횟수 `shake_count`), `move_card(id, zone, seat, shake=false)` 가 true 면 그 카드가 닿는 순간 흔든다(연출이 없으면 즉시) — ✅
- S2 `Presenter`: 좌석별 고 횟수(`GO` 이벤트)와 직전 점수 항목을 기억. ① 내가 손패를 바닥에 칠 때 내 고 횟수 > 0 이면 흔들며 이동 ② 내 `SCORE` 이벤트에서 `kwang/godori/hong/cheong/cho` 가 직전보다 커지면 흔든다. `prime(state)` 로 시작 상태(이어하기 포함)를 기억하고 `MatchScreen.setup` 이 호출 — ✅
- S3 `ev_c24`(+자체 시험), docs/07(착지 표에서 흔들림 제거, "바닥 흔들림은 특별한 때만" 단락), README·Taskfile, 변이 — ✅

## 발견
- 처음엔 고 상태 테스트가 안 났다: 즉시 모드에서는 비행 연출이 없어 착지 콜백(흔들림)이 실행되지 않았다 → 연출이 없을 때도 바로 흔들도록(횟수만 셈) 고쳤다.
- **러너 허점이 또 가렸다**: 화면이 `prime` 을 호출하는지 보는 테스트가 `_items[0]["godori"]` 접근 오류(SCRIPT ERROR)로 끝나 변이(호출 제거)에도 PASS 였다. `.get("godori", 0)` 으로 바꿔 진짜 단언이 실패하게 했다. 테스트 도중 스크립트 오류를 실패로 세지 않는 러너 문제는 전적·선택 화면 작업에서도 만났다 — 별도로 고치길 권한다.
- 변이 실행 중 `git checkout game/match_screen.gd` 로 복구하다 미커밋 `prime` 호출까지 되돌렸다. 바로 다시 넣었고, 이후 변이는 파일 백업으로 복구한다.

## DoD 결과 (loop.md C1~C5)
1. `--self-test` → `SELFTEST ok`, `check_all` → `ALL CHECKS PASS (24/24)`, ev_c1~c23 유지(총 24)
2. `test_SHAKE_` 9개 + `test_ANIM_shake_only_when_asked`; `test_ANIM_slam_impact` 는 이제 평범한 한 수에 흔들림이 없음(보드 위치 불변, `shake_count 0`)을 확인
3. 실제 엔진 시나리오: 고도리 두 장을 가진 채 8월 광으로 새를 맞춰 먹으면 흔들리고, 같은 수가 족보가 안 되면 흔들리지 않음
4. `core/ai` diff 0줄

## 변이 확인
| 변이 | 잡은 테스트 |
|---|---|
| 내가 칠 때마다 흔들기(옛 동작) | `ordinary_play_does_not_shake` 외 2건 |
| 고 상태 조건 제거(항상 안 흔듦) | `my_play_in_go_state_shakes`, `primed_state…` |
| 족보가 "새로" 생길 때가 아니라 있을 때마다 | `new_combo_shakes_once`, `primed_state…` |
| 상대 족보에도 흔들기 | `other_items_or_opponent_combo_do_not_shake` |
| 화면이 `prime` 호출 안 함 | `screen_primes_presenter_from_state` |

## 남은 한계
- 흔들림은 노드 값(`shake_count`, 위치)으로 확인한다. 실제 창에서 흔들리는 프레임을 잡는 렌더 검사는 하지 않았다.
- 조건에 상대 좌석은 넣지 않았다("내가 칠 때"). 필요하면 좌석 비교 한 줄을 바꾸면 된다.
- 쪽·뻑·따닥·폭탄·싹쓸이 같은 특수 이벤트는 흔들지 않는다(요청한 예시는 고도리·홍단·청단·고 상태). 넣을지 정해 주면 `SPECIAL` 이벤트에 한 줄이다.
