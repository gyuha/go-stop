<!-- forge-slug: menu-settings-merge -->
<!-- task: 2 -->
<!-- tdd: off -->
# 게임 중 메뉴 팝업에 설정 합치기

## Goal / Non-goals
- Goal: 게임 중 [메뉴] 팝업에 첫 화면 설정과 같은 6개 항목을 넣고, 판 도중 바꿔도 문제가 없음을 테스트로 확인한다.
- Non-goals: 타이틀 설정 화면 변경, 새 설정 항목, 규칙 변경.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고: loop.md, `meta/settings.gd`, `game/popups/menu_popup.gd`, `services/wallet_service.gd`, `services/audio_service.gd`
- Definition of Done: loop.md C1~C7

## Work slices
- [ ] S1. 메뉴 팝업 설정 UI + 즉시 저장·적용 — completion criterion: `test_MENUSET_` 동작
- [ ] S2. 판 도중 영향 확인(속도·탭 방식·소리) — completion criterion: 해당 테스트
- [ ] S3. 렌더 검사·check_all(ev_c27)·문서 — completion criterion: C2, C5, C7
