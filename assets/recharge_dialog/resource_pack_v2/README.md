# 광고 충전 금장 리소스 v2 — 실제 UI 적용

사용자의 최신 적용 승인에 따라 `meta/recharge_popup.gd`, `meta/recharge_gold_view.gd`, `meta/recharge_portrait.gd`에 연결했습니다. 현재 게임 배경을 유지하고 1137×2048 디자인을 세로 화면 안에 균등 축소·중앙 배치합니다. 기존 v1의 평면 테두리와 버튼 형태 제목판을 최종 패널로 사용하지 않습니다. 캐릭터 대사는 없습니다.

## 새 자산과 출처

참조: Library `libfile_a20a89e0700c81918379ac0eafa101c0`, 1137×2048 PNG. 원본은 단일 합성 이미지이고 원 레이어 파일이 아닙니다. 다음 네 자산은 부모 imagegen worker가 참고 이미지에서 **생성형 재구성**했습니다. 정확한 원본 레이어 추출·숨겨진 원본 복원이라고 주장하지 않습니다.

- panel_gold: `libfile_5b40179bfbcc81919ce88f6db22e3079`, source 1278×1230, crop [28,42,1216,1145], ui 1080×1040
- decor_left: `libfile_71d97bfd91408191b9d326b2ff2d729b`, source 1536×1024, crop [128,103,1277,826], ui 283×208
- decor_right: `libfile_3e200bd439e08191b7a4e21b58cd06d1`, source 1441×1092, crop [85,113,1325,884], ui 260×197
- title_plaque_gold: `libfile_27281a9dfbfc8191a8f916701450c59a`, source 2057×764, crop [72,194,1913,362], ui 710×132

`source/`에 다운받은 원본을 보존하고 `ui/`에 표시용 파생본을 저장했습니다. 공식 Library 흐름으로 소비 Mac에 준비해 픽셀을 직접 확인했습니다. crop은 alpha>8 기준 투명 여백 bbox이며, 실제 이미지 alpha를 바꾸지 않습니다. 오른쪽 데코의 252–253 alpha도 유지했습니다. RGB가 밝아도 alpha=0이면 표시되지 않습니다. `prepare_assets.gd`는 여백 crop·균등 resize·투명 contain canvas 패키징만 수행합니다. 인페인팅/캐릭터 제거/이미지 편집을 Python으로 대신하지 않았습니다.

문양·어깨·모서리·꽃을 보호하기 위해 새 자산은 ninepatch로 늘리지 않고 전체 비율을 보존합니다. 실제 fit 크기와 투명 여백은 asset_preparation.json에 있습니다. 장식 z10 / 캐릭터 z20 / 패널 z30 / 꽃 제목판 z40 / 본문·버튼 순으로 조합합니다. 핑크 설명 화살표는 없습니다. 기존 문자 없는 홍색·청록 버튼 자산은 resource_pack_v1/ui에서 재사용하고 전체 그림을 렌더해 둥근 끝과 꽃 비율을 유지합니다.

## 마지막 실제 플레이 상대와 포즈

`WalletService.profile.last_match = {room_id, opponent_won}`를 v1 저장 구조에 호환 가능한 선택 필드로 추가했습니다. VERSION은 1을 유지합니다. 실제 판 시작/이어하기의 `_launch_match`에서만 `remember_match`를 호출합니다. 단순 로비 선택은 기록을 바꾸지 않습니다. 새 실제 판을 시작하면 해당 상대의 일반 포즈로 갱신합니다.

정산에서 result.winner >= 0 && result.winner != my_seat일 때만 opponent_won=true를 저장합니다. 정산 delta의 부호로 승패를 추정하지 않습니다. 내가 직전 경기에서 패배했을 때 기존 `assets/avatars/results/<id>/player_lose.png`(상대 승리 포즈)를 사용합니다. 내가 이기거나 나가리거나 미완료일 때는 `assets/avatars/<id>.png` 일반 포즈를 사용합니다. 저장과 재실행 후에도 유지합니다.

이력이 없는 새 저장은 기본 상대 민준 일반 포즈입니다. 예전 v1 저장은 실제 플레이용 last_room을 사용하되 승패 정보가 없으므로 일반 포즈로 표시합니다. 잘못된 상대 정보는 기본 상대 일반 포즈, 결과 포즈가 없으면 같은 상대 일반 포즈로 복구합니다.

일반 포즈는 기존 투명 원본의 수동 head bbox 기준 머리 폭 410px, 중심 (568.5,515)로 맞춥니다. 결과 포즈는 기존 results/display.json의 source_face_rect 기준 얼굴 폭 300px로 맞춥니다(머리카락 bbox와 기준이 달라 값이 다릅니다). 모두 균등 확대만 하며 얼굴·표정은 편집하지 않습니다. 캐릭터 표시 영역 [0,0,1137,879] 아래는 패널 뒤로 숨깁니다. 기존 15명 일반/상대 승리 자산 모두 검증했습니다.

## 문구·금액·입력

금액·배율·이유·기본 금액·횟수는 실제 AdRecharge.quote, 확률은 LUCKY_TABLE에서 동적으로 표시합니다. text_bindings.json의 +5,400냥 등은 참조용 샘플이며 지급 규칙이 아닙니다. 실제 미리보기는 격리된 mock 지갑의 견적을 표시하므로 +13,800냥, +8,100냥 등 상태별로 달라집니다.

광고는 '광고 보고 받기'를 눌러 선택합니다. '광고 시청 완료 후 받을 금액'을 표시해 사전 지급처럼 안내하지 않습니다. 로딩 중 중복 클릭/닫기를 잠그고 실패·취소 후 기존 refresh_recharge로 새 버튼 상태를 복구합니다. 광고 일일 제한, 지급 조건, 잔액 계산, callback, reward_earned analytics 및 파산 대체지원 로직을 유지했습니다. 실제 광고/유료결제는 실행하지 않았습니다.

배치·색·폰트·터치영역은 layout.json에 있습니다. 버튼 디자인 터치높이 176px는 작은 540×960에서 약 82px입니다. 화면의 일부 PNG가 투명해도 Button 전체 rect가 터치영역입니다. 글씨·금액을 그림에 굽지 않았습니다.

## 검증과 미리보기

- 작은 540×960 / 긴 720×1600 / 넓은 900×1280 실제 Godot 화면
- 복순 이모 일반 / 상대 승리, 이 교수 일반, 나 로커 상대 승리, 이력 없음 기본 상대, 광고 불가 화면
- 15명 일반/상대승리 경로 및 얼굴 표시영역
- 옛 저장/잘못된 상대/결과 자산 누락 fallback, 로비 선택과 실제 플레이 기록 분리, 저장 재실행
- 결과 winner와 delta 부호가 반대인 사례
- 비동기 mock 광고 성공/취소/실패, 빠른 중복 클릭, 진행 중 입력 잠금, 성공시 견적 1회 지급, 취소/실패 미지급 및 재진입, 닫기

`tests/test_recharge_portraits.gd`, `tests/test_recharge_design.gd`, 기존 test_ad_recharge 회귀와 전체 check_all.sh를 실행했습니다. 최종 로그는 verification/에 보관합니다. 원본 사용자 변경을 유지하며 커밋/푸시하지 않았습니다. Android 실제 기기 광고 SDK는 이번 mock 검증 범위에 포함하지 않습니다.

현재 프로젝트에서 실제 mock 화면 재현: `godot --path . -s res://assets/recharge_dialog/resource_pack_v2/preview_game.gd`. ZIP은 새 원본·UI·JSON·미리보기·공유 캐릭터/버튼/보정 metadata를 담은 자산팩이며 별도의 완성 앱 설치파일은 아닙니다.


## 최종 30포즈 배치 보정
기존 고정 확대/879 클립 설명보다 portrait_placements.json의 포즈별 배치와 y=1000 클립이 우선합니다. 원본 PNG는 변경하지 않았습니다. 3개 세로 비율의 90장과 회귀 469개/28항목 검증은 ../portrait_fit/README.md를 참고하세요.
