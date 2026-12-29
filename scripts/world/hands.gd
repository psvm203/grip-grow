class_name Hands
extends Node3D
## 1인칭 화면 아래쪽에 보이는 손과 가방, 들고 있는 인형. 카메라의 자식으로 쓴다.

var _arms: Array[MeshInstance3D] = []
var _bag: MeshInstance3D
var _load: Array[MeshInstance3D] = []
var _bills: Array[Bill] = []
var _bill_arm: MeshInstance3D
var _note := 0
var _phase := 0.0
var _amount := 0.0


func _ready() -> void:
	for side in [-1.0, 1.0]:
		var arm := Toys.make("player/player_arm", 1.5)
		add_child(arm)
		_arms.append(arm)
	_bag = MeshInstance3D.new()
	_bag.material_override = Toys.soft()
	add_child(_bag)
	for i in 3:
		var toy := Toys.doll(0, 0.3)
		add_child(toy)
		_load.append(toy)
	_bill_arm = Toys.make("player/player_arm", 1.4)
	_bill_arm.position = Vector3(0.36, -0.49, -0.48)
	_bill_arm.rotation = Vector3(1.3, 0.1, 0.2)
	_bill_arm.visible = false
	add_child(_bill_arm)
	for i in 2:
		var bill := Bill.create(Data.ATM_NOTES[0][0])
		bill.transform = _bill_spot(i)
		bill.pose(Bill.SIZE.y / 2.0, 1.5, 0.05)
		bill.visible = false
		add_child(bill)
		_bills.append(bill)
	for node: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Game.bag_changed.connect(refresh)
	Game.upgraded.connect(func(_id: String) -> void: refresh())
	refresh()


func refresh() -> void:
	var bag := Game.level("bag")
	var held := Game.bag.size()
	_bag.mesh = Toys.mesh("player/bag_%d" % bag) if bag > 0 else null
	for i in _load.size():
		_load[i].visible = i < held and (bag > 0 or i == 0)
		if _load[i].visible:
			Toys.set_doll(_load[i], Game.bag[held - 1 - i])
	for i in 2:
		_arms[i].visible = held > 0 if bag == 0 else i == 0
	# 오른손에 지폐를 들면 인형은 왼손으로만 안는다.
	if _bill_arm.visible:
		_arms[1].visible = false
	if bag == 0:
		# 맨손이면 인형을 두 손으로 안는다.
		_load[0].position = Vector3(-0.56, -0.55, -0.95)
		_load[0].scale = Vector3.ONE * 0.36
		_load[0].rotation = Vector3(-0.2, 0.45, 0)
		for i in 2:
			_arms[i].position = Vector3(-0.72 + i * 0.36, -0.5, -0.5)
			_arms[i].rotation = Vector3(1.3, 0, 0.15 - i * 0.3)
		return
	# 가방은 메뉴에 가리지 않게 왼손에 들고, 인형이 가방 위로 고개를 내민다.
	var size: float = [0.0, 0.8, 0.8, 0.7, 0.58, 0.5][bag]
	var top: float = [0.0, 0.14, 0.16, 0.22, 0.32, 0.5][bag] * size
	var at := Vector3(-0.62, -0.52, -0.95)
	_bag.position = at
	_bag.scale = Vector3.ONE * size
	_bag.rotation = Vector3(0.1, 0.35, 0)
	for i in _load.size():
		_load[i].position = at + Vector3((i - 1) * 0.11 if i > 0 else 0.0, top - 0.06, 0.03 * i - 0.02)
		_load[i].scale = Vector3.ONE * 0.2
		_load[i].rotation = Vector3(-0.1, 0.45, 0)
	_arms[0].position = Vector3(-0.66, -0.5, -0.5)
	_arms[0].rotation = Vector3(1.3, 0, -0.15)


## 오른손에 든 지폐를 바꾼다.
func show_bills(note: int, count: int) -> void:
	for i in _bills.size():
		_bills[i].visible = i < count
		if note != _note:
			_bills[i].setup(note)
	_note = note
	if _bill_arm.visible != (count > 0):
		_bill_arm.visible = count > 0
		refresh()


## 손에 든 index번째 지폐의 자리(카메라 기준).
static func _bill_spot(index: int) -> Transform3D:
	var turn := Basis(Vector3.UP, -0.3) * Basis(Vector3.RIGHT, 1.2) * Basis(Vector3.UP, 0.16 - index * 0.22)
	return Transform3D(turn.scaled_local(Vector3.ONE * 0.5), Vector3(0.3 - index * 0.03, -0.3 + index * 0.012, -0.8 - index * 0.01))


func bill_place(index: int) -> Transform3D:
	return global_transform * _bill_spot(index)


## 다음에 꺼낼 인형이 있는 곳.
func load_place() -> Vector3:
	return _load[0].global_position


## 걷는 동안 손만 살짝 흔든다. 시야는 흔들리지 않는다.
func sway(delta: float, speed: float) -> void:
	_amount = lerpf(_amount, clampf(speed / 3.0, 0.0, 1.0), 1.0 - exp(-delta * 8.0))
	_phase += delta * 8.0
	position = Vector3(sin(_phase * 0.5) * 0.008, absf(sin(_phase * 0.5)) * 0.012, 0) * _amount
