# RUN — 팝업 재스타일: 바닥 선택·국진·결과·고스톱·흔들기·파산·메뉴

## 슬라이스별 결과
- S1 `PopupBase` 재작성(어두운 청록 패널+연두 테두리, 흰 큰 제목, 광택 버튼 `green`/`red`/`neutral`, 버튼 줄·카드 선택 줄·카드 그림, `all_text()`), `buttons`·`values`·`chosen` 계약 유지 — ✅ as planned
- S2 바닥 선택(버튼 없이 큰 카드 두 장 탭)·국진(카드 + 아니요/예) — ✅ as planned
- S3 결과 팝업(수식·금액·확인·내역), `meta/result.gd`가 `point_value`·`delta`를 넘김 — ✅ as planned
- S4 고/스톱·흔들기·파산 통일, **메뉴 팝업을 별도 씬(`menu_popup`)으로 분리**(`MatchScreen`이 기존 흔들기 팝업을 재활용하던 것을 교체) — ✅ as planned
- S5 `tests/test_ui_popups.gd` 15개 — ✅ as planned

## DoD baseline → after
1. `run_all`: 236 → `passed=251 failed=0` (기존 `test_PRES_screen_*_popup_flow`·`test_META_*` 포함, 계약 유지)
2. `test_UI_popup_` PASS: 0 → **15**, 필수 이름 8종 모두 존재
3. 결과 문구가 규칙과 일치: 수식은 **실제 `Settlement.points` 결과**로 검증(8점·광박 → `점30냥 × 8점 × 2배`, 3고+흔들기 → 배수 4). 금액은 delta(올인이면 실제 낸 금액), 지면 빨강 `-N냥`, 만 단위 표기(`+1만2000냥`)
4. 패널 스타일은 노드 속성으로 검증: 배경 명도 < 0.25·청록 계열, 테두리 연두(g≥0.7)·두께 ≥3, 폭 ≥560, 화면 안. 버튼은 생성한 `btn_green/btn_red.png` 9-slice
5. `git diff --stat main -- core ai`: 0줄

## 변이 확인
| 변이 | 잡은 테스트 |
|---|---|
| 국진 예/아니요 값 뒤바꿈 | `kookjin_yes_no`, 옛 `test_PRES_screen_kookjin_popup_flow` |
| 수식이 기본 점수 대신 최종 점수 표시 | `result_formula`, `result_formula_matches_reference_example`, `result_amount` |
| 패널 테두리를 빨강으로 | `panel_style` |
| 바닥 선택에 글자 버튼 사용 | `select_floor_cards` |
| 지는 금액 색을 금색으로 | `result_amount` |
| 광택 이미지 대신 항상 코드 버튼 | `buttons_use_generated_green_and_red_art` |

## 눈으로 확인 (창 캡처, 540×960)
- 바닥 선택: 제목 "어떤 것을 먹을까요?" + 큰 카드 두 장만. 참고 구성과 같은 모양.
- 국진: "국진을 피로 쓸까요?" + 국진 카드 + 빨강 아니요/초록 예(생성한 광택 버튼).
- 결과: "이겼습니다!" · 노란 `점30냥 × 7점 × 2배` · 큰 금색 `+420냥`(참고 구성의 예와 같은 값) · 초록 확인 · 중립 로비로. 내역 버튼은 작은 글씨로 접혀 있음.
- 정보줄 겹침 수정(plan 3)이 실제 화면에서도 해결된 것을 확인.

## 발견·결정
- 결과 팝업의 "N점"은 최종 점수가 아니라 **기본 점수**(`score + 고 횟수`)이고 "K배"는 최종/기본이다. `Settlement.points`가 `base`를 이미 내보내서 규칙 변경 없이 표시할 수 있었다. 참고 구성의 `점30냥 × 7점 × 2배 = +420냥`이 `점당 × 기본 × 배수 = 금액`과 같은 구조라는 점이 근거다.
- 확인 버튼은 "다시하기"(`again`)로 연결하고, 다시할 돈이 없으면 `lobby`로 간다. 로비로 가는 별도 중립 버튼은 남겼다(참고 구성은 확인 하나뿐이지만 우리는 방을 바꿀 수 있어야 한다).
- 내역 버튼은 `buttons` 목록 밖에 둬서 "마지막 버튼 = 로비로" 계약이 깨지지 않게 했다.
- 팝업 뒤 배경 어둡게는 0.5. 참고 화면처럼 뒤 카드가 비치는 정도다.
- `PopupBase.clear_content()`를 베이스로 올렸다(파산 팝업이 갖고 있던 것). 다시 열 때 내용이 쌓이지 않는다는 테스트가 있다.
