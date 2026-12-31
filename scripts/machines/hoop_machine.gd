class_name HoopMachine
extends Machine
## 농구: 좌우로 움직이는 골대에 공을 던져 넣는다. 공은 늘 가운데에서 날아가고 던지는 방향만 바꾼다. 동전 1개로 공을 여러 개 던진다.
## 골을 넣을 때마다 골대에 앉은 인형이 기울고, 등급마다 정해진 만큼 넣으면 떨어진다.

const GRAVITY := 7.5
const BALL := 0.075
const RIM := 0.15
const TUBE := 0.012
const RIM_Y := 1.62
const BOARD_Z := -0.6
## 골대가 좌우로 움직이는 폭(m)과 가장 빠를 때의 속력(m/s).
const SWING := 0.6
const PACE := 0.55
const START_Y := 1.105
const START_Z := 0.55
## 겨눈 쪽을 알려 주는 화살촉의 자리: 공에서 떨어진 거리와 높이.
const ARROWS: Array[Vector2] = [Vector2(0.14, 0.13), Vector2(0.26, 0.22), Vector2(0.38, 0.3)]
const LIFT := 4.2
## 힘을 모은 정도(0~1)에 따른 속력의 비율과, 다 모으는 데 걸리는 시간(초).
const POWER := Vector2(0.8, 1.15)
const CHARGE_TIME := 0.9
## 자석 골대 1단계마다 공을 당기는 힘(m/s²).
const MAGNET := 0.8
## 이 등급의 인형을 떨어뜨리려면 넣어야 하는 골.
const GOALS: Array[int] = [3, 3, 4, 4, 5, 5, 6]
const STEP := 1.0 / 240.0

## 관중석의 높이와 깊이.
const STANDS: Array[Vector2] = [Vector2(1.04, -0.53), Vector2(1.22, -0.76)]
const SEATS: Array[Vector2i] = [
	Vector2i(-2, 0), Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0),
	Vector2i(-3, 1), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(3, 1),
]
const SEAT_SIZE := 0.23
const RIDER_SIZE := 0.29
const FALL_TIME := 1.15
const HOP_TIME := 0.45

var aim := 0.0
## 모은 힘(0~1). 모으는 중이 아니면 -1.
var charge := -1.0
var ammo := 0
## 골대에 앉은 인형과 지금까지 넣은 골. 옮겨 앉는 중이면 rider는 이미 새 인형이다.
var rider := -1
var goals := 0
var crowd: Array[int] = []
## 쉬지 않고 이어서 넣은 골. 불꽃 슛이 있으면 이만큼 뜨거워져, 다음 골을 여러 골로 친다.
var hot := 0
var _in_a_row := 0

var _phase := 0.0
var _charge_clock := 0.0
var _reload := 0.0
var _settle := 0.0
var _in_attempt := false
var _balls: Array[Dictionary] = []
var _falls: Array[Dictionary] = []
var _hop := 1.0
var _hop_from := Vector3.ZERO
var _refill_wait := 0.0
var _pops: Array[float] = []
var _time := 0.0
var _swish := 0.0
var _cheer := 0.0
var _shake := 0.0
var _wobble := 0.0
## 마지막으로 던진 공: [겨눈 곳, 모은 힘, 불꽃의 세기, 던진 뒤 지난 시간(초)]
var _last := [0.0, 0.0, 0, 0.0]
## 지금까지 던지고, 넣고, 떨어뜨린 횟수(0~255에서 돈다). 따라 보여 줄 때 -1이면 아직 받지 못했다.
var _throws := -1
var _scores := -1
var _drops := -1
var _dropped := 0

var _hoop: Node3D
var _rim: MeshInstance3D
var _rider_node: MeshInstance3D
var _pips: Array[MeshInstance3D] = []
## 골을 넣기 전과 넣은 뒤의 색.
var _pip_paint: Array[Material] = [Toys.paint(Color("cfc4e2")), Toys.paint(Color("ff8a4a"), 0.4, 0.4)]
var _seats: Array[MeshInstance3D] = []
var _spring: MeshInstance3D
var _ready_ball: MeshInstance3D
var _gauge: Node3D
var _needle: MeshInstance3D
var _arrows: Array[MeshInstance3D] = []


func _build() -> void:
	crowd.resize(SEATS.size())
	crowd.fill(-1)
	_hoop = Node3D.new()
	add_child(_hoop)
	_hoop.add_child(Toys.make("machines/hoop_board"))
	_rim = Toys.make("machines/hoop_rim")
	_hoop.add_child(_rim)
	for i in GOALS.max():
		var pip := MeshInstance3D.new()
		pip.mesh = SphereMesh.new()
		pip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hoop.add_child(pip)
		_pips.append(pip)
	_rider_node = Toys.doll(0, RIDER_SIZE)
	add_child(_rider_node)
	for i in SEATS.size():
		var doll := Toys.doll(0, SEAT_SIZE)
		doll.position = seat_place(i)
		add_child(doll)
		_seats.append(doll)
		_pops.append(1.0)
	_spring = Toys.make("machines/hoop_spring")
	add_child(_spring)
	_ready_ball = Toys.make("machines/basketball")
	add_child(_ready_ball)
	for i in ARROWS.size():
		var arrow := Toys.make("machines/bowl_arrow", 0.13 - i * 0.012)
		arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(arrow)
		_arrows.append(arrow)
	_gauge = Node3D.new()
	add_child(_gauge)
	for part: Array in [[Vector3(0.062, 0.36, 0.02), 0.5, Color("fffaf4")], [Vector3(0.04, 0.34, 0.03), 0.5, Color("c9bfe2")], [Vector3(0.04, 0.34 * 0.26, 0.036), sweet() + 0.02, Color("8fe0b0")]]:
		var box := Toys.box(part[0], part[2])
		box.material_override = Toys.paint(part[2], 0.6, 0.35)
		box.position.y = part[1] * 0.34
		box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_gauge.add_child(box)
	_needle = Toys.box(Vector3(0.09, 0.022, 0.05), Color("ff6f8f"))
	_needle.material_override = Toys.paint(Color("ff6f8f"), 0.4, 0.5)
	_needle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gauge.add_child(_needle)


# ------------------------------------------------------------------ 규칙
func ball_total() -> int:
	return Data.BALL_COUNT[level("hoop_count")]


func rim_radius() -> float:
	return RIM * boost("hoop_size")


func reload_time() -> float:
	return 1.3 * boost("hoop_reload")


## 골대가 1초에 움직이는 정도(라디안). 귀한 인형이 앉으면 빨라진다.
func hoop_rate() -> float:
	var grade: int = Data.DOLLS[rider].grade if rider >= 0 else 0
	return PACE / SWING * boost("hoop_slow") * (1.0 + 0.1 * grade)


func goals_needed() -> int:
	return GOALS[Data.DOLLS[rider].grade] if rider >= 0 else 0


## seconds초 뒤 골대의 x 좌표.
func hoop_x(seconds := 0.0) -> float:
	return SWING * sin(_phase + hoop_rate() * seconds)


func rim_center() -> Vector3:
	return Vector3(hoop_x(), RIM_Y, BOARD_Z + 0.04 + rim_radius())


static func seat_place(seat: int) -> Vector3:
	var at := SEATS[seat]
	return Vector3(at.x * (0.41 if at.y == 0 else 0.23), STANDS[at.y].x, STANDS[at.y].y)


## 가운데에서 겨눈 곳을 바라보는 각도(라디안). 왼쪽이 양수다.
func heading() -> float:
	return atan2(-aim, START_Z - rim_center().z)


## 골대 가운데에 닿을 만큼 힘을 모은 정도.
static func sweet() -> float:
	return (1.0 - POWER.x) / (POWER.y - POWER.x)


## 알맞은 힘으로 던진 공이 림까지 날아가는 시간.
static func flight_time() -> float:
	return (LIFT + sqrt(LIFT * LIFT - 2.0 * GRAVITY * (RIM_Y - START_Y))) / GRAVITY


func can_throw() -> bool:
	return charge < 0.0 and _reload <= 0.0 and (ammo > 0 or not _in_attempt)


func busy() -> bool:
	return _in_attempt


func dolls_inside() -> Array:
	var list := []
	if rider >= 0:
		list.append([rider, _rider_node])
	for i in crowd.size():
		if crowd[i] >= 0:
			list.append([crowd[i], _seats[i]])
	return list


func shots() -> Array[int]:
	return [ammo if _in_attempt else ball_total(), ball_total()]


func clear_input() -> void:
	super()
	if not mirror:
		charge = -1.0


func _step(delta: float) -> void:
	_phase = wrapf(_phase + hoop_rate() * delta, -PI, PI)
	_reload = maxf(0.0, _reload - delta * Game.rush())
	if input_aiming:
		aim = lerpf(aim, input_aim.x, minf(1.0, delta * 16.0))
	aim = clampf(aim + input_move.x * 0.95 * delta, -SWING - 0.12, SWING + 0.12)
	if charge >= 0.0:
		_charge_clock += delta / CHARGE_TIME
		charge = pingpong(_charge_clock, 1.0)
		if not input_hold:
			_throw()
	elif input_fire and can_throw():
		_start_charge()
	_last[3] += delta
	_step_balls(delta)
	_step_rider(delta)
	_step_falls(delta)
	_refill_wait -= delta
	if _refill_wait <= 0.0:
		refill()
	if _in_attempt and ammo == 0 and charge < 0.0 and _falls.is_empty() and not _in_air():
		_settle -= delta
		if _settle <= 0.0:
			_in_attempt = false
			finish_attempt()
	else:
		_settle = 0.25
	_draw_all(delta)


func _start_charge() -> void:
	if ammo <= 0:
		if not pay():
			return
		_in_attempt = true
		ammo = ball_total()
	_charge_clock = 0.0
	charge = 0.0
	sound.emit("spring")


func _throw() -> void:
	ammo -= 1
	_reload = reload_time()
	_throws = (_throws + 1) % 256
	_last = [aim, charge, hot, 0.0]
	_launch(aim, charge, hot)
	charge = -1.0
	sound.emit("throw")


func _launch(point: float, power: float, fire: int) -> void:
	var start := Vector3(0, START_Y, START_Z)
	var time := flight_time()
	var pace := lerpf(POWER.x, POWER.y, power)
	var node := Toys.make("machines/basketball")
	node.position = start
	add_child(node)
	if fire > 0:
		_ignite(node, fire)
	_balls.append({
		"node": node, "at": start, "fire": fire, "live": true, "scored": false, "age": 0.0, "bounces": 0,
		"vel": Vector3(point / time, LIFT, (rim_center().z - START_Z) / time) * pace,
	})


## 불꽃 공에는 뒤로 갈수록 작아지는 불꽃을 단다.
func _ignite(node: MeshInstance3D, fire: int) -> void:
	node.set_instance_shader_parameter("tint", Color(1.0, 0.72, 0.5))
	node.set_instance_shader_parameter("glow", 0.5 + 0.25 * fire)
	for i in 4:
		var flame := MeshInstance3D.new()
		flame.mesh = SphereMesh.new()
		var glow := Toys.paint([Color("ffd45c"), Color("ffb03f"), Color("ff8a4a"), Color("ff7a6a")][i], 1.0, 1.0)
		glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glow.albedo_color.a = 0.65 - 0.1 * i
		flame.material_override = glow
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.top_level = true
		flame.name = "Flame%d" % i
		node.add_child(flame)


## 아직 들어갈 수 있는 공이 있는지.
func _in_air() -> bool:
	return _balls.any(func(ball: Dictionary) -> bool: return ball.live)


func _step_balls(delta: float) -> void:
	for ball: Dictionary in _balls.duplicate():
		var left := delta
		while left > 0.0:
			_fly(ball, minf(left, STEP))
			left -= STEP
		ball.age += delta
		var node: MeshInstance3D = ball.node
		var gone := smoothstep(2.4, 2.8, ball.age)
		node.position = ball.at
		node.scale = Vector3.ONE * maxf(0.001, 1.0 - gone)
		var way := Vector3(ball.vel.z, 0, -ball.vel.x)
		if way.length() > 0.05:
			node.basis = Basis(way.normalized(), way.length() * delta * 7.0) * node.basis
		if ball.fire > 0:
			for i in 4:
				var flame := node.get_node("Flame%d" % i) as Node3D
				var size: float = BALL * (1.35 + 0.15 * ball.fire - i * 0.32) * (1.0 + 0.12 * sin(_time * 40.0 + i * 2.0)) * (1.0 - gone)
				flame.global_transform = Transform3D(global_basis.scaled(Vector3.ONE * maxf(0.001, size)), to_global(ball.at - ball.vel * 0.02 * (i + 1.0) + Vector3(0, 0.012 * i, 0)))
		if gone >= 1.0:
			node.queue_free()
			_balls.erase(ball)


func _fly(ball: Dictionary, delta: float) -> void:
	var at: Vector3 = ball.at
	var vel: Vector3 = ball.vel
	var rim := rim_center()
	var radius := rim_radius()
	var hoop_speed := SWING * cos(_phase) * hoop_rate()
	vel.y -= GRAVITY * delta
	var flat := Vector2(at.x - rim.x, at.z - rim.z)
	if ball.live and vel.y < 0.0 and at.y > RIM_Y and flat.length() < radius + 0.4:
		# 자석은 공이 림 높이에 닿을 때 골대 가운데에 오도록 당긴다.
		var time := maxf(0.04, (vel.y + sqrt(vel.y * vel.y + 2.0 * GRAVITY * (at.y - RIM_Y))) / GRAVITY)
		var need := (flat + Vector2(vel.x - hoop_speed, vel.z) * time) * -2.0 / (time * time)
		need = need.limit_length(MAGNET * level("hoop_magnet"))
		vel += Vector3(need.x, 0, need.y) * delta
	var before := at.y
	at += vel * delta
	flat = Vector2(at.x - rim.x, at.z - rim.z)
	if ball.scored:
		# 그물이 공을 붙잡아 아래로 곧게 떨어뜨린다.
		if at.y > RIM_Y - 0.2:
			vel.x = lerpf(vel.x, hoop_speed, minf(1.0, delta * 14.0))
			vel.z = lerpf(vel.z, 0.0, minf(1.0, delta * 14.0))
			vel.y = maxf(vel.y, -1.6)
	elif before >= RIM_Y and at.y < RIM_Y and flat.length() < radius - BALL * 0.3:
		ball.scored = true
		ball.live = false
		_score()
	else:
		var edge := rim + Vector3(flat.x, 0, flat.y).normalized() * radius
		var hit := _bump(at, vel, edge, BALL + TUBE, 0.45, Vector3(hoop_speed, 0, 0))
		if not hit.is_empty():
			at = hit[0]
			vel = hit[1]
			_shake = 1.0
			sound.emit("rim")
		var near := Vector3(clampf(at.x, rim.x - 0.28, rim.x + 0.28), clampf(at.y, RIM_Y - 0.04, RIM_Y + 0.38), clampf(at.z, BOARD_Z - 0.036, BOARD_Z))
		hit = _bump(at, vel, near, BALL, 0.5, Vector3(hoop_speed, 0, 0))
		if not hit.is_empty():
			at = hit[0]
			vel = hit[1]
			_shake = 1.0
			sound.emit("board")
		if rider >= 0 and _hop >= 1.0:
			hit = _bump(at, vel, _sitting() + Vector3(0, RIDER_SIZE * 0.45, 0), BALL + RIDER_SIZE * 0.38, 0.35, Vector3(hoop_speed, 0, 0))
			if not hit.is_empty():
				at = hit[0]
				vel = hit[1]
				_wobble = 1.0
				sound.emit("plop")
	if ball.live and vel.y < 0.0 and at.y < RIM_Y - 0.06:
		ball.live = false
		if not mirror:
			hot = 0
			_in_a_row = 0
			trick("streak_hoop", 0)
	# 벽, 천장, 관중석과 바닥
	for side: Array in [[Vector3.AXIS_X, -0.99 + BALL, 0.99 - BALL], [Vector3.AXIS_Y, -9.0, 2.43 - BALL], [Vector3.AXIS_Z, -0.88 + BALL, 0.8 - BALL]]:
		var axis: int = side[0]
		if at[axis] < side[1] or at[axis] > side[2]:
			at[axis] = clampf(at[axis], side[1], side[2])
			vel[axis] *= -0.5
	var ground := FLOOR + 0.015
	if at.z < -0.61:
		ground = STANDS[1].x
	elif at.z < -0.41:
		ground = STANDS[0].x
	if at.y < ground + BALL:
		at.y = ground + BALL
		if vel.y < -0.5:
			ball.bounces += 1
			if ball.bounces < 4:
				sound.emit("bounce")
		vel.y *= -0.62
		vel.x *= 0.96
		vel.z = vel.z * 0.96 + (0.35 if ball.bounces == 1 else 0.0)
	ball.at = at
	ball.vel = vel


## 공이 point에서 reach보다 가까우면 밀어내고 튕긴 [자리, 속도]를 돌려준다.
static func _bump(at: Vector3, vel: Vector3, point: Vector3, reach: float, spring: float, moving: Vector3) -> Array:
	var gap := at - point
	var distance := gap.length()
	if distance >= reach or distance < 0.0001:
		return []
	var out := gap / distance
	var into := (vel - moving).dot(out)
	if into < 0.0:
		vel -= out * into * (1.0 + spring)
	return [point + out * reach, vel]


func _score() -> void:
	_swish = 1.0
	_cheer = 1.0
	_wobble = 1.0
	sound.emit("swish")
	impact.emit(Vector3(hoop_x(), RIM_Y - 0.08, BOARD_Z + 0.04 + rim_radius()), 0.6 + 0.1 * minf(hot, 4), Color("ff9a5c") if hot > 0 else Color("fff0b0"))
	if mirror:
		return
	_scores = (_scores + 1) % 256
	goals += 1 + hot
	hot = mini(hot + 1, level("hoop_fire"))
	_in_a_row += 1
	trick("streak_hoop", _in_a_row)
	if hot > 0:
		sound.emit("fire")


## 골을 다 넣었으면 인형을 떨어뜨리고, 자리가 비면 관중석의 인형이 뛰어오른다.
func _step_rider(delta: float) -> void:
	_hop = minf(1.0, _hop + delta / HOP_TIME)
	if rider >= 0:
		if _hop >= 1.0 and goals >= goals_needed():
			goals -= goals_needed()
			_drops = (_drops + 1) % 256
			_dropped = rider
			_start_fall(rider)
			sound.emit("cheer")
			rider = -1
			_hop = 0.35
		return
	if _hop < 1.0:
		return
	var seats := range(crowd.size()).filter(func(seat: int) -> bool: return crowd[seat] >= 0)
	if seats.is_empty():
		return
	var seat: int = seats.pick_random()
	# 점원은 선물 상자를 사람의 몫으로 남겨 둔다.
	if on_shift and crowd[seat] == Data.GIFT:
		seat = seats[(seats.find(seat) + 1) % seats.size()]
	rider = crowd[seat]
	crowd[seat] = -1
	_hop_from = seat_place(seat)
	_hop = 0.0
	_refill_wait = 0.6
	sound.emit("hop")


func _start_fall(doll: int) -> void:
	var node := Toys.doll(doll, RIDER_SIZE)
	node.position = _sitting()
	add_child(node)
	_falls.append({"doll": doll, "node": node, "time": 0.0, "x": hoop_x()})


## 앞으로 고꾸라져 그물을 지나 바닥에 떨어진 뒤 출구로 굴러간다.
func _step_falls(delta: float) -> void:
	for fall: Dictionary in _falls.duplicate():
		fall.time += delta
		var part: float = fall.time / FALL_TIME
		var node: MeshInstance3D = fall.node
		var rim := rim_center()
		if part < 0.4:
			fall.x = rim.x
		var top := Vector3(fall.x, RIM_Y + 0.05, rim.z)
		var ground := Vector3(fall.x, FLOOR + 0.02, rim.z + 0.12)
		if part < 0.35:
			var tip := part / 0.35
			node.position = _sitting().lerp(top, tip) + Vector3(0, sin(tip * PI) * 0.14, 0)
			node.rotation.x = tip * 2.2
			node.scale = Vector3.ONE * RIDER_SIZE * lerpf(1.0, 0.8, tip)
		elif part < 0.62:
			var drop := (part - 0.35) / 0.27
			node.position = top.lerp(ground, drop * drop)
			node.rotation.x = 2.2 + drop * 1.8
			_swish = maxf(_swish, 0.6 - drop)
		else:
			var roll := (part - 0.62) / 0.38
			node.position = ground.lerp(Vector3(-0.66, FLOOR, 0.66), roll) + Vector3(0, absf(sin(roll * PI)) * 0.22, 0)
			node.rotation.x = 4.0 + roll * 2.28
			node.scale = Vector3.ONE * maxf(0.001, RIDER_SIZE * 0.8 * (1.0 - smoothstep(0.85, 1.0, roll)))
		if part >= 1.0:
			node.queue_free()
			_falls.erase(fall)
			if not mirror:
				release(fall.doll)


func refill(instant := false) -> void:
	for seat in crowd.size():
		if crowd[seat] < 0:
			crowd[seat] = next_doll()
			_pops[seat] = 1.0 if instant else 0.0
	if instant and rider < 0:
		rider = next_doll()
		_hop = 1.0


# ------------------------------------------------------------------ 모습
## 골대 위 인형이 앉는 자리.
func _sitting() -> Vector3:
	return Vector3(hoop_x(), RIM_Y + 0.412, BOARD_Z - 0.03)


func _draw_all(delta: float) -> void:
	_time += delta
	_swish = move_toward(_swish, 0.0, delta * 2.6)
	_cheer = move_toward(_cheer, 0.0, delta * 0.8)
	_shake = move_toward(_shake, 0.0, delta * 3.0)
	_wobble = move_toward(_wobble, 0.0, delta * 1.4)
	_hoop.position = Vector3(hoop_x(), RIM_Y, BOARD_Z)
	_hoop.rotation.x = sin(_shake * 26.0) * _shake * 0.025
	var size := rim_radius() / RIM
	_rim.position = Vector3(0, 0, 0.04 + rim_radius())
	_rim.scale = Vector3(size * (1.0 - 0.1 * _swish), 1.0 + 0.45 * _swish * absf(sin(_swish * 9.0)), size * (1.0 - 0.1 * _swish))
	var needed := goals_needed()
	for i in _pips.size():
		var pip := _pips[i]
		pip.visible = i < needed
		pip.position = Vector3((i - (needed - 1) / 2.0) * 0.074, 0.315, 0.01)
		var filled := i < goals
		pip.material_override = _pip_paint[1 if filled else 0]
		pip.scale = Vector3.ONE * (0.052 if filled else 0.032)
	_rider_node.visible = rider >= 0
	if rider >= 0:
		Toys.set_doll(_rider_node, rider)
		var leap := smoothstep(0.0, 1.0, _hop)
		_rider_node.position = _hop_from.lerp(_sitting(), leap) + Vector3(0, sin(leap * PI) * 0.3, 0)
		_rider_node.scale = Vector3.ONE * lerpf(SEAT_SIZE, RIDER_SIZE, leap)
		var lean := float(goals) / maxi(1, needed)
		_rider_node.rotation = Vector3(lean * 0.55 + sin(_wobble * 24.0) * _wobble * 0.22, 0, -cos(_phase) * 0.1 + sin(_time * 9.0) * lean * 0.08)
	for i in _seats.size():
		var doll := _seats[i]
		doll.visible = crowd[i] >= 0
		if not doll.visible:
			continue
		Toys.set_doll(doll, crowd[i])
		_pops[i] = minf(1.0, _pops[i] + delta * 3.0)
		doll.scale = Vector3.ONE * maxf(0.001, SEAT_SIZE * ease(_pops[i], 0.35))
		# 관중은 골대를 눈으로 좇고, 골이 들어가면 차례로 뛰어오른다.
		doll.position = seat_place(i) + Vector3(0, absf(sin(_time * 9.0 + i * 0.8)) * 0.07 * minf(1.0, _cheer * 2.0), 0)
		doll.rotation.y = (hoop_x() - doll.position.x) * 0.55
	_draw_launcher()


func _draw_launcher() -> void:
	var press := maxf(0.0, charge)
	_spring.position = Vector3(0, FLOOR + 0.01, START_Z)
	var pop := clampf(_reload / maxf(0.01, reload_time()), 0.0, 1.0)
	_spring.scale = Vector3(1.0, 1.0 - 0.62 * press + 0.3 * maxf(0.0, pop - 0.7) * 3.0, 1.0)
	_ready_ball.visible = _reload <= 0.0 and (ammo > 0 or not _in_attempt)
	_ready_ball.position = Vector3(0, START_Y - 0.062 * press, START_Z)
	_ready_ball.rotation = Vector3(0, heading(), 0)
	_ready_ball.scale = Vector3(1.0 + 0.07 * press, 1.0 - 0.1 * press, 1.0 + 0.07 * press)
	_ready_ball.set_instance_shader_parameter("tint", Color(1.0, 0.72, 0.5) if hot > 0 else Color.WHITE)
	_ready_ball.set_instance_shader_parameter("glow", 0.3 + 0.25 * hot + 0.2 * sin(_time * 14.0) if hot > 0 else 0.0)
	_gauge.visible = played or charge >= 0.0
	_gauge.position = Vector3(0.36, FLOOR + 0.05, START_Z + 0.05)
	for i in _arrows.size():
		_arrows[i].visible = _gauge.visible
		_arrows[i].position = Vector3(tan(-heading()) * ARROWS[i].x, START_Y + ARROWS[i].y, START_Z - ARROWS[i].x)
		_arrows[i].rotation = Vector3(1.0, heading(), 0)
		_arrows[i].set_instance_shader_parameter("glow", 0.25 + 0.35 * maxf(0.0, sin(_time * 6.0 - i * 0.9)))
	_needle.position = Vector3(0, press * 0.34, 0.01)


func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 2.0, 3.2)).looking_at(Vector3(0, 1.6, 0))


func uses_mouse() -> bool:
	return true


## 화면의 마우스 위치를 골대가 움직이는 줄 위의 위치로 바꾼다.
func aim_from_ray(origin: Vector3, direction: Vector3) -> void:
	var from := to_local(origin)
	var along := global_basis.inverse() * direction
	if absf(along.z) < 0.001:
		return
	input_aim = Vector2((from + along * ((rim_center().z - from.z) / along.z)).x, 0.0)
	input_aiming = true


# ------------------------------------------------------------------ 저장과 함께하기
func _save_state() -> Dictionary:
	var left := _player_round()
	return {"rider": rider, "goals": goals, "crowd": crowd.duplicate(), "ammo": int(left.get("ammo", 0)), "hot": int(left.get("hot", 0)), "phase": snappedf(_phase, 0.0001)}


func _load_state(data: Dictionary) -> void:
	rider = _known(data.get("rider", -1))
	_hop = 1.0
	goals = clampi(int(data.get("goals", 0)), 0, 255)
	var saved: Array = data.get("crowd", [])
	for i in mini(saved.size(), crowd.size()):
		crowd[i] = _known(saved[i])
	ammo = clampi(int(data.get("ammo", 0)), 0, ball_total())
	_in_attempt = ammo > 0
	hot = clampi(int(data.get("hot", 0)), 0, level("hoop_fire"))
	_phase = wrapf(float(data.get("phase", 0.0)), -PI, PI)


func _known(value: Variant) -> int:
	var doll := int(value)
	return doll if doll >= 0 and doll < Data.DOLLS.size() and Data.DOLLS[doll].kind in [kind, ""] else -1


## 공이 남아 있어도 날아가는 것이 없으면 다음 사람이 이어서 던질 수 있다.
func settled() -> bool:
	return charge < 0.0 and _falls.is_empty() and not _in_air() and (ammo > 0 or not _in_attempt)


func _round() -> Dictionary:
	return {"ammo": ammo, "hot": hot, "row": _in_a_row}


func _set_round(saved: Dictionary) -> void:
	ammo = mini(int(saved.get("ammo", 0)), ball_total())
	_in_attempt = ammo > 0
	hot = mini(int(saved.get("hot", 0)), level("hoop_fire"))
	_in_a_row = int(saved.get("row", 0))
	charge = -1.0
	_reload = 0.0
	for ball in _balls:
		(ball.node as Node3D).queue_free()
	_balls.clear()


## 점원은 공을 두 손으로 눌러 힘을 모으고, 놓으면서 팔을 번쩍 든다.
func grips() -> Array[Vector3]:
	var up := 0.4 * maxf(0.0, 1.0 - _last[3] / 0.35) if _throws >= 0 else 0.0
	var at := Vector3(0, 1.06 - 0.07 * maxf(0.0, charge) + up, 1.05)
	return [at + Vector3(-0.13, 0, 0), at + Vector3(0.13, 0, 0)]


func strokes() -> int:
	return _throws


## 골대는 보이던 자리에서 이어서 움직인다.
func _resume(data: Dictionary) -> void:
	charge = -1.0
	_reload = 0.0
	_clear_flying()
	if data.is_empty():
		_in_attempt = ammo > 0
		return
	var now := _phase
	_load_state(data)
	_phase = now


func hand_over() -> Dictionary:
	_clear_flying()
	_throws = -1
	_scores = -1
	_drops = -1
	return super()


func _clear_flying() -> void:
	for item: Dictionary in _balls + _falls:
		(item.node as Node3D).queue_free()
	_balls.clear()
	_falls.clear()


func _dropping() -> Array[int]:
	var dolls: Array[int] = []
	for fall in _falls:
		dolls.append(fall.doll)
	return dolls


func _clear_dropping() -> void:
	for fall in _falls:
		(fall.node as Node3D).queue_free()
	_falls.clear()


func write_net(_full: bool) -> PackedByteArray:
	var out := StreamPeerBuffer.new()
	for value: float in [_phase, aim, _last[0], _last[1], minf(_last[3], 60.0)]:
		out.put_half(value)
	for value: int in [
		255 if charge < 0.0 else roundi(charge * 200.0), ammo, mini(goals, 255), hot | (_last[2] as int) << 3 | (64 if _in_attempt else 0),
		maxi(0, _throws), maxi(0, _scores), maxi(0, _drops), _dropped, rider if rider >= 0 else 255,
	]:
		out.put_u8(value)
	for doll in crowd:
		out.put_u8(doll if doll >= 0 else 255)
	return out.data_array


func read_net(data: PackedByteArray) -> void:
	if data.size() != 19 + crowd.size():
		return
	var feed := StreamPeerBuffer.new()
	feed.data_array = data
	var numbers: Array[float] = []
	for i in 5:
		numbers.append(feed.get_half())
		if not is_finite(numbers[i]):
			return
	var bytes: Array[int] = []
	for i in 9 + crowd.size():
		bytes.append(feed.get_u8())
	# 보이던 골대가 조금씩 어긋난 만큼만 눈에 띄지 않게 맞춘다.
	_tool_from = [wrapf(numbers[0] - _phase, -PI, PI), clampf(numbers[1], -1.0, 1.0)]
	charge = -1.0 if bytes[0] == 255 else minf(bytes[0] / 200.0, 1.0)
	ammo = mini(bytes[1], ball_total())
	goals = bytes[2]
	hot = bytes[3] & 7
	_in_attempt = bytes[3] & 64 > 0
	if _throws >= 0 and bytes[4] != _throws:
		_launch(clampf(numbers[2], -1.0, 1.0), clampf(numbers[3], 0.0, 1.0), bytes[3] >> 3 & 7)
		_step_ball_ahead(_balls[-1], clampf(numbers[4], 0.0, 1.0))
		_reload = reload_time()
	_throws = bytes[4]
	if _scores >= 0 and bytes[5] != _scores:
		_cheer = 1.0
		_wobble = 1.0
	_scores = bytes[5]
	if _drops >= 0 and bytes[6] != _drops and bytes[7] < Data.DOLLS.size():
		_start_fall(bytes[7])
	_drops = bytes[6]
	var sitting := bytes[8] if bytes[8] < Data.DOLLS.size() else -1
	for i in crowd.size():
		var doll := bytes[9 + i] if bytes[9 + i] < Data.DOLLS.size() else -1
		if sitting >= 0 and rider < 0 and doll < 0 and crowd[i] == sitting:
			_hop_from = seat_place(i)
			_hop = 0.0
		if doll >= 0 and crowd[i] != doll:
			_pops[i] = 0.0
		crowd[i] = doll
	rider = sitting


## 던진 뒤 늦게 받은 만큼 공을 미리 날려 보낸다.
func _step_ball_ahead(ball: Dictionary, seconds: float) -> void:
	while seconds > 0.0:
		_fly(ball, STEP)
		ball.age += STEP
		seconds -= STEP


func _follow(delta: float) -> void:
	_phase = wrapf(_phase + hoop_rate() * delta, -PI, PI)
	if _tool_from.size() == 2:
		var ease_in := minf(1.0, delta * 8.0)
		_phase = wrapf(_phase + _tool_from[0] * ease_in, -PI, PI)
		_tool_from[0] *= 1.0 - ease_in
		aim = lerpf(aim, _tool_from[1], minf(1.0, delta * 14.0))
	_reload = maxf(0.0, _reload - delta * Game.rush())
	_hop = minf(1.0, _hop + delta / HOP_TIME)
	_step_balls(delta)
	_step_falls(delta)
	_draw_all(delta)
