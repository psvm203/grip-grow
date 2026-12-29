#!/bin/sh
# 화면 확인용 그림을 찍는다. 예: sh dev/shots.sh out=C:/temp shop=3 level=0.5
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT_BIN%.exe}_console.exe"
[ -f "$GODOT" ] || GODOT="$GODOT_BIN"
timeout "${LIMIT:-55}" "$GODOT" --path . --resolution 1600x900 res://dev/shots.tscn -- "$@" 2>&1 | grep -E "SHOTS|ERROR|WARN|at:" | sort | uniq -c | sort -rn | head -20
