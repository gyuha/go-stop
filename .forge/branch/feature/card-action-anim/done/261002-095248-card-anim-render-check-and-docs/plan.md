<!-- forge-slug: card-anim-render-check-and-docs -->
<!-- task: 16 -->
<!-- part: 2/2 -->
<!-- tdd: off -->
# 연출 렌더 모션 검사와 문서

## Goal / Non-goals
- Goal: 실제 창에서 카드 한 장이 날아가는 도중 프레임을 잡아 픽셀로 블러·들어올림·착지 효과를 검사하고, 캡처를 보관하며, `check_all.sh`에 C15(연출 테스트)·C16(렌더 모션)을 추가해 `ALL CHECKS PASS (16/16)`으로 만든다. 문서 갱신.
- Non-goals: 연출 자체 변경(plan 1에서 끝), 기존 검증 약화.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고: `tests/render_check.gd/.sh`, `tests/support/pixels.gd`, `tests/check_all.sh`(ev_c1~14, `--self-test`), plan 1의 상수·`CardView.set_motion_blur`
- Definition of Done:
  1. `bash tests/render_check.sh` → `RENDER shots=N errors=0`, N ≥ 11. 새 3장 `anim_01_windup` `anim_02_flight` `anim_03_land`: 비행 프레임 카드 가장자리 선명도가 착지 프레임보다 ≥ 25% 낮음, 들어올림 프레임 카드 y가 시작보다 위·스케일이 더 큼, 착지 직후 먼지 픽셀 존재(측정값으로 문턱 보정해 run.md 에 기록)
  2. `bash tests/check_all.sh --self-test` → `SELFTEST ok` (ev_c15·ev_c16 의 "종료 코드 0이지만 내용 나쁨" 케이스 포함)
  3. `bash tests/check_all.sh` → 마지막 줄 `ALL CHECKS PASS (16/16)`, 기존 ev_c1~ev_c14 유지
  4. `docs/ui-shots/anim_*.png` ≥ 3장 저장, 눈으로 확인
  5. `docs/07` 연출 절 추가(들어올림·내리꽂음·블러·시간 예산), `README`/`Taskfile`(`task shots`가 새 캡처 포함)
  6. 변이: 블러를 끄면 렌더 검사가 실패함을 확인해 run.md 에 기록

## Work slices
- [ ] S1. `render_check.gd`에 모션 캡처 3장(결정적 프레임을 얻도록 트윈 진행도를 수동으로 설정)과 픽셀 검사 — completion criterion: DoD 1
- [ ] S2. `check_all.sh`에 `ev_c15`(test_ANIM_ PASS ≥ 8 + 필수 이름)·`ev_c16`(RENDER shots≥11 errors=0)과 자체 시험 케이스, total=16 — completion criterion: DoD 2, 3 (depends: S1)
- [ ] S3. 캡처 저장·확인, 문서·README·Taskfile — completion criterion: DoD 4, 5
- [ ] S4. 변이 확인 기록 — completion criterion: DoD 6
