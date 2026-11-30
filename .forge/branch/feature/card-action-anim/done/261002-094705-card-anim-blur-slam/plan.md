<!-- forge-slug: card-anim-blur-slam -->
<!-- task: 15 -->
<!-- part: 1/2 -->
<!-- tdd: off -->
# 카드 이동: 모션 블러 + 들어서 내려치는 연출

## Goal / Non-goals
- Goal: `BoardView.move_card`/`_apply_targets`로 카드가 구역을 옮길 때(특히 손패→바닥, 더미→바닥, 바닥→획득패) ① 들어올림(위로 뜸·확대·살짝 기울임, ~0.12s) ② 가속해 내리꽂음(ease-in, ~0.15s, 이동 방향으로 모션 블러 셰이더 강도 ∝ 속도·거리) ③ 착지 충격(살짝 찌그러졌다 복원 ~0.08s + 먼지 효과 + 보드 짧은 흔들림)을 낸다. 착지하면 블러 0. 총 ≤ 0.45s×speed. `speed==0`·건너뛰기·헤드리스(`not is_inside_tree()`)에서는 연출 없이 즉시 최종 배치, 블러 0.
- Non-goals: 규칙·이벤트 순서 변경, 사운드, 레이아웃 좌표 변경(`LayoutSpec`의 목표 위치는 그대로).

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고: `game/views/board_view.gd`(`move_card`, `layout`, `_apply_targets`, `targets`), `game/views/card_view.gd`, `game/presenter.gd`(`speed`, `skip`), `assets/ui/icon_puff.png`(먼지 효과로 재사용 가능), loop.md "해석과 가정"
- Definition of Done:
  1. `bash tests/gd.sh -s res://tests/run_all.gd | tail -1` → `failed=0` (기존 테스트 전부)
  2. `grep -c '^PASS .*test_ANIM_'` ≥ 8, 이름에 `blur_during_flight` `blur_cleared_on_land` `windup_lift` `slam_impact` `speed_zero_instant` `skip_clears_blur` `final_layout_unchanged` `blur_scales_with_distance` 포함
  3. 카드 셰이더 uniform(블러 세기·방향)을 읽어 검증: 비행 중 > 0, 착지 후 정확히 0, 거리가 클수록 세다
  4. 최종 배치는 연출 유무와 같다: 연출 후 모든 카드의 position/scale/rotation 이 `targets` 와 같고 `speed 0` 결과와 동일 (`final_layout_unchanged`)
  5. 한 장 이동 총 연출 시간 ≤ 0.45×speed (트윈 길이 합을 코드 상수로 노출해 테스트)
  6. `git diff --stat main -- core ai | wc -l` → `0`

## Work slices
- [ ] S1. 카드 모션 블러 셰이더(`game/shaders/card_motion_blur.gdshader`, canvas_item, 방향·세기 uniform, 호환 렌더러 호환)와 `CardView.set_motion_blur(dir, strength)` / `clear_motion_blur()` — completion criterion: DoD 3 일부
- [ ] S2. `BoardView`에 카드 한 장 이동 연출(`_fly(v, pos, scale, rot)`: 들어올림 → 내리꽂음 → 착지 충격)과 상수(`WINDUP_SEC` `SLAM_SEC` `IMPACT_SEC`), 먼지 효과(`icon_puff` 재사용, 짧게 페이드)·보드 흔들림, 연출 총합 상수 — completion criterion: DoD 3, 5
- [ ] S3. `speed 0`/건너뛰기/헤드리스 경로에서 즉시 배치·블러 해제, 진행 중 `skip` 시 트윈 종료·최종 배치 — completion criterion: `speed_zero_instant`, `skip_clears_blur`
- [ ] S4. `tests/test_anim.gd` 8개 이상(위 이름) — 시간 대신 트윈 진행을 직접 표본 추출해 결정적으로 — completion criterion: DoD 2 (depends: S1~S3)
- [ ] S5. 변이 확인: (a) 블러 해제 호출 삭제 → `blur_cleared_on_land` 실패 (b) 들어올림 단계 삭제 → `windup_lift` 실패 (c) 최종 위치 트윈 목표 오류 → `final_layout_unchanged` 실패 — 결과를 run.md 에 기록
