<!-- forge-slug: result-screen-rebuild -->
<!-- task: 1 -->
<!-- tdd: off -->
# 결과 화면 재구성 (result_screen 레이아웃)

## Goal / Non-goals
- Goal: `meta/result.gd` 를 `layout.json` 대로 다시 만든다. 도구 `tools/make_result_ui.py`, 테스트 `test_RESULT_`, 렌더 `13_result_lose`·`14_result_win`, `ev_c27`(총 27은 아님 — 이 브랜치 기준 총 26 → loop.md C2 참고), 문서.
- Non-goals: 정산 규칙, 연출.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고: loop.md, `assets/result_screen/{layout.json,README.md}`, 기존 `meta/result.gd`·`game/popups/result_popup.gd`, `meta/settings.gd`·`stats.gd`(같은 방식)
- Definition of Done: loop.md C1~C7

## Work slices
- [ ] S1. 줄인 그림 — completion criterion: `runtime_images_small`
- [ ] S2. 새 `result.gd` — completion criterion: `test_RESULT_` 동작
- [ ] S3. 렌더 검사·check_all·문서·변이 — completion criterion: C2, C5, C7
