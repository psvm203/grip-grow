class_name SoccerTrial
extends TrialMachine
## 축구: 골키퍼가 지키는 골대에 공 다섯 개를 찬다. 두 골부터 인형을 받는다. 찰 곳을 겨누고, 누르고 있다가 놓으면 찬다.
## 오래 누를수록 공이 빨라 막기 어렵지만, 막대가 끝까지 차면 공이 뜬다. 골키퍼는 겨눈 쪽으로 조금씩 따라오다가 공을 보고 몸을 날린다.

const BALLS := 5
const GOAL_Z := -0.62
const HALF := 0.74
const TALL := 0.56
const GROUND := FLOOR + 0.025
const SPOT := Vector3(0, GROUND + 0.085, 0.58)
const RADIUS := 0.085
const CHARGE := 0.85
## 힘이 이만큼을 넘으면 공이 골대 위로 뜬다.
const SAFE := 0.88
## 공이 골대까지 가는 시간(초): 약할 때와 셀 때.
const FLIGHT := Vector2(0.95, 0.42)
## 골키퍼가 몸을 날리기까지 걸리는 시간(초)과, 몸을 날리는 빠르기(m/s), 막는 거리.
const REACT := 0.18
const DIVE := 1.05
const CATCH := 0.18

var kicked := 0
var goals := 0
var aim := Vector2(0, 0.28)
var power := 0.0
var _state := "aim"
var _age := 0.0
var _press := false
var _from := SPOT
var _to := Vector3.ZERO
var _travel := 0.6
var _bend := 0.0
var _keeper_x := 0.0
var _keeper_y := 0.0
var _guess := 0.0
var _saved := false
var _velocity := Vector3.ZERO
var _results: Array[int] = []
var _ball: MeshInstance3D
var _keeper: Node3D
var _gloves: Array[MeshInstance3D] = []
var _kicker: MeshInstance3D
var _mark: Node3D
var _bar: MeshInstance3D
var _bar_back: MeshInstance3D
var _lamps: Array[MeshInstance3D] = []


func _set_up() -> void:
	block(Vector3(1.98, 0.02, 1.68), Vector3(0, FLOOR + 0.012, -0.05), Color("a9dea0"))
	for i in 3:
		block(Vector3(1.98, 0.002, 0.28), Vector3(0, FLOOR + 0.0235, -0.6 + i * 0.56), Color("b9e8af"))
	block(Vector3(1.7, 0.003, 0.022), Vector3(0, FLOOR + 0.0255, GOAL_Z + 0.02), Color("fffaf6"))
	block(Vector3(0.07, 0.003, 0.07), Vector3(0, FLOOR + 0.0255, SPOT.z), Color("fffaf6"))
	model("tests/goal", Vector3(0, GROUND, GOAL_Z), 1.0)
	_keeper = Node3D.new()
	add_child(_keeper)
	figure("octopus", 0.4, Vector3.ZERO, _keeper)
	for k in 2:
		_gloves.append(model("tests/glove", Vector3.ZERO, 0.6, _keeper))
		_gloves[k].set_instance_shader_parameter("hue", 0.35)
	_kicker = figure("duck", 0.3, Vector3(0.24, GROUND, 0.7))
	_kicker.rotation.y = PI * 0.9
	_ball = model("tests/football", SPOT)
	_mark = Node3D.new()
	add_child(_mark)
	for i in 4:
		var dash := block(Vector3(0.05, 0.014, 0.014), Vector3.ZERO, Color("ff7f8f"), _mark)
		dash.position = Vector3(cos(i * PI / 2.0), sin(i * PI / 2.0), 0) * 0.07
		dash.rotation.z = i * PI / 2.0
	_bar_back = block(Vector3(0.7, 0.06, 0.02), Vector3(0, FLOOR + 0.06, 0.8), Color("fffaf6"))
	block(Vector3(0.66 * (1.0 - SAFE), 0.044, 0.022), Vector3(0.33 * SAFE, 0, 0.002), Color("ff9f9f"), _bar_back)
	_bar = block(Vector3(0.66, 0.036, 0.022), Vector3.ZERO, Color("7fd59a"), _bar_back)
	for i in BALLS:
		var lamp := MeshInstance3D.new()
		lamp.mesh = SphereMesh.new()
		lamp.scale = Vector3.ONE * 0.07
		lamp.position = Vector3((i - (BALLS - 1) / 2.0) * 0.12, 2.06, -0.8)
		add_child(lamp)
		_lamps.append(lamp)
	_paint_lamps()


func _paint_lamps() -> void:
	for i in BALLS:
		_lamps[i].material_override = Toys.paint([Color("cfc4e2"), Color("ffcf5c")][_results[i]] if i < _results.size() else Color("fffaf6"), 0.5, 0.3)


func uses_mouse() -> bool:
	return true


## 마우스가 가리키는 골대 안의 자리를 겨눈다.
func aim_from_ray(origin: Vector3, direction: Vector3) -> void:
	var from := to_local(origin)
	var way := global_basis.inverse() * direction
	if absf(way.z) > 0.001:
		var spot := from + way * ((GOAL_Z - from.z) / way.z)
		input_aim = Vector2(spot.x, spot.y - GROUND)
		input_aiming = true


func _begin() -> void:
	kicked = 0
	goals = 0
	_results.clear()
	_paint_lamps()
	_ready_ball()
	sound.emit("whistle")


func _ready_ball() -> void:
	_state = "aim"
	_age = 0.0
	power = 0.0
	# 판을 시작하며 누르고 있던 단추로는 차지 않는다.
	_press = false
	_saved = false
	_ball.position = SPOT
	_guess = randf_range(-0.3, 0.3)


func _play(delta: float) -> void:
	_age += delta
	match _state:
		"aim": _take_aim(delta)
		"fly": _fly(delta)
		"rest":
			_velocity.y -= 3.6 * delta
			_ball.position += _velocity * delta
			if _ball.position.y < SPOT.y:
				_ball.position.y = SPOT.y
				_velocity = _velocity * Vector3(0.7, -0.45, 0.7)
			_ball.position.z = maxf(_ball.position.z, GOAL_Z - 0.17) if _results[-1] == 1 else _ball.position.z
			if _age > 1.0:
				if kicked >= BALLS:
					finish(clampi(goals - 1, 0, 3))
					_state = "aim"
				else:
					_ready_ball()


func _take_aim(delta: float) -> void:
	if input_aiming:
		aim = input_aim
	aim += Vector2(input_move.x, -input_move.y) * 0.9 * delta
	aim = aim.clamp(Vector2(-HALF - 0.06, 0.05), Vector2(HALF + 0.06, TALL + 0.05))
	# 골키퍼는 겨눈 쪽을 눈치채고 천천히 따라간다. 넣을수록 눈치가 빨라진다.
	var eye := aim.x * (0.16 + 0.06 * goals) + _guess + sin(time * 2.1) * 0.12
	_keeper_x = lerpf(_keeper_x, clampf(eye, -0.45, 0.45), 1.0 - exp(-delta * 2.6))
	_keeper_y = 0.0
	if input_fire and _age > 0.15:
		_press = true
	if not _press:
		return
	if input_hold or input_fire:
		power = minf(1.0, power + delta / CHARGE)
	if not input_hold and not input_fire or power >= 1.0:
		_kick()


func _kick() -> void:
	_press = false
	_state = "fly"
	_age = 0.0
	kicked += 1
	var over := maxf(0.0, power - SAFE) / (1.0 - SAFE)
	# 세게 찰수록 조금씩 빗나간다.
	var miss := Vector2(randfn(0.0, 0.03), randfn(0.0, 0.03)) * (0.5 + power)
	_from = SPOT
	_to = Vector3(aim.x + miss.x, GROUND + maxf(0.085, aim.y + miss.y + over * 0.42), GOAL_Z)
	_travel = lerpf(FLIGHT.x, FLIGHT.y, minf(1.0, power / SAFE))
	_bend = clampf(-aim.x * 0.25, -0.16, 0.16)
	sound.emit("kick_ball")


## 공이 날아가는 동안의 자리. 옆으로 조금 휘고, 살짝 떠올랐다가 떨어진다.
func _path(t: float) -> Vector3:
	return _from.lerp(_to, t) + Vector3(_bend, 0.1, 0) * sin(minf(t, 1.0) * PI)


func _fly(delta: float) -> void:
	var t := _age / _travel
	_ball.position = _path(t)
	if _age > REACT:
		var goal := Vector2(clampf(_to.x, -HALF, HALF), clampf(_to.y - GROUND - 0.2, 0.0, 0.34))
		var now := Vector2(_keeper_x, _keeper_y).move_toward(goal, (DIVE + 0.09 * goals) * delta)
		_keeper_x = now.x
		_keeper_y = now.y
	if t < 1.0:
		return
	var at := Vector2(_to.x, _to.y - GROUND)
	if absf(at.x) > HALF - RADIUS * 0.4 or at.y > TALL - RADIUS * 0.4:
		var bar := absf(at.x) < HALF + RADIUS and at.y < TALL + RADIUS
		_score(0, "골대!" if bar else "빗나갔어요", Vector3(-_velocity.x, 0.6, 1.4) if bar else (_to - _from) / _travel)
		sound.emit("rim" if bar else "bonk")
	elif at.distance_to(Vector2(_keeper_x, _keeper_y + 0.2)) < CATCH:
		_saved = true
		_score(0, "막혔어요!", Vector3(signf(at.x - _keeper_x) * 0.9, 1.1, 1.3))
		sound.emit("guard")
		impact.emit(_to, 0.4, Color("cfe6ff"))
	else:
		goals += 1
		_score(1, "골!", Vector3(0, 0.1, -0.35))
		sound.emit("swish")
		sound.emit("cheer")
		impact.emit(_to, 0.9, Color("ffe28a"))


func _score(result: int, text: String, away: Vector3) -> void:
	_results.append(result)
	_paint_lamps()
	say(text, GOOD if result > 0 else BAD)
	_velocity = away
	_state = "rest"
	_age = 0.0


func _show(delta: float) -> void:
	var diving := _state != "aim" and (_age > REACT or _state == "rest")
	var tilt := clampf((_to.x - _keeper_x) * 2.0 + signf(_to.x) * 0.5, -1.0, 1.0) if diving and playing else 0.0
	var home := Vector3(_keeper_x, GROUND + _keeper_y + (absf(sin(time * 6.0)) * 0.02 if not diving else 0.0), GOAL_Z + 0.12)
	if _state == "rest":
		_keeper_y = maxf(0.0, _keeper_y - delta * 0.9)
	_keeper.position = home
	_keeper.rotation.z = lerp_angle(_keeper.rotation.z, -tilt * 1.0 * float(_keeper_y > 0.02 or absf(_to.x) > 0.3), minf(1.0, delta * 14.0))
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		_gloves[k].position = _gloves[k].position.lerp(Vector3(side * 0.1, 0.44, 0.12) if diving else Vector3(side * 0.22, 0.24, 0.1), minf(1.0, delta * 14.0))
		_gloves[k].rotation = Vector3(-PI / 2.0 if diving else -0.5, 0, 0)
	if _state != "aim" or not playing:
		_ball.rotation += Vector3(-delta * 14.0, delta * 3.0, 0) * float(playing)
	# 차기 전에 뒤로 물러섰다가 앞으로 달려든다.
	var back := power * 0.12 if _state == "aim" else -0.16 * maxf(0.0, 1.0 - _age * 3.0)
	_kicker.position = Vector3(0.24, GROUND + absf(sin(time * 5.0)) * 0.012, 0.7 + back)
	_mark.visible = played and playing and _state == "aim"
	_mark.position = Vector3(aim.x, GROUND + aim.y, GOAL_Z + 0.05)
	_mark.rotation.z += delta * 1.5
	_mark.scale = Vector3.ONE * (1.0 + power * 0.5)
	_bar_back.visible = playing and _state == "aim"
	_bar.scale.x = maxf(0.001, power)
	_bar.position = Vector3(-0.33 * (1.0 - power), 0, 0.006)
	_board.text = "%d골" % goals if playing else "클릭해서 시작"


func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 1.95, 2.75)).looking_at(Vector3(0, 1.38, 0))
