# 호쾌한 붓맛 배너

비상 글씨·아이콘 8개(`bisang_*`)는 원본 디자인을 유지한다. 나머지 46개 PNG를 기존 고·스톱·족보와 같은 아이보리 붓칠 / 붉은 그림자로 통일했다.
새 붓글씨 파일은 투명 RGBA, 높이 224px이며 원본 비율을 유지한다. 문구별 가로 폭은 다르다.
파일명은 유지하며 문구 매핑은 `assets/banners/source/files.json`에 있다.

- 내 배너와 `_other` 배너는 같은 원본 글자를 사용한다. `BrushBanner.play`가 상대 배너를 차분한 색으로 표시하며 내 배너에서는 흰색 배율로 복원한다.
- `ssakss`는 싹쓸이, `third_bbuk`는 삼뻑으로 게임 안내 문구와 맞췄다.
- 내장 image_gen으로 새 글자를 제작했다. 기존 고·족보 글자와 숫자 3/4/5는 승인된 자산을 재사용한다.
- 생성 원본·프롬프트: `assets/banners/source/` (개발용, Godot 임포트 제외).
- 다시 패키징: `godot --headless --path . -s res://tools/pack_brush_banners.gd`, 이후 `godot --headless --path . --import`.
- 교체 전 PNG 백업: `output/banner-redesign/original-banners.zip`.
- 전체 비교 이미지: `output/banner-redesign/preview.png`.

글자별 영역은 `manifest.json`에 기록한다. 배너는 글자별로 45ms 간격으로 등장하고 살짝 튀어 오른 뒤 정착·사라진다. 게임 속도에 맞춰 재생하며 새 배너, 고/스톱, 건너뛰기, 화면 종료 시 진행 중인 애니메이션을 정리한다.
