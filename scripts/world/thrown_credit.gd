class_name ThrownCredit
extends Node3D
## 던진 크레딧. 포물선으로 날아가 바닥에서 통통 튀다가 사라진다.
## 던진 사람의 화면에서만 맞았는지 살피고(aim), 나머지 화면에서는 날아가는 모습만 보여 준다.

## 던지는 빠르기(m/s)와, 바라보는 곳보다 위로 던지는 정도(m/s).
const SPEED := 11.5
const LOFT := 1.5
const GRAVITY := 9.8
const LIFE := 3.2
const RADIUS := 0.07
## 손에서 보던 것보다 크게 그려 멀리서도 보이게 한다.
const SIZE := 1.5

var velocity := Vector3.ZERO
## 지나간 선분(from, 방향, 길이)에서 맞은 것이 있는지 알려 주는 함수. 맞았으면 참을 돌려준다.
var aim: Callable

var _coin: MeshInstance3D
var _age := 0.0
var _bounces := 0


static func create(from: Vector3, speed: Vector3, checker := Callable()) -> ThrownCredit:
	var thrown := ThrownCredit.new()
	thrown.position = from
	thrown.velocity = speed
	thrown.aim = checker
	thrown.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	return thrown


## 바라보는 쪽으로 던질 때의 빠르기.
static func launch(way: Vector3) -> Vector3:
	return way * SPEED + Vector3(0, LOFT, 0)


func _ready() -> void:
	_coin = Credit.create(1)
	_coin.scale = Vector3.ONE * SIZE
	add_child(_coin)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > LIFE:
		_vanish()
		return
	velocity.y -= GRAVITY * delta
	var step := velocity * delta
	var from := global_position
	_coin.rotate_object_local(Vector3.RIGHT, delta * (6.0 + velocity.length() * 2.4))
	if step.length() < 0.0005:
		return
	if _bounces == 0 and aim.is_valid() and aim.call(from, step.normalized(), step.length() + RADIUS):
		_ricochet(-step.normalized())
		aim = Callable()
		return
	var query := PhysicsRayQueryParameters3D.create(from, from + step + step.normalized() * RADIUS, 1)
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	if not wall.is_empty() and (wall.normal as Vector3).length() > 0.5:
		_ricochet(wall.normal)
		return
	global_position += step
	if global_position.y < RADIUS:
		global_position.y = RADIUS
		_bounces += 1
		if absf(velocity.y) > 1.0:
			Sfx.play("clink", -4.0 - _bounces * 4.0, 1.0 + _bounces * 0.12)
		velocity = Vector3(velocity.x * 0.6, absf(velocity.y) * 0.45, velocity.z * 0.6)
		if _bounces > 4:
			_vanish()


## 부딪힌 곳에서 힘없이 튕겨 나온다.
func _ricochet(normal: Vector3) -> void:
	velocity = velocity.bounce(normal.normalized()) * 0.28 + Vector3(0, 1.6, 0)
	_bounces += 1
	Sfx.play("clink", -3.0)
	Effects.burst(get_parent(), global_position, Color("fff0b3"), 6, "sparkle", 1.6, 0.12)


func _vanish() -> void:
	set_physics_process(false)
	var tween := create_tween()
	tween.tween_property(_coin, "scale", Vector3.ONE * 0.01, 0.2)
	tween.tween_callback(queue_free)
