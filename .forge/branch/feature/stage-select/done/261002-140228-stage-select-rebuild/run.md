# RUN — 방(상대) 선택 화면 재구성 (stage_select 레이아웃)

## 슬라이스별 결과
- S1 `tools/make_stage_ui.py` → `assets/stage_select/ui/` 4장(배경·카드 틀 262×350·상세 패널 940×313(여백 95/78)·버튼 780×260) — ✅
- S2 `meta/character_card.gd`(틀·Lv·초상·이름·점당·금테·잠김 0.45 흐림 + "잠김" 배지)와 `meta/lobby.gd` 를 레이아웃 좌표(1080×1920)로 새로 작성: [처음으로]·보유 냥·"상대를 고르세요", 뷰포트(90,250,900×655) 3열 그리드 + 금색 스크롤 막대, 나인패치 상세 패널 위로 걸친 큰 초상, 이름·`Lv.N`·별칭·본문(성격·대사)만 스크롤, 점당/입장료, [대결 시작] — ✅
- S3 옛 로비 테스트 수정(`detail_grade`→`detail_level`+`detail_archetype`, `detail_stake`→`point_value`/`entry_value`/`deficit_label`, 잠긴 카드 `modulate`→부분 알파), 렌더 검사 갱신 — ✅
- S4 `tests/test_stage_select.gd` 8개, 변이 6종 — ✅
- S5 `ev_c22`·자체 시험(total=22), 캡처 3장·docs/07 2.5절 재작성·SOURCES·README·Taskfile(`task stage-art`) — ✅

## 발견
- **옛 로비 테스트 두 개가 스크립트 오류가 났는데도 PASS 였다.** 필드 이름을 바꾸자 `detail_stake`/`detail_grade` 접근 오류가 났지만 러너는 테스트 도중 SCRIPT ERROR 를 실패로 세지 않아 `passed=294 failed=0` 으로 나왔다. 출력에서 직접 찾아 고쳤다(전적 작업에서 처음 발견한 러너 허점이 재현됨 — 별도 개선 후보로 남김).
- Godot 자동 줄바꿈(`AUTOWRAP_WORD`·`WORD_SMART` 둘 다)이 한글을 글자 중간에서 끊었다("승부한/다"). 띄어쓰기에서만 끊도록 글꼴 폭으로 직접 나누는 `_wrap` 을 썼다. 테스트가 줄바꿈을 공백으로 되돌렸을 때 원문과 같고 줄 끝 공백이 없음을 확인한다.
- 레이아웃의 부족 금액 줄 y=1610 은 650으로 늘어난 패널의 아래 테두리와 겹쳤다 → 점당 줄 바로 아래(1585)로 올렸다(문서에 기록).
- 렌더 검사의 "카드가 잠겼을 때 어둡다" 비교를 다른 카드끼리 하면 흐려진 정도가 그림 밝기 차이에 묻혔다(0.83, 문턱 0.85 아슬아슬) → 같은 카드를 잠금/해제로 바꿔 같은 프레임에서 견주도록 바꿨다(0.203 vs 0.257 = 0.79).
- 두 번째 줄 카드는 아래쪽이 뷰포트에 잘려(참고 이미지와 같음) "온전히 보이는 카드" 기준을 카드 전체에서 초상 영역으로 바꿨다.
- 시작 버튼 "초록" 검사는 붉은 버튼 그림으로 바뀌어 `reddish` 로 바꿨다(측정 2153, 문턱 1200).

## DoD 결과 (loop.md C1~C8)
1. `--self-test` → `SELFTEST ok`
2. `check_all` → `ALL CHECKS PASS (22/22)`, ev_c1~c21 유지(총 22)
3. `test_LOBBY_` 9개(이름 9종 유지, 의도 그대로), `test_STAGE_` 8개(필수 이름 8종)
4. 렌더 `RENDER shots=14 errors=0`. 측정: 초상 ink 0.28~0.56(문턱 0.06), 칸 사이 넘침 0.000, 큰 초상 ink 0.50~0.68, 시작 버튼 붉은 픽셀 2153(해제)/0(잠김·0.45)
5. `core/ai` diff 0줄, 캡처 3장 갱신 확인

## 변이 확인
| 변이 | 잡은 테스트 |
|---|---|
| 잠긴 상대도 패널 600 | `detail_panel_states` |
| 부족 금액에 1,000 더함 | `deficit_and_disabled_start` |
| 금색 막대가 안 움직임 | `grid_viewport_and_scroll_thumb` |
| 행 간격 15→30 | `card_geometry`, `grid_viewport_and_scroll_thumb` |
| 비활성 알파 1.0 | `deficit_and_disabled_start` |
| "잠김" 배지 숨김 | `test_LOBBY_locked_cards_dim_and_marked` |

## 남은 한계
- 상세 초상은 이미 줄여 둔 정사각형(`avatars/ui/`)을 contain 으로 그려 참고 이미지의 원본 포즈 비율과 조금 다르다(패널 위로 걸치는 것은 같음).
- 값 글자 검사는 존재 위주이고 내용은 `test_STAGE_`/`test_LOBBY_` 가 본다.
