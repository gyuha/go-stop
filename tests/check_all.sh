#!/usr/bin/env bash
# 프로젝트 전체 검증. 완료 조건 C1~C28 를 한 번에 돌려 요약한다.
#   bash tests/check_all.sh              전체 실행 (마지막 줄: ALL CHECKS PASS (28/28))
#   bash tests/check_all.sh --self-test  평가 함수가 실패를 실제로 잡는지 가짜 입력으로 증명한다
# 각 판정(ev_*)은 "출력 파일 + 종료 코드"만 보는 순수 함수라, 실행 없이도 시험할 수 있다.
cd "$(dirname "$0")/.." || exit 1

MSG=""   # 판정 함수가 사유를 담는다

num() { grep -oE "$1" "$2" | tail -1 | grep -oE '[0-9]+' | head -1; }

# ---- 판정 함수: 0 이면 통과 -------------------------------------------------
ev_c1() { # 출력파일 종료코드  — 전체 테스트: failed=0 이고 N ≥ 150
	local f=$1 rc=$2 n
	n=$(num 'RESULT passed=[0-9]+ failed=0$' "$f")
	[ "$rc" -eq 0 ] && [ -n "$n" ] && [ "$n" -ge 150 ] && { MSG="passed=$n"; return 0; }
	MSG="rc=$rc $(grep '^RESULT' "$f" | tail -1)"; return 1
}
ev_c2() { # 출력파일 — 시나리오 S01~S23 이 모두 PASS
	local n
	n=$(grep '^PASS' "$1" | grep -oE 'test_S(0[1-9]|1[0-9]|2[0-3])_' | sort -u | wc -l | tr -d ' ')
	MSG="시나리오 ${n}/23"; [ "$n" -eq 23 ]
}
ev_c3() { # 출력파일 종료코드 — 2000판 시뮬레이션 불변식
	[ "$2" -eq 0 ] && grep -q 'SIM games=2000 finished=2000 unfinished=0 violations=0' "$1" && { MSG="$(tail -1 "$1")"; return 0; }
	MSG="rc=$2 $(grep '^SIM' "$1" | tail -1)"; return 1
}
ev_c4() { # 출력파일 — 결정론·이어하기·정보은닉
	local a b c
	a=$(grep -cE '^PASS .*::test_DET_replay' "$1"); b=$(grep -cE '^PASS .*::test_DET_resume' "$1"); c=$(grep -cE '^PASS .*::test_FAIR_observation' "$1")
	MSG="replay=$a resume=$b fair=$c"; [ "$a" -ge 1 ] && [ "$b" -ge 1 ] && [ "$c" -ge 1 ]
}
ev_c5() { # 출력파일 종료코드 — NPC 서열
	if [ "$2" -eq 0 ] && grep -q 'LADDER L2>L1 ok' "$1" && grep -q 'LADDER L3>L2 ok' "$1" && grep -q 'BENCH ok' "$1"; then
		MSG="$(grep LADDER "$1" | tr '\n' ' ')"; return 0
	fi
	MSG="rc=$2 $(grep -E 'LADDER|BENCH' "$1" | tr '\n' ' ')"; return 1
}
ev_c6() { # 출력파일 종료코드 — 화면 통합 E2E
	[ "$2" -eq 0 ] && grep -q 'E2E matches=10 completed=10 errors=0' "$1" && { MSG="matches=10"; return 0; }
	MSG="rc=$2 $(grep '^E2E' "$1" | tail -1)"; return 1
}
ev_c7() { # 스모크파일 스모크rc 부팅파일 — 화면 스모크 + 메인 씬 부팅 오류 0
	local n e
	n=$(num 'SMOKE scenes=[0-9]+' "$1")
	e=$(grep -ciE 'error' "$3" || true)
	MSG="scenes=${n:-?} 부팅오류줄=$e"
	[ "$2" -eq 0 ] && [ -f project.godot ] && grep -qE 'SMOKE scenes=[0-9]+ errors=0' "$1" && [ "${n:-0}" -ge 6 ] && [ "$e" -eq 0 ]
}
ev_c8() { # 출력파일 — 경제·파산·충전
	local n miss=""
	n=$(grep -cE '^PASS .*::test_ECON_' "$1")
	for k in bankrupt_threshold recharge_pays_the_quote_once offline_fallback all_in_cap save_atomic; do
		grep -qE "^PASS .*::test_ECON_$k" "$1" || miss="$miss $k"
	done
	MSG="ECON ${n}줄 누락:[${miss# }]"; [ "$n" -ge 8 ] && [ -z "$miss" ]
}
ev_c9() { # (인자 없음) 구조 가드
	local nodes sh rnd
	[ -f core/rule_engine.gd ] || { MSG="core/rule_engine.gd 없음"; return 1; }
	nodes=$(grep -rlE 'extends +(Node|Control|CanvasItem|Node2D|Sprite2D|CanvasLayer)' core ai 2>/dev/null | wc -l | tr -d ' ')
	sh=$(grep -rn '\.shuffle()' core ai 2>/dev/null | wc -l | tr -d ' ')
	rnd=$(grep -rn 'randi()\|randf()\|randomize()' core ai 2>/dev/null | wc -l | tr -d ' ')
	MSG="Node상속=$nodes shuffle=$sh 전역난수=$rnd"; [ "$nodes" -eq 0 ] && [ "$sh" -eq 0 ] && [ "$rnd" -eq 0 ]
}
ev_c10() { # 출력파일 종료코드 — 정적 검사
	local n
	n=$(num 'LINT files=[0-9]+' "$1")
	MSG="$(tail -1 "$1")"
	[ "$2" -eq 0 ] && grep -qE 'LINT files=[0-9]+ errors=0$' "$1" && [ "${n:-0}" -ge 40 ]
}
ev_c11() { # 출력파일 — 화면 구성 기하: layout PASS ≥ 12 + 시작 화면 카드 겹침 회귀 가드
	local n g
	n=$(grep -cE '^PASS .*::test_UI_layout_' "$1")
	g=$(grep -cE '^PASS .*::test_UI_initial_layout_not_piled' "$1")
	MSG="layout=$n not_piled=$g"; [ "$n" -ge 12 ] && [ "$g" -ge 1 ]
}
ev_c12() { # 출력파일 — 팝업·테마: test_UI_popup_ PASS ≥ 8 + 필수 이름
	local n miss=""
	n=$(grep -cE '^PASS .*::test_UI_popup_' "$1")
	for k in panel_style select_floor_cards kookjin_yes_no result_formula result_amount menu_popup go_stop_style bankrupt_style; do
		grep -qE "^PASS .*::test_UI_popup_$k" "$1" || miss="$miss $k"
	done
	MSG="popup ${n}줄 누락:[${miss# }]"; [ "$n" -ge 8 ] && [ -z "$miss" ]
}
ev_c13() { # 출력파일 종료코드 — UI 자산: 참조·무결성·출처 기록
	local n
	n=$(num 'ASSETS used=[0-9]+' "$1")
	MSG="$(grep '^ASSETS' "$1" | tail -1)"
	[ "$2" -eq 0 ] && grep -qE 'ASSETS used=[0-9]+ bad=0 undocumented=0' "$1" && [ "${n:-0}" -ge 3 ]
}
ev_c14() { # 출력파일 종료코드 — 실제 창 렌더링 캡처 검사
	local n
	n=$(num 'RENDER shots=[0-9]+' "$1")
	MSG="$(grep '^RENDER' "$1" | tail -1)"
	[ "$2" -eq 0 ] && grep -qE 'RENDER shots=[0-9]+ errors=0$' "$1" && [ "${n:-0}" -ge 6 ]
}
ev_c15() { # 출력파일 — 카드 연출: test_ANIM_ PASS ≥ 8 + 필수 이름
	local n miss=""
	n=$(grep -cE '^PASS .*::test_ANIM_' "$1")
	for k in blur_during_flight blur_cleared_on_land windup_lift slam_impact speed_zero_instant skip_clears_blur final_layout_unchanged blur_scales_with_distance; do
		grep -qE "^PASS .*::test_ANIM_$k" "$1" || miss="$miss $k"
	done
	MSG="anim ${n}줄 누락:[${miss# }]"; [ "$n" -ge 8 ] && [ -z "$miss" ]
}
ev_c16() { # 출력파일 종료코드 — 실제 창 렌더링: 화면 + 연출(블러·들어올림·먼지) 캡처 ≥ 11장
	local n
	n=$(num 'RENDER shots=[0-9]+' "$1")
	MSG="$(grep '^RENDER' "$1" | tail -1)"
	[ "$2" -eq 0 ] && grep -qE 'RENDER shots=[0-9]+ errors=0$' "$1" && [ "${n:-0}" -ge 11 ]
}
ev_c17() { # 출력파일 — 캐릭터 데이터(승리·패배 대사 포함): test_CHAR_ PASS ≥ 13 + 필수 이름
	local n miss=""
	n=$(grep -cE '^PASS .*::test_CHAR_' "$1")
	for k in roster_matches_characters_json no_old_avatars stakes_monotonic ai_level_bands runtime_images_small unlock_at_first_grant rooms_ids_stable old_save_room_ids_resolve win_lose_lines_exactly_ten_each win_lose_lines_are_short_trimmed_and_unquoted win_lose_lines_are_unique_within_and_across_characters win_lose_lines_have_no_cash_words win_lose_lines_reach_the_room_table; do
		grep -qE "^PASS .*::test_CHAR_$k" "$1" || miss="$miss $k"
	done
	MSG="char ${n}줄 누락:[${miss# }]"; [ "$n" -ge 13 ] && [ -z "$miss" ]
}
ev_c18() { # 출력파일 — 캐릭터 선택 화면: test_LOBBY_ PASS ≥ 8 + 필수 이름
	local n miss=""
	n=$(grep -cE '^PASS .*::test_LOBBY_' "$1")
	for k in cards_15 card_content locked_cards_dim_and_marked select_shows_detail start_launches_chosen_character locked_start_disabled detail_follows_selection scrolls match_uses_character_name; do
		grep -qE "^PASS .*::test_LOBBY_$k" "$1" || miss="$miss $k"
	done
	MSG="lobby ${n}줄 누락:[${miss# }]"; [ "$n" -ge 8 ] && [ -z "$miss" ]
}
ev_c19() { # 출력파일 종료코드 — 실제 창 렌더링: 화면·연출·선택 화면 캡처 ≥ 13장
	local n
	n=$(num 'RENDER shots=[0-9]+' "$1")
	MSG="$(grep '^RENDER' "$1" | tail -1)"
	[ "$2" -eq 0 ] && grep -qE 'RENDER shots=[0-9]+ errors=0$' "$1" && [ "${n:-0}" -ge 13 ]
}
ev_c20() { # 출력파일 — 전적 화면: test_REC_ PASS ≥ 8 + 필수 이름
	local n miss=""
	n=$(grep -cE '^PASS .*::test_REC_' "$1")
	for k in layout_follows_layout_json values_from_profile zero_games_no_division opponent_rows_in_room_order empty_text rows_scroll_all back_top_left_to_title no_sample_numbers runtime_images_small; do
		grep -qE "^PASS .*::test_REC_$k" "$1" || miss="$miss $k"
	done
	MSG="records ${n}줄 누락:[${miss# }]"; [ "$n" -ge 8 ] && [ -z "$miss" ]
}
ev_c21() { # 출력파일 종료코드 — 실제 창 렌더링: 화면·연출·선택·전적 캡처 ≥ 14장
	local n
	n=$(num 'RENDER shots=[0-9]+' "$1")
	MSG="$(grep '^RENDER' "$1" | tail -1)"
	[ "$2" -eq 0 ] && grep -qE 'RENDER shots=[0-9]+ errors=0$' "$1" && [ "${n:-0}" -ge 14 ]
}
ev_c22() { # 출력파일 — 상대 선택 화면 배치: test_STAGE_ PASS ≥ 8 + 필수 이름
	local n miss=""
	n=$(grep -cE '^PASS .*::test_STAGE_' "$1")
	for k in layout_follows_layout_json card_geometry grid_viewport_and_scroll_thumb detail_panel_states detail_fields deficit_and_disabled_start back_and_wallet runtime_images_small; do
		grep -qE "^PASS .*::test_STAGE_$k" "$1" || miss="$miss $k"
	done
	MSG="stage ${n}줄 누락:[${miss# }]"; [ "$n" -ge 8 ] && [ -z "$miss" ]
}
ev_c23() { # 출력파일 — 분배 연출: test_DEAL_ PASS ≥ 9 + 필수 이름
	local n miss=""
	n=$(grep -cE '^PASS .*::test_DEAL_' "$1")
	for k in starts_empty_with_full_deck all_cards_land_where_state_says order_packs_of_five_floor_four cards_leave_deck_one_by_one_with_blur my_cards_face_up_and_opponent_backs_after_landing skip_finishes_instantly speed_zero_is_instant screen_deals_before_first_turn screen_tap_skips_dealing restored_or_instant_matches_start_in_place; do
		grep -qE "^PASS .*::test_DEAL_$k" "$1" || miss="$miss $k"
	done
	MSG="deal ${n}줄 누락:[${miss# }]"; [ "$n" -ge 9 ] && [ -z "$miss" ]
}
ev_c24() { # 출력파일 — 바닥 흔들림(나·상대 모두, 고·피 가져오기·뻑·족보·종료, 설정·진동): test_SHAKE_ PASS ≥ 19 + 필수 이름 + 보드 쪽 두 시험
	local n miss=""
	n=$(grep -cE '^PASS .*::test_SHAKE_' "$1")
	for k in ordinary_play_does_not_shake my_play_in_go_state_shakes go_state_play_shakes_for_either_seat go_strength_scales_with_go_count one_shake_per_play_strongest_wins steal_event_jjok_ddadak_ppuk_eat_clean bomb_shakes_once_at_three ppuk_shakes_lightly new_combo_shakes_once opponent_combo_shakes other_items_do_not_shake kwang_increase_shakes primed_state_does_not_shake_on_restore real_engine_godori_completion screen_primes_presenter_from_state game_end_shakes_strongly game_end_by_start_win_shakes_before_notice setting_off_disables_visual_shake vibration_follows_strength vibration_off_does_not_vibrate; do
		grep -qE "^PASS .*::test_SHAKE_$k" "$1" || miss="$miss $k"
	done
	for k in slam_impact shake_only_when_asked; do
		grep -qE "^PASS .*::test_ANIM_$k" "$1" || miss="$miss ANIM_$k"
	done
	MSG="shake ${n}줄 누락:[${miss# }]"; [ "$n" -ge 19 ] && [ -z "$miss" ]
}
ev_c25() { # 출력파일 — 설정은 게임 안 메뉴에만 있다: 타이틀·앱에 설정 화면 진입이 없다 + 전적 가운데 배치 (test_TITLE_ 필수 이름 + test_META_settings_persist_and_apply)
	local n miss=""
	n=$(grep -cE '^PASS .*::test_TITLE_' "$1")
	for k in buttons_start_stats_only_no_settings_no_resume labels_and_disclaimer layout_follows_layout_json; do
		grep -qE "^PASS .*::test_TITLE_$k" "$1" || miss="$miss $k"
	done
	grep -qE '^PASS .*::test_META_settings_persist_and_apply' "$1" || miss="$miss META_settings_persist_and_apply"
	grep -qE '^PASS .*::test_META_screens_get_services_injected' "$1" || miss="$miss META_screens_get_services_injected"
	[ ! -e meta/settings.gd ] && [ ! -e meta/settings.tscn ] || miss="$miss settings_screen_still_exists"
	grep -q '"settings"' meta/app.gd && miss="$miss app_still_routes_settings"
	MSG="title/settings ${n}줄 누락:[${miss# }]"; [ "$n" -ge 5 ] && [ -z "$miss" ]
}
ev_c26() { # 출력파일 렌더파일 렌더종료코드 — 결과 화면(승리·패배 대사 포함): test_RESULT_ PASS ≥ 12 + 필수 이름 + 승/패 캡처(렌더 17장)
	local n miss="" r
	n=$(grep -cE '^PASS .*::test_RESULT_' "$1")
	for k in layout_and_buttons states_win_lose_nagari amount_is_actual_delta balance_and_all_in details_toggle_and_scroll opponent_from_room can_again_rules long_amount_keeps_all_digits bankrupt_flow_preserved line_follows_outcome line_falls_back_to_signature all_lines_fit_two_lines; do
		grep -qE "^PASS .*::test_RESULT_$k" "$1" || miss="$miss $k"
	done
	r=$(num 'RENDER shots=[0-9]+' "$2")
	MSG="result ${n}줄 누락:[${miss# }] $(grep '^RENDER' "$2" | tail -1)"
	[ "$n" -ge 12 ] && [ -z "$miss" ] && [ "$3" -eq 0 ] && grep -qE 'RENDER shots=[0-9]+ errors=0$' "$2" && [ "${r:-0}" -ge 17 ]
}
ev_c27() { # 출력파일 렌더파일 렌더종료코드 — 게임 중 메뉴 설정: test_MENUSET_ PASS ≥ 9 + 필수 이름 + 렌더 18장(메뉴 설정 캡처 포함)
	local n miss="" r
	n=$(grep -cE '^PASS .*::test_MENUSET_' "$1")
	for k in popup_shows_all_six_settings values_match_saved_settings changes_save_and_apply_immediately sfx_zero_mutes_bus speed_change_applies_to_running_match tap_mode_change_applies_and_clears_selection same_store_as_title_settings continue_leave_buttons_unchanged no_settings_without_app; do
		grep -qE "^PASS .*::test_MENUSET_$k" "$1" || miss="$miss $k"
	done
	r=$(num 'RENDER shots=[0-9]+' "$2")
	MSG="menuset ${n}줄 누락:[${miss# }] $(grep '^RENDER' "$2" | tail -1)"
	[ "$n" -ge 9 ] && [ -z "$miss" ] && [ "$3" -eq 0 ] && grep -qE 'RENDER shots=[0-9]+ errors=0$' "$2" && [ "${r:-0}" -ge 18 ]
}
ev_c28() { # 출력파일 렌더파일 렌더종료코드 — 충전 v2: test_RECHARGE_ PASS ≥ 13 + 필수 이름 + 렌더 20장(충전 팝업 캡처 포함)
	local n miss="" r
	n=$(grep -cE '^PASS .*::test_RECHARGE_' "$1")
	for k in base_reward_has_a_floor_and_scales_with_the_room lucky_roll_boundaries_match_the_probability_table event_welcome_then_daily_first_then_lucky_in_order event_only_the_biggest_multiplier_applies_never_multiplied event_multiplier_never_exceeds_x10 wallet_quote_keeps_the_lucky_draw_until_claimed wallet_claim_pays_the_shown_amount wallet_daily_limit_is_five_claims wallet_new_day_resets_the_count_and_brings_back_daily_first popup_shows_amount_badge_detail_count_and_odds lobby_flow_pays_the_shown_amount_and_closes bankrupt_popup_uses_the_same_quote_with_relief_x2 bankrupt_with_the_daily_limit_used_still_allows_the_claim; do
		grep -qE "^PASS .*::test_RECHARGE_$k" "$1" || miss="$miss $k"
	done
	r=$(num 'RENDER shots=[0-9]+' "$2")
	MSG="recharge ${n}줄 누락:[${miss# }] $(grep '^RENDER' "$2" | tail -1)"
	[ "$n" -ge 13 ] && [ -z "$miss" ] && [ "$3" -eq 0 ] && grep -qE 'RENDER shots=[0-9]+ errors=0$' "$2" && [ "${r:-0}" -ge 20 ]
}
# ---- 자체 시험: 판정 함수가 실패를 실제로 잡는가 -----------------------------
selftest() {
	local d bad=0
	d=$(mktemp -d)
	expect() { # 기대(pass|fail) 이름 함수 인자...
		local want=$1 name=$2; shift 2
		if "$@" >/dev/null 2>&1; then got=pass; else got=fail; fi
		if [ "$got" != "$want" ]; then echo "SELFTEST-ERROR $name: 기대=$want 실제=$got"; bad=1; fi
	}
	printf 'RESULT passed=200 failed=0\n' > "$d/ok1";            expect pass c1_good ev_c1 "$d/ok1" 0
	printf 'RESULT passed=3 failed=1\n'   > "$d/bad1";           expect fail c1_failed_tests ev_c1 "$d/bad1" 1
	expect fail c1_failed_tests_exit0 ev_c1 "$d/bad1" 0   # 종료 코드가 0 이어도 내용이 나쁘면 실패
	printf 'RESULT passed=200 failed=0\n' > "$d/ok1b";           expect fail c1_bad_exit ev_c1 "$d/ok1b" 1
	printf 'RESULT passed=10 failed=0\n'  > "$d/few1";           expect fail c1_too_few ev_c1 "$d/few1" 0
	printf '' > "$d/empty";                                      expect fail c1_no_result ev_c1 "$d/empty" 0
	for i in $(seq -w 1 23); do echo "PASS tests/t.gd::test_S${i}_x"; done > "$d/s23"
	expect pass c2_all_23 ev_c2 "$d/s23"
	grep -v 'test_S12_' "$d/s23" > "$d/s22";                     expect fail c2_missing_one ev_c2 "$d/s22"
	printf 'SIM games=2000 finished=2000 unfinished=0 violations=0 max_actions=29\n' > "$d/sim_ok"
	expect pass c3_good ev_c3 "$d/sim_ok" 0
	printf 'SIM games=2000 finished=2000 unfinished=0 violations=1 max_actions=29\n' > "$d/sim_bad"
	expect fail c3_violation ev_c3 "$d/sim_bad" 1
	expect fail c3_violation_exit0 ev_c3 "$d/sim_bad" 0     # 종료 코드 0, 내용만 나쁨
	expect fail c3_exit_nonzero ev_c3 "$d/sim_ok" 1
	printf 'PASS a::test_DET_replay\nPASS a::test_DET_resume\nPASS a::test_FAIR_observation_x\n' > "$d/det"
	expect pass c4_good ev_c4 "$d/det"
	printf 'PASS a::test_DET_replay\n' > "$d/det_bad";           expect fail c4_missing ev_c4 "$d/det_bad"
	printf 'LADDER L2>L1 ok mean=+7\nLADDER L3>L2 ok mean=+0.8\nBENCH ok\n' > "$d/b_ok"
	expect pass c5_good ev_c5 "$d/b_ok" 0
	printf 'LADDER L2>L1 ok mean=+7\nLADDER L3>L2 FAIL mean=-0.6\nBENCH FAIL\n' > "$d/b_bad"
	expect fail c5_ladder_fail ev_c5 "$d/b_bad" 1
	expect fail c5_ladder_fail_exit0 ev_c5 "$d/b_bad" 0
	printf 'LADDER L2>L1 ok mean=+7\nLADDER L3>L2 FAIL mean=-0.6\nBENCH ok\n' > "$d/b_mixed"
	expect fail c5_l3_line_fails_but_bench_ok ev_c5 "$d/b_mixed" 0   # 각 줄이 독립적으로 검사되는지
	printf 'LADDER L2>L1 FAIL mean=-1\nLADDER L3>L2 ok mean=+1\nBENCH ok\n' > "$d/b_mixed2"
	expect fail c5_l2_line_fails_but_bench_ok ev_c5 "$d/b_mixed2" 0
	printf 'E2E matches=10 completed=10 errors=0\n' > "$d/e_ok"; expect pass c6_good ev_c6 "$d/e_ok" 0
	printf 'E2E matches=10 completed=9 errors=1\n' > "$d/e_bad"; expect fail c6_incomplete ev_c6 "$d/e_bad" 1
	expect fail c6_incomplete_exit0 ev_c6 "$d/e_bad" 0
	printf 'SMOKE scenes=6 errors=0\n' > "$d/sm_ok"; printf 'Godot Engine v4\n' > "$d/boot_ok"
	expect pass c7_good ev_c7 "$d/sm_ok" 0 "$d/boot_ok"
	printf 'SMOKE scenes=6 errors=1\n' > "$d/sm_bad";            expect fail c7_smoke_error ev_c7 "$d/sm_bad" 1 "$d/boot_ok"
	expect fail c7_smoke_error_exit0 ev_c7 "$d/sm_bad" 0 "$d/boot_ok"
	printf 'SMOKE scenes=5 errors=0\n' > "$d/sm_few";            expect fail c7_few_scenes ev_c7 "$d/sm_few" 0 "$d/boot_ok"
	printf 'SCRIPT ERROR: Parse Error\n' > "$d/boot_bad";        expect fail c7_boot_error ev_c7 "$d/sm_ok" 0 "$d/boot_bad"
	{ for k in bankrupt_threshold recharge_pays_the_quote_once offline_fallback all_in_cap save_atomic a b c d; do echo "PASS t::test_ECON_$k"; done; } > "$d/econ"
	expect pass c8_good ev_c8 "$d/econ"
	grep -v offline_fallback "$d/econ" > "$d/econ_bad";          expect fail c8_missing_name_but_enough_lines ev_c8 "$d/econ_bad"   # 줄 수(8)는 충분, 필수 이름만 빠짐
	grep -vE 'a$|b$|c$|d$' "$d/econ" > "$d/econ_few";            expect fail c8_too_few ev_c8 "$d/econ_few"
	printf 'LINT files=60 errors=0\n' > "$d/l_ok";               expect pass c10_good ev_c10 "$d/l_ok" 0
	printf 'LINT files=60 errors=2\n' > "$d/l_bad";              expect fail c10_errors ev_c10 "$d/l_bad" 1
	expect fail c10_errors_exit0 ev_c10 "$d/l_bad" 0
	printf 'LINT files=12 errors=0\n' > "$d/l_few";              expect fail c10_few_files ev_c10 "$d/l_few" 0
	{ for k in a b c d e f g h i j k l; do echo "PASS t::test_UI_layout_$k"; done; echo "PASS t::test_UI_initial_layout_not_piled"; } > "$d/lay"
	expect pass c11_good ev_c11 "$d/lay"
	grep -v not_piled "$d/lay" > "$d/lay_nog";                   expect fail c11_missing_regression_guard ev_c11 "$d/lay_nog"
	grep -vE 'layout_(a|b|c)$' "$d/lay" > "$d/lay_few";          expect fail c11_too_few ev_c11 "$d/lay_few"
	{ for k in panel_style select_floor_cards kookjin_yes_no result_formula result_amount menu_popup go_stop_style bankrupt_style; do echo "PASS t::test_UI_popup_$k"; done; } > "$d/pop"
	expect pass c12_good ev_c12 "$d/pop"
	grep -v menu_popup "$d/pop" > "$d/pop_bad";                  expect fail c12_missing_menu ev_c12 "$d/pop_bad"
	{ cat "$d/pop"; for k in a b c; do echo "PASS t::test_UI_popup_$k"; done; } | grep -v kookjin > "$d/pop_name";  expect fail c12_enough_lines_missing_name ev_c12 "$d/pop_name"
	printf 'ASSETS used=5 bad=0 undocumented=0 (files=7)\n' > "$d/as_ok"; expect pass c13_good ev_c13 "$d/as_ok" 0
	printf 'ASSETS used=5 bad=1 undocumented=0\n' > "$d/as_bad";   expect fail c13_bad_image ev_c13 "$d/as_bad" 1
	expect fail c13_bad_image_exit0 ev_c13 "$d/as_bad" 0
	printf 'ASSETS used=5 bad=0 undocumented=2\n' > "$d/as_und";   expect fail c13_undocumented ev_c13 "$d/as_und" 0
	printf 'ASSETS used=1 bad=0 undocumented=0\n' > "$d/as_few";   expect fail c13_unused ev_c13 "$d/as_few" 0
	printf 'RENDER shots=8 errors=0\n' > "$d/r_ok";                expect pass c14_good ev_c14 "$d/r_ok" 0
	printf 'RENDER shots=8 errors=3\n' > "$d/r_bad";               expect fail c14_errors ev_c14 "$d/r_bad" 1
	expect fail c14_errors_exit0 ev_c14 "$d/r_bad" 0
	printf 'RENDER shots=3 errors=0\n' > "$d/r_few";               expect fail c14_few_shots ev_c14 "$d/r_few" 0
	{ for k in blur_during_flight blur_cleared_on_land windup_lift slam_impact speed_zero_instant skip_clears_blur final_layout_unchanged blur_scales_with_distance; do echo "PASS t::test_ANIM_$k"; done; } > "$d/an"
	expect pass c15_good ev_c15 "$d/an"
	grep -v windup_lift "$d/an" > "$d/an_bad";                   expect fail c15_missing_windup ev_c15 "$d/an_bad"
	{ cat "$d/an"; echo "PASS t::test_ANIM_x"; } | grep -v skip_clears > "$d/an_name"; expect fail c15_enough_lines_missing_name ev_c15 "$d/an_name"
	printf 'RENDER shots=11 errors=0\n' > "$d/rm_ok";              expect pass c16_good ev_c16 "$d/rm_ok" 0
	printf 'RENDER shots=11 errors=2\n' > "$d/rm_bad";             expect fail c16_errors ev_c16 "$d/rm_bad" 1
	expect fail c16_errors_exit0 ev_c16 "$d/rm_bad" 0
	printf 'RENDER shots=8 errors=0\n' > "$d/rm_few";              expect fail c16_missing_motion_shots ev_c16 "$d/rm_few" 0
	{ for k in roster_matches_characters_json no_old_avatars stakes_monotonic ai_level_bands runtime_images_small unlock_at_first_grant rooms_ids_stable old_save_room_ids_resolve win_lose_lines_exactly_ten_each win_lose_lines_are_short_trimmed_and_unquoted win_lose_lines_are_unique_within_and_across_characters win_lose_lines_have_no_cash_words win_lose_lines_reach_the_room_table; do echo "PASS t::test_CHAR_$k"; done; } > "$d/ch"
	expect pass c17_good ev_c17 "$d/ch"
	grep -v ai_level_bands "$d/ch" > "$d/ch_bad";                expect fail c17_missing_ai_bands ev_c17 "$d/ch_bad"
	{ cat "$d/ch"; echo "PASS t::test_CHAR_x"; } | grep -v no_old_avatars > "$d/ch_name"; expect fail c17_enough_lines_missing_name ev_c17 "$d/ch_name"
	{ for k in cards_15 card_content locked_cards_dim_and_marked select_shows_detail start_launches_chosen_character locked_start_disabled detail_follows_selection scrolls match_uses_character_name; do echo "PASS t::test_LOBBY_$k"; done; } > "$d/lb"
	expect pass c18_good ev_c18 "$d/lb"
	grep -v scrolls "$d/lb" > "$d/lb_bad";                       expect fail c18_missing_scrolls ev_c18 "$d/lb_bad"
	{ cat "$d/lb"; echo "PASS t::test_LOBBY_x"; } | grep -v locked_start > "$d/lb_name"; expect fail c18_enough_lines_missing_name ev_c18 "$d/lb_name"
	printf 'RENDER shots=13 errors=0\n' > "$d/rn_ok";              expect pass c19_good ev_c19 "$d/rn_ok" 0
	printf 'RENDER shots=13 errors=2\n' > "$d/rn_bad";             expect fail c19_errors ev_c19 "$d/rn_bad" 1
	expect fail c19_errors_exit0 ev_c19 "$d/rn_bad" 0
	printf 'RENDER shots=11 errors=0\n' > "$d/rn_few";             expect fail c19_missing_select_shots ev_c19 "$d/rn_few" 0
	{ for k in layout_follows_layout_json values_from_profile zero_games_no_division opponent_rows_in_room_order empty_text rows_scroll_all back_top_left_to_title no_sample_numbers runtime_images_small; do echo "PASS t::test_REC_$k"; done; } > "$d/rc"
	expect pass c20_good ev_c20 "$d/rc"
	grep -v rows_scroll_all "$d/rc" > "$d/rc_bad";               expect fail c20_missing_scroll ev_c20 "$d/rc_bad"
	{ cat "$d/rc"; echo "PASS t::test_REC_x"; } | grep -v no_sample > "$d/rc_name"; expect fail c20_enough_lines_missing_name ev_c20 "$d/rc_name"
	printf 'RENDER shots=14 errors=0\n' > "$d/rr_ok";              expect pass c21_good ev_c21 "$d/rr_ok" 0
	printf 'RENDER shots=14 errors=1\n' > "$d/rr_bad";             expect fail c21_errors ev_c21 "$d/rr_bad" 1
	expect fail c21_errors_exit0 ev_c21 "$d/rr_bad" 0
	printf 'RENDER shots=13 errors=0\n' > "$d/rr_few";             expect fail c21_missing_records_shot ev_c21 "$d/rr_few" 0
	{ for k in layout_follows_layout_json card_geometry grid_viewport_and_scroll_thumb detail_panel_states detail_fields deficit_and_disabled_start back_and_wallet runtime_images_small; do echo "PASS t::test_STAGE_$k"; done; } > "$d/sg"
	expect pass c22_good ev_c22 "$d/sg"
	grep -v detail_panel_states "$d/sg" > "$d/sg_bad";           expect fail c22_missing_panel_states ev_c22 "$d/sg_bad"
	{ cat "$d/sg"; echo "PASS t::test_STAGE_x"; } | grep -v card_geometry > "$d/sg_name"; expect fail c22_enough_lines_missing_name ev_c22 "$d/sg_name"
	printf 'PASS t::test_STAGE_card_geometry\n' > "$d/sg_few";          expect fail c22_too_few ev_c22 "$d/sg_few"
	{ for k in starts_empty_with_full_deck all_cards_land_where_state_says order_packs_of_five_floor_four cards_leave_deck_one_by_one_with_blur my_cards_face_up_and_opponent_backs_after_landing skip_finishes_instantly speed_zero_is_instant screen_deals_before_first_turn screen_tap_skips_dealing restored_or_instant_matches_start_in_place; do echo "PASS t::test_DEAL_$k"; done; } > "$d/dl"
	expect pass c23_good ev_c23 "$d/dl"
	grep -v order_packs "$d/dl" > "$d/dl_bad";                   expect fail c23_missing_order ev_c23 "$d/dl_bad"
	{ cat "$d/dl"; echo "PASS t::test_DEAL_x"; } | grep -v screen_tap > "$d/dl_name"; expect fail c23_enough_lines_missing_name ev_c23 "$d/dl_name"
	printf 'PASS t::test_DEAL_speed_zero_is_instant\n' > "$d/dl_few"; expect fail c23_too_few ev_c23 "$d/dl_few"
	{ for k in ordinary_play_does_not_shake my_play_in_go_state_shakes go_state_play_shakes_for_either_seat go_strength_scales_with_go_count one_shake_per_play_strongest_wins steal_event_jjok_ddadak_ppuk_eat_clean bomb_shakes_once_at_three ppuk_shakes_lightly new_combo_shakes_once opponent_combo_shakes other_items_do_not_shake kwang_increase_shakes primed_state_does_not_shake_on_restore real_engine_godori_completion screen_primes_presenter_from_state game_end_shakes_strongly game_end_by_start_win_shakes_before_notice setting_off_disables_visual_shake vibration_follows_strength vibration_off_does_not_vibrate; do echo "PASS t::test_SHAKE_$k"; done; echo "PASS t::test_ANIM_slam_impact"; echo "PASS t::test_ANIM_shake_only_when_asked"; } > "$d/sk"
	expect pass c24_good ev_c24 "$d/sk"
	grep -v new_combo "$d/sk" > "$d/sk_bad";                     expect fail c24_missing_combo ev_c24 "$d/sk_bad"
	grep -v shake_only_when_asked "$d/sk" > "$d/sk_anim";        expect fail c24_missing_board_test ev_c24 "$d/sk_anim"
	{ cat "$d/sk"; echo "PASS t::test_SHAKE_x"; } | grep -v primes_presenter > "$d/sk_name"; expect fail c24_enough_lines_missing_name ev_c24 "$d/sk_name"
	{ for k in buttons_start_stats_only_no_settings_no_resume labels_and_disclaimer layout_follows_layout_json characters_five_fit_above_buttons images_are_runtime_sized; do echo "PASS t::test_TITLE_$k"; done; echo "PASS t::test_META_settings_persist_and_apply"; echo "PASS t::test_META_screens_get_services_injected"; } > "$d/se"
	expect pass c25_good ev_c25 "$d/se"
	grep -v labels_and_disclaimer "$d/se" > "$d/se_bad";         expect fail c25_missing_title_name ev_c25 "$d/se_bad"
	grep -v settings_persist "$d/se" > "$d/se_p";                expect fail c25_missing_persist ev_c25 "$d/se_p"
	printf 'PASS t::test_TITLE_labels_and_disclaimer\n' > "$d/se_few"; expect fail c25_too_few ev_c25 "$d/se_few"
	{ for k in layout_and_buttons states_win_lose_nagari amount_is_actual_delta balance_and_all_in details_toggle_and_scroll opponent_from_room can_again_rules long_amount_keeps_all_digits bankrupt_flow_preserved line_follows_outcome line_falls_back_to_signature all_lines_fit_two_lines; do echo "PASS t::test_RESULT_$k"; done; } > "$d/rs"
	printf 'RENDER shots=17 errors=0\n' > "$d/rs_r"; printf 'RENDER shots=15 errors=0\n' > "$d/rs_r17"; printf 'RENDER shots=17 errors=1\n' > "$d/rs_rbad"
	expect pass c26_good ev_c26 "$d/rs" "$d/rs_r" 0
	grep -v amount_is_actual "$d/rs" > "$d/rs_bad";              expect fail c26_missing_amount ev_c26 "$d/rs_bad" "$d/rs_r" 0
	{ cat "$d/rs"; echo "PASS t::test_RESULT_x"; } | grep -v bankrupt_flow > "$d/rs_name"; expect fail c26_enough_lines_missing_name ev_c26 "$d/rs_name" "$d/rs_r" 0
	printf 'PASS t::test_RESULT_can_again_rules\n' > "$d/rs_few";       expect fail c26_too_few ev_c26 "$d/rs_few" "$d/rs_r" 0
	expect fail c26_missing_result_shots ev_c26 "$d/rs" "$d/rs_r17" 0
	expect fail c26_render_errors ev_c26 "$d/rs" "$d/rs_rbad" 1
	expect fail c26_render_errors_exit0 ev_c26 "$d/rs" "$d/rs_rbad" 0
	{ for k in popup_shows_all_six_settings values_match_saved_settings changes_save_and_apply_immediately sfx_zero_mutes_bus speed_change_applies_to_running_match tap_mode_change_applies_and_clears_selection same_store_as_title_settings continue_leave_buttons_unchanged no_settings_without_app; do echo "PASS t::test_MENUSET_$k"; done; } > "$d/ms"
	printf 'RENDER shots=18 errors=0\n' > "$d/ms_r"; printf 'RENDER shots=17 errors=0\n' > "$d/ms_r19"; printf 'RENDER shots=18 errors=1\n' > "$d/ms_rbad"
	expect pass c27_good ev_c27 "$d/ms" "$d/ms_r" 0
	grep -v sfx_zero "$d/ms" > "$d/ms_bad";                      expect fail c27_missing_sfx ev_c27 "$d/ms_bad" "$d/ms_r" 0
	{ cat "$d/ms"; echo "PASS t::test_MENUSET_x"; } | grep -v no_settings_without > "$d/ms_name"; expect fail c27_enough_lines_missing_name ev_c27 "$d/ms_name" "$d/ms_r" 0
	printf 'PASS t::test_MENUSET_sfx_zero_mutes_bus\n' > "$d/ms_few";   expect fail c27_too_few ev_c27 "$d/ms_few" "$d/ms_r" 0
	expect fail c27_missing_menu_shot ev_c27 "$d/ms" "$d/ms_r19" 0
	expect fail c27_render_errors ev_c27 "$d/ms" "$d/ms_rbad" 1
	expect fail c27_render_errors_exit0 ev_c27 "$d/ms" "$d/ms_rbad" 0
	{ for k in base_reward_has_a_floor_and_scales_with_the_room lucky_roll_boundaries_match_the_probability_table event_welcome_then_daily_first_then_lucky_in_order event_only_the_biggest_multiplier_applies_never_multiplied event_multiplier_never_exceeds_x10 wallet_quote_keeps_the_lucky_draw_until_claimed wallet_claim_pays_the_shown_amount wallet_daily_limit_is_five_claims wallet_new_day_resets_the_count_and_brings_back_daily_first popup_shows_amount_badge_detail_count_and_odds lobby_flow_pays_the_shown_amount_and_closes bankrupt_popup_uses_the_same_quote_with_relief_x2 bankrupt_with_the_daily_limit_used_still_allows_the_claim; do echo "PASS t::test_RECHARGE_$k"; done; } > "$d/ad"
	printf 'RENDER shots=20 errors=0\n' > "$d/ad_r"; printf 'RENDER shots=19 errors=0\n' > "$d/ad_r19"; printf 'RENDER shots=20 errors=1\n' > "$d/ad_rbad"
	expect pass c28_good ev_c28 "$d/ad" "$d/ad_r" 0
	grep -v event_multiplier_never "$d/ad" > "$d/ad_bad";           expect fail c28_missing_cap ev_c28 "$d/ad_bad" "$d/ad_r" 0
	{ cat "$d/ad"; echo "PASS t::test_RECHARGE_x"; } | grep -v daily_limit > "$d/ad_name"; expect fail c28_enough_lines_missing_name ev_c28 "$d/ad_name" "$d/ad_r" 0
	printf 'PASS t::test_RECHARGE_event_multiplier_never_exceeds_x10\n' > "$d/ad_few"; expect fail c28_too_few ev_c28 "$d/ad_few" "$d/ad_r" 0
	expect fail c28_missing_popup_shot ev_c28 "$d/ad" "$d/ad_r19" 0
	expect fail c28_render_errors ev_c28 "$d/ad" "$d/ad_rbad" 1
	expect fail c28_render_errors_exit0 ev_c28 "$d/ad" "$d/ad_rbad" 0
	rm -rf "$d"
	if [ "$bad" -eq 0 ]; then echo "SELFTEST ok"; return 0; fi
	echo "SELFTEST FAIL"; return 1
}

if [ "${1:-}" = "--self-test" ]; then selftest; exit $?; fi

# ---- 실행 --------------------------------------------------------------------
GD="bash tests/gd.sh"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
pass=0
total=28
report() { # id 통과(0/1)
	if [ "$2" -eq 0 ]; then echo "OK   $1 $MSG"; pass=$((pass + 1)); else echo "FAIL $1 $MSG"; fi
}

$GD -s res://tests/run_all.gd > "$T/run_all" 2>&1; rc_all=$?
ev_c1 "$T/run_all" $rc_all;                     report C1 $?
ev_c2 "$T/run_all";                             report C2 $?
$GD -s res://tests/simulate.gd -- --games 2000 --seed 20261002 --policy random > "$T/sim" 2>&1; rc=$?
ev_c3 "$T/sim" $rc;                             report C3 $?
ev_c4 "$T/run_all";                             report C4 $?
$GD -s res://tests/ai_bench.gd -- --games 2000 --seed 7 > "$T/bench" 2>&1; rc=$?
ev_c5 "$T/bench" $rc;                           report C5 $?
$GD -s res://tests/e2e_autoplay.gd -- --matches 10 > "$T/e2e" 2>&1; rc=$?
ev_c6 "$T/e2e" $rc;                             report C6 $?
$GD -s res://tests/smoke_scenes.gd > "$T/smoke" 2>&1; rc_smoke=$?
# 메인 씬 부팅: 실제 사용자 저장소를 건드리지 않도록 저장 폴더를 임시 폴더로 돌린다.
MATGO_SAVE_ROOT="$T/save" $GD --quit-after 60 > "$T/boot" 2>&1
ev_c7 "$T/smoke" $rc_smoke "$T/boot";           report C7 $?
ev_c8 "$T/run_all";                             report C8 $?
ev_c9;                                          report C9 $?
bash tests/lint.sh > "$T/lint" 2>&1; rc=$?
ev_c10 "$T/lint" $rc;                           report C10 $?
ev_c11 "$T/run_all";                            report C11 $?
ev_c12 "$T/run_all";                            report C12 $?
$GD -s res://tests/asset_check.gd > "$T/assets" 2>&1; rc=$?
ev_c13 "$T/assets" $rc;                         report C13 $?
MATGO_SAVE_ROOT="$T/rsave" bash tests/render_check.sh > "$T/render" 2>&1; rc=$?
ev_c14 "$T/render" $rc;                         report C14 $?
ev_c15 "$T/run_all";                            report C15 $?
ev_c16 "$T/render" $rc;                         report C16 $?
ev_c17 "$T/run_all";                            report C17 $?
ev_c18 "$T/run_all";                            report C18 $?
ev_c19 "$T/render" $rc;                         report C19 $?
ev_c20 "$T/run_all";                            report C20 $?
ev_c21 "$T/render" $rc;                         report C21 $?
ev_c22 "$T/run_all";                            report C22 $?
ev_c23 "$T/run_all";                            report C23 $?
ev_c24 "$T/run_all";                            report C24 $?
ev_c25 "$T/run_all";                            report C25 $?
ev_c26 "$T/run_all" "$T/render" $rc;           report C26 $?
ev_c27 "$T/run_all" "$T/render" $rc;           report C27 $?
ev_c28 "$T/run_all" "$T/render" $rc;           report C28 $?

if [ "$pass" -eq "$total" ]; then
	echo "ALL CHECKS PASS ($pass/$total)"; exit 0
fi
echo "CHECKS FAILED ($pass/$total)"; exit 1
