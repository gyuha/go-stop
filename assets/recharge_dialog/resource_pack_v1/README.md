# 광고 충전 캐릭터 교체 리소스팩 v1

저장용 디자인 자산팩입니다. 현재 게임 UI·광고·지갑 코드에 적용하지 않았습니다. 원본 첨부는 단일 합성 PNG이며 원본 레이어 파일은 제공되지 않았습니다.

## 구성과 출처

- `reference.png`: Library `libfile_1e1018f4ed5881918649e544f607f1f4`의 원본 941×1672 PNG. 공식 materialize 흐름으로 Mac에 다운로드하고 실제 픽셀을 확인했습니다. 변경하지 않았습니다.
- `characters/`: 기존 `assets/avatars/<id>.png` 15명을 파일 그대로 복사했습니다. 원본 얼굴·표정·몸·투명패딩을 변경하지 않았습니다.
- `ui/panel.png` 856×820: 기존 UiTheme의 청록 패널 구조를 이용한 새 코드 렌더. 금색 5px 테두리·40px 모서리로 시안에 맞게 재구성했습니다. 첨부의 원본 레이어 추출이 아니며 표면 질감과 꽃 테두리는 정확한 복제가 아닙니다.
- `ui/title_plaque.png` 568×106: 기존 금장 청록 버튼 스타일의 문자 없는 코드 렌더. 첨부 제목판과 형태가 조금 다릅니다.
- `ui/button_primary.png`, `button_secondary.png`, `button_alternative.png` 각 781×130: 기존 금장 버튼·UiTheme 색 구분(홍색, 청록, 호박색)의 문자 없는 독립 PNG. 텍스트나 금액이 없습니다.
- `ui/ornament.png` 856×180: imagegen으로 새로 재구성한 금색 구름·매화 장식. 가운데는 투명합니다. `source/ornament_imagegen.png`에 생성 원본과 alpha를 보존했습니다. Godot에서 두 절반을 종횡비 유지하며 양쪽에 배치한 파생본입니다. 가려진 영역의 실제 원본 복원이 아니며 생성형 재구성입니다.
- `source/game_background.png`: 기존 stage_select 배경을 그대로 재사용했습니다. 참조 스크린샷 뒤에 가려진 게임 화면을 인페인팅하지 않았습니다.
- `source/action_button.png`: 기존 버튼 원본 복사. `source/TmoneyRoundWindExtraBold.otf`: 현재 프로젝트의 폰트 복사. 기존 자산의 이용조건을 그대로 따르며 이 팩은 새 라이선스 권한을 부여하지 않습니다.
- `layout.json`, `characters.json`, `text_bindings.json`: 레이어 위치·문구 바인딩·캐릭터 배치. `verification.json`: 15명 머리 표시영역 검사 결과.
- `previews/`: 모든 캐릭터의 실제 Godot 교체합성 PNG 및 contact sheet. 게임 실행 화면이 아닌 독립 디자인 렌더입니다.

## 교체 방법

1. `characters.json`에서 선택할 `id`와 `image`를 읽습니다. 게임 프로젝트 안에서는 `source` 경로로 기존 PNG를 직접 참조해 중복 저장을 피할 수도 있습니다.
2. `head_bbox_xywh`는 투명 캔버스를 포함한 원본 픽셀 좌표입니다. contact sheet를 직접 보고 머리(머리카락 포함)를 수동 지정했습니다. 얼굴 검출이나 얼굴 편집은 하지 않았습니다.
3. 모든 머리 폭은 340 디자인 px로 맞춥니다. `scale = 340 / head_bbox.width`, `position = (470.5, 420) - head_bbox.center * scale`. `preview_scale`과 `preview_position`도 저장했습니다. 전체 PNG를 같은 크기로 늘리는 방식보다 투명패딩과 포즈 차이를 안정적으로 처리합니다. 다른 원본으로 교체하면 머리 bbox를 다시 보정해야 합니다.
4. 캐릭터 표시 슬롯은 `[0,0,941,690]`, z=20입니다. 몸은 패널 뒤로 가려집니다. UI clip만 사용하며 원본 PNG를 자르지 않습니다. 15명 모두 머리 bbox가 슬롯 안에 있고 패널에 가리지 않도록 검증했습니다. 머리 주변 손·소품은 포즈에 따라 화면 가장자리에서 일부 가려질 수 있습니다.
5. 장식 z=10, 캐릭터 z=20, 패널 z=30, 제목판·버튼 z=40, 텍스트 z=50 순서로 조합합니다. 모든 레이어는 PNG와 동적 Label이 분리돼 있습니다.

## 레이아웃·문구·터치

기준은 첨부 941×1672 세로 좌표이며 레이아웃 전체를 종횡비 유지해 축소합니다. 다른 세로 비율에서는 중앙 배치/상하 여백을 사용하고 작은 화면에서는 제목·설명을 생략하지 말고 스크롤을 허용하세요. 이 팩은 앱 반응형 구현을 추가하지 않습니다.

폰트는 TmoneyRoundWindExtraBold, 제목 50px, 안내 30px, 금액 96px, 배율 45px, 기본금액 29px, 횟수 34px, 버튼 43px, 확률 26px입니다. 색·bbox는 layout.json에 있습니다. 패널 안쪽 여백 38px, 버튼 실제 터치영역 781×130, 버튼 사이 14px입니다. 540px 폭으로 환산하면 버튼 높이 약 75px입니다.

문자 없는 PNG 위에 Label을 별도로 얹으세요. 프리뷰는 참조와 같은 `+5,400냥`, `×2 · 행운 배율`, `기본 2,700냥×2`, `오늘 2 / 5회`를 사용하는 샘플입니다. 이 숫자는 운영 보상값이나 규칙이 아닙니다. 실제 통합시 quote.amount/base/mult/reason_text/left 및 AdRecharge.DAILY_LIMIT/LUCKY_TABLE에서 가져와야 합니다. 광고는 사용자가 '광고 보고 받기'를 눌러 선택하는 opt-in이며 안내는 '광고 시청 완료 후 받을 금액'입니다. 지급 전에 지급 완료라고 표시하지 않습니다.

비활성·로딩 상태의 동작 계약만 JSON에 기록했습니다. 본 작업에서 광고 보상·쿨다운·잔액 제한·실패·취소·분석 이벤트 코드는 바꾸지 않았고 실제 광고나 결제는 실행하지 않았습니다. 앱 통합시 기존 동작을 유지해야 합니다.

## ninepatch

- panel: 좌/상/우/하 34/34/34/34px. 모서리 고정, 가운데만 늘립니다.
- title plaque: 65/30/65/30px 후보. 중앙 crest 장식은 가로로 심하게 늘리면 변형될 수 있으므로 제목판은 기준 크기 비례축소 권장.
- buttons: 110/34/110/28px 후보. 모서리 꽃과 금장을 고정합니다. 중앙 crest는 별도 분할하지 않아 큰 가로 확대는 피하세요. 현재 PNG가 권장 기준 크기입니다.
- ornament/characters: ninepatch 금지, 종횡비 유지. 장식은 좌우 독립 half 표시 후 빈 중앙을 유지합니다.

ninepatch 수치는 시각적으로 선택한 권장 후보이며 이 팩에서 여러 stretch 크기의 ninepatch 앱 통합 검증을 수행한 것은 아닙니다.

## 검증·재현·전달

`render_pack.gd`는 App·Wallet·AdService 없이 15명 교체 미리보기를 렌더합니다. `verification.json`: 15명 모두 머리 폭 340px, 머리 잘림 0, 광고 호출 0. 복순 이모·이 교수·나 로커는 최종 픽셀을 직접 확인했습니다. 캐릭터의 하체가 패널 옆으로 새어 나오지 않게 UI clip을 수정했습니다.

현재 프로젝트에서 재현: `godot --path . -s res://assets/recharge_dialog/resource_pack_v1/render_pack.gd`. 렌더 스크립트는 프로젝트의 UiTheme와 폰트에 의존합니다. ZIP은 바로 사용할 PNG/JSON/원본 캐릭터/샘플 미리보기를 제공하며 독립 Godot 앱은 아닙니다.

`resource_pack_v1.zip`은 15명 원본과 모든 독립 UI, JSON, README, 생성 출처, 대표 3명 미리보기와 contact sheet를 포함합니다. 로컬 폴더에는 15명 전체 미리보기를 보존합니다. ZIP에 반복되는 나머지 12명 합성 프리뷰만 생략했습니다. 파일 목록과 sha256은 `delivery_manifest.json`에 있습니다.
