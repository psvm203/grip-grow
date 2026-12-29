class_name ExchangeShow
extends Node3D
## 동전 교환기가 지폐를 삼키고 동전을 떨어뜨리는 연출. 동전은 접시에 쌓였다가 교환이 끝나면 지갑으로 날아온다.

signal arrived(value: int, streak: int)

const SLOT := Vector3(0, 1.52, 0.475)
const SPOUT := Vector3(0, 1.33, 0.56)
const REACH := 0.21
const BEND := 6.0
const LAYER := 1 << 6
const MAX_COINS := 36
const TINTS := {1: Color.WHITE, 2: Color("c9ecff"), 5: Color("ffd873")}

## 떨어졌지만 아직 지갑에 닿지 않은 크레딧.
var pending := 0
## 교환하는 중인지. 쉬는 동안에는 쌓인 동전을 지갑으로 보낸다.
var busy := false
## 동전이 날아갈 곳(Transform3D)을 돌려주는 함수.
var wallet: Callable
var bill: Bill
## 지금 넣은 지폐가 뒤에서 몇 번째 장인지.
var turn := 0

var _jelly: Jelly
var _coins: Array[RigidBody3D] = []
var _blend := 0.0
var _from := Transform3D.IDENTITY
var _wait := 0.0
var _streak := 0


static func create(model: Node3D) -> ExchangeShow:
	var show := ExchangeShow.new()
	show._jelly = Jelly.new(model)
	return show


func _ready() -> void:
	# 접시. 동전이 튀어 나가지 않게 보이지 않는 벽을 높이 세운다.
	var tray := StaticBody3D.new()
	tray.collision_layer = LAYER
	tray.collision_mask = 0
	for wall: Array in [[Vector3(0.8, 0.1, 0.6), Vector3(0, 0.947, 0.66)], [Vector3(0.1, 0.8, 0.6), Vector3(-0.385, 1.3, 0.66)],
			[Vector3(0.1, 0.8, 0.6), Vector3(0.385, 1.3, 0.66)], [Vector3(0.8, 0.8, 0.1), Vector3(0, 1.3, 0.915)], [Vector3(0.8, 0.8, 0.1), Vector3(0, 1.3, 0.38)]]:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = wall[0]
		shape.shape = box
		shape.position = wall[1]
		tray.add_child(shape)
	add_child(tray)


## 손에 있던 지폐를 넣는다.
func insert(note: int, order: int, from: Transform3D) -> void:
	swallow()
	turn = order
	bill = Bill.create(note)
	add_child(bill)
	bill.global_transform = from
	bill.pose(Bill.SIZE.y / 2.0, 1.5)
	_from = bill.transform
	_blend = 0.0
	Sfx.play("bill")


## 지폐를 바꾼 만큼(0~1) 안으로 넣는다.
func advance(progress: float) -> void:
	var there := Transform3D(Basis.IDENTITY, SLOT)
	var weight := smoothstep(0.0, 1.0, _blend)
	bill.transform = _from.interpolate_with(there, weight)
	bill.pose(lerpf(Bill.SIZE.y / 2.0, REACH * (1.0 - progress), weight), lerpf(1.5, BEND, weight), 0.05)


func swallow() -> void:
	if bill:
		bill.queue_free()
		bill = null


## 다 바꾸지 못한 지폐를 돌려준다.
func eject() -> Bill:
	var left := bill
	bill = null
	return left


func drop(value: int) -> void:
	pending += value
	_jelly.kick(0.55)
	Sfx.play("dispense")
	var coin := RigidBody3D.new()
	coin.collision_layer = LAYER
	coin.collision_mask = LAYER
	coin.mass = 0.05
	coin.continuous_cd = true
	coin.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	coin.physics_material_override = PhysicsMaterial.new()
	coin.physics_material_override.bounce = 0.42
	coin.physics_material_override.friction = 0.5
	var shape := CollisionShape3D.new()
	var disc := CylinderShape3D.new()
	disc.radius = 0.07
	disc.height = 0.024
	disc.margin = 0.004
	shape.shape = disc
	coin.add_child(shape)
	coin.add_child(_coin_model(value))
	coin.set_meta("value", value)
	coin.position = SPOUT + Vector3(randf_range(-0.07, 0.07), 0, 0)
	coin.rotation = Vector3(randf_range(-0.5, 0.9), randf() * TAU, randf_range(-0.4, 0.4))
	coin.linear_velocity = global_basis * Vector3(randf_range(-0.45, 0.45), 0.5, randf_range(0.25, 0.7))
	coin.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-4, 4), randf_range(-9, 9))
	add_child(coin)
	coin.reset_physics_interpolation()
	_coins.append(coin)
	if _coins.size() > MAX_COINS:
		_launch()


static func _coin_model(value: int) -> MeshInstance3D:
	var model := Toys.make("machines/credit")
	model.set_instance_shader_parameter("tint", TINTS.get(value, Color.WHITE))
	return model


## 가장 먼저 떨어진 동전을 지갑으로 보낸다.
func _launch() -> void:
	var body: RigidBody3D = _coins.pop_front()
	var value: int = body.get_meta("value")
	var flyer := _coin_model(value)
	add_child(flyer)
	flyer.global_transform = body.get_global_transform_interpolated()
	body.queue_free()
	Effects.fly(flyer, wallet, 0.42, 0.22, func() -> void:
		flyer.queue_free()
		pending -= value
		_streak += 1
		arrived.emit(value, _streak), TAU)


func _physics_process(_delta: float) -> void:
	for coin in _coins:
		if not coin.has_meta("landed") and coin.position.y < 1.06:
			coin.set_meta("landed", true)
			Sfx.play("clink", 0.0, randf_range(0.92, 1.12))


func _process(delta: float) -> void:
	_jelly.step(delta)
	_blend = minf(1.0, _blend + delta * 4.0)
	_wait -= delta
	if busy:
		_wait = 0.4
	elif not _coins.is_empty() and _wait <= 0.0:
		_wait = maxf(0.03, 0.09 - _streak * 0.004)
		_launch()
	elif pending == 0:
		_streak = 0
