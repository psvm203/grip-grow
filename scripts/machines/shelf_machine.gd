class_name ShelfMachine
extends Machine
## 선반 위 인형을 뒤로 떨어뜨리는 기계(밀어내기, 사격)의 공통 부분.

class Toy:
	var doll := 0
	## 함께할 때 같은 인형을 가리키는 번호.
	var slot := 0
	var tier := 0
	var x := 0.0
	var z := 0.0
	var vel := Vector2.ZERO
	## 인형이 도는 각도. 돌 때는 yaw_goal을 지나쳐 좌우로 흔들리다가 멈춘다.
	var yaw := 0.0
	var yaw_goal := 0.0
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
## 도는 인형이 흔들리는 빠르기와, 흔들림이 잦아드는 정도.
const SWING := 38.0
const SWING_BRAKE := 1.5
## 떨어지기까지 이만큼(m, rad)도 남지 않은 인형은 휘청거린다.
const BRINK := 0.07
const BRINK_TILT := 0.2
const TIERS := 2
const TIER_GAP := 0.7
## 줄 수에 따른 인형 크기. 줄이 많으면 인형이 작고 가벼워져 더 잘 밀리고, 뒤쪽에 떨어질 자리도 남는다.
const SIZES: Array[float] = [0.31, 0.29, 0.275, 0.26]

var toys: Array[Toy] = []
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
	lines = 1 + Game.level(kind + "_lines")
	size = SIZES[lines - 1]
	radius = size * 0.42
	shelf_back = SHELF_FRONT - 0.13 - lines * radius * 2.0
	for board in _boards:
		board.queue_free()
	_boards.clear()
	var depth := SHELF_FRONT - shelf_back
	for tier in TIERS:
		var board := Toys.box(Vector3(2.04, 0.035, depth), Color("fff7ee"), 0.6)
		board.position = Vector3(0, tier_floor(tier) - 0.018, (SHELF_FRONT + shelf_back) / 2)
		add_child(board)
		_boards.append(board)
		var edge := Toys.box(Vector3(2.04, 0.055, 0.03), Data.MACHINES[kind].color.lightened(0.25), 0.5)
		edge.position = Vector3(0, tier_floor(tier) - 0.018, SHELF_FRONT)
		add_child(edge)
		_boards.append(edge)


## 한 줄에 놓는 인형 수와 인형 사이의 거리.
func columns() -> int:
	return 5


func column_gap() -> float:
	return 0.38


func target_count() -> int:
	return TIERS * columns() * (1 + Game.level(kind + "_lines"))


func tier_floor(tier: int) -> float:
	return 1.08 + tier * TIER_GAP


func column_x(column: int) -> float:
	return (column - (columns() - 1) / 2.0) * column_gap()


func line_z(line: int) -> float:
	return SHELF_FRONT - 0.04 - radius - line * radius * 2.0


func toy_center(toy: Toy) -> Vector3:
	return Vector3(toy.x, tier_floor(toy.tier) + size * 0.48, toy.z)


## 등급과 크기를 함께 따진 무게.
func weight(toy: Toy) -> float:
	return toy.mass() * pow(size / SIZES[0], 3.0)


## 인형 앞을 가리는 다른 인형이 없는지 알려 준다.
func is_front(toy: Toy) -> bool:
	return not standing(toy.tier).any(func(other: Toy) -> bool:
		return other != toy and absf(other.x - toy.x) < radius and other.z > toy.z + 0.01)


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
		toy.spin += ((toy.yaw_goal - toy.yaw) * SWING - toy.spin * SWING_BRAKE) * delta
		toy.yaw += toy.spin * delta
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
			other.vel += normal * (speed * 0.98 - other.vel.dot(normal))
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
		_on_fallen(toy)
		release(doll)


func _on_fallen(_toy: Toy) -> void:
	pass


func dolls_inside() -> Array:
	return standing().map(func(toy: Toy) -> Array: return [toy.doll, toy.node])


## 곧 떨어질 인형이 휘청거리는 정도(0~1).
func brink(toy: Toy) -> float:
	if toy.falling:
		return 0.0
	return clampf(maxf(1.0 - (toy.z - shelf_back) / BRINK, 1.0 - (TOPPLE - toy.tilt_target) / BRINK_TILT), 0.0, 1.0)


func _place(toy: Toy, delta: float) -> void:
	if not is_instance_valid(toy.node) or toy.y > 50.0:
		return
	toy.pop = minf(1.0, toy.pop + delta * 3.5)
	var bounce := ease(toy.pop, 0.35)
	var base := toy.y if toy.falling else tier_floor(toy.tier)
	var turn := Basis(Vector3.UP, toy.yaw)
	var time := Time.get_ticks_msec() / 1000.0 + toy.x * 3.0
	var lean := Basis(Vector3.RIGHT, -toy.tilt - brink(toy) * (0.09 + 0.08 * sin(time * 4.3) + 0.03 * sin(time * 9.7)))
	# 뒤쪽 아래 모서리를 축으로 기운다.
	var pivot := Vector3(0, 0, -radius * 0.7)
	toy.node.basis = (lean * turn).scaled(Vector3.ONE * size * bounce)
	toy.node.position = Vector3(toy.x, base + (1.0 - bounce) * 0.25, toy.z) + pivot - lean * pivot


func _dolls_hop() -> void:
	for toy in standing():
		if toy.pop >= 1.0:
			toy.pop = randf_range(0.6, 0.85)


func refill(instant := false) -> void:
	while toys.size() < target_count():
		var spot := _free_spot()
		if spot == Vector3.INF:
			return
		_add_toy(next_doll(), int(spot.y), spot.x, spot.z).pop = 1.0 if instant else 0.0
		if not instant:
			_refill_wait = 0.2
			return


## 비어 있는 자리 가운데 인형이 가장 적은 층의 뒤쪽 줄부터 고른다. 인형은 위에서 내려오므로 앞이 막혀 있어도 된다. (x, 층, z)
func _free_spot() -> Vector3:
	var best := Vector3.INF
	var best_score := INF
	for tier in TIERS:
		var here := standing(tier)
		if here.size() >= columns() * lines:
			continue
		for column in columns():
			for line in lines:
				var spot := Vector2(column_x(column), line_z(line))
				var blocked := false
				for toy in here:
					if Vector2(toy.x, toy.z).distance_to(spot) < radius * 1.9:
						blocked = true
						break
				if blocked:
					continue
				var score := here.size() * 10.0 - line + randf()
				if score < best_score:
					best_score = score
					best = Vector3(spot.x, tier, spot.y)
	return best


func _add_toy(doll: int, tier: int, x: float, z: float, slot := -1) -> Toy:
	var toy := Toy.new()
	toy.slot = _free_slot() if slot < 0 or _slots().has(slot) else slot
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
		list.append([toy.doll, toy.tier, snappedf(toy.x, 0.0001), snappedf(toy.z, 0.0001), snappedf(toy.yaw_goal, 0.001), snappedf(toy.tilt_target, 0.001), toy.slot])
	return {"dolls": list}


func _load_state(state: Dictionary) -> void:
	for item: Array in state.get("dolls", []):
		if item.size() < 6 or int(item[0]) >= Data.DOLLS.size() or toys.size() >= target_count() or int(item[1]) >= TIERS:
			continue
		var toy := _add_toy(int(item[0]), int(item[1]), item[2], item[3], int(item[6]) if item.size() > 6 else -1)
		_set_rest(toy, item)


## 멈춰 선 인형의 자리와 방향을 저장된 값으로 맞춘다.
func _set_rest(toy: Toy, item: Array) -> void:
	toy.x = clampf(item[2], LEFT, RIGHT)
	toy.z = clampf(item[3], BACK, SHELF_FRONT)
	toy.vel = Vector2.ZERO
	toy.yaw = item[4]
	toy.yaw_goal = item[4]
	toy.spin = 0.0
	toy.tilt = item[5]
	toy.tilt_target = item[5]


# ------------------------------------------------------------------ 함께하기
func settled() -> bool:
	return not busy() and not toys_moving()


func _resume(state: Dictionary) -> void:
	if state.is_empty():
		# 조작하던 사람의 연결이 끊기면 보이던 자리에서 멈춘 것으로 친다.
		for toy in toys:
			toy.vel = Vector2.ZERO
			toy.yaw_goal = toy.yaw
			toy.tilt_target = toy.tilt
			toy.drop = Vector3.ZERO
		return
	var kept := {}
	for toy in toys:
		kept[toy.slot] = toy
	var missing := []
	for item: Array in state.get("dolls", []):
		var toy: Toy = kept.get(int(item[6])) if item.size() > 6 else null
		if toy == null or toy.doll != int(item[0]) or toy.tier != int(item[1]):
			missing.append(item)
			continue
		kept.erase(toy.slot)
		toy.falling = false
		_set_rest(toy, item)
	for slot: int in kept:
		_remove_item(slot)
	_load_state({"dolls": missing})


func _dropping() -> Array[int]:
	var dolls: Array[int] = []
	for toy in toys:
		if toy.falling and toy.y < 50.0:
			dolls.append(toy.doll)
	return dolls


func _slots() -> Array:
	return toys.map(func(toy: Toy) -> int: return toy.slot)


func _toy(slot: int) -> Toy:
	for toy in toys:
		if toy.slot == slot:
			return toy
	return null


## 종류, 층(떨어지는 중이면 +128), 위치 6바이트(mm), 도는 각도와 기운 각도.
func _item_bytes() -> int:
	return 12


func _items(_full: bool) -> Dictionary:
	var items := {}
	for toy in toys:
		if toy.y > 50.0:
			continue
		var data := PackedByteArray()
		data.resize(12)
		data[0] = toy.doll
		data[1] = toy.tier | (128 if toy.falling else 0)
		data.encode_s16(2, roundi(toy.x * 1000.0))
		data.encode_s16(4, roundi((toy.y if toy.falling else 0.0) * 1000.0))
		data.encode_s16(6, roundi(toy.z * 1000.0))
		data.encode_half(8, snappedf(toy.yaw, 0.01))
		data.encode_half(10, snappedf(toy.tilt, 0.01))
		items[toy.slot] = data
	return items


func _read_item(feed: StreamPeerBuffer, slot: int, doll: int) -> Array:
	var place := feed.get_u8()
	var goal := PackedFloat32Array([feed.get_16() / 1000.0, feed.get_16() / 1000.0, feed.get_16() / 1000.0, feed.get_half(), feed.get_half()])
	for i in goal.size():
		if not is_finite(goal[i]):
			goal[i] = 0.0
	var tier := mini(place & 127, TIERS - 1)
	var toy := _toy(slot)
	if toy and (toy.doll != doll or toy.tier != tier):
		_remove_item(slot)
		toy = null
	if toy == null:
		toy = _add_toy(doll, tier, goal[0], goal[2], slot)
		toy.yaw = goal[3]
		toy.tilt = goal[4]
		toy.pop = 0.0 if _ready_to_run else 1.0
	if place & 128 and not toy.falling:
		toy.falling = true
		toy.y = tier_floor(tier)
	return [PackedFloat32Array([toy.x, toy.y, toy.z, toy.yaw, toy.tilt]), goal]


func _move_item(slot: int, from: Variant, to: Variant, weight: float) -> void:
	var toy := _toy(slot)
	if toy == null:
		return
	toy.x = lerpf(from[0], to[0], weight)
	toy.y = lerpf(from[1], to[1], weight)
	toy.z = lerpf(from[2], to[2], weight)
	toy.yaw = lerpf(from[3], to[3], weight)
	toy.tilt = lerpf(from[4], to[4], weight)
	# 따라 보여 주는 동안에도 저장할 때 쓰는 값을 맞춰 둔다.
	toy.yaw_goal = toy.yaw
	toy.tilt_target = toy.tilt


func _remove_item(slot: int) -> void:
	var toy := _toy(slot)
	if toy:
		toys.erase(toy)
		toy.node.queue_free()


func _draw(delta: float) -> void:
	for toy in toys:
		_place(toy, delta)
