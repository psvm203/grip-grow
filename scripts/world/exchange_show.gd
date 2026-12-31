class_name ExchangeShow
extends Node3D
## 크레딧 교환기가 지폐를 삼키고 동전을 떨어뜨리는 연출. 돈은 main이 계산하고 여기서는 보여 주기만 한다.
## 교환하는 동안 동전이 접시에 하나씩 쌓이고, 다 바뀌면 손으로 날아간다. 그 전에 자리를 떠나면 지폐가 되돌아 나온다.

signal arrived(value: int, streak: int)

const SLOT := Vector3(0, 1.52, 0.475)
const SPOUT := Vector3(0, 1.33, 0.56)
const REACH := 0.21
const BEND := 6.0
const LAYER := 1 << 6
## 접시에 그리는 동전 수. 이보다 많으면 먼저 쌓인 동전을 치운다.
const MAX_COINS := 36
## 다 바뀐 뒤 동전이 접시에 머무는 시간(초).
const REST := 0.45
## 덤으로 쏟아지는 동전의 수와 간격(초).
const BONUS_COINS := 26
const BONUS_GAP := 0.045

## 아직 손에 닿지 않은 크레딧. 다 바뀐 뒤 접시에 있거나 날아가는 중이다.
var flying := 0
## 주인공이 원 안에 있는지.
var near := false
## 동전이 날아갈 곳(Transform3D)을 돌려주는 함수.
var wallet: Callable

var _jelly: Jelly
var _note := 0
var _bills: Array[Bill] = []
var _coins: Array[RigidBody3D] = []
## 이번에 나올 동전들과 지금까지 떨어뜨린 수. 교환하지 않을 때는 비어 있다.
var _drops: Array[int] = []
var _dropped := 0
## 손으로 보내지 않은 크레딧과, 아직 쏟아지지 않은 덤 동전의 수.
var _unsent := 0
var _burst_left := 0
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


## 손에 있던 지폐를 한꺼번에 넣는다. coins는 교환하는 동안 차례로 떨어질 동전들이다.
func begin(note: int, hands: Array[Transform3D], coins: Array[int]) -> void:
	_note = note
	_drops = coins
	_dropped = 0
	for i in hands.size():
		var bill := Bill.create(note)
		add_child(bill)
		_bills.append(bill)
		bill.global_transform = hands[i]
		bill.pose(Bill.SIZE.y / 2.0, 1.5)
		var from := bill.transform
		var there := _slot(i)
		var tween := bill.create_tween()
		tween.tween_interval(i * 0.1)
		tween.tween_method(func(t: float) -> void:
			bill.transform = from.interpolate_with(there, t)
			bill.pose(lerpf(Bill.SIZE.y / 2.0, REACH, t), lerpf(1.5, BEND, t), 0.05), 0.0, 1.0, 0.3).set_trans(Tween.TRANS_SINE)
		tween.tween_callback(func() -> void:
			Sfx.play("bill")
			_jelly.kick(1.2))
		tween.tween_method(func(t: float) -> void: bill.pose(REACH * (1.0 - t), BEND, 0.05), 0.0, 1.0, 0.45)
		tween.tween_callback(bill.hide)


static func _slot(index: int) -> Transform3D:
	return Transform3D(Basis.IDENTITY, SLOT + Vector3(index * 0.02, index * 0.004, 0))


## 교환하는 동안 매 프레임 부른다. progress(0~1)만큼 동전을 떨어뜨린다.
func work(progress: float) -> void:
	while _dropped < mini(_drops.size(), floori(progress * _drops.size() + 0.001)):
		drop(_drops[_dropped])
		_dropped += 1


## 다 바뀌기 전에 자리를 떠났다. 쌓이던 동전은 거두고, 되돌아 나온 지폐를 넘겨준다.
func cancel() -> Array[Bill]:
	for coin in _coins:
		coin.freeze = true
		var tween := coin.create_tween()
		tween.tween_property(coin.get_child(1), "scale", Vector3.ONE * 0.01, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween.tween_callback(coin.queue_free)
	_coins.clear()
	_drops = []
	# 지난번에 바꾼 크레딧이 아직 접시에 있었으면 바로 손에 든 것으로 친다.
	flying -= _unsent
	_unsent = 0
	var back: Array[Bill] = []
	for i in _bills.size():
		_bills[i].queue_free()
		var bill := Bill.create(_note)
		add_child(bill)
		bill.transform = _slot(i)
		bill.pose(REACH, BEND, 0.05)
		back.append(bill)
	_bills.clear()
	_jelly.kick(1.2)
	Sfx.play("bill", _volume())
	return back


## 다 바뀌었다. amount는 덤(bonus)까지 더한 크레딧이고, 접시의 동전에 나누어 손으로 보낸다.
func finish(amount: int, bonus: int) -> void:
	work(1.0)
	_drops = []
	for bill in _bills:
		bill.queue_free()
	_bills.clear()
	flying += amount
	_unsent += amount
	_wait = REST
	if bonus > 0:
		_burst()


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
		(_coins.pop_front() as RigidBody3D).queue_free()


## 덤으로 나온 크레딧을 한꺼번에 쏟아 낸다.
func _burst() -> void:
	Sfx.play("fanfare_rare")
	Effects.confetti(self, to_global(Vector3(0, 2.4, 0.5)), 46)
	Effects.float_text(self, to_global(Vector3(0, 1.2, 0.95)), "대박!", Color("ffe48a"), 0.2)
	_burst_left = BONUS_COINS
	var tween := create_tween()
	tween.tween_interval(0.35)
	for i in BONUS_COINS:
		tween.tween_callback(func() -> void:
			_burst_left -= 1
			drop(Data.COIN_VALUE[Game.level("coin")]))
		tween.tween_interval(BONUS_GAP)
	_wait += 0.35 + BONUS_COINS * BONUS_GAP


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
	add_child(coin)
	_coins.append(coin)
	return coin


## 가장 먼저 떨어진 동전을 손으로 보낸다. 접시에 그리지 않은 크레딧은 남은 동전에 고르게 나누어 보낸다.
func _launch() -> void:
	var value := ceili(float(_unsent) / (_coins.size() + _burst_left))
	_unsent -= value
	var body: RigidBody3D = _coins.pop_front()
	var flyer := Credit.create(body.get_meta("value"))
	add_child(flyer)
	flyer.global_transform = body.get_global_transform_interpolated()
	body.queue_free()
	Effects.fly(flyer, wallet, 0.42, 0.22, func() -> void:
		flyer.queue_free()
		flying -= value
		_streak += 1
		arrived.emit(value, _streak), TAU)


func _physics_process(_delta: float) -> void:
	for coin in _coins:
		if not coin.has_meta("landed") and coin.position.y < 1.06:
			coin.set_meta("landed", true)
			Sfx.play("clink", _volume(), randf_range(0.92, 1.12))


func _process(delta: float) -> void:
	_jelly.step(delta)
	_wait -= delta
	if _drops.is_empty() and _wait <= 0.0 and not _coins.is_empty():
		_wait = maxf(0.03, 0.09 - _streak * 0.004)
		_launch()
	elif flying == 0:
		_streak = 0
