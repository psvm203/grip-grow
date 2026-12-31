#!/bin/sh
# Windows용 exe를 내보내고 실제로 켜 본 뒤, 문제가 없을 때만 build/GripAndGrow.exe를 바꾼다. 그 게임이 켜져 있으면 버전을 붙인 이름으로 둔다.
# 켜 볼 때는 빈 임시 폴더를 저장 위치로 쓰므로 실제 저장 파일은 건드리지 않는다. 창이 잠시 뜬다.
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT_BIN%.exe}_console.exe"
[ -f "$GODOT" ] || GODOT="$GODOT_BIN"
work=$(mktemp -d)
new="$work/GripAndGrow.exe"
timeout 200 "$GODOT" --headless --path . --export-release Windows "$(cygpath -m "$new")" >"$work/export.log" 2>&1
if [ ! -f "$new" ]; then
  cat "$work/export.log"
  exit 1
fi
APPDATA="$(cygpath -w "$work")" timeout 40 "$new" --quit-after 400 >"$work/run.log" 2>&1
code=$?
if [ $code -ne 0 ] || grep -E "^(SCRIPT )?ERROR" "$work/run.log" | grep -v "still in use at exit"; then
  echo "FAIL 내보낸 게임이 제대로 켜지지 않는다(종료 코드 $code): $work"
  exit 1
fi
mkdir -p build
to=build/GripAndGrow.exe
if ! mv "$new" "$to" 2>/dev/null; then
  # 게임이 켜져 있으면 덮어쓸 수 없으므로 버전을 붙인 이름으로 둔다.
  to="build/GripAndGrow-$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot).exe"
  mv "$new" "$to" || exit 1
fi
rm -r "$work"
echo "PASS $to"
