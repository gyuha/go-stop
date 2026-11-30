# RUN — 렌더링 검사 통합과 문서

## 슬라이스별 결과
- S1 `tests/render_check.gd/.sh` 실제 창 캡처 8장(시작·진행 중·힌트·바닥 선택·국진·결과·로비·타이틀)과 구역별 픽셀 검사 — ✅ as planned (로비·타이틀 2장은 계획보다 추가)
- S2 `docs/ui-shots/*.png` 8장 저장, 눈으로 확인(힌트 화면·로비) — ✅ as planned
- S3 `docs/07` 2.2절 갱신, README·docs/README 갱신 — ✅ as planned
- S4 `check_all.sh`에 `ev_c11`~`ev_c14`와 자체 시험 케이스 추가, `Taskfile.yml`에 `render`·`shots`·`assets` — ✅ as planned

## DoD 결과
1. `bash tests/check_all.sh` → `ALL CHECKS PASS (14/14)` (C11 layout=27 not_piled=1, C12 popup 15줄, C13 `ASSETS used=5 bad=0 undocumented=0`, C14 `RENDER shots=8 errors=0`)
2. `--self-test` → `SELFTEST ok` (새 케이스: 종료 코드 0이어도 내용이 나쁘면 실패, 줄 수는 충분하나 필수 이름 누락 등)
3. 옛 판정 ev_c1~ev_c10 그대로 존재(`grep -c '^ev_c[0-9]\+()'` = 14)

## 빨강→초록 증거
- 시작 화면 카드가 (0,0)에 쌓이는 옛 버그를 되살리면 테스트 9개 실패, 렌더 검사 `RENDER shots=6 errors=11`. 고치면 `errors=0`.
- 측정값으로 정한 임계: 손패 밝은 비율 ≥0.10(측정 0.18~0.25), 손패 간 틈 ≤0.03(측정 0.00), 바닥 ≥0.03, 팝업 연두 테두리 폭 ≥0.7, 국진 초록/빨강 ≥300(측정 ~2500), 로비 초록 ≥800/잠금 ≤400, 타이틀 금색 ≥300.

## 남은 한계
- 이번 사이클에서 C11~C14의 변이 재확인은 하지 않았다(앞 작업들에서 레이아웃·팝업 변이 확인함).
- 실제 광고 어댑터, 폰트 라이선스, 카드 업스케일은 범위 밖으로 그대로 남음.
