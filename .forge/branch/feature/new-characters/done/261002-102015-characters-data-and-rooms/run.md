# RUN — 캐릭터 15명 데이터와 15단계 방 테이블

## 슬라이스별 결과
- S1 `tools/make_avatar_ui.py` → `assets/avatars/ui/<id>.png`(512)·`<id>_s.png`(256) 30장(4.4MB, 원본 19MB) — ✅
- S2 `data/rooms.json` 15단계, `Rooms.all()` 이 `characters.json` 과 레벨로 합침, `Rooms.ai_level`(1~5→L1, 6~10→L2, 11~15→L3), `app.gd` 가 이름=캐릭터 이름·AI 매핑 사용 — ✅
- S3 옛 얼굴 `00~11.png`(+`.import`) 24개 `git rm`, 코드·데이터 참조 0 — ✅
- S4 옛 7방 가정 테스트 수정: `test_economy`(15명, 30,000냥 → lv1~lv7), `test_meta_flow`(잠금 lv8~15·통계 방 이름), `smoke_scenes`(15), `test_ui_screen`·`render_check`(점당 100냥을 유지하려 `lv3`→`lv5`, 레벨 라벨 "레벨5") — ✅. 검증 의도는 그대로, 값만 새 표로.
- S5 `tests/test_characters.gd` 8개 — ✅
- S6 docs/06 판돈표 15단계·첫 지급 문구, docs/08 한 줄, SOURCES — ✅

## 결정·발견
- 판돈은 점당 10~10,000 을 15단계로(10,20,30,50,100,150,250,400,600,1000,1500,2500,4000,6000,10000), 입장금=점당×100 → 파산 기준(1,000냥)·첫 지급(30,000)은 그대로. 30,000냥이면 점당 250냥(lv7)까지 입장.
- `NpcController.level_for_room`(옛 7방 매핑)은 `ai/` 라 건드리지 않았다. 이제 아무도 부르지 않는 죽은 코드이며 `test_ai` 의 옛 테스트만 그것을 확인한다 — 별도 정리 대상(보고만).
- 옛 7단계 저장 파일의 `lv1~lv7` 은 찾아지지만 판돈은 새 표를 따른다(lv3: 100→30). 진행 중 저장 판의 점당이 바뀔 수 있는 호환 한계.
- **로비(옛 화면)는 이 작업에서 손대지 않았다.** 새 데이터로 15개 버튼을 그대로 그려 동작은 하지만 렌더 검사 `07_lobby`(잠긴 방 초록 ≤400)가 15개 버튼 때문에 실패한다 → plan 18 에서 화면을 새로 만들며 해결(plan 19 에서 렌더 검사 갱신).

## DoD 결과
1. `run_all` → `passed=270 failed=0` (258 → +8 CHAR, 옛 테스트 수정 포함), lint 83 OK, smoke 7/7, asset_check OK
2. `test_CHAR_` 8개 PASS, 필수 이름 8종
3. 판돈표·`cheapest_entry==1000`·`unlocked(30000)`=lv1~lv7 테스트로 확인
4. 옛 얼굴 0개, `core/ai` diff 0줄, `characters.json` diff 0줄

## 변이 확인
| 변이 | 잡은 테스트 |
|---|---|
| AI 구간 경계 `<=5` → `<=6` | `ai_level_bands` |
| lv6/lv7 점당 맞바꿈 | `stakes_monotonic` |
| 큰 그림 경로를 없는 파일로 | `roster_matches_characters_json`, `runtime_images_small` |
