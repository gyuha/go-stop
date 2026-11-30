# RUN — Godot 4.7.2 프로젝트 골격, 카드 데이터, 시드 RNG, 자체 테스트 러너

## 슬라이스별 결과
- S1 project.godot(4.7·GL Compatibility·720×1280·세로·canvas_items/expand), 임시 main.tscn, `.gitignore`에 `.godot/` — ✅ as planned
- S2 `data/cards.json`(50장), `core/card.gd`, `core/card_db.gd` — ✅ as planned (`class_name` 사용. `tests/gd.sh`가 매번 import를 먼저 돌리므로 안전)
- S3 `core/rng.gd`(시드 Fisher–Yates, 상태 저장·복원, `derive`) — ✅ as planned
- S4 `tests/test_case.gd`·`run_all.gd`·`gd.sh`·`lint.sh` — ✅ as planned (⚠ 러너가 비동기 `await`를 지원하도록 `_initialize`를 코루틴으로 둠 — 이후 plan 7의 프레젠터 테스트용)
- S5 `tests/test_cards.gd`(7개)·`test_rng.gd`(4개) — ✅ as planned (피 환산 합 30: 일반 22 + 쌍피 2×2 + 보너스 2×2)

## DoD baseline → after
1. 오류 출력 수: 파일 없음(실패) → 0
2. 카드 수: 파일 없음 → 50
3. `RESULT`: 러너 없음 → `passed=11 failed=0`
4. `test_deck_composition` PASS: 없음 → 1줄
5. 금지 패턴(core): 0 → 0 (회귀 가드, 처음부터 통과하는 것이 정상) · `core/rng.gd` 존재
6. `LINT files=7 errors=0`: 스크립트 없음 → 통과

## 음성 확인
- 일부러 실패하는 테스트를 넣으면 `FAIL …` 와 `failed=1`이 나온다.
- 일부러 문법이 깨진 `.gd`를 넣으면 `LINT files=8 errors=1`로 잡힌다. 둘 다 원복함.

## 계획과 달라진 점·결정
- 린트는 `--check-only`를 쓰되 출력의 `SCRIPT ERROR|Parse Error|ERROR:`도 오류로 센다(종료코드만으로는 놓칠 수 있어서).
- `ai/ game/ meta/ services/ assets/` 빈 디렉터리를 만들었다(git은 빈 디렉터리를 추적하지 않음, 후속 계획에서 채워짐).
- Godot 4.7.2는 `.gd.uid` 파일을 만든다. 추적 대상이다(삭제하지 말 것).
