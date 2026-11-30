# RUN — GitHub Pages 배포 워크플로

## 슬라이스별 결과
- S1 `.github/workflows/pages.yml` 작성(push main + workflow_dispatch, 권한 3종, Godot 4.7.2 설치, import·export, 스모크, upload-pages-artifact, deploy-pages) — ✅ as planned
- S2 다운로드 URL 실존 확인 — ✅ as planned (바이너리 200, 템플릿 200, 존재하지 않는 이름 404 로 명령이 실제로 도는 것도 확인)
- S3 README 웹 절 — ✅ as planned

## DoD baseline → after
- YAML 파싱·job 목록: 파일 없음(실패) → `['build', 'deploy']`
- 필수 문자열 grep: 파일 없음 → 4.7.2=1, --export-release=1, upload-pages-artifact=1, deploy-pages=1, 'pages: write'=1 (`--` 는 6 — 인자 구분자라 의미 없음, 나머지가 실질 확인)
- URL 200: 미확인 → 바이너리 200 · 템플릿 200 · 없는 이름 404
- `grep -c Pages README.md`: 0 → 4

## 기록
- 워크플로가 받는 Godot 바이너리·템플릿 URL 이 200 인 것은 확인했지만(Measured), 템플릿 압축을 푼 뒤 `templates/` 폴더를 `export_templates/4.7.2.stable/` 로 옮기는 경로는 실제 내려받아 열어 보지 않았다(Inferred: Godot 표준 .tpz 구조). 실제 확인은 4of4 의 첫 배포 run 이다.
- `actionlint` 가 이 컴퓨터에 없어 문법 검사는 YAML 파싱까지만 했다(워크플로의 `${{ }}` 식이나 액션 입력 오타는 못 거른다).
- 스모크를 배포 앞단에 넣었다. 스모크가 불안정하면 배포가 막힌다는 뜻이다 — 의도한 동작이다.
- 액션 버전은 checkout@v4, configure-pages@v5, upload-pages-artifact@v3, deploy-pages@v4 로 적었다. 최신 여부는 확인하지 않았다(Guess).

## Rulings
- 실행 경로: workflow 대신 직접 실행 (recommended default, auto-selected) — 파일 2개 수정이라 서브에이전트가 이득이 없다.
- tdd: off (config 기본값, auto-selected).
- 배포 전 브라우저 스모크 포함 (recommended default, auto-selected) — 깨진 빌드가 그대로 공개되는 것을 막는다.
