class_name GunMachine
extends ShelfMachine
## 사격: 코르크 총으로 선반 위 인형을 맞혀 떨어뜨린다. 동전 1개로 여러 발을 빠르게 쏘고, 다 쏘면 한꺼번에 장전한다.

const GRAVITY := 9.8
## 총구의 [높이, 깊이]. 점원은 키가 작아 총을 조작판 가까이 낮춰 든다.
const MUZZLE := Vector2(1.45, 1.75)
const CLERK_MUZZLE := Vector2(1.2, 1.42)
## 한 발을 쏘고 다음 발을 쏠 수 있을 때까지의 시간(초).
const COCK := 0.28

var aim := Vector2(0.0, 1.6)
var ammo := 0
var corks: Array[Dictionary] = []

## 다음 발을 쏠 수 있을 때까지 남은 시간과, 코르크를 다 써서 장전하는 중인지.
var _reload := 0.0
var _loading := false
var _settle := 0.0
var _time := 0.0
var _in_attempt := false
var _gun: Node3D
var _cross: Node3D
var _recoil := 0.0
## 지금까지 쏜 횟수(0~255에서 돈다)와, 따라 보여 줄 때 겨누는 곳.
var _shots := -1
var _point := Vector2(0.0, 1.6)


func _build_tool() -> void:
	_gun = Node3D.new()
	_gun.add_child(Toys.make("machines/gun", 1.0))
	add_child(_gun)
	_cross = Node3D.new()
	add_child(_cross)
	var material := StandardMaterial3D.new()
	material.albedo_texture = load("res://assets/kenney/sprites/crosshair.png")
	material.albedo_color = Color("ff5f7f")
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.24, 0.24)
	var sight := MeshInstance3D.new()
	sight.mesh = quad
	sight.material_override = material
	sight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cross.add_child(sight)


func cork_total() -> int:
	return Data.CORK_COUNT[Game.level("gun_count")]


func cork_speed() -> float:
	return 7.5 * Game.boost("gun_power")


func cork_radius() -> float:
	return 0.03 * Game.boost("gun_size")


## 다 쏜 코르크를 모두 다시 채우는 시간.
func reload_time() -> float:
	return 3.0 * Game.boost("gun_reload")


func sway_size() -> float:
	return 0.1 * Game.boost("gun_steady")


func shot_power() -> float:
	return Game.boost("gun_power")


func busy() -> bool:
	return _in_attempt


## 흔들림을 포함해 실제로 겨누고 있는 곳(선반 앞면 기준).
func sight() -> Vector2:
	var sway := Vector2(sin(_time * 1.7) + 0.6 * sin(_time * 3.1 + 1.0), cos(_time * 1.3 + 0.5) + 0.6 * sin(_time * 2.7))
	return aim + sway * sway_size() * 0.7


func muzzle() -> Vector2:
	return CLERK_MUZZLE if on_shift else MUZZLE


## 선반 앞면까지 날아가는 시간과 그동안 내려가는 거리.
func flight_time() -> float:
	return (muzzle().y - SHELF_FRONT) / cork_speed()


func drop_amount(extra := 0.0) -> float:
	var time := flight_time() + extra / cork_speed()
	return 0.5 * GRAVITY * time * time


func _step_tool(delta: float) -> void:
	_time += delta
	_reload = maxf(0.0, _reload - delta * Game.rush())
	if _loading and _reload <= 0.0:
		_loading = false
		sound.emit("spring")
	_recoil = move_toward(_recoil, 0.0, delta * 4.0)
	if input_aiming:
		aim = aim.lerp(input_aim, minf(1.0, delta * 16.0))
	aim += Vector2(input_move.x, -input_move.y) * 0.85 * delta
	aim = aim.clamp(Vector2(-1.05, 0.9), Vector2(1.05, 2.75))
	if input_fire and _reload <= 0.0:
		_shoot()
	_step_corks(delta)
	if _in_attempt and ammo == 0 and corks.is_empty() and not toys_moving():
		_settle -= delta
		if _settle <= 0.0:
			_in_attempt = false
			finish_attempt()
	else:
		_settle = 0.25
	_draw_gun(sight())


func _draw_gun(point: Vector2) -> void:
	_cross.position = Vector3(point.x, point.y, SHELF_FRONT + 0.03)
	_cross.visible = played
	_cross.scale = Vector3.ONE * (1.0 + _reload / (reload_time() if _loading else COCK) * 0.6)
	# 사람은 오른쪽 아래에서, 점원은 몸의 왼쪽에서 겨눈다.
	_gun.position = Vector3(point.x * 0.35 + (-0.12 if on_shift else 0.12), muzzle().x - 0.08, muzzle().y - 0.05 + _recoil * 0.1)
	_gun.look_at_from_position(to_global(_gun.position), to_global(Vector3(point.x, point.y, SHELF_FRONT)))


func _shoot() -> void:
	if ammo <= 0:
		if _in_attempt or not pay():
			return
		_in_attempt = true
		ammo = cork_total()
	ammo -= 1
	_loading = ammo == 0
	_reload = reload_time() if _loading else COCK
	_shots = (_shots + 1) % 256
	_fire(sight())
	sound.emit("shoot")


func _fire(point: Vector2) -> void:
	_recoil = 1.0
	var start := Vector3(point.x * 0.35, muzzle().x, muzzle().y)
	var time := flight_time()
	var node := Toys.make("machines/cork", cork_radius() / 0.03)
	node.position = start
	add_child(node)
	corks.append({
		"node": node, "at": start, "power": 1.0, "bounced": false,
		"vel": Vector3((point.x - start.x) / time, (point.y - start.y) / time, -cork_speed()), "dead": 0.0,
	})


func _step_corks(delta: float) -> void:
	for cork: Dictionary in corks.duplicate():
		if cork.dead > 0.0:
			cork.dead -= delta
			cork.vel.y -= GRAVITY * delta
			cork.at += cork.vel * delta
			(cork.node as Node3D).position = cork.at
			(cork.node as Node3D).rotation.x += 12.0 * delta
			if cork.dead <= 0.0:
				(cork.node as Node3D).queue_free()
				corks.erase(cork)
			continue
		# 빠른 코르크가 인형을 뚫고 지나가지 않도록 나누어 계산한다.
		var steps := ceili(cork.vel.length() * delta / 0.04)
		for i in steps:
			var part := delta / steps
			cork.vel.y -= GRAVITY * part
			cork.at += cork.vel * part
			if _hit_something(cork):
				break
		(cork.node as Node3D).position = cork.at


func _hit_something(cork: Dictionary) -> bool:
	var at: Vector3 = cork.at
	var reach := cork_radius()
	var hits: Array[Toy] = []
	for toy in standing():
		var gap := at - toy_center(toy)
		if absf(gap.z) < radius * 0.8 and pow(gap.x / (radius + reach), 2.0) + pow(gap.y / (size * 0.5 + reach), 2.0) < 1.0:
			hits.append(toy)
	if not hits.is_empty():
		# 따라 보여 주는 코르크는 튕기기만 하고, 인형은 받은 모습대로 움직인다.
		if not mirror:
			for toy in hits:
				_strike(toy, at, cork.power)
		sound.emit("hit")
		impact.emit(at, 0.8 if at.y > toy_center(hits[0]).y + size * 0.05 else 0.4, Color("ffe9a0"))
		if not cork.bounced and Game.level("gun_bounce") > 0:
			cork.bounced = true
			if _bounce(cork, hits):
				return true
		_kill(cork, Vector3(randf_range(-0.6, 0.6), 1.2, 1.6))
		return true
	if at.z < SHELF_FRONT + 0.02 and at.z > shelf_back:
		for tier in TIERS:
			if absf(at.y - (tier_floor(tier) - 0.018)) < 0.018 + reach * 0.7:
				sound.emit("clunk")
				_kill(cork, Vector3(randf_range(-0.3, 0.3), 0.8, 1.2))
				return true
	if at.z < BACK + 0.05 or at.y < 0.8 or absf(at.x) > 1.2:
		_kill(cork, Vector3(0, 0.2, 0.3))
		return true
	return false


func _kill(cork: Dictionary, bounce: Vector3) -> void:
	cork.dead = 0.45
	cork.vel = bounce


func _strike(toy: Toy, at: Vector3, power: float) -> void:
	var center := toy_center(toy)
	var rel := clampf((at.y - center.y) / (size * 0.5), -1.0, 1.0)
	var side := clampf((at.x - center.x) / (radius + cork_radius()), -1.0, 1.0)
	var force := shot_power() * power * (1.0 - 0.45 * absf(side)) / weight(toy)
	toy.yaw_goal += side * 0.7 * power
	if rel > 0.1:
		# 윗부분: 크게 기운다.
		trick("head_gun")
		toy.tilt_target += 0.265 * force * (0.35 + rel)
		toy.vel += Vector2(-side * 0.1, -1.0) * slide_speed(0.025 * force)
	else:
		# 아랫부분: 조금 밀린다.
		toy.tilt_target += 0.037 * force
		toy.vel += Vector2(-side * 0.2, -1.0) * slide_speed(0.092 * force)
	if toy.tilt_target >= TOPPLE:
		message.emit("명중!", Color("9c82ea"))


## 맞힌 코르크를 가장 가까운 다른 인형으로 한 번 튕긴다.
func _bounce(cork: Dictionary, skip: Array[Toy]) -> bool:
	var target: Toy = null
	var nearest := 0.95
	for toy in standing():
		if skip.has(toy) or toy.tilt_target >= TOPPLE:
			continue
		var distance := toy_center(toy).distance_to(cork.at)
		if distance < nearest:
			nearest = distance
			target = toy
	if target == null:
		return false
	var goal := toy_center(target) + Vector3(0, size * 0.25, radius * 0.6)
	cork.at.z = maxf(cork.at.z, target.z + radius + 0.06)
	var time := maxf(0.08, (goal - cork.at).length() / 5.0)
	cork.vel = (goal - cork.at) / time
	cork.vel.y += 0.5 * GRAVITY * time
	cork.power = 0.8
	return true


func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 1.95, 3.35)).looking_at(Vector3(0, 1.66, 0))


func _save_state() -> Dictionary:
	var result := super()
	result.ammo = int(_player_round().get("ammo", 0))
	return result


func _load_state(state: Dictionary) -> void:
	super(state)
	ammo = clampi(int(state.get("ammo", 0)), 0, cork_total())
	_in_attempt = ammo > 0


## 코르크가 남아 있어도 날아가는 것이 없으면 다음 사람이 이어서 쏠 수 있다.
func settled() -> bool:
	return corks.is_empty() and not toys_moving() and (ammo > 0 or not _in_attempt)


func _round() -> Dictionary:
	return {"ammo": ammo}


func _set_round(saved: Dictionary) -> void:
	ammo = mini(int(saved.get("ammo", 0)), cork_total())
	_in_attempt = ammo > 0
	_reload = 0.0
	_loading = false
	_clear_corks()


func grips() -> Array[Vector3]:
	return [_gun.transform * Vector3(-0.09, -0.04, 0.0), _gun.transform * Vector3(0.07, -0.1, 0.24)]


func strokes() -> int:
	return _shots


func _resume(state: Dictionary) -> void:
	super(state)
	aim = _point
	ammo = clampi(int(state.get("ammo", ammo)), 0, cork_total())
	_in_attempt = ammo > 0
	_clear_corks()


func hand_over() -> Dictionary:
	_point = sight()
	_shots = -1
	_clear_corks()
	return super()


func _clear_corks() -> void:
	for cork in corks:
		(cork.node as Node3D).queue_free()
	corks.clear()


## 쏜 횟수와 남은 코르크를 함께 보낸다.
func _write_items(out: StreamPeerBuffer, full: bool) -> void:
	out.put_u8(maxi(0, _shots))
	out.put_u8(ammo)
	super(out, full)


func _read_items(feed: StreamPeerBuffer) -> void:
	var shots := feed.get_u8()
	ammo = feed.get_u8()
	if _shots >= 0 and shots != _shots:
		_fire(Vector2(_tool_to[0], _tool_to[1]))
	_shots = shots
	super(feed)


func _tool() -> PackedFloat32Array:
	var point := _point if mirror else sight()
	return [point.x, point.y]


func _set_tool(values: PackedFloat32Array) -> void:
	_point = Vector2(values[0], values[1])


func _draw(delta: float) -> void:
	super(delta)
	_recoil = move_toward(_recoil, 0.0, delta * 4.0)
	_step_corks(delta)
	_draw_gun(_point)


func shots() -> Array[int]:
	var total := cork_total()
	if _loading:
		return [floori(loading() * total), total]
	return [ammo if _in_attempt else total, total]


func loading() -> float:
	return 1.0 - _reload / reload_time() if _loading else -1.0


func uses_mouse() -> bool:
	return true


## 화면의 마우스 위치를 선반 앞면의 조준점으로 바꾼다.
func aim_from_ray(origin: Vector3, direction: Vector3) -> void:
	var from := to_local(origin)
	var along := global_basis.inverse() * direction
	if absf(along.z) < 0.001:
		return
	var hit := from + along * ((SHELF_FRONT + 0.03 - from.z) / along.z)
	input_aim = Vector2(hit.x, hit.y)
	input_aiming = true
