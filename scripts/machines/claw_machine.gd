class_name ClawMachine
extends Machine
## 인형 뽑기: 레버로 집게를 움직이고, 내려서 집은 뒤 출구로 옮긴다.

enum State { MOVE, DOWN, CLOSE, UP, CARRY, OPEN }

const EXIT := Vector2(-0.74, 0.55)
const EXIT_EDGE := Vector2(-0.47, 0.29)
const TOP := 2.1
const REACH := 0.3
const DOLL := 0.29
const BODY := 0.135
const UPSET_TIME := 1.3
## 레버의 관성. 1초에 최고 속도의 몇 배만큼 빨라지고 느려지는지 나타낸다. 작을수록 늦게 움직이고 늦게 멈춘다.
const BRAKE := 1.5
## 인형을 옮길 때는 기계가 스스로 움직이므로 덜 미끄러진다.
const CARRY_BRAKE := 3.0
## 놓치기 전에 인형이 미끄러지는 시간(초). 이때 한 번 더 누르면 꽉 쥐어 놓치지 않는다. 쥘 때마다 짧아진다.
const SLIDE_TIME: Array[float] = [0.6, 0.45, 0.32]
## 처음 이만큼(개)을 뽑을 때까지는, 놓칠 때마다 다음 인형이 이만큼 덜 미끄러진다.
const FIRST_DOLLS := 3
const FIRST_HELP := 0.17
## 집게와 이만큼(m) 가까우면 가장 많이, 이보다 멀면 전혀 기울이지 않는다.
const LOOK_NEAR := 0.16
const LOOK_FAR := 0.46
## 꽉 쥔 인형이 또 미끄러질 확률.
const SLIDE_AGAIN := 0.9
## 미끄러지지 않을 때 누르면 이만큼(초) 다시 쥐지 못한다.
const CRAMP_TIME := 0.6
## 띠 조명이 차례로 바뀌는 색.
const GLOW_COLORS: Array[Color] = [Color("ff9ecb"), Color("c9a6ff"), Color("93cbff"), Color("9ff0cf"), Color("ffd98f")]

var state := State.MOVE
## 레버가 있는 곳과, 흔들림까지 더한 집게의 실제 위치.
var pos := Vector2(-0.1, 0.0)
var claw_at := pos
var vel := Vector2.ZERO
var height := TOP
var bodies: Array[RigidBody3D] = []

var _held: Array[Dictionary] = []
## 출구로 떨어지는 중인 인형.
var _leaving: Array[RigidBody3D] = []
## 따라 보여 주는 집게가 인형을 들고 있는지.
var _holding := false
var _timer := 0.0
var _travel := 0.0
var _path := 1.0
var _open := 1.0
var _spawn_wait := 0.0
var _swing := Vector2.ZERO
var _swing_vel := Vector2.ZERO
var _parts: Node3D
var _hub: Node3D
var _fingers: Array[Node3D] = []
var _cable: MeshInstance3D
var _trolley: Node3D
var _rail: Node3D
var _face: MeshInstance3D
var _face_size := 1.0
## 이어서 놓친 횟수.
var misses := 0
## 이번 판에 꽉 쥔 횟수.
var squeezes := 0
var _cramp := 0.0
var _squeeze := 0.0
var _straining := false
## 인형을 지켰거나 뽑은 뒤 웃는 남은 시간.
var _glad := 0.0
## 인형을 놓친 뒤 우는 표정을 짓는 남은 시간.
var _upset := 0.0
var _stick: Node3D
## 집게가 내려갈 자리를 알려 주는 고리. 업그레이드를 사야 보인다.
var _marker: MeshInstance3D
var _tubes: StandardMaterial3D
var _bulbs: Array[StandardMaterial3D] = []


func _build() -> void:
	_build_walls()
	_parts = Node3D.new()
	add_child(_parts)
	_rail = Toys.box(Vector3(0.05, 0.05, 1.56), Color("dfe4f2"), 0.3)
	_rail.position = Vector3(0, 2.44, -0.05)
	_parts.add_child(_rail)
	_trolley = Toys.make("machines/claw_trolley")
	_parts.add_child(_trolley)
	_cable = MeshInstance3D.new()
	var wire := CylinderMesh.new()
	wire.top_radius = 0.012
	wire.bottom_radius = 0.012
	wire.height = 1.0
	wire.radial_segments = 8
	_cable.mesh = wire
	_cable.material_override = Toys.paint(Color("9a92b0"))
	_parts.add_child(_cable)
	_hub = Node3D.new()
	_parts.add_child(_hub)
	_face = Toys.make("machines/claw_hub")
	_hub.add_child(_face)
	_stick = Toys.make("machines/joystick")
	_stick.position = Vector3(-0.2, 0.93, 1.07)
	add_child(_stick)
	_marker = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.8
	ring.outer_radius = 1.0
	ring.rings = 32
	ring.ring_segments = 6
	_marker.mesh = ring
	# 앞에 있는 인형에 가려도 어디로 내려갈지 보이게 한다.
	var glow := Toys.paint(Color(1.0, 0.3, 0.5, 0.7))
	glow.no_depth_test = true
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker.material_override = glow
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_marker)
	_build_lights()
	_apply_levels()


## 기계 안 조명: 모서리의 띠 조명, 뒷벽에 걸린 꼬마전구, 인형 더미를 비추는 천장 조명.
func _build_lights() -> void:
	# 햇빛을 가려 안쪽 조명이 또렷하게 보이게 한다.
	for shade: Array in [[Vector3(2.2, 1.6, 0.02), Vector3(0, 1.7, 0.89)], [Vector3(0.02, 1.6, 1.8), Vector3(-1.11, 1.7, -0.05)], [Vector3(0.02, 1.6, 1.8), Vector3(1.11, 1.7, -0.05)]]:
		var blind := Toys.box(shade[0], Color.WHITE)
		blind.position = shade[1]
		blind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(blind)
	_tubes = Toys.paint(Color.WHITE, 0.4, 1.0)
	for bar: Array in [[Vector3(1.96, 0.035, 0.035), Vector3(0, 2.43, 0.76)], [Vector3(1.96, 0.035, 0.035), Vector3(0, 2.43, -0.86)],
			[Vector3(0.035, 0.035, 1.6), Vector3(-0.99, 2.43, -0.05)], [Vector3(0.035, 0.035, 1.6), Vector3(0.99, 2.43, -0.05)],
			[Vector3(0.035, 1.5, 0.035), Vector3(-0.99, 1.68, -0.86)], [Vector3(0.035, 1.5, 0.035), Vector3(0.99, 1.68, -0.86)],
			[Vector3(1.96, 0.03, 0.03), Vector3(0, FLOOR + 0.02, -0.87)], [Vector3(0.03, 0.03, 1.6), Vector3(0.99, FLOOR + 0.02, -0.05)],
			[Vector3(0.03, 0.03, 1.1), Vector3(-0.99, FLOOR + 0.02, -0.3)]]:
		var tube := Toys.box(bar[0], Color.WHITE)
		tube.material_override = _tubes
		tube.position = bar[1]
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tube)
	# 두 무리가 번갈아 반짝이는 꼬마전구. 줄이 가운데로 갈수록 처진다.
	for color: Color in [Color("ffe08a"), Color("ff9ecb")]:
		_bulbs.append(Toys.paint(color, 0.4, 1.0))
	var ball := SphereMesh.new()
	ball.radius = 0.028
	ball.height = 0.056
	for i in 13:
		var bulb := MeshInstance3D.new()
		var along := i / 6.0 - 1.0
		bulb.mesh = ball
		bulb.material_override = _bulbs[i % 2]
		bulb.position = Vector3(along * 0.93, 2.1 + 0.2 * along * along, -0.84)
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bulb)
	for side in [-1.0, 1.0]:
		var lamp := SpotLight3D.new()
		lamp.position = Vector3(side * 0.5, 2.44, 0.1)
		lamp.rotation_degrees = Vector3(-84, 0, 0)
		lamp.spot_range = 2.4
		lamp.spot_angle = 40.0
		lamp.spot_angle_attenuation = 0.8
		lamp.spot_attenuation = 0.6
		lamp.light_color = Color("ffd296") if side < 0.0 else Color("ffb8dc")
		lamp.light_energy = 0.5
		lamp.light_specular = 0.25
		lamp.shadow_enabled = true
		lamp.shadow_blur = 2.0
		add_child(lamp)


## 띠 조명은 천천히 색이 바뀌고, 꼬마전구는 번갈아 반짝인다.
func _process(delta: float) -> void:
	_dolls_look_up(delta)
	var time := Time.get_ticks_msec() / 1000.0
	var turn := fposmod(time / 3.5 + position.x, GLOW_COLORS.size())
	var color := GLOW_COLORS[int(turn)].lerp(GLOW_COLORS[(int(turn) + 1) % GLOW_COLORS.size()], smoothstep(0.55, 1.0, fposmod(turn, 1.0)))
	_tubes.albedo_color = color
	_tubes.emission = color
	for i in 2:
		_bulbs[i].emission_energy_multiplier = 1.3 + 1.1 * sin(time * 3.2 + PI * i)


func _build_walls() -> void:
	var walls := StaticBody3D.new()
	walls.collision_layer = 2
	walls.collision_mask = 0
	add_child(walls)
	var add := func(size: Vector3, at: Vector3) -> void:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		shape.position = at
		walls.add_child(shape)
	add.call(Vector3(2.6, 0.4, 2.3), Vector3(0, FLOOR - 0.2, -0.05))
	add.call(Vector3(0.4, 2.4, 2.4), Vector3(LEFT - 0.2, 2.0, 0))
	add.call(Vector3(0.4, 2.4, 2.4), Vector3(RIGHT + 0.2, 2.0, 0))
	add.call(Vector3(2.6, 2.4, 0.4), Vector3(0, 2.0, BACK - 0.2))
	add.call(Vector3(2.6, 2.4, 0.4), Vector3(0, 2.0, FRONT + 0.2))
	# 출구 칸막이. 충돌은 천장까지 막아 쌓인 인형이 저절로 넘어가지 않게 한다.
	var width := EXIT_EDGE.x - LEFT
	var depth := FRONT - EXIT_EDGE.y
	add.call(Vector3(width, 2.4, depth), Vector3(LEFT + width / 2, 2.0, EXIT_EDGE.y + depth / 2))
	for item: Array in [[Vector3(width, 0.36, 0.025), Vector3(LEFT + width / 2, FLOOR + 0.18, EXIT_EDGE.y)], [Vector3(0.025, 0.36, depth), Vector3(EXIT_EDGE.x, FLOOR + 0.18, EXIT_EDGE.y + depth / 2)]]:
		var pane := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = item[0]
		pane.mesh = mesh
		var tint := Toys.glass().duplicate() as StandardMaterial3D
		tint.albedo_color = Color(1.0, 0.62, 0.76, 0.35)
		pane.material_override = tint
		pane.position = item[1]
		add_child(pane)


func _apply_levels() -> void:
	var count := 2 + Game.level("claw_legs")
	var size := 1.0 + 0.14 * Game.level("claw_size")
	for finger in _fingers:
		finger.queue_free()
	_fingers.clear()
	for i in count:
		var arm := Node3D.new()
		# 앞쪽 가운데를 비워 다리가 얼굴을 가리지 않게 한다.
		arm.rotation.y = TAU * (i + 0.5) / count
		var finger := Toys.make("machines/claw_finger")
		finger.position = Vector3(0, 0.08, 0.09)
		finger.name = "Finger"
		arm.add_child(finger)
		_hub.add_child(arm)
		_fingers.append(arm)
	_hub.scale = Vector3.ONE * size
	# 집게를 키워도 얼굴이 기계 천장에 가려지지 않게 몸통은 조금만 커진다.
	_face_size = minf(size, 1.1) / size


func max_speed() -> float:
	return 0.45 * Game.boost("claw_h")


func drop_speed() -> float:
	return 0.55 * Game.boost("claw_v")


func grab_radius() -> float:
	return 0.15 + 0.03 * Game.level("claw_size") + 0.032 * Game.level("claw_magnet")


func grab_limit() -> int:
	return 1 + (Game.level("claw_size") + Game.level("claw_magnet")) / 2


## 인형을 출구까지 놓치지 않을 확률. accuracy는 0(가장자리) ~ 1(정중앙).
static func hold_chance(grade: int, accuracy: float) -> float:
	var force := Game.level("claw_force")
	var hard := pow(Data.GRADE_HOLD[grade], 1.0 - 0.09 * force)
	return clampf(_grip() * (0.3 + 0.8 * accuracy) * hard, 0.02, 0.98)


## 기본값은 놓치기 전에 꽉 쥐는 사람의 솜씨까지 더해 dev/balance.gd로 맞춘 값이다.
static func _grip() -> float:
	return 0.22 + 0.11 * Game.level("claw_force") + 0.075 * Game.level("claw_legs") + 0.03 * Game.level("claw_magnet")


func busy() -> bool:
	return state != State.MOVE


func finish_attempt() -> void:
	misses = 0 if _attempt_wins > 0 else misses + 1
	super()
	trick("streak_claw", streak)


func dolls_inside() -> Array:
	return bodies.map(func(body: RigidBody3D) -> Array: return [body.get_meta("doll"), body.get_child(1)])


func target_count() -> int:
	return Data.DOLL_COUNT[Game.level("claw_count")]


func _step(delta: float) -> void:
	_spawn_wait -= delta
	if _spawn_wait <= 0.0:
		refill()
	var before := vel
	match state:
		State.MOVE:
			# 집게가 다 올라올 때까지는 그 자리에 머문다.
			_glide(input_move * max_speed() if height > TOP - 0.25 else Vector2.ZERO, delta)
			height = move_toward(height, TOP, drop_speed() * delta)
			_open = move_toward(_open, 1.0, delta * 3.0)
			if input_fire and height > TOP - 0.25 and pay():
				state = State.DOWN
				sound.emit("claw_down")
		State.DOWN:
			_glide(Vector2.ZERO, delta)
			height -= drop_speed() * delta
			var floor_height := maxf(_top_doll_height(), FLOOR + 0.12) + REACH * _hub.scale.x
			if height <= floor_height:
				height = floor_height
				state = State.CLOSE
				_timer = 0.45
				_grab()
		State.CLOSE:
			_glide(Vector2.ZERO, delta)
			_open = move_toward(_open, 0.0, delta * 3.2)
			_timer -= delta
			if _timer <= 0.0 and _held.is_empty() and Game.level("claw_keep") > 0:
				# 빈손이면 출구로 가지 않고 그 자리에서 다시 시작한다.
				state = State.MOVE
				sound.emit("claw_up")
				finish_attempt()
			elif _timer <= 0.0:
				state = State.UP
				_travel = 0.0
				_path = (TOP - height) / drop_speed() + pos.distance_to(EXIT) / max_speed() + 0.2
				for item in _held:
					# 집게가 아무리 빨라도 미끄러지는 모습은 끝까지 보여 준다.
					item.slip = maxf(item.slip, 0.06 + _slide_length())
				sound.emit("claw_up")
		State.UP:
			_glide(Vector2.ZERO, delta)
			height = move_toward(height, TOP, drop_speed() * delta)
			_hold_tight(delta)
			_carry(delta)
			if state == State.UP and height >= TOP:
				state = State.CARRY
		State.CARRY:
			var offset := EXIT - pos
			_glide(offset.normalized() * minf(max_speed(), sqrt(offset.length() * 2.0 * max_speed() * CARRY_BRAKE)), delta, CARRY_BRAKE)
			_hold_tight(delta)
			_carry(delta)
			if state == State.CARRY and offset.length() < 0.03 + max_speed() * delta:
				pos = EXIT
				vel = Vector2.ZERO
				state = State.OPEN
				_timer = 0.5
				for item in _held:
					_deliver(item)
				if not _held.is_empty():
					_glad = UPSET_TIME
				_held.clear()
		State.OPEN:
			_open = move_toward(_open, 1.0, delta * 4.0)
			_timer -= delta
			if _timer <= 0.0:
				state = State.MOVE
				finish_attempt()
	_update_look(delta, (vel - before) / maxf(delta, 0.001))


## 관성을 가진 수평 이동.
func _glide(target: Vector2, delta: float, brake := BRAKE) -> void:
	vel = vel.move_toward(target, max_speed() * brake * delta)
	pos += vel * delta
	var limited := pos.clamp(Vector2(LEFT + 0.14, BACK + 0.14), Vector2(RIGHT - 0.14, FRONT - 0.14))
	if limited.x != pos.x:
		vel.x = 0.0
	if limited.y != pos.y:
		vel.y = 0.0
	pos = limited


func _flat(body: Node3D) -> Vector2:
	return Vector2(body.position.x, body.position.z)


func _top_doll_height() -> float:
	var top := FLOOR
	for body in bodies:
		if _flat(body).distance_to(claw_at) < maxf(0.13, grab_radius() * 0.75):
			top = maxf(top, body.position.y)
	return top


func _grab() -> void:
	var grip := Vector3(claw_at.x, height - REACH * _hub.scale.x, claw_at.y)
	var radius := grab_radius()
	var near: Array[Dictionary] = []
	squeezes = 0
	_cramp = 0.0
	for body in bodies:
		var flat := _flat(body).distance_to(claw_at)
		if flat <= radius and absf(body.position.y - grip.y) < 0.2:
			near.append({"body": body, "distance": flat})
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.distance < b.distance)
	for i in mini(near.size(), grab_limit()):
		var body: RigidBody3D = near[i].body
		var doll: int = body.get_meta("doll")
		var chance := hold_chance(Data.DOLLS[doll].grade, 1.0 - near[i].distance / radius)
		if played and Game.total_dolls < FIRST_DOLLS:
			chance += FIRST_HELP * misses
		var angle := TAU * i / 5.0
		var spread := 0.0 if i == 0 else 0.13
		body.freeze = true
		body.collision_layer = 0
		body.collision_mask = 0
		_held.append({
			"body": body, "doll": doll, "from": body.position, "blend": 0.0,
			"offset": Vector3(cos(angle) * spread, -0.02 - 0.05 * i, sin(angle) * spread),
			# 놓칠 인형은 옮기는 동안의 어느 순간에 떨어진다.
			"slip": INF if randf() < chance else randf_range(0.12, 0.92),
		})
	_wake_dolls()
	if _held.is_empty():
		_upset = UPSET_TIME
	sound.emit("grab" if not _held.is_empty() else "claw_empty")
	if not _held.is_empty():
		impact.emit(grip, 0.35, Color("ffe1ec"))


## 미끄러지는 시간을 옮기는 길이에 견준 값.
func _slide_length() -> float:
	# 꽉 쥐기를 처음 배울 때는 넉넉하게 기다려 준다.
	var slow := 2.2 if played and not Game.knows("squeeze") else 1.0
	return SLIDE_TIME[mini(squeezes, SLIDE_TIME.size() - 1)] * slow / _path


## 미끄러진 정도(0~1).
func _slide(item: Dictionary) -> float:
	return clampf((_travel - item.slip) / _slide_length() + 1.0, 0.0, 1.0) if item.slip < INF else 0.0


## 들고 있는 인형이 미끄러지는 중인지. 지금 누르면 꽉 쥔다.
func sliding() -> bool:
	return (state == State.UP or state == State.CARRY) and _held.any(func(item: Dictionary) -> bool: return _slide(item) > 0.0)


## 미끄러지는 동안 누르면 꽉 쥐어 떨어지지 않게 한다. 엉뚱한 때에 누르면 손에 쥐가 나 잠깐 쥐지 못한다.
func _hold_tight(delta: float) -> void:
	_cramp = maxf(0.0, _cramp - delta)
	if sliding() and not _straining:
		sound.emit("creak")
		if played and not Game.knows("squeeze"):
			message.emit("지금 클릭!", Color("ff86ac"))
	_straining = sliding()
	if not input_fire or _cramp > 0.0:
		return
	if not _straining:
		_cramp = CRAMP_TIME
		sound.emit("clunk")
		return
	for item in _held:
		if _slide(item) > 0.0:
			var soonest := _travel + _slide_length() + 0.03
			item.slip = randf_range(soonest, 0.95) if randf() < SLIDE_AGAIN and soonest < 0.95 else INF
	squeezes += 1
	_straining = false
	_squeeze = 1.0
	_glad = 0.6
	sound.emit("squeeze")
	impact.emit(_hub.position, 0.7, Color("ffb3cd"))
	trick("save_claw")
	if played:
		Game.learn("squeeze")


func _carry(delta: float) -> void:
	_travel += delta / _path
	for item: Dictionary in _held.duplicate():
		if _travel >= item.slip:
			_held.erase(item)
			sound.emit("drop")
			var body: RigidBody3D = item.body
			if over_exit(_flat(body) + vel * 0.12):
				# 출구 위에서 놓치면 그대로 출구로 나온다.
				_deliver(item)
				if _held.is_empty():
					state = State.OPEN
					_timer = 0.5
				continue
			body.collision_layer = 2
			body.collision_mask = 2
			body.freeze = false
			body.linear_velocity = Vector3(vel.x, 0, vel.y) * 0.4
			body.position.x = clampf(body.position.x, LEFT + 0.15, RIGHT - 0.15)
			# 출구 칸막이에 걸치면 가까운 쪽으로 비켜 막힘 벽에 끼지 않게 한다.
			var aside := EXIT_EDGE.x + BODY + 0.02 - body.position.x
			var back := body.position.z - (EXIT_EDGE.y - BODY - 0.02)
			if aside > 0.0 and back > 0.0:
				if aside < back:
					body.position.x += aside
				else:
					body.position.z -= back
			_upset = UPSET_TIME
			if _held.is_empty() and Game.level("claw_keep") > 0:
				state = State.MOVE
				finish_attempt()


## 이 자리에서 떨어진 인형이 출구로 들어가는지 알려 준다.
static func over_exit(at: Vector2) -> bool:
	return at.x < EXIT_EDGE.x and at.y > EXIT_EDGE.y


func _deliver(item: Dictionary) -> void:
	var body: RigidBody3D = item.body
	var doll: int = item.doll
	bodies.erase(body)
	_leaving.append(body)
	_spawn_wait = 0.35
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(body, "position", Vector3(EXIT.x, FLOOR - 0.25, EXIT.y), 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(func() -> void:
		_leaving.erase(body)
		body.queue_free()
		release(doll))


func _wake_dolls() -> void:
	for body in bodies:
		body.sleeping = false


func _update_look(delta: float, push: Vector2) -> void:
	# 레버가 빨라지거나 느려지면 집게가 줄에 매달려 크게 흔들린다.
	_swing_vel += (-_swing * 28.0 - _swing_vel * 1.7 - push * 7.0) * delta
	_swing += _swing_vel * delta
	_swing = _swing.limit_length(0.5)
	# 다음 조작을 시작할 수 있게 되거나 다른 인형을 아직 들고 있으면 표정이 돌아온다.
	if state == State.MOVE or not _held.is_empty():
		_upset = maxf(0.0, _upset - delta)
	_glad = maxf(0.0, _glad - delta)
	# 미끄러지기 시작한 것은 _hold_tight가 알아채고 소리를 낸다. 여기서는 끝난 것만 지운다.
	_straining = _straining and sliding()
	_draw(delta)


func _draw(delta: float) -> void:
	var length := maxf(0.05, 2.38 - height - 0.3)
	var hang := Vector3(pos.x + _swing.x * length * 0.35, height, pos.y + _swing.y * length * 0.35)
	var anchor := Vector3(pos.x, 2.36, pos.y)
	_rail.position.x = pos.x
	_trolley.position = anchor + Vector3(0, 0.03, 0)
	claw_at = Vector2(hang.x, hang.z)
	_hub.position = hang
	_hub.rotation = Vector3(-_swing.y * 0.8, 0, _swing.x * 0.8)
	var end := hang + Vector3(0, 0.3 * _hub.scale.y * _face_size, 0)
	var line := anchor - end
	_cable.position = (anchor + end) / 2.0
	_cable.scale = Vector3(1, maxf(0.01, line.length()), 1)
	_cable.rotation = Vector3(atan2(line.z, line.y), 0, -atan2(line.x, line.y))
	# 꽉 쥐는 순간 집게가 움찔하고 다리를 더 오므린다.
	_squeeze = move_toward(_squeeze, 0.0, delta * 3.5)
	_face.basis = Basis(Vector3.FORWARD, sin(Time.get_ticks_msec() * 0.06) * 0.07 if _straining else 0.0).scaled(Vector3(1.0 + 0.22 * _squeeze, 1.0 - 0.16 * _squeeze, 1.0 + 0.22 * _squeeze) * _face_size)
	var angle := 0.12 + 0.2 * _squeeze - (0.1 if _straining else 0.0) if _holding or not _held.is_empty() else lerpf(0.42, -0.62, _open)
	for arm in _fingers:
		(arm.get_node("Finger") as Node3D).rotation.x = lerp_angle((arm.get_node("Finger") as Node3D).rotation.x, angle, minf(1.0, delta * 14.0))
	for item in _held:
		item.blend = minf(1.0, item.blend + delta * 4.0)
		var body: RigidBody3D = item.body
		var sway := Vector3.ZERO
		var slide := _slide(item)
		if slide > 0.0:
			# 곧 떨어질 인형은 바들바들 떨면서 미끄러진다.
			sway = Vector3(sin(Time.get_ticks_msec() * 0.055) * 0.014, -0.085 * slide, 0)
		body.position = (item.from as Vector3).lerp(hang + Vector3(0, -REACH * _hub.scale.y, 0) + item.offset + sway, item.blend)
	var mood := "_sad" if _upset > 0.0 else "_strain" if _straining else "_glad" if _glad > 0.0 else ""
	_face.mesh = Toys.mesh("machines/claw_hub" + mood)
	_stick.rotation = Vector3(input_move.y * 0.35, 0, -input_move.x * 0.35)
	_marker.visible = played and state <= State.DOWN and Game.level("claw_aim") > 0
	if _marker.visible:
		_marker.scale = Vector3(grab_radius(), 0.05, grab_radius())
		_marker.position = Vector3(claw_at.x, _top_doll_height() + 0.015, claw_at.y)


## 집게가 머리 위로 다가오면 저를 뽑아 달라는 듯 그쪽으로 몸을 기울이고 들썩인다. 겉모습만 움직인다.
func _dolls_look_up(delta: float) -> void:
	var eager := state == State.MOVE and (played or _bot != null or mirror) or state == State.DOWN
	var time := Time.get_ticks_msec() / 1000.0
	var follow := 1.0 - exp(-delta * 9.0)
	for body in bodies:
		var look: Node3D = body.get_child(1)
		var gap := claw_at - _flat(body)
		var near := 1.0 - smoothstep(LOOK_NEAR, LOOK_FAR, gap.length()) if eager else 0.0
		if near <= 0.0 and look.quaternion.is_equal_approx(Quaternion.IDENTITY):
			continue
		var lean := Vector3(gap.y, 0, -gap.x)
		var turn := Quaternion.IDENTITY
		if near > 0.0 and lean.length() > 0.01:
			turn = Quaternion(lean.normalized(), near * 0.3 * minf(1.0, lean.length() / 0.12))
		turn *= Quaternion(Vector3.FORWARD, sin(time * 11.0 + body.position.x * 9.0) * 0.07 * near)
		var body_turn := body.basis.get_rotation_quaternion()
		look.quaternion = look.quaternion.slerp(body_turn.inverse() * turn * body_turn, follow)


## 출구에 가까운 인형부터 물결처럼 뛰어오른다. 겉모습만 움직이고 몸은 그대로 둔다.
func _dolls_hop() -> void:
	for body in bodies:
		var look: Node3D = body.get_child(1)
		var home := Vector3(0, -DOLL * 0.49, 0)
		var high := randf_range(0.05, 0.1)
		var tween := look.create_tween()
		tween.tween_interval(_flat(body).distance_to(EXIT) * 0.13)
		tween.tween_method(func(t: float) -> void:
			look.position = home + body.basis.inverse() * Vector3(0, absf(sin(t * TAU)) * high * (1.0 - 0.45 * t), 0), 0.0, 1.0, 0.55)
		tween.tween_callback(func() -> void: look.position = home)


func refill(instant := false) -> void:
	var missing := target_count() - bodies.size()
	if missing <= 0:
		return
	if not instant:
		_spawn(next_doll(), Vector3(randf_range(-0.3, 0.8), 2.25, randf_range(-0.7, 0.55)))
		_spawn_wait = 0.25
		return
	# 첫 층은 자리를 섞어 인형이 골고루 놓이게 한다.
	var columns := range(25)
	columns.shuffle()
	for i in missing:
		var index := bodies.size()
		var column: int = columns[index % 25]
		var spot := Vector3(-0.72 + (column % 5) * 0.36, FLOOR + 0.16 + (index / 25) * 0.29, -0.7 + (column / 5) * 0.34)
		if spot.x < EXIT_EDGE.x + BODY and spot.z > EXIT_EDGE.y - BODY:
			spot.x += 0.55
			spot.y += 0.3
		_spawn(next_doll(), spot + Vector3(randf_range(-0.02, 0.02), 0, randf_range(-0.02, 0.02)))


func _spawn(doll: int, at: Vector3, turn := Vector3.INF, slot := -1) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 2
	body.mass = 0.3
	body.linear_damp = 0.6
	body.angular_damp = 3.0
	body.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	body.center_of_mass = Vector3(0, -0.045, 0)
	var material := PhysicsMaterial.new()
	material.friction = 0.9
	material.bounce = 0.05
	body.physics_material_override = material
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = BODY
	shape.shape = ball
	body.add_child(shape)
	var look := Toys.doll(doll, DOLL)
	look.position.y = -DOLL * 0.49
	body.add_child(look)
	body.set_meta("doll", doll)
	body.set_meta("slot", _free_slot() if slot < 0 or _slots().has(slot) else slot)
	body.position = at
	body.rotation = Vector3(0, randf_range(-0.7, 0.7), 0) if turn == Vector3.INF else turn
	body.freeze = mirror
	add_child(body)
	bodies.append(body)
	return body


func _save_state() -> Dictionary:
	var list := []
	for body in bodies:
		var held := _held.any(func(item: Dictionary) -> bool: return item.body == body)
		var at := body.position if not held else Vector3(0.2, 1.6, 0.0)
		list.append([body.get_meta("doll"), snappedf(at.x, 0.001), snappedf(at.y, 0.001), snappedf(at.z, 0.001),
			snappedf(body.rotation.x, 0.01), snappedf(body.rotation.y, 0.01), snappedf(body.rotation.z, 0.01), body.get_meta("slot")])
	return {"dolls": list, "x": pos.x, "z": pos.y}


func _load_state(state_data: Dictionary) -> void:
	pos = Vector2(state_data.get("x", pos.x), state_data.get("z", pos.y))
	for item: Array in state_data.get("dolls", []):
		if item.size() < 7 or int(item[0]) >= Data.DOLLS.size() or bodies.size() >= target_count():
			continue
		var at := Vector3(clampf(item[1], LEFT, RIGHT), clampf(item[2], FLOOR + 0.1, TOP + 0.5), clampf(item[3], BACK, FRONT))
		_spawn(int(item[0]), at, Vector3(item[4], item[5], item[6]), int(item[7]) if item.size() > 7 else -1)


# ------------------------------------------------------------------ 함께하기
func settled() -> bool:
	return state == State.MOVE and height >= TOP - 0.01 and _leaving.is_empty()


func hand_over() -> Dictionary:
	var result := super()
	_held.clear()
	for body in bodies:
		body.freeze = true
	return result


func _resume(state_data: Dictionary) -> void:
	state = State.MOVE
	vel = Vector2.ZERO
	_holding = false
	_held.clear()
	if not state_data.is_empty():
		_match_state(state_data)
	for body: RigidBody3D in bodies.duplicate():
		if over_exit(_flat(body)):
			# 조작하던 사람의 연결이 끊겼을 때 출구로 떨어지던 인형
			bodies.erase(body)
			body.queue_free()
			release(body.get_meta("doll"))
			continue
		body.freeze = false
		body.linear_velocity = Vector3.ZERO
		body.sleeping = false


## 이미 보이는 인형은 그대로 두고 위치만 정확히 맞춘다.
func _match_state(state_data: Dictionary) -> void:
	pos = Vector2(state_data.get("x", pos.x), state_data.get("z", pos.y)).clamp(Vector2(LEFT, BACK), Vector2(RIGHT, FRONT))
	var kept := {}
	for body: RigidBody3D in bodies.duplicate():
		kept[body.get_meta("slot")] = body
	var missing := []
	for item: Array in state_data.get("dolls", []):
		var body: RigidBody3D = kept.get(int(item[7])) if item.size() > 7 else null
		if body == null or body.get_meta("doll") != int(item[0]):
			missing.append(item)
			continue
		kept.erase(int(item[7]))
		body.position = Vector3(item[1], item[2], item[3])
		body.rotation = Vector3(item[4], item[5], item[6])
	for slot: int in kept:
		_remove_item(slot)
	_load_state({"dolls": missing, "x": pos.x, "z": pos.y})


func _dropping() -> Array[int]:
	var dolls: Array[int] = []
	for body in _leaving:
		dolls.append(body.get_meta("doll"))
	return dolls


func _flags() -> int:
	return state | (8 if not _held.is_empty() else 0) | (16 if _upset > 0.0 else 0) | (32 if _straining else 0) | (64 if _glad > 0.0 else 0)


func _read_flags(flags: int) -> void:
	state = mini(flags & 7, State.OPEN) as State
	_holding = (flags & 8) != 0
	_upset = 1.0 if (flags & 16) != 0 else 0.0
	_straining = (flags & 32) != 0
	_glad = 1.0 if (flags & 64) != 0 else 0.0


func _tool() -> PackedFloat32Array:
	return [pos.x, pos.y, height, _open, _swing.x, _swing.y]


func _set_tool(values: PackedFloat32Array) -> void:
	pos = Vector2(values[0], values[1])
	height = values[2]
	_open = values[3]
	_swing = Vector2(values[4], values[5])


func _slots() -> Array:
	return (bodies + _leaving).map(func(body: RigidBody3D) -> int: return body.get_meta("slot"))


func _body(slot: int) -> RigidBody3D:
	for body in bodies:
		if body.get_meta("slot") == slot:
			return body
	return null


## 종류 1바이트, 위치 6바이트(mm), 회전 4바이트.
func _item_bytes() -> int:
	return 11


func _items(full: bool) -> Dictionary:
	var items := {}
	for body: RigidBody3D in bodies + _leaving:
		var data := PackedByteArray()
		if full or not body.sleeping:
			data.resize(11)
			data[0] = body.get_meta("doll")
			var at := body.position * 1000.0
			var turn := Vector4(body.quaternion.x, body.quaternion.y, body.quaternion.z, body.quaternion.w) * 127.0
			for i in 3:
				data.encode_s16(1 + i * 2, roundi(at[i]))
			for i in 4:
				data.encode_s8(7 + i, roundi(turn[i]))
		items[body.get_meta("slot")] = data
	return items


func _read_item(feed: StreamPeerBuffer, slot: int, doll: int) -> Array:
	var at := Vector3(feed.get_16(), feed.get_16(), feed.get_16()) / 1000.0
	var turn := Quaternion(feed.get_8(), feed.get_8(), feed.get_8(), feed.get_8())
	turn = turn.normalized() if turn.length_squared() > 1.0 else Quaternion.IDENTITY
	var goal := Transform3D(Basis(turn), at)
	var body := _body(slot)
	if body and body.get_meta("doll") != doll:
		_remove_item(slot)
		body = null
	if body == null:
		body = _spawn(doll, at, goal.basis.get_euler(), slot)
	return [body.transform, goal]


func _move_item(slot: int, from: Variant, to: Variant, weight: float) -> void:
	var body := _body(slot)
	if body:
		body.transform = (from as Transform3D).interpolate_with(to, weight)


func _remove_item(slot: int) -> void:
	var body := _body(slot)
	if body:
		bodies.erase(body)
		body.queue_free()


func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 2.36, 2.85)).looking_at(Vector3(0, 1.38, -0.1))
