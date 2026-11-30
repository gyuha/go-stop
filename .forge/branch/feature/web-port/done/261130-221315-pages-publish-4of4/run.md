# RUN — 게시: push · Pages 활성화 · main 머지 · 라이브 확인

## 슬라이스별 결과
- S1 `feature/web-port` 에 커밋(f17b1a2)하고 push — ✅ as planned (drive.md·loop.md 는 일시 상태라 커밋에서 뺐다)
- S2 Pages(Source: GitHub Actions) 활성화 — ✅ as planned (`gh api -X POST repos/gyuha/go-stop/pages -f build_type=workflow` → build_type=workflow)
- S3 `main` 으로 머지·push — ✅ as planned (`git push origin feature/web-port:main`: b0996ea..f17b1a2, force 아님. feature/web-port 가 main 의 후손이라 fast-forward)
- S4 배포 run 과 라이브 URL 확인 — ⚠ 주소가 계획과 달랐다: GitHub 가 알려주는 정규 주소는 https://gyuha.com/go-stop/ (사용자 계정의 사용자 페이지에 커스텀 도메인 gyuha.com 이 걸려 있다). 계획의 https://gyuha.github.io/go-stop/ 는 301 로 넘어간다. 확인은 정규 주소로 했다.

## DoD baseline → after
- `git ls-remote --heads origin feature/web-port | wc -l`: 0 → 1
- `gh api repos/gyuha/go-stop/pages --jq .build_type`: 404 → `workflow`
- `git merge-base --is-ancestor feature/web-port origin/main`: 해당 없음 → 종료 0
- `gh run list --workflow pages.yml --branch main --limit 1 ... .conclusion`: run 없음 → `success` (run 46425429077, build 2m18s + deploy 10s, CI 안의 스모크 boot·match 통과)
- `curl -s -o /dev/null -w '%{http_code}' https://gyuha.com/go-stop/`: 미배포 → 200. 계획에 적은 `https://gyuha.github.io/go-stop/` 는 → 301(리다이렉트, `-L` 로 따라가면 200)
- `tools/web_smoke.py --stage match --url https://gyuha.com/go-stop/`: → PASS 종료 0. `--url https://gyuha.github.io/go-stop/`: → PASS 종료 0 (Chromium 이 리다이렉트를 따라간다)

## 기록
- 사용자가 사전 승인한 네 가지 안에서만 행동했다: 브랜치 커밋·push, Pages 활성화, main 으로 fast-forward push, 배포 run 확인. force-push·다른 설정 변경 없음.
- 로컬에서 `git checkout main` 후 머지하지 않고 브랜치 tip 을 직접 `main` 으로 push 했다. 체크아웃하면 forge 상태 루트가 `.forge/branch/feature/web-port/` 에서 `.forge/` 로 바뀌어 loop.md·drive.md 를 못 찾기 때문이다. 결과는 같은 fast-forward 머지다.
- 첫 배포 run 이 한 번에 성공했다. 계획 3of4 에서 확인하지 못했던 템플릿 압축 해제 경로(`templates/`)도 이 run 으로 검증됐다.
- main 에는 이 task 의 봉인 기록이 없다(봉인은 push 뒤에 일어난다). feature/web-port 에만 커밋한다.

## Rulings
- 실행 경로: workflow 대신 직접 실행 (recommended default, auto-selected) — 명령 몇 개를 순서대로 치는 작업이다.
- 확인 주소: 정규 주소 https://gyuha.com/go-stop/ 기준 (auto-selected) — 계획에 적은 주소가 같은 사이트로의 301 이라 같은 대상을 가리킨다. 확인 대상은 바꾸지 않았다.
- main 반영 방식: 로컬 체크아웃 대신 `push origin feature/web-port:main` (auto-selected) — 승인 범위(머지·push, force 금지) 안이고 forge 상태 루트를 유지한다.
- tdd: off (config 기본값, auto-selected).

<!-- followup: fu-29b142260b02 | source: pages-publish-4of4 | task: 29 | date: 2026-11-30 | status: open | taken: - -->
- README 와 pages.yml 주석의 배포 주소를 정규 주소 https://gyuha.com/go-stop/ 로 고친다(지금은 gyuha.github.io 로 적혀 있고 301 리다이렉트로 열리긴 한다).
  근거: gh api repos/gyuha/go-stop/pages 의 html_url 이 http://gyuha.com/go-stop/ 이고 curl -I https://gyuha.github.io/go-stop/ → 301 (main 에 한 번 더 push 해야 해서 이번 승인 범위에서는 하지 않았다).

<!-- followup: fu-f48e12acb94d | source: pages-publish-4of4 | task: 29 | date: 2026-11-30 | status: open | taken: - -->
- Pages 워크플로의 액션을 Node 24 대응 버전으로 올린다(checkout·configure-pages·upload-pages-artifact·deploy-pages).
  근거: 첫 배포 run 의 annotation "Node.js 20 is deprecated ... forced to run on Node.js 24".
