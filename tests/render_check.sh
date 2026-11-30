#!/usr/bin/env bash
# 실제로 그려 본 화면을 캡처해 구역별 픽셀을 검사한다(작은 창을 잠깐 띄운다).
#   bash tests/render_check.sh                      검사만
#   bash tests/render_check.sh --save docs/ui-shots 캡처도 보관(사람이 눈으로 볼 용도)
#   bash tests/render_check.sh --measure            문턱값 보정용 측정값 출력
# 창을 못 띄우는 환경(화면 없음)에서는 RENDER 줄이 나오지 않으므로 사유를 출력하고 실패(종료 코드 2)한다.
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-godot}"
LIMIT="${RENDER_TIMEOUT:-180}"
ARGS=()
while [ $# -gt 0 ]; do
	case "$1" in
		--save) ARGS+=("--save" "$(cd "$(dirname "$2")" 2>/dev/null && pwd)/$(basename "$2")"); shift 2 ;;
		*) ARGS+=("$1"); shift ;;
	esac
done
export MATGO_SAVE_ROOT="${MATGO_SAVE_ROOT:-$(mktemp -d)}"
"$GODOT" --headless --path . --import >/dev/null 2>&1
OUT=$(mktemp)
"$GODOT" --path . --resolution 540x960 --position 0,0 -s res://tests/render_check.gd -- "${ARGS[@]}" > "$OUT" 2>&1 &
pid=$!
(
	trap 'kill "$sleeper" 2>/dev/null; exit 0' TERM
	sleep "$LIMIT" >/dev/null 2>&1 </dev/null &
	sleeper=$!
	wait "$sleeper"
	kill -9 "$pid" 2>/dev/null
) &
watcher=$!
wait "$pid"
rc=$?
kill -TERM "$watcher" 2>/dev/null
wait "$watcher" 2>/dev/null
grep -E '^(RENDER|MEASURE)' "$OUT"
if ! grep -q '^RENDER shots=' "$OUT"; then
	echo "RENDER blocked: 창을 띄워 그리지 못했습니다 (종료 코드 $rc). 마지막 출력:"
	tail -5 "$OUT"
	rm -f "$OUT"
	exit 2
fi
rm -f "$OUT"
exit $rc
