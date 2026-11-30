<!-- forge-slug: select-render-check-and-docs -->
<!-- task: 19 -->
<!-- part: 3/3 -->
<!-- tdd: off -->
# 선택 화면 렌더 검사·통합 검증·문서

## Goal / Non-goals
- Goal: 실제 창에서 새 선택 화면을 그려 픽셀로 검사하고(`select_01_grid`·`select_02_detail`), `check_all.sh` 에 `ev_c17`(test_CHAR_)·`ev_c18`(test_LOBBY_)·`ev_c19`(RENDER shots≥13) 를 넣어 `ALL CHECKS PASS (19/19)`. 문서·README.
- Non-goals: 선택 화면 변경(plan 2), 기존 검증 약화.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고: `tests/render_check.gd/.sh`, `tests/support/pixels.gd`, `tests/check_all.sh`(ev_c1~16), plan 1·2
- Definition of Done:
  1. `bash tests/render_check.sh` → `RENDER shots=N errors=0`, N ≥ 13. 새 두 장의 픽셀 검사: (a) 그리드에서 보이는 모든 카드 칸의 그림 영역에 펠트·카드판 색과 다른 픽셀 비율 ≥ 문턱 (b) 잠긴 카드 칸 평균 밝기 < 안 잠긴 카드 칸 (c) 상세 패널 큰 그림 영역에 그림 (d) 시작 버튼 초록 (e) 그림이 칸 밖으로 넘치지 않음(칸 사이 여백 띠가 배경색) — 문턱은 측정값으로 보정해 run.md 에 기록
  2. `--self-test` → `SELFTEST ok` (ev_c17~19 의 "종료 코드 0이지만 내용 나쁨", "줄 수는 충분하나 필수 이름 누락" 포함)
  3. `check_all` → `ALL CHECKS PASS (19/19)`, ev_c1~16 유지
  4. `docs/ui-shots/select_*.png` ≥ 2장 저장·눈으로 확인
  5. docs/07 선택 화면 절, `docs/README`·`README` 문구, `Taskfile.yml` 문구(C1~C19)
  6. 변이: 카드 그림을 지우면(텍스처 null) 렌더 검사 실패, 잠금 어둡게 제거하면 실패

## Work slices
- [ ] S1. `render_check.gd` 에 선택 화면 2장과 픽셀 검사 — completion criterion: DoD 1
- [ ] S2. `check_all.sh` 에 `ev_c17`~`ev_c19`·자체 시험·total=19 — completion criterion: DoD 2, 3 (depends: S1)
- [ ] S3. 캡처 저장·확인, 문서 — completion criterion: DoD 4, 5
- [ ] S4. 변이 기록 — completion criterion: DoD 6
