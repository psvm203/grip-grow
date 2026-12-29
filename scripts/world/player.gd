class_name Player
extends CharacterBody3D
## 주인공. 신발과 가방은 업그레이드 단계에 맞춰 바뀐다.

const HIP := 0.31
const TURN := 14.0

var frozen := false
var lift := 0.0

var _model: Node3D
var _torso: Node3D
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _shoes: Array[MeshInstance3D] = []
var _bag: MeshInstance3D
var _board: MeshInstance3D
var _load: Array[MeshInstance3D] = []
var _flames: Array[GPUParticles3D] = []
var _phase := 0.0
var _step_sign := 1.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.33
	capsule.height = 1.3
	shape.shape = capsule
	shape.position.y = 0.65
	add_child(shape)
	_model = Node3D.new()
	add_child(_model)
	_torso = Node3D.new()
	_model.add_child(_torso)
	_torso.add_child(_part("player_body", Vector3(0, HIP - 0.05, 0)))
	_torso.add_child(_part("player_head", Vector3(0, HIP + 0.38, 0)))
	for side in [-1.0, 1.0]:
		var arm := _part("player_arm", Vector3(side * 0.25, HIP + 0.36, 0))
		arm.rotation.z = side * 0.28
		_torso.add_child(arm)
		_arms.append(arm)
		var leg := _part("player_leg", Vector3(side * 0.11, HIP, 0))
		_model.add_child(leg)
		_legs.append(leg)
		var shoe := MeshInstance3D.new()
		shoe.material_override = Toys.soft()
		leg.add_child(shoe)
		_shoes.append(shoe)
		_flames.append(_make_flame(leg))
	_bag = MeshInstance3D.new()
	_bag.material_override = Toys.soft()
	_bag.position = Vector3(0, HIP + 0.22, -0.16)
	_torso.add_child(_bag)
	_board = Toys.make("player/kickboard")
	_model.add_child(_board)
	for i in 3:
		var toy := Toys.doll(0, 0.3)
		_torso.add_child(toy)
		_load.append(toy)
	Game.upgraded.connect(func(_id: String) -> void: refresh())
	Game.bag_changed.connect(refresh)
	refresh()


func _part(part: String, at: Vector3) -> MeshInstance3D:
	var node := Toys.make("player/" + part)
	node.position = at
	return node


func _make_flame(leg: Node3D) -> GPUParticles3D:
	var flame := GPUParticles3D.new()
	flame.amount = 14
	flame.lifetime = 0.35
	flame.position = Vector3(0, -0.33, 0)
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0, -1, 0)
	process.spread = 12.0
	process.initial_velocity_min = 1.0
	process.initial_velocity_max = 1.8
	process.gravity = Vector3.ZERO
	process.scale_min = 0.5
	process.scale_max = 1.0
	var curve := CurveTexture.new()
	curve.curve = Curve.new()
	curve.curve.add_point(Vector2(0, 1))
	curve.curve.add_point(Vector2(1, 0))
	process.scale_curve = curve
	process.color = Color("ffb0d9")
	flame.process_material = process
	flame.draw_pass_1 = Effects.sprite_mesh("res://assets/kenney/sprites/particle.png", 0.16)
	flame.emitting = false
	leg.add_child(flame)
	return flame


func refresh() -> void:
	var shoes := Game.level("speed")
	for i in 2:
		_shoes[i].mesh = Toys.mesh("player/shoe_%d" % shoes) if shoes > 0 else null
		_flames[i].emitting = shoes == 5
	_board.visible = shoes == 4
	var bag := Game.level("bag")
	_bag.mesh = Toys.mesh("player/bag_%d" % bag) if bag > 0 else null
	# 맨손이면 앞으로 안고, 가방이 있으면 가방 위로 고개를 내민다.
	for i in _load.size():
		var toy := _load[i]
		toy.visible = i < Game.bag.size() and (bag > 0 or i == 0)
		if not toy.visible:
			continue
		Toys.set_doll(toy, Game.bag[Game.bag.size() - 1 - i])
		if bag == 0:
			toy.position = Vector3(0, HIP + 0.12, 0.3)
			toy.scale = Vector3.ONE * 0.36
		else:
			var top: float = [0.0, 0.14, 0.16, 0.22, 0.32, 0.5][bag]
			var out: float = [0.0, -0.1, -0.1, -0.13, -0.2, -0.24][bag]
			toy.position = _bag.position + Vector3((i - 1) * 0.15 if i > 0 else 0.0, top - 0.08, out - 0.03 * i)
			toy.scale = Vector3.ONE * 0.24


func _physics_process(delta: float) -> void:
	var direction := Vector2.ZERO
	if not frozen:
		direction = Input.get_vector("left", "right", "up", "down")
	var speed := Data.WALK_SPEED[Game.level("speed")]
	var target := Vector3(direction.x, 0, direction.y) * speed
	velocity = velocity.lerp(target, 1.0 - exp(-delta * 12.0))
	if velocity.length() < 0.05 and target == Vector3.ZERO:
		velocity = Vector3.ZERO
	move_and_slide()
	position.y = 0.0
	if direction.length() > 0.1:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(direction.x, direction.y), minf(1.0, TURN * delta))
	_animate(delta, velocity.length(), speed)


func face_toward(point: Vector3) -> void:
	_model.rotation.y = atan2(point.x - global_position.x, point.z - global_position.z)


func _animate(delta: float, moving: float, speed: float) -> void:
	var level := Game.level("speed")
	var amount := clampf(moving / speed, 0.0, 1.0)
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
			Sfx.play("step")
	var swing := sin(_phase) * 0.75 * amount
	var weight := minf(1.0, delta * 14.0)
	var carrying := Game.level("bag") == 0 and not Game.bag.is_empty()
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, 0.35 * amount if level == 5 else (0.0 if level == 4 else swing * side), weight)
		var arm := -swing * side
		if level == 4:
			arm = -1.05
		elif carrying:
			arm = -1.25
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, arm, weight)
	_model.position.y = lerpf(_model.position.y, base + absf(cos(_phase)) * 0.045 * amount * (0.0 if riding else 1.0), weight)
	_torso.rotation.x = lerpf(_torso.rotation.x, 0.28 * amount if level == 5 else 0.08 * amount, weight)
	_torso.scale.y = 1.0 + sin(Time.get_ticks_msec() / 480.0) * 0.012
	_board.position.y = -0.1
