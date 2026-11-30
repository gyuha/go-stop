# RUN — 카드 이동: 모션 블러 + 들어서 내려치는 연출

## 슬라이스별 결과
- S1 `game/shaders/card_motion_blur.gdshader`(9탭 방향 블러, 프리멀티 알파 평균), `CardView.set_motion_blur/clear_motion_blur/blur_amount` — ✅ as planned
- S2 `BoardView._fly`: 들어올림(0.10s, 36px 위·×1.2·기울임) → 내리꽂음(0.14s, cubic ease-in, 속도∝p^1.5 블러, 거리 비례) → 착지(납작해졌다 복원 0.07s, 먼지 6개, 보드 흔들림). 합계 0.31s(≤0.45). 손패·더미→바닥만 "내려치기"(들어올림·먼지·흔들림), 바닥→획득패는 블러 쓸어가기만 — ✅ as planned(구분은 계획에 없던 세부 결정)
- S3 `speed 0`·헤드리스는 트윈 없이 즉시, `finish_animations()`(진행 중 트윈을 `custom_step(60)`으로 끝내 `finished`를 정상 방출 + 블러 해제) 를 `Presenter.skip()` 이 호출 — ✅ as planned
- S4 `tests/test_anim.gd` 10개. 트윈을 `manual_step` + `step_anim(sec)`로 직접 진행해 결정적 — ✅
- S5 변이 3종 — 아래

## 발견
- 테스트에서 보드를 트리에 붙인 직후엔 `is_inside_tree()`가 false라 연출이 꺼져 있었다(트윈이 0개). `await process_frame` 한 번이 필요. 처음엔 이 때문에 테스트가 "즉시 도착"만 보고 있었다.
- 최종 위치 변이(착지 배율 오류)가 처음엔 안 잡혔다: 착지 충격 단계가 배율을 `sc`로 다시 맞추기 때문. 들어올림 없는 경로(획득패)를 `final_layout_unchanged`에 추가해 잡도록 보강.

## DoD 결과
1. `run_all` → `passed=262 failed=0`(옛 252 + test_ANIM 10), lint 통과, E2E·스모크 통과
2. 필수 이름 8종 PASS
3. 블러: 비행 중 >0.05·셰이더 부착, 착지 후 정확히 0·material null, 멀수록 세다(far > near×1.5)
4. 최종 배치 연출 유무 동일(바닥·획득패 두 경로)
5. 총 0.31s ≤ 0.45s
6. `git diff --stat main -- core ai` → 0줄

## 변이 확인
| 변이 | 잡은 테스트 |
|---|---|
| 착지 때 블러 해제 삭제 | `blur_cleared_on_land` |
| 들어올림 단계 삭제 | `windup_lift`, `blur_during_flight`, `skip_clears_blur`, `slam_impact` |
| 내리꽂는 중 배율 목표 오류 | `final_layout_unchanged`(획득패 경로 추가 후) |
