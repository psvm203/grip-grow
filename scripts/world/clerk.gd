class_name Clerk
extends Node3D
## 기계를 맡은 인형 점원. 조작판 앞 발판에 서서 두 손으로 레버를 밀고 단추를 누른다.
## 한 판을 마치면 돌아서서 꾸벅꾸벅 졸고, 사람이 기계를 쓰려 하면 발판에서 뛰어내려 자리를 비운다. 기계의 자식으로 쓴다.

## 기계마다 다른 점원의 [인형, 모자 색, 모자를 정수리에서 내려 쓰고 앞으로 당겨 쓰는 길이(인형의 크기를 1로 본 값)].
const LOOKS := {
	"claw": ["rabbit", Color("ff9fbd"), Vector2(0.06, 0.09)], "push": ["pudding", Color("8fe0c0"), Vector2(0.13, 0)],
	"clip": ["penguin", Color("9fd0ff"), Vector2(0.07, 0)], "gun": ["frog", Color("c4b0ff"), Vector2(-0.035, -0.02)],
	"dart": ["windup", Color("ff9f9f"), Vector2(0.07, 0)], "bowl": ["gummy", Color("e3b3f0"), Vector2(0.07, 0)],
	"yut": ["sapsal", Color("ffcf7a"), Vector2(0.08, 0)], "hoop": ["soccer", Color("ffab8a"), Vector2(0.07, 0)],
}
const CAP := 1.16
## 발판의 자리와 높이, 비켜 주러 뛰어내리는 자리.
const SPOT := Vector3(0.2, 0, 1.42)
const STOOL := 0.46
const ASIDE := Vector3(1.5, 0, 1.3)
const SIZE := 0.66
const HAND := 0.055
## 기계를 잡지 않을 때 손의 자리(인형의 크기를 1로 본 값).
const HAND_REST := Vector3(0.4, 0.3, 0.2)
## 응원을 받고 기뻐하는 시간(초).
const JOY := 1.6

var machine: Machine

var _body: Node3D
var _jelly: Jelly
var _bubble: SpeechBubble
var _hands: Array[MeshInstance3D] = []
## 자리에 있는 정도, 기계를 잡은 정도, 조는 정도(0~1).
var _here := 0.0
var _hold := 0.0
var _doze := 0.0
var _joy := 0.0
var _press := 0.0
var _strokes := 0


static func create(owner_machine: Machine) -> Clerk:
	var clerk := Clerk.new()
	clerk.machine = owner_machine
	clerk.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return clerk


func _ready() -> void:
	var look: Array = LOOKS[machine.kind]
	var stool := Toys.make("machines/clerk_stool")
	stool.set_instance_shader_parameter("tint", (look[1] as Color).lightened(0.35))
	stool.position = SPOT
	add_child(stool)
	_body = Node3D.new()
	add_child(_body)
	var doll := Data.PLAIN_DOLLS.find_custom(func(info: Dictionary) -> bool: return info.id == look[0])
	var toy := Toys.doll(doll, SIZE)
	Toys.no_halo(toy)
	_body.add_child(toy)
	_jelly = Jelly.new(toy)
	var cap := Toys.make("machines/clerk_cap", CAP)
	cap.set_instance_shader_parameter("tint", look[1])
	var top: Array = Toys.fit(doll).top
	cap.position = Vector3(top[2], top[0] - look[2].x, top[1] + look[2].y)
	cap.rotation = Vector3(0.07, 0, 0.14)
	toy.add_child(cap)
	# 별은 모자의 색에 물들지 않게 따로 붙인다.
	var badge := Toys.make("machines/star", 0.13)
	badge.position = Vector3(0, 0.1, 0.205)
	badge.rotation.x = -0.38
	cap.add_child(badge)
	for i in 2:
		var hand := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = HAND
		ball.height = HAND * 2.0
		hand.mesh = ball
		hand.material_override = Toys.paint(Color("fffaf6"), 0.8)
		add_child(hand)
		_hands.append(hand)
	_strokes = machine.strokes()
	_place(0.0)


## 자리에 서 있는지. 비켜 준 동안에는 보이지 않는다.
func is_here() -> bool:
	return _here > 0.5


## 점원을 바라보고 있는지 알려 준다.
func is_aimed(from: Vector3, way: Vector3, reach := Shop.POKE_REACH) -> bool:
	return is_here() and Shop.aim_gap(_body, AABB(Vector3(-0.36, 0, -0.36), Vector3(0.72, SIZE + 0.2, 0.72)), from, way) < reach


## 점원을 톡 건드려 응원한다.
func poke() -> void:
	Game.learn("cheer")
	Net.cheer(machine.key)


## 던진 크레딧에 맞았다. 하던 일은 멈추지 않는다.
func hit(line: int) -> void:
	_jelly.kick(3.0)
	if _bubble == null:
		_bubble = SpeechBubble.new()
		add_child(_bubble)
	_bubble.position = _body.position + Vector3(0.1, SIZE + 0.55, 0.1)
	_bubble.say(HitTalk.clerk(machine.kind, line))
	Sfx.play("talk", 0.0, randf_range(1.25, 1.5))


func cheer() -> void:
	_joy = 1.0
	_jelly.kick(2.2)
	Effects.burst(get_parent(), _body.global_position + Vector3(0, SIZE + 0.25, 0), Color.WHITE, 9, "heart", 2.2, 0.16)


func _process(delta: float) -> void:
	var was := is_here()
	_here = move_toward(_here, 1.0 if machine.on_shift else 0.0, delta * 3.2)
	if is_here() != was and is_visible_in_tree():
		Effects.burst(get_parent(), to_global(ASIDE + Vector3(0, 0.4, 0)), Color("fff6fb"), 8, "sparkle", 1.6, 0.2)
	_body.visible = _here > 0.0
	for hand in _hands:
		hand.visible = _body.visible
	if not _body.visible:
		return
	var busy := machine.busy() or machine.input_move != Vector2.ZERO
	_joy = maxf(0.0, _joy - delta / JOY)
	_doze = move_toward(_doze, 0.0 if busy or _joy > 0.0 else 1.0, delta * (0.6 if not busy and _joy <= 0.0 else 5.0))
	_hold = move_toward(_hold, 1.0 if busy and _joy <= 0.0 else 0.0, delta * 4.5)
	_press = move_toward(_press, 0.0, delta * 4.5)
	var strokes := machine.strokes()
	if strokes != _strokes:
		_strokes = strokes
		if strokes > 0:
			_press = 1.0
			_jelly.kick(0.9)
	_jelly.step(delta)
	_place(delta)


## 몸은 기계를 잡으면 기계 쪽으로, 쉬는 동안에는 가게 쪽으로 돌아선다.
func _place(_delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	var asleep := smoothstep(0.55, 1.0, _doze)
	var turned := smoothstep(0.0, 1.0, _hold)
	var stage := SPOT + Vector3(0, STOOL, 0)
	var hop := absf(sin((1.0 - _joy) * TAU)) * 0.24 if _joy > 0.0 else 0.0
	_body.position = ASIDE.lerp(stage, _here) + Vector3(0, sin(_here * PI) * 0.35 + hop + sin(_press * PI) * 0.05, 0)
	_body.scale = Vector3.ONE * maxf(0.001, smoothstep(0.0, 0.55, _here))
	_body.rotation = Vector3(
		asleep * (0.2 + 0.06 * sin(time * 1.9)) + turned * 0.08,
		turned * PI * 0.94 + (1.0 - smoothstep(0.0, 1.0, _joy)) * TAU * float(_joy > 0.0) + sin(time * 1.3) * 0.12 * (1.0 - turned) * (1.0 - asleep),
		machine.input_move.x * 0.14 * turned)
	var grips := machine.grips()
	for i in 2:
		var rest := _body.transform * (Vector3(HAND_REST.x * (i * 2 - 1), HAND_REST.y, HAND_REST.z) * SIZE)
		# 돌아선 몸의 왼손과 오른손이 레버와 단추의 순서와 맞게 바꿔 잡는다.
		if turned > 0.5:
			rest = _body.transform * (Vector3(HAND_REST.x * (1 - i * 2), HAND_REST.y, HAND_REST.z) * SIZE)
		var grip := grips[i] + Vector3(0, 0.03 - 0.045 * _press * i, 0)
		_hands[i].position = rest.lerp(grip, turned * _here)
		_hands[i].scale = _body.scale
