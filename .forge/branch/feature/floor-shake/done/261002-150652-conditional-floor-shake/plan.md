<!-- forge-slug: conditional-floor-shake -->
<!-- task: 23 -->
<!-- tdd: off -->
# 조건부 바닥 흔들림

## Goal / Non-goals
- Goal: 패를 칠 때마다 보드가 흔들리던 것을 없애고, 고 상태에서 내가 칠 때·내 족보가 새로 완성될 때만 흔든다. `BoardView.shake_floor`·`move_card(shake)`, `Presenter.prime`·족보 추적, `MatchScreen` 이 시작 상태를 알려 줌, 테스트·check_all `ev_c24`·docs.
- Non-goals: 설정, 상대 흔들림, 규칙 변경.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고: loop.md, `game/views/board_view.gd`, `game/presenter.gd`, `core/scoring.gd`(items), `tests/test_anim.gd`
- Definition of Done: loop.md C1~C5

## Work slices
- [ ] S1. 보드: 무조건 흔들림 제거, `shake_floor(strength)`·`move_card(..., shake)` — completion criterion: `test_ANIM_`
- [ ] S2. 프레젠터: 고 횟수·족보 추적, `prime`, 조건 판정 / 화면 연결 — completion criterion: `test_SHAKE_`
- [ ] S3. `ev_c24`·자체 시험·문서·변이 — completion criterion: C2~C4
