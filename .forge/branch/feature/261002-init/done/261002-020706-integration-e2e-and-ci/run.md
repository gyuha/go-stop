# RUN — 통합 검증·CI 정의·문서 동기화

## 슬라이스별 결과
- S1 `tests/check_all.sh` — C1~C11을 순차 실행하고 `OK Cn`/`FAIL Cn <사유>`로 요약, `--self-test` 포함 — ✅ as planned
- S2 `.github/workflows/ci.yml` — ubuntu-latest, Godot 4.7.2 내려받기, 자체 시험 → 단위 테스트 → 전체 검증 — ✅ as planned (⚠ 로컬에서는 워크플로우를 실행할 수 없어 **YAML 유효성과 내려받기 주소(HTTP 200, 77MB)만 확인**했다)
- S3 문서 동기화(docs/02·04·05·08·09·10, docs/README, 루트 README) — ✅ as planned
- S4 부족한 테스트 보강 — ✅ 이미 충분(203개, 린트 67파일). 숫자를 맞추려고 의미 없는 테스트를 추가하지 않았다

## DoD baseline → after
1. `check_all.sh`: 없음 → `ALL CHECKS PASS (11/11)` (64초)
2. `--self-test`: 없음 → `SELFTEST ok`, 평가 함수를 망가뜨린 변이 5종에서 `SELFTEST FAIL` 확인
3. `ci.yml`: 없음 → YAML 유효, `run_all.gd`/`check_all.sh` 참조 3건, Godot 내려받기 단계 1건
4. 문서: `GUT|GdUnit4`가 '자체 러너' 없이 나오는 줄 2 → 0, `docs/09`의 `check_all.sh` 0 → 2, 루트 README 실행 방법 3줄 + 전체 검증 1줄
5. `LINT files=67 errors=0` (≥40), `run_all passed=203` (≥150)

## 발견한 문제 (자체 시험이 약했다)
- 처음 `--self-test`는 통과했지만 평가 함수를 망가뜨려도 **여전히 통과하는 변이가 3종** 있었다. 위반 사례를 종료 코드 1과 함께 넣어서 종료 코드 검사가 대신 실패를 잡고, 필수 이름 누락 사례는 줄 수 검사가 대신 잡았기 때문이다(내용 검사 자체는 검증되지 않았음). "종료 코드 0이지만 내용이 나쁜" 입력과 "줄 수는 충분하지만 이름만 빠진" 입력, "L3 줄은 실패인데 BENCH ok인 모순 출력"을 추가해 변이 5종을 모두 잡도록 고쳤다.
- 부팅 점검(`--quit-after`)이 실제 사용자 저장소에 `profile.json`을 만들던 것을 `MATGO_SAVE_ROOT` 환경 변수(임시 폴더)로 막았다. `check_all.sh`는 사용자 데이터를 건드리지 않는다.
- 최종 확인 후 사용자 데이터 폴더에는 엔진 폴더(`logs`, `objectdb_snapshots`)만 있다.

## 남은 것 (이 루프의 범위 밖)
실제 광고 어댑터·UMP, 내보내기·서명, 카드 업스케일, 새 BGM·음성, L4, 규칙 도움말, 안전 영역, 실기기 시각 QA. `docs/08` 5절과 `docs/10`에 기록했다.
