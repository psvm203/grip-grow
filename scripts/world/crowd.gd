class_name Crowd
extends Node3D
## 가게를 구경하러 온 인형들. 기계 옆에 서서 구경하다가 인형이 뽑히면 기뻐하고, 이어서 뽑으면 몰려든다.
## 내 화면에서만 움직이고 아무것도 막지 않는다. 가게가 커질수록 많이 온다.

const COUNT: Array[int] = [1, 2, 3, 4, 5, 6]
const FEVER_MORE := 3
## 기계 옆에 서는 자리(기계 기준).
const SPOTS: Array[Vector3] = [Vector3(-1.45, 0, 1.75), Vector3(1.45, 0, 1.75), Vector3(-1.6, 0, 2.7), Vector3(1.6, 0, 2.7)]
## 이만큼(m) 안에서 뽑힌 인형을 알아본다.
const SEE := 6.5
## 다른 구경꾼, 설 자리를 알려 주는 원, 주인공과 떨어지는 거리(m).
const SPACE := 0.8
const PAD_SPACE := 0.95
const FOUNTAIN_SPACE := 1.7
## 주인공 앞의 이 거리(m) 안에 있으면 시선에서 이만큼(m) 옆으로 비켜 준다. 주인공이 빠를수록 멀리서 비킨다.
const DODGE_NEAR := 1.5
const DODGE_SIDE := 1.1
## 뜸하게 외치고 박수친다(초).
const LOUD_REST := 2.5

## 게임 진행을 맡은 main.
var game: Node3D
var visitors: Array[Visitor] = []

var _wait := 3.0
var _loud := 0.0


func _init(owner_game: Node3D) -> void:
	game = owner_game


func _goal() -> int:
	return COUNT[Game.level("shop")] + (FEVER_MORE if Game.in_fever() else 0) if Game.events_enabled and Game.total_dolls > 0 else 0


func _process(delta: float) -> void:
	_loud -= delta
	_wait -= delta
	if _wait <= 0.0 and visitors.size() < _goal():
		_wait = randf_range(0.3, 0.8) if Game.in_fever() else randf_range(2.0, 6.0)
		invite()
	for i in range(visitors.size() - 1, -1, -1):
		var visitor := visitors[i]
		if visitor.gone:
			visitor.queue_free()
			visitors.remove_at(i)
			continue
		visitor.lift = game.lift_at(visitor.position)
		visitor.dodge = _sidestep(visitor)
		visitor.visible = not game.together.in_the_way(visitor.position + visitor.dodged())
		if not visitor.is_idle():
			continue
		if visitor.life <= 0.0:
			visitor.leave(_door())
		elif visitor.stay <= 0.0 or visitor.position.distance_to(game.player.global_position) < SPACE:
			_send(visitor, "")


## 주인공이 걸어가는 앞이거나 주인공의 눈앞을 지나가는 중이면 옆으로 비켜 설 만큼.
func _sidestep(visitor: Visitor) -> Vector3:
	var speed: float = game.player.velocity.length()
	if game.current or speed < 1.0 and visitor.is_idle():
		return Vector3.ZERO
	var ahead: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, game.look_yaw)
	var gap: Vector3 = visitor.position - game.player.global_position
	gap.y = 0.0
	var front := gap.dot(ahead)
	if front < -0.3 or gap.length() > DODGE_NEAR + speed * 0.25:
		return Vector3.ZERO
	var side := gap - ahead * front
	var way := side.normalized() if side.length() > 0.05 else ahead.cross(Vector3.UP)
	return way * maxf(0.0, DODGE_SIDE - side.length())


## 새 구경꾼이 온다.
func invite() -> Visitor:
	var visitor := Visitor.create(_door())
	visitors.append(visitor)
	add_child(visitor)
	_send(visitor, "")
	return visitor


## 통로의 아무 데나. 여기서 뿅 하고 나타나고 사라진다.
func _door() -> Vector3:
	return Vector3(randf_range(-4.0, 9.0), 0, randf_range(-1.2, 1.4))


## 빈자리 가운데 하나로 보낸다. key가 있으면 그 기계 옆으로 보낸다.
func _send(visitor: Visitor, key: String) -> void:
	visitor.stay = randf_range(5.0, 14.0)
	var places: Array[Array] = []
	for name_of: String in game.machines:
		if not key.is_empty() and name_of != key:
			continue
		var machine: Machine = game.machines[name_of]
		for spot in SPOTS:
			var at := machine.to_global(spot)
			at.y = 0.0
			if _is_free(at, visitor):
				places.append([at, machine.global_position])
	# 기계 옆이 붐비면 통로에서 구경한다.
	for i in 6 if key.is_empty() else 0:
		var at := _door()
		if (places.is_empty() or i == 0) and _is_free(at, visitor):
			places.append([at, (game.machines.values().pick_random() as Node3D).global_position])
	if not places.is_empty():
		var chosen: Array = places.pick_random()
		visitor.go(chosen[0], chosen[1])


func _is_free(at: Vector3, visitor: Visitor) -> bool:
	if at.distance_to(game.player.global_position) < PAD_SPACE:
		return false
	for other in visitors:
		if other != visitor and other.goal.distance_to(at) < SPACE:
			return false
	for station: Station in game.stations.values():
		if station.pad_position().distance_to(at) < PAD_SPACE:
			return false
	# 분수대를 뚫고 지나가지 않는다.
	if Game.level("shop") == Shop.FOUNTAIN_LEVEL:
		var from := Vector3(visitor.position.x, 0, visitor.position.z)
		return Geometry3D.get_closest_point_to_segment(Shop.FOUNTAIN, from, at).distance_to(Shop.FOUNTAIN) > FOUNTAIN_SPACE
	return true


## 모두 그 자리에서 춤춘다.
func dance(seconds: float) -> void:
	for visitor in visitors:
		visitor.dance(seconds)


## 모두 그 자리에서 박수친다.
func applaud() -> void:
	for visitor in visitors:
		visitor.cheer(false)


## key 기계에서 인형이 나왔다. 이어서 뽑거나 귀한 인형이면(big) 모두 몰려와 박수친다.
func cheer(key: String, big: bool) -> void:
	if visitors.is_empty() or not game.machines.has(key):
		return
	var at: Vector3 = game.machines[key].global_position
	var seen := visitors.filter(func(visitor: Visitor) -> bool: return big or visitor.position.distance_to(at) < SEE)
	var loud := _loud <= 0.0 and not seen.is_empty()
	if loud:
		_loud = LOUD_REST
	for visitor: Visitor in seen:
		visitor.cheer(loud and visitor == seen[0])
		if big and visitor.is_idle() and visitor.position.distance_to(at) > 3.4:
			_send(visitor, key)
	if big and loud:
		Sfx.play("clap", -2.0 if at.distance_to(game.player.global_position) < SEE else -12.0)
