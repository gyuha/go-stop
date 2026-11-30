<!-- forge-slug: characters-data-and-rooms -->
<!-- task: 17 -->
<!-- part: 1/3 -->
<!-- tdd: off -->
# 캐릭터 15명 데이터와 15단계 방 테이블

## Goal / Non-goals
- Goal: 옛 NPC 얼굴(00~11.png)을 버리고 `assets/avatars/characters.json` 의 15명을 상대 목록으로 쓴다. (1) `tools/make_avatar_ui.py` 로 원본을 알파 영역 기준으로 잘라 `assets/avatars/ui/<id>.png`(512)·`<id>_s.png`(256) 생성. (2) `data/rooms.json` 을 레벨 1~15 판돈표로(id `lv1`~`lv15`, point/money), `Rooms.all()` 이 `characters.json` 과 레벨로 합쳐 `name`(캐릭터 이름)·`grade`(archetype)·`character`(id)·`appearance`·`personality`·`pose`·`signature_line`·`avatar`(작은 그림)·`portrait`(큰 그림) 를 낸다. (3) `Rooms.ai_level(room)` 구간 매핑(1~5→1, 6~10→2, 11~15→3), `meta/app.gd` 가 이를 쓰고 상대 이름을 캐릭터 이름으로. (4) 옛 얼굴 12장 `git rm`. (5) 옛 7방 가정 테스트를 15명 구조로 고침(의도 유지). (6) docs/06 판돈표·SOURCES.
- Non-goals: 선택 화면 UI(plan 2), AI 코드 수정, 경제 수치(첫 지급 30,000·충전 30,000·파산 1,000) 변경.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고: loop.md "결정", `assets/avatars/characters.json`, `services/rooms.gd`, `meta/app.gd`(108·112·157~163행), `tests/test_economy.gd`(300행대 방 테스트), `tests/test_ai.gd:46`, `docs/06`
- Definition of Done:
  1. `bash tests/gd.sh -s res://tests/run_all.gd | tail -1` → `failed=0`
  2. `test_CHAR_` PASS ≥ 8, 이름에 `roster_matches_characters_json` `no_old_avatars` `stakes_monotonic` `ai_level_bands` `runtime_images_small` `unlock_at_30000` `rooms_ids_stable` `old_save_room_ids_resolve` 포함 (loop.md C4 의 뜻 그대로)
  3. 판돈: 레벨 1~15 의 점당이 10,20,30,50,100,150,250,400,600,1000,1500,2500,4000,6000,10000, 입장금=점당×100, `Rooms.cheapest_entry()==1000`, `Rooms.unlocked(30000)` = lv1~lv7
  4. `ls assets/avatars/[0-9]*.png 2>/dev/null | wc -l` → 0, `git diff --stat main -- core ai | wc -l` → 0, `characters.json`·원본 15장 변경 없음(`git diff --stat main -- assets/avatars/characters.json | wc -l` → 0)
  5. 변이: (a) 매핑 구간 경계 변경 → `ai_level_bands` 실패 (b) 판돈 한 칸 순서 뒤바꿈 → `stakes_monotonic` 실패 (c) 존재하지 않는 이미지 경로 → `roster_matches_characters_json` 또는 `runtime_images_small` 실패

## Work slices
- [ ] S1. `tools/make_avatar_ui.py`(Pillow: 알파 bbox 자르기 → 정사각 투명 캔버스에 맞춤 → 512/256 저장) 실행해 30장 생성, `.import` 포함 — completion criterion: `runtime_images_small`
- [ ] S2. `data/rooms.json` 15단계, `Rooms.all()` 합치기·`ai_level`, `app.gd` 반영(`level_for_room` 호출 제거, 이름 = 캐릭터 이름) — completion criterion: `roster_matches…` `stakes_monotonic` `ai_level_bands` `unlock_at_30000`
- [ ] S3. 옛 얼굴 12장 `git rm`, 코드 참조 0 — completion criterion: `no_old_avatars`
- [ ] S4. 옛 7방 가정 테스트(`test_economy` 방 테스트, `test_meta_flow` 잠금 id, `smoke_scenes` 의 `size()==7`, `test_ui_screen`·`render_check` 의 방 사용)를 새 구조로 수정 — completion criterion: DoD 1
- [ ] S5. `tests/test_characters.gd` 8개 이상(위 이름), 변이 3종 확인 — completion criterion: DoD 2, 5 (depends: S1~S3)
- [ ] S6. docs/06 판돈표·첫 지급 문구, `assets/SOURCES.md` 갱신 — completion criterion: 문서에 15단계 표
