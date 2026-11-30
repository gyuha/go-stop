<!-- forge-slug: ui-render-check-and-docs -->
<!-- task: 14 -->
<!-- part: 5/5 -->
<!-- tdd: off -->
# 렌더링 캡처 검사·캡처 보관·검증 스크립트 통합·문서

## Goal / Non-goals
- Goal: 작은 창을 띄워 실제로 그린 화면을 캡처해 구역별 픽셀을 검사한다(`tests/render_check.sh`/`.gd`). 캡처를 `docs/ui-shots/`에 보관하고, `check_all.sh`에 새 검사 4개(C11 구성 기하·C12 팝업·C13 자산·C14 렌더링)를 **추가**하며(기존 판정은 그대로), `Taskfile.yml`에 `shots` 작업을 추가하고 docs/07을 현재 구현에 맞게 갱신한다.
- Non-goals: 미적 판단의 자동화(스크린샷은 사람이 본다), CI 워크플로우 추가.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고: loop.md C1~C8, `tests/check_all.sh`(평가 함수 구조와 `--self-test`), 이번 세션의 캡처 시험(작은 창으로 `-s`스크립트 실행, `get_viewport().get_texture().get_image()`)
- Definition of Done:
  1. `bash tests/render_check.sh` → 종료코드 0, `RENDER shots=N errors=0` (N ≥ 6). 사전 상태: 스크립트 없음 → 실패
  2. **렌더 검사가 실제로 잡는다(적색→녹색)**: 검사 대상 상태에서 `build_from_state`의 배치 계산을 일부러 빼면(옛 버그 재현) `RENDER … errors≥1` 이 나온다. 이를 한 번 재현해 `run.md`에 출력과 함께 기록하고 되돌린다
  3. 픽셀 검사 항목(캡처 크기 대비 비율): 배경 샘플이 청록 범위, 상단 바 영역이 어두움, 손패 밴드(86~100%)의 밝은(카드 흰색) 픽셀 비율 ≥ 25%, 손패와 내 획득패 사이 틈 밴드의 밝은 픽셀 ≤ 5%, 바닥 밴드(26~52%)에 카드 픽셀 존재, **좌상단 모서리 영역이 카드로 덮이지 않음**(옛 버그 가드), 팝업 캡처에서 패널 테두리 색(연두)이 존재하고 중앙 영역이 어두움
  4. `bash tests/check_all.sh --self-test` → `SELFTEST ok`, 새 판정 `ev_c11`~`ev_c14`에도 "종료 코드 0이지만 내용이 나쁜" 입력 케이스가 있고, 판정을 망가뜨리면 `SELFTEST FAIL`이 되는지 변이로 확인(`run.md`에 기록)
  5. `bash tests/check_all.sh` → `ALL CHECKS PASS (14/14)`, `grep -c '^ev_c[0-9]\+()' tests/check_all.sh` ≥ 14, 옛 `ev_c1`~`ev_c10` 보존
  6. `ls docs/ui-shots/*.png | wc -l` ≥ 6, `docs/07-ui-ux-and-assets.md`가 새 구성(구역 비율표·팝업 스타일·`UiTheme`/`LayoutSpec`·렌더 검사 방법)을 설명하고 "한계(사람이 봐야 하는 것)"를 적는다
  7. `Taskfile.yml`에 `shots`(캡처 갱신)와 `render`(렌더 검사) 작업이 있고 `task --list`에 나온다

## Work slices
- [ ] S1. `tests/render_check.gd`(창 모드 SceneTree 스크립트: 결정적 상태 6종 — 시작·진행 중(손패 표시)·바닥 선택 팝업·국진 팝업·결과 팝업·로비 — 을 그려 PNG로 저장, 구역별 픽셀 검사, 결과를 `RENDER shots=N errors=M`으로 출력) — completion criterion: DoD 1, 3
- [ ] S2. `tests/render_check.sh`(작은 창 해상도·위치·시간 제한 워치독, `MATGO_SAVE_ROOT` 임시 폴더, 창을 못 띄우면 사유를 출력하고 실패) — completion criterion: DoD 1
- [ ] S3. 적색→녹색 증명(DoD 2)과 캡처를 `docs/ui-shots/`로 저장하는 `--save` 옵션 — completion criterion: DoD 2, 6
- [ ] S4. `check_all.sh`에 `ev_c11`~`ev_c14` 추가와 자체 시험 케이스·변이 확인, `Taskfile.yml` — completion criterion: DoD 4, 5, 7 (depends: S1, S2)
- [ ] S5. docs/07 갱신, 루트 README 실행 방법에 `task shots` 추가 — completion criterion: DoD 6 (depends: S3)
