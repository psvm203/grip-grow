#!/bin/sh
# 기능 검사를 묶음마다 동시에 실행한다. 실패하면 종료 코드 1.
# room, relay, move, duel은 게임을 여러 개 켜서 서로 연결하므로 실제 시간으로 30초쯤 걸린다.
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT_BIN%.exe}_console.exe"
[ -f "$GODOT" ] || GODOT="$GODOT_BIN"
groups="${*:-rules save loop machines games auto shows ending fun lake trials soak room relay move duel}"
logs=$(mktemp -d)
for group in $groups; do
  if [ "$group" = room ] || [ "$group" = relay ] || [ "$group" = move ] || [ "$group" = duel ]; then
    friends="1 2 3 4"
    { [ "$group" = move ] || [ "$group" = duel ]; } && friends="1 2"
    for number in 0 $friends; do
      (timeout "${LIMIT:-100}" "$GODOT" --headless --path . res://dev/together_tests.tscn -- "$group" $number >"$logs/$group$number" 2>&1
        code=$?; [ $number -eq 0 ] && [ $code -ne 0 ] && echo "FAIL $group: 종료 코드 $code" >>"$logs/$group$number") &
    done
    continue
  fi
  (timeout "${LIMIT:-100}" "$GODOT" --headless --fixed-fps 60 --path . res://dev/tests.tscn -- "$group" >"$logs/$group" 2>&1 || echo "FAIL $group: 종료 코드 $?" >>"$logs/$group") &
done
wait
grep -hE "^(PASS|FAIL)|SCRIPT ERROR|ERROR:|WARNING:|   at:" "$logs"/*
! grep -qE "^FAIL|SCRIPT ERROR" "$logs"/*
result=$?
rm -r "$logs"
exit $result
