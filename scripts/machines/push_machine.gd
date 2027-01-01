class_name PushMachine
extends ShelfMachine
## 밀어내기: 봉으로 인형을 조금씩 밀어 선반 뒤로 떨어뜨린다. 가운데를 맞히지 못하면 인형은 제자리에서 돌기만 한다.
## 한 번 밀고 나면 봉이 처음 자리로 돌아온다.

enum State { MOVE, EXTEND, RETRACT, RETURN }

const HOME_Z := 0.72
const BOARD := 0.018
## 봉이 쉴 때 받침 뒤로 남는 길이(m). 뻗을 때만 길어져 아랫줄 인형을 가리지 않는다.
const STUB := 0.3
## 중심에서 이만큼(m) 벗어나면 미는 힘의 절반이 인형을 돌리는 데 쓰인다. 작을수록 정확하게 맞혀야 한다.
const GYRATION := 0.045
## 완전히 빗맞혔을 때 도는 각도(rad).
const MAX_TURN := 3.0

var state := State.MOVE
var rod := Vector2.ZERO
var vel := Vector2.ZERO
var tip := HOME_Z

var _timer := 0.0
var _refused := false
## 빈 선반을 한꺼번에 다시 채우는 중인지.
var _restocking := false
var _rod_node: Node3D
var _carriage: Node3D
var _bar: Node3D
var _marker: MeshInstance3D
var _stick: Node3D


func _build_tool() -> void:
	_rod_node = Toys.make("machines/rod")
	add_child(_rod_node)
	_carriage = Toys.make("machines/rod_carriage", 0.62)
	add_child(_carriage)
	_bar = Toys.box(Vector3(0.025, 1.5, 0.025), Color("dfe4f2"), 0.3)
	var rail := (_bar as MeshInstance3D).material_override as StandardMaterial3D
	rail.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rail.albedo_color.a = 0.4
	(_bar as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bar)
	_marker = MeshInstance3D.new()
	var dot := SphereMesh.new()
	dot.radius = 0.026
	dot.height = 0.052
	_marker.mesh = dot
	var glow := Toys.paint(Color("ff5f7f"))
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.no_depth_test = true
	_marker.material_override = glow
	add_child(_marker)
	_stick = Toys.make("machines/joystick")
	_stick.position = Vector3(-0.2, 0.93, 1.07)
	add_child(_stick)
	rod = home()
	_apply_levels()


func _apply_levels() -> void:
	# 모형의 반지름은 0.1m다. 처음부터 끝까지 굵기가 같다.
	_rod_node.scale = Vector3(thickness() / 0.1, thickness() / 0.1, _rod_node.scale.z)
	_carriage.scale = Vector3.ONE * maxf(0.62, thickness() / 0.08)


func columns() -> int:
	return 4


func column_gap() -> float:
	return 0.48


## 봉이 쉬는 자리.
func home() -> Vector2:
	return Vector2(0.0, tier_floor(0) + size * 0.5)


## 봉의 반지름.
func thickness() -> float:
	return Data.rod_radius(level("push_head"))


func move_speed() -> float:
	return 0.5 * boost("push_speed")


func rod_speed() -> float:
	return 0.5 * boost("push_speed")


## 정중앙을 맞혔을 때 일반 인형이 밀리는 거리(m).
func push_distance() -> float:
	return 0.215 * boost("push_force") * boost("push_slick")


func busy() -> bool:
	return state != State.MOVE


func _step_tool(delta: float) -> void:
	delta = hand_time(delta, move_speed()) if state == State.MOVE else delta * Game.rush()
	match state:
		State.MOVE:
			_check_credit()
			vel = vel.move_toward(Vector2(input_move.x, -input_move.y) * move_speed(), move_speed() * 6.0 * delta)
			rod += vel * delta
			var low := tier_floor(0) + 0.05
			var high := tier_floor(TIERS - 1) + size
			var limited := rod.clamp(Vector2(LEFT + 0.1, low), Vector2(RIGHT - 0.1, high))
			if limited.x != rod.x:
				vel.x = 0.0
			if limited.y != rod.y:
				vel.y = 0.0
			rod = limited
			if input_fire and pay():
				state = State.EXTEND
				vel = Vector2.ZERO
				sound.emit("rod")
		State.EXTEND:
			tip -= rod_speed() * delta
			_slip_between_boards(delta)
			if _touch_board() or _touch_toys() or tip < shelf_back + 0.03:
				state = State.RETRACT
		State.RETRACT:
			tip = move_toward(tip, HOME_Z, rod_speed() * delta)
			if tip >= HOME_Z:
				state = State.RETURN
				_timer = 0.3
		State.RETURN:
			_timer -= delta
			rod = rod.move_toward(home(), move_speed() * 2.2 * delta)
			if _timer <= 0.0 and rod == home() and not toys_moving():
				state = State.MOVE
				finish_attempt()
	_draw_rod()


func _draw_rod() -> void:
	_rod_node.position = Vector3(rod.x, rod.y, tip)
	# 모형의 길이는 1.4m다.
	_rod_node.scale.z = (HOME_Z + STUB - tip) / 1.4
	_carriage.position = Vector3(rod.x, rod.y, HOME_Z + 0.05)
	_bar.position = Vector3(rod.x, 1.7, HOME_Z + 0.1)
	_marker.visible = state == State.MOVE and played
	if _marker.visible:
		_marker.position = Vector3(rod.x, rod.y, _first_contact())
	_stick.rotation = Vector3(input_move.y * 0.35, 0, -input_move.x * 0.35)


## 크레딧이 없으면 봉을 움직일 수도 없다. 움직이려고 할 때 한 번만 알려 준다.
func _check_credit() -> void:
	var moving := input_move != Vector2.ZERO
	if moving and not free_play and not on_shift and not Game.can_play():
		if not _refused:
			refuse()
		input_move = Vector2.ZERO
	_refused = moving


## 봉이 선반 판에 걸리면 더 뻗지 못한다.
func _touch_board() -> bool:
	if tip > SHELF_FRONT:
		return false
	for tier in TIERS:
		if absf(rod.y - (tier_floor(tier) - BOARD)) < 0.05:
			sound.emit("clunk")
			message.emit("선반에 걸렸어요", Color("b9b2c4"))
			tip = SHELF_FRONT
			return true
	return false


## 굵은 봉이 선반 판을 뚫고 지나가지 않게 위나 아래로 조금 비켜 준다.
func _slip_between_boards(delta: float) -> void:
	for tier in TIERS:
		var gap := rod.y - (tier_floor(tier) - BOARD)
		var need := thickness() + BOARD
		if absf(gap) >= 0.05 and absf(gap) < need:
			rod.y = move_toward(rod.y, rod.y - gap + signf(gap) * need, delta * 0.8)


func _reaches(toy: Toy) -> bool:
	return absf(rod.y - toy_center(toy).y) < size * 0.48 + thickness() * 0.8 and absf(rod.x - toy.x) < radius + thickness() * 0.8


func _first_contact() -> float:
	var nearest := shelf_back
	for toy in solid():
		if _reaches(toy):
			nearest = maxf(nearest, toy.z + radius)
	return nearest


func _touch_toys() -> bool:
	var first := -INF
	for toy in solid():
		if _reaches(toy):
			first = maxf(first, toy.z + radius)
	if tip > first:
		return false
	var best := 0.0
	for toy in solid():
		# 굵은 봉은 비슷한 깊이에 있는 인형을 함께 민다.
		if _reaches(toy) and toy.z + radius > first - 0.09:
			best = maxf(best, 1.0 - absf(toy.x - rod.x) / (radius + thickness()))
			_push(toy)
	sound.emit("bonk")
	impact.emit(Vector3(rod.x, rod.y, first), 0.25 + 0.75 * best * best, Color("fff3c4"))
	return true


## 봉과 인형이 맞닿은 부분의 가운데가 인형의 중심에서 벗어난 거리. gap은 봉에서 인형까지의 거리다.
static func _contact(gap: float, half: float, thick: float) -> float:
	return (maxf(-half, -gap - thick) + minf(half, -gap + thick)) / 2.0


## 인형 하나를 민다. 한쪽을 밀면 그쪽으로 돌면서 좌우로 흔들릴 뿐 뒤로는 거의 가지 않는다.
func _push(toy: Toy) -> void:
	var arm := _contact(toy.x - rod.x, radius, thickness())
	var lift := _contact(toy_center(toy).y - rod.y, size * 0.48, thickness()) / (size * 0.48)
	var power := push_distance() / weight(toy) * (1.0 - 0.6 * lift * lift)
	var straight := GYRATION * GYRATION / (GYRATION * GYRATION + arm * arm)
	var side := -arm / radius * 0.3
	toy.vel = Vector2(sin(side), -cos(side)) * slide_speed(power * straight)
	toy.yaw_goal += signf(arm) * MAX_TURN * (1.0 - straight)


func _on_fallen(toy: Toy) -> void:
	if toy.tier == TIERS - 1:
		trick("top_push")


## 빈자리에는 정해진 시간마다 인형이 하나씩 들어온다. 모두 뽑아 선반이 비면 기다리지 않고 다시 다 채운다.
func _restock(delta: float) -> void:
	var count := toys.size()
	if count >= target_count():
		_restocking = false
		_refill_wait = stock_time()
		return
	if count == 0 and not _restocking:
		_restocking = true
		_refill_wait = 0.5
	# 기다리는 동안 재입고 시간을 줄이면 남은 시간도 바로 줄어든다.
	_refill_wait = minf(_refill_wait, stock_time()) - delta
	if _refill_wait > 0.0:
		return
	refill()
	# 밀려난 인형이 자리를 막고 있으면 조금 뒤에 다시 넣어 본다.
	_refill_wait = REFILL if _restocking else 1.0 if toys.size() == count else stock_time()


func _save_state() -> Dictionary:
	var result := super()
	result.x = rod.x
	result.y = rod.y
	result.wait = snappedf(_refill_wait, 0.1)
	return result


func _load_state(state_data: Dictionary) -> void:
	super(state_data)
	rod = Vector2(state_data.get("x", rod.x), state_data.get("y", rod.y))
	_refill_wait = clampf(state_data.get("wait", stock_time()), 0.0, stock_time())


func _resume(state_data: Dictionary) -> void:
	super(state_data)
	state = State.MOVE
	vel = Vector2.ZERO
	tip = HOME_Z


func _set_round(_saved: Dictionary) -> void:
	state = State.MOVE
	vel = Vector2.ZERO
	tip = HOME_Z
	rod = home()


func grips() -> Array[Vector3]:
	return [_stick.transform * STICK_TOP, BUTTON_AT]


func strokes() -> int:
	return int(busy())


func _flags() -> int:
	return state


func _read_flags(flags: int) -> void:
	state = mini(flags, State.RETURN) as State


func _tool() -> PackedFloat32Array:
	return [rod.x, rod.y, tip]


func _set_tool(values: PackedFloat32Array) -> void:
	rod = Vector2(values[0], values[1])
	tip = values[2]


func _draw(delta: float) -> void:
	super(delta)
	_draw_rod()


func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0.55, 2.15, 3.15)).looking_at(Vector3(0.02, 1.62, 0))
