# RUN — codex-image 로 UI 자산 생성 (배경·버튼·아이콘)

## 슬라이스별 결과
- S1 `tests/asset_check.gd` + `tests/support/asset_audit.gd` + 음성 테스트 4종 — ✅ as planned
- S2 배경 `ui/bg_felt.png`(720×1280) — ✅ as planned
- S3 버튼 `ui/btn_green.png`, `ui/btn_red.png`(투명 배경, 320×96/94) — ✅ as planned
- S4 아이콘 `ui/icon_bell.png`(흔들기), `ui/icon_puff.png`(뻑, 연기 구름) — ✅ as planned
- S5 `data/ui_slices.json`, `UiTheme.texture_style`/`button_style`(이미지가 있으면 9-slice, 없으면 코드로 그린 버튼), `assets/SOURCES.md` "UI 자산" 표 — ✅ as planned

## DoD baseline → after
1. `assets/ui/*.png`: 2(옛 마크) → **7**. `asset_check` → 종료코드 0, `ASSETS used=0 bad=0 undocumented=0 (files=7)`. `used=0`은 이 계획의 기대값(참조 연결은 plan 3·4)
2. 음성 테스트 통과: 단색·완전 투명 → `bad`, `SOURCES.md`에 없는 파일 → `undocumented`, 코드가 참조하는 파일만 `used`, 너무 작은 이미지 → `bad`
3. `test_UI_asset_nine_slice_margins` PASS (경계 ≥4px, 가운데가 남음, `UiTheme.texture_style`의 마진이 JSON과 같음)
4. `SOURCES.md` "UI 자산" 표: 파일·도구(codex-image/gpt-image-2)·프롬프트 요약·생성 크기·후처리. 참고 스크린샷에서 가져온 파일 0개
5. 눈으로 확인(아래)
6. `run_all`: 220 → `passed=225 failed=0`, 린트 통과

## 눈으로 확인한 결과
- 배경: 청록 펠트 직물결과 가장자리 비네팅이 자연스럽다. 참고 화면의 회청록(#3d7f80)보다 **녹색 쪽으로 조금 더 진하다.** 구성 확인에는 문제 없고 필요하면 `UiTheme.BG`와 함께 조정한다.
- 버튼: 위쪽 하이라이트와 아래 어두운 그라데이션이 있는 광택 버튼. 글자 없음. 투명 모서리에 흰 테두리·잔상 없음.
- 종: 금색, 굵은 갈색 외곽선, 잘림 없음. 64~128px로 줄여도 형태가 읽힌다.
- 연기: 회색 세 덩어리 구름, 얼굴·글자 없음. 참고 화면의 상징을 베끼지 않았다.
- 알파는 수치로도 확인: 투명 비율 63~79%, 네 모서리 알파 0.

## 발견·결정 (중요)
- **첫 시도는 생성이 실행되지 않았다.** 저장소 안에서 `codex exec`를 돌리자 codex 세션이 저장소의 forge 상태(진행 중인 목표 루프·대기 계획)를 발견하고 "먼저 마무리할까요?"라고 되묻고 멈췄다. 이미지 0장, 토큰만 소모. **저장소 밖의 빈 폴더(`/tmp/codex_gen`)에서 실행**하도록 바꿔 해결했다. 이 방식은 프로젝트 내용이 외부로 전달될 여지도 줄인다. 다음에 codex-image 를 쓸 때도 같은 방식을 쓸 것.
- 생성 도구가 요청한 1024×1024가 아니라 **1254×1254**를 돌려준 경우가 있어 codex 가 크기 정규화용 재생성을 한 번 더 시도했다. 그 사이 파일이 바뀌지 않도록 제가 띄운 `codex exec` 세션을 중지하고 이미 알파 검증이 끝난 결과물을 후처리했다.
- 투명도 검증은 codex 의 자체 보고 + 제 Pillow 측정(알파 분포·모서리)으로 이중 확인했다. 이미지 뷰어는 투명을 흰색/검정으로 제각각 보여 줘서 눈으로는 판단이 안 됐다 — **투명 여부는 뷰어가 아니라 알파 값으로 판단할 것.**
- 원본(생성 직후 PNG)은 저장소에 두지 않는다. 재생성은 `SOURCES.md` 프롬프트로 가능하다.
- `used=0`: 아직 코드가 이 자산을 참조하지 않는다. 화면(plan 3)·팝업(plan 4)에서 연결하며, 그때 `asset_check`의 `used`가 오른다.
