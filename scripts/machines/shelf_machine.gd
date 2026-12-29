class_name ShelfMachine
extends Machine
## 선반 위 인형을 뒤로 떨어뜨리는 기계(밀어내기, 사격)의 공통 부분.

class Toy:
	var doll := 0
	var tier := 0
	var x := 0.0
	var z := 0.0
	var vel := Vector2.ZERO
	var yaw := 0.0
	var spin := 0.0
	var tilt := 0.0
	var tilt_target := 0.0
	var falling := false
	var drop := Vector3.ZERO
	var y := 0.0
	var node: MeshInstance3D
	var pop := 1.0

	func mass() -> float:
		return Data.GRADE_MASS[Data.DOLLS[doll].grade]


const SHELF_FRONT := 0.42
const TOPPLE := 0.62
## 인형 수에 따른 [층, 칸, 줄]
const LAYOUTS := {10: [2, 5, 1], 20: [2, 5, 2], 50: [5, 5, 2], 100: [5, 5, 4]}
const COLUMN_GAP := 0.38

var toys: Array[Toy] = []
var tiers := 2
var lines := 1
var size := 0.31
var radius := 0.13
var shelf_back := 0.0

var _boards: Array[Node3D] = []
var _refill_wait := 0.0


func _build() -> void:
	_build_shelf()
	_build_tool()


func _build_tool() -> void:
	pass


func _build_shelf() -> void:
	var layout: Array = LAYOUTS[target_count()]
	tiers = layout[0]
	lines = layout[2]
	size = 0.31 if tiers == 2 else 0.25
	radius = size * 0.42
	shelf_back = SHELF_FRONT - 0.13 - lines * radius * 2.0
	for board in _boards:
		board.queue_free()
	_boards.clear()
	var depth := SHELF_FRONT - shelf_back
	for tier in tiers:
		var board := Toys.box(Vector3(2.04, 0.035, depth), Color("fff7ee"), 0.6)
		board.position = Vector3(0, tier_floor(tier) - 0.018, (SHELF_FRONT + shelf_back) / 2)
		add_child(board)
		_boards.append(board)
		var edge := Toys.box(Vector3(2.04, 0.055, 0.03), Data.MACHINES[kind].color.lightened(0.25), 0.5)
		edge.position = Vector3(0, tier_floor(tier) - 0.018, SHELF_FRONT)
		add_child(edge)
		_boards.append(edge)


func tier_gap() -> float:
	return 0.7 if tiers == 2 else 0.303


func tier_floor(tier: int) -> float:
	return (1.08 if tiers == 2 else 0.985) + tier * tier_gap()


func column_x(column: int) -> float:
	return (column - 2) * COLUMN_GAP


func line_z(line: int) -> float:
	return SHELF_FRONT - 0.04 - radius - line * radius * 2.0


func toy_center(toy: Toy) -> Vector3:
	return Vector3(toy.x, tier_floor(toy.tier) + size * 0.48, toy.z)


func standing(tier := -1) -> Array[Toy]:
	return toys.filter(func(toy: Toy) -> bool: return not toy.falling and (tier < 0 or toy.tier == tier))


func _step(delta: float) -> void:
	_refill_wait -= delta
	if _refill_wait <= 0.0:
		refill()
	_step_tool(delta)
	_step_toys(delta)


func _step_tool(_delta: float) -> void:
	pass


func toys_moving() -> bool:
	return toys.any(func(toy: Toy) -> bool: return toy.falling or toy.vel.length_squared() > 0.0005)


## 거리만큼 미끄러지게 하는 처음 속도(감속도 4 m/s²).
static func slide_speed(distance: float) -> float:
	return sqrt(2.0 * 4.0 * maxf(0.0, distance))


func _step_toys(delta: float) -> void:
	for toy in toys:
		if toy.falling:
			_step_falling(toy, delta)
			continue
		if toy.vel != Vector2.ZERO:
			toy.x += toy.vel.x * delta
			toy.z += toy.vel.y * delta
			toy.vel = toy.vel.move_toward(Vector2.ZERO, 4.0 * delta)
			_push_neighbors(toy, 0)
		toy.x = clampf(toy.x, LEFT + radius, RIGHT - radius)
		toy.z = minf(toy.z, SHELF_FRONT - 0.02)
		toy.yaw += toy.spin * delta
		toy.spin = move_toward(toy.spin, 0.0, 6.0 * delta)
		toy.tilt = lerpf(toy.tilt, toy.tilt_target, minf(1.0, delta * 9.0))
		if toy.z < shelf_back or toy.tilt_target >= TOPPLE:
			_start_fall(toy)
	for toy in toys:
		_place(toy, delta)


## 겹친 인형을 밀어낸다. 뒤에 줄지어 선 인형도 함께 밀린다.
func _push_neighbors(toy: Toy, depth: int) -> void:
	if depth > 5:
		return
	for other in toys:
		if other == toy or other.falling or other.tier != toy.tier:
			continue
		var gap := Vector2(other.x - toy.x, other.z - toy.z)
		var distance := gap.length()
		var overlap := radius * 1.96 - distance
		if overlap <= 0.0:
			continue
		var normal := gap / distance if distance > 0.001 else Vector2(0, -1)
		if normal.y > 0.3:
			# 앞쪽 인형은 밀리지 않고 자신이 멈춘다.
			toy.x -= normal.x * overlap
			toy.z -= normal.y * overlap
			continue
		other.x += normal.x * overlap
		other.z += normal.y * overlap
		var speed := toy.vel.dot(normal)
		if speed > other.vel.dot(normal):
			other.vel += normal * (speed * 0.94 - other.vel.dot(normal))
		_push_neighbors(other, depth + 1)


func _start_fall(toy: Toy) -> void:
	toy.falling = true
	toy.y = tier_floor(toy.tier)
	# 앞줄에서 넘어진 인형은 뒷줄을 뛰어넘어 떨어진다.
	var travel := maxf(0.0, toy.z - shelf_back) + 0.16
	var hop := 1.2 + travel * 1.1 if toy.z > shelf_back + 0.05 else 0.35
	var time := 2.0 * hop / 9.0 + 0.12
	toy.drop = Vector3(0, hop, -travel / time)
	sound.emit("tip")


func _step_falling(toy: Toy, delta: float) -> void:
	toy.drop.y -= 9.0 * delta
	toy.y += toy.drop.y * delta
	toy.z = maxf(BACK + 0.1, toy.z + toy.drop.z * delta)
	toy.tilt += 6.5 * delta
	if toy.y < 0.75:
		var doll := toy.doll
		toy.node.queue_free()
		toys.erase.call_deferred(toy)
		toy.y = 99.0
		toy.drop = Vector3.ZERO
		_refill_wait = maxf(_refill_wait, 0.4)
		_on_fallen()
		release(doll)


func _on_fallen() -> void:
	pass


func _place(toy: Toy, delta: float) -> void:
	if not is_instance_valid(toy.node) or toy.y > 50.0:
		return
	toy.pop = minf(1.0, toy.pop + delta * 3.5)
	var bounce := ease(toy.pop, 0.35)
	var base := toy.y if toy.falling else tier_floor(toy.tier)
	var turn := Basis(Vector3.UP, toy.yaw)
	var lean := Basis(Vector3.RIGHT, -toy.tilt)
	# 뒤쪽 아래 모서리를 축으로 기운다.
	var pivot := Vector3(0, 0, -radius * 0.7)
	toy.node.basis = (lean * turn).scaled(Vector3.ONE * size * bounce)
	toy.node.position = Vector3(toy.x, base + (1.0 - bounce) * 0.25, toy.z) + pivot - lean * pivot


func refill(instant := false) -> void:
	while toys.size() < target_count():
		var spot := _free_spot()
		if spot == Vector3.INF:
			return
		_add_toy(Game.roll_doll(kind), int(spot.y), spot.x, spot.z).pop = 1.0 if instant else 0.0
		if not instant:
			_refill_wait = 0.2
			return


## 비어 있는 자리 가운데 인형이 가장 적은 층의 뒤쪽 줄부터 고른다. (x, 층, z)
func _free_spot() -> Vector3:
	var best := Vector3.INF
	var best_score := INF
	for tier in tiers:
		var here := standing(tier)
		if here.size() >= 5 * lines:
			continue
		for column in 5:
			for line in lines:
				var spot := Vector2(column_x(column), line_z(line))
				var blocked := false
				for toy in here:
					if Vector2(toy.x, toy.z).distance_to(spot) < radius * 1.9 or (absf(toy.x - spot.x) < radius and toy.z > spot.y and line > 0):
						blocked = true
						break
				if blocked:
					continue
				var score := here.size() * 10.0 - line + randf()
				if score < best_score:
					best_score = score
					best = Vector3(spot.x, tier, spot.y)
	return best


func _add_toy(doll: int, tier: int, x: float, z: float) -> Toy:
	var toy := Toy.new()
	toy.doll = doll
	toy.tier = tier
	toy.x = x
	toy.z = z
	toy.node = Toys.doll(doll, size)
	add_child(toy.node)
	toys.append(toy)
	return toy


func _layout_changed() -> void:
	# 선반이 바뀌어도 떨어지기까지 남은 거리는 그대로 둔다.
	var old_back := shelf_back
	var old_radius := radius
	_build_shelf()
	for toy in toys:
		if toy.falling:
			continue
		var remain := (toy.z - old_back) / (old_radius * 2.0)
		toy.z = shelf_back + remain * radius * 2.0


func _save_state() -> Dictionary:
	var list := []
	for toy in standing():
		list.append([toy.doll, toy.tier, snappedf(toy.x, 0.0001), snappedf(toy.z, 0.0001), snappedf(toy.yaw, 0.001), snappedf(toy.tilt_target, 0.001)])
	return {"dolls": list}


func _load_state(state: Dictionary) -> void:
	for item: Array in state.get("dolls", []):
		if item.size() < 6 or int(item[0]) >= Data.DOLLS.size() or toys.size() >= target_count() or int(item[1]) >= tiers:
			continue
		var toy := _add_toy(int(item[0]), int(item[1]), item[2], item[3])
		toy.yaw = item[4]
		toy.tilt = item[5]
		toy.tilt_target = item[5]
