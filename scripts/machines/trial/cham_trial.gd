class_name ChamTrial
extends TrialMachine
## 참참참: 세 번째 '참'에 손가락으로 왼쪽이나 오른쪽을 가리킨다. 고양이가 같은 쪽을 보면 이긴다. 세 번 가운데 두 번 이기면 인형을 받는다.
## 고양이는 두 번째 '참'에 돌아볼 쪽으로 살짝 기울 때가 많다.

const BEAT := 0.5
const TRIES := 3
const HONEST := 0.78

var hits := 0
var tries := 0
var _way := 0
var _look := 1
var _hint := 1
var _state := "wait"
var _age := 0.0
var _said := -1
var _turn := 0.0
var _tilt := 0.0
var _friend: MeshInstance3D
var _hand: MeshInstance3D
var _stars: Array[MeshInstance3D] = []


func _set_up() -> void:
	block(Vector3(0.8, 0.12, 0.6), Vector3(0, FLOOR + 0.07, -0.3), Color("ffe0b0"))
	_friend = figure("cat", 0.84, Vector3(0, FLOOR + 0.12, -0.3))
	_hand = model("tests/hand_point", Vector3(0, 1.2, 0.5), 0.85)
	for i in TRIES:
		_stars.append(model("machines/star", Vector3((i - 1) * 0.26, 2.12, -0.78), 0.2))


func _begin() -> void:
	hits = 0
	tries = 0
	_call()


func _call() -> void:
	_state = "call"
	_age = -0.25
	_said = -1
	_way = 0
	_look = [-1, 1].pick_random()
	_hint = _look if randf() < HONEST else -_look


func _play(delta: float) -> void:
	_age += delta
	if _state == "call":
		if held(WEST) != held(EAST):
			_way = -1 if held(WEST) else 1
		var step := mini(2, int(_age / BEAT)) if _age >= 0.0 else -1
		if step == _said:
			return
		_said = step
		say("참!" if step == 2 else "참", Color("ffb35c"))
		sound.emit("beep")
		if step == 2:
			_state = "show"
			_age = 0.0
			if _way == 0:
				_way = [-1, 1].pick_random()
			tries += 1
			if _way == _look:
				hits += 1
	elif _state == "show" and _age >= 0.35 and _said >= 0:
		_said = -1
		var caught := _way == _look
		say("걸렸다!" if caught else "피했어요", GOOD if caught else BAD)
		sound.emit("cheer" if caught else "slip")
		if caught:
			impact.emit(Vector3(0, 1.7, 0), 0.6, GOOD)
	elif _state == "show" and _age >= 1.25:
		if tries < TRIES:
			_call()
		else:
			_state = "wait"
			finish(0 if hits < 2 else hits - 1)


func _show(delta: float) -> void:
	var showing: bool = _state == "show"
	_turn = lerpf(_turn, float(_look) * 1.0 if showing else 0.0, 1.0 - exp(-delta * (22.0 if showing else 9.0)))
	var hinting: bool = _state == "call" and _age > BEAT * 0.9
	_tilt = lerpf(_tilt, -_hint * 0.13 if hinting else 0.0, 1.0 - exp(-delta * 12.0))
	_friend.rotation = Vector3(0, _turn, _tilt)
	var beat := absf(sin(clampf(_age, 0.0, 9.0) / BEAT * PI)) if _state == "call" else 0.0
	_friend.position.y = FLOOR + 0.12 + beat * 0.025
	var aim := float(_way) if showing else 0.0
	_hand.position = Vector3(aim * 0.24, 1.2 + beat * 0.07, 0.5)
	# 손은 오른쪽을 가리키게 만들었다. 왼쪽은 뒤집어 보여 준다.
	_hand.rotation = Vector3(0, 0.0 if aim >= 0.0 else PI, 0) if showing else Vector3(-0.4, PI / 2.0, 0.35)
	for i in TRIES:
		var done := i < hits
		_stars[i].set_instance_shader_parameter("tint", Color.WHITE if done else Color("8d84a8"))
		_stars[i].rotation.y = sin(time * 2.0 + i) * 0.4
	_board.text = "" if playing else "클릭해서 시작"
