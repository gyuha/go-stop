# 실행 기록 — 바닥 흔들림 확장

실행 방식: 작업 규모가 작고 슬라이스들이 `Presenter`·`BoardView` 한 곳에 몰려 있어 워크플로 없이 메인 세션에서 직접, TDD(테스트 먼저)로 진행했다(비용이 더 적다).

## 슬라이스별 결과
- S1 판정 구조(한 수에 가장 센 하나, 고를 부른 사람 누구든, 고 횟수 비례) — ✅ 계획대로. 단, 같은 수 안에서 "고 선언 → 패 치기"가 이어질 때 낡은 고 횟수로 판정하는 오류를 테스트가 잡아 `_plan_shake` 가 이벤트를 따라가며 고 횟수를 갱신하도록 고침(계획에 없던 보정).
- S2 트리거 확장(피 가져오기·폭탄·뻑·상대 족보·판 종료, 총통 시작 종료) — ✅ 계획대로
- S3 설정 `floor_shake` + 메뉴 + 매치 전달 — ✅ 계획대로. 메뉴 팝업 행 7개도 화면 안에 들어감(캡처 확인)
- S4 진동 연동(`vibrate_fn` 주입, 20/40/80ms) — ✅ 계획대로
- S5 정리(충돌 테스트 교체, `check_all` C24·C27, 문서) — ⚠ `check_all` C24 의 최소 줄 수는 DoD 의 24가 아니라 필수 이름 개수(19)로 둠(기존 방식: 9개 이름 → 9). DoD 2번의 24 이상은 실제 출력으로 따로 확인.

## 계획과 달라진 점·현장 결정
- 쪽·따닥 등은 손이 아니라 **더미에서 뒤집은 카드**가 이벤트를 만들어서, 이벤트(SPECIAL) 바로 앞의 마지막 바닥 착지 이벤트에 흔들림을 붙였다. 싹쓸이도 같은 규칙(카드 먹는 이동은 건너뜀).
- `BoardView.move_card` 의 `shake` 인자를 bool → float(세기)로 바꿨다. `test_anim` 의 호출 한 줄을 맞춤.
- 테스트 이름을 `popup_shows_all_six_settings` → `all_seven_settings` 로 바꿔 `check_all` C27 도 같이 고침.
- 폭탄 더미 카드(폭탄 후 따라 나오는 가짜 패)를 칠 때는 카드가 바로 사라지는 기존 경로라 고 상태에서도 흔들지 않는다(예전과 동일, 이번 범위 밖).

## DoD 항목별 baseline → after
1. `task test` 의 `RESULT` failed=0 — `passed=401 failed=0` → `passed=418 failed=0` (회귀 방지용, 기준선에서 이미 통과)
2. `test_SHAKE_` PASS 수 ≥ 24 — `9` → `25` (전진 검사)
3. vibration/setting_off PASS ≥ 3줄 — `0` → `3`
4. 옛 `opponent_go_or_play_does_not_shake` 0줄 + `go_state_play_shakes_for_either_seat` 1줄 — `1, 0` → `0, 1`
5. `task check` 27/27 · `task selftest` ok — 기준선도 통과 → 그대로 통과 (회귀 방지용)
6. `render_check` `RENDER shots=19 errors=0` — 기준선도 통과 → 그대로 통과 (회귀 방지용)
7. 문서: 옛 문구 `1` → `0`, 새 앵커 `1` → `1`(짝 검사). `docs/07` 15·67·82행, `docs/08` 104행도 갱신
8. 사람이 실기기에서 확인(손맛·진동) — 사용자가 직접 확인했고 잘 된다고 알려 줌 (`not yet` → `confirmed`)

## 추가로 돌린 것
`task e2e`(10판) · `e2e-human`(3판) · `smoke`(6화면) · `sim`(2000판, 위반 0) 모두 통과.
