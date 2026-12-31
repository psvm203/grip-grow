class_name WheelTrial
extends TrialMachine
## 룰렛: 돌림판을 돌리고 멈춘다. 화살표가 가리키는 칸에 적힌 수만큼 인형을 받는다.

const PRIZES: Array[int] = [1, 0, 2, 0, 1, 1, 3, 0]
const FAST := 9.0
const AT := Vector3(0, 1.62, -0.35)

var angle := 0.0
var _speed := 0.0
var _state := "wait"
var _brake := 3.0
var _tick := 0
var _wheel: Node3D
var _flap: MeshInstance3D
var _bend := 0.0


func _set_up() -> void:
	block(Vector3(0.22, 0.9, 0.12), Vector3(0, FLOOR + 0.42, -0.5), Color("fffaf6"))
	_wheel = Node3D.new()
	_wheel.position = AT
	add_child(_wheel)
	model("tests/roulette", Vector3.ZERO, 0.9, _wheel)
	for i in PRIZES.size():
		var label := Toys.label("꽝" if PRIZES[i] == 0 else "×%d" % PRIZES[i], 0.17, Color.WHITE, Color("6b5a78"))
		var turn := -i * TAU / 8.0
		label.position = Vector3(-sin(turn), cos(turn), 0) * 0.42 + Vector3(0, 0, 0.06)
		label.rotation.z = turn
		_wheel.add_child(label)
	_flap = model("machines/pin_arrow", AT + Vector3(0, 0.66, 0.14), 0.75)
	figure("unicorn", 0.42, Vector3(-0.76, FLOOR + 0.02, 0.2))
	figure("pudding", 0.36, Vector3(0.76, FLOOR + 0.02, 0.2))
	_board.position = Vector3(0, 1.1, 0.1)


func _begin() -> void:
	_state = "spin"
	_speed = FAST
	say("빙글빙글!", Color("8fc4f7"))


func _play(delta: float) -> void:
	match _state:
		"spin":
			if clock > 0.4 and input_fire or clock > 8.0:
				_state = "brake"
				_brake = randf_range(2.6, 3.6)
				sound.emit("stop")
		"brake":
			_speed = maxf(0.0, _speed - _brake * delta * (0.4 + 0.6 * _speed / FAST))
			if _speed <= 0.12:
				_state = "rest"
				clock = 0.0
				_speed = 0.0
		"rest":
			if clock >= 0.6:
				_state = "wait"
				var prize := PRIZES[slot()]
				if prize:
					say("×%d!" % prize)
				finish(prize, AT + Vector3(0, 0.4, 0.2))
	angle += _speed * delta
	# 칸의 경계를 지날 때마다 화살표가 톡 튕긴다.
	var tick := floori(angle / (TAU / 8.0) + 0.5)
	if tick != _tick:
		_tick = tick
		_bend = 1.0
		sound.emit("tick")


## 화살표가 가리키는 칸.
func slot() -> int:
	return posmod(roundi(angle / (TAU / 8.0)), 8)


func _show(delta: float) -> void:
	_wheel.rotation.z = angle
	_bend = move_toward(_bend, 0.0, delta * 8.0)
	_flap.rotation.z = -0.35 * _bend
	_board.text = "" if playing else "클릭해서 시작"
