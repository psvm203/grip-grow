class_name BatTrial
extends TrialMachine
## 야구: 펭귄이 던지는 공 다섯 개를 때맞추어 친다. 안타는 1점, 홈런은 2점이고 4점부터 인형을 받는다.

const BALLS := 5
const GOAL := 4
## 방망이가 공에 닿기까지 걸리는 시간과, 홈런·안타·파울로 치는 시간의 차이(초).
const SWING := 0.07
const TIMING: Array[float] = [0.032, 0.075, 0.125]
const FROM := Vector3(0, 1.33, -0.6)
const PLATE := Vector3(0.02, 1.2, 0.52)

var thrown := 0
var points := 0
var _state := "wait"
var _age := 0.0
var _travel := 0.7
var _bend := 0.0
## 이번 공에 방망이를 휘두른 때. 아직이면 음수다.
var _swung := -1.0
var _ball: MeshInstance3D
var _velocity := Vector3.ZERO
var _bat: Node3D
var _pitcher: MeshInstance3D
var _lamps: Array[MeshInstance3D] = []
var _swing_age := 9.0


func _set_up() -> void:
	block(Vector3(2.0, 0.02, 1.68), Vector3(0, FLOOR + 0.012, -0.05), Color("a9dea0"))
	block(Vector3(0.5, 0.05, 0.3), Vector3(0, FLOOR + 0.035, -0.62), Color("e2b98c"))
	block(Vector3(0.34, 0.012, 0.22), Vector3(0, FLOOR + 0.03, 0.52), Color("fffaf6"))
	for side in [-1.0, 1.0]:
		block(Vector3(0.018, 0.006, 1.3), Vector3(side * 0.44, FLOOR + 0.026, -0.05), Color("fffaf6")).rotation.y = side * -0.42
	block(Vector3(1.96, 0.24, 0.05), Vector3(0, FLOOR + 0.14, -0.84), Color("5fae7a"))
	_pitcher = figure("penguin", 0.46, Vector3(0, FLOOR + 0.06, -0.62))
	figure("cat", 0.3, Vector3(-0.72, FLOOR + 0.02, -0.5))
	figure("frog", 0.3, Vector3(0.72, FLOOR + 0.02, -0.5))
	_ball = model("tests/baseball", FROM)
	_bat = Node3D.new()
	_bat.position = Vector3(0.42, 1.18, 0.6)
	add_child(_bat)
	model("tests/bat", Vector3.ZERO, 0.62, _bat)
	for i in BALLS:
		var lamp := MeshInstance3D.new()
		lamp.mesh = SphereMesh.new()
		lamp.scale = Vector3.ONE * 0.07
		lamp.position = Vector3((i - (BALLS - 1) / 2.0) * 0.12, 2.06, -0.8)
		add_child(lamp)
		_lamps.append(lamp)
	_paint_lamps([])


func _paint_lamps(results: Array) -> void:
	for i in BALLS:
		_lamps[i].material_override = Toys.paint([Color("cfc4e2"), Color("8fc4f7"), Color("ffcf5c")][results[i]] if i < results.size() else Color("fffaf6"), 0.5, 0.3)


var _results: Array[int] = []


func _begin() -> void:
	thrown = 0
	points = 0
	_results.clear()
	_paint_lamps(_results)
	_next()


func _next() -> void:
	_state = "wind"
	_age = 0.0
	_swung = -1.0
	_travel = [0.46, 0.6, 0.78, 0.98].pick_random()
	_bend = [0.0, 0.0, 0.3, -0.3].pick_random()


func _play(delta: float) -> void:
	_age += delta
	if input_fire and _swung < 0.0 and _state in ["wind", "fly"]:
		_swung = _age if _state == "fly" else -0.5
		_swing_age = 0.0
		sound.emit("throw")
	match _state:
		"wind":
			if _age >= 0.95:
				_state = "fly"
				_age = 0.0
				if _swung == -0.5:
					_swung = -1.0
				thrown += 1
				sound.emit("hop")
		"fly":
			# 방망이가 지나가는 순간 공이 얼마나 가까운지 본다.
			if _swung >= 0.0 and _age >= _swung + SWING:
				var miss := _swung + SWING - _travel
				for i in TIMING.size():
					if absf(miss) <= TIMING[i]:
						_hit(2 - i, miss)
						return
				_swung = 99.0
			if _age >= _travel + 0.22:
				_count(0, "스트라이크")
				sound.emit("bonk")
		"away":
			_velocity.y -= 3.2 * delta
			_ball.position += _velocity * delta
			if _age >= 1.0:
				if thrown < BALLS:
					_next()
				else:
					finish(0 if points < GOAL else 1 if points < 8 else 2)
					_state = "wait"


## power가 2면 홈런, 1이면 안타, 0이면 파울이다. 일찍 치면 왼쪽으로, 늦게 치면 오른쪽으로 간다.
func _hit(power: int, miss: float) -> void:
	_count(power, ["파울", "안타!", "홈런!"][power])
	sound.emit("crack")
	impact.emit(PLATE, 0.3 + 0.35 * power, Color("ffe28a"))
	if power == 2:
		sound.emit("clap")
	_velocity = [Vector3(signf(miss) * 2.2, 1.6, -0.2), Vector3(miss * 10.0, 0.9, -1.7), Vector3(miss * 8.0, 2.4, -1.9)][power]


func _count(gain: int, text: String) -> void:
	points += gain
	_results.append(gain)
	_paint_lamps(_results)
	say(text, GOOD if gain > 0 else BAD)
	_state = "away"
	_age = 0.0
	_velocity = Vector3(0, 0.3, 0.6)


func _show(delta: float) -> void:
	_swing_age += delta
	var part := clampf(_swing_age / 0.2, 0.0, 1.0)
	var back := smoothstep(0.35, 0.7, _swing_age)
	# 뒤로 젖혀 들고 있다가 앞으로 크게 휘두른다.
	var turn := lerpf(lerpf(-0.9, 2.2, ease(part, 0.6)), -0.9, back)
	var down := lerpf(0.5, 1.5, sin(part * PI) if part < 1.0 else 0.0)
	_bat.rotation = Vector3(0, turn, down)
	var ready: bool = playing and _state == "wind"
	_pitcher.rotation = Vector3(-0.35 * smoothstep(0.3, 0.8, _age) if ready else 0.25 * maxf(0.0, 1.0 - _age * 3.0) if _state == "fly" else 0.0, 0, 0)
	_pitcher.position.y = FLOOR + 0.06 + (0.05 * absf(sin(_age * 6.0)) if ready else 0.0)
	_ball.visible = playing and _state in ["fly", "away"]
	if _state == "fly":
		var t := _age / _travel
		_ball.position = FROM.lerp(PLATE, t) + Vector3(_bend * sin(minf(t, 1.0) * PI), 0.12 * sin(minf(t, 1.0) * PI), 0)
	_ball.rotation += Vector3(delta * 14.0, delta * 3.0, 0)
	_board.text = "%d점 / %d점" % [points, GOAL] if playing else "클릭해서 시작"
