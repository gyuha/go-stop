# RUN — 게임 화면: 보드·카드 뷰·이벤트 재생·팝업·MatchController

## 슬라이스별 결과
- S1 자산 복사: 카드 51장+뒷면, 배너 74장, 효과음 9+BGM 1, 아바타 12, 폰트 1, `data/card_art.json`, `assets/SOURCES.md` — ✅ as planned (⚠ `old/` 안에 Godot이 `.import` 494개를 만든 사실을 발견해 정리, 아래)
- S2 뷰: `CardView`·`BoardView`(손패·바닥 월 그룹·획득패 4줄·더미·상대 손패 뒷면), 안전 영역은 plan 8 — ✅ as planned
- S3 `Presenter`(이벤트 순서 재생, 즉시/건너뛰기, 배너·효과음 신호) — ✅ as planned
- S4 `MatchController`·`HumanController`·`MatchScreen`(맞는 패 강조, 탭→재탭, 선택지가 여럿이면 팝업) — ✅ as planned
- S5 팝업 5종 씬+스크립트 — ✅ as planned (⚠ 씬은 루트+스크립트만 있고 UI는 코드로 만든다. 공통 부모 `popup_base.gd`)
- S6 `tests/e2e_autoplay.gd`·`tests/support/screen_driver.gd`·`test_presenter.gd`(10)·`test_screen_flow.gd`(11) — ✅ as planned

## DoD baseline → after
1. `e2e_autoplay --matches 10`: 없음 → `E2E matches=10 completed=10 errors=0` (실제 `match_screen.tscn`, 양쪽 NPC)
2. `--human-script --matches 3`: 없음 → `E2E human_matches=3 completed=3 errors=0` (사용 팝업: shake 7회)
3. 팝업 씬 수: 0 → 5
4. `old/` 파일 수: 1792 → 1792 (`.import` 0, `assets/SOURCES.md` 상단에 기준값 기록)
5. `core`·`ai`의 `res://game|meta` 참조: 0 → 0
6. `run_all`: 143 → `passed=162 failed=0`, 린트 `files=50 errors=0`

## 발견·결정
- **`old/`에 `.import` 494개가 생겼다(내 실수).** Godot은 저장소 루트 전체를 프로젝트로 보므로 `tests/gd.sh`의 `--import`가 `old/` 이미지까지 임포트했다. 두 저장소 모두 추적하지 않던 파일이라 전부 삭제하고 `old/.gdignore`를 추가했다(Godot이 폴더를 건너뜀). 부수 효과로 임포트 캐시가 25MB → 3.8MB, 임포트가 빨라졌다. **`old/`에 파일을 추가한 것은 이 `.gdignore` 하나뿐**이고 `old/`는 git 제외 대상이다.
- **E2E가 사람 경로의 일부만 거친다는 점을 발견**: 무작위 판 3개에서 쓰인 팝업이 `shake`뿐이었다. 바닥 선택·국진·고/스톱 팝업은 한 번도 안 거쳤다. 그래서 상태를 직접 만들어 각 팝업을 확실히 거치는 `test_screen_flow.gd`(결정적)를 추가했다. E2E의 통과 수치만 믿지 말 것.
- `SceneTree._initialize()` 도중에는 `add_child`한 노드의 `_ready`가 늦게 실행된다. `MatchScreen.build_ui()`를 공개·멱등으로 만들어 호출 시점에 의존하지 않게 했다.
- **한글 폰트**: Godot 기본 글꼴에는 한글이 없어 `old/`의 티머니 둥근바람을 `project.godot`의 기본 글꼴로 지정했다. 이 폰트의 상업 배포 조건은 **출시 전 확인 필요**(`assets/SOURCES.md`에 기록).
- 폭탄 더미 카드 뷰는 손에서 내면 사라진다(`BoardView.move_card`).
- `verify()`가 가짜로 통과하지 않음을 음성 테스트로 확인(뷰를 하나 지우면 불일치 보고).
- 🔎 **시각적 완성도·실기기 동작·연출 속도감은 검증하지 못했다.** 헤드리스에서는 렌더링이 없다. 레이아웃은 "모든 카드가 720×1280 캔버스 안에 있음"만 테스트했다. 사람의 육안 QA가 필요하다.
