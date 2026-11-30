<!-- forge-slug: character-win-lose-lines -->
<!-- task: 4 -->
<!-- tdd: on -->
# 캐릭터별 승리·패배 대사 10개씩 작성하고 결과 화면에 보여 주기

## Goal / Non-goals
- Goal: 15명의 캐릭터마다 **승리 대사 10개 · 패배 대사 10개**(총 300개)를 쓰고, 판이 끝났을 때 결과 화면의 상대 대사 자리에 판 결과에 맞는 대사를 보여 준다.
- Non-goals: 판 화면 말풍선·종료 다이얼로그에 대사 추가, 나가리 전용 대사, 로비·상세 화면의 대표 대사 변경, 대사 음성·효과음, 저장 파일(프로필) 구조 변경, 연속 중복 방지(직전 대사 기억).

### 정한 규칙 (그릴링 결과)
| 항목 | 내용 |
|---|---|
| 시점 | **캐릭터 시점.** 승리 대사 = 그 캐릭터가 이겼을 때(플레이어가 졌을 때), 패배 대사 = 그 캐릭터가 졌을 때(플레이어가 이겼을 때) |
| 보여 주는 곳 | 결과 화면의 기존 `opponent_line` 자리(상대 이름 아래). 화면·레이아웃 변경 없음 |
| 승패별 선택 | 플레이어 승(`winner == 0`) → 그 캐릭터의 **패배 대사**, 플레이어 패(`winner == 1`, **중도 포기 포함**) → **승리 대사**, 나가리(`winner < 0`) → 기존 **대표 대사**(`signature_line`) 유지 |
| 고르는 방식 | **완전 무작위**(10개 중 균등, 직전 것 제외 없음). 테스트는 난수 생성기를 주입해 결정적으로 검사 |
| 어조 | **성격에 맞춘 재치.** 캐릭터의 `archetype`·`personality`·`signature_line` 말투를 따르고 약간의 유머. 존댓말/반말도 캐릭터를 따른다(예: 민준은 당황한 존댓말, 왕언니는 여유로운 반말) |
| 길이 | 대사 한 줄이 **공백·문장부호 포함 20자 이하**(결과 화면 박스 500px·글씨 40px에서 두 줄). 따옴표 “ ”는 화면에서 붙이므로 데이터에는 넣지 않는다 |
| 겹침 | 한 캐릭터의 20개 안에서 같은 문장 금지, 전체 300개에서도 완전히 같은 문장 금지 |
| 금지 | 욕설·비하, 실존 인물·상표, 실제 돈·내기를 연상시키는 표현("딴 돈", "판돈 가져간다" 등 — 게임 머니는 현금 가치가 없다는 설계 원칙, `docs/06`) |

- 데이터 위치: `assets/avatars/characters.json` 각 캐릭터에 `win_lines`, `lose_lines`(문자열 배열) 추가. `Rooms.all()` 이 방 사전에 그대로 실어 준다.
- 배열이 없거나 비어 있으면(옛 데이터·누락) 화면은 대표 대사로 되돌아간다(결과 화면이 비지 않게).

## Source of truth
- Glossary terms: 승리 대사, 패배 대사, 대표 대사 in .forge/CONTEXT.md
- Related ADRs: none (되돌리기 쉬워 ADR 기준 미충족)
- 참고: `assets/avatars/characters.json`(캐릭터 15명, `signature_line`·`personality`), `services/rooms.gd`(`Rooms.all` 이 캐릭터 필드를 합침), `meta/result.gd`(`_show_opponent`, `opponent_line_label`), `assets/result_screen/layout.json`(`opponent_line` 500×90, 글씨 40), `tests/test_characters.gd`, `tests/test_result_screen.gd`, `tests/check_all.sh`(C17 필수 이름)
- Definition of Done: 아래 "완료 정의" 참고

## Work slices
- [ ] S1. 데이터 규칙 + 대사 작성: 먼저 데이터 규칙 테스트(캐릭터마다 승리·패배 대사가 정확히 10개씩 · 비어 있지 않음 · 20자 이하 · 앞뒤 공백 없음 · 캐릭터 안/전체에서 중복 없음)를 실패하게 쓰고, `characters.json` 15명에 대사 300개를 채워 통과시킨다. `Rooms.all()` 이 `win_lines`/`lose_lines` 를 방 사전에 싣는다 — completion criterion: `test_CHAR_win_lose_lines_*` PASS
- [ ] S2. 결과 화면(depends: S1): `_show_opponent` 가 승패에 맞는 대사 풀에서 하나를 골라 보여 준다(플레이어 승 → 패배 대사, 플레이어 패·중도 포기 → 승리 대사, 나가리·풀 없음 → 대표 대사). 난수 생성기를 주입할 수 있게 한다. 300개가 모두 두 줄 안에 들어가는지도 검사한다 — completion criterion: `test_RESULT_line_follows_outcome`, `test_RESULT_line_falls_back_to_signature`, `test_RESULT_all_lines_fit_two_lines` PASS, `bash tests/render_check.sh` → `errors=0`
- [ ] S3. 검증·문서(depends: S1·S2): `tests/check_all.sh` 의 캐릭터 검증(C17) 필수 이름과 자체 시험에 새 테스트 이름을 넣고, `docs/07-ui-ux-and-assets.md` 에 승리·패배 대사 규칙을 적는다 — completion criterion: 아래 DoD 5·6
- [ ] S4. 사람 검수(depends: S1): 작성한 300개를 사용자가 읽고 어색한 대사를 알려 주면 고친다(완료 정의 7번).

## 완료 정의 (DoD)
각 명령은 작성 시점에 한 번 돌려 사전 상태를 확인했다.

1. `task test | grep -E '^RESULT'` → `failed=0`.
   - 사전 상태: `passed=418 failed=0`. **회귀 방지용이라 이미 통과한다.**
2. `task test | grep -cE '^PASS .*::test_CHAR_win_lose_lines_'` → `≥ 4`.
   - 사전 상태: `0`. 전진 검사(개수·길이·중복·누락 필드 검사 등 최소 4건).
3. `task test | grep -cE '^PASS .*::test_RESULT_(line_follows_outcome|line_falls_back_to_signature|all_lines_fit_two_lines)'` → `3`.
   - 사전 상태: `0`. 전진 검사.
4. 데이터가 실제로 채워졌는지 **내용**으로 확인한다(이름이 아닌 값): `python3 -c "import json;d=json.load(open('assets/avatars/characters.json'))['characters'];print(sum(len(c['win_lines']) for c in d), sum(len(c['lose_lines']) for c in d))"` → `150 150`.
   - 사전 상태: 명령 자체가 `KeyError`로 실패한다(필드 없음). 그래서 이 명령은 사전엔 통과하지 못하는 **전진 검사**다. 개수만 보는 것은 대리 검사이므로 길이·중복은 2번의 테스트가 실제 값으로 검사한다.
5. `task check` → `ALL CHECKS PASS (27/27)`, `task selftest` → `SELFTEST ok`.
   - 사전 상태: 둘 다 통과. 회귀 방지용이며, S3에서 C17이 새 테스트 이름을 요구하도록 바뀐 뒤에도 통과해야 한다.
6. 문서: `grep -c '승리 대사' docs/07-ui-ux-and-assets.md` → `≥ 1`, 그리고 `bash tests/render_check.sh | tail -1` → `RENDER shots=19 errors=0`.
   - 사전 상태: 앞의 것 `0`(전진 검사), 뒤의 것 통과(회귀 방지용).
7. **사람이 확인할 항목(기계로 검사 불가 — 말투·재미·어색함)**: 사용자가 300개를 읽어 어조가 캐릭터와 맞는지 확인하고, 실기기 결과 화면에서 승·패 때 알맞은 대사가 나오고 글이 잘리지 않는지 확인한다.
