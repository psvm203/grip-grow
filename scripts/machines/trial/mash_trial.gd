class_name MashTrial
extends TrialMachine
## 연타: 클릭할 때마다 펌프를 눌러 풍선에 바람을 넣는다. 바람은 조금씩 새고, 시간 안에 터뜨리면 인형을 받는다.

const TIME := 7.0
const PUFF := 4.2
const LEAK := 8.0
## 이만큼(초) 남기고 터뜨리면 인형을 하나 더 준다.
const EARLY := 2.0
const AT := Vector3(0.22, FLOOR + 0.12, -0.15)

var air := 0.0
var _press := 0.0
var _wobble := 0.0
var _gone := 0.0
var _balloon: MeshInstance3D
var _handle: MeshInstance3D
var _bar: MeshInstance3D
var _friend: MeshInstance3D


func _set_up() -> void:
	model("tests/pump", Vector3(-0.55, FLOOR + 0.02, 0.2), 1.0)
	_handle = model("tests/pump_handle", Vector3(-0.55, FLOOR + 0.42, 0.2), 1.0)
	var hose := block(Vector3(0.62, 0.04, 0.04), Vector3(-0.2, FLOOR + 0.05, 0.03), Color("fffaf6"))
	hose.rotation.y = 0.48
	block(Vector3(0.2, 0.12, 0.2), AT - Vector3(0, 0.05, 0), Color("cfe6ff"))
	_balloon = model("tests/balloon", AT, 0.3)
	_friend = figure("sheep", 0.36, Vector3(-0.55, FLOOR + 0.02, -0.4))
	block(Vector3(0.11, 1.3, 0.05), Vector3(0.93, 1.66, 0.35), Color("fffaf6"))
	_bar = block(Vector3(0.07, 1.24, 0.05), Vector3(0.93, 1.66, 0.36), Color("ff86ac"))


func _begin() -> void:
	air = PUFF
	_gone = 0.0
	say("마구 눌러요!")


func _play(delta: float) -> void:
	if input_fire:
		air += PUFF
		_press = 1.0
		_wobble = 1.0
		sound.emit("plop")
	air = maxf(0.0, air - LEAK * delta)
	if air >= 100.0:
		_gone = 1.4
		air = 0.0
		sound.emit("balloon_pop")
		impact.emit(AT + Vector3(0, 0.6, 0), 1.0, Color("ff9fb5"))
		Effects.confetti(self, to_global(AT + Vector3(0, 0.6, 0)), 40)
		say("펑!")
		finish(2 if clock <= TIME - EARLY else 1, AT + Vector3(0, 0.6, 0))
	elif clock >= TIME:
		finish(0)


func _show(delta: float) -> void:
	_press = move_toward(_press, 0.0, delta * 9.0)
	_wobble = move_toward(_wobble, 0.0, delta * 4.0)
	_gone = move_toward(_gone, 0.0, delta)
	if not playing:
		air = move_toward(air, 0.0, delta * 60.0)
	_handle.position.y = FLOOR + 0.42 - 0.14 * _press
	var size := 0.3 + 0.95 * sqrt(clampf(air / 100.0, 0.0, 1.0))
	var shiver := sin(time * 46.0) * 0.012 * smoothstep(70.0, 100.0, air)
	_balloon.visible = _gone <= 0.0
	_balloon.scale = Vector3(size * (1.0 + 0.05 * _wobble + shiver), size * (1.0 - 0.05 * _wobble), size * (1.0 + 0.05 * _wobble + shiver))
	_friend.position.y = FLOOR + 0.02 + _press * 0.08
	var part := clampf(air / 100.0, 0.001, 1.0)
	_bar.scale.y = part
	_bar.position.y = 1.66 - 0.62 * (1.0 - part)
	_board.text = "%.1f초" % maxf(0.0, TIME - clock) if playing else "클릭해서 시작"
