class_name MachineBot
extends RefCounted
## 평균 실력으로 기계를 조작한다. 인형 점원과 밸런스 측정이 함께 사용한다.

const CLAW_ERROR := 0.072
const PUSH_ERROR := Vector2(0.075, 0.06)
const CLIP_ERROR := 0.075
const GUN_ERROR := Vector2(0.06, 0.07)
## 윷놀이에서 더 가는 것과 멈추는 것의 값어치를 잘못 어림하는 정도.
const YUT_ERROR := 0.35
## 다트의 줄을 멈추는 때를 빗맞히는 정도(초).
const DART_ERROR := 0.06
## 볼링에서 [공을 놓는 자리(m), 화살표가 가리키는 각도(라디안)]를 빗맞히는 정도.
const BOWL_ERROR := Vector2(0.06, 0.11)
## 농구에서 [겨누는 곳(m), 모으는 힘(0~1)]을 빗맞히는 정도.
const HOOP_ERROR := Vector2(0.12, 0.09)

var machine: Machine
## 시도 사이에 다음 목표를 고르는 시간(초). 점원은 쉬는 시간이 따로 있어 짧다.
var think_time := 0.15
## 사격과 농구에서 한 발마다 조준하거나, 윷놀이에서 다시 던질지 고르는 시간(초).
var aim_time := 0.6
## 선물 상자를 되도록 건드리지 않고 사람의 몫으로 남겨 둔다.
var spares_gifts := false

var _target := Vector2.INF
var _think := 0.0
var _hold := 0.0
var _clip_error := INF
var _seen_attempts := -1
## 윷놀이에서 이번 판의 어림이 틀린 정도.
var _bias := 1.0


func _init(owner: Machine) -> void:
	machine = owner


func drive(delta: float) -> void:
	machine.input_move = Vector2.ZERO
	machine.input_aiming = false
	if machine.busy() and not (machine is GunMachine or machine is YutMachine or machine is HoopMachine or machine is DartMachine or machine is BowlMachine):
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
	elif machine is DartMachine:
		_drive_dart(machine, delta)
	elif machine is BowlMachine:
		_drive_bowl(machine)
	elif machine is YutMachine:
		_drive_yut(machine)
	elif machine is HoopMachine:
		_drive_hoop(machine, delta)


## 남겨 둘 인형이면 다른 인형을 모두 고른 뒤에야 고르게 하는 큰 값.
func _spare(doll: int) -> float:
	return 100.0 if spares_gifts and doll == Data.GIFT else 0.0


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
			var score := body.position.y * 1.5 - spot.distance_to(claw.pos) * 0.35 + randf() * 0.5 - _spare(body.get_meta("doll"))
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
		claw.input_move = _steer(gap, claw.vel, claw.max_speed(), ClawMachine.BRAKE)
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
		for toy in push.solid():
			if not push.is_front(toy):
				continue
			var center := push.toy_center(toy)
			# 같은 칸의 맨 뒤 인형을 떨어뜨리려면 앞 인형을 얼마나 밀어야 하는지 따진다.
			var behind := push.standing(toy.tier).filter(func(other: ShelfMachine.Toy) -> bool: return absf(other.x - toy.x) < push.radius).size() - 1
			var score := (toy.z - push.shelf_back - behind * push.radius * 2.0) * toy.mass() + 0.12 * push.rod.distance_to(Vector2(center.x, center.y)) + randf() * 0.05 + _spare(toy.doll)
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
	var speed := clip.ring_speed()
	for slot in clip.pins.size():
		var pin := clip.pins[slot]
		if pin.doll < 0 or pin.falling or _spare(pin.doll) > 0.0:
			continue
		var eta := -clip.pin_angle(slot) / speed
		if absf(eta - _clip_error) < 1.0 / 60.0:
			clip.input_fire = true
			_clip_error = INF
			_think = think_time
			return


func _drive_gun(gun: GunMachine, delta: float) -> void:
	if gun.is_loading() or gun.busy() and gun.ammo == 0:
		_target = Vector2.INF
		_think = think_time
		return
	if _target == Vector2.INF:
		var best := -INF
		for toy in gun.solid():
			if not gun.is_front(toy) or toy.tilt_target >= ShelfMachine.TOPPLE:
				continue
			var center := gun.toy_center(toy)
			var score := toy.tilt_target * 2.0 - toy.mass() * 0.35 - gun.aim.distance_to(Vector2(center.x, center.y)) * 0.2 + randf() * 0.3 - _spare(toy.doll)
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


## 맞힐 풍선을 정하고, 줄이 그 자리를 지날 때 멈춘다.
func _drive_dart(dart: DartMachine, delta: float) -> void:
	if dart.state == DartMachine.State.FLY or dart.busy() and dart.ammo == 0 and dart.state == DartMachine.State.SIDE:
		_target = Vector2.INF
		_think = think_time
		return
	if _target == Vector2.INF:
		var best := -INF
		for prize in dart.solid():
			for i in DartMachine.BALLOONS[-1]:
				if not prize.left & 1 << i:
					continue
				var score: float = randf() - Data.DOLLS[prize.doll].grade * 0.15 - _spare(prize.doll)
				if score > best:
					best = score
					_target = dart.balloon_at(prize, i)
		if _target == Vector2.INF:
			return
		_target += Vector2(randfn(0.0, DART_ERROR), randfn(0.0, DART_ERROR)) * dart.line_speed()
		_target = _target.clamp(DartMachine.AREA.position + Vector2(0.02, 0.02), DartMachine.AREA.end - Vector2(0.02, 0.02))
	var axis := 0 if dart.state == DartMachine.State.SIDE else 1
	if absf(dart.line[axis] - _target[axis]) <= dart.line_speed() * delta * 0.55:
		dart.input_fire = true


## 앞에 선 인형 가운데 하나를 골라 그 앞에 공을 놓고, 화살표가 인형을 가리킬 때 굴린다.
func _drive_bowl(bowl: BowlMachine) -> void:
	bowl.input_aiming = _target != Vector2.INF
	if bowl.state != BowlMachine.State.AIM or bowl.busy() and bowl.ammo == 0:
		_target = Vector2.INF
		_think = think_time if bowl.ammo == 0 else aim_time
		return
	if _target == Vector2.INF:
		var best: ShelfMachine.Toy = null
		var most := -INF
		for toy in bowl.solid():
			var score := toy.z * 1.2 + toy.tilt_target + randf() * 0.4 - _spare(toy.doll)
			if score > most:
				most = score
				best = toy
		if best == null:
			return
		var from := clampf(best.x * 0.6 + randfn(0.0, BOWL_ERROR.x), -BowlMachine.REACH, BowlMachine.REACH)
		_target = Vector2(from, atan2(best.x - from, BowlMachine.START_Z - best.z) + randfn(0.0, BOWL_ERROR.y) * bowl.swing_speed() / BowlMachine.SWING_FAST)
		_target.y = clampf(_target.y, -0.4, 0.4)
	bowl.input_aim = Vector2(_target.x, 0.0)
	if absf(bowl.ball.x - _target.x) < 0.02 and absf(bowl.angle() - _target.y) < 0.03:
		bowl.input_fire = true
		_target = Vector2.INF


func _drive_yut(yut: YutMachine) -> void:
	if yut.state != YutMachine.State.READY:
		_hold = -1.0
		return
	if not yut.playing and yut.attempts != _seen_attempts:
		# 한 판을 마치면 잠깐 쉰다.
		_seen_attempts = yut.attempts
		_think = think_time
		return
	if not yut.playing:
		_bias = exp(randfn(0.0, YUT_ERROR))
		yut.input_fire = true
		return
	if _hold < 0.0:
		# 어느 쪽이 나은지 뻔하면 금세 고른다.
		var prize := yut_prize(yut, yut.at) if yut.can_stop() else 0.0
		var hope := yut_hope(yut, yut.at, yut.shield) * _bias
		_target = Vector2(prize, hope)
		_hold = 0.0
		_think = aim_time * (1.0 if prize > hope * 0.5 and prize < hope * 2.0 else 0.3)
	elif _target.x > _target.y:
		yut.input_stop = true
	else:
		yut.input_fire = true


## 지금 멈추면 받는 인형의 값어치.
static func yut_prize(yut: YutMachine, at: int) -> float:
	var number := YutMachine.number_at(at)
	if number == 0 or yut.prizes[number - 1] < 0:
		return 0.0
	return yut.prize_worth(number)


## 여기서 윷을 던지고 그 뒤로도 가장 좋은 때에 멈출 때 기대할 수 있는 값어치.
static func yut_hope(yut: YutMachine, at: int, shield: int) -> float:
	var worth := {}
	for square in range(YutMachine.SQUARES, at - 1, -1):
		for guard in shield + 1:
			var hope := 0.0
			if square < YutMachine.SQUARES - YutMachine.GROUP + 1:
				for faces in 1 << YutMachine.STICKS:
					var next := square + YutMachine.steps_of(faces)
					var left := guard
					if yut.is_deadly(next):
						if left == 0:
							continue
						left -= 1
						next += 1 if next < YutMachine.SQUARES else -1
					hope += worth[Vector2i(next, left)] / float(1 << YutMachine.STICKS)
			if square == at and guard == shield:
				return hope
			worth[Vector2i(square, guard)] = maxf(hope, yut_prize(yut, square))
	return 0.0


func _drive_hoop(hoop: HoopMachine, delta: float) -> void:
	hoop.input_aiming = _target != Vector2.INF
	if hoop.charge >= 0.0:
		hoop.input_aim = Vector2(_target.x, 0.0)
		hoop.input_hold = hoop.charge < _target.y
		if not hoop.input_hold:
			_target = Vector2.INF
			_hold = 0.0
		return
	hoop.input_hold = false
	if not hoop.busy() and hoop.attempts != _seen_attempts:
		# 한 판을 마치면 잠깐 쉰다.
		_seen_attempts = hoop.attempts
		_think = think_time
		return
	if hoop.can_throw():
		_hold += delta
	if _hold < aim_time or hoop.rider < 0:
		return
	# 힘을 모으고 공이 날아가는 동안 골대가 움직일 자리를 겨눈다.
	var power := clampf(HoopMachine.sweet() + 0.03 + randfn(0.0, HOOP_ERROR.y), 0.1, 0.95)
	_target = Vector2(hoop.hoop_x(power * HoopMachine.CHARGE_TIME + HoopMachine.flight_time()) + randfn(0.0, HOOP_ERROR.x), power)
	hoop.input_fire = true
	hoop.input_hold = true
