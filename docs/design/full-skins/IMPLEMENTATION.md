# 카드 디자인 4종 적용

원본 화투와 동글 꽃놀이·한지 채색·꽃패 친구들을 타이틀 옵션 및 게임 메뉴에서 선택할 수 있다. 3패 미리보기와 선택 체크를 표시하고, 선택하면 손패·바닥패·획득패·상대 뒷면·더미·카드 팝업이 즉시 바뀐다. WalletService의 기존 profile settings에 card_skin만 추가하여 저장한다. 이전 값이나 잘못된 값은 기본으로 복구하며, 전체 세트가 없거나 디코딩되지 않으면 기본 전체 세트로 복구한다.

CardSkinService는 경로별 텍스처 캐시를 공유하며 선택 세트 52개를 모두 준비한 뒤 활성화한다. 카드마다 다른 테마로 fallback하지 않는다. 새 3종 각각 01–51.png+back.png 총52개, 모두204×316RGBA. 전체156개 고유 에셋을 지원 image_gen으로 생성·확장했고 승인 대표8패는 유지했다. 원본52개는 Git HEAD와 바이트 동일 확인. 제작·표식 교정·ID/월/종류 매핑과 실제102×158/82×126/63×98 렌더는 각 테마 폴더에 있다.

## 변경 파일
- services/card_skin_service.gd: 목록·완전성 검사·디코딩·캐시·화면 갱신
- services/wallet_service.gd, meta/app.gd: 저장·복구·즉시 적용
- meta/title.gd, game/popups/menu_popup.gd: 옵션·미리보기·선택 표시
- game/views/card_view.gd, board_view.gd, game/popups/popup_base.gd: 모든 카드·뒷면·팝업 이미지 갱신
- tests/test_card_skins.gd, test_title.gd: 설치 완전성·저장·복구·옵션 회귀
- tools/verify_card_skin_assets.py, tools/qa/*: 재현 가능한 에셋 및 실제 화면 QA
- assets/cards/skins/*, assets/SOURCES.md: 새 에셋·출처

## 검증 결과
- 전체 단위578개 모두 통과. 시나리오23/23, 무작위2000판 모두 종료·불변식 위반0, NPC 서열, E2E10판, 스모크6씬 통과.
- macOS 네이티브 Godot 실제 App/MatchScreen 렌더에서388개 검사 통과. 결과는 qa/results.json에 기록. 4종 반복 선택·즉시 카드/뒷면/팝업 변경·화면 이동·잘못된 저장값·단일 디코딩 실패 복구·360×640 검사. 별도 두 Godot 프로세스로 스킨 및 기존 효과음 설정 유지 확인.
- Android 프리셋 리소스 PCK export 성공. 독립 마운트하여156새 텍스처와 필수JSON·앱 씬 확인, docs/design 및 tests 제외 확인. /tmp/matgo-skins-four.pck. 실제 Android APK 빌드 및 실기기 실행은 하지 않았다.
- check_all은17/28. C1에서 기존 배너 시간차 테스트가 1회 실패했으나 전체 단위 재실행은578/578 통과했다. C10: 기존 AdMob mock 종료 누수. C13: 기존 icon_bomb.png 출처 누락. C23/C28: 검사기의 오래된 테스트 이름. 여러 렌더 gate는 하나의03_hints mycap=0.03 임계값 실패를 공유하며, 변경 없는 Git HEAD로도 동일 실패 재현. 관련 없는 기존 오류는 수정하지 않았다.
- git diff --check 통과. 원본·승인 시안·다른 사용자 변경 보존. commit/push/배포 없음.

## 화면 증거
qa/의 PNG는 브라우저가 아닌 사용자 Mac의 실제 Godot 렌더다. 손패·바닥패·획득패를 함께 보이게 한 결정적 상태 fixture이며 수동으로 플레이한 판의 캡처는 아니다. UI 동작은 버튼 신호로 자동 검사했다. qa/library-screenshots.json에 현재 4종 옵션 화면의 개인 Library 저장 ID/버전을 기록했다. 주요 옵션: options-four-skins.png, 캐릭터 적용: game-flower_friends.png. 모바일 실기기·긴 플레이 성능은 미검증이다.


## 제거 변경
밤빛 선택 ID night는 등록 목록에서 제거했다. 이전 저장값은 기존 normalize와 WalletService의 원자적 저장을 통해 기본 original로 복구한다. 다른 음량·진동 설정을 보존하는 회귀 테스트를 추가했다. 알 수 없는 텍스처 키도 기본 경로로 정규화한다. Mac 휴지통 이동 목록과 공유 파일 갱신 전 백업은 ../removals/에서 확인할 수 있다. 과거 Library 파일은 삭제하거나 교체하지 않았다.

## 카드 미리보기 클릭·터치
각 테마의 카드 3장 및 주변 여백 전체를 Button 클릭 영역으로 만들었다. 그림과 HBox는 MOUSE_FILTER_IGNORE로 입력을 부모에 전달한다. 미리보기와 이름 버튼이 같은 _choose_skin 함수로 선택 표시·setting_changed·즉시 적용·설정 저장을 수행한다. 포인터 커서, 포커스/호버 피드백, 준비되지 않은 테마 비활성화를 제공한다. 네이티브 QA는 실제 viewport mouse/touch 입력으로 반복 클릭, 좁은 화면, 저장 복원, 게임 이미지 변경을 확인했다. 집중13개 모두 통과.
