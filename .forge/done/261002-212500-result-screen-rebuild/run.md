# RUN — 결과 화면 재구성 (result_screen 레이아웃)

## 정직하게 적어 둘 것
- 이전 작업들처럼 구현을 먼저 하고 일부 기록을 나중에 정리했다. 변이 확인으로 검사가 실제로 잡는지 보았다.
- plan.md 의 `ev_c27` 언급은 잘못된 메모였다. 실제로는 `ev_c26`, 총 26 이다(loop.md C2 가 맞다).
- plan.md S1 의 `runtime_images_small` 이름은 쓰지 않았다. 그림 크기는 `tools/make_result_ui.py` 출력과 C13(자산 검사)로 본다.
- 이 브랜치는 `main`(총 25)에서 땄다. `feature/voices`, `feature/cc0-audio` 도 각자 다음 `ev_cNN`·총계를 `check_all.sh`·README·Taskfile 에 넣었으므로 **병합하면 번호가 충돌한다**(다시 매겨야 함).
- `assets/SOURCES.md` 의 settings_screen 행에 리터럴 `\n` 이 들어 있던 기존 문제는 건드리지 않았다(내 행은 줄을 제대로 나눠 추가).

## 슬라이스별 결과
- S1 `tools/make_result_ui.py` → `assets/result_screen/ui/` 4장(배경 941×1672, 패널 784×261 나인패치 65/58, 확인 버튼 810×270, 로비 버튼 304×101) — ✅
- S2 `meta/result.gd` 새로 작성(레이아웃 읽기, 승/패/나가리, 실제 delta, 보유금, 수식, 내역 토글·스크롤, 상대 그림·대사, 다시하기 조건, 로비 버튼, 파산 유지). `UI.wrap_words`·`UI.fit_font_size` 추가, `ResultPopup.detail_text` static 추출 — ✅
- S3 옛 테스트(`test_meta_flow`, `smoke_scenes`)를 새 필드로 수정, `test_result_screen.gd` 9개, 렌더 `13_result_lose`·`14_result_win`, `ev_c26`+자체시험 7건, docs/07 2.9절, SOURCES, README·Taskfile(`task result-art`) — ✅

## DoD 결과
1. `--self-test` → `SELFTEST ok`, `check_all` → `ALL CHECKS PASS (26/26)`
2. `test_RESULT_` 9개(필수 이름 9종), 전체 테스트 346개 통과
3. 렌더 `RENDER shots=19 errors=0`. 측정: 패배 제목 분홍 904 / 금액 분홍 628·금색 0 / 보유금 281 / 버튼 글자 299 / 로비 붉은 297, 승리 제목 금색 824 / 금액 금색 743·분홍 0 / 수식 280 (문턱 300·100·150)
4. `core/ai` diff 0줄, 캡처 2장 보관

## 변이 확인
| 변이 | 잡은 테스트 |
|---|---|
| 금액 부호를 승패로 정함 | `amount_is_actual_delta` |
| 다시하기 항상 허용 | `can_again_rules`, `opponent_from_room` |
| 금액을 잘라 씀 | `long_amount_keeps_all_digits` |
| 상대를 모르는데 그림 표시 | `opponent_from_room` |

## 발견
- `WalletService.balance` 는 getter 전용이라 테스트에서 대입이 무시됐다 → `profile["balance"]` 를 바꿈(파산 테스트가 이것 때문에 처음 실패).
- Godot 자동 줄바꿈이 한글을 글자 중간에서 끊어 상대 이름·대사는 `UI.wrap_words` 로 띄어쓰기에서만 줄을 바꾼다.
