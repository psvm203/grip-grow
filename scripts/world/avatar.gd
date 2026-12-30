class_name Avatar
extends Node3D
## 사람 모양의 캐릭터. 신발과 가방은 업그레이드 단계에 맞춰 바뀐다. 내 캐릭터는 그림자만, 함께하는 친구는 온몸을 보여 준다.

const HIP := 0.31
const TURN := 14.0
## 함께하는 사람을 구분하는 색: 모자와 멜빵바지의 색을 색상환에서 돌리는 정도와, 이름표 색.
const HUES: Array[float] = [0.0, 0.17, 0.33, 0.5]
const COLORS: Array[Color] = [Color("ff9fbd"), Color("f2c84b"), Color("8fd46a"), Color("5fcfd8")]

## 신발마다 다른 발소리. 킥보드와 제트부츠는 바퀴와 바람 소리를 Player가 낸다.
const STEPS: Array[String] = ["step", "step_slipper", "step_sneaker", "step_skate"]

## 들고 있는 인형. 맨 앞이 가장 나중에 넣은 인형이다.
var dolls: Array = []
var lift := 0.0
## 기계를 조작하는 중이면 두 팔을 앞으로 뻗는다.
var working := false
## 걸을 때 발소리를 내는지.
var audible := false

var _torso: Node3D
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _shoes: Array[MeshInstance3D] = []
var _bag: MeshInstance3D
var _board: MeshInstance3D
var _load: Array[MeshInstance3D] = []
var _phase := 0.0
var _step_sign := 1.0


static func create(color: int, only_shadow: bool) -> Avatar:
	var avatar := Avatar.new()
	avatar._build()
	avatar.dye(color)
	for node: GeometryInstance3D in avatar.find_children("*", "MeshInstance3D", true, false):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if only_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return avatar


func _build() -> void:
	_torso = Node3D.new()
	add_child(_torso)
	_torso.add_child(_part("player_body", Vector3(0, HIP - 0.05, 0)))
	_torso.add_child(_part("player_head", Vector3(0, HIP + 0.38, 0)))
	for side in [-1.0, 1.0]:
		var arm := _part("player_arm", Vector3(side * 0.25, HIP + 0.36, 0))
		arm.rotation.z = side * 0.28
		_torso.add_child(arm)
		_arms.append(arm)
		var leg := _part("player_leg", Vector3(side * 0.11, HIP, 0))
		add_child(leg)
		_legs.append(leg)
		var shoe := MeshInstance3D.new()
		shoe.material_override = Toys.soft()
		leg.add_child(shoe)
		_shoes.append(shoe)
	_bag = MeshInstance3D.new()
	_bag.material_override = Toys.soft()
	_bag.position = Vector3(0, HIP + 0.22, -0.16)
	_torso.add_child(_bag)
	_board = Toys.make("player/kickboard")
	add_child(_board)
	for i in 3:
		var toy := Toys.doll(0, 0.3)
		_torso.add_child(toy)
		_load.append(toy)


func _ready() -> void:
	Game.upgraded.connect(func(_id: String) -> void: refresh())
	refresh()


func _part(part: String, at: Vector3) -> MeshInstance3D:
	var node := Toys.make("player/" + part)
	node.position = at
	return node


## 옷 색을 바꾼다. 피부와 머리색은 그대로 둔다.
func dye(color: int) -> void:
	for node in find_children("*", "MeshInstance3D", true, false):
		if node is MeshInstance3D and node != _bag and node != _board and not _load.has(node) and not _shoes.has(node):
			paint(node, color)


static func paint(node: MeshInstance3D, color: int) -> void:
	node.set_instance_shader_parameter("hue", HUES[color])
	node.set_instance_shader_parameter("clothes_only", 1.0)


func show_dolls(list: Array) -> void:
	dolls = list
	refresh()


func refresh() -> void:
	var shoes := Game.level("speed")
	for i in 2:
		_shoes[i].mesh = Toys.mesh("player/shoe_%d" % shoes) if shoes > 0 else null
	_board.visible = shoes == 4
	var bag := Game.level("bag")
	_bag.mesh = Toys.mesh("player/bag_%d" % bag) if bag > 0 else null
	# 맨손이면 앞으로 안고, 가방이 있으면 가방 위로 고개를 내민다.
	for i in _load.size():
		var toy := _load[i]
		toy.visible = i < dolls.size() and (bag > 0 or i == 0)
		if not toy.visible:
			continue
		Toys.set_doll(toy, dolls[i])
		if bag == 0:
			toy.position = Vector3(0, HIP + 0.12, 0.3)
			toy.scale = Vector3.ONE * 0.36
		else:
			var top: float = [0.0, 0.14, 0.16, 0.22, 0.32, 0.5][bag]
			var out: float = [0.0, -0.1, -0.1, -0.13, -0.2, -0.24][bag]
			toy.position = _bag.position + Vector3((i - 1) * 0.15 if i > 0 else 0.0, top - 0.08, out - 0.03 * i)
			toy.scale = Vector3.ONE * 0.24


## yaw는 바라보는 방향, moving은 걷는 빠르기(m/s).
func animate(delta: float, yaw: float, moving: float) -> void:
	rotation.y = lerp_angle(rotation.y, yaw + PI, minf(1.0, TURN * delta))
	var level := Game.level("speed")
	var amount := clampf(moving / Data.WALK_SPEED[level], 0.0, 1.0)
	var base := lift
	var riding := level >= 4
	if level == 5:
		base += 0.12 + sin(Time.get_ticks_msec() / 260.0) * 0.03
	elif level == 4:
		base += 0.11
	elif level > 0:
		base += 0.02
	if riding:
		_phase = 0.0
	else:
		_phase += moving * delta * (2.6 if level < 3 else 1.5)
		if amount > 0.3 and signf(sin(_phase)) != _step_sign:
			_step_sign = signf(sin(_phase))
			if audible:
				Sfx.play(STEPS[level])
	var swing := sin(_phase) * 0.75 * amount
	var weight := minf(1.0, delta * 14.0)
	var carrying := Game.level("bag") == 0 and not dolls.is_empty()
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, 0.35 * amount if level == 5 else (0.0 if level == 4 else swing * side), weight)
		var arm := -swing * side
		if working:
			arm = -1.15 + sin(Time.get_ticks_msec() / 170.0 + side) * 0.12
		elif level == 4:
			arm = -1.05
		elif carrying:
			arm = -1.25
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, arm, weight)
	position.y = lerpf(position.y, base + absf(cos(_phase)) * 0.045 * amount * (0.0 if riding else 1.0), weight)
	_torso.rotation.x = lerpf(_torso.rotation.x, 0.28 * amount if level == 5 else 0.08 * amount, weight)
	_torso.scale.y = 1.0 + sin(Time.get_ticks_msec() / 480.0) * 0.012
	_board.position.y = -0.1
