<!-- forge-slug: deal-animation -->
<!-- task: 22 -->
<!-- tdd: off -->
# 판 시작 분배 애니메이션

## Goal / Non-goals
- Goal: 새 판에서 빈 판 → 더미에서 한 장씩 분배(블러·간격·앞면 전환·상대 카드는 위로)→ 첫 턴. `BoardView.begin_deal/deal`, `MatchScreen` 이 새 판일 때 사용, 탭 건너뛰기, `test_DEAL_`·렌더 `10_deal`·check_all `ev_c23`·docs.
- Non-goals: 규칙·엔진, 새 소리, 분배 연출 끄기 설정.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고: loop.md, `core/rule_engine.gd`(`new_game`·`resolve_initial_bonus`), `game/views/board_view.gd`(`_fly`·`move_card`·`finish_animations`), `game/match_screen.gd`(`setup`)
- Definition of Done: loop.md C1~C7

## Work slices
- [ ] S1. 보드 분배 연출 — completion criterion: `test_DEAL_` 보드 검사
- [ ] S2. 화면 연결·탭 건너뛰기·분배 소리 — completion criterion: `screen_*` 검사
- [ ] S3. 렌더 `10_deal`, `ev_c23`, 변이, 문서 — completion criterion: C2, C5, C7
