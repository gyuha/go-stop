# RUN — 시작 화면 배치 버그 수정, UI 테마, 참고 구성에 맞춘 보드 레이아웃

## 슬라이스별 결과
- S1 `build_from_state`가 배치를 계산하도록 수정 + 회귀 테스트 — ✅ as planned
- S2 `game/ui_theme.gd`(`UiTheme`: 색·글자 크기·패널/상자/태그/버튼 StyleBox, `money_text`) — ✅ as planned
- S3 `game/layout_spec.gd`(참고 구성의 구역 밴드·그룹 x·바닥 칸·카드 배율)와 획득패 네 그룹 가로 배치+장수 배지 — ✅ as planned
- S4 바닥 월 그룹을 더미 둘레 칸에 흩뿌리고 결정론적 기울기(±5°), 가운데 겹친 더미 — ✅ as planned (⚠ 칸 배치를 한 번 고침: 처음에는 칸 간격이 88px라 두 장짜리 그룹이 이웃 칸과 겹칠 수 있어, 앞 6칸을 서로 멀리 떨어진 자리로 재배치)
- S5 손패: 한 줄·큰 카드(폭 102 ≥ 화면 14%)·겹침·하단 걸침, 맞는 카드 위 회색 삼각 표시 — ✅ as planned
- S6 `tests/test_ui_layout.gd` 16개 — ✅ as planned (`test_presenter`의 손패 표시 테스트는 노란 틴트 → 삼각 표시로 갱신)

## DoD baseline → after
1. `test_UI_layout_` PASS: 0 → **16** (≥12)
2. `test_UI_initial_layout_not_piled`: 없음 → PASS. **적색→녹색 증명**: `build_from_state`에서 `_compute_targets()`를 빼 옛 버그를 되살리면 이 테스트를 포함해 **9개가 실패**한다(아래 변이 표). 되돌리면 전부 통과
3. `run_all`: 203 → `passed=220 failed=0` (기존 E2E·화면 흐름 포함)
4. `Color(` 리터럴(`game/views`+`match_screen.gd`): **4 → 1** (남은 1개는 `match_screen.gd`의 배경색이며 plan 3에서 `UiTheme`로 옮김)
5. `git diff --stat main -- core ai`: 0줄

## 변이 확인 (테스트가 실제로 잡는가)
| 변이 | 실패한 테스트 |
|---|---|
| 옛 버그 재현(배치 계산 제거) | `initial_layout_not_piled` 외 8개(획득패 밴드·그룹 폭, 바닥 밴드·겹침·기울기, 손패 크기·폭·들림, 상대 손패 숨김) |
| 손패 카드 0.6배 | `hand_size_and_band` |
| 획득패 그룹 x 순서 뒤섞음 | `captured_groups_order_and_width` |
| 더미를 왼쪽 가장자리로 | `deck_centered` |
| 바닥 기울기 0 | `floor_cards_tilted` |

## 발견·결정
- **시작 화면 버그의 원인**: `BoardView.build_from_state`가 `_apply_targets(false)`만 부르고 `_compute_targets()`를 부르지 않아 `targets`가 비어 있었다. 헤드리스 테스트는 구역 소속(`zone_ids`)만 비교해 못 잡았고, **창을 띄워 캡처한 화면**에서 비로소 보였다(지난 작업의 "시각 QA 미검증" 단서가 실제로 맞았다).
- 상대 손패는 참고 구성에 화면에 없어서 뷰를 숨김(`visible=false`)으로 두되 상태 일치 검증을 위해 유지한다. 장수 표시는 plan 3의 정보줄에서 한다.
- 회전은 카드 왼쪽 위 기준이다(위치 의미를 바꾸지 않으려고). ±5°라 어긋남은 8px 안팎이다.
- 캡처 시험에서 `tests/gd.sh`가 `--headless`를 고정으로 붙여 창 모드를 못 쓴다. plan 5의 `render_check.sh`는 래퍼를 거치지 않고 직접 실행한다.
