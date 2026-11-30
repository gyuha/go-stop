# 복순 이모 광고 충전 다이얼로그

- 적용: `meta/recharge_popup.gd`. 우리동네 맞고의 기존 게임 배경·청록 패널·홍색 진행 / 청록 닫기 버튼을 유지한다.
- 재사용: `assets/avatars/ui/bok_sun.png` (512px 투명 캐릭터). AtlasTexture의 (64, 0, 384, 320) 상반신 영역을 표시해 얼굴과 손을 키운다. 원본 파일은 수정하지 않는다. 신규 생성 없음.
- 첨부: Library `libfile_118dc2f5a7588191b430629fec51d214`를 공식 materialize 흐름으로 소비 Mac에 다운로드, 읽기와 실제 픽셀 확인. `before.png`: +5,400냥, ×2 행운 배율, 기본 2,700냥×2, 오늘 2/5회.
- `after_small.png` 540×960 / `after_long.png` 720×1600 / `after_wide.png` 900×1280: 실제 Godot mock 렌더. 재현 견적은 AdRecharge.quote(30000, true, 2, 2, false): +5,000냥, 기본 2,500냥×2. 첨부와 다른 지갑 상태이므로 금액 차이가 있으며 UI 금액 하드코딩은 없다.
- 금액·배율·이유·오늘 횟수·행운 확률은 기존 견적과 상수에서 표시한다. '광고 시청 완료 후 받을 금액' 안내로 지급 전 상태와 명시적 선택을 구분한다.
- buttons/values/chosen 계약 [ad, close] 유지. 선택 중 버튼을 잠가 빠른 중복 선택을 차단하고 '광고 준비 중…' 표시. 실패/취소 시 기존 refresh_recharge → open으로 복구한다. disabled 버튼은 합성 입력도 무시한다. 지갑/광고/분석 로직 변경 없음.
- 검증: tests/test_recharge_design.gd (작은/긴/넓은 세로, 터치높이, 중복클릭, 비활성, 닫기, 재진입); 기존 test_ad_recharge.gd (실패/취소/보상완료/횟수/계산) 포함 전체 463 통과. check_all.sh 전체 28/28, RENDER 20 errors=0. check_all.log에 결과 보존.
- 재현: MATGO_SAVE_ROOT=/tmp/matgo-recharge-preview godot --path . -s res://tests/preview_recharge.gd
- 실제 광고 시청·결제·계정 설정·커밋·푸시 없음. Android 실제 기기 광고 SDK 검증은 수행하지 않음.

- Library 미리보기: `libfile_a62bbf6e03b88191bac29cac1639492e` (`after_small.png`). 최종 전체 회귀 `final_tests.log`: 463/0. 전용 미리보기 종료 시 Godot ObjectDB 2개/리소스 1개 정리 경고가 남음(화면 생성과 회귀는 통과); 실제 광고 SDK는 미검증.
