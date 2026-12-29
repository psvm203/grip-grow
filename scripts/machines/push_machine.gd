class_name PushMachine
extends ShelfMachine
## 밀어내기: 봉으로 인형을 조금씩 밀어 선반 뒤로 떨어뜨린다. 한 번 밀고 나면 봉이 처음 자리로 돌아온다.

enum State { MOVE, EXTEND, RETRACT, RETURN }

const HOME_Z := 0.72
const BOARD := 0.018
## 인형이 얼마나 쉽게 도는지 정하는 회전 반지름(m). 작을수록 한쪽을 밀었을 때 많이 돈다.
const GYRATION := 0.075
const MAX_TURN := 1.9

var state := State.MOVE
var rod := Vector2.ZERO
var vel := Vector2.ZERO
var tip := HOME_Z

var _timer := 0.0
var _rod_node: Node3D
var _tip_node: MeshInstance3D
var _carriage: Node3D
var _bar: Node3D
var _marker: MeshInstance3D
var _stick: Node3D


func _build_tool() -> void:
	_rod_node = Node3D.new()
	add_child(_rod_node)
	_rod_node.add_child(Toys.make("machines/rod"))
	_tip_node = Toys.make("machines/rod_tip")
	_rod_node.add_child(_tip_node)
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
	# 모형의 반지름은 0.1m다.
	_tip_node.scale = Vector3(thickness() / 0.1, thickness() / 0.1, 1.0)


## 봉이 쉬는 자리.
func home() -> Vector2:
	return Vector2(0.0, tier_floor(0) + size * 0.5)


## 봉 끝의 반지름.
func thickness() -> float:
	return Data.rod_radius(Game.level("push_head"))


func move_speed() -> float:
	return 0.5 * Game.boost("push_speed")


func rod_speed() -> float:
	return 0.5 * Game.boost("push_speed")


## 정중앙을 맞혔을 때 일반 인형이 밀리는 거리(m).
func push_distance() -> float:
	return 0.12 * Game.boost("push_force") * Game.boost("push_slick")


func busy() -> bool:
	return state != State.MOVE


func _step_tool(delta: float) -> void:
	match state:
		State.MOVE:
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
	_rod_node.position = Vector3(rod.x, rod.y, tip)
	_carriage.position = Vector3(rod.x, rod.y, HOME_Z + 0.05)
	_bar.position = Vector3(rod.x, 1.7, HOME_Z + 0.1)
	_marker.visible = state == State.MOVE and (played or auto)
	if _marker.visible:
		_marker.position = Vector3(rod.x, rod.y, _first_contact())
	_stick.rotation = Vector3(input_move.y * 0.35, 0, -input_move.x * 0.35)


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
	for toy in standing():
		if _reaches(toy):
			nearest = maxf(nearest, toy.z + radius)
	return nearest


func _touch_toys() -> bool:
	var first := -INF
	for toy in standing():
		if _reaches(toy):
			first = maxf(first, toy.z + radius)
	if tip > first:
		return false
	var best := 0.0
	for toy in standing():
		# 굵은 봉은 비슷한 깊이에 있는 인형을 함께 민다.
		if _reaches(toy) and toy.z + radius > first - 0.09:
			best = maxf(best, _push(toy))
	sound.emit("bonk")
	if best > 0.85:
		message.emit("한가운데!", Color("ff9a76"))
	return true


## 봉과 인형이 맞닿은 부분의 가운데가 인형의 중심에서 벗어난 거리. gap은 봉에서 인형까지의 거리다.
static func _contact(gap: float, half: float, thick: float) -> float:
	return (maxf(-half, -gap - thick) + minf(half, -gap + thick)) / 2.0


## 인형 하나를 밀고 정확도(0~1)를 돌려준다. 한쪽을 밀면 그쪽은 뒤로 가고 반대쪽은 앞으로 나오며 돈다.
func _push(toy: Toy) -> float:
	var arm := _contact(toy.x - rod.x, radius, thickness())
	var lift := _contact(toy_center(toy).y - rod.y, size * 0.48, thickness()) / (size * 0.48)
	var power := push_distance() / weight(toy) * (1.0 - 0.6 * lift * lift)
	var spread := GYRATION * GYRATION + arm * arm
	var straight := GYRATION * GYRATION / spread
	var turn := clampf(power * arm / spread, -MAX_TURN, MAX_TURN)
	var side := -arm / radius * 0.45
	toy.vel = Vector2(sin(side), -cos(side)) * slide_speed(power * straight)
	toy.spin = signf(turn) * sqrt(2.0 * SPIN_BRAKE * absf(turn))
	return straight * (1.0 - 0.6 * lift * lift)


func _save_state() -> Dictionary:
	var result := super()
	result.x = rod.x
	result.y = rod.y
	return result


func _load_state(state_data: Dictionary) -> void:
	super(state_data)
	rod = Vector2(state_data.get("x", rod.x), state_data.get("y", rod.y))


func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0.55, 2.15, 3.15)).looking_at(Vector3(0.02, 1.62, 0))
