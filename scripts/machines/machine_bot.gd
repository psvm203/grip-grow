class_name MachineBot
extends RefCounted
## 평균 실력으로 기계를 조작하는 로봇. 자동 기계와 밸런스 측정이 함께 사용한다.

const CLAW_ERROR := 0.055
const PUSH_ERROR := Vector2(0.075, 0.06)
const CLIP_ERROR := 0.075
const GUN_ERROR := Vector2(0.06, 0.07)

var machine: Machine
## 시도 사이에 다음 목표를 고르는 시간(초). 자동 기계는 대기시간이 따로 있어 짧다.
var think_time := 0.15
## 사격에서 한 발마다 조준하는 시간(초).
var aim_time := 0.6

var _target := Vector2.INF
var _think := 0.0
var _hold := 0.0
var _clip_error := INF
var _seen_attempts := -1


func _init(owner: Machine) -> void:
	machine = owner


func drive(delta: float) -> void:
	machine.input_move = Vector2.ZERO
	machine.input_aiming = false
	if machine.busy() and not machine is GunMachine:
		_target = Vector2.INF
		_think = think_time
		_clip_error = INF
		return
	_think -= delta
	if _think > 0.0:
		return
	if machine is ClawMachine:
		_drive_claw(machine)
	elif machine is PushMachine:
		_drive_push(machine)
	elif machine is ClipMachine:
		_drive_clip(machine)
	elif machine is GunMachine:
		_drive_gun(machine, delta)


## 관성을 고려해 목표에 멈추도록 레버를 민다.
static func _steer(gap: Vector2, velocity: Vector2, speed: float, brake: float) -> Vector2:
	var result := Vector2.ZERO
	for axis in 2:
		var stop := velocity[axis] * absf(velocity[axis]) / (2.0 * speed * brake)
		var left := gap[axis] - stop
		if absf(left) > 0.012:
			result[axis] = clampf(left / 0.05, -1.0, 1.0)
	return result


func _drive_claw(claw: ClawMachine) -> void:
	if _target == Vector2.INF:
		var best := -INF
		for body in claw.bodies:
			if body.freeze:
				continue
			var spot := Vector2(body.position.x, body.position.z)
			# 가깝고 위에 드러난 인형을 고른다.
			var score := body.position.y * 1.5 - spot.distance_to(claw.pos) * 0.35 + randf() * 0.5
			if absf(spot.x) < 0.84 and spot.y > -0.74 and score > best:
				best = score
				_target = spot
		if _target == Vector2.INF:
			return
		_target += Vector2(randfn(0.0, CLAW_ERROR), randfn(0.0, CLAW_ERROR))
	var gap := _target - claw.pos
	if gap.length() < 0.03 and claw.vel.length() < 0.12:
		claw.input_fire = true
		_target = Vector2.INF
		_think = 0.2
	else:
		claw.input_move = _steer(gap, claw.vel, claw.max_speed(), 3.0)
		_give_up_when_stuck(claw.vel.length())


func _give_up_when_stuck(speed: float) -> void:
	_hold = _hold + 1.0 if speed < 0.01 else 0.0
	if _hold > 40.0:
		_hold = 0.0
		machine.input_fire = true
		_target = Vector2.INF
		_think = 0.2


func _drive_push(push: PushMachine) -> void:
	if _target == Vector2.INF:
		var best := INF
		for toy in push.standing():
			var front := true
			for other in push.standing(toy.tier):
				if other != toy and absf(other.x - toy.x) < push.radius and other.z > toy.z + 0.01:
					front = false
					break
			if not front:
				continue
			var center := push.toy_center(toy)
			var score := (toy.z - push.shelf_back) * toy.mass() + 0.12 * push.rod.distance_to(Vector2(center.x, center.y)) + randf() * 0.05
			if score < best:
				best = score
				_target = Vector2(center.x, center.y)
		if _target == Vector2.INF:
			return
		_target += Vector2(randfn(0.0, PUSH_ERROR.x), randfn(0.0, PUSH_ERROR.y))
	var gap := _target - push.rod
	if gap.length() < 0.025 and push.vel.length() < 0.15:
		push.input_fire = true
		_target = Vector2.INF
		_think = 0.2
	else:
		var move := _steer(gap, push.vel, push.move_speed(), 6.0)
		push.input_move = Vector2(move.x, -move.y)
		_give_up_when_stuck(push.vel.length())


func _drive_clip(clip: ClipMachine) -> void:
	if _clip_error == INF:
		# 사람처럼 타이밍을 조금 빗맞힌다(초).
		_clip_error = randfn(0.0, CLIP_ERROR)
		clip.layer = randi() % clip.layers
		_hold = 0.0
	var speed := clip.ring_speed(clip.layer)
	for slot in clip.pins[clip.layer].size():
		var pin: ClipMachine.Pin = clip.pins[clip.layer][slot]
		if pin.doll < 0 or pin.falling:
			continue
		var eta := -clip.pin_angle(clip.layer, slot) / speed
		if absf(eta - _clip_error) < 1.0 / 60.0:
			clip.input_fire = true
			_clip_error = INF
			_think = think_time
			return


func _drive_gun(gun: GunMachine, delta: float) -> void:
	if gun.busy() and gun.ammo == 0:
		_target = Vector2.INF
		_think = think_time
		return
	if _target == Vector2.INF:
		var best := -INF
		for toy in gun.standing():
			var hidden := false
			for other in gun.standing(toy.tier):
				if other != toy and absf(other.x - toy.x) < gun.radius and other.z > toy.z + 0.01:
					hidden = true
					break
			if hidden or toy.tilt_target >= ShelfMachine.TOPPLE:
				continue
			var center := gun.toy_center(toy)
			var score := toy.tilt_target * 2.0 - toy.mass() * 0.35 - gun.aim.distance_to(Vector2(center.x, center.y)) * 0.2 + randf() * 0.3
			if score > best:
				best = score
				_target = Vector2(center.x, center.y + gun.size * 0.24 + gun.drop_amount(ShelfMachine.SHELF_FRONT - toy.z - gun.radius))
		if _target == Vector2.INF:
			return
		_target += Vector2(randfn(0.0, GUN_ERROR.x), randfn(0.0, GUN_ERROR.y))
		_hold = 0.0
	gun.input_aim = _target
	gun.input_aiming = true
	_hold += delta
	if gun.aim.distance_to(_target) < 0.03 and gun._reload <= 0.0 and _hold > aim_time:
		gun.input_fire = true
		_target = Vector2.INF
