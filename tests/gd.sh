#!/usr/bin/env bash
# godot 헤드리스 실행 래퍼. 클래스 캐시를 최신으로 만든 뒤 인자를 그대로 전달한다.
# 스크립트 컴파일 오류가 나면 SceneTree 가 quit() 없이 살아남아 CI 가 영원히 매달리므로
# 워치독으로 GD_TIMEOUT 초(기본 900) 뒤에 강제 종료한다(종료 코드 137).
# 감시용 sleep 이 파이프(stdout)를 붙잡지 않도록 fd 를 닫고, 끝나면 함께 정리한다.
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-godot}"
LIMIT="${GD_TIMEOUT:-900}"
"$GODOT" --headless --path . --import >/dev/null 2>&1
"$GODOT" --headless --path . "$@" &
pid=$!
(
	trap 'kill "$sleeper" 2>/dev/null; exit 0' TERM
	sleep "$LIMIT" >/dev/null 2>&1 </dev/null &
	sleeper=$!
	wait "$sleeper"
	echo "gd.sh: watchdog killed godot after ${LIMIT}s" >&2
	kill -9 "$pid" 2>/dev/null
) &
watcher=$!
wait "$pid"
rc=$?
kill -TERM "$watcher" 2>/dev/null
wait "$watcher" 2>/dev/null
exit $rc
