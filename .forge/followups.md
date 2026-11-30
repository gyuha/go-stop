# Follow-ups

<!-- followup: fu-191559d4d566 | source: per-route-card-slam | task: 8 | date: 2026-10-14 | status: open | taken: - -->
- 붓글씨 배너 테스트 `test_BANNER_staggers_letters_and_cancels_on_hide` 의 실행 순서 의존을 없앤다.
  근거: 전체 실행에서 `passed=592 failed=1` 과 `passed=593 failed=0` 이 코드 변경 없이 번갈아 나오고, `test_ad_recharge`·`test_ai` 뒤에 돌리면 실패한다(이 run 의 후속 변경 절).

<!-- followup: fu-1e434ad35c35 | source: per-route-card-slam | task: 8 | date: 2026-10-14 | status: open | taken: - -->
- `services/wallet_service.gd:164` 의 `SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.` 를 고친다(러너가 스크립트 오류도 PASS 로 세므로 테스트가 놓친다).
  근거: 2026-11-05 전체 테스트 로그에서 `recharges_left` 호출 시 1회 발생.
