class_name Avatar
extends Node3D
## 사람 모양의 캐릭터. 꾸미기에서 고른 모습(Looks)을 입고, 신발과 가방은 업그레이드 단계에 맞춰 바뀐다.
## 1인칭으로 볼 때의 내 캐릭터는 그림자만, 3인칭의 내 캐릭터와 함께하는 친구는 온몸을 보여 준다.

const HIP := 0.31
const NECK := HIP + 0.38
const TURN := 14.0
## 함께하는 사람을 구분하는 이름표의 색.
const COLORS: Array[Color] = [Color("ff9fbd"), Color("f2c84b"), Color("8fd46a"), Color("5fcfd8")]
## 왕관과 모자(머리 꼭대기) 사이의 틈.
const CROWN_GAP := 0.07
const CROWN_SIZE := 0.62
## 제트부츠가 불꽃을 뿜는 단계.
const JET := 5
## 불꽃의 길이(m). 빨리 달릴수록 길어진다.
const FLAME := 0.5

## 신발마다 다른 발소리. 킥보드와 제트부츠는 바퀴와 바람 소리를 Player가 낸다.
const STEPS: Array[String] = ["step", "step_slipper", "step_sneaker", "step_skate"]

## 들고 있는 인형. 맨 앞이 가장 나중에 넣은 인형이다.
var dolls: Array = []
var style := {}
## 기계를 조작하는 중이면 두 팔을 앞으로 뻗는다.
var working := false
## 걸을 때 발소리를 내는지.
var audible := false
## 신발과 가방을 보여 줄지. 꾸미기 창에서는 옷을 가리지 않게 벗는다.
var geared := true
## 신발은 벗었어도 가방은 보여 줄지. 꾸미기 창에서 가방을 숨길지 고를 때 쓴다.
var show_bag := false:
	set(value):
		show_bag = value
		refresh()
## 바닥에서 떨어져 있는지. 떠 있는 동안에는 발소리를 내지 않는다.
var airborne := false
## 부딪쳐 날아가며 도는 시간(초).
const TUMBLE := 0.9
var _tumble := 0.0
## 그림자만 보여 줄지.
var only_shadow := false:
	set(value):
		only_shadow = value
		_shade()

var _torso: Node3D
var _head: Node3D
var _outfit: Node3D
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _shoes: Array[MeshInstance3D] = []
var _bag: MeshInstance3D
var _board: MeshInstance3D
var _load: Array[MeshInstance3D] = []
var _bill: Bill
var _credit: MeshInstance3D
var _note := 0
var _crown: MeshInstance3D
var _crowned := false
## 모자까지 더한 머리 꼭대기의 높이.
var _top := 0.0
var _flames: Array[MeshInstance3D] = []
var _sparks: CPUParticles3D
var _glow: OmniLight3D
var _burn := 0.0
var _rising := 0.0
var _phase := 0.0
var _step_sign := 1.0


static func create(looks: Dictionary, shadow := false) -> Avatar:
	var avatar := Avatar.new()
	avatar._build()
	avatar.only_shadow = shadow
	avatar.wear(looks)
	return avatar


func _build() -> void:
	_torso = Node3D.new()
	add_child(_torso)
	_outfit = _joint(_torso, Vector3(0, HIP - 0.05, 0))
	_head = _joint(_torso, Vector3(0, NECK, 0))
	for side in [-1.0, 1.0]:
		var arm := _joint(_torso, Vector3(side * 0.25, HIP + 0.36, 0))
		arm.rotation.z = side * 0.28
		_arms.append(arm)
		var leg := _joint(self, Vector3(side * 0.11, HIP, 0))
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
	_crown = Toys.make("decor/wear_crown", CROWN_SIZE)
	_crown.set_instance_shader_parameter("tint", Color("ffd45c"))
	_crown.visible = false
	add_child(_crown)
	_bill = Bill.create(Data.ATM_NOTES[0][0])
	_bill.pose(Bill.SIZE.y / 2.0, 1.5)
	_bill.position = Vector3(-0.27, 0.62, 0.32)
	_bill.rotation = Vector3(1.2, 0.2, 0)
	_bill.scale = Vector3.ONE * 0.6
	_bill.visible = false
	add_child(_bill)
	_credit = Credit.create(1)
	_credit.position = Vector3(-0.27, 0.6, 0.36)
	_credit.rotation = Vector3(1.1, 0.2, 0)
	_credit.visible = false
	add_child(_credit)
	_build_jets()


func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node


## 두 부츠의 밑창에서 뒤로 뿜는 파란 불꽃과 불티.
func _build_jets() -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.075
	cone.bottom_radius = 0.004
	cone.height = 1.0
	cone.radial_segments = 14
	cone.rings = 8
	cone.cap_top = false
	cone.cap_bottom = false
	var fire := ShaderMaterial.new()
	fire.shader = load("res://shaders/jet.gdshader")
	for i in 2:
		var flame := MeshInstance3D.new()
		flame.mesh = cone
		flame.material_override = fire
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.set_instance_shader_parameter("seed", i * 1.7)
		flame.visible = false
		add_child(flame)
		_flames.append(flame)
	_sparks = CPUParticles3D.new()
	_sparks.mesh = Effects.sprite_mesh(Effects.SPRITES.sparkle, 0.13)
	_sparks.amount = 22
	_sparks.lifetime = 0.55
	_sparks.local_coords = false
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_sparks.emission_box_extents = Vector3(0.16, 0.03, 0.05)
	_sparks.position = Vector3(0, 0.05, -0.25)
	_sparks.direction = Vector3(0, 0.25, -1)
	_sparks.spread = 24.0
	_sparks.initial_velocity_min = 0.5
	_sparks.initial_velocity_max = 1.6
	_sparks.gravity = Vector3.ZERO
	_sparks.color = Color("4aa3ff")
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0))
	_sparks.scale_amount_curve = fade
	_sparks.emitting = false
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sparks)
	_glow = OmniLight3D.new()
	_glow.light_color = Color("3d8bff")
	_glow.omni_range = 1.6
	_glow.light_energy = 0.0
	_glow.position = Vector3(0, 0.25, -0.3)
	_glow.visible = false
	add_child(_glow)


func _ready() -> void:
	Game.upgraded.connect(func(_id: String) -> void: refresh())
	refresh()


## 고른 모습으로 갈아입는다.
func wear(looks: Dictionary) -> void:
	style = looks
	for joint: Node3D in [_outfit, _head] + _arms:
		for child in joint.get_children():
			child.free()
	var clothes := Looks.shape(style, "clothes")
	_outfit.add_child(Looks.model("plain_" + clothes))
	_outfit.add_child(Looks.model("clothes_" + clothes, Looks.color(style, "clothes_color")))
	var skin := Looks.color(style, "skin")
	_head.add_child(Looks.model("skin_head", skin))
	_head.add_child(Looks.model(Looks.shape(style, "face")))
	_head.add_child(Looks.model(Looks.shape(style, "hair"), Looks.color(style, "hair_color")))
	if Looks.shape(style, "hat"):
		_head.add_child(Looks.model(Looks.shape(style, "hat"), Looks.color(style, "hat_color")))
	if Looks.shape(style, "glasses"):
		_head.add_child(Looks.model(Looks.shape(style, "glasses")))
	_top = 0.0
	for part: MeshInstance3D in _head.get_children():
		_top = maxf(_top, NECK + part.mesh.get_aabb().end.y)
	for i in 2:
		var arm := Looks.arm(style)
		_arms[i].add_child(arm)
		for child in _legs[i].get_children():
			if child != _shoes[i]:
				child.free()
		var bare: bool = Looks.OUTFITS[clothes][1] is String and Looks.OUTFITS[clothes][1] == "bare"
		if not bare:
			_legs[i].add_child(Looks.model("trouser", Looks.outfit_color(style, 1)))
		_legs[i].add_child(Looks.model("skin_leg" if bare else "skin_foot", skin))
	refresh()


## 이름표를 띄울 높이. 모자와 왕관에 가려지지 않게 한다.
func label_height() -> float:
	return maxf(1.6, _top + CROWN_GAP + 0.17 + (0.2 if _crowned else 0.0))


## 뽑기왕의 머리 위에 왕관을 띄운다.
func crown(on: bool) -> void:
	_crowned = on
	_crown.visible = on


func show_dolls(list: Array) -> void:
	dolls = list
	refresh()


## 손에 든 지폐 한 장의 금액과 크레딧 동전 하나의 값. 들지 않았으면 0이다.
func show_money(note: int, coin: int) -> void:
	_bill.visible = note > 0
	if note > 0 and note != _note:
		_note = note
		_bill.setup(note)
	_credit.visible = coin > 0
	if coin > 0:
		_credit.material_override = Credit.face(coin)


func bill_place() -> Transform3D:
	return _bill.global_transform


func credit_place() -> Transform3D:
	return _credit.global_transform


func load_place() -> Vector3:
	return _load[0].global_position


## 맨 위에 놓인 인형의 자리(캐릭터 기준).
func load_spot() -> Vector3:
	return _torso.position + _load[0].position


func refresh() -> void:
	var shoes := Game.level("speed") if geared else 0
	for i in 2:
		_shoes[i].mesh = Toys.mesh("player/shoe_%d" % shoes) if shoes > 0 else null
	_board.visible = shoes == 4
	var bag := Game.level("bag") if geared or show_bag else 0
	# 꾸미기에서 가방을 숨기면 가방과 그 위의 인형을 함께 감춘다.
	var hidden := bag > 0 and Looks.hides_bag(style)
	_bag.mesh = Toys.mesh("player/bag_%d" % bag) if bag > 0 and not hidden else null
	# 맨손이면 앞으로 안고, 가방이 있으면 가방 위로 고개를 내민다.
	for i in _load.size():
		var toy := _load[i]
		toy.visible = i < dolls.size() and (bag > 0 or i == 0) and not hidden
		if i < dolls.size():
			Toys.set_doll(toy, dolls[i])
		if bag == 0:
			toy.position = Vector3(0, HIP + 0.12, 0.3)
			toy.scale = Vector3.ONE * 0.36
		else:
			var top: float = [0.0, 0.14, 0.16, 0.22, 0.32, 0.5][bag]
			var out: float = [0.0, -0.1, -0.1, -0.13, -0.2, -0.24][bag]
			toy.position = _bag.position + Vector3((i - 1) * 0.15 if i > 0 else 0.0, top - 0.08, out - 0.03 * i)
			toy.scale = Vector3.ONE * 0.24
	_shade()


## 그림자만 보일 때는 후광과 반짝이도 숨긴다. 1인칭에서 내려다보면 불꽃을 뿜는 제트부츠는 보인다.
func _shade() -> void:
	if _torso == null:
		return
	for node: GeometryInstance3D in find_children("*", "MeshInstance3D", true, false):
		if not _flames.has(node):
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if only_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for shoe in _shoes:
		if Game.level("speed") == JET:
			shoe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for toy in _load:
		for extra: Node3D in toy.get_children():
			extra.visible = not only_shadow
			if extra is MeshInstance3D:
				extra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 부딪쳐 날아가는 동안 몸이 뒤로 빙글 돈다.
func tumble() -> void:
	_tumble = TUMBLE


## yaw는 바라보는 방향, moving은 걷는 빠르기(m/s), thrust는 제트부츠로 떠오르는 힘(0~1)이다.
func animate(delta: float, yaw: float, moving: float, thrust := 0.0) -> void:
	rotation.y = lerp_angle(rotation.y, yaw + PI, minf(1.0, TURN * delta))
	var time := Time.get_ticks_msec() / 1000.0
	var level := Game.level("speed")
	var amount := clampf(moving / Data.WALK_SPEED[level], 0.0, 1.0)
	var base := 0.0
	var riding := level >= 4
	if level == JET:
		base = 0.12 + sin(time * 3.8) * 0.03
	elif level == 4:
		base = 0.11
	elif level > 0:
		base = 0.02
	if riding:
		_phase = 0.0
	else:
		_phase += moving * delta * (2.6 if level < 3 else 1.5)
		if amount > 0.3 and not airborne and signf(sin(_phase)) != _step_sign:
			_step_sign = signf(sin(_phase))
			if audible:
				Sfx.play(STEPS[level])
	var swing := sin(_phase) * 0.75 * amount
	var weight := minf(1.0, delta * 14.0)
	var carrying := Game.level("bag") == 0 and not dolls.is_empty()
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, 0.35 * amount if level == JET else (0.0 if level == 4 else swing * side), weight)
		var arm := -swing * side
		if working:
			arm = -1.15 + sin(time * 5.9 + side) * 0.12
		elif level == 4:
			arm = -1.05
		elif carrying:
			arm = -1.25
		elif i == 0 and (_bill.visible or _credit.visible):
			# 돈을 든 오른손은 앞으로 내민다.
			arm = -0.95
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, arm, weight)
	position.y = lerpf(position.y, base + absf(cos(_phase)) * 0.045 * amount * (0.0 if riding else 1.0), weight)
	_torso.rotation.x = lerpf(_torso.rotation.x, 0.28 * amount if level == JET else 0.08 * amount, weight)
	_torso.scale.y = 1.0 + sin(time * 2.1) * 0.012
	_board.position.y = -0.1
	_crown.rotation.y += delta * 1.2
	# 앞으로 숙이면 왕관도 머리 위에 떠 있게 함께 옮긴다.
	_crown.position = Vector3(0, _top * _torso.scale.y * cos(_torso.rotation.x) + CROWN_GAP + sin(time * 2.5) * 0.015, _top * sin(_torso.rotation.x))
	_fire(delta, maxf(amount, thrust) if level == JET else 0.0)
	_rising = lerpf(_rising, thrust, 1.0 - exp(-delta * 8.0))
	_roll(delta)


## 두 바퀴를 돌고 똑바로 선다. 몸의 가운데를 축으로 돈다.
func _roll(delta: float) -> void:
	if _tumble <= 0.0:
		return
	_tumble = maxf(0.0, _tumble - delta)
	var turn := -TAU * 2.0 * (1.0 - pow(_tumble / TUMBLE, 1.6)) if _tumble > 0.0 else 0.0
	rotation.x = turn
	# 가운데(높이 0.6)가 제자리에 있게 발밑의 원점을 옮긴다.
	var middle := Vector3(0, 0.6, 0)
	var offset := middle - Basis.from_euler(Vector3(turn, rotation.y, 0)) * middle
	position = Vector3(offset.x, offset.y, offset.z) if _tumble > 0.0 else Vector3.ZERO


## 달리는 동안 제트부츠에서 파란 불꽃을 뿜는다.
func _fire(delta: float, amount: float) -> void:
	_burn = lerpf(_burn, amount, 1.0 - exp(-delta * 10.0))
	var on := _burn > 0.04
	_glow.visible = on
	_glow.light_energy = 0.4 * _burn
	if _sparks.emitting != (amount > 0.35):
		_sparks.emitting = amount > 0.35
	for i in 2:
		_flames[i].visible = on
		if not on:
			continue
		var long := FLAME * (0.35 + 0.65 * _burn)
		# 밑창에서 뒤쪽 아래로 뿜는다.
		var way := Vector3(0, -0.34 - 1.6 * _rising, -1.0 + 0.75 * _rising).normalized()
		var from := _legs[i].transform * Vector3(0, -0.27, -0.03)
		var turn := Basis(Quaternion(Vector3.DOWN, way))
		_flames[i].transform = Transform3D(turn.scaled_local(Vector3(1.0, long, 1.0)), from + way * long * 0.5)
		_flames[i].set_instance_shader_parameter("power", minf(1.0, _burn * 1.6))
