<!-- forge-slug: integration-e2e-and-ci -->
<!-- task: 9 -->
<!-- part: 9/9 -->
<!-- tdd: off -->
# 통합 검증·CI 정의·문서 동기화

## Goal / Non-goals
- Goal: 전체를 한 번에 검증하는 진입점과 CI 정의를 만들고, 구현 결정(Godot 4.7.2, 자체 테스트 러너, 실행 방법)을 `docs/`에 동기화한다. 루프의 stop-condition C1~C11을 한 번에 돌리는 `tests/check_all.sh`를 둔다.
- Non-goals: 실제 Android 빌드·서명·스토어 설정, GitHub Actions 실제 실행(로컬 검증 불가), 시각적 QA.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고 문서: `docs/08-roadmap.md` 0단계, `docs/09-testing-and-qa.md` 4절, `docs/02-engine-selection.md` 5절
- Definition of Done:
  1. `bash tests/check_all.sh` → 종료코드 0이고 마지막 줄이 `ALL CHECKS PASS (11/11)` (사전 상태: 스크립트 없음 → 실패). 스크립트는 `.forge/branch/*/loop.md`가 아닌 **자체 목록**으로 C1~C11과 같은 명령을 실행한다 — 각 항목을 `OK Cn` / `FAIL Cn <사유>`로 출력
  2. `check_all.sh`가 **실패를 실제로 감지함**을 증명하는 음성 테스트: `bash tests/check_all.sh --self-test` → 의도적으로 깨뜨린 임시 입력(예: `RESULT passed=3 failed=1` 모사)에 `FAIL`을 내고 종료코드 1을 반환 (`SELFTEST ok`)
  3. `python3 -c "import yaml;yaml.safe_load(open('.github/workflows/ci.yml'));print('ok')"` → `ok`, `grep -c 'tests/check_all.sh\|run_all.gd' .github/workflows/ci.yml` ≥ 1, 워크플로우에 `godot` 4.7.2 내려받기 단계와 테스트 단계가 있다
  4. 문서 동기화: `grep -rn 'GUT\|GdUnit4' docs/02-engine-selection.md docs/09-testing-and-qa.md | grep -vc '자체 러너'` 가 0이 되도록 "GUT 또는 GdUnit4" 표기를 "자체 러너(tests/run_all.gd)"로 고치거나 병기한다 — 그리고 `grep -c 'check_all.sh' docs/09-testing-and-qa.md` ≥ 1, 루트 `README.md`에 실행 방법 3줄(임포트, 전체 테스트, 시뮬레이션) 추가
  5. `bash tests/lint.sh | tail -1` → `LINT files=N errors=0`, N ≥ 40
  6. `bash tests/gd.sh -s res://tests/run_all.gd | tail -1` → `failed=0`, N ≥ 150

## Work slices
- [ ] S1. `tests/check_all.sh` — C1~C11을 순차 실행해 요약. `--self-test` 포함 — completion criterion: DoD 1, 2
- [ ] S2. `.github/workflows/ci.yml` — ubuntu-latest, Godot 4.7.2 headless 다운로드(버전 환경변수), `bash tests/check_all.sh` 실행 — completion criterion: DoD 3
- [ ] S3. 문서 동기화(DoD 4)와 루트 `README.md` — completion criterion: DoD 4
- [ ] S4. 부족한 테스트 보강 — C1의 N ≥ 150, C8 이름 8종, C10의 N ≥ 40이 비는 곳을 채운다(기능 테스트로 채우고 의미 없는 테스트로 숫자만 맞추지 않는다) — completion criterion: DoD 5, 6 (depends: S1)
