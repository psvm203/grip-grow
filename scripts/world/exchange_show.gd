class_name ExchangeShow
extends Node3D
## 크레딧 교환기가 지폐를 삼키고 동전을 떨어뜨리는 연출. 동전은 접시에 쌓여 있다가 주인공이 원 안에 있을 때만 지갑으로 날아간다.

signal arrived(value: int, streak: int)

const SLOT := Vector3(0, 1.52, 0.475)
const SPOUT := Vector3(0, 1.33, 0.56)
const REACH := 0.21
const BEND := 6.0
const LAYER := 1 << 6
## 접시에 그리는 동전 수. 이보다 많으면 먼저 쌓인 동전에 합친다.
const MAX_COINS := 36
## 떨어진 동전이 접시에 머무는 시간(초).
const REST := 0.8
## 덤으로 쏟아지는 동전의 수와 간격(초).
const BONUS_COINS := 26
const BONUS_GAP := 0.045

## 지갑으로 날아가는 중인 크레딧.
var flying := 0
## 주인공이 원 안에 있는지.
var near := false
## 동전이 날아갈 곳(Transform3D)을 돌려주는 함수.
var wallet: Callable

var _jelly: Jelly
var _bills := 0
var _coins: Array[RigidBody3D] = []
## 그리지 않은 동전의 크레딧.
var _hidden := 0
var _count: Label3D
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
	# 멀리서도 다 바뀌었는지 볼 수 있게 쌓인 크레딧을 간판 위에 보여 준다.
	_count = Effects.big_text(self, to_global(Vector3(0, 2.95, 0.3)), 0.3, Color("fff0a8"))
	_count.no_depth_test = false
	Effects.set_icon(_count, "ui_credit")
	(_count.get_node("Icon") as Sprite3D).no_depth_test = false
	_pile_up()


## 챙기지 않고 두었던 동전을 접시에 다시 쌓는다.
func _pile_up() -> void:
	var left := Game.exchange_ready
	while left > 0 and _coins.size() < MAX_COINS:
		var value := Game.next_credit(left)
		var i := _coins.size()
		_add_coin(value).position = Vector3((i % 4 - 1.5) * 0.15, 1.04 + i / 12 * 0.05, 0.5 + i / 4 % 3 * 0.15)
		left -= value
	_hidden = left


## 손에 있던 지폐를 한꺼번에 넣는다.
func insert(note: int, hands: Array[Transform3D]) -> void:
	for i in hands.size():
		var bill := Bill.create(note)
		add_child(bill)
		bill.global_transform = hands[i]
		bill.pose(Bill.SIZE.y / 2.0, 1.5)
		var from := bill.transform
		var there := Transform3D(Basis.IDENTITY, SLOT + Vector3(i * 0.02, i * 0.004, 0))
		_bills += 1
		var tween := bill.create_tween()
		tween.tween_interval(i * 0.1)
		tween.tween_method(func(t: float) -> void:
			bill.transform = from.interpolate_with(there, t)
			bill.pose(lerpf(Bill.SIZE.y / 2.0, REACH, t), lerpf(1.5, BEND, t), 0.05), 0.0, 1.0, 0.3).set_trans(Tween.TRANS_SINE)
		tween.tween_callback(func() -> void:
			Sfx.play("bill")
			_jelly.kick(1.2))
		tween.tween_method(func(t: float) -> void: bill.pose(REACH * (1.0 - t), BEND, 0.05), 0.0, 1.0, 0.45)
		tween.tween_callback(func() -> void:
			_bills -= 1
			bill.queue_free())


func drop(value: int) -> void:
	_jelly.kick(0.55)
	Sfx.play("dispense", _volume())
	var coin := _add_coin(value)
	coin.position = SPOUT + Vector3(randf_range(-0.07, 0.07), 0, 0)
	coin.rotation = Vector3(randf_range(-0.5, 0.9), randf() * TAU, randf_range(-0.4, 0.4))
	coin.linear_velocity = global_basis * Vector3(randf_range(-0.45, 0.45), 0.5, randf_range(0.25, 0.7))
	coin.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-4, 4), randf_range(-9, 9))
	coin.reset_physics_interpolation()
	if _coins.size() > MAX_COINS:
		var oldest: RigidBody3D = _coins.pop_front()
		_hidden += int(oldest.get_meta("value"))
		oldest.queue_free()


## 덤으로 나온 크레딧을 한꺼번에 쏟아 낸다. amount는 이미 접시에 쌓인 크레딧으로 친다.
func burst(amount: int) -> void:
	_hidden += amount
	Sfx.play("fanfare_rare")
	Effects.confetti(self, to_global(Vector3(0, 2.4, 0.5)), 46)
	Effects.float_text(self, to_global(Vector3(0, 1.2, 0.95)), "대박!", Color("ffe48a"), 0.2)
	var tween := create_tween()
	tween.tween_interval(0.35)
	for i in BONUS_COINS:
		tween.tween_callback(func() -> void:
			var value := Game.next_credit(_hidden)
			if value > 0:
				_hidden -= value
				drop(value))
		tween.tween_interval(BONUS_GAP)


func _volume() -> float:
	return 0.0 if near else -12.0


func _add_coin(value: int) -> RigidBody3D:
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
	disc.radius = Credit.RADIUS
	disc.height = 0.024
	disc.margin = 0.004
	shape.shape = disc
	coin.add_child(shape)
	coin.add_child(Credit.create(value))
	coin.set_meta("value", value)
	coin.set_meta("age", 0.0)
	add_child(coin)
	_coins.append(coin)
	return coin


## 가장 먼저 떨어진 동전을 지갑으로 보낸다.
func _launch() -> void:
	# 그리지 않은 동전은 남은 동전에 나누어 함께 보낸다.
	var share := ceili(float(_hidden) / _coins.size())
	_hidden -= share
	var body: RigidBody3D = _coins.pop_front()
	var face: int = body.get_meta("value")
	var value := face + share
	Game.collect_credit(value)
	flying += value
	var flyer := Credit.create(face)
	add_child(flyer)
	flyer.global_transform = body.get_global_transform_interpolated()
	body.queue_free()
	Effects.fly(flyer, wallet, 0.42, 0.22, func() -> void:
		flyer.queue_free()
		flying -= value
		_streak += 1
		arrived.emit(value, _streak), TAU)


func _physics_process(delta: float) -> void:
	for coin in _coins:
		coin.set_meta("age", float(coin.get_meta("age")) + delta)
		if not coin.has_meta("landed") and coin.position.y < 1.06:
			coin.set_meta("landed", true)
			Sfx.play("clink", _volume(), randf_range(0.92, 1.12))


func _process(delta: float) -> void:
	_jelly.step(delta)
	_wait -= delta
	_count.visible = Game.exchange_ready > 0
	if _count.visible:
		var total := Game.exchange_ready + Game.exchange_left / Data.WON_PER_CREDIT
		var text := "%d / %d" % [Game.exchange_ready, total] if Game.exchange_left > 0 else str(total)
		if text != _count.text:
			_count.text = text
			Effects.set_icon(_count, "ui_credit")
	if near and _wait <= 0.0 and not _coins.is_empty() and float(_coins[0].get_meta("age")) > REST:
		_wait = maxf(0.03, 0.09 - _streak * 0.004)
		_launch()
	elif flying == 0 and _coins.is_empty():
		_streak = 0
