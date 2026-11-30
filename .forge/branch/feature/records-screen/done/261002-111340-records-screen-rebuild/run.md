# RUN — 전적 화면 재구성 (records_screen 레이아웃)

## 슬라이스별 결과
- S1 `tools/make_title_ui.py` 를 인자(`팩 폴더 출력 폴더`)로 일반화(인자 없으면 기존 타이틀 동작 그대로) → `assets/records_screen/ui/` 4장(배경 2.0MB·패널 1.2MB·제목·버튼) — ✅
- S2 `meta/stats.gd` 재작성: `layout.json` 을 읽어 배경(cover)·검정 0.52 덮개·패널·제목·값 Label 5개·고정 문구·상대별 기록 `ScrollContainer`(레이아웃의 220px 컨테이너, 행 90px)·돌아가기 버튼. 값은 `app.wallet.profile["stats"]`. 옛 `summary_label`/`room_label` 를 `games_label`/`outcomes_label`/`winrate_value`/`best_go_label`/`max_win_label`/`rows_box` 로 대체, 스모크·`test_meta_flow` 의 옛 전적 테스트를 새 필드로 수정(의도 유지) — ✅
- S3 `tests/test_records.gd` 9개, 변이 5종 — ✅
- S4 렌더 검사 `09_records`(제목 금색·패널 청록·값 Label 6곳 글자·돌아가기 붉은 그림·덮개가 배경을 어둡게), check_all `ev_c20`·`ev_c21`·자체 시험, total=21 — ✅
- S5 `docs/ui-shots/09_records.png`(참고 이미지와 같은 구성 확인), docs/07 2.7절, SOURCES, README·Taskfile — ✅

## 발견
- `ScrollContainer` 를 stage(일반 Control) 안에 두고 안쪽 VBox 에 `custom_minimum_size.x = 720` 을 줬더니 스크롤바 폭(8px)만큼 영역이 728 로 커졌다. `layout.json` 컨테이너(720×220)와 어긋나서 테스트가 잡았다 → VBox 를 `SIZE_EXPAND_FILL` 로 바꿔 해결.
- **기존에 있던 불안정 테스트**: `test_LOBBY_start_launches_chosen_character` 는 무작위 시드로 판을 열어, 시작하자마자 끝나는 판(총통 등)이 걸리면 화면이 `match` 가 아니라 `result` 가 된다. 전체 검증 한 번이 이것 때문에 C18 에서 실패했다(재현은 드묾). 같은 문제를 고친 옆 테스트처럼 `test_seed = 1234` 로 고정해 고쳤다.
- 눈으로 확인: 참고 이미지와 같은 구성(금테 패널·제목·큰 값·승률·상대별 기록·붉은 돌아가기 버튼).

## DoD 결과 (loop.md C1~C7)
1. `--self-test` → `SELFTEST ok`
2. `check_all` → `ALL CHECKS PASS (21/21)`, ev_c1~c19 유지(총 21)
3. `test_REC_` 9개, 필수 이름 9종. 값 형식(38판 / 19승  19패  0나가리 / 50% / 최고 2고 / 최대 획득 1,600냥)이 정확히 일치, 판 0이면 0%, 빈 프로필에는 미리보기 숫자 없음, 15명 모두 기록이면 행 15개·스크롤
4. 렌더 `RENDER shots=14 errors=0`. 측정: 제목 금색 349(문턱 200)·값 글자 108~353(문턱 60)·돌아가기 붉은 1918(문턱 1000)·덮개 배경 밝기 0.161 vs 0.337
5. `core/ai` diff 0줄, `docs/ui-shots/09_records.png` 보관

## 변이 확인
| 변이 | 잡은 검사 |
|---|---|
| 승률이 wins 대신 losses 사용 | `values_from_profile`(1/3 사례. 19/19 사례만으로는 못 잡음) |
| 기록 없는 상대도 행으로 | `empty_text`, `opponent_rows_in_room_order` |
| 빈 기록 문구 제거 | `empty_text` |
| 스크롤 영역을 크게 | `rows_scroll_all` |
| 배경 덮개 숨김 | 렌더 `09_records` 덮개 검사 |

## 남은 한계
- 값 글자 검사는 "크림색 글자 픽셀이 있다"까지만 본다(내용은 `test_REC_` 가 본다).
- 이 브랜치에는 앞선 "미사용 리소스 정리"의 스테이징된 삭제 30개가 함께 있다(이 작업과 무관).
