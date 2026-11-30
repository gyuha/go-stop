<!-- forge-slug: meta-screens-wallet-save -->
<!-- task: 8 -->
<!-- part: 8/9 -->
<!-- tdd: off -->
# 메타 화면·지갑·저장/이어하기·파산 흐름(광고 Mock)

## Goal / Non-goals
- Goal: 타이틀·로비·결과·파산·설정·전적 화면과 `SaveService`·`WalletService`·`AdService`(Mock)·`AudioService`·`SceneRouter`를 만들고, 판 종료 → 정산 → 파산 판정 → 충전 흐름과 이어하기를 완성한다 (`docs/06-economy-and-ads.md` 1·2절, `docs/04-architecture.md` 4~6절, `docs/07-ui-ux-and-assets.md` 1절).
- Non-goals: 실제 AdMob 플러그인·UMP 동의 화면(인터페이스와 Mock만), 클라우드 저장, 출석·미션, 다국어 번역 파일 완성(문자열 CSV 구조만).

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고 문서: `docs/06-economy-and-ads.md`(수치: 첫 지급 30,000냥, 광고 충전 30,000냥, 파산 < 1,000냥, 대체 지원금 10분 후 5,000냥, 방 7단계), `docs/04-architecture.md` 5·6절
- Definition of Done:
  1. `bash tests/gd.sh -s res://tests/run_all.gd | grep -c '^PASS.*::test_ECON_'` → `8` 이상, 이름에 `bankrupt_threshold`, `reward_only_on_earned`, `offline_fallback`, `all_in_cap`, `save_atomic`, `first_grant`, `ad_failure_to_fallback`, `lobby_room_lock` 가 모두 포함 (사전 상태: 0)
  2. `reward_only_on_earned`: Mock 광고가 **닫힘만 하고 보상 콜백이 없으면 잔액이 변하지 않고**, 보상 콜백이 있어야만 +30,000 (테스트가 두 경로를 모두 단언)
  3. `bash tests/gd.sh -s res://tests/smoke_scenes.gd` → `SMOKE scenes=N errors=0`, N ≥ 7 (title, lobby, match, result, bankrupt, settings, stats)
  4. 이어하기: 판 도중 저장한 `user://match.json`으로 복원한 상태가 무중단 진행과 같다 (`test_ECON_resume_matches_uninterrupted` 통과), 저장은 임시 파일에 쓴 뒤 이름 변경(원자적)이며 중간 실패 시 이전 파일이 보존된다 (`test_ECON_save_atomic`)
  5. 오프라인 대체 지원금: 가짜 시계 주입으로 10분 전에는 거부, 이후 +5,000 (`test_ECON_offline_fallback`)
  6. `bash tests/gd.sh --quit-after 60 2>&1 | grep -ciE 'error'` → `0` (프로젝트 메인 씬이 타이틀로 설정되어 오류 없이 뜬다)
  7. `grep -rn 'AdMob\|admob' meta services game core ai --include=*.gd -il | xargs -r grep -L 'Mock' | wc -l` → `0` (광고 호출 코드는 `AdService` 인터페이스 뒤에만 있고 실제 SDK 참조 없음)

## Work slices
- [ ] S1. `services/save_service.gd`(`user://profile.json`, `user://match.json`, 원자적 저장, 버전 필드, 손상 파일 시 기본값), `services/wallet_service.gd`(잔액·정산 반영·올인 상한·파산 판정 `balance < 1000`·첫 지급 30,000), 시계 주입 가능 — completion criterion: `test_ECON_first_grant`, `test_ECON_bankrupt_threshold`, `test_ECON_all_in_cap`, `test_ECON_save_atomic`
- [ ] S2. `services/ad_service.gd`(인터페이스: `load_rewarded()`, `show_rewarded() -> signal earned/dismissed/failed`), `MockAdService`(테스트에서 시나리오 지정: 완료/중도 닫기/로드 실패), 파산 흐름 — 보상은 **earned 콜백에서만** 지급, 실패 시 대체 지원금(10분 타이머·5,000냥) 경로 — completion criterion: `test_ECON_reward_only_on_earned`, `test_ECON_ad_failure_to_fallback`, `test_ECON_offline_fallback` (depends: S1)
- [ ] S3. `services/audio_service.gd`(버스 Master/BGM/SFX, 볼륨 저장), `services/scene_router.gd`, 전역 autoload 등록(`project.godot`) — completion criterion: 서비스 스모크 테스트 통과 (depends: S1)
- [ ] S4. 화면: `meta/title`(시작·이어하기·설정), `meta/lobby`(보유 냥, 방 7개·입장금 미달 잠금, NPC 얼굴·등급, `data/rooms.json`은 `old/matgo-server/config.yml`의 7단계 값과 06문서 표를 사용), `meta/result`(plan 7의 result 팝업을 화면으로 감쌈), `meta/bankrupt_popup`, `meta/settings`(볼륨·진동·게임 속도·내기 방식·큰 글씨), `meta/stats`(판 수·승률·최고 고·최대 획득) — completion criterion: DoD 3, `test_ECON_lobby_room_lock` (depends: S2, S3)
- [ ] S5. 연결 — `MatchController`가 판 종료 시 `WalletService.settle`·전적 갱신·파산 판정, 액션 적용마다 `match.json` 저장, 앱 일시정지 알림 시 저장, 중도 포기=패배(문서 4절 기본값), 타이틀 → 로비 → 게임 → 결과 → 로비/다시하기/파산 흐름. 메인 씬을 타이틀로 설정 — completion criterion: DoD 4, 6 (depends: S4)
- [ ] S6. `tests/test_economy.gd`, `tests/smoke_scenes.gd`(각 화면 씬을 인스턴스화해 1프레임 돌리고 오류 수 집계, `SMOKE scenes=N errors=M`) — completion criterion: DoD 1~7 (depends: S5)
