class_name TetrisTrial
extends TrialMachine
## 테트리스: 떨어지는 블록을 돌리고 옮겨 가로줄을 채운다. 정해진 시간 동안 지운 줄 수만큼 인형을 받는다. 끝까지 쌓이면 그 자리에서 끝난다.

const TIME := 75.0
const GOALS: Array[int] = [4, 8, 13]
const COLUMNS := 10
const ROWS := 16
const CELL := 0.079
## 왼쪽 맨 아래 칸의 가운데.
const ORIGIN := Vector3(-CELL * (COLUMNS - 1) / 2.0, FLOOR + 0.075, -0.34)
## 한 칸 내려오는 데 걸리는 시간(초): 처음과 끝.
const FALL := Vector2(0.6, 0.24)
const SOFT := 0.045
## 바닥에 닿은 블록이 굳을 때까지의 시간과, 옆으로 계속 누를 때 처음과 그다음 간격(초).
const LOCK := 0.4
const REPEAT := Vector2(0.17, 0.045)
const VANISH := 0.26
## 블록마다 네 칸의 자리와, 돌 때의 중심.
const SHAPES: Array[Array] = [
	[Vector2(-1, 0), Vector2(0, 0), Vector2(1, 0), Vector2(2, 0)], [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)],
	[Vector2(-1, 0), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)], [Vector2(-1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)],
	[Vector2(-1, 1), Vector2(0, 1), Vector2(0, 0), Vector2(1, 0)], [Vector2(-1, 1), Vector2(-1, 0), Vector2(0, 0), Vector2(1, 0)],
	[Vector2(-1, 0), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)],
]
const PIVOTS: Array[Vector2] = [Vector2(0.5, 0.5), Vector2(0.5, 0.5), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
const PAINTS: Array[Color] = [Color("7fd4f5"), Color("ffd95e"), Color("c39af2"), Color("8bdc8f"), Color("ff8592"), Color("7da7f7"), Color("ffb066")]
## 돌릴 자리가 막혔으면 차례로 비켜 본다.
const KICKS: Array[Vector2] = [Vector2.ZERO, Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 1), Vector2(1, 1), Vector2(-2, 0), Vector2(2, 0)]

## 쌓인 칸의 색 번호. 비어 있으면 -1.
var grid: PackedInt32Array = []
var lines := 0
var piece := -1
var cells: Array = []
var at := Vector2.ZERO
var next: Array[int] = []
var _down := 0.0
var _lock := 0.0
var _slide := 0.0
var _slide_way := 0
## 사라지는 중인 줄과 남은 시간.
var _full: Array[int] = []
var _vanish := 0.0
var _nodes: Array[MeshInstance3D] = []
var _live: Array[MeshInstance3D] = []
var _shade: Array[MeshInstance3D] = []
var _preview: Array[MeshInstance3D] = []
var _fan: MeshInstance3D
var _joy := 0.0
var _count: Label3D
var _clock: Label3D


func _set_up() -> void:
	var wide := CELL * COLUMNS
	var tall := CELL * ROWS
	var middle := Vector3(0, ORIGIN.y - CELL / 2.0 + tall / 2.0, ORIGIN.z)
	block(Vector3(wide + 0.02, tall + 0.02, 0.03), middle + Vector3(0, 0, -0.06), Color("6f6490"))
	for i in COLUMNS - 1:
		block(Vector3(0.004, tall, 0.004), Vector3(ORIGIN.x + (i + 0.5) * CELL, middle.y, ORIGIN.z - 0.044), Color("857aa8"))
	for side in [-1.0, 1.0]:
		block(Vector3(0.05, tall + 0.09, 0.14), middle + Vector3(side * (wide / 2.0 + 0.027), 0, 0), Color("fffaf6"))
	block(Vector3(wide + 0.1, 0.05, 0.14), Vector3(0, ORIGIN.y - CELL / 2.0 - 0.027, ORIGIN.z), Color("fffaf6"))
	block(Vector3(0.36, 0.3, 0.05), Vector3(0.69, 1.98, ORIGIN.z), Color("6f6490"))
	var title := Toys.label("다음", 0.075, Color.WHITE, Color("6b5a78"))
	title.position = Vector3(0.69, 2.17, ORIGIN.z + 0.06)
	add_child(title)
	_count = Toys.label("", 0.1, Color("ffe28a"), Color("6b5a78"))
	_count.position = Vector3(-0.69, 1.96, ORIGIN.z + 0.06)
	add_child(_count)
	_clock = Toys.label("", 0.13, Color.WHITE, Color("6b5a78"))
	_clock.position = Vector3(-0.69, 2.2, ORIGIN.z + 0.06)
	add_child(_clock)
	# 시작하라는 글은 판 한가운데에 띄운다.
	_board.position = middle + Vector3(0, 0, 0.12)
	_board.pixel_size *= 0.8
	grid.resize(COLUMNS * ROWS)
	for i in COLUMNS * ROWS:
		_nodes.append(_cell(Vector3(ORIGIN.x + (i % COLUMNS) * CELL, ORIGIN.y + (i / COLUMNS) * CELL, ORIGIN.z)))
	for i in 4:
		_live.append(_cell(Vector3.ZERO))
		_shade.append(_cell(Vector3.ZERO))
		_preview.append(_cell(Vector3.ZERO))
		_shade[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fan = figure("rabbit", 0.44, Vector3(-0.72, FLOOR + 0.02, -0.12))
	_fan.rotation.y = 0.5
	figure("bear", 0.44, Vector3(0.72, FLOOR + 0.02, -0.12)).rotation.y = -0.5
	_clear()


func _cell(place: Vector3) -> MeshInstance3D:
	var node := model("tests/tetris_cell", place, CELL)
	node.visible = false
	return node


func _clear() -> void:
	grid.fill(-1)
	lines = 0
	piece = -1
	_full.clear()
	_vanish = 0.0


func _begin() -> void:
	_clear()
	next.clear()
	_spawn()
	sound.emit("cheer")


func _spawn() -> void:
	# 일곱 가지를 한 묶음으로 섞어, 같은 블록만 나오지 않게 한다.
	while next.size() < 2:
		var pack: Array[int] = [0, 1, 2, 3, 4, 5, 6]
		pack.shuffle()
		next.append_array(pack)
	piece = next.pop_front()
	cells = SHAPES[piece].duplicate()
	at = Vector2(4, ROWS - 2)
	_down = 0.0
	_lock = 0.0
	if not _fits(cells, at):
		_end("가득 찼어요!")


func _end(text: String) -> void:
	piece = -1
	var dolls := GOALS.filter(func(goal: int) -> bool: return lines >= goal).size()
	if dolls > 0:
		say("%d줄 성공!" % lines)
		sound.emit("clap")
	else:
		say(text, BAD)
	finish(dolls)


func _fits(shape: Array, place: Vector2) -> bool:
	for cell: Vector2 in shape:
		var spot := cell + place
		if spot.x < 0 or spot.x >= COLUMNS or spot.y < 0 or spot.y < ROWS and grid[int(spot.y) * COLUMNS + int(spot.x)] >= 0:
			return false
	return true


func _turn() -> void:
	var pivot := PIVOTS[piece]
	var turned := cells.map(func(cell: Vector2) -> Vector2:
		var off := cell - pivot
		return (pivot + Vector2(off.y, -off.x)).round())
	for kick in KICKS:
		if _fits(turned, at + kick):
			cells = turned
			at += kick
			_lock = 0.0
			sound.emit("tick")
			return


func _shift(way: int) -> void:
	if _fits(cells, at + Vector2(way, 0)):
		at.x += way
		_lock = 0.0
		sound.emit("slip")


func _play(delta: float) -> void:
	if _vanish > 0.0:
		_vanish -= delta
		if _vanish <= 0.0:
			_drop_rows()
			_spawn()
		return
	if clock >= TIME:
		_end("시간 끝!")
		return
	if tapped(NORTH):
		_turn()
	var way := int(held(EAST)) - int(held(WEST))
	if way != _slide_way:
		_slide_way = way
		_slide = REPEAT.x
		if way != 0:
			_shift(way)
	elif way != 0:
		_slide -= delta
		if _slide <= 0.0:
			_slide = REPEAT.y
			_shift(way)
	if input_fire:
		while _fits(cells, at + Vector2(0, -1)):
			at.y -= 1
		sound.emit("bonk")
		_set_down()
		return
	_down += delta
	var pace := SOFT if held(SOUTH) else lerpf(FALL.x, FALL.y, clock / TIME)
	while _down >= pace:
		_down -= pace
		if not _fits(cells, at + Vector2(0, -1)):
			break
		at.y -= 1
		_lock = 0.0
	if not _fits(cells, at + Vector2(0, -1)):
		_lock += delta * (3.0 if held(SOUTH) else 1.0)
		if _lock >= LOCK:
			sound.emit("hop")
			_set_down()


## 블록을 굳히고, 채워진 줄을 없앤다.
func _set_down() -> void:
	for cell: Vector2 in cells:
		var spot := cell + at
		if spot.y >= ROWS:
			_end("가득 찼어요!")
			return
		grid[int(spot.y) * COLUMNS + int(spot.x)] = piece
	piece = -1
	_full.clear()
	for row in ROWS:
		if not grid.slice(row * COLUMNS, (row + 1) * COLUMNS).has(-1):
			_full.append(row)
	if _full.is_empty():
		_spawn()
		return
	lines += _full.size()
	_vanish = VANISH
	_joy = 1.0
	sound.emit("lines")
	if _full.size() == 4:
		say("테트리스!")
		sound.emit("clap")
	var middle: float = _full.reduce(func(sum: float, row: int) -> float: return sum + row, 0.0) / _full.size()
	impact.emit(Vector3(0, ORIGIN.y + middle * CELL, ORIGIN.z + 0.1), 0.25 + 0.25 * _full.size(), Color("fff3b0"))


func _drop_rows() -> void:
	for i in range(_full.size() - 1, -1, -1):
		for k in COLUMNS:
			grid.remove_at(_full[i] * COLUMNS)
		for k in COLUMNS:
			grid.append(-1)
	_full.clear()


func _spot(cell: Vector2) -> Vector3:
	return Vector3(ORIGIN.x + cell.x * CELL, ORIGIN.y + cell.y * CELL, ORIGIN.z)


func _show(delta: float) -> void:
	for i in _nodes.size():
		var node := _nodes[i]
		node.visible = grid[i] >= 0
		if not node.visible:
			continue
		node.set_instance_shader_parameter("tint", PAINTS[grid[i]])
		var gone := _full.has(i / COLUMNS)
		node.set_instance_shader_parameter("glow", 1.0 - _vanish / VANISH if gone else 0.0)
		node.scale = Vector3.ONE * CELL * (ease(_vanish / VANISH, 0.4) if gone else 1.0)
	var ground := at
	if piece >= 0:
		while _fits(cells, ground + Vector2(0, -1)):
			ground.y -= 1
	for i in 4:
		_live[i].visible = piece >= 0
		_shade[i].visible = piece >= 0 and ground != at
		_preview[i].visible = playing and not next.is_empty()
		if piece >= 0:
			_live[i].position = _spot(cells[i] + at)
			_live[i].set_instance_shader_parameter("tint", PAINTS[piece])
			_shade[i].position = _spot(cells[i] + ground) - Vector3(0, 0, 0.03)
			_shade[i].scale = Vector3(CELL, CELL, CELL * 0.2) * 0.86
			_shade[i].set_instance_shader_parameter("tint", PAINTS[piece].lerp(Color("6f6490"), 0.62))
		if _preview[i].visible:
			var shape: Array = SHAPES[next[0]]
			_preview[i].position = Vector3(0.69, 1.98, ORIGIN.z + 0.05) + Vector3(shape[i].x - PIVOTS[next[0]].x, shape[i].y - 0.5, 0) * CELL * 0.8
			_preview[i].scale = Vector3.ONE * CELL * 0.8
			_preview[i].set_instance_shader_parameter("tint", PAINTS[next[0]])
	_joy = maxf(0.0, _joy - delta)
	_fan.position.y = FLOOR + 0.02 + absf(sin(time * 9.0)) * 0.1 * _joy
	var goal := GOALS.filter(func(count: int) -> bool: return count > lines)
	_count.text = "%d줄\n(다음 %d줄)" % [lines, goal[0]] if not goal.is_empty() else "%d줄" % lines
	_clock.text = "%d초" % ceili(maxf(0.0, TIME - clock)) if playing else ""
	_board.text = "" if playing else "클릭해서 시작"


func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 1.75, 2.6)).looking_at(Vector3(0, 1.62, 0))
