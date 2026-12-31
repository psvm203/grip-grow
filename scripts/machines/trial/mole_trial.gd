class_name MoleTrial
extends TrialMachine
## 두더지 잡기: 굴에서 튀어나온 두더지를 망치로 톡 친다. 안전모를 쓴 두더지를 치면 점수가 깎인다.

const TIME := 25.0
const GOALS: Array[int] = [14, 21, 27]
const HIDDEN := -0.46
const TOP := FLOOR + 0.05
const HELMETS := 0.2

## 굴마다 {at, node, hat, up(남은 시간), rise(0~1), safe, dizzy}
var holes: Array[Dictionary] = []
var points := 0
var _next := 0.0
var _cursor := Vector2.ZERO
var _hammer: Node3D
var _swing := 0.0


func _set_up() -> void:
	block(Vector3(1.98, 0.04, 1.66), Vector3(0, FLOOR + 0.028, -0.04), Color("a9dea0"))
	for i in 9:
		var at := Vector3((i % 3 - 1) * 0.6, TOP, (i / 3 - 1) * 0.5 - 0.02)
		model("tests/burrow", at, 1.0)
		var mole := model("tests/mole", at + Vector3(0, HIDDEN, 0), 1.0)
		var hat := model("tests/helmet", Vector3.ZERO, 1.0, mole)
		holes.append({"at": at, "node": mole, "hat": hat, "up": 0.0, "rise": 0.0, "safe": false, "dizzy": 0.0})
	_board.position.y = 1.86
	_hammer = Node3D.new()
	add_child(_hammer)
	var head := model("tests/hammer", Vector3(0, 0, 0), 0.95, _hammer)
	head.rotation.y = PI / 2.0


func uses_mouse() -> bool:
	return true


## 마우스가 가리키는 두더지의 머리 높이를 겨눈다.
func aim_from_ray(origin: Vector3, direction: Vector3) -> void:
	var from := to_local(origin)
	var way := global_basis.inverse() * direction
	if way.y < -0.01:
		var at := from + way * ((TOP + 0.2 - from.y) / way.y)
		input_aim = Vector2(at.x, at.z)
		input_aiming = true


func _begin() -> void:
	points = 0
	_next = 0.5
	for hole in holes:
		hole.up = 0.0


func _play(delta: float) -> void:
	if input_aiming:
		_cursor = input_aim
	_cursor = (_cursor + input_move * 1.9 * delta).clamp(Vector2(-0.85, -0.75), Vector2(0.85, 0.7))
	var pace := clock / TIME
	_next -= delta
	if _next <= 0.0:
		_next = lerpf(0.85, 0.4, pace) * randf_range(0.75, 1.2)
		var free := holes.filter(func(hole: Dictionary) -> bool: return hole.up <= 0.0 and hole.rise <= 0.0)
		if not free.is_empty():
			var hole: Dictionary = free.pick_random()
			hole.up = lerpf(1.25, 0.72, pace)
			hole.safe = randf() < HELMETS
			hole.dizzy = 0.0
			sound.emit("slip")
	if input_fire and _swing <= 0.35:
		_swing = 1.0
		_whack()
	for hole in holes:
		hole.up = maxf(0.0, hole.up - delta)
	if clock >= TIME:
		var dolls := GOALS.filter(func(goal: int) -> bool: return points >= goal).size()
		for hole in holes:
			hole.up = 0.0
		finish(dolls)


func _whack() -> void:
	var best := {}
	var near := 0.3
	for hole in holes:
		var far := _cursor.distance_to(Vector2(hole.at.x, hole.at.z))
		if hole.up > 0.0 and hole.rise > 0.25 and far < near:
			near = far
			best = hole
	if best.is_empty():
		sound.emit("bonk")
		return
	best.up = 0.0
	best.dizzy = 1.0
	points = maxi(0, points + (-2 if best.safe else 1))
	sound.emit("deny" if best.safe else "punch")
	impact.emit(best.at + Vector3(0, 0.35, 0), 0.5, Color("ff9fb5") if best.safe else GOOD)
	say("-2" if best.safe else "+1", BAD if best.safe else GOOD)


func _show(delta: float) -> void:
	for hole in holes:
		hole.rise = move_toward(hole.rise, 1.0 if hole.up > 0.0 else 0.0, delta * (7.0 if hole.up > 0.0 else 5.0))
		hole.dizzy = move_toward(hole.dizzy, 0.0, delta * 2.5)
		var mole: MeshInstance3D = hole.node
		var up := ease(hole.rise, 0.5)
		mole.visible = hole.rise > 0.0
		mole.position = hole.at + Vector3(0, lerpf(HIDDEN, -0.02, up), 0)
		mole.scale = Vector3(1.0 + 0.2 * hole.dizzy, 1.0 - 0.35 * hole.dizzy, 1.0 + 0.2 * hole.dizzy)
		mole.rotation.y = sin(time * 6.0 + hole.at.x * 9.0) * 0.12
		(hole.hat as Node3D).visible = hole.safe
	_swing = move_toward(_swing, 0.0, delta * 6.0)
	_hammer.visible = played
	# 망치는 겨눈 곳의 오른쪽 위에 들고 있다가 머리로 내리친다.
	_hammer.position = Vector3(_cursor.x + 0.32, TOP + 0.34 - 0.16 * _swing, _cursor.y + 0.18)
	_hammer.rotation = Vector3(0, 0.45, 0.35 + 1.15 * sin(_swing * PI * 0.5))
	_board.text = "%d점   %d초" % [points, ceili(maxf(0.0, TIME - clock))] if playing else "클릭해서 시작"


func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 2.75, 2.75)).looking_at(Vector3(0, 1.36, 0))
