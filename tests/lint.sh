#!/usr/bin/env bash
# 모든 .gd 파일을 --check-only 로 파싱 검사한다. 출력: LINT files=N errors=M
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-godot}"
"$GODOT" --headless --path . --import >/dev/null 2>&1
files=0
errors=0
while IFS= read -r f; do
	files=$((files + 1))
	out=$("$GODOT" --headless --path . --check-only -s "res://$f" 2>&1)
	rc=$?
	if [ $rc -ne 0 ] || echo "$out" | grep -qE 'SCRIPT ERROR|Parse Error|ERROR:'; then
		errors=$((errors + 1))
		echo "LINT-ERROR $f"
		echo "$out" | head -5
	fi
done < <(find core ai game meta services tests -name '*.gd' 2>/dev/null | sort)
echo "LINT files=$files errors=$errors"
[ "$errors" -eq 0 ]
