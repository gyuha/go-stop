# RUN — 게임 중 메뉴 팝업에 설정 합치기

## 정직하게 적어 둘 것
- 요청 문장("메뉴 화면에서 첫 화면에 있는 설정을 합쳤으면")은 해석이 둘이었다: ① 게임 중 메뉴 팝업에 첫 화면의 설정을 **추가**, ② 첫 화면에서 설정을 **없애고** 옮김. ②는 판 밖(타이틀)에서 설정할 길이 없어지는 문제가 있어 ①로 했다(loop.md 결정에 기록). 타이틀 [설정]은 그대로.
- 구현을 먼저 하고 검증하며 loop.md 를 이 브랜치 시작 때 먼저 적었다(정지 조건은 구현 전에 고정). 변이 6종으로 테스트가 실제로 잡는지 확인했다.
- 이 브랜치는 `main`(체크 26)에서 땄다. `feature/voices`·`feature/cc0-audio` 도 다음 `ev_cNN`/총계를 넣었으므로 **병합하면 check_all.sh·README 의 번호/총계가 충돌한다**(번호 다시 매겨야 함).

## 슬라이스별 결과
- S1 `MenuPopup` 에 설정 6개(배경음악·효과음 슬라이더, 진동·큰 글씨·게임 속도·카드 내기 두 가지 중 하나)와 `setting_changed` 신호. `PopupBase.add_control` 추가. `MatchScreen` 이 `app` 을 받아 팝업에 현재 설정을 넘기고, 바뀌면 저장(`wallet.set_setting`)·적용(`app.apply_settings`) — ✅
- S2 판 도중 영향: 속도는 `set_speed`(즉시 모드 0 은 건드리지 않음), 카드 내기 방식은 `tap_mode` 갱신 + 골라 둔 카드 풀기, 소리는 SFX/BGM 버스, 큰 글씨는 테마 — ✅
- S3 `test_menu_settings.gd` 9개, 렌더 `15_menu_settings`, `ev_c27`(+자체시험 7건, 총 27), docs/07, README — ✅

## 합쳤을 때의 문제 확인 결과
- 같은 저장값을 쓴다: 메뉴에서 바꾼 값을 설정 화면이, 설정 화면에서 바꾼 값을 메뉴가 그대로 보여 준다(테스트로 확인).
- 열면서 값을 채울 때 저장하지 않는다(설정 화면의 `_loading` 과 같은 보호).
- 속도: 진행 중인 판의 보드·연출·상대 생각 시간이 바로 바뀐다. 이미 진행 중인 트윈은 옛 속도로 끝나고 다음 동작부터 새 속도.
- 카드 내기 방식: 골라 둔 카드가 남아 있으면 어정쩡해져서 선택을 푼다.
- 큰 글씨: 켜도 판 화면 글자는 이미 크기를 직접 지정해서 배치가 깨지지 않음을 렌더로 확인.
- 진동 설정은 값만 저장되고 **게임 어디에서도 실제 진동을 내지 않는다**(기존부터 그랬음. 이번 범위 밖이라 두고 알림).
- 새로 발견한 함정: `MatchScreen` 에 `var app: App` 로 쓰면 App↔MatchScreen 순환 참조 때문에 린트(`--check-only`)가 "resources still in use" 로 실패한다 → `Node` 타입으로 둠. 또 팝업 안에서 `static var` 로 텍스처를 캐시해도 같은 오류가 나서 팝업마다 만든다.
- 슬라이더 막대는 StyleBoxFlat 에 세로 여백을 줘야 보인다(처음엔 막대가 0px 로 안 보였다 — 렌더 캡처로 발견).
- 팝업 안 '계속하기' 는 붉은 금장 그림, '나가기' 는 청록 그림(기존 `kind` 이름이 반대로 붙어 있음. 이번에 건드리지 않음).

## DoD 결과 (loop.md C1~C7)
1. `--self-test` → `SELFTEST ok`, `check_all` → `ALL CHECKS PASS (27/27)`, ev_c1~c26 유지
2. `test_MENUSET_` 9개(필수 이름 9종), 전체 테스트 381개 통과
3. 렌더 `RENDER shots=20 errors=0`. 측정: 슬라이더 채움 0.34/0.73(값 0.4/0.8, 손잡이가 일부 가림 → ±0.1), 선택 버튼 금색 (0.92,0.76,0.26)/어두운 청록 (0.15,0.32,0.32), 계속하기 붉은 2676·나가기 청록 5853(문턱 300), 패널 (30,229)+(660,822) 화면 안
4. `core/ai` diff 0줄, 캡처 `docs/ui-shots/15_menu_settings.png` 보관

## 변이 확인
| 변이 | 잡은 테스트 |
|---|---|
| 속도 반영 안 함 | `speed_change_applies_to_running_match` |
| `apply_settings` 안 부름 | `changes_save_and_apply_immediately`, `sfx_zero_mutes_bus` |
| 카드 내기 변경 시 선택 안 풂 | `tap_mode_change_applies_and_clears_selection` |
| 저장 안 함 | 5개 테스트 |
| 열 때 값 안 채움 | `values_match_saved_settings` |
| 즉시 모드 보호 제거 | `speed_change_applies_to_running_match` |
