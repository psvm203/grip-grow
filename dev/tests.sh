#!/bin/sh
# 기능 검사를 묶음마다 동시에 실행한다. 실패하면 종료 코드 1.
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT_BIN%.exe}_console.exe"
[ -f "$GODOT" ] || GODOT="$GODOT_BIN"
groups="${*:-rules save loop machines auto shows ending}"
logs=$(mktemp -d)
for group in $groups; do
  (timeout "${LIMIT:-100}" "$GODOT" --headless --fixed-fps 60 --path . res://dev/tests.tscn -- "$group" >"$logs/$group" 2>&1 || echo "FAIL $group: 종료 코드 $?" >>"$logs/$group") &
done
wait
grep -hE "^(PASS|FAIL)|SCRIPT ERROR|ERROR:|   at:" "$logs"/*
! grep -qE "^FAIL|SCRIPT ERROR" "$logs"/*
result=$?
rm -r "$logs"
exit $result
