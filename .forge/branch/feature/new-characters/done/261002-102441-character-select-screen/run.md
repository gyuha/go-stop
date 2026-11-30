# RUN — 캐릭터 선택 화면 새로 구성

## 슬라이스별 결과
- S1 `meta/character_card.gd`(`CharacterCard`: 그림·Lv 배지·이름·점당/입장금, 잠금 시 어둡게, 선택 시 연두 테두리), `meta/lobby.gd` 를 새로 작성: `ScrollContainer` 안 3열 `GridContainer` — ✅
- S2 상세 패널(큰 그림·이름·`Lv.N · archetype`·성향·대사·점당/입장·모자란 금액), `[대결 시작]`(잠기면 "입장금 부족"으로 비활성)·`[처음으로]`, `select(id)` — ✅
- S3 시작은 고른 캐릭터로 `app.start_match`. 상대 이름·NPC 레벨(구간 매핑)이 실제 `match_controller.controllers[1].level` 로 확인됨 — ✅
- S4 옛 로비 테스트 수정(`test_meta_flow`: 잠금은 `.locked`, 방 시작은 `select` + `start_button`), `tests/test_lobby.gd` 9개 — ✅
- S5 변이 5종 — 아래

## 결정
- **잠긴 카드는 비활성이 아니라 어둡게 + `locked` + 탭해서 살펴보기 가능, 시작 버튼만 비활성.** 못 가는 캐릭터도 볼 수 있어야 선택 화면의 의미가 있다. loop.md C5 의 테스트 이름을 `locked_cards_dim_and_disabled` → `locked_cards_dim_and_marked` 로 바꿨고(변경 기록 남김), 검사 강도는 같다(잠김 표시·밝기·시작 비활성).
- 처음엔 Lv.1 선택. 판 뒤 로비로 돌아오면 마지막 선택을 유지한다(`selected_id` 보존).

## 발견
- `a.wallet.balance = N` 은 지갑에 반영되지 않는다(실제 값은 `profile["balance"]`). 테스트가 2,000,000냥을 가정했지만 30,000냥이었고, lv10 시작이 막혀 로비 노드에 `_names` 를 읽다 스크립트 오류가 났다.
- **러너는 테스트 도중 SCRIPT ERROR 가 나도 PASS 로 센다**(`obj.failures` 가 비어 있으면 통과). 이번에는 로그에서 찾아냈지만 일반적으로 위험하다 — 별도 개선 후보(이번 범위 밖, 건드리지 않음).
- 눈으로 확인(창 캡처): 3열 카드 6장이 보이고 아래 상세 패널·초록 시작 버튼·중립 처음으로. 카드 그림이 칸 안에 들어간다. (이 캡처는 plan 19 에서 `select_*` 로 보관하며 렌더 검사로 바뀐다. 옛 `07_lobby` 렌더 검사는 새 화면과 맞지 않아 plan 19 가 고친다.)

## DoD 결과
1. `run_all` → `passed=279 failed=0`(270 → +9 LOBBY), lint OK
2. `test_LOBBY_` 9개, 필수 이름 9종(위 이름 변경 반영)
3. 카드 15개·3열·이름/Lv/점당, 30,000냥이면 lv8~15 어둡고 잠김·입장금 표시, 선택 → 상세(이름·grade·대사·큰 그림 텍스처 경로), 시작 → 고른 캐릭터 방·이름·NPC 레벨 매핑, 잠긴 캐릭터는 시작 비활성
4. 스크롤: 그리드가 `ScrollContainer` 자식이고 내용 높이 > 보이는 높이
5. `meta/` 가 1254 원본 경로를 읽지 않음(`test_CHAR_runtime_images_small`), `core/ai` 무변경

## 변이 확인
| 변이 | 잡은 테스트 |
|---|---|
| 잠긴 캐릭터도 시작 활성 | `locked_start_disabled`, `test_META_bankrupt_close_returns_to_lobby` |
| 상세 이름이 선택을 안 따라감 | `detail_follows_selection`, `select_shows_detail` |
| 시작이 항상 lv1 | `start_launches_chosen_character`, `locked_start_disabled`, `match_uses_character_name` |
| 경기 상대 이름이 캐릭터 이름이 아님 | `match_uses_character_name` |
| NPC 레벨 매핑 무시(항상 L1) | `match_uses_character_name` |
