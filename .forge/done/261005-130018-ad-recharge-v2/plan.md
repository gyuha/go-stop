<!-- forge-slug: ad-recharge-v2 -->
<!-- task: 5 -->
<!-- tdd: on -->
# 광고 충전 v2 — 언제든 "＋ 충전" + 이벤트 배율

## Goal / Non-goals
- Goal: 파산할 때만 보던 광고 충전을, 로비의 **"＋ 충전" 버튼으로 언제든(하루 5회)** 보고 **현재 방 수준에 비례한 대량 충전**을 받는 구조로 바꾼다. 첫 충전 환영·오늘의 첫 충전·행운 배율·파산 구제 이벤트 배율을 붙이고, 금액·배율·이유를 광고 **전에** 보여 준다. 설계 근거와 시뮬레이션은 `docs/06-economy-and-ads.md` 6절.
- Non-goals: 실제 광고 SDK(AdMob) 어댑터 연동(지금처럼 `AdService` 인터페이스와 `MockAdService` 위에서 만든다), 출석 스트릭·골든타임·시즌 이벤트, 결과 화면의 충전 버튼, 푸시 알림, 서버 검증, 광고 관련 Firebase 이벤트, 파산 팝업의 무료 지원금(10분 대기 1,500냥) 규칙 변경, NPC 난이도·패 조작.

### 정한 규칙 (그릴링 결과)
| 항목 | 내용 |
|---|---|
| 기본 보상 | `max(2,500냥, 10 × 1.82 × 현재 방 점당)` 을 100냥 단위로 반올림. **현재 방 = 보유금으로 입장 가능한 가장 높은 방**(파산이면 Lv.1). 즉 G=10(광고 1회 = 10판 분량) |
| 이벤트 배율 | ① **첫 충전 환영 ×3**(처음 보상을 받을 때 1회) ② **오늘의 첫 충전 ×2**(그날 첫 보상) ③ **행운 배율 추첨**(×1 70% · ×2 18% · ×3 8% · ×5 3% · ×10 1%) ④ **파산 구제 ×2**(파산 팝업에서 하는 충전). **곱하지 않고 가장 큰 하나만** 적용, 상한 ×10 |
| 최종 보상 | 기본 보상 × 최종 배율. 광고를 보기 **전에** 금액·배율·이유를 보여 주고 시청 후 바뀌지 않는다 |
| 하루 상한 | **하루 5회**. 횟수는 **보상을 받은 시청(EARNED)만** 센다(닫기·실패는 안 센다). 날짜는 기기 시계의 **현지 자정** 기준 |
| 행운 배율 유지 | 팝업을 열 때 추첨해 프로필에 저장하고, **보상을 받을 때까지 같은 값을 유지**한다(닫았다 열어도 다시 뽑히지 않는다). 보상을 받으면 지우고 다음에 새로 추첨 |
| 버튼 위치 | **로비 상단만.** 보유금 오른쪽에 "＋ 충전" 버튼. 입장금이 모자라는 상대를 고르면 버튼이 강조된다. 오늘 5회를 다 썼으면 비활성("오늘 충전 완료"). 광고가 준비 안 됐으면 비활성 + "지금은 광고를 불러올 수 없어요" |
| 파산 팝업 | 같은 충전 계산을 쓴다(광고 버튼에 파산 구제 ×2 가 적용된 금액). **상한을 다 썼거나 광고를 못 불러오면 기존 무료 지원금 경로가 열린다**(광고를 쓸 수 없는 경우와 같게) |
| 확률 공개 | 충전 팝업 하단에 행운 배율 확률(×2 18% · ×3 8% · ×5 3% · ×10 1%)을 작게 표시 |
| 지급 시점 | 보상은 `OnUserEarnedReward`(= `AdService.Result.EARNED`)에서만, 즉시 저장 |

- 기존 `WalletService.AD_REWARD`(2,500, 광고 충전액)는 **기본 보상 하한**으로 남기고 이름을 `AD_REWARD_MIN` 으로 바꾼다. `FIRST_GRANT`·`FALLBACK_REWARD`는 그대로.
- 데이터: 프로필에 `ads: {day_key, claims_today, welcomed, lucky}` 추가(옛 저장은 `_fill_defaults` 로 기본값). 프로필 버전은 올리지 않는다.

## Source of truth
- Glossary terms: 광고 충전, 충전 배율, 행운 배율, 파산 구제 in .forge/CONTEXT.md
- Related ADRs: none (되돌리기 쉬워 ADR 기준 미충족)
- 참고: `docs/06-economy-and-ads.md` 6절(설계·시뮬레이션), `services/wallet_service.gd`(`claim_ad_reward`, `bankrupt_options`, `_fill_defaults`), `services/ad_service.gd`·`mock_ad_service.gd`, `meta/bankrupt_popup.gd`, `meta/app.gd`(`show_bankrupt`, `_on_bankrupt_choice`), `meta/lobby.gd`(상단 보유금·버튼 배치), `game/popups/popup_base.gd`, `tests/test_economy.gd`, `tests/test_meta_flow.gd`, `tests/check_all.sh`, `tests/render_check.gd`
- Definition of Done: 아래 "완료 정의" 참고

## Work slices
- [ ] S1. 충전 계산(순수): `services/ad_recharge.gd` 에 기본 보상·이벤트 후보 수집·최대 배율 선택(상한 ×10)·행운 배율 추첨 가중치를 시계·난수 주입 가능한 **정적 함수**로 만든다. 먼저 `test_AD_*` 를 실패하게 쓴다 — completion criterion: `test_AD_base_reward_*`, `test_AD_event_*`, `test_AD_lucky_draw_*` PASS
- [ ] S2. 지갑 상태·지급(depends: S1): 프로필 `ads` 상태, `recharge_quote(is_bankrupt)`(견적: 기본·배율·이유·최종 금액·남은 횟수, 행운 추첨은 저장해 유지), `recharges_left()`, `claim_ad_recharge(ad, quote)`(EARNED 에서만 지급·횟수 증가·환영 표시·행운 지움·즉시 저장). 날짜 경계는 현지 자정. 기존 `claim_ad_reward` 호출부·테스트를 새 API 로 옮긴다 — completion criterion: `test_AD_wallet_*`, 갱신된 `test_ECON_reward_only_on_earned` PASS
- [ ] S3. 충전 팝업·로비 버튼(depends: S2): `meta/recharge_popup.gd`(금액·배율 배지·이유·"오늘 N / 5회"·확률 한 줄·[광고 보고 받기][닫기]), 로비 상단 "＋ 충전" 버튼(보유금 오른쪽, 입장금 모자라는 상대 선택 시 강조, 상한 소진·광고 미준비 시 비활성) — completion criterion: `test_AD_popup_*`, `test_AD_lobby_button_*` PASS, `bash tests/render_check.sh` 에 충전 팝업 캡처 추가 → `errors=0`
- [ ] S4. 파산 흐름 통합(depends: S2): 파산 팝업 광고 버튼이 같은 견적(파산 구제 ×2 반영 금액)을 쓰고, 상한 소진 또는 광고 미준비면 무료 지원금 경로를 연다 — completion criterion: 갱신된 `test_META_bankrupt_*`, `test_AD_bankrupt_*` PASS
- [ ] S5. 검증·문서(depends: S3·S4): `tests/check_all.sh` 에 C28(`test_AD_` 필수 이름·최소 줄 수)과 자체 시험 추가, `docs/06` 6절을 "적용됨"으로 승격(상단 안내 문구·1.1·2.1~2.3 의 옛 서술 갱신) — completion criterion: 아래 DoD 5~7

## 완료 정의 (DoD)
각 명령은 작성 시점에 한 번 돌려 사전 상태를 확인했다.

1. `task test | grep -E '^RESULT'` → `failed=0`.
   - 사전 상태: `passed=434 failed=0`. **회귀 방지용이라 이미 통과한다**(`AD_REWARD`·`claim_ad_reward` 를 쓰는 기존 테스트를 새 API 에 맞춘 뒤에도 0).
2. `task test | grep -cE '^PASS .*::test_AD_'` → `≥ 20`.
   - 사전 상태: `0`. 전진 검사(S1 계산 8 · S2 지갑 7 · S3 화면 6 · S4 파산 3 안팎).
3. `grep -rn 'WalletService.AD_REWARD' game meta services | wc -l` → `0` **그리고** `grep -rn 'recharge_quote' meta services | wc -l` → `≥ 2`.
   - 사전 상태: 앞의 것 `1`(`bankrupt_popup.gd`), 뒤의 것 `0`. 앞의 것은 명령이 깨져도 0이 나오므로 뒤의 양성 검사와 짝이다. 둘 다 전진 검사.
4. 이벤트·상한이 **실제 값으로** 동작하는지는 개수가 아니라 테스트가 검사한다: `test_AD_*` 는 주입한 시계·난수로 ① ×3 → ×2 → 행운 순 최대 선택 ② 상한 ×10 ③ 하루 5회 소진 ④ 자정 경계 ⑤ 닫기·실패는 횟수 불변 ⑥ 행운 배율이 보상을 받을 때까지 유지됨을 값으로 단언한다(2번에 포함되어 별도 명령은 없다).
5. `task check` → `ALL CHECKS PASS (28/28)`, `task selftest` → `SELFTEST ok`.
   - 사전 상태: `27/27`, ok. 회귀 방지용이며 C28 이 추가된 뒤 28/28 이 되어야 하는 전진 검사다.
6. `bash tests/render_check.sh | tail -1` → `RENDER shots=20 errors=0`.
   - 사전 상태: `shots=19 errors=0`. 충전 팝업 캡처 1장이 늘어나는 전진 검사(회귀 방지 부분은 `errors=0`).
7. 문서: `grep -c '변경 예정 (2026-10, 미구현)' docs/06-economy-and-ads.md` → `0` **그리고** `grep -c '광고 전략 v2' docs/06-economy-and-ads.md` → `≥ 1`.
   - 사전 상태: 앞의 것 `1`, 뒤의 것 `2`. 앞의 것만 전진 검사이고 뒤의 것은 명령이 실제로 도는지 보증하는 짝이다.
8. **사람이 확인할 항목(기계로 검사 불가 — 체감·실제 광고 흐름)**: 에디터/실기기(Mock 광고)에서 ① 로비 "＋ 충전" 버튼이 보유금 옆에 자연스럽게 놓임 ② 팝업의 금액·배율 배지·이유가 읽기 쉬움 ③ 첫 충전 ×3 → 오늘의 첫 ×2 → 이후 행운 배율이 차례로 보임 ④ 5회 소진 뒤 버튼 비활성 ⑤ 파산 팝업에서 구제 ×2 금액이 보임. 실제 광고 SDK 는 이 작업 범위가 아니므로 광고 송출 자체는 확인 대상이 아니다.
