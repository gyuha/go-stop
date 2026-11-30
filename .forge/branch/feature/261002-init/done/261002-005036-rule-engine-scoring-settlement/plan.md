<!-- forge-slug: rule-engine-scoring-settlement -->
<!-- task: 4 -->
<!-- part: 4/9 -->
<!-- tdd: off -->
# 점수·고/스톱·박·나가리·정산

## Goal / Non-goals
- Goal: `docs/03-game-rules.md` 4·5·6절을 구현한다. 시나리오 S13~S23을 통과시키고, 문서가 지목한 기존 서버 버그 B1~B7·B9·B10을 **회귀 테스트로 고정**한다.
- Non-goals: 머니 지갑 반영(plan 8), NPC의 고/스톱 판단(plan 6), 멍박·연뻑(옵션 필드만).

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고 문서: `docs/03-game-rules.md` 4~7절, `docs/01-legacy-analysis.md` 1.3절(버그 표). 공식은 문서 5.1절을 그대로 쓴다
- Definition of Done:
  1. `bash tests/gd.sh -s res://tests/run_all.gd | tail -1` → `RESULT passed=N failed=0`
  2. `bash tests/gd.sh -s res://tests/run_all.gd | grep '^PASS' | grep -oE 'test_S(1[3-9]|2[0-3])_' | sort -u | wc -l` → `11` (사전 상태: 0)
  3. 회귀 테스트 이름이 모두 존재: `5광=15점`, `3고 ×2·5고 ×8`, `흔들기 3회 ×8`, `피박 경계(승자 피 10장)`, `나가리 다음 판 배수 증가(0원 아님)`, `고 이후 점수 정체 시 재질문 없음`, `선 결정은 월 비교` — `bash tests/gd.sh -s res://tests/run_all.gd | grep -cE '^PASS.*(five_kwang_15|go_multiplier|shake_multiplier|pee_bak_boundary|nagari_multiplier_accumulates|go_requires_higher_score|dealer_by_month)'` → `7` 이상
  4. 정산은 `min(지불액, 보유금)` 올인 상한을 적용한다 (`test_S22_all_in_cap` 통과)
  5. 한 판이 `End` 이벤트로 끝나고 `GameState.result`에 승자·점수·배수 내역·지불액·나가리 여부가 있다

## Work slices
- [ ] S1. `core/scoring.gd` — 광(3광 비광 포함 2점·제외 3점·4광 4점·5광 15점), 고도리 5, 홍·청·초단 각 3, 열·띠 5장부터 +1, 피 10장(환산)부터 +1. 점수 구성 내역(breakdown) 반환 — completion criterion: `test_S13_*`, `test_S14_*` 통과
- [ ] S2. 고/스톱 — 7점 이상일 때 `GoStop` 결정 대기, **직전 고 시점 점수보다 높을 때만** 재질문(`last_go_score`), 마지막 턴 7점이면 자동 스톱, 상대가 고한 뒤 내가 스톱하면 역전승·고박 판정 — completion criterion: `test_S15_*`, `test_S16_*`, `test_S20_*`, `test_S21_*` 통과 (depends: S1)
- [ ] S3. `core/settlement.gd` — 03문서 5.1 공식 전체(기본, 고 배수 `2^max(0,고-2)`, 흔들기 배수 `2^(흔들기+폭탄)`, 피박(승자 피 점수가 있고 패자 피 환산 ≤ 5)·광박·고박, 나가리 배수), `RuleConfig`의 옵션 반영, 올인 상한 — completion criterion: `test_S17_*`, `test_S18_*`, `test_S19_*`, `test_S22_*` 통과 (depends: S1, S2)
- [ ] S4. 판 종료 — 스톱·총통·삼뻑·나가리(양쪽 손패 소진 + 승자 없음). 나가리 연속 수를 `GameState`와 다음 판 `new_game` 인자로 전달. 선 결정(첫 판: 광 카드 뽑기를 **월 비교**로, 다음 판: 직전 승자, 나가리면 유지) — completion criterion: `test_S19_*`, `test_S23_*` 통과 (depends: S3)
- [ ] S5. `tests/test_scoring.gd`, `tests/test_settlement.gd` — 시나리오 S13~S23과 위 회귀 테스트 7종. 이름 규칙 `test_S13_...`, 회귀는 DoD 3의 키워드를 이름에 포함 — completion criterion: DoD 1~5 (depends: S4)
