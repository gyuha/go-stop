<!-- forge-slug: godot-project-bootstrap -->
<!-- task: 1 -->
<!-- part: 1/9 -->
<!-- tdd: off -->
# Godot 4.7.2 프로젝트 골격, 카드 데이터, 시드 RNG, 자체 테스트 러너

## Goal / Non-goals
- Goal: `docs/04-architecture.md` 2절 구조의 빈 Godot 프로젝트와, 이후 모든 계획이 쓰는 **테스트 러너·래퍼·린트 스크립트·카드 데이터·시드 RNG**를 만든다.
- Non-goals: 규칙 로직, 화면, 서비스. GUT/GdUnit4 설치(자체 러너 사용). Android 내보내기 설정.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고 문서: `docs/02-engine-selection.md` 5절(스택), `docs/04-architecture.md` 2·4절, `docs/03-game-rules.md` 1절(카드 구성)
- Definition of Done:
  1. `test -f project.godot && bash tests/gd.sh --quit-after 5 2>&1 | grep -ciE 'error'` → `0` (사전 상태: project.godot 없음 → 실패. 앞의 `test -f`가 명령이 실제로 돈다는 증거)
  2. `python3 -c "import json;d=json.load(open('data/cards.json'));print(len(d))"` → `50` (사전 상태: 파일 없음 → 실패)
  3. `bash tests/gd.sh -s res://tests/run_all.gd | tail -1` → `RESULT passed=N failed=0` 이고 N ≥ 8 (사전 상태: 러너 없음 → 실패)
  4. 같은 출력에 `PASS tests/test_cards.gd::test_deck_composition` 줄이 있다 (광5·열9·띠10·피26=50장 단언)
  5. `grep -rn '\.shuffle()\|randi()\|randf()\|randomize()' core | wc -l` → `0` 이고 `ls core/rng.gd` 성공
  6. `bash tests/lint.sh | tail -1` → `LINT files=N errors=0` (N ≥ 5)

## Work slices
- [ ] S1. `project.godot` — Godot 4.7 `config_version=5`, `features=("4.7","GL Compatibility")`, 뷰포트 720×1280, stretch `canvas_items`+`expand`, 세로 방향, 메인 씬은 임시 빈 씬(후속 계획에서 교체). `.gitignore`에 `.godot/` 추가 — completion criterion: DoD 1
- [ ] S2. `data/cards.json` — `old/matgo-server/src/data/defaultMatgoCards.json`에서 `id 0~49`만 옮긴다(필드: id, num, cardType, tag, image). `core/card.gd`(RefCounted, 월·종류·태그 상수 `Card.Type`/`Card.Tag`, 피 환산 `pee_value()` 일반=1·쌍피/보너스=2), `core/card_db.gd`(로더). 반드시 `class_name`을 쓰지 말고 `preload` 상수를 쓰거나, 쓰더라도 `tests/gd.sh`가 import를 먼저 돌리게 한다 — completion criterion: DoD 2, 4
- [ ] S3. `core/rng.gd` — `RandomNumberGenerator` 인스턴스 기반 시드 RNG. Fisher–Yates `shuffled(arr)`, `range(a,b)`, 상태 저장·복원(`get_state`/`set_state`), 파생 RNG(`derive(label)`). 전역 `randi()`/`shuffle()` 금지 — completion criterion: DoD 5, `test_rng_same_seed_same_shuffle`·`test_rng_state_restore` 통과 (depends: S1)
- [ ] S4. `tests/test_case.gd`(단언 헬퍼: `assert_eq`, `assert_true`, `assert_false`, `assert_ne`, 실패 메시지 누적), `tests/run_all.gd`(SceneTree 확장. `res://tests/test_*.gd`를 찾아 `test_*` 메서드를 실행. 한 줄씩 `PASS <경로>::<함수>` / `FAIL <경로>::<함수>: <사유>`, 마지막 줄 `RESULT passed=N failed=M`, 실패 또는 N==0이면 종료코드 1), `tests/gd.sh`(`godot --headless --path . --import`를 조용히 먼저 돌리고 인자를 그대로 `godot --headless --path .`에 전달하는 래퍼), `tests/lint.sh`(`core ai game meta services tests` 아래 모든 `.gd`를 `godot --headless --path . --check-only -s <res경로>`로 검사해 `LINT files=N errors=M` 출력, M>0이면 종료코드 1) — completion criterion: DoD 3, 6 (depends: S1)
- [ ] S5. `tests/test_cards.gd` — 덱 구성(50장, 광5·열9·띠10·피26), 고도리 3장(2·4·8월 열), 단 조합(홍단 1·2·3월 띠, 초단 4·5·7월 띠, 청단 6·9·10월 띠), 비광 1장, 국진 1장, 쌍피 2장+보너스 2장, 피 환산 합 — completion criterion: DoD 4 (depends: S2, S4)
