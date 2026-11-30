# Follow-ups

<!-- followup: fu-458557d12b58 | source: web-smoke-2of4 | task: 27 | date: 2026-11-30 | status: open | taken: - -->
- 웹 매치 화면에서 반복되는 WebGL `INVALID_OPERATION` 경고(bindBuffer·bufferSubData)의 원인을 찾는다.
  근거: tools/web_smoke.py --stage match 중 콘솔에 수십 건 — 화면은 정상 렌더, 원인 미확인.

<!-- followup: fu-09fe1a8dabdd | source: web-smoke-2of4 | task: 27 | date: 2026-11-30 | status: open | taken: - -->
- 웹 스모크에 결과 화면(`screen: result`)까지 가는 단계를 추가한다.
  근거: 현재 --stage match 는 매치 진입과 카드 한 장까지만 확인하고 결과 화면은 거치지 않는다.
