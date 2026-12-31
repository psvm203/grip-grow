class_name Turtle
extends Node3D
## 거북이 직원. 수레를 끌고 다니며 기계 앞에 나온 인형을 실어 판매대에 판다.
## 방 주인의 게임에서 움직이고, 손님은 받은 위치를 따라 보여 준다. 수레에 실은 인형은 Game.trays에 적어 저장하고 함께 본다.

signal arrived(doll: int, at: Vector3)

enum Job { REST, GO, LOAD, HOME, SELL }

## 수레에 실은 인형을 적는 이름(Game.trays).
const TRAY := "turtle"
const SIZE := 0.92
const CAP := 1.05
const CAP_AT := Vector3(0, 0.71, 0.27)
## 기계의 앞면에서 이만큼(m) 떨어져 지나간다.
const LANE := 3.05
## 거북이와 수레 사이의 거리(m).
const ROPE := 1.12
const WHEEL := 0.19
## 인형 하나를 싣는 데 걸리는 시간(초). 빨라질수록 짧아진다.
const LOAD_TIME := 0.22
const SHOWN := 14
## 넓은 곳을 가로지를 때 분수대에서 이만큼(m) 떨어진다.
const FOUNTAIN_GAP := 2.7

## 기계 이름 → 기계. main이 갖고 있는 것을 함께 쓴다.
var machines := {}
var home := Vector3.ZERO
var shop: Shop
## 방 주인이 알려 준 [위치, 방향]을 따라가기만 하는지.
var follows := false

var _job := Job.REST
var _path: Array[Vector3] = []
var _target := ""
var _visited: Array[String] = []
var _wait := 0.0
var _body: Node3D
var _toy: MeshInstance3D
var _jelly: Jelly
var _cart: Node3D
var _cart_jelly: Jelly
var _wheels: Array[MeshInstance3D] = []
var _load: Array[MeshInstance3D] = []
var _label: Label3D
var _bubble: SpeechBubble
var _carried := 0
var _phase := 0.0
var _speed := 0.0
var _joy := 0.0
var _said := ""
var _goal: Array = []


static func create(all: Dictionary, room: Shop, rest: Vector3) -> Turtle:
	var turtle := Turtle.new()
	turtle.machines = all
	turtle.shop = room
	turtle.home = rest
	turtle.position = rest
	turtle.rotation.y = PI / 2.0
	return turtle


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	_toy = Toys.make("props/turtle_clerk", SIZE)
	_body.add_child(_toy)
	_jelly = Jelly.new(_toy)
	var cap := Toys.make("machines/clerk_cap", CAP)
	cap.set_instance_shader_parameter("tint", Color("ffcf7a"))
	cap.position = CAP_AT
	cap.rotation.x = 0.06
	_toy.add_child(cap)
	var badge := Toys.make("machines/star", 0.13)
	badge.position = Vector3(0, 0.1, 0.205)
	badge.rotation.x = -0.38
	cap.add_child(badge)
	# 수레는 거북이를 조금 늦게 따라오므로 따로 움직인다.
	_cart = Node3D.new()
	_cart.top_level = true
	add_child(_cart)
	var wagon := Toys.make("props/turtle_cart")
	_cart.add_child(wagon)
	_cart_jelly = Jelly.new(wagon)
	for side: float in [-1.0, 1.0]:
		var wheel := Toys.make("props/cart_wheel")
		wheel.position = Vector3(side * 0.385, WHEEL, 0)
		_cart.add_child(wheel)
		_wheels.append(wheel)
	for i in SHOWN:
		var doll := Toys.doll(0, 0.34)
		doll.position = _spot(i)
		doll.rotation.y = sin(i * 4.7) * 0.5
		doll.visible = false
		wagon.add_child(doll)
		_load.append(doll)
	_label = Toys.label("", 0.17, Color.WHITE, Color("6b5a78"))
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_cart.add_child(_label)
	_bubble = SpeechBubble.new()
	_bubble.position = Vector3(0, 1.35, 0.3)
	add_child(_bubble)
	_cart.global_position = global_position - global_basis.z * ROPE
	_cart.global_rotation.y = rotation.y
	Game.tray_changed.connect(func(key: String) -> void:
		if key == TRAY:
			_show_load())
	_carried = Game.tray(TRAY).size()
	_show_load()


## 수레 안의 자리: 바닥에 6개, 그 위에 5개, 맨 위에 3개를 쌓는다.
static func _spot(index: int) -> Vector3:
	if index < 6:
		return Vector3((index % 2 - 0.5) * 0.29, 0.31, (index / 2 - 1) * 0.25)
	if index < 11:
		var place: Vector2 = [Vector2(0, 0.12), Vector2(-0.15, -0.12), Vector2(0.15, -0.12), Vector2(-0.16, 0.24), Vector2(0.16, 0.24)][index - 6]
		return Vector3(place.x, 0.55, place.y)
	return Vector3((index - 12) * 0.13, 0.78, 0.02 * (index - 12))


## 실은 인형을 수레에 쌓아 보여 준다. 새로 실은 인형은 가까운 기계에서 날아온다.
func _show_load() -> void:
	var tray: Array = Game.tray(TRAY)
	for i in SHOWN:
		_load[i].visible = i < tray.size()
		if _load[i].visible:
			Toys.set_doll(_load[i], tray[i])
	_label.text = "%d개" % tray.size() if not tray.is_empty() else ""
	_label.position.y = 0.95 if tray.size() <= 6 else 1.18 if tray.size() <= 11 else 1.4
	if tray.size() > _carried:
		_cart_jelly.kick(0.8)
		var from := _nearest_machine()
		if from and is_visible_in_tree():
			Effects.fly_doll(get_parent(), tray[-1], from.to_global(Machine.TRAY_AT), _cart.global_position + Vector3(0, 0.6, 0), 0.3)
	_carried = tray.size()


func _nearest_machine() -> Machine:
	var best: Machine = null
	for machine: Machine in machines.values():
		if best == null or machine.global_position.distance_to(global_position) < best.global_position.distance_to(global_position):
			best = machine
	return best


## 거북이를 바라보고 있는지 알려 준다.
func is_aimed(from: Vector3, way: Vector3, reach := Shop.POKE_REACH) -> bool:
	return minf(Shop.aim_gap(self, AABB(Vector3(-0.42, 0, -0.45), Vector3(0.84, 1.0, 1.0)), from, way),
		Shop.aim_gap(_cart, AABB(Vector3(-0.4, 0, -0.45), Vector3(0.8, 0.95, 0.9)), from, way)) < reach


## 거북이를 톡 건드린다.
func poke() -> void:
	_joy = 1.0
	_jelly.kick(2.2)
	Effects.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Color.WHITE, 5, "heart", 1.8, 0.14)
	_say(HitTalk.turtle_poked(_said))


## 크레딧에 맞았다.
func hit(line: int) -> void:
	_joy = 0.6
	_jelly.kick(3.0)
	_say(HitTalk.turtle(line))


func _say(text: String) -> void:
	_said = text
	_bubble.say(text)
	Sfx.play("talk", -2.0, randf_range(0.65, 0.8))


## 다른 사람에게 보여 줄 모습.
func pose() -> Array:
	return [Vector2(snappedf(global_position.x, 0.001), snappedf(global_position.z, 0.001)), snappedf(rotation.y, 0.01)]


## 방 주인이 알려 준 자리로 부드럽게 옮겨 간다.
func follow(place: Vector2, yaw: float) -> void:
	if _goal.is_empty():
		position = Vector3(place.x, 0, place.y)
		_cart.global_position = position - Basis(Vector3.UP, yaw).z * ROPE
	_goal = [Vector3(place.x, 0, place.y), yaw]


func _process(delta: float) -> void:
	var before := global_position
	if not follows:
		_run(delta)
	elif not _goal.is_empty():
		position = position.lerp(_goal[0], 1.0 - exp(-delta * 9.0))
		rotation.y = lerp_angle(rotation.y, _goal[1], 1.0 - exp(-delta * 9.0))
	_speed = lerpf(_speed, global_position.distance_to(before) / maxf(delta, 0.001), 1.0 - exp(-delta * 12.0))
	_pull(delta)
	_animate(delta)


# ------------------------------------------------------------------ 하는 일
func speed() -> float:
	return Data.TURTLE_SPEED[Game.level("turtle")] * Game.rush()


func _run(delta: float) -> void:
	_wait -= delta
	match _job:
		Job.REST:
			if not Game.tray(TRAY).is_empty():
				_job = Job.SELL
			elif _wait <= 0.0:
				_visited.clear()
				_set_out()
		Job.GO:
			if _walk(delta):
				_job = Job.LOAD
				_wait = 0.15
		Job.LOAD:
			if _wait > 0.0:
				return
			if Game.tray(_target).is_empty() or _is_full():
				_visited.append(_target)
				_set_out()
				return
			Game.add_to_tray(TRAY, Game.take_from_tray(_target))
			_wait = LOAD_TIME * Data.TURTLE_SPEED[1] / speed()
		Job.HOME:
			if _walk(delta):
				_job = Job.SELL
				_wait = 0.25
		Job.SELL:
			if _wait > 0.0:
				return
			if Game.tray(TRAY).is_empty():
				_job = Job.REST
				_wait = 0.4
				return
			_wait = clampf(1.6 / Game.tray(TRAY).size(), 0.05, 0.24)
			arrived.emit(Game.take_from_tray(TRAY), _cart.global_position + Vector3(0, 0.6, 0))


func _is_full() -> bool:
	return Game.tray(TRAY).size() >= Data.TURTLE_LOAD[Game.level("turtle_load")]


## 먼저 인형이 가장 많이 쌓인 기계로 가고, 그다음부터는 가까운 기계에 들른다.
## 한 번 나선 길에는 기계마다 한 번만 들르고, 더 들를 곳이 없으면 판매대로 돌아간다.
func _set_out() -> void:
	var best := ""
	var least := INF
	for key: String in machines:
		if _visited.has(key) or Game.tray(key).is_empty() or _is_full():
			continue
		var score := stop_at(machines[key]).distance_to(global_position)
		if _visited.is_empty():
			score -= Game.tray(key).size() * 100.0
		if score < least:
			least = score
			best = key
	if best:
		_target = best
		_job = Job.GO
		_plan(stop_at(machines[best]))
	elif _job != Job.REST:
		_job = Job.HOME
		_plan(home)


## 기계 앞에서 인형을 싣는 자리.
static func stop_at(machine: Machine) -> Vector3:
	return machine.to_global(Vector3(Machine.TRAY_AT.x, 0, LANE)) * Vector3(1, 0, 1)


## 갈 길을 정한다. 뒤로 돌아설 때는 가게 안쪽으로 둥글게 돌아 수레와 엉키지 않게 하고, 분수대는 비켜 간다.
func _plan(goal: Vector3) -> void:
	_path.clear()
	var from := global_position
	var way := goal - from
	if way.length() > 1.0 and way.normalized().dot(global_basis.z) < -0.2:
		var side := Vector3(0, 0, -signf(from.z)) if absf(global_basis.z.x) > 0.5 else Vector3(signf(way.x) if way.x != 0.0 else 1.0, 0, 0)
		from += side * 1.0 + global_basis.z * 0.35
		_path.append(from)
	if shop and shop.level == Shop.FOUNTAIN_LEVEL:
		var near := Geometry3D.get_closest_point_to_segment(Shop.FOUNTAIN, from, goal)
		if near.distance_to(Shop.FOUNTAIN) < FOUNTAIN_GAP:
			_path.append(Shop.FOUNTAIN + Vector3(FOUNTAIN_GAP + 0.3, 0, 0))
	_path.append(goal)


## 정한 길을 따라 걷는다. 다 갔으면 참.
func _walk(delta: float) -> bool:
	var step := speed() * delta
	while step > 0.0 and not _path.is_empty():
		var gap := _path[0] - position
		gap.y = 0.0
		if gap.length() > 0.02:
			rotation.y = lerp_angle(rotation.y, atan2(gap.x, gap.z), 1.0 - exp(-delta * (3.0 + speed() * 2.0)))
		var move := minf(step, gap.length())
		position += gap.normalized() * move
		step -= move
		if gap.length() <= move + 0.001:
			_path.pop_front()
	return _path.is_empty()


# ------------------------------------------------------------------ 보여 주기
## 수레는 줄에 매인 것처럼 끌려온다.
func _pull(_delta: float) -> void:
	var rope := global_position - _cart.global_position
	rope.y = 0.0
	if rope.length() < 0.01:
		rope = global_basis.z * 0.01
	var moved := rope.length() - ROPE
	if moved > 0.0:
		_cart.global_position += rope.normalized() * moved
		for wheel in _wheels:
			wheel.rotate_x(moved / WHEEL)
	_cart.global_position.y = 0.0
	_cart.global_rotation = Vector3(0, atan2(rope.x, rope.z), 0)


func _animate(delta: float) -> void:
	_jelly.step(delta)
	_cart_jelly.step(delta)
	_joy = maxf(0.0, _joy - delta)
	var going := clampf(_speed / 0.8, 0.0, 1.0)
	_phase += delta * (4.0 + _speed * 3.4) * going
	var time := Time.get_ticks_msec() / 1000.0
	# 걸을 때는 뒤뚱거리고, 쉴 때는 숨을 쉰다.
	_body.rotation = Vector3(sin(_phase * 2.0) * 0.035 * going, sin(_phase) * 0.05 * going, sin(_phase) * 0.075 * going)
	_body.position.y = absf(sin(_phase)) * 0.045 * going + absf(sin(_joy * PI * 3.0)) * 0.22
	_body.scale = Vector3(1.0, 1.0 + sin(time * 2.0) * 0.012 * (1.0 - going), 1.0)
