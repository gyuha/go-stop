<!-- forge-slug: pages-publish-4of4 -->
<!-- task: 29 -->
<!-- priority: low -->
<!-- part: 4/4 -->
<!-- tdd: off -->
# 게시: push · Pages 활성화 · main 머지 · 라이브 확인

## Goal / Non-goals
- Goal: 사용자가 이번 루프에서 사전 승인한 네 가지(loop.md 의 예외)만으로 `https://gyuha.github.io/go-stop/` 가 열리게 한다.
- Non-goals: force-push, 다른 저장소·설정 변경, 비밀값 등록, 승인 목록 밖의 어떤 공개 행위.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- Definition of Done:
  - `git ls-remote --heads origin feature/web-port | wc -l` → 1 (착수 전 0 — forward check)
  - `gh api repos/gyuha/go-stop/pages --jq .build_type` → `workflow` (착수 전 404 — forward check)
  - `git log origin/main --oneline -1` 이 `feature/web-port` 의 머지를 포함 (`git merge-base --is-ancestor feature/web-port origin/main` 종료 코드 0 — forward check)
  - `gh run list --workflow pages.yml --branch main --limit 1 --json conclusion --jq '.[0].conclusion'` → `success` (external — 늦으면 waiting)
  - `curl -s -o /dev/null -w '%{http_code}' https://gyuha.github.io/go-stop/` → 200 (external)
  - `/Users/gyuha/.local/share/mise/installs/python/3.14.2/bin/python tools/web_smoke.py --stage match --url https://gyuha.github.io/go-stop/` 종료 코드 0 (external)

## Work slices
- [ ] S1. 작업물을 `feature/web-port` 에 커밋하고 push 한다 — completion criterion: DoD 1번째 항목
- [ ] S2. Pages(Source: GitHub Actions)를 `gh api` 로 활성화한다 — completion criterion: DoD 2번째 항목 (depends: S1)
- [ ] S3. `main` 으로 머지하고 push 한다(force 금지) — completion criterion: DoD 3번째 항목 (depends: S2)
- [ ] S4. 배포 run 과 라이브 URL 을 확인한다 — completion criterion: DoD 4~6번째 항목 (depends: S3)
