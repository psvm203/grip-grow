class_name Friend
extends Node3D
## 함께하는 다른 사람. 받은 위치를 조금 늦게 따라가며 부드럽게 움직인다.

## 받은 위치를 이만큼(초) 늦게 보여 준다. 소식이 조금 늦게 와도 멈칫하지 않는다.
const DELAY := 0.1
## 소식이 이보다 오래(초) 끊겼으면 그동안 서 있었던 것으로 친다.
const PAUSE := 0.12
const JUMP := 5.0

var avatar: Avatar

var _label: Label3D
var _bill: Bill
var _credit: MeshInstance3D
var _note := 0
## 받은 위치: [시각, 위치, 바라보는 방향]
var _track: Array[Array] = []
var _yaw := 0.0
var _speed := 0.0
var _jelly: Jelly
var _crown: MeshInstance3D


static func create(person: Dictionary) -> Friend:
	var friend := Friend.new()
	friend.avatar = Avatar.create(person.color, false)
	friend.add_child(friend.avatar)
	friend._jelly = Jelly.new(friend.avatar)
	friend._label = Toys.label("", 0.2, Color.WHITE, Color("6b5a78"))
	friend._label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	friend._label.position.y = 1.62
	friend.add_child(friend._label)
	friend._crown = Toys.make("decor/wear_crown", 0.5)
	friend._crown.set_instance_shader_parameter("tint", Color("ffd45c"))
	friend._crown.position = Vector3(0, 1.36, 0)
	friend._crown.visible = false
	friend.avatar.add_child(friend._crown)
	friend._bill = Bill.create(Data.ATM_NOTES[0][0])
	friend._bill.pose(Bill.SIZE.y / 2.0, 1.5)
	friend._bill.position = Vector3(-0.27, 0.62, 0.32)
	friend._bill.rotation = Vector3(1.2, 0.2, 0)
	friend._bill.scale = Vector3.ONE * 0.6
	friend.avatar.add_child(friend._bill)
	friend._bill.visible = false
	friend._credit = Credit.create(1)
	friend._credit.position = Vector3(-0.27, 0.6, 0.36)
	friend._credit.rotation = Vector3(1.1, 0.2, 0)
	friend._credit.visible = false
	friend.avatar.add_child(friend._credit)
	friend.visible = false
	friend.rename(person)
	return friend


func rename(person: Dictionary) -> void:
	_label.text = person.name
	_label.modulate = Avatar.COLORS[person.color].lightened(0.45)


## 뽑기왕의 머리 위에 왕관을 띄운다.
func crown(on: bool) -> void:
	_crown.visible = on


## 이름표는 가까이에서도 화면을 덮지 않게 눈에서 가까울수록 작게 보여 준다.
func show_from(eye: Vector3, shown: bool) -> void:
	avatar.visible = shown
	_label.visible = shown
	_label.scale = Vector3.ONE * clampf(_label.global_position.distance_to(eye) / 5.0, 0.2, 1.3)


## from에서 way 쪽을 볼 때 이 사람을 바라보고 있는지.
func is_aimed(from: Vector3, way: Vector3) -> bool:
	return visible and avatar.visible and Shop.aim_gap(self, AABB(Vector3(-0.4, 0, -0.4), Vector3(0.8, 1.5, 0.8)), from, way) < Shop.POKE_REACH


## 누군가 톡 건드려 말랑하게 튄다.
func bounce() -> void:
	_jelly.kick(2.6)
	Effects.burst(self, global_position + Vector3(0, 1.5, 0), Color.WHITE, 8, "heart", 2.2, 0.17)


func move_to(place: Vector2, yaw: float, working: bool) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	avatar.working = working
	var at := Vector3(place.x, 0, place.y)
	if _track.is_empty() or (_track[-1][1] as Vector3).distance_to(at) > JUMP:
		_track = [[now, at, yaw]]
		position = at
		_yaw = yaw
		visible = true
		return
	if now - _track[-1][0] > PAUSE:
		_track.append([now - 0.05, _track[-1][1], _track[-1][2]])
	_track.append([now, at, yaw])


## 가방 위로 보이는 인형과 손에 든 지폐, 크레딧을 바꾼다.
func dress(look: Dictionary) -> void:
	var dolls := []
	for doll: Variant in look.get("dolls", []):
		if doll is int and doll >= 0 and doll < Data.DOLLS.size() and dolls.size() < 3:
			dolls.append(doll)
	avatar.show_dolls(dolls)
	var note: Variant = look.get("note", 0)
	_bill.visible = Data.ATM_NOTES.any(func(notes: Array) -> bool: return notes[0] == note)
	if _bill.visible and note != _note:
		_note = note
		_bill.setup(note)
	var coin: Variant = look.get("coin", 0)
	_credit.visible = coin is int and Data.COIN_VALUE.has(coin)
	if _credit.visible:
		_credit.material_override = Credit.face(coin)


func _process(delta: float) -> void:
	_jelly.step(delta)
	_crown.rotation.y += delta * 1.2
	_crown.position.y = 1.36 + sin(Time.get_ticks_msec() / 400.0) * 0.02
	if _track.is_empty():
		return
	var time := Time.get_ticks_msec() / 1000.0 - DELAY
	while _track.size() > 1 and _track[1][0] <= time:
		_track.pop_front()
	var before := position
	if _track.size() > 1:
		var weight := clampf(inverse_lerp(_track[0][0], _track[1][0], time), 0.0, 1.0)
		position = (_track[0][1] as Vector3).lerp(_track[1][1], weight)
		_yaw = lerp_angle(_track[0][2], _track[1][2], weight)
	else:
		position = _track[0][1]
		_yaw = _track[0][2]
	_speed = lerpf(_speed, position.distance_to(before) / maxf(delta, 0.001), 1.0 - exp(-delta * 16.0))
	avatar.animate(delta, _yaw, _speed)
