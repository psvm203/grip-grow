class_name BowlMachine
extends ShelfMachine
## 볼링: 공을 굴려 볼링핀처럼 세모꼴로 선 인형을 쓰러뜨린다.
## 자리를 잡고, 좌우로 흔들리는 화살표가 원하는 쪽을 가리킬 때 굴린다. 기울거나 밀려난 인형은 다음 시도에도 그대로다.

enum State { AIM, ROLL, BACK }

## 핀이 서는 줄. 앞줄에 1개, 뒤로 갈수록 하나씩 늘어난다.
const PIN_ROWS := 4
const PIN_GAP := Vector2(0.37, 0.235)
const HEAD_Z := 0.02
const PIN_SIZE := 0.34
## 공이 출발하는 자리와 핀 뒤의 구덩이.
const START_Z := 0.7
const PIT_Z := -0.84
## 공이 좌우로 움직일 수 있는 거리와 옆 벽.
const REACH := 0.78
const SIDE := 0.94
const BALL := 0.092
const ROLL_SPEED := 2.4
## 공의 무게. 가벼울수록 인형에 부딪칠 때 많이 느려진다.
const HEFT := 1.0
## 공이 이보다(m/s) 느려지면 멈춘 것으로 친다.
const TOO_SLOW := 0.25
const MOVE_SPEED := 0.75
## 화살표가 흔들리는 가장 큰 각도(라디안)와 빠르기.
const SWING_WIDE := 0.5
const SWING_FAST := 2.7
const RETURN_TIME := 3.0
const NEXT_TIME := 0.6
## 정면으로 맞은 인형이 기우는 정도(라디안)와 미끄러지는 거리(m).
const TIP := 0.1
const SLIDE := 0.01
## 공이 지나가며 인형을 밀어내는 정도. 1이면 공에 닿지 않을 때까지 밀려난다.
const SHOVE := 0.3
## 쓰러지는 인형이 옆 인형을 기울이는 정도.
const DOMINO := 0.06

var state := State.AIM
var ball := Vector2(0.0, START_Z)
var roll := Vector2.ZERO
var ammo := 0

var _speed := 0.0
var _phase := 0.0
var _wait := 0.0
var _settle := 0.0
var _in_attempt := false
var _ball_node: MeshInstance3D
var _arrow: Node3D
var _touched: Array[Toy] = []
## 이번 공으로 쓰러뜨린 인형 수.
var _felled := 0
var _rolls := -1
## 따라 보여 줄 때 공이 구른 거리.
var _shown := Vector2.INF


func _build_shelf() -> void:
	lines = 1
	size = PIN_SIZE
	radius = size * 0.4
	shelf_back = PIT_Z


func _build_tool() -> void:
	_ball_node = Toys.make("machines/bowling_ball")
	add_child(_ball_node)
	_arrow = Node3D.new()
	add_child(_arrow)
	for i in 4:
		var dot := Toys.make("machines/bowl_arrow", 0.13 - i * 0.012)
		dot.position = Vector3(0, 0, -0.22 - i * 0.13)
		dot.set_instance_shader_parameter("glow", 0.5)
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_arrow.add_child(dot)
	_apply_levels()


func _apply_levels() -> void:
	ammo = mini(ammo, ball_total())
	_ball_node.scale = Vector3.ONE * ball_radius()


func target_count() -> int:
	return PIN_ROWS * (PIN_ROWS + 1) / 2


func tier_floor(_tier: int) -> float:
	return FLOOR


func weight(toy: Toy) -> float:
	return toy.mass()


func ball_total() -> int:
	return 1 + level("bowl_count")


func ball_radius() -> float:
	return BALL * boost("bowl_size")


func power() -> float:
	return boost("bowl_power")


func domino() -> float:
	return DOMINO * boost("bowl_domino")


func return_time() -> float:
	return RETURN_TIME * boost("bowl_reload")


## 화살표가 가리키는 각도. 0이면 똑바로 앞이고, 양수이면 오른쪽이다.
func angle() -> float:
	return sin(_phase) * SWING_WIDE


func swing_speed() -> float:
	return SWING_FAST * boost("bowl_slow")


func busy() -> bool:
	return _in_attempt


func pin_spot(index: int) -> Vector2:
	var row := 0
	while index > row:
		index -= row + 1
		row += 1
	return Vector2((index - row / 2.0) * PIN_GAP.x, HEAD_Z - row * PIN_GAP.y)


func _free_spot() -> Vector3:
	# 뒷줄부터 채워 앞을 가리지 않는다.
	for i in range(target_count() - 1, -1, -1):
		var spot := pin_spot(i)
		if not standing().any(func(toy: Toy) -> bool: return Vector2(toy.x, toy.z).distance_to(spot) < radius * 1.7):
			return Vector3(spot.x, 0, spot.y)
	return Vector3.INF


func _step_tool(delta: float) -> void:
	match state:
		State.AIM:
			_phase = wrapf(_phase + swing_speed() * delta, -PI, PI)
			if input_aiming:
				_speed = 0.0
				ball.x = move_toward(ball.x, clampf(input_aim.x, -REACH, REACH), MOVE_SPEED * 2.4 * delta)
			else:
				_speed = move_toward(_speed, input_move.x * MOVE_SPEED, MOVE_SPEED * 5.0 * delta)
				ball.x = clampf(ball.x + _speed * delta, -REACH, REACH)
			if input_fire:
				_roll_ball()
		State.ROLL:
			_run_ball(delta * Game.rush())
		State.BACK:
			_wait -= delta * Game.rush()
			if _wait <= 0.0 and (ammo > 0 or not toys_moving()):
				_ball_back()
	if _in_attempt and ammo == 0 and state != State.ROLL and not toys_moving():
		_settle -= delta
		if _settle <= 0.0:
			_in_attempt = false
			finish_attempt()
	else:
		_settle = 0.25
	_draw_ball()


func _ball_back() -> void:
	state = State.AIM
	ball = Vector2(0.0, START_Z)
	_speed = 0.0
	_shown = Vector2.INF


func _roll_ball() -> void:
	if ammo <= 0:
		if _in_attempt or not pay():
			return
		_in_attempt = true
		ammo = ball_total()
	ammo -= 1
	_rolls = (_rolls + 1) % 256
	state = State.ROLL
	roll = Vector2(sin(angle()), -cos(angle())) * ROLL_SPEED
	_touched.clear()
	_felled = 0
	sound.emit("roll")


func _run_ball(delta: float) -> void:
	# 빠른 공이 인형을 뚫고 지나가지 않도록 나누어 계산한다.
	var steps := maxi(1, ceili(roll.length() * delta / 0.03))
	for i in steps:
		ball += roll * delta / steps
		var side := SIDE - ball_radius()
		if absf(ball.x) > side:
			ball.x = clampf(ball.x, -side, side)
			roll.x *= -0.75
			sound.emit("clunk")
		_bump_toys()
	if ball.y < PIT_Z or roll.length() < TOO_SLOW:
		state = State.BACK
		# 남은 공은 바로 올라오고, 다 굴리면 공이 돌아오기를 기다린다.
		_wait = return_time() if ammo == 0 else NEXT_TIME
		sound.emit("clunk")


func _bump_toys() -> void:
	var reach := ball_radius() + radius
	for toy in solid():
		var gap := Vector2(toy.x, toy.z) - ball
		var distance := gap.length()
		if distance >= reach or distance < 0.001:
			continue
		var normal := gap / distance
		var speed := roll.dot(normal)
		# 겹친 만큼 비켜서게 해 공이 인형 속에 끼지 않게 한다.
		toy.x += normal.x * (reach - distance) * SHOVE
		toy.z += normal.y * (reach - distance) * SHOVE * 0.1
		if speed <= 0.1 or _touched.has(toy):
			continue
		_touched.append(toy)
		var hard := speed / ROLL_SPEED
		_knock(toy, normal, hard * power() / weight(toy))
		var heavy := weight(toy) / (weight(toy) + HEFT * power())
		roll -= normal * speed * heavy * 1.25
		sound.emit("bonk")
		impact.emit(Vector3(toy.x, FLOOR + size * 0.5, toy.z + radius), clampf(hard, 0.3, 1.0), Color("ffe9a0"))


## 인형을 normal 쪽으로 민다. force는 부딪힌 세기(1이 정면)다.
func _knock(toy: Toy, normal: Vector2, force: float) -> void:
	toy.vel += normal * slide_speed(SLIDE * force)
	toy.tilt_target += TIP * force
	toy.yaw_goal += normal.x * 0.9 * force


## 쓰러지는 인형은 뒤로 넘어지며 뒤와 옆의 인형을 건드린다.
func _start_fall(toy: Toy) -> void:
	super(toy)
	toy.drop.y = 1.5
	_felled += 1
	if _felled > 1:
		trick("multi_bowl", _felled)
	for other in solid():
		if other == toy:
			continue
		var gap := Vector2(other.x - toy.x, other.z - toy.z)
		if gap.length() < radius * 3.4 and gap.y < 0.08:
			_knock(other, gap.normalized(), domino() / weight(other) / TIP)


func _draw_ball() -> void:
	var at := Vector3(ball.x, FLOOR + ball_radius(), ball.y)
	var shown := state != State.BACK
	_ball_node.visible = shown
	if _shown != Vector2.INF:
		var way := ball - _shown
		if way.length() > 0.0005:
			_ball_node.rotate(Vector3(way.y, 0, -way.x).normalized(), way.length() / ball_radius())
	_shown = ball
	_ball_node.position = at
	_arrow.visible = state == State.AIM and (played or on_shift or mirror)
	_arrow.position = Vector3(ball.x, FLOOR + 0.02, ball.y)
	_arrow.rotation.y = -angle()
	for i in _arrow.get_child_count():
		var dot := _arrow.get_child(i) as Node3D
		dot.position.y = 0.006 * sin(_phase * 3.0 - i)


func uses_mouse() -> bool:
	return true


## 화면의 마우스 위치를 공이 놓이는 바닥의 자리로 바꾼다.
func aim_from_ray(origin: Vector3, direction: Vector3) -> void:
	var from := to_local(origin)
	var along := global_basis.inverse() * direction
	if absf(along.y) < 0.001:
		return
	var hit := from + along * ((FLOOR + BALL - from.y) / along.y)
	# 멀리 있는 핀을 가리켜도 그 줄에 공을 놓는다.
	input_aim = Vector2(hit.x if (hit.z - from.z) * along.z > 0.0 else from.x, 0.0)
	input_aiming = true


func _save_state() -> Dictionary:
	var result := super()
	result.ammo = int(_player_round().get("ammo", 0))
	return result


func _load_state(saved: Dictionary) -> void:
	super(saved)
	ammo = clampi(int(saved.get("ammo", 0)), 0, ball_total())
	_in_attempt = ammo > 0


func settled() -> bool:
	return state != State.ROLL and not toys_moving() and (ammo > 0 or not _in_attempt)


func _round() -> Dictionary:
	return {"ammo": ammo}


func _set_round(saved: Dictionary) -> void:
	ammo = mini(int(saved.get("ammo", 0)), ball_total())
	_in_attempt = ammo > 0
	_ball_back()


func _resume(saved: Dictionary) -> void:
	super(saved)
	ammo = clampi(int(saved.get("ammo", ammo)), 0, ball_total())
	_in_attempt = ammo > 0
	_ball_back()


func hand_over() -> Dictionary:
	_rolls = -1
	return super()


func grips() -> Array[Vector3]:
	return [Vector3(clampf(ball.x, -0.4, 0.2) * 0.4 - 0.1, 1.0, 1.05), BUTTON_AT]


func strokes() -> int:
	return maxi(0, _rolls)


func shots() -> Array[int]:
	var total := ball_total()
	return [ammo if _in_attempt else total, total]


func _flags() -> int:
	return state


func _read_flags(flags: int) -> void:
	state = clampi(flags, State.AIM, State.BACK) as State


func _tool() -> PackedFloat32Array:
	return [ball.x, ball.y, _phase]


func _set_tool(values: PackedFloat32Array) -> void:
	ball = Vector2(values[0], values[1])
	_phase = values[2]


## 굴린 횟수와 남은 공을 함께 보낸다.
func _write_items(out: StreamPeerBuffer, full: bool) -> void:
	out.put_u8(maxi(0, _rolls))
	out.put_u8(ammo)
	super(out, full)


func _read_items(feed: StreamPeerBuffer) -> void:
	_rolls = feed.get_u8()
	ammo = feed.get_u8()
	super(feed)


func _draw(delta: float) -> void:
	super(delta)
	_draw_ball()


func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 2.35, 2.95)).looking_at(Vector3(0, 1.28, -0.1))
