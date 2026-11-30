<!-- forge-slug: game-screen-and-presenter -->
<!-- task: 7 -->
<!-- part: 7/9 -->
<!-- tdd: off -->
# 게임 화면: 보드·카드 뷰·이벤트 재생·팝업·MatchController

## Goal / Non-goals
- Goal: 세로 720×1280 게임 화면을 만든다. `MatchController`가 04문서 3.3절의 턴 루프를 돌리고, `Presenter`가 엔진의 `GameEvent[]`를 순서대로 재생한다. 기존 `old/` 이미지·사운드를 `assets/`로 복사해 쓴다.
- Non-goals: 타이틀·로비·결과·설정 화면과 지갑·저장(plan 8), 카드 업스케일·재제작, 새 BGM, 시각적 완성도 다듬기.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고 문서: `docs/04-architecture.md` 3.3·7절, `docs/07-ui-ux-and-assets.md` 2절(세로 레이아웃·UX 규칙)·3절(에셋 판정)
- Definition of Done:
  1. `bash tests/gd.sh -s res://tests/e2e_autoplay.gd -- --matches 10` → 종료코드 0, `E2E matches=10 completed=10 errors=0` (사전 상태: 스크립트와 씬 없음 → 실패). 이 스크립트는 **실제 `res://game/match_screen.tscn`을 인스턴스화**하고 두 좌석을 NPC로 끝까지 둔다(애니메이션은 속도 0.0 "즉시")
  2. 사람 좌석 입력 경로 검증: 같은 스크립트의 `--human-script` 모드가 `HumanController`에 합성 입력(카드 탭 → 확인 탭, 바닥 선택 팝업, 고/스톱 팝업)을 주입해 한 판을 완주한다 — `E2E human_matches=3 completed=3 errors=0`
  3. 팝업 5종(`select_floor`, `shake`, `kookjin`, `go_stop`, `result`)의 씬이 존재하고 스모크 로드가 오류 없이 통과: `ls game/popups/*.tscn | wc -l` → `5`
  4. `assets/`에 복사한 파일 목록이 `assets/SOURCES.md`에 기록되고(원본 경로 포함), `old/`는 변경 없음: `git status --short old | wc -l` → `0` (old는 .gitignore 대상이므로 `git diff`가 아닌 파일 수 비교로 확인: `find old -type f | wc -l`가 작업 전후 동일 — 작업 전 값을 `assets/SOURCES.md` 상단에 기록)
  5. `core/`·`ai/`가 `game/`을 참조하지 않는다: `grep -rn 'res://game\|res://meta' core ai | wc -l` → `0`
  6. `bash tests/gd.sh -s res://tests/run_all.gd | tail -1` → `failed=0`

## Work slices
- [ ] S1. 에셋 복사 — `old/matgo-client/Assets/Resources/Game/Card/*.png`(52장), `Game/Ingame/back.png` 및 필요한 UI 이미지, `Game/effect-02` 이벤트 배너(03문서 이벤트 이름과 대응하는 것만), 아바타 일부, 사운드 mp3 10개를 `assets/`로 복사. 카드 PNG→카드 id 매핑 표 `data/card_art.json`(01~48 = 월×4 순, 49·50 = 보너스, 폭탄 더미 별도). `assets/SOURCES.md`에 원본 경로·복사 수 기록 — completion criterion: DoD 4
- [ ] S2. 뷰: `game/views/card_view.gd/.tscn`(앞/뒷면, 선택·하이라이트), `hand_view`, `board_view`(바닥 월별 그룹, 더미), `captured_view`(광·열·띠·피 묶음+장수), `score_view`(점수·고·흔들기 뱃지) — 07문서 2.2 레이아웃. 안전 영역 적용 — completion criterion: DoD 1에서 씬 로드 오류 0 (depends: S1)
- [ ] S3. `game/presenter.gd` — `GameEvent[]`를 `await`로 순서 재생(Move→Tween, Flip, Special→배너+효과음, StealPee, Score 갱신). 속도 설정(보통/빠름/즉시 0.0)과 탭으로 건너뛰기 — completion criterion: `test_PRES_events_play_in_order`(가짜 이벤트 열로 순서 단언) 통과 (depends: S2)
- [ ] S4. `game/match_controller.gd`(04문서 3.3 루프. 잘못된 입력은 다시 묻기. 스냅숏 액션 로그 기록 훅만 둠), `game/human_controller.gd`(UI 입력→Action, 맞는 패 하이라이트, 탭 선택→재탭 확인 기본), `PlayerController` 어댑터로 NPC 연결 — completion criterion: DoD 2 (depends: S3)
- [ ] S5. 팝업 5종 씬+스크립트(`select_floor`, `shake`(흔들기/폭탄 제안 포함), `kookjin`, `go_stop`(현재 점수·예상 금액·상대 점수 표시), `result`(점수·배수 내역·증감액)), `game/match_screen.tscn` 조립 — completion criterion: DoD 3 (depends: S4)
- [ ] S6. `tests/e2e_autoplay.gd`(`--matches N`, `--human-script`), `tests/test_presenter.gd` — completion criterion: DoD 1, 2, 6 (depends: S5)
