# 전적 화면 이미지 리소스

현재 전적 화면의 정보를 읽기 쉽게 재구성한 편집 가능한 1080×1920 레이어 팩입니다. 따뜻한 한옥 배경과 청록·진홍·금색 장식으로 타이틀 메뉴와 분위기를 맞추고, 큰 캐릭터 대신 통계 가독성에 공간을 배정했습니다. 기존 게임 씬과 게임플레이는 수정하지 않았습니다.

미리보기는 캡처의 “38판 · 19승 19패 0나가리”, “승률 50%”, “최고 2고 · 최대 획득 1,600냥”, “민준 33판 16승”, “나 로커 5판 3승”을 모두 보존합니다. 숫자는 미리보기 표본이며 실제 통계가 아닙니다. 나가리와 냥 단위도 보존합니다. “상대별 기록”은 기존 방별 자료를 묶어 설명하는 표시 제목입니다. Rooms에서는 캐릭터가 곧 방입니다.

layout.json의 data_binding에는 app.wallet.profile["stats"]의 games, wins, losses, nagari, best_go, max_win, by_room 연결을 기록했습니다. 승률은 games가 0이면 0%, 그 외 wins/games×100을 현재 코드의 %.0f%% 형식으로 표시합니다. 최대 획득은 UI.money로 쉼표를 넣고 냥을 붙입니다. 상대별 행은 Rooms.all() 순서에서 기록이 있는 항목만 “이름  판수판 승수승”으로 표시합니다. 기록이 없으면 “아직 기록이 없어요”, 행이 많으면 ScrollContainer로 모든 항목을 볼 수 있도록 하세요. “돌아가기”는 현재 meta/stats.gd와 동일하게 app.go("lobby")입니다.

background.png는 기존 한옥 배경 원본, stats_panel.png는 투명 장식 패널, records_heading.png는 전적 제목 이미지, back_button.png는 기존 빈 버튼 원본입니다. 본문 숫자와 돌아가기 문구는 이미지에 굽지 않고 독립 Label로 렌더링합니다. current_records_reference.png는 사용자가 제공한 원본 화면, preview.png는 배치 확인용이며 두 이미지는 런타임 레이어가 아닙니다. 원본 이미지 바이트를 보존하며 재구성은 픽셀 단위 추출과 다릅니다.

왼쪽 위 원점의 기준 픽셀 좌표를 사용합니다. 가로 값은 1080, 세로 값은 1920으로 나누면 정규화됩니다. 실제 화면에는 min(화면너비/1080, 화면높이/1920)로 균등 확대하고 중앙 정렬하며 노치 안전영역을 고려하세요. Godot TextureRect는 EXPAND_IGNORE_SIZE와 STRETCH_KEEP_ASPECT_CENTERED, 배경은 STRETCH_KEEP_ASPECT_COVERED를 권장합니다. 본문은 Label/VBoxContainer, 상대별 기록은 ScrollContainer, 뒤로 가기는 Button과 독립 Label로 구현할 수 있습니다. 한국어 지원 프로젝트 폰트를 지정하세요. 미리보기는 macOS 시스템 폰트로 실제 게임과 글꼴이 다를 수 있습니다.

배경을 어둡게 하는 별도 ColorRect(#000000, alpha=0.52)를 배경 위와 패널 아래에 둡니다. 원본 배경 픽셀을 변경하지 않으며 통계 패널과 텍스트 대비를 높입니다.
