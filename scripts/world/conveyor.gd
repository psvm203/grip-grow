class_name Conveyor
extends Node3D
## 뽑은 인형을 판매대로 나르는 벨트.

signal arrived(doll: int, at: Vector3)

const HEIGHT := 0.14
const GAP := 0.32

var points: PackedVector3Array = []
## Game.trays에 벨트 위 인형을 저장하는 이름.
var key := ""
var total := 0.0

var _items: Array[Dictionary] = []


func setup(path: PackedVector3Array, save_key: String) -> void:
	points = path
	key = save_key
	total = 0.0
	for i in path.size() - 1:
		var from := path[i]
		var to := path[i + 1]
		var length := from.distance_to(to)
		var belt := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(0.56, length + 0.5)
		belt.mesh = plane
		var material := ShaderMaterial.new()
		material.shader = load("res://shaders/belt.gdshader")
		material.set_shader_parameter("length_m", length + 0.5)
		material.set_shader_parameter("speed", Data.BELT_SPEED)
		belt.material_override = material
		belt.position = (from + to) / 2.0 + Vector3(0, HEIGHT + 0.001 * i, 0)
		var way := (to - from).normalized()
		belt.rotation.y = atan2(way.x, way.z)
		add_child(belt)
		for side in [-1.0, 1.0]:
			var rail := Toys.box(Vector3(0.07, HEIGHT + 0.05, length + 0.6), Color("c5bbe0"), 0.6)
			rail.position = (from + to) / 2.0 + Vector3(0, (HEIGHT + 0.05) / 2.0, 0) + belt.basis.x * side * 0.31
			rail.rotation.y = belt.rotation.y
			add_child(rail)
		total += length
	for doll: int in Game.trays.get(key, []):
		_add(doll, minf(total - 0.1, _items.size() * GAP))
	Game.trays[key] = []
	Game.saving.connect(_store)


func _store() -> void:
	Game.trays[key] = _items.map(func(item: Dictionary) -> int: return item.doll)


func _exit_tree() -> void:
	_store()


func point_at(distance: float) -> Vector3:
	for i in points.size() - 1:
		var length := points[i].distance_to(points[i + 1])
		if distance <= length or i == points.size() - 2:
			return points[i].lerp(points[i + 1], clampf(distance / length, 0.0, 1.0)) + Vector3(0, HEIGHT, 0)
		distance -= length
	return points[-1]


## 첫 구간(기계 앞 직선) 위의 x 좌표를 벨트 거리로 바꾼다.
func entry_for(x: float) -> float:
	return clampf(x - points[0].x, 0.0, points[0].distance_to(points[1]))


## 이 자리가 벨트 위인지 알려 준다.
func covers(at: Vector3) -> bool:
	for i in points.size() - 1:
		if Geometry3D.get_closest_point_to_segment(at, points[i], points[i + 1]).distance_to(at) < 0.42:
			return true
	return false


func is_free(distance: float) -> bool:
	for item in _items:
		if absf(item.at - distance) < GAP:
			return false
	return true


func put(doll: int, from: Vector3, distance: float) -> void:
	_add(doll, distance)
	var item := _items[-1]
	item.from = to_local(from)
	item.blend = 0.0


func _add(doll: int, distance: float) -> void:
	var toy := Toys.doll(doll, 0.3)
	add_child(toy)
	_items.append({"doll": doll, "at": distance, "node": toy, "from": Vector3.ZERO, "blend": 1.0})


## 벨트 위의 인형: [종류, 벨트를 따라 움직인 거리]
func items() -> Array:
	return _items.map(func(item: Dictionary) -> Array: return [item.doll, item.at])


func set_items(list: Array) -> void:
	for item in _items:
		(item.node as Node3D).queue_free()
	_items.clear()
	for item: Array in list:
		_add(item[0], item[1])


func _process(delta: float) -> void:
	var step := Data.BELT_SPEED * delta
	for item: Dictionary in _items.duplicate():
		item.at += step
		item.blend = minf(1.0, item.blend + delta * 4.0)
		var node: Node3D = item.node
		var spot := point_at(item.at)
		node.position = (item.from as Vector3).lerp(spot, item.blend) + Vector3(0, sin(item.blend * PI) * 0.35, 0)
		if item.at >= total:
			_items.erase(item)
			node.queue_free()
			arrived.emit(item.doll, to_global(spot))
