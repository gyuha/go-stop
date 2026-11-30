<!-- forge-slug: records-screen-rebuild -->
<!-- task: 20 -->
<!-- tdd: off -->
# 전적 화면 재구성 (records_screen 레이아웃)

## Goal / Non-goals
- Goal: `meta/stats.gd` 를 `assets/records_screen/layout.json` 에 맞춰 새로 만든다(배경 cover + 검정 0.52 덮개 + 패널 + 제목 + 값 Label 5개와 고정 문구 + 상대별 기록 ScrollContainer + 돌아가기 버튼). 그림은 `tools/make_title_ui.py` 를 인자로 일반화해 줄인 `assets/records_screen/ui/`. 옛 테스트·스모크를 새 필드로 고치고 `test_REC_`·렌더 검사(`09_records`)·check_all `ev_c20`·`ev_c21`·docs.
- Non-goals: 통계 계산 변경, 새 항목.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고: loop.md, `assets/records_screen/layout.json`·`README.md`, `meta/title.gd`(같은 방식), `services/wallet_service.gd`(stats), `tests/test_meta_flow.gd`·`smoke_scenes.gd`(옛 전적 테스트)
- Definition of Done: loop.md C1~C7 전부

## Work slices
- [ ] S1. 도구 일반화·그림 줄이기 — completion criterion: `runtime_images_small`
- [ ] S2. `meta/stats.gd` 재작성(+옛 테스트 수정) — completion criterion: `test_REC_` 동작 검사 전부
- [ ] S3. `test_records.gd`, 변이 확인 — completion criterion: C4
- [ ] S4. 렌더 검사 `09_records`, `ev_c20`·`ev_c21`·자체 시험 — completion criterion: C2, C5
- [ ] S5. 캡처 저장·문서 — completion criterion: C7
