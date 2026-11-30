# RUN — 설정 화면 재구성 (settings_screen 레이아웃)

## 정직하게 적어 둘 것
- 이번에도 **구현을 먼저 하고 loop.md 를 나중에 적었다**(정지 조건은 구현 중 검증하던 것과 같음). 변이 확인으로 검사가 실제로 잡는지 보았다.
- 요청의 폴더 이름(`setting_screen`)과 실제(`settings_screen`)가 달랐다. 실제 폴더를 썼다.
- 이 브랜치는 `main` 에서 땄다. 음성 작업(`feature/voices`, 푸시만 하고 병합 안 함)도 `check_all.sh` 에 `ev_c25`·총 25 를 넣었으므로 **둘을 병합하면 `check_all.sh`·README·Taskfile 의 번호/총계가 충돌한다**(번호를 다시 매겨 ev_c26/총 26 으로 풀어야 함).

## 슬라이스별 결과
- S1 `tools/make_settings_ui.py` → `assets/settings_screen/ui/` 3장: 배경, 패널(원본 1086×1448 → 420×559, 나인패치 여백 85/70), 돌아가기 290×97 — ✅
- S2 `meta/settings.gd` 새로 작성: 배경 cover + 덮개 .65 + 나인패치 금테 패널, 상단 왼쪽 돌아가기(터치 영역 310×110, 그림 290×97) + 오른쪽 제목, 본문 `ScrollContainer`에 진짜 `HSlider`(금색 채움·손잡이 48px 원)·`CheckButton`(행 전체 터치, 스위치·손잡이·`켜짐/꺼짐` 문구는 따로 그림)·`OptionButton`(선택상자 모양·팝업도 같은 색), 값 `70%`. 기존 필드 이름 유지 — ✅
- S3 `test_settings.gd` 9개, 렌더 `11_settings`·`12_settings_large`, `ev_c25`, docs/07 2.8절, SOURCES, README·Taskfile(`task settings-art`), 변이 — ✅

## 발견
- 슬라이더: Godot 손잡이는 컨트롤 안쪽에서만 움직여서, 레이아웃의 "손잡이 중심이 트랙 양 끝까지"를 맞추려고 슬라이더를 좌우 24px 넓히고 보이는 막대는 `expand_margin` 음수로 줄였다(처음엔 막대가 양쪽으로 24px 튀어나와 있었다 — 캡처로 발견).
- 레이아웃의 본문 뷰포트(145~935)는 손잡이 가장자리를 4px 자른다 → 좌우 20px 넓힌 (125,830)을 썼다(문서화).
- 큰 글씨에서 선택상자 화살표가 박스 아래로 처졌다(화살표 높이를 1.2배로 같이 키워서) → 선택상자 가운데 기준으로 놓도록 고침.
- **열 때 저장하지 않는다는 보호(`_loading`)를 제거해도 처음 테스트는 통과했다**(값이 그대로라 프로필이 안 변해서). 저장 파일을 지운 뒤 열어 `profile.json` 이 다시 생기는지 보도록 강화해 변이가 잡힌다.
- 렌더 변수 이름이 `_run` 안 다른 검사와 겹쳐 파싱 오류가 두 번 났다 → 이 블록 변수에 `s11_` 접두를 붙였다.

## DoD 결과 (loop.md C1~C7)
1. `--self-test` → `SELFTEST ok`, `check_all` → `ALL CHECKS PASS (25/25)`, ev_c1~c24 유지(총 25)
2. `test_SETTINGS_` 9개(필수 이름 9종) + 옛 `test_META_settings_persist_and_apply`·스모크 통과
3. 렌더 `RENDER shots=17 errors=0`. 측정: 슬라이더 채움 0.66/0.86(값 0.7/0.9, 손잡이가 일부 가림 → ±0.09), 스위치 켜짐 (0.70,0.61,0.32)/꺼짐 (0.37,0.46,0.43), 패널 안쪽 (0.00,0.24,0.22), 돌아가기 붉은 273(문턱 150), 글자 잉크 49~196(문턱 40), 큰 글씨 맨 아래 스크롤 286
4. `core/ai` diff 0줄, 캡처 2장 보관

## 변이 확인
| 변이 | 잡은 테스트 |
|---|---|
| 스위치 모양이 켜짐을 반영 안 함 | `switch_looks_follow_state` |
| 큰 글씨 배율 1.0 | `large_text_scales_and_scrolls` |
| 퍼센트 표시 오계산 | `changes_save_immediately` |
| `_loading` 보호 제거 | `opening_does_not_write_settings`(강화 후) |
| 배경음악이 효과음 키로 저장 | `changes_save_immediately`, 옛 `test_META_settings_persist_and_apply` |
| 돌아가기가 타이틀로 | `back_on_top_only_and_goes_to_lobby` |

## 남은 한계
- 선택상자를 눌렀을 때 열리는 팝업 목록은 색만 맞췄고 따로 캡처·검사하지 않았다(헤드리스 렌더에서 팝업은 별도 창이다).
- 슬라이더 채움 검사는 얇은 띠의 금색 비율이라 손잡이 때문에 값보다 약 0.04 작게 나온다(허용 ±0.09).
- 실제 폰트/기기 확인은 못 했다(README 도 통합 시 확인 필요라고 밝힘).
