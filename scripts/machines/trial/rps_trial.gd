class_name RpsTrial
extends TrialMachine
## 가위바위보: 보를 외치는 순간의 손으로 겨룬다. 비기면 다시 하고, 이기면 불빛이 멈춘 칸의 수만큼 인형을 받는다.

const HANDS: Array[String] = ["hand_scissors", "hand_rock", "hand_paper"]
const NAMES: Array[String] = ["가위", "바위", "보!"]
const BEAT := 0.55
const PRIZES: Array[int] = [1, 2, 1, 3, 1, 2, 1, 5]

var mine := -1
var theirs := 1
var _state := "wait"
var _age := 0.0
var _said := -1
var _picks: Array[MeshInstance3D] = []
var _their_hands: Array[MeshInstance3D] = []
var _friend: MeshInstance3D
var _lamps: Array[Label3D] = []
var _lit := 0.0
var _goal := 0
var _mood := 0.0


func _set_up() -> void:
	_friend = figure("shiba", 0.62, Vector3(-0.3, FLOOR + 0.02, -0.4))
	for i in 3:
		block(Vector3(0.44, 0.05, 0.36), Vector3((i - 1) * 0.55, FLOOR + 0.03, 0.42), [Color("ffc4d2"), Color("ffe9a8"), Color("c4e4ff")][i])
		var pick := model("tests/" + HANDS[i], Vector3((i - 1) * 0.55, FLOOR + 0.36, 0.42), 0.72)
		_picks.append(pick)
		var letter := Toys.label(["A", "S", "D"][i], 0.1, Color.WHITE, Color("6b5a78"))
		letter.position = Vector3((i - 1) * 0.55 - 0.16, FLOOR + 0.12, 0.62)
		add_child(letter)
		_their_hands.append(model("tests/" + HANDS[i], Vector3(0.42, 1.62, -0.42), 1.25))
	for i in PRIZES.size():
		var label := Toys.label(str(PRIZES[i]), 0.15, Color.WHITE, Color("6b5a78"))
		label.position = Vector3((i - 3.5) * 0.22, 2.08, -0.8)
		add_child(label)
		_lamps.append(label)


func _begin() -> void:
	_call()


func _call() -> void:
	_state = "call"
	_age = 0.0
	_said = -1
	mine = -1


func click(origin: Vector3, direction: Vector3) -> void:
	input_fire = true
	var from := to_local(origin)
	var way := global_basis.inverse() * direction
	for i in 3:
		var to := _picks[i].position - from
		if playing and (to - way * to.dot(way)).length() < 0.24:
			_choose(i)


func _choose(hand: int) -> void:
	if _state == "call":
		mine = hand
		sound.emit("click")


func _play(delta: float) -> void:
	_age += delta
	match _state:
		"call":
			for pair: Array in [[WEST, 0], [SOUTH, 1], [EAST, 2]]:
				if tapped(pair[0]):
					_choose(pair[1])
			var step := mini(2, int(_age / BEAT))
			if step != _said:
				_said = step
				say(NAMES[step], Color("8fc4f7"))
				sound.emit("beep")
				if step == 2:
					_reveal()
		"show":
			if _age < 0.95:
				return
			var result := (mine - theirs + 3) % 3
			if result == 0:
				say("비겼어요, 한 번 더!", Color("8fc4f7"))
				_call()
			elif result == 1:
				_state = "spin"
				_age = 0.0
				_lit = 0.0
				_goal = 16 + randi() % PRIZES.size()
				if PRIZES[_goal % 8] == 5 and randf() < 0.5:
					_goal += 1
			else:
				_state = "wait"
				finish(0)
		"spin":
			var before := int(_lit)
			_lit = _goal * (1.0 - pow(1.0 - minf(1.0, _age / 2.4), 2.2))
			if int(_lit) != before:
				sound.emit("tick")
			if _age >= 2.7:
				_state = "wait"
				_lit = _goal
				finish(PRIZES[_goal % 8], Vector3(0, 2.0, -0.6))


func _reveal() -> void:
	_state = "show"
	_age = 0.0
	theirs = randi() % 3
	if mine < 0:
		mine = randi() % 3
	var result := (mine - theirs + 3) % 3
	_mood = [0.0, -1.0, 1.0][result]
	if result:
		sound.emit("cheer" if result == 1 else "bonk")
		say("이겼어요!" if result == 1 else "졌어요", GOOD if result == 1 else BAD)


func _show(_delta: float) -> void:
	var calling: bool = playing and _state == "call"
	for i in 3:
		var chosen: bool = playing and mine == i
		_picks[i].position.y = FLOOR + 0.36 + (0.1 if chosen else 0.0) + sin(time * 3.0 + i) * 0.012
		_picks[i].set_instance_shader_parameter("glow", 0.35 if chosen else 0.0)
		_their_hands[i].visible = (int(time * 11.0) % 3 if calling else theirs) == i
		_their_hands[i].position.y = 1.62 + (absf(sin(_age / BEAT * PI)) * 0.1 if calling else 0.0)
	_friend.position.y = FLOOR + 0.02 + (absf(sin(time * 9.0)) * 0.08 if playing and _state == "show" and _mood > 0.0 else 0.0)
	_friend.rotation = Vector3(0.25 if playing and _state in ["show", "spin"] and _mood < 0.0 else 0.0, 0.25, 0)
	for i in _lamps.size():
		var on := _state == "spin" and int(_lit) % 8 == i or not playing and _wait > 0.0 and _goal % 8 == i and _attempt_wins > 0
		_lamps[i].modulate = Color("ffd45c") if on else Color("e6def2")
		_lamps[i].scale = Vector3.ONE * (1.45 if on else 1.0)
	_board.text = "" if playing else "클릭해서 시작"
