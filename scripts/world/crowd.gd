class_name Crowd
extends Node3D
## 가게를 구경하러 온 인형들. 기계 옆에 서서 구경하다가 인형이 뽑히면 기뻐하고, 이어서 뽑으면 몰려든다.
## 내 화면에서만 움직이고 아무것도 막지 않는다. 가게가 커질수록 많이 온다.

const COUNT: Array[int] = [1, 2, 3, 4, 5, 6]
const FEVER_MORE := 3
## 기계 옆에 서는 자리(기계 기준).
const SPOTS: Array[Vector3] = [Vector3(-1.45, 0, 1.75), Vector3(1.45, 0, 1.75), Vector3(-1.6, 0, 2.7), Vector3(1.6, 0, 2.7)]
## 기계 양옆의 틈. 기계를 확대해도 유리 너머로 보인다. 앞쪽(DOORSTEP)으로 돌아 들어간다.
const SIDES: Array[Vector3] = [Vector3(-1.55, 0, 0.55), Vector3(1.55, 0, 0.55), Vector3(-1.55, 0, -0.35), Vector3(1.55, 0, -0.35)]
const DOORSTEP := 2.2
## 틈에 서려면 다른 설비와 떨어져야 하는 거리(m): [좌우, 앞뒤]
const ROOM: Array[float] = [1.4, 1.1]
## 구경꾼이 바라보는 곳(기계 기준). 얼굴이 보이게 기계보다 조금 앞을 본다.
const LOOK_AT := Vector3(0, 0, 1.3)
## 내가 하는 기계로 옮겨 올 확률과, 시작하자마자 달려오는 인원.
const FOLLOW := 0.7
const GATHER := 2
const GATHER_RUSH := 1.9
## 기계 옆 틈에 선 구경꾼은 기계에서 이 거리(m) 안에 있다.
const BESIDE := 2.0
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
const SIGH_REST := 9.0

## 게임 진행을 맡은 main.
var game: Node3D
var visitors: Array[Visitor] = []

var _wait := 3.0
var _loud := 0.0
var _sigh := 0.0


func _init(owner_game: Node3D) -> void:
	game = owner_game


func _goal() -> int:
	return COUNT[Game.level("shop")] + (FEVER_MORE if Game.in_fever() else 0) if Game.events_enabled and Game.total_dolls > 0 else 0


func _process(delta: float) -> void:
	_loud -= delta
	_sigh -= delta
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
			# 내가 하는 기계 옆에 이미 섰으면 그대로 지켜본다.
			if game.current and _is_beside(visitor, game.current.global_position):
				visitor.stay = randf_range(5.0, 14.0)
			else:
				_send(visitor, game.current.key if game.current and randf() < FOLLOW else "")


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
		var facing := machine.to_global(LOOK_AT)
		for spot in SIDES:
			var step := _floor(machine.to_global(Vector3(spot.x, 0, DOORSTEP)))
			var at := _floor(machine.to_global(spot))
			if _is_gap(at) and _is_free(at, visitor, [step]):
				places.append([at, facing, [step] as Array[Vector3]])
		# 내가 하는 기계라면 내 눈에 보이는 양옆을 앞에서부터 고르게 채운다.
		if not key.is_empty() and not places.is_empty():
			places.resize(1)
			break
		for spot in SPOTS:
			var at := _floor(machine.to_global(spot))
			if _is_free(at, visitor):
				places.append([at, facing, [] as Array[Vector3]])
	# 기계 옆이 붐비면 통로에서 구경한다.
	for i in 6 if key.is_empty() else 0:
		var at := _door()
		if (places.is_empty() or i == 0) and _is_free(at, visitor):
			places.append([at, (game.machines.values().pick_random() as Node3D).global_position, [] as Array[Vector3]])
	if not places.is_empty():
		var chosen: Array = places.pick_random()
		visitor.go(chosen[0], chosen[1], chosen[2])


static func _floor(at: Vector3) -> Vector3:
	return Vector3(at.x, 0, at.z)


## 다른 설비나 벽에 끼지 않고 설 수 있는 틈인지 알려 준다.
func _is_gap(at: Vector3) -> bool:
	if not Shop.bounds(Game.level("shop")).grow(-0.5).has_point(Vector2(at.x, at.z)):
		return false
	return game.stations.values().all(func(station: Station) -> bool:
		var place := station.to_local(at)
		return absf(place.x) >= ROOM[0] or absf(place.z) >= ROOM[1])


func _is_free(at: Vector3, visitor: Visitor, doorstep: Array[Vector3] = []) -> bool:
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
		var path := visitor.route(at, doorstep)
		for i in path.size() - 1:
			if Geometry3D.get_closest_point_to_segment(Shop.FOUNTAIN, path[i], path[i + 1]).distance_to(Shop.FOUNTAIN) <= FOUNTAIN_SPACE:
				return false
	return true


## 대표로 말할 구경꾼. 기계를 확대한 동안에는 화면에 보이는 양옆의 구경꾼만 말한다.
func _speaker(seen: Array) -> Visitor:
	for visitor: Visitor in seen:
		if game.current == null or _is_beside(visitor, game.current.global_position):
			return visitor
	return null


func _is_beside(visitor: Visitor, machine_at: Vector3) -> bool:
	return not visitor.way_out.is_empty() and visitor.position.distance_to(machine_at) < BESIDE


## key 기계를 시작했다. 가까이 있던 구경꾼이 옆으로 와서 들여다본다.
func gather(key: String) -> void:
	if not game.machines.has(key):
		return
	var at: Vector3 = game.machines[key].global_position
	var idle := visitors.filter(func(visitor: Visitor) -> bool: return visitor.is_idle() and not _is_beside(visitor, at))
	idle.sort_custom(func(a: Visitor, b: Visitor) -> bool: return a.position.distance_to(at) < b.position.distance_to(at))
	for visitor: Visitor in idle.slice(0, GATHER):
		_send(visitor, key)
		visitor.rush = GATHER_RUSH


## key 기계에서 아무것도 뽑지 못했다. 옆에서 보던 구경꾼이 가끔 함께 아쉬워한다.
func sigh(key: String) -> void:
	if _sigh > 0.0 or not game.machines.has(key):
		return
	var at: Vector3 = game.machines[key].global_position
	var seen := visitors.filter(func(visitor: Visitor) -> bool: return visitor.is_idle() and visitor.position.distance_to(at) < SEE / 2.0)
	if seen.is_empty():
		return
	_sigh = SIGH_REST
	var speaker := _speaker(seen)
	for visitor: Visitor in seen:
		visitor.sigh(visitor == speaker)
	Sfx.play("talk", -4.0, 0.7)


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
	var speaker := _speaker(seen)
	for visitor: Visitor in seen:
		visitor.cheer(loud and visitor == speaker)
		if big and visitor.is_idle() and visitor.position.distance_to(at) > 3.4:
			_send(visitor, key)
	if big and loud:
		Sfx.play("clap", -2.0 if at.distance_to(game.player.global_position) < SEE else -12.0)
