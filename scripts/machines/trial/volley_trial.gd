class_name VolleyTrial
extends TrialMachine
## 배구: 옆에서 보는 비치발리볼. 토끼가 되어 공을 받아 넘기고, 뛰어올라 내리꽂는다. 3점을 먼저 내면 이긴다.

const POINTS := 3
const HALF := 0.92
const GROUND := FLOOR + 0.05
const NET := 0.52
## 그물의 두께의 절반.
const NET_WIDE := 0.03
const BALL := 0.09
const BODY := 0.17
## 공과 사람이 떨어지는 빠르기(m/s²)와, 사람이 걷고 뛰는 빠르기.
const BALL_FALL := 3.0
const FALL := 6.2
const WALK := 1.15
const JUMP := 1.75
## 받아 넘긴 공이 떠오르는 빠르기와, 내리꽂은 공의 빠르기.
const BUMP := 1.95
const SPIKE := 3.2
const TOP := 1.24

## 나와 상대: {doll, x, y, rise, hot(내리꽂을 수 있는 시간), squash}
var players: Array[Dictionary] = []
var scores: Array[int] = [0, 0]
var ball := Vector2.ZERO
var speed := Vector2.ZERO
var _serve := 0.0
var _server := 0
var _break := 0.0
var _trail := 0.0
## 이번 점수에서 공을 주고받은 횟수. 길어질수록 공이 빨라진다.
var rally := 0
## 상대가 공을 받을 자리를 얼마나 어긋나게 보는지.
var _slip := 0.0
var _node: MeshInstance3D
var _shadow: MeshInstance3D
var _landing: MeshInstance3D


func _set_up() -> void:
	block(Vector3(1.98, 0.04, 1.1), Vector3(0, FLOOR + 0.022, -0.1), Color("ffe6b8"))
	block(Vector3(1.98, 0.02, 0.4), Vector3(0, FLOOR + 0.012, -0.72), Color("9fdcf0"))
	for side in [-1.0, 1.0]:
		block(Vector3(0.016, 0.004, 0.84), Vector3(side * HALF, FLOOR + 0.043, -0.1), Color("fffaf6"))
	block(Vector3(HALF * 2.0, 0.004, 0.016), Vector3(0, FLOOR + 0.043, 0.32), Color("fffaf6"))
	model("tests/volley_net", Vector3(0, GROUND - 0.02, -0.1), NET / 0.62)
	for i in 2:
		var doll := figure(["rabbit", "penguin"][i], 0.4)
		players.append({"doll": doll, "size": doll.scale, "x": [-0.5, 0.5][i], "y": 0.0, "rise": 0.0, "hot": 0.0, "squash": 0.0})
	figure("crab", 0.22, Vector3(-0.2, FLOOR + 0.02, -0.74))
	figure("octopus", 0.24, Vector3(0.2, FLOOR + 0.02, -0.74))
	_node = model("tests/volleyball", Vector3.ZERO, BALL / 0.105)
	_shadow = _disc(Color("c9a878"))
	_landing = _disc(Color("ff9fb5"))
	_place_ball(0)


func _disc(color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.07
	mesh.bottom_radius = 0.07
	mesh.height = 0.004
	node.mesh = mesh
	node.material_override = Toys.paint(color, 1.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _begin() -> void:
	scores.assign([0, 0])
	_place_ball(0)
	sound.emit("whistle")


func _place_ball(who: int) -> void:
	_server = who
	ball = Vector2([-0.5, 0.5][who], 0.95)
	speed = Vector2.ZERO
	_serve = 0.7
	rally = 0
	_break = 0.0
	_slip = randfn(0.0, 0.05)
	for i in 2:
		players[i].x = [-0.5, 0.5][i]
		players[i].y = 0.0
		players[i].rise = 0.0


func _play(delta: float) -> void:
	var me := players[0]
	var foe := players[1]
	if _break > 0.0:
		_break -= delta
		_bounce_ball(delta)
		if _break <= 0.0:
			if maxi(scores[0], scores[1]) >= POINTS:
				var ahead := scores[0] - scores[1]
				if ahead > 0:
					say("이겼어요!")
					sound.emit("cheer")
				finish(0 if ahead < 0 else 3 if scores[1] == 0 else 2 if ahead >= 2 else 1)
			else:
				_place_ball(_server)
		_walk(me, 0.0, false, delta)
		_walk(foe, 0.0, false, delta)
		return
	if input_fire:
		me.hot = 0.16
	_walk(me, float(held(EAST)) - float(held(WEST)), held(NORTH), delta)
	_drive(foe, delta)
	_serve -= delta
	if _serve <= 0.0:
		_fly(delta * minf(1.6, 1.0 + 0.035 * rally))


func _walk(one: Dictionary, way: float, jump: bool, delta: float) -> void:
	var mine := 0 if one.x < 0.0 else 1
	one.hot = maxf(0.0, one.hot - delta)
	one.squash = move_toward(one.squash, 0.0, delta * 5.0)
	one.x += way * WALK * delta
	one.x = clampf(one.x, -HALF + 0.04, -BODY * 0.7) if mine == 0 else clampf(one.x, BODY * 0.7, HALF - 0.04)
	if jump and one.y <= 0.0:
		one.rise = JUMP
		sound.emit("hop")
	one.rise -= FALL * delta
	one.y += one.rise * delta
	if one.y <= 0.0:
		if one.rise < -1.0:
			one.squash = 0.6
		one.y = 0.0
		one.rise = 0.0


## 공이 떨어질 자리. 그물과 벽에 튀는 것까지 미리 셈한다.
func landing(from := ball, going := speed) -> float:
	for i in 240:
		going.y -= BALL_FALL / 60.0
		from += going / 60.0
		if absf(from.x) > HALF - BALL:
			from.x = signf(from.x) * (HALF - BALL)
			going.x = -going.x * 0.9
		if absf(from.x) < NET_WIDE + BALL and from.y < NET + BALL * 0.5:
			going.x = signf(from.x - going.x / 60.0) * absf(going.x) * 0.6
			from.x += going.x / 30.0
		if from.y <= 0.2:
			break
	return from.x


## 상대: 떨어질 자리로 가서 받고, 그물 가까이 떠 있는 공은 가끔 뛰어 내리꽂는다.
func _drive(foe: Dictionary, delta: float) -> void:
	var goal := landing()
	var aim := 0.55
	if goal > 0.0:
		aim = goal + 0.05 + _slip
	var gap: float = aim - foe.x
	var jump := false
	if ball.x > 0.0 and ball.x < 0.5 and ball.y > 0.5 and ball.y < 0.86 and absf(ball.x - foe.x) < 0.2 and speed.y < 0.3 and foe.y <= 0.0 and _slip < 0.035:
		jump = true
	if foe.y > 0.1 and Vector2(foe.x, foe.y + 0.2).distance_to(ball) < BODY + BALL + 0.05:
		foe.hot = 0.1
	_walk(foe, clampf(gap * 9.0, -0.86, 0.86) if absf(gap) > 0.02 else 0.0, jump, delta)


func _fly(delta: float) -> void:
	_bounce_ball(delta)
	for i in 2:
		var one := players[i]
		var body := Vector2(one.x, one.y + 0.18)
		var gap := ball - body
		if gap.length() < BODY + BALL and speed.dot(gap) < 0.4:
			_hit(i, gap)
	if ball.y <= BALL:
		var winner := 1 if ball.x < 0.0 else 0
		scores[winner] += 1
		_server = winner
		_break = 1.0
		speed = Vector2(speed.x * 0.4, 0.7)
		sound.emit("whistle")
		say("득점!" if winner == 0 else "실점!", GOOD if winner == 0 else BAD)
		impact.emit(Vector3(ball.x, GROUND + 0.05, -0.1), 0.6 if winner == 0 else 0.25, Color("ffe6b8"))


func _hit(who: int, gap: Vector2) -> void:
	var one := players[who]
	var over := 1.0 if who == 0 else -1.0
	ball = Vector2(one.x, one.y + 0.18) + gap.normalized() * (BODY + BALL)
	one.squash = 1.0
	rally += 1
	if one.hot > 0.0 and one.y > 0.05:
		# 뛰어올라 때리면 내리꽂는다. 위아래를 함께 누르면 높이가 달라진다.
		var tilt := -0.42
		if who == 0:
			tilt = -0.85 if held(SOUTH) else 0.25 if held(NORTH) and one.rise < 0.0 else -0.42
		elif randf() < 0.4:
			tilt = -0.75
		speed = Vector2(over, tilt).normalized() * SPIKE
		one.hot = 0.0
		sound.emit("spike")
		impact.emit(Vector3(ball.x, GROUND + ball.y, -0.1), 0.7, Color("ffe28a"))
		return
	# 몸의 어느 쪽에 맞았는지에 따라 옆으로 튄다. 가운데에 맞으면 조금씩 상대 쪽으로 넘어간다.
	speed = Vector2(gap.x * 4.0 + over * 0.5, BUMP + maxf(0.0, one.rise) * 0.35)
	_slip = randfn(0.0, 0.07 + 0.006 * rally)
	sound.emit("bounce")


func _bounce_ball(delta: float) -> void:
	speed.y = maxf(speed.y - BALL_FALL * delta, -3.4)
	ball += speed * delta
	if absf(ball.x) > HALF - BALL:
		ball.x = signf(ball.x) * (HALF - BALL)
		speed.x = -speed.x * 0.9
		sound.emit("bounce")
	if ball.y > TOP - BALL:
		ball.y = TOP - BALL
		speed.y = -absf(speed.y) * 0.5
	# 그물: 위에 얹히면 튀어 넘고, 옆에 맞으면 되튄다.
	if absf(ball.x) < NET_WIDE + BALL and ball.y < NET + BALL:
		if ball.y > NET and speed.y < 0.0:
			var way := (ball - Vector2(clampf(ball.x, -NET_WIDE, NET_WIDE), NET)).normalized()
			speed = speed.bounce(way) * 0.75 + Vector2(signf(speed.x if absf(speed.x) > 0.05 else ball.x + 0.001) * 0.25, 0)
			ball.y = NET + BALL
		elif ball.y <= NET:
			ball.x = signf(ball.x - speed.x * delta) * (NET_WIDE + BALL)
			speed.x = signf(ball.x) * absf(speed.x) * 0.5
		sound.emit("bounce")
	if ball.y < BALL and _break > 0.0:
		ball.y = BALL
		speed.y = absf(speed.y) * 0.5
		speed.x *= 0.8


func _show(delta: float) -> void:
	for i in 2:
		var one := players[i]
		var doll: MeshInstance3D = one.doll
		var hop := absf(sin(time * 8.0 + i)) * 0.05 * float(not playing and clock > 1.0 and (scores[i] >= POINTS))
		doll.position = Vector3(one.x, GROUND + one.y + hop, -0.1)
		var flat: float = one.squash
		var size: Vector3 = one.size
		doll.scale = size * Vector3(1.0 + 0.14 * flat, 1.0 - 0.2 * flat, 1.0 + 0.14 * flat)
		doll.rotation = Vector3(0, (0.8 if i == 0 else -0.8), (-0.28 if i == 0 else 0.28) * float(one.hot > 0.0))
	_node.position = Vector3(ball.x, GROUND + ball.y, -0.1)
	_node.rotation.z -= speed.x * delta * 6.0
	_node.visible = playing or clock > 0.0
	_node.scale = Vector3.ONE * BALL / 0.105 * (1.0 if _serve <= 0.0 else 1.0 + 0.12 * absf(sin(time * 9.0)))
	_shadow.position = Vector3(ball.x, GROUND - 0.004, -0.1)
	_shadow.scale = Vector3.ONE * clampf(1.2 - ball.y * 0.6, 0.4, 1.2)
	_landing.visible = playing and _serve <= 0.0 and _break <= 0.0
	if _landing.visible:
		_landing.position = Vector3(landing(), GROUND - 0.006, -0.1)
	_board.text = "%d : %d" % [scores[0], scores[1]] if playing or clock > 0.0 else "클릭해서 시작"


func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 1.7, 2.75)).looking_at(Vector3(0, 1.5, 0))
