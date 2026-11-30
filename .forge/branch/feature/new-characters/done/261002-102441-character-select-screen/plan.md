<!-- forge-slug: character-select-screen -->
<!-- task: 18 -->
<!-- part: 2/3 -->
<!-- tdd: off -->
# 캐릭터 선택 화면 새로 구성

## Goal / Non-goals
- Goal: `meta/lobby.gd` 를 새로 만든다. 위: 보유 냥 + "상대를 고르세요". 가운데: 스크롤되는 3열 카드 그리드(카드마다 작은 그림·"Lv.N"·이름·"점당 X냥"; 입장금이 모자라면 어둡게 + "입장 N냥" + 비활성). 아래 고정 상세 패널: 큰 그림, 이름, 성향 한 줄(archetype), 외모·성향 요약, 대사("…"), "점당 · 입장" 줄, 초록 [대결 시작](잠긴 캐릭터면 비활성 + "입장금 부족"), 중립 [처음으로]. 카드를 탭하면 선택(연두 테두리)되고 상세가 바뀐다. 시작 버튼이 선택한 캐릭터로 `app.start_match(room)`. 처음엔 입장 가능한 캐릭터 중 가장 높은 레벨이 아니라 **첫 번째(Lv.1)** 선택.
- Non-goals: 말풍선·음성, 경기 화면 안의 초상화, 규칙/경제 변경.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고: plan 1 이 만든 `Rooms.all()` 항목(name·grade·level·point·money·avatar·portrait·signature_line…), `meta/ui.gd`(`page`, `button`, 스타일), `UiTheme`, 기존 `meta/lobby.gd`(`room_buttons`·`balance_label`·`back_button`·`setup`·`refresh` 계약), `tests/test_meta_flow.gd`, `tests/smoke_scenes.gd`
- Definition of Done:
  1. `run_all` → `failed=0`(옛 로비 테스트는 새 흐름으로 고치되 의도 유지: 잠긴 방은 시작 불가, 방 선택 → 게임 시작, 파산 팝업 흐름)
  2. `test_LOBBY_` PASS ≥ 8, 이름에 `cards_15` `card_content` `locked_cards_dim_and_marked` `select_shows_detail` `start_launches_chosen_character` `locked_start_disabled` `detail_follows_selection` `scrolls` `match_uses_character_name` 포함
  3. 동작: 카드 15개(`room_buttons` 키 lv1~lv15), 각 카드에 이름·Lv·점당이 보임, 30,000냥이면 lv8~lv15 비활성·어둡게(`modulate` 명도 < 해금 카드), 선택하면 상세의 이름·archetype·대사·큰 그림 텍스처가 그 캐릭터 것, 시작 버튼이 선택 캐릭터로 매치를 열고 `names[1]` 이 캐릭터 이름, `seat_kinds` 의 NPC 레벨이 구간 매핑대로, 잠긴 캐릭터 선택 시 시작 비활성
  4. 스크롤: 그리드가 `ScrollContainer` 안에 있고 내용 높이 > 보이는 높이
  5. `meta/` 안에 1254 원본 경로 로드 없음, `core/`·`ai/` 무변경
  6. 변이: (a) 잠금 비활성 제거 → `locked_*` 실패 (b) 상세가 선택을 따라가지 않음 → `detail_follows_selection` 실패 (c) 시작이 항상 lv1 로 → `start_launches_chosen_character` 실패

## Work slices
- [ ] S1. 그리드 카드(버튼 서브클래스 또는 `Button`+자식 노드)와 `ScrollContainer`, 선택 테두리, 잠금 표시 — completion criterion: `cards_15` `card_content` `locked_cards_dim_and_marked` `scrolls`
- [ ] S2. 상세 패널·시작/뒤로 버튼·선택 상태(`select(room_id)`·`selected_id`), 큰 그림은 선택할 때 로드 — completion criterion: `select_shows_detail` `detail_follows_selection` `locked_start_disabled`
- [ ] S3. 시작 흐름과 경기 이름·AI 매핑 연결 확인 — completion criterion: `start_launches_chosen_character` `match_uses_character_name`
- [ ] S4. 옛 로비 테스트·스모크 수정, `tests/test_lobby.gd` — completion criterion: DoD 1, 2
- [ ] S5. 변이 3종 확인을 run.md 에 기록 — completion criterion: DoD 6
