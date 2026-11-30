<!-- forge-slug: settings-screen-rebuild -->
<!-- task: 25 -->
<!-- tdd: off -->
# 설정 화면 재구성 (settings_screen 레이아웃)

## Goal / Non-goals
- Goal: `meta/settings.gd` 를 `assets/settings_screen/layout.json` 대로 다시 만든다. 도구 `tools/make_settings_ui.py`, 테스트 `test_SETTINGS_`, 렌더 `11_settings`·`12_settings_large`, `ev_c25`, 문서.
- Non-goals: 설정 항목·동작 변경.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고: loop.md, `assets/settings_screen/{layout.json,README.md}`, 기존 `meta/settings.gd`, `meta/title.gd`·`stats.gd`(같은 방식)
- Definition of Done: loop.md C1~C7

## Work slices
- [ ] S1. 줄인 그림 — completion criterion: `runtime_images_small`
- [ ] S2. 새 `settings.gd` — completion criterion: `test_SETTINGS_` 동작
- [ ] S3. 렌더 검사·`ev_c25`·문서·변이 — completion criterion: C2, C5, C7
