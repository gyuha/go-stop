<!-- forge-slug: rule-engine-turn-core -->
<!-- task: 2 -->
<!-- part: 2/9 -->
<!-- tdd: off -->
# 규칙 엔진 핵심: 분배·손패 내기·뒤집기·뻑·쪽·따닥·싹쓸이·보너스·국진

## Goal / Non-goals
- Goal: `docs/03-game-rules.md` 2·3절의 **한 턴 진행 규칙**을 순수 GDScript(`core/`)로 구현한다. 테스트 시나리오 S01~S06, S09, S12를 통과시킨다.
- Non-goals: 흔들기·폭탄·총통·첫뻑 지불·삼뻑(plan 3), 점수·고/스톱·정산·나가리(plan 4), observation·시뮬레이터(plan 5), 화면.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고 문서: `docs/03-game-rules.md` 2~3절, `docs/04-architecture.md` 3절(RuleEngine 인터페이스·이벤트 표). 기존 서버 `old/matgo-server/src/matgo/manager/play/FloorManager.ts`는 알고리즘 참조용이며 코드를 옮기지 않는다
- Definition of Done:
  1. `bash tests/gd.sh -s res://tests/run_all.gd | tail -1` → `RESULT passed=N failed=0`, 이 계획이 추가한 테스트가 전부 포함됨 (사전 상태: 이 계획의 테스트가 없음)
  2. `bash tests/gd.sh -s res://tests/run_all.gd | grep '^PASS' | grep -oE 'test_S(01|02|03|04|05|06|09|12)_' | sort -u | wc -l` → `8`
  3. `grep -rlE 'extends +(Node|Control|CanvasItem|Node2D|Sprite2D|CanvasLayer)' core | wc -l` → `0` 이고 `ls core/rule_engine.gd` 성공
  4. 같은 시드·같은 액션열로 두 번 적용한 최종 상태 해시가 같다 (`test_DET_same_actions_same_hash` 통과)
  5. 잘못된 액션(내 턴이 아님, 손에 없는 카드)은 상태를 바꾸지 않고 오류를 돌려준다 (`test_invalid_action_no_mutation` 통과)

## Work slices
- [ ] S1. `core/rule_config.gd`(03문서 7절의 전 필드와 기본값), `core/game_state.gd`(손패 2, 바닥, 더미, 획득패 2, 뻑 기록, 턴 수, 현재 좌석, 딜러, 대기 중인 결정), `core/action.gd`(PlayCard·SelectFloor·ChooseKookjin·GoStop·DeclareShake 등 타입과 팩토리), `core/game_event.gd`(Deal·Move·Flip·Special·StealPee·Score·Decision·Go·End, 04문서 3.2절 표) — completion criterion: 단위 테스트로 직렬화·복제(`duplicate_state`)가 동작
- [ ] S2. `core/rule_engine.gd` — `new_game(seed, dealer, config)`(셔플·분배 손10×2·바닥8·더미22, 시작 보너스 처리), `pending_decision(state)`, `apply(state, action) -> ApplyResult{events, error}`. 손패 내기 3.1표(바닥 같은 월 0/1/2/3장), 더미 뒤집기, 보너스 카드(손패·뒤집기·바닥), 2장 선택(같은 종류면 자동, 쌍피 우선) — completion criterion: S01·S09 시나리오 통과 (depends: S1)
- [ ] S3. 특수 판정(03문서 3.2표): 쪽, 뻑, 따닥, 뻑 먹기, 자뻑, 싹쓸이(마지막 턴 제외), 상대 피 가져오기(일반 피→쌍피→보너스 순, 없으면 생략). 이벤트로 모두 방출 — completion criterion: S02·S03(뻑 기본 동작)·S04·S05·S06 통과 (depends: S2)
- [ ] S4. 국진(9월 열) 획득 시 `ChooseKookjin` 결정 대기, 선택에 따라 열/쌍피로 전환(이미 획득패에 있는 국진도 반영) — completion criterion: S12 통과 (depends: S2)
- [ ] S5. `tests/test_turn_core.gd` — 시나리오 S01~S06, S09, S12를 **패를 고정한 덱**으로 작성. 테스트 이름은 `test_S01_...`처럼 `S`+두 자리 번호로 시작. 고정 덱 헬퍼(`tests/support/deck_builder.gd`)를 만들어 이후 계획도 쓰게 한다. 결정론·잘못된 액션 테스트 포함 — completion criterion: DoD 1, 2, 4, 5 (depends: S3, S4)
