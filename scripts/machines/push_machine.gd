class_name PushMachine
extends ShelfMachine
## 밀어내기: 봉으로 인형을 조금씩 밀어 선반 뒤로 떨어뜨린다.

enum State { MOVE, EXTEND, RETRACT, SETTLE }

const HOME_Z := 0.72
const HEAD := 0.085

var state := State.MOVE
var rod := Vector2(0.0, 1.5)
var vel := Vector2.ZERO
var tip := HOME_Z

var _timer := 0.0
var _rod_node: Node3D
var _head_node: MeshInstance3D
var _carriage: Node3D
var _bar: Node3D
var _marker: MeshInstance3D
var _stick: Node3D


func _build_tool() -> void:
	_rod_node = Node3D.new()
	add_child(_rod_node)
	_rod_node.add_child(Toys.make("machines/rod"))
	_head_node = Toys.box(Vector3(1, 0.13, 0.05), Color("ff9a76"), 0.6)
	_head_node.position.z = 0.03
	_rod_node.add_child(_head_node)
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
	rod.y = tier_floor(0) + size * 0.5
	_apply_levels()


func _apply_levels() -> void:
	_head_node.scale.x = half_width() * 2.0
	_head_node.visible = Game.level("push_head") > 0


func half_width() -> float:
	return HEAD + 0.06 * Game.level("push_head")


func move_speed() -> float:
	return 0.36 * Game.boost("push_speed")


func rod_speed() -> float:
	return 0.5 * Game.boost("push_speed")


## 정중앙을 맞혔을 때 일반 인형이 밀리는 거리(m).
func push_distance() -> float:
	return 0.097 * Game.boost("push_force") * Game.boost("push_slick")


func busy() -> bool:
	return state != State.MOVE


func _step_tool(delta: float) -> void:
	match state:
		State.MOVE:
			vel = vel.move_toward(Vector2(input_move.x, -input_move.y) * move_speed(), move_speed() * 6.0 * delta)
			rod += vel * delta
			var low := tier_floor(0) + 0.05
			var high := tier_floor(tiers - 1) + size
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
			if _touch_board() or _touch_toys() or tip < shelf_back + 0.03:
				state = State.RETRACT
		State.RETRACT:
			tip = move_toward(tip, HOME_Z, rod_speed() * delta)
			if tip >= HOME_Z:
				state = State.SETTLE
				_timer = 0.3
		State.SETTLE:
			_timer -= delta
			if _timer <= 0.0 and not toys_moving():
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
	for tier in tiers:
		if absf(rod.y - (tier_floor(tier) - 0.018)) < 0.05:
			sound.emit("clunk")
			message.emit("선반에 걸렸어요", Color("b9b2c4"))
			tip = SHELF_FRONT
			return true
	return false


func _reaches(toy: Toy) -> bool:
	return absf(rod.y - toy_center(toy).y) < size * 0.5 + 0.03 and absf(rod.x - toy.x) < radius + half_width() * 0.9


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
		# 넓은 머리는 비슷한 깊이에 있는 인형을 함께 민다.
		if _reaches(toy) and toy.z + radius > first - 0.09:
			best = maxf(best, _push(toy))
	sound.emit("bonk")
	if best > 0.8:
		message.emit("한가운데!", Color("ff9a76"))
	return true


## 인형 하나를 밀고 정확도(0~1)를 돌려준다.
func _push(toy: Toy) -> float:
	var side := toy.x - rod.x
	# 넓은 머리의 평평한 부분에 닿으면 중심에 맞은 것으로 본다.
	var off := maxf(0.0, absf(side) - (half_width() - HEAD)) / (radius + HEAD)
	var high := absf(rod.y - toy_center(toy).y) / (size * 0.6)
	var accuracy := clampf(1.0 - sqrt(off * off + high * high * 0.6), 0.0, 1.0)
	var distance := push_distance() * lerpf(0.15, 1.0, pow(accuracy, 1.3)) / toy.mass()
	var angle := clampf(side / (radius + half_width()), -1.0, 1.0) * 0.7 * (1.0 - accuracy)
	toy.vel = Vector2(sin(angle), -cos(angle)) * slide_speed(distance)
	toy.spin += -signf(side) * (1.0 - accuracy) * 3.2
	return accuracy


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


func status() -> String:
	return "정중앙을 맞힐수록 멀리 밀려요"
