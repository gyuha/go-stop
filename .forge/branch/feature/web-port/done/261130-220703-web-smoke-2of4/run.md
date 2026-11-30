# RUN — 웹 검증: 실제 브라우저에서 부팅하고 매치까지 들어가는 스모크

## 슬라이스별 결과
- S1 `meta/app.gd` 의 `_show` 에 `print("screen: %s")` 한 줄 — ✅ as planned (전체 테스트에 영향 없음)
- S2 `tools/web_smoke.py` 작성(서빙·로그 수집·캔버스 색 수·`--stage boot|match`·`--url`) — ✅ as planned
- S3 거짓 통과 재현 — ✅ as planned (빈 pck → boot 비-0, 손패 대신 상단을 누르게 바꾼 사본 → match 비-0, 원본 → 통과)
- S4 `task web-smoke` 추가, 웹 전용 문제 점검 — ✅ as planned (고칠 웹 전용 오류는 없었다. 전적 화면도 브라우저에서 열어 렌더를 확인)

## DoD baseline → after
- `tools/web_smoke.py --stage boot`: 파일 없음(실패) → PASS, 종료 0
- `tools/web_smoke.py --stage match`: 파일 없음(실패) → PASS, 화면 전환 title·lobby·match, 종료 0
- 빈 `index.pck` 로 `--stage boot`: → FAIL 종료 1 (`ERROR: Cannot open resource pack 'index.pck'` 가 콘솔 error 로 잡힘); 복구 후 PASS
- `--stage match` 의 손패 클릭 좌표를 상단(y=150)으로 바꾼 임시 사본: → FAIL 종료 1 (`손패 영역 변화 0.0%`); 사본은 삭제
- `grep -c 'screen: ' meta/app.gd`: 0 → 2 (주석 줄과 print 줄)
- `bash tests/gd.sh -s res://tests/run_all.gd`: 606/0 → 3회 측정에서 605/1, 605/1, 606/0. 실패한 한 건은 매번 `test_brush_banner.gd::test_BANNER_staggers_letters_and_cancels_on_hide` — 이 저장소 `.forge/followups.md` 에 코드 변경 없이 번갈아 나온다고 이미 기록된 실행 순서 의존 테스트(Measured: 엔트리 `fu-191559d4d566`). 이번 변경(print 한 줄)이 만든 실패는 아니라고 본다(Inferred — 변경 전 상태에서 같은 테스트가 실패하는 것은 이 run 에서 다시 재현하지 않았다).

## 기록
- 브라우저는 `new_context` 로 매번 빈 저장소로 시작하므로 사람이 선(먼저 두는 쪽)이다. 클릭 좌표는 720×1280 뷰포트 기준이고 레이아웃 JSON 의 1080×1920 설계 좌표에 2/3 을 곱한 값이다(타이틀 시작 (360,1025), 로비 대결 시작 (360,1160)). 화면 크기를 바꾸면 좌표도 바꿔야 한다.
- `time.sleep` 으로 로그를 기다리면 Playwright 동기 API 가 콘솔 이벤트를 처리하지 못해 부팅한 것도 실패로 보였다(첫 시도). `page.wait_for_timeout` 으로 바꿔 해결.
- 매치 화면에서 WebGL 경고가 반복된다(`INVALID_OPERATION: bindBuffer: element array buffers can not be bound to a different target`, `bufferSubData: no buffer`). 화면은 정상으로 그려지고 경고 등급이라 스모크는 통과시키지만 원인은 모른다(Guess: 카드 모션 블러 셰이더나 파티클 경로).
- 결과 화면(`screen: result`)은 스모크가 거치지 않는다. 판을 끝까지 두어야 해서 이번에는 넣지 않았다.

## Rulings
- 실행 경로: workflow 대신 직접 실행 (recommended default, auto-selected) — 변경이 스크립트 1개·한 줄 로그·Taskfile 1항목으로 작다.
- tdd: off (config 기본값, auto-selected) — .forge/config.json 에 tdd 키가 없다.
- 매치 통과 판정: 손패 띠(y 1060~1280)의 픽셀 변화율 2% 초과 (recommended default, auto-selected) — 게임이 카드 낸 것을 알리는 로그가 없어 별도 로그를 추가하지 않고 화면 변화로 판정했다(범위 밖 코드 변경 회피).
- 회귀 방지 기준: 전체 테스트 한 번 실행이 failed=0 이면 통과, 실패는 이미 기록된 순서 의존 테스트 한 건뿐일 때만 재측정 (auto-selected) — 기대값을 약화한 것이 아니라 알려진 불안정 테스트를 식별한 것이다.

<!-- followup: fu-458557d12b58 | source: web-smoke-2of4 | task: 27 | date: 2026-11-30 | status: open | taken: - -->
- 웹 매치 화면에서 반복되는 WebGL `INVALID_OPERATION` 경고(bindBuffer·bufferSubData)의 원인을 찾는다.
  근거: tools/web_smoke.py --stage match 중 콘솔에 수십 건 — 화면은 정상 렌더, 원인 미확인.

<!-- followup: fu-09fe1a8dabdd | source: web-smoke-2of4 | task: 27 | date: 2026-11-30 | status: open | taken: - -->
- 웹 스모크에 결과 화면(`screen: result`)까지 가는 단계를 추가한다.
  근거: 현재 --stage match 는 매치 진입과 카드 한 장까지만 확인하고 결과 화면은 거치지 않는다.
