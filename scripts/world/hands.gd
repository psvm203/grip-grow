class_name Hands
extends Node3D
## 1인칭 화면 아래쪽에 보이는 손과 가방, 들고 있는 인형과 돈. 카메라의 자식으로 쓴다.

## 손바닥에 그리는 크레딧 수. 5개씩 한 더미로 쌓는다.
const COINS := 15
const PILE := 5
## 팔의 크기와 어깨에서 손바닥까지의 길이.
const ARM_SIZE := 1.12
const PALM := 0.238

## 기계를 조작하는 중이면 크레딧을 든 오른손만 보여 준다.
var busy := false:
	set(value):
		if busy != value:
			busy = value
			refresh()

var _arms: Array[Node3D] = []
var _bag: MeshInstance3D
var _load: Array[MeshInstance3D] = []
var _bills: Array[Bill] = []
## 오른손과 거기에 든 지폐, 크레딧.
var _money: Node3D
var _money_arm: Node3D
var _note := 0
var _notes := 0
var _pile: Node3D
var _coins: Array[MeshInstance3D] = []
var _credits := 0
var _credit_label: Label3D
var _doll_label: Label3D
var _bump: Tween
var _phase := 0.0
var _amount := 0.0


func _ready() -> void:
	for i in 2:
		var arm := Node3D.new()
		add_child(arm)
		_arms.append(arm)
	_bag = MeshInstance3D.new()
	_bag.material_override = Toys.soft()
	add_child(_bag)
	for i in 3:
		var toy := Toys.doll(0, 0.3)
		add_child(toy)
		_load.append(toy)
	_money = Node3D.new()
	add_child(_money)
	_money_arm = Node3D.new()
	# 오른쪽 아래에서 올라온 손이 크레딧을 받치고, 지폐는 아래쪽을 쥔다.
	_reach(_money_arm, Vector3(0.29, -0.405, -0.72), Vector3(-0.13, 0.2, -0.24))
	_money.add_child(_money_arm)
	for i in 2:
		var bill := Bill.create(Data.ATM_NOTES[0][0])
		bill.transform = _bill_spot(i)
		bill.pose(Bill.SIZE.y / 2.0, 1.5, 0.05)
		_money.add_child(bill)
		_bills.append(bill)
	_pile = Node3D.new()
	_pile.rotation = Vector3(0.75, 0, -0.08)
	_pile.scale = Vector3.ONE * 0.5
	_money.add_child(_pile)
	for i in COINS:
		# 손으로 쌓은 것처럼 조금씩 어긋나게 둔다.
		var coin := Credit.create(1)
		var heap: Vector3 = [Vector3.ZERO, Vector3(0.135, 0, 0.035), Vector3(0.045, 0, 0.135)][i / PILE]
		coin.position = heap + Vector3(sin(i * 2.4) * 0.007, (i % PILE + 0.5) * Credit.HEIGHT, cos(i * 1.7) * 0.007)
		coin.rotation.y = sin(i * 5.1) * 0.35
		_pile.add_child(coin)
		_coins.append(coin)
	_credit_label = _make_label(_money)
	_doll_label = _make_label(self)
	_dress()
	Net.style_changed.connect(func() -> void:
		_dress()
		refresh())
	Game.bag_changed.connect(refresh)
	Game.upgraded.connect(func(_id: String) -> void: refresh())
	refresh()


## 꾸미기에서 고른 옷소매와 피부색을 입힌다.
func _dress() -> void:
	for arm: Node3D in _arms + [_money_arm]:
		for child in arm.get_children():
			child.free()
		arm.add_child(Looks.arm(Net.profile.style))
	for node: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 손이 spot에 오도록 way 쪽으로 팔을 뻗는다.
static func _reach(arm: Node3D, spot: Vector3, way: Vector3) -> void:
	arm.quaternion = Quaternion(Vector3.DOWN, way.normalized())
	arm.scale = Vector3.ONE * ARM_SIZE
	arm.position = spot - way.normalized() * PALM * ARM_SIZE


func _make_label(parent: Node3D) -> Label3D:
	var label := Toys.label("", 0.062, Color.WHITE, Color("6b5a78"))
	label.no_depth_test = true
	label.render_priority = 6
	label.outline_render_priority = 5
	parent.add_child(label)
	return label


func refresh() -> void:
	var bag := Game.level("bag")
	var held := 0 if busy else Game.bag.size()
	_show_money()
	var hidden := bag > 0 and Looks.hides_bag(Net.profile.style)
	_bag.visible = not busy and not hidden
	_doll_label.visible = held > 0
	_doll_label.text = "%d개" % held
	_bag.mesh = Toys.mesh("player/bag_%d" % bag) if bag > 0 else null
	for i in _load.size():
		_load[i].visible = i < held and (bag > 0 or i == 0) and not hidden
		if i < held:
			Toys.set_doll(_load[i], Game.bag[held - 1 - i])
	for i in 2:
		_arms[i].visible = held > 0 if bag == 0 else i == 0 and not busy and not hidden
	# 오른손에 돈을 들면 인형은 왼손으로만 안는다.
	if _money_arm.visible:
		_arms[1].visible = false
	if bag == 0:
		# 맨손이면 인형을 두 손으로 안는다.
		_load[0].position = Vector3(-0.56, -0.55, -0.95)
		_load[0].scale = Vector3.ONE * 0.36
		_load[0].rotation = Vector3(-0.2, 0.45, 0)
		_doll_label.position = Vector3(-0.56, -0.1, -0.95)
		for i in 2:
			_reach(_arms[i], Vector3(-0.71 + i * 0.3, -0.53, -0.84), Vector3(0.12 - i * 0.24, 0.1, -0.3))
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
	_doll_label.position = at + Vector3(0, top + 0.2, 0)
	_reach(_arms[0], at + Vector3(0.17, -0.02, 0.07), Vector3(-0.08, 0.12, -0.3))


## 오른손에 든 지폐를 바꾼다.
func show_bills(note: int, count: int) -> void:
	if note != _note:
		for bill in _bills:
			bill.setup(note)
	if note != _note or count != _notes:
		_note = note
		_notes = count
		refresh()


## 오른손에 든 크레딧을 바꾼다. 1회에 쓸 만큼 되지 않으면 숫자를 흐리게 보여 준다.
func show_credits(count: int) -> void:
	_credit_label.modulate = Color.WHITE if Game.can_play() else Color("d9cfe0")
	if count == _credits:
		return
	_credits = count
	_credit_label.text = Data.comma(count)
	var left := count
	for coin in _coins:
		var value := Game.next_credit(left)
		coin.visible = value > 0
		if value > 0:
			coin.material_override = Credit.face(value)
		left -= value
	refresh()


func _show_money() -> void:
	for i in _bills.size():
		_bills[i].visible = i < _notes and not busy
	_money_arm.visible = _credits > 0 or _notes > 0 and not busy
	_pile.visible = _credits > 0
	_credit_label.visible = _credits > 0
	# 지폐와 함께 들면 지폐 앞쪽에 쌓아 둘 다 보이게 한다.
	var beside := _notes > 0 and not busy
	_pile.position = Vector3(0.37, -0.35, -0.69) if beside else Vector3(0.28 if _credits <= PILE else 0.26, -0.335, -0.73)
	# 걸을 때는 오른쪽 아래의 메뉴보다 위로, 기계 앞에서는 기계를 가리지 않게 구석으로 든다.
	_money.position = Vector3(0.1, -0.03, 0) if busy else Vector3(0, 0.1, 0)
	var high := mini(_coins.filter(func(coin: MeshInstance3D) -> bool: return coin.visible).size(), PILE)
	_credit_label.position = _pile.position + Vector3(0.02, 0.08 + high * 0.007, 0)


## 크레딧이 날아와 앉을 자리.
func credit_place() -> Transform3D:
	return _pile.global_transform.translated_local(Vector3(0, PILE * Credit.HEIGHT, 0))


## 크레딧이 손에 닿을 때 더미가 통통 튄다.
func bump_credits() -> void:
	if _bump:
		_bump.kill()
	_credit_label.scale = Vector3.ONE * 1.3
	_bump = create_tween()
	_bump.tween_property(_credit_label, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 손에 든 index번째 지폐의 자리(카메라 기준).
static func _bill_spot(index: int) -> Transform3D:
	var turn := Basis(Vector3.UP, -0.3) * Basis(Vector3.RIGHT, 1.2) * Basis(Vector3.UP, 0.16 - index * 0.22)
	return Transform3D(turn.scaled_local(Vector3.ONE * 0.5), Vector3(0.3 - index * 0.03, -0.3 + index * 0.012, -0.8 - index * 0.01))


func bill_place(index: int) -> Transform3D:
	return _money.global_transform * _bill_spot(index)


## 다음에 꺼낼 인형이 있는 곳.
func load_place() -> Vector3:
	return _load[0].global_position


## 걷는 동안 손만 살짝 흔든다. 시야는 흔들리지 않는다.
func sway(delta: float, speed: float) -> void:
	_amount = lerpf(_amount, clampf(speed / 3.0, 0.0, 1.0), 1.0 - exp(-delta * 8.0))
	_phase += delta * 8.0
	position = Vector3(sin(_phase * 0.5) * 0.008, absf(sin(_phase * 0.5)) * 0.012, 0) * _amount
