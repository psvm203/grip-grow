class_name RaceTrial
extends TrialMachine
## 레이싱: 꼴찌로 출발해 앞차를 앞지르며 달린다. 부딪히면 느려지고 순위가 떨어진다. 3등 안에 들어오면 인형을 받는다.

const DISTANCE := 34.0
const FASTEST := 1.75
const SLOWEST := 0.7
const HALF := 0.62
const START := -0.86
const MINE := 0.48
const ROAD := FLOOR + 0.035
const RACERS := 8
const TINTS: Array[Color] = [Color("9fd3ff"), Color("ffe28a"), Color("b7e8b0"), Color("c9b3ff"), Color("ffc49a")]

var rank := RACERS
var _x := 0.0
var _speed := 0.0
var _gone := 0.0
var _next := 0.0
var _spin := 0.0
## 다가오는 것: {node, x, z, pace(나보다 느린 정도), kind, passed}
var _things: Array[Dictionary] = []
var _kart: MeshInstance3D
var _driver: MeshInstance3D
var _lines: Array[MeshInstance3D] = []
var _trees: Array[MeshInstance3D] = []
var _bar: MeshInstance3D


func _set_up() -> void:
	block(Vector3(1.98, 0.02, 1.68), Vector3(0, FLOOR + 0.012, -0.05), Color("a9dea0"))
	block(Vector3(HALF * 2.0 + 0.2, 0.02, 1.68), Vector3(0, ROAD - 0.012, -0.05), Color("9d94b8"))
	for i in 12:
		var line := block(Vector3(0.05, 0.008, 0.13), Vector3((-1 if i % 2 else 1) * 0.22, ROAD + 0.002, 0), Color("fffaf6"))
		_lines.append(line)
	for i in 6:
		var tree := model("props/lollipop_tree", Vector3((-1 if i % 2 else 1) * 0.86, FLOOR + 0.02, 0), 0.17)
		_trees.append(tree)
	_kart = model("tests/kart", Vector3(0, ROAD, MINE), 1.0)
	_kart.set_instance_shader_parameter("tint", Color("ff7f8f"))
	_driver = figure("rabbit", 0.26, Vector3(0, 0.1, 0.02), _kart)
	_driver.rotation.y = PI
	block(Vector3(1.5, 0.06, 0.03), Vector3(0, 2.08, -0.8), Color("fffaf6"))
	_bar = block(Vector3(1.46, 0.035, 0.03), Vector3(0, 2.08, -0.785), Color("ff8f5c"))


func _begin() -> void:
	rank = RACERS
	_x = 0.0
	_speed = SLOWEST
	_gone = 0.0
	_next = 0.8
	_spin = 0.0
	for thing in _things:
		(thing.node as Node).queue_free()
	_things.clear()
	say("출발!")
	sound.emit("fire")


func _play(delta: float) -> void:
	_spin = move_toward(_spin, 0.0, delta * 1.6)
	_speed = move_toward(_speed, SLOWEST if _spin > 0.0 else FASTEST, delta * (3.0 if _spin > 0.0 else 0.42))
	_gone += _speed * delta
	_x = clampf(_x + input_move.x * 1.35 * delta * (0.4 if _spin > 0.0 else 1.0), -HALF, HALF)
	_next -= _speed * delta
	if _next <= 0.0 and _gone < DISTANCE - 2.5:
		_next = randf_range(0.62, 1.05)
		_spawn()
	for thing in _things.duplicate():
		thing.z += (_speed - thing.pace) * delta
		if absf(thing.z - MINE) < 0.24 and absf(thing.x - _x) < (0.27 if thing.kind == "kart" else 0.19) and _spin <= 0.0:
			_crash(thing)
		elif thing.kind == "kart" and not thing.passed and thing.z > MINE + 0.26:
			thing.passed = true
			if rank > 1:
				rank -= 1
				sound.emit("hop")
				say("%d등!" % rank)
		if thing.z > 1.0 or thing.z < START - 0.1:
			(thing.node as Node).queue_free()
			_things.erase(thing)
	if _gone >= DISTANCE:
		say("%d등으로 들어왔어요!" % rank)
		sound.emit("clap")
		finish(2 if rank == 1 else 1 if rank <= 3 else 0)


func _spawn() -> void:
	var rival := randf() < 0.62
	var node := model("tests/kart" if rival else "tests/cone", Vector3.ZERO, 0.001)
	if rival:
		node.set_instance_shader_parameter("tint", TINTS.pick_random())
		figure(["bear", "duck", "frog", "pig", "penguin"].pick_random(), 0.26, Vector3(0, 0.1, 0.02), node).rotation.y = PI
	# 때때로 내 앞을 노려 가만히 서 있지 못하게 한다.
	var x := _x if randf() < 0.45 else randf_range(-HALF, HALF)
	_things.append({"node": node, "x": clampf(x, -HALF, HALF), "z": START, "pace": randf_range(0.15, 0.45) if rival else 0.0, "kind": "kart" if rival else "cone", "passed": false})


func _crash(thing: Dictionary) -> void:
	_spin = 1.0
	rank = mini(RACERS, rank + 1)
	thing.passed = true
	thing.x += 0.4 if thing.x > _x else -0.4
	sound.emit("bonk")
	say("쿵!", BAD)
	impact.emit(Vector3(_x, ROAD + 0.15, MINE), 0.9, Color("ffcf9a"))


func _show(_delta: float) -> void:
	for thing in _things:
		var node: Node3D = thing.node
		node.position = Vector3(thing.x, ROAD, thing.z)
		node.scale = Vector3.ONE * maxf(0.001, smoothstep(START, START + 0.25, thing.z))
	for i in _lines.size():
		_lines[i].position.z = START + fposmod(_gone + (i / 2) * 0.28, 1.68)
	for i in _trees.size():
		var z := START + fposmod(_gone + (i / 2) * 0.56 + (i % 2) * 0.28, 1.68)
		_trees[i].position.z = z
		_trees[i].scale = Vector3.ONE * 0.17 * maxf(0.01, smoothstep(START, START + 0.2, z) * (1.0 - smoothstep(0.68, 0.8, z)))
	_kart.position = Vector3(_x, ROAD + absf(sin(time * 24.0)) * 0.006 * float(playing), MINE)
	_kart.rotation.y = -input_move.x * 0.25 * float(playing) + ease(_spin, 0.7) * TAU
	var part := clampf(_gone / DISTANCE, 0.001, 1.0)
	_bar.scale.x = part
	_bar.position.x = -0.73 * (1.0 - part)
	_board.text = "%d등" % rank if playing else "클릭해서 시작"


func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 2.45, 2.85)).looking_at(Vector3(0, 1.45, 0))
