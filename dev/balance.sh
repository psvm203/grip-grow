#!/bin/sh
# 네 기계를 동시에 측정한다. 예: sh dev/balance.sh level=0 dolls=0
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT_BIN%.exe}_console.exe"
[ -f "$GODOT" ] || GODOT="$GODOT_BIN"
limit=${LIMIT:-50}
for kind in claw push clip gun; do
  timeout "$limit" "$GODOT" --headless --fixed-fps 60 --path . res://dev/balance.tscn -- kind=$kind count=32 seconds=240 "$@" 2>&1 | grep -E "RESULT|ERROR" &
done
wait
