<!-- forge-slug: pages-workflow-3of4 -->
<!-- task: 28 -->
<!-- priority: medium -->
<!-- part: 3/4 -->
<!-- tdd: off -->
# GitHub Pages 배포 워크플로

## Goal / Non-goals
- Goal: `main` 에 push 되면 Godot 4.7.2 로 웹을 빌드하고 스모크를 통과한 뒤 GitHub Pages 로 배포하는 `.github/workflows/pages.yml` 과 README 안내.
- Non-goals: 실제 push·Pages 활성화(4of4). 다른 CI 변경.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- Definition of Done:
  - `/Users/gyuha/.local/share/mise/installs/python/3.14.2/bin/python -c "import yaml,sys;d=yaml.safe_load(open('.github/workflows/pages.yml'));print(sorted(d.get('jobs',{})))"` 가 에러 없이 job 목록을 출력 (착수 전: 파일 없음 — forward check)
  - `for s in 4.7.2 -- --export-release upload-pages-artifact deploy-pages 'pages: write'; do grep -c -- "$s" .github/workflows/pages.yml; done` 모두 ≥ 1 (forward check)
  - 워크플로가 내려받는 Godot 바이너리·내보내기 템플릿 URL 이 실제로 존재한다: `curl -sIL -o /dev/null -w '%{http_code}' <URL>` → 200 (두 URL 모두 — 명령이 실제로 도는지 확인하려 존재하지 않는 URL 은 404 가 나오는 것도 한 번 확인)
  - `grep -c 'Pages' README.md` ≥ 1 (착수 전 0 — forward check)

## Work slices
- [ ] S1. `.github/workflows/pages.yml` 을 만든다(`push: main` + `workflow_dispatch`, `permissions: contents read · pages write · id-token write`, Godot 4.7.2 + 템플릿 설치, import, export, 스모크, upload-pages-artifact, deploy-pages) — completion criterion: DoD 1·2번째 항목
- [ ] S2. 워크플로가 쓰는 다운로드 URL 을 실제로 확인하고 고친다 — completion criterion: DoD 3번째 항목 (depends: S1)
- [ ] S3. README 에 웹 빌드·로컬 실행·배포 주소 안내를 추가한다 — completion criterion: DoD 4번째 항목 (depends: S1)
