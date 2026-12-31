class_name CupsTrial
extends TrialMachine
## 야바위: 컵 세 개를 섞은 뒤 인형이 든 컵을 고른다. 이어서 맞힐수록 더 많이, 더 빨리 섞는다.

const PLACES: Array[float] = [-0.56, 0.0, 0.56]
const DEPTH := 0.15
const SWAPS := 5
const PACE := 0.42

## 컵마다 지금 놓인 자리(0~2)와 인형이 든 컵의 번호.
var spots: Array[int] = [0, 1, 2]
var hidden := 0
var picked := -1
var _state := "wait"
var _age := 0.0
var _left := 0
var _pair: Array[int] = [0, 1]
var _doll := 0
var _cups: Array[MeshInstance3D] = []
var _prize: MeshInstance3D
var _lift: Array[float] = [0.0, 0.0, 0.0]


func _set_up() -> void:
	block(Vector3(1.8, 0.05, 0.9), Vector3(0, FLOOR + 0.03, 0.1), Color("ffd9e2"))
	figure("fox", 0.72, Vector3(0, FLOOR + 0.02, -0.55))
	for i in 3:
		var cup := model("tests/cup", Vector3(PLACES[i], FLOOR + 0.055, DEPTH), 1.12)
		cup.set_instance_shader_parameter("tint", Color("ff9fb5"))
		_cups.append(cup)
	_doll = Game.roll_doll("claw")
	_prize = Toys.doll(_doll, 0.27)
	Toys.no_halo(_prize)
	add_child(_prize)


func _begin() -> void:
	_doll = Data.plain(Game.roll_doll("claw"))
	Toys.set_doll(_prize, _doll)
	Toys.no_halo(_prize)
	hidden = randi() % 3
	picked = -1
	_state = "peek"
	_age = 0.0
	_left = SWAPS + mini(streak, 6) * 2
	say("잘 보세요!", Color("8fc4f7"))


## 한 번 섞는 데 걸리는 시간(초).
func pace() -> float:
	return PACE * pow(0.87, mini(streak, 8))


func click(origin: Vector3, direction: Vector3) -> void:
	input_fire = true
	var from := to_local(origin)
	var way := global_basis.inverse() * direction
	for i in 3:
		var to := _cups[i].position + Vector3(0, 0.18, 0) - from
		if (to - way * to.dot(way)).length() < 0.23:
			_choose(spots[i])


func _choose(spot: int) -> void:
	if playing and _state == "pick":
		picked = spots.find(spot)
		_state = "open"
		_age = 0.0
		sound.emit("claw_up")


func _play(delta: float) -> void:
	_age += delta
	match _state:
		"peek":
			if _age >= 1.35:
				_state = "mix"
				_age = 0.0
				_shuffle()
		"mix":
			if _age >= pace():
				_age -= pace()
				var a := spots[_pair[0]]
				spots[_pair[0]] = spots[_pair[1]]
				spots[_pair[1]] = a
				_left -= 1
				if _left <= 0:
					_state = "pick"
					say("어느 컵일까요?", Color("8fc4f7"))
				else:
					_shuffle()
		"pick":
			for pair: Array in [[WEST, 0], [SOUTH, 1], [EAST, 2]]:
				if tapped(pair[0]):
					_choose(pair[1])
		"open":
			if _age >= 0.9:
				_state = "wait"
				var right := picked == hidden
				if right:
					say("맞혔어요!")
				finish(1 if right else 0, _cups[hidden].position + Vector3(0, 0.2, 0))


func _shuffle() -> void:
	var first := randi() % 3
	_pair = [first, (first + 1 + randi() % 2) % 3]
	sound.emit("rod")


func _show(delta: float) -> void:
	for i in 3:
		var open: bool = _state == "peek" and i == hidden and _age > 0.15 and _age < 1.0 or _state == "open" and (i == picked or i == hidden and _age > 0.4) or not playing and _wait > 0.0 and i == hidden
		_lift[i] = move_toward(_lift[i], 1.0 if open else 0.0, delta * 5.5)
		var at := Vector3(PLACES[spots[i]], FLOOR + 0.055, DEPTH)
		if _state == "mix" and _pair.has(i):
			# 두 컵이 앞뒤로 반원을 그리며 자리를 바꾼다.
			var other := PLACES[spots[_pair[1] if _pair[0] == i else _pair[0]]]
			var t := smoothstep(0.0, 1.0, clampf(_age / pace(), 0.0, 1.0))
			at.x = lerpf(at.x, other, t)
			at.z += sin(t * PI) * (0.2 if _pair[0] == i else -0.2)
		_cups[i].position = at + Vector3(0, smoothstep(0.0, 1.0, _lift[i]) * 0.42, 0)
		_cups[i].rotation.x = -0.35 * _lift[i]
	_prize.position = Vector3(_cups[hidden].position.x, FLOOR + 0.06, _cups[hidden].position.z)
	_prize.visible = _lift[hidden] > 0.02 and (playing or picked != hidden)
	_board.text = "%d번째 도전" % (streak + 1) if playing else "클릭해서 시작"
