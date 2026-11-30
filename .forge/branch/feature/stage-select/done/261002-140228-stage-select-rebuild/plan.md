<!-- forge-slug: stage-select-rebuild -->
<!-- task: 21 -->
<!-- tdd: off -->
# 방(상대) 선택 화면 재구성 (stage_select 레이아웃)

## Goal / Non-goals
- Goal: `meta/lobby.gd`·`meta/character_card.gd` 를 `assets/stage_select/layout.json` 대로 다시 만든다(디자인 좌표 1080×1920 → 균등 확대). 옛 선택 화면 테스트·스모크·렌더 검사를 새 필드로 고치고 `test_STAGE_` 를 더하고 `ev_c22`(test_STAGE_ ≥8)를 check_all 에 추가한다.
- Non-goals: 규칙·경제·AI 구간·잠금 규칙 변경, 새 그림 생성.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고: loop.md, `assets/stage_select/layout.json`·`README.md`, 현재 `meta/lobby.gd`·`character_card.gd`, `meta/title.gd`·`stats.gd`(같은 방식), `tests/test_lobby.gd`·`test_characters.gd`·`render_check.gd`
- Definition of Done: loop.md C1~C8 전부

## Work slices
- [ ] S1. `tools/make_stage_ui.py` → `assets/stage_select/ui/` — completion criterion: `runtime_images_small`
- [ ] S2. `CharacterCard` 새 구성(틀·Lv·초상·이름·점당·금테·잠김 표시)과 `Lobby` 새 구성 — completion criterion: `test_STAGE_` 동작 검사
- [ ] S3. 옛 로비 테스트·스모크·렌더 검사 갱신 — completion criterion: C4, C6
- [ ] S4. `tests/test_stage_select.gd`, 변이 확인 — completion criterion: C5
- [ ] S5. `ev_c22`·자체 시험, 캡처·문서 — completion criterion: C2, C8
