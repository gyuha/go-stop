<!-- forge-slug: floor-shake-expansion -->
<!-- task: 3 -->
<!-- tdd: on -->
# 바닥 흔들림 확장 (고 상태·피 가져오기·뻑·종료, 나와 상대 모두, 진동 연동)

## Goal / Non-goals
- Goal: 바닥 흔들림을 "내가 일으킨 일"에서 **나와 상대 모두**가 일으킨 일로 넓히고, 아래 표의 상황마다 세기를 달리해 흔든다. 진동 설정을 처음으로 실제 진동에 연결하고, "바닥 흔들림" 켜짐/꺼짐 설정을 추가한다.
- Non-goals: 사운드·배너·카드 이동 연출 변경, 규칙·점수 변경, 흔들림 거리(5px)·지속시간(0.03/0.04/0.04초) 자체 조정, 새 효과음, 고 외치는 순간(GO 배너) 흔들림.

### 정한 규칙 (그릴링 결과)
| 상황 | 세기 | 시점 | 누가 |
|---|---|---|---|
| 고 상태에서 패를 칠 때 | 1.0 + 0.25 × (고 횟수 − 1), 최대 2.0 | 그 카드가 바닥에 닿는 순간 | 고를 부른 사람이 나든 상대든, 그 사람이 칠 때마다 |
| 피 가져오기 이벤트(쪽·따닥·뻑 먹기·자뻑·싹쓸이) | 2.0 | 이벤트를 만든 카드가 바닥에 닿는 순간 | 나·상대 |
| 폭탄 | 3.0 | 낸 3장 중 마지막 장이 닿는 순간 | 나·상대 |
| 뻑 발생 | 1.0 | 뻑을 만든 카드가 닿는 순간 | 나·상대 |
| 족보 완성(고도리·홍단·청단·초단·광이 새로 생기거나 늘 때) | 2.0 | 점수가 갱신되는 순간(지금과 같음) | **나·상대**(지금은 나만) |
| 판 종료(스톱·총통·삼뻑·손패 소진·나가리) | 3.0 | 종료 이벤트 순간. 종료 다이얼로그가 있으면 그 직전 | 나·상대 |

- **가져올 피가 0장이어도** 이벤트가 발생하면 흔든다(배너 기준과 같음). 싹쓸이는 바닥에 마지막으로 닿은 카드를 이벤트를 만든 카드로 본다.
- **겹치면** 한 수(= `Presenter.play` 한 번)에서 조건이 여럿 걸려도 **가장 센 하나만, 그 조건이 일어난 시점에 한 번** 흔든다(동률이면 먼저 일어난 것). 폭탄 3장이 연달아 닿아도 한 번.
- **총통(시작 즉시 종료)** 은 재생할 이벤트가 없으므로 `MatchScreen` 이 종료 다이얼로그를 띄우기 직전에 한 번(3.0) 흔든다.
- **진동**: 흔들 때마다 같이 울린다. 세기 1.0 → 20ms, 2.0 → 40ms, 3.0 → 80ms (그 사이 값은 보간). 설정 "진동 켜짐"일 때만.
- **설정**: 메뉴 설정에 "바닥 흔들림 켜짐/꺼짐" 추가(키 `floor_shake`, 기본 켜짐). 끄면 화면은 안 흔들리고 진동은 별개 설정이라 그대로 울린다. 기존 저장 프로필은 `_fill_defaults` 로 켜짐이 채워진다.
- 이전 결정("상대 흔들림 없음", `docs/07-ui-ux-and-assets.md` 97행·`test_SHAKE_opponent_go_or_play_does_not_shake`)은 이 계획이 **뒤집는다.**

## Source of truth
- Glossary terms: 바닥 흔들림, 흔들기, 고 상태 in .forge/CONTEXT.md
- Related ADRs: none (되돌리기 쉬워 ADR 기준 미충족)
- 참고: `game/views/board_view.gd`(`shake_floor`, `move_card`, `GO_SHAKE`/`COMBO_SHAKE`), `game/presenter.gd`(`_handle`, `_go`, `_combo_completed`), `game/match_screen.gd`, `services/wallet_service.gd`(`DEFAULT_SETTINGS`), `game/popups/menu_popup.gd`(`CHOICES`), `tests/test_floor_shake.gd`, `tests/check_all.sh`(`ev_c24` + 자체 시험 315~319행)
- Definition of Done: 아래 "완료 정의" 참고

## Work slices
- [ ] S1. 판정 구조: `Presenter.play` 가 이벤트 목록을 앞서 훑어 조건별 세기를 모으고, 한 수에 가장 센 하나만 그 시점에 `BoardView.shake_floor(strength)` 로 흔든다. `BoardView` 는 흔든 세기를 `shake_log` 에 쌓고(테스트용), 진동 호출은 주입 가능한 `vibrate_fn`(기본 `Input.vibrate_handheld`)으로 둔다. 고 상태는 **고를 부른 사람이 누구든** 판정하고 세기는 고 횟수에 비례한다. 기존 "내가 칠 때만" 조건을 없앤다 — completion criterion: `test_SHAKE_go_state_play_shakes_for_either_seat`, `test_SHAKE_go_strength_scales_with_go_count`, `test_SHAKE_one_shake_per_play_strongest_wins` PASS
- [ ] S2. 트리거 확장(depends: S1): 피 가져오기 이벤트(쪽·따닥·뻑 먹기·자뻑·싹쓸이)·폭탄·뻑·상대 족보 완성·판 종료(총통 시작 종료 포함)에 위 표의 세기를 건다. 이벤트를 만든 카드가 바닥에 닿는 순간에 맞춘다 — completion criterion: `test_SHAKE_steal_event_*`(이벤트 종류별), `test_SHAKE_bomb_*`, `test_SHAKE_ppuk_*`, `test_SHAKE_opponent_combo_shakes`, `test_SHAKE_game_end_*` PASS
- [ ] S3. 설정(depends: S1): `floor_shake` 를 `DEFAULT_SETTINGS`·`MenuPopup.CHOICES`에 추가하고 `MatchScreen` 이 매치 시작·설정 변경 시 `BoardView` 에 전달한다. 설정 행이 7개가 돼도 메뉴 팝업이 화면 안에 들어가야 한다 — completion criterion: `test_SHAKE_setting_off_disables_visual_shake`, `test_MENUSET_*`(7개 항목으로 갱신) PASS, `bash tests/render_check.sh` → `errors=0`
- [ ] S4. 진동 연동(depends: S1): 흔들 때 세기별 길이로 `vibrate_fn` 을 호출한다. 진동 설정이 꺼짐이면 호출하지 않는다 — completion criterion: `test_SHAKE_vibration_follows_strength`, `test_SHAKE_vibration_off_does_not_vibrate` PASS
- [ ] S5. 정리(depends: S2·S3·S4): 이 계획이 뒤집는 기존 테스트(`opponent_go_or_play_does_not_shake`, `other_items_or_opponent_combo_do_not_shake`)를 새 규칙에 맞게 바꾸고, `tests/check_all.sh` 의 `ev_c24` 필수 이름 목록·줄 수와 자체 시험(315~319행)을 새 테스트 이름에 맞추고, 문서 4곳을 고친다 — completion criterion: 아래 DoD 5~7

## 완료 정의 (DoD)
각 명령은 작성 시점에 한 번 돌려 사전 상태를 확인했다.

1. `task test | grep -E '^RESULT'` → `failed=0`.
   - 사전 상태: `passed=401 failed=0`. **회귀 방지용이라 이미 통과한다**(새 규칙 때문에 일부 기존 테스트를 바꾸는 S5가 끝나도 0이어야 함).
2. `task test | grep -cE '^PASS .*::test_SHAKE_'` → `≥ 24`.
   - 사전 상태: `9`. 새 시험(S1 3 + S2 5 이상 + S3 1 + S4 2 + 교체분) 기준이며 앞으로 가야 하는 **전진 검사**다.
3. `task test | grep -E '^PASS .*::test_SHAKE_(vibration|setting_off)'` → 3줄 이상(`vibration_follows_strength`, `vibration_off_does_not_vibrate`, `setting_off_disables_visual_shake`).
   - 사전 상태: 0줄. 전진 검사. 진동은 호출 여부(문자열)가 아니라 **주입한 `vibrate_fn` 이 실제 받은 길이**를 검사한다.
4. `task test | grep -cE '^PASS .*::test_SHAKE_opponent_go_or_play_does_not_shake'` → `0`, 그리고 같은 출력에서 `grep -cE '^PASS .*::test_SHAKE_go_state_play_shakes_for_either_seat'` → `1`.
   - 사전 상태: 앞의 것 `1`, 뒤의 것 `0`. **음성 검사 단독은 명령이 깨져도 0이 나오므로** 양성 검사와 짝으로 둔다.
5. `task check` → `ALL CHECKS PASS (27/27)`, `task selftest` → `SELFTEST ok`.
   - 사전 상태: 둘 다 통과. 회귀 방지용이다. 단 `ev_c24` 가 새 테스트 이름을 요구하도록 바뀐 뒤에도 통과해야 한다(S5).
6. `bash tests/render_check.sh | tail -1` → `RENDER shots=19 errors=0`.
   - 사전 상태: 같음. 회귀 방지용(메뉴 설정 행이 7개가 돼도 팝업이 화면 안).
7. 문서 위치를 모두 갱신한다: `grep -c '상대의 족보·고로는 흔들리지 않고' docs/07-ui-ux-and-assets.md` → `0` **그리고** `grep -c '바닥 흔들림은 특별한 때만' docs/07-ui-ux-and-assets.md` → `1`. 설정 개수·접근성을 적은 `docs/07-ui-ux-and-assets.md` 15·67·82행의 "6개" 표기와 "진동은 끌 수 있습니다" 문장, `docs/08-roadmap.md` 104행의 "진동 호출"(완료 처리)을 새 상태로 맞춘다.
   - 사전 상태: 앞의 것 `1`, 뒤의 것 `1`. 앞의 것만 전진 검사이고 뒤의 것은 명령이 실제로 도는지 보증하는 짝이다.
8. **사람이 확인할 항목(기계로 검사 불가 — 손맛·실제 진동)**: 실기기에서 ① 상대가 고를 부른 판에서 상대가 칠 때마다 흔들림 ② 쪽·폭탄·뻑 먹기에서 이벤트 카드가 닿을 때 흔들림 ③ 진동이 세기에 맞게 울림 ④ 설정에서 바닥 흔들림을 끄면 화면이 안 흔들림. 에뮬레이터는 진동을 재현하지 못하므로 ③은 실기기에서만 확인한다.
