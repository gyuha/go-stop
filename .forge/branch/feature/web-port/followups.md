# Follow-ups

<!-- followup: fu-458557d12b58 | source: web-smoke-2of4 | task: 27 | date: 2026-11-30 | status: open | taken: - -->
- 웹 매치 화면에서 반복되는 WebGL `INVALID_OPERATION` 경고(bindBuffer·bufferSubData)의 원인을 찾는다.
  근거: tools/web_smoke.py --stage match 중 콘솔에 수십 건 — 화면은 정상 렌더, 원인 미확인.

<!-- followup: fu-09fe1a8dabdd | source: web-smoke-2of4 | task: 27 | date: 2026-11-30 | status: open | taken: - -->
- 웹 스모크에 결과 화면(`screen: result`)까지 가는 단계를 추가한다.
  근거: 현재 --stage match 는 매치 진입과 카드 한 장까지만 확인하고 결과 화면은 거치지 않는다.

<!-- followup: fu-29b142260b02 | source: pages-publish-4of4 | task: 29 | date: 2026-11-30 | status: open | taken: - -->
- README 와 pages.yml 주석의 배포 주소를 정규 주소 https://gyuha.com/go-stop/ 로 고친다(지금은 gyuha.github.io 로 적혀 있고 301 리다이렉트로 열리긴 한다).
  근거: gh api repos/gyuha/go-stop/pages 의 html_url 이 http://gyuha.com/go-stop/ 이고 curl -I https://gyuha.github.io/go-stop/ → 301 (main 에 한 번 더 push 해야 해서 이번 승인 범위에서는 하지 않았다).

<!-- followup: fu-f48e12acb94d | source: pages-publish-4of4 | task: 29 | date: 2026-11-30 | status: open | taken: - -->
- Pages 워크플로의 액션을 Node 24 대응 버전으로 올린다(checkout·configure-pages·upload-pages-artifact·deploy-pages).
  근거: 첫 배포 run 의 annotation "Node.js 20 is deprecated ... forced to run on Node.js 24".
