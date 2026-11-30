# RUN — 게임 화면 재구성: 상단 바·정보줄·임박 태그·피박 표시·메뉴

## 슬라이스별 결과
- S1 상단 바 `TopBar`(레벨 · 점당 금액 · N판째 · 메뉴). `App.game_no`(방 입장 후 판 번호, 로비에 들어가면 0으로 초기화), `MatchScreen.setup`에 `room`·`game_no`·`my_balance` 추가 — ✅ as planned
- S2 정보줄 `InfoRow`(보유 냥/이름, 선 태그, 종·연기 아이콘+횟수, 점수 상자) — ✅ as planned (⚠ 상대 줄은 보유 냥이 아니라 NPC 이름 + "손패 N장". NPC 는 보유금 한도가 없어 보여 줄 숫자가 없다)
- S3 `game/hints.gd`(임박 태그·피박 경고, 화면에 보이는 정보만 사용)와 표시 — ✅ as planned
- S4 메뉴: 상단 바의 "메뉴" 버튼이 기존 계속하기/나가기 팝업을 연다(`leave_button`은 `menu_button`의 별칭이라 기존 테스트가 그대로 동작) — ✅ as planned (팝업 스타일은 plan 4)
- S5 배경(`bg_felt.png`)·테마 적용, 옛 라벨 제거 — ✅ as planned

## DoD baseline → after
1. `run_all`: 225 → `passed=236 failed=0`
2. E2E: `matches=10 completed=10 errors=0`, `human_matches=3 completed=3 errors=0`
3. `test_UI_layout_` PASS: 16 → **27** (+11, ≥+6)
4. 임박 태그 3종 테스트 통과: 2장 모이면 표시, 상대가 마지막 장을 가져가면 사라짐, **내 손에 있는 카드는 상대의 임박 태그에서 제외**(보이는 정보만 사용)
5. 정보줄이 상태와 일치: 보유 냥("1만2300냥"), 점수, 흔들기·폭탄 합산 횟수, 뻑 횟수, 선 태그, 손패 장수
6. `core`·`ai` 무변경(0줄). `Color(` 리터럴 `game/views`+`match_screen.gd`: 4 → **0**
7. 부수: `asset_check` → `used=3`(배경·종·연기), `bad=0 undocumented=0`. 버튼 2장은 plan 4에서 연결

## 변이 확인 (테스트가 실제로 잡는가)
| 변이 | 잡은 테스트 |
|---|---|
| 정보줄 겹침 버그 되살림(보조 글 x 고정) | `info_row_name_and_hand_count_do_not_overlap` |
| 임박 판정이 상대가 가져간 카드를 무시 | `imminent_tag_disappears_when_opponent_took_the_third` |
| 내 손의 카드를 상대 태그에서 제외하지 않음 | `imminent_tag_for_opponent_respects_my_hand` |
| 피박 경고 부등호 반대 | `pee_bak_stamp` |
| 점수 상자를 왼쪽으로 | `info_rows_in_bands_and_right_aligned_score` |

## 발견·결정
- **캡처로 발견한 버그**: 정보줄에서 NPC 이름("중수 NPC")과 "손패 6장"이 46px 높이 안에 두 줄로 쌓여 겹쳤다. 보조 글을 이름 오른쪽으로 옮겨 고치고(이름 폭은 글꼴 측정으로 계산) 회귀 테스트와 변이로 고정했다. 구조 테스트만으로는 못 잡고 창에서 그린 화면을 봐야 보이는 종류였다.
- 참고 화면의 "5판 후 큰 판"은 사용자 결정대로 **"N판째"**로 대체했다. 새 규칙은 없다.
- 상대 손패는 화면에 두지 않는다(plan 1). 대신 상대 줄에 손패 장수를 글로 보여 준다.
- 임박 태그는 고도리·홍단·청단·초단·광(2장일 때). 광은 비광 여부를 구분하지 않는다(단순화). 한 장만 남은 세트의 마지막 카드가 상대 획득패에 있으면 표시하지 않고, 상대 태그에서는 내 손에 있는 카드도 제외한다(내가 볼 수 있는 정보만 쓰는 공정성 원칙).
- 피박 경고는 "내 피 환산 ≤ `pee_bak_threshold`(5) 이고 상대 피 환산 ≥ 6"일 때 표시한다. 6은 참고 화면에서 위험을 느낄 만한 수준으로 정한 값이며 `Hints.PEE_BAK_OPP_MIN`에 있다 `[낮음]`.
- 아직 남은 시각 문제: 임박 태그·피박 스탬프의 실제 모양은 이번 캡처에 해당 상황이 없어 눈으로 못 봤다. plan 5의 렌더 검사 상태에 두 경우를 넣어 캡처한다.
