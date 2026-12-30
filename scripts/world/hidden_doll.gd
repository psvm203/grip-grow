class_name HiddenDoll
extends Node3D
## 숨바꼭질하는 인형. 소품 뒤에 숨어 킥킥 웃으며 고개를 내밀었다 숨고, 클릭하면 들켜서 뛰어나온다.

const SIZE := 0.62
const REACH := 6.0
## 고개를 한 번 내밀었다 숨는 데 걸리는 시간(초)과, 그 가운데 고개를 내밀고 있는 비율.
const CYCLE := 3.2
const PEEK := 0.5
## 이보다 멀면 웃음소리가 거의 들리지 않는다.
const EAR := 16.0
## 숨지 않는 소품. 가늘거나 구석에 있어 찾기 어렵다.
const BARE := ["lamp_post", "rocket"]
## 높거나 가는 소품에서는 위가 아니라 옆으로 고개를 내민다.
const SLIM := ["mannequin", "pencils", "balloon_cart", "fountain"]

var id := 0
var leaving := false
## 웃음소리를 들을 사람의 위치.
var ear := Vector3.ZERO

var _toy := {}
var _body: MeshInstance3D
var _spot := AABB()
var _age := 0.0
var _laughs := 0
var _up := 0.0
var _tween: Tween


static func create(info: Dictionary, shop: Shop) -> HiddenDoll:
	var hidden := HiddenDoll.new()
	hidden.id = int(info.id)
	var places := shop.toys.filter(func(toy: Dictionary) -> bool: return not BARE.has(toy.kind))
	hidden._toy = places[mini(int(float(info.spot) * places.size()), places.size() - 1)]
	hidden._body = Toys.doll(int(info.doll), SIZE)
	return hidden


func _ready() -> void:
	add_child(_body)
	var node: Node3D = _toy.node
	_spot = node.transform * (_toy.box as AABB)
	# 벽을 등지고 선 소품의 뒤쪽에서 가게 안을 바라본다.
	var room := Shop.bounds(Game.level("shop"))
	var middle := _spot.get_center()
	var front := Vector3(-signf(middle.x - room.get_center().x), 0, 0) if absf(middle.z) < 5.0 else Vector3(0, 0, -signf(middle.z))
	position = Vector3(middle.x, 0, middle.z) - front * _spot.size * 0.22
	rotation.y = atan2(front.x, front.z)
	_place()


## 소품의 맨 위나 옆으로 고개를 내민다.
func _place() -> void:
	if SLIM.has(_toy.kind):
		var side := (absf(_spot.size.dot(global_basis.x)) * 0.5 + SIZE * 0.3) * _up
		_body.position = Vector3(side, absf(sin(_age * 5.0)) * 0.06 * _up, 0)
		_body.rotation = Vector3(0, sin(_age * 1.7) * 0.25, -0.28 * _up)
		return
	_body.position = Vector3(sin(_age * 2.2) * 0.05, _spot.end.y - SIZE * lerpf(1.15, 0.42, _up), 0)
	_body.rotation = Vector3(0, sin(_age * 1.7) * 0.25, sin(_age * 5.0) * 0.12 * _up)


func _process(delta: float) -> void:
	if leaving:
		return
	_age += delta
	var turn := fposmod(_age, CYCLE) / CYCLE
	_up = smoothstep(0.0, 0.12, turn) * smoothstep(PEEK + 0.12, PEEK, turn)
	_place()
	if int(_age / CYCLE) >= _laughs:
		_laughs += 1
		_toy.jelly.kick(1.0)
		var far := global_position.distance_to(ear)
		if far < EAR:
			Sfx.play("giggle", -far, randf_range(0.94, 1.08))


## from에서 way 쪽을 볼 때 숨은 인형이나 그 소품을 바라보고 있는지.
func is_aimed(from: Vector3, way: Vector3) -> bool:
	if leaving:
		return false
	var head := AABB(_body.position + Vector3(-0.4, 0, -0.35) * SIZE, Vector3(0.8, 1.0, 0.7) * SIZE)
	return minf(Shop.aim_gap(self, head, from, way), Shop.aim_gap(_toy.node, _toy.box, from, way)) < REACH


## 들켜서 소품 위로 뛰어나온다. 사라지려던 참이어도 뛰어나온다. goal이 있으면 그리로 날아가 안긴다.
func jump_out(goal: Callable) -> void:
	leaving = true
	if _tween:
		_tween.kill()
	var out := global_basis.z * 0.9
	var from := _body.position
	var top := from + global_basis.inverse() * out + Vector3(0, 0.55, 0)
	Effects.burst(get_parent(), _body.global_position + Vector3(0, SIZE * 0.6, 0), Color("ffe28a"), 22, "sparkle", 3.0, 0.2)
	Effects.burst(get_parent(), _body.global_position + Vector3(0, SIZE * 0.6, 0), Color.WHITE, 8, "heart", 2.2, 0.18)
	_toy.jelly.kick(3.0)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		_body.position = from.lerp(top, t) + Vector3(0, sin(t * PI) * 0.35, 0)
		_body.rotation = Vector3(0, t * TAU, 0), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(0.35)
	if goal.is_valid():
		tween.tween_callback(func() -> void: Effects.fly(_body, goal, 0.45, 0.3, queue_free, TAU))
	else:
		tween.tween_property(_body, "scale", Vector3.ONE * 0.01, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween.tween_callback(queue_free)


## 아무도 찾지 못하면 슬그머니 사라진다.
func leave() -> void:
	leaving = true
	_tween = create_tween()
	_tween.tween_property(_body, "scale", Vector3.ONE * 0.01, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_tween.tween_callback(queue_free)
