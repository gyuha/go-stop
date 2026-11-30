<!-- forge-slug: ui-generated-assets -->
<!-- task: 11 -->
<!-- part: 2/5 -->
<!-- tdd: off -->
# codex-image 로 UI 자산 생성 (배경·버튼·아이콘)

## Goal / Non-goals
- Goal: 참고 구성에 필요한 그림 중 코드로 그리기 어려운 것을 codex-image(gpt-image-2)로 직접 만들어 `assets/ui/`에 넣는다: ① 청록 펠트 배경(세로, 은은한 비네팅), ② 광택 초록 버튼, ③ 광택 빨강 버튼(9-slice 가능한 글자 없는 버튼 판), ④ 흔들기 종 아이콘, ⑤ 뻑 연기 아이콘(참고 화면의 상징을 베끼지 않고 연기·구름 모양으로). 글자는 그림에 넣지 않는다(한글 글자 생성이 불안정하고 번역 불가) — 글자는 `Label`로.
- Non-goals: 코드에서 그린 패널·점수 상자·태그(plan 1·3), 카드 그림 변경, 참고 스크린샷 복사.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고: codex-image 사용법(`/Users/gyuha/.claude/skills/codex-image/SKILL.md`), loop.md "자산 규칙"
- Definition of Done:
  1. `ls assets/ui/*.png | wc -l` → `5` 이상이고 `bash tests/gd.sh -s res://tests/asset_check.gd` → 종료코드 0, `ASSETS used=N bad=0 undocumented=0`. 사전 상태: `asset_check.gd` 없음 → 실패. `used`는 코드가 참조하는 파일 수이므로 **이 계획에서는 `used ≥ 0` 이고 `bad=0 undocumented=0`**(참조 연결은 plan 3·4에서 늘어남)
  2. `asset_check.gd`가 가짜 통과를 하지 않음: 일부러 만든 단색 PNG를 넣으면 `bad=1`, `SOURCES.md`에 없는 PNG를 넣으면 `undocumented=1`을 내는 테스트(`test_UI_asset_check_detects_blank`, `…_detects_undocumented`)가 통과
  3. 버튼 이미지는 가로·세로 9-slice 경계가 정해져 있고(`data/ui_slices.json`), 가운데를 늘려도 모서리가 깨지지 않는다는 테스트 `test_UI_asset_nine_slice_margins`가 통과
  4. 생성 기록: `assets/SOURCES.md`의 "UI 자산" 표에 파일·생성 도구(codex-image/gpt-image-2)·프롬프트 요약·생성일·후처리가 있고, 참고 스크린샷에서 가져온 파일은 0개
  5. 생성한 이미지를 직접 열어 눈으로 확인한 결과(모양·잘림·글자 섞임 여부)를 `run.md`에 적는다(자동 검사로 못 잡는 부분)

## Work slices
- [ ] S1. `tests/asset_check.gd`(`assets/ui/*.png` 전수: 읽기 가능, 크기 범위, 단색/빈 이미지 판정은 서로 다른 색 수·알파 분포, 코드 참조 여부는 `game/`·`meta/` 문자열 검색, `SOURCES.md` 기재 여부) + 음성 테스트 — completion criterion: DoD 2
- [ ] S2. 배경 생성: `--size 1024x1536` 청록 펠트 질감, 가운데가 약간 밝은 비네팅, 카드·글자·로고 없음. 사용 시 720×1280에 맞춰 늘림(잘리지 않는 비율 기준) — completion criterion: 파일 존재·`asset_check` 통과, 눈으로 확인
- [ ] S3. 버튼 생성(초록·빨강): 글자 없는 둥근 직사각 광택 버튼, 위쪽 하이라이트, 아래쪽 짙은 그라데이션, 외곽선. **투명 배경 모드**로 생성하고 알파가 실제로 있는지 확인. 실패하면 코드로 만든 `StyleBoxFlat` 대체안을 쓰고 기록 — completion criterion: DoD 3 (depends: S1)
- [ ] S4. 아이콘 생성(흔들기 종, 뻑 연기): 투명 배경, 작은 크기에서도 읽히는 단순 형태, 글자 없음. 64px로 줄여도 형태가 구분되는지 눈으로 확인 — completion criterion: 파일 존재·`asset_check` 통과 (depends: S1)
- [ ] S5. `data/ui_slices.json`(9-slice 경계)과 `assets/SOURCES.md` 갱신 — completion criterion: DoD 3, 4
