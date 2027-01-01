class_name Fighter
extends Node3D
## 격투 기계의 선수. 관절마다 나눈 모델(tools/blender/make_fighters.py)을 프레임마다 정해 둔 자세로 움직인다.
## 자세는 상대 쪽이 +X, 위가 +Y, 화면 쪽이 +Z인 자리에서 정한다. 오른쪽 선수는 좌우를 통째로 뒤집는다.
##
## 자세의 값: hip 엉덩이의 자리, turn 몸이 화면 쪽으로 돈 각도, twist 가슴만 더 돈 각도, lean 앞으로 숙인 각도,
## look 얼굴이 화면 쪽으로 돈 각도, nod 고개를 숙인 각도, hand 어깨에서 주먹까지, foot 발바닥의 자리, heel 뒤꿈치를 든 각도,
## flip 몸이 통째로 뒤로 넘어간 각도, spin 몸이 제자리에서 돈 각도(라디안). 뒤에 _a가 붙으면 화면에 가까운 쪽, _b는 먼 쪽이다.

const FRAME := FightTrial.FRAME
## 관절 사이의 길이(모델의 단위). make_fighters.py와 맞춘다.
const ARM := 0.11
const FOREARM := 0.145
const FIST := 0.045
const THIGH := 0.14
const SHIN := 0.13
const ANKLE := 0.055
const SHOULDER := Vector3(0.142, 0.158, 0.0)
const PELVIS := Vector3(0.07, 0.0, 0.0)
const WAIST := 0.05
const NECK := 0.198
## 힘껏 뻗으면 팔다리가 이만큼까지 늘어난다.
const STRETCH := 1.7

const STANCE := {
	"hip": Vector3(-0.01, 0.285, 0), "turn": 46.0, "twist": 4.0, "lean": 7.0, "look": 34.0, "nod": 0.0,
	"hand_a": Vector3(0.15, 0.0, 0.03), "hand_b": Vector3(0.2, 0.05, 0.0),
	"foot_a": Vector3(-0.13, 0, 0.08), "foot_b": Vector3(0.13, 0, -0.05), "heel_a": 0.0, "heel_b": 0.0, "flip": 0.0, "spin": 0.0,
}
const CROUCH := {"hip": Vector3(-0.04, 0.11, 0), "lean": 32.0, "nod": -18.0, "hand_a": Vector3(0.16, -0.07, 0.03), "hand_b": Vector3(0.19, -0.05, 0), "foot_a": Vector3(-0.15, 0.02, 0.09), "heel_a": 30.0, "foot_b": Vector3(0.14, 0, -0.06)}
const GUARD := {"hip": Vector3(-0.05, 0.27, 0), "lean": -7.0, "turn": 30.0, "nod": 8.0, "hand_a": Vector3(0.18, 0.13, -0.03), "hand_b": Vector3(0.2, 0.15, 0.02)}
const LOW_GUARD := {"hip": Vector3(-0.07, 0.105, 0), "lean": 28.0, "turn": 26.0, "nod": -6.0, "hand_a": Vector3(0.18, -0.13, 0.0), "hand_b": Vector3(0.2, -0.11, 0), "foot_a": Vector3(-0.16, 0.02, 0.09), "heel_a": 30.0}
## 배를 맞아 두 팔로 배를 움켜쥐고 웅크린 자세.
const GUT := {"hip": Vector3(-0.1, 0.19, 0), "turn": 30.0, "lean": 70.0, "look": 30.0, "nod": 2.0, "hand_a": Vector3(-0.06, -0.12, -0.05), "hand_b": Vector3(-0.05, -0.12, 0.06), "foot_a": Vector3(-0.18, 0, 0.09), "foot_b": Vector3(0.09, 0, -0.05), "heel_a": 20.0}
## 중단을 카운터로 맞으면 배를 움켜쥔 채 무릎을 꿇고, 앞으로 엎어진다.
const KNEEL := {"hip": Vector3(-0.06, 0.13, 0), "turn": 34.0, "lean": 58.0, "look": 34.0, "nod": 16.0, "hand_a": Vector3(-0.05, -0.12, -0.05), "hand_b": Vector3(-0.04, -0.12, 0.06), "foot_a": Vector3(-0.22, 0.04, 0.08), "foot_b": Vector3(-0.19, 0.04, -0.07), "heel_a": 70.0, "heel_b": 70.0}
const PRONE := {"hip": Vector3(0.0, 0.1, 0), "turn": 10.0, "twist": 0.0, "lean": 0.0, "look": 60.0, "nod": -30.0, "flip": -72.0, "hand_a": Vector3(0.08, 0.14, 0.1), "hand_b": Vector3(0.06, -0.12, -0.1), "foot_a": Vector3(-0.02, -0.2, 0.08), "foot_b": Vector3(-0.02, -0.18, -0.08), "heel_a": 60.0, "heel_b": 60.0}
## 공중에서: 턱이 젖혀지고, 몸이 접혔다가, 등부터 떨어진다.
const SNAP := {"hip": Vector3(0, 0.3, 0), "turn": 20.0, "lean": -30.0, "nod": -42.0, "flip": 26.0, "hand_a": Vector3(0.14, 0.17, 0.08), "hand_b": Vector3(0.17, 0.14, -0.06), "foot_a": Vector3(0.02, 0.03, 0.09), "foot_b": Vector3(0.16, 0.09, -0.05), "heel_a": 40.0, "heel_b": 20.0}
## 발목을 쓸려 두 발이 앞으로 들리며 엉덩방아를 찧는다.
const TRIP := {"hip": Vector3(0.02, 0.2, 0), "turn": 40.0, "lean": 24.0, "nod": -16.0, "flip": 44.0, "hand_a": Vector3(-0.06, 0.16, 0.18), "hand_b": Vector3(0.1, 0.17, -0.16), "foot_a": Vector3(0.18, 0.1, 0.12), "foot_b": Vector3(0.24, 0.02, -0.07), "heel_a": -20.0, "heel_b": -10.0}
const FOLD := {"hip": Vector3(0, 0.25, 0), "turn": 16.0, "lean": 34.0, "nod": 14.0, "flip": 62.0, "hand_a": Vector3(0.22, 0.06, 0.07), "hand_b": Vector3(0.23, 0.02, -0.06), "foot_a": Vector3(0.24, 0.15, 0.09), "foot_b": Vector3(0.2, 0.06, -0.05)}
const FLOAT := {"hip": Vector3(0, 0.2, 0), "turn": 18.0, "lean": -14.0, "nod": -24.0, "flip": 80.0, "hand_a": Vector3(0.1, 0.19, 0.1), "hand_b": Vector3(0.15, 0.16, -0.08), "foot_a": Vector3(0.1, 0.02, 0.09), "foot_b": Vector3(0.18, 0.1, -0.05)}
const LYING := {"hip": Vector3(0, 0.13, 0), "turn": 14.0, "twist": 0.0, "lean": 0.0, "look": 30.0, "nod": -4.0, "flip": 90.0, "hand_a": Vector3(-0.05, 0.1, 0.2), "hand_b": Vector3(-0.05, 0.08, -0.2), "foot_a": Vector3(-0.02, -0.19, 0.1), "foot_b": Vector3(0.1, -0.06, -0.07)}
const ROLL := {"hip": Vector3(0, 0.15, 0), "turn": 40.0, "lean": 44.0, "nod": 0.0, "flip": 24.0, "hand_a": Vector3(0.1, -0.17, 0.06), "hand_b": Vector3(0.14, -0.14, 0), "foot_a": Vector3(-0.04, 0, 0.1), "foot_b": Vector3(0.12, 0, -0.06)}
const SPLAT := {"hip": Vector3(0, 0.3, 0), "turn": 12.0, "lean": -14.0, "nod": -30.0, "flip": 8.0, "hand_a": Vector3(-0.1, 0.15, 0.17), "hand_b": Vector3(-0.1, 0.15, -0.17), "foot_a": Vector3(0.04, 0.0, 0.1), "foot_b": Vector3(0.12, 0.06, -0.06), "heel_a": 40.0}
## 이기면 두 팔을 번쩍 들고 깡충거린다.
const PROUD := {"hip": Vector3(0, 0.3, 0), "turn": 80.0, "twist": 0.0, "lean": -6.0, "look": 76.0, "nod": -10.0, "hand_a": Vector3(-0.17, 0.26, 0.05), "hand_b": Vector3(0.17, 0.26, 0.05), "foot_a": Vector3(-0.12, 0, 0.04), "foot_b": Vector3(0.12, 0, 0.02)}

## 기술마다 [프레임, 자세]를 늘어놓는다. 두 번째 자세가 상대가 몸을 움츠려 알려 주는 자세다.
const MOTIONS := {
	# 상단: 낮게 파고들며, 뒤로 당긴 주먹을 바닥부터 머리 위까지 쳐올린다.
	"high": [
		[0, {}],
		[3, {"hip": Vector3(0.0, 0.16, 0), "turn": 34.0, "lean": 46.0, "nod": -34.0, "hand_a": Vector3(-0.17, -0.13, 0.05), "hand_b": Vector3(0.14, -0.06, 0), "foot_a": Vector3(-0.27, 0.04, 0.08), "heel_a": 52.0, "foot_b": Vector3(0.15, 0, -0.05)}],
		[7, {"hip": Vector3(0.06, 0.18, 0), "turn": 18.0, "lean": 32.0, "nod": -24.0, "hand_a": Vector3(0.0, -0.25, 0.05), "hand_b": Vector3(0.12, -0.02, -0.02), "foot_a": Vector3(-0.2, 0.04, 0.08), "heel_a": 50.0, "foot_b": Vector3(0.18, 0, -0.05)}],
		[11, {"hip": Vector3(0.09, 0.3, 0), "turn": -14.0, "twist": -12.0, "lean": 0.0, "look": 20.0, "nod": -14.0, "hand_a": Vector3(0.24, 0.1, 0.02), "hand_b": Vector3(0.0, -0.12, -0.08), "foot_a": Vector3(-0.08, 0.04, 0.08), "heel_a": 48.0, "foot_b": Vector3(0.17, 0, -0.05)}],
		[14, {"hip": Vector3(0.09, 0.35, 0), "turn": -26.0, "twist": -18.0, "lean": -12.0, "look": 22.0, "nod": -22.0, "hand_a": Vector3(0.12, 0.34, 0.03), "hand_b": Vector3(-0.1, -0.16, -0.08), "foot_a": Vector3(-0.05, 0.07, 0.09), "heel_a": 56.0, "foot_b": Vector3(0.14, 0.02, -0.05), "heel_b": 24.0}],
		[25, {"hip": Vector3(0.08, 0.33, 0), "turn": -20.0, "twist": -14.0, "lean": -9.0, "look": 24.0, "nod": -16.0, "hand_a": Vector3(0.08, 0.31, 0.04), "hand_b": Vector3(-0.08, -0.16, -0.07), "foot_a": Vector3(-0.07, 0.04, 0.09), "heel_a": 48.0, "foot_b": Vector3(0.14, 0, -0.05)}],
		[33, {"hip": Vector3(0.02, 0.255, 0), "lean": 12.0, "hand_a": Vector3(0.12, 0.06, 0.05)}],
		[40, {}],
	],
	# 중단: 뒷다리를 길게 뻗으며 깊이 파고들어, 무릎이 바닥에 닿을 만큼 낮은 자리에서 등이 보일 때까지 몸을 돌려 배에 주먹을 곧게 꽂는다.
	"mid": [
		[0, {}],
		[6, {"hip": Vector3(0.0, 0.19, 0), "turn": 80.0, "twist": 14.0, "lean": 24.0, "look": 30.0, "nod": -10.0, "hand_a": Vector3(-0.15, -0.1, 0.07), "hand_b": Vector3(0.23, 0.0, 0.02), "foot_a": Vector3(-0.33, 0.02, 0.09), "heel_a": 42.0, "foot_b": Vector3(0.17, 0, -0.05)}],
		[10, {"hip": Vector3(0.0, 0.155, 0), "turn": 44.0, "twist": 6.0, "lean": 34.0, "look": 24.0, "nod": -4.0, "hand_a": Vector3(-0.08, -0.1, 0.14), "hand_b": Vector3(0.18, 0.02, -0.03), "foot_a": Vector3(-0.35, 0.03, 0.09), "heel_a": 54.0, "foot_b": Vector3(0.18, 0, -0.05)}],
		[14, {"hip": Vector3(0.0, 0.14, 0), "turn": -40.0, "twist": -26.0, "lean": 40.0, "look": -4.0, "nod": 10.0, "hand_a": Vector3(0.36, 0.07, 0.05), "hand_b": Vector3(-0.08, -0.12, -0.05), "foot_a": Vector3(-0.31, 0.05, 0.09), "heel_a": 64.0, "foot_b": Vector3(0.18, 0, -0.05)}],
		[18, {"hip": Vector3(0.01, 0.13, 0), "turn": -56.0, "twist": -32.0, "lean": 44.0, "look": -14.0, "nod": 14.0, "hand_a": Vector3(0.35, 0.08, 0.02), "hand_b": Vector3(-0.1, -0.12, -0.03), "foot_a": Vector3(-0.29, 0.05, 0.09), "heel_a": 68.0, "foot_b": Vector3(0.18, 0, -0.05)}],
		[25, {"hip": Vector3(0.0, 0.135, 0), "turn": -56.0, "twist": -28.0, "lean": 40.0, "look": -10.0, "nod": 10.0, "hand_a": Vector3(0.26, 0.04, 0.0), "hand_b": Vector3(-0.06, -0.1, -0.03), "foot_a": Vector3(-0.28, 0.05, 0.09), "heel_a": 66.0, "foot_b": Vector3(0.18, 0, -0.05)}],
		[35, {"hip": Vector3(0.0, 0.225, 0), "turn": -30.0, "twist": -10.0, "lean": 20.0, "look": 12.0, "nod": -6.0, "hand_a": Vector3(0.13, 0.04, -0.02), "hand_b": Vector3(0.1, 0.0, 0.0), "foot_a": Vector3(-0.19, 0.03, 0.09), "heel_a": 40.0, "foot_b": Vector3(0.15, 0, -0.05)}],
		[46, {}],
	],
	# 하단: 낮게 파고들다 그대로 주저앉아 등을 보이며 한 바퀴 돌고, 길게 뻗은 다리로 바닥을 쓴다.
	"low": [
		[0, {}],
		[4, {"hip": Vector3(0.0, 0.15, 0), "turn": 26.0, "lean": 50.0, "nod": -36.0, "hand_a": Vector3(-0.15, -0.1, 0.08), "hand_b": Vector3(0.12, -0.12, -0.03), "foot_a": Vector3(-0.27, 0.03, 0.12), "heel_a": 46.0, "foot_b": Vector3(0.11, 0, -0.03)}],
		[9, {"hip": Vector3(0.03, 0.135, 0), "turn": 30.0, "twist": -24.0, "lean": 30.0, "nod": -14.0, "hand_a": Vector3(-0.05, -0.13, 0.17), "hand_b": Vector3(0.1, -0.15, -0.14), "foot_a": Vector3(-0.3, 0.02, 0.28), "foot_b": Vector3(0.05, 0, -0.03), "spin": 0.15}],
		[16, {"hip": Vector3(0.05, 0.135, 0), "turn": 30.0, "twist": -30.0, "lean": 14.0, "look": 10.0, "nod": -4.0, "hand_a": Vector3(-0.14, -0.05, 0.16), "hand_b": Vector3(0.04, -0.12, -0.2), "foot_a": Vector3(0.06, 0.02, 0.56), "foot_b": Vector3(0.04, 0, -0.03), "spin": 1.5}],
		[24, {"hip": Vector3(0.03, 0.145, 0), "turn": 40.0, "twist": -20.0, "lean": 14.0, "look": 30.0, "hand_a": Vector3(-0.1, -0.04, 0.16), "hand_b": Vector3(0.05, -0.08, -0.17), "foot_a": Vector3(0.02, 0.02, 0.42), "foot_b": Vector3(0.03, 0, -0.03), "spin": 3.7}],
		[33, {"hip": Vector3(0.0, 0.165, 0), "lean": 24.0, "nod": -14.0, "hand_a": Vector3(0.0, -0.13, 0.12), "hand_b": Vector3(0.13, -0.08, -0.06), "foot_a": Vector3(-0.1, 0.01, 0.18), "foot_b": Vector3(0.08, 0, -0.04), "spin": TAU}],
		[43, {"hip": Vector3(-0.02, 0.19, 0), "lean": 24.0, "nod": -12.0, "hand_a": Vector3(0.1, -0.08, 0.05), "spin": TAU}],
		[57, {"spin": TAU}],
	],
}

## 지금 보여 주는 자세.
var _now := STANCE.duplicate()
var _rig: Node3D
var _parts := {}
var _way := 1.0
var _glow := 0.0


static func create(who: String, way: float, size: float) -> Fighter:
	var fighter := Fighter.new()
	fighter._way = way
	fighter.scale = Vector3(way, 1, 1) * size
	fighter._rig = Toys.group(fighter)
	for part: String in ["head", "chest", "hips", "arm_a", "arm_b", "forearm_a", "forearm_b", "fist_a", "fist_b", "thigh_a", "thigh_b", "shin_a", "shin_b", "foot_a", "foot_b"]:
		var node := Toys.make("fighters/%s_%s" % [who, part.get_slice("_", 0)], 1.0, fighter._rig)
		fighter._parts[part] = node
	fighter._place(0.0)
	return fighter


## one이 하는 일에 맞는 자세로 옮겨 간다. shake는 맞는 순간 몸이 떨리는 폭이다.
func act_out(one: Dictionary, delta: float, time: float, ground: float, won: bool, shake: float) -> void:
	var act: String = one.act
	var goal := _merged(PROUD) if won else _goal(one)
	# 기술은 프레임에 딱 맞게, 나머지는 부드럽게 이어 간다.
	var quick := 75.0 if FightTrial.MOVES.has(act) or act == "open" else 42.0 if act in ["hurt", "crumple", "air", "wall", "block"] else 9.0 if won else 17.0
	var weight := 1.0 - exp(-quick * delta)
	for key: String in goal:
		_now[key] = lerp_angle(_now[key], goal[key], weight) if key == "spin" else lerp(_now[key], goal[key], weight)
	position = Vector3(one.x + sin(time * 190.0) * shake, ground + one.y + (absf(sin(time * 7.0)) * 0.05 if won else 0.0), 0)
	# 서 있는 동안에는 숨 쉬듯 몸을 까딱이고, 자리를 옮길 때는 잔걸음을 친다.
	var idle := act.is_empty() and not won
	_place(sin(time * 6.5 + _way) * (0.008 if idle else 0.0), absf(sin(time * 13.0)) * 0.035 if idle and one.moving else 0.0)


## 주먹(fist_a)이나 발(foot_a)의 자리(기계 기준).
func spot(part: String) -> Vector3:
	return transform * (_rig.transform * (_parts[part].transform * Vector3(0, -0.05 if part.begins_with("fist") else -0.03, 0.0 if part.begins_with("fist") else 0.06)))


## 몸의 가운데(기계 기준).
func middle() -> Vector3:
	return transform * (_rig.transform * (_now.hip + Vector3(0, 0.12, 0)))


func glow(amount: float) -> void:
	if is_equal_approx(amount, _glow):
		return
	_glow = amount
	for part: MeshInstance3D in _parts.values():
		part.set_instance_shader_parameter("glow", amount)


# ------------------------------------------------------------------ 자세 고르기
func _goal(one: Dictionary) -> Dictionary:
	var act: String = one.act
	if FightTrial.MOVES.has(act):
		# 상대는 기술을 쓰기 전에 두 번째 자세로 움츠려 알려 준다.
		var crouched: float = MOTIONS[act][1][0]
		var hit: float = FightTrial.MOVES[act].hit / FRAME
		var frame: float = one.age / FRAME
		if one.lag > 0.0 and frame < hit:
			frame = crouched * clampf(1.6 * (1.0 + one.age / one.lag), 0.0, 1.0) if one.age < 0.0 else remap(frame, 0.0, hit, crouched, hit)
		return _motion(act, frame)
	var part: float = clampf(one.age / maxf(0.01, one.age + one.left), 0.0, 1.0)
	match act:
		"open":
			# 막히거나 헛치면 뻗은 채로 늦게 거둔다.
			return _motion(one.move, remap(part, 0.0, 1.0, FightTrial.MOVES[one.move].hit / FRAME + 1.0, FightTrial.MOVES[one.move].end / FRAME))
		"block":
			return _blend(_merged(LOW_GUARD if one.crouch else GUARD), _merged(CROUCH if one.crouch else {}), smoothstep(0.55, 1.0, part))
		"hurt":
			return _blend(_merged(GUT), _merged({}), smoothstep(0.55, 1.0, part))
		"crumple":
			return _blend(_merged(GUT), _merged(KNEEL), smoothstep(0.35, 0.9, part))
		"air":
			return _blend(_merged(TRIP if one.blow == FightTrial.LOW else SNAP if one.hits <= 1 else FOLD), _merged(FLOAT), smoothstep(5.0, 15.0, one.age / FRAME))
		"wall":
			return _merged(SPLAT)
		"down":
			return _merged(PRONE if one.prone else LYING)
		"wake":
			var low := _merged(KNEEL if one.prone else ROLL)
			return _blend(_merged(PRONE if one.prone else LYING), low, smoothstep(0.0, 0.5, part)) if part < 0.5 else _blend(low, _merged({}), smoothstep(0.5, 1.0, part))
	return _merged(CROUCH if one.crouch else {})


static func _merged(pose: Dictionary) -> Dictionary:
	return STANCE.merged(pose, true)


static func _blend(from: Dictionary, to: Dictionary, weight: float) -> Dictionary:
	var result := {}
	for key: String in STANCE:
		result[key] = lerp(from[key], to[key], weight)
	return result


static func _motion(act: String, frame: float) -> Dictionary:
	var keys: Array = MOTIONS[act]
	for i in range(1, keys.size()):
		if frame <= keys[i][0]:
			return _blend(_merged(keys[i - 1][1]), _merged(keys[i][1]), clampf(inverse_lerp(keys[i - 1][0], keys[i][0], frame), 0.0, 1.0))
	return _merged(keys[-1][1])


# ------------------------------------------------------------------ 몸 놓기
func _place(breath: float, step := 0.0) -> void:
	var hip: Vector3 = _now.hip + Vector3(0, breath, 0)
	var whole := Basis(Vector3.BACK, deg_to_rad(_now.flip)) * Basis(Vector3.UP, _now.spin)
	_rig.transform = Transform3D(whole, hip - whole * hip)
	var hips := Basis(Vector3.BACK, deg_to_rad(-_now.lean * 0.35)) * Basis(Vector3.UP, deg_to_rad(90.0 - _now.turn))
	var chest := Basis(Vector3.BACK, deg_to_rad(-_now.lean)) * Basis(Vector3.UP, deg_to_rad(90.0 - _now.turn - _now.twist))
	var waist := hip + hips.y * WAIST
	_parts.hips.transform = Transform3D(hips, hip)
	_parts.chest.transform = Transform3D(chest, waist)
	_parts.head.transform = Transform3D(Basis(Vector3.BACK, deg_to_rad(-_now.lean * 0.5 - _now.nod)) * Basis(Vector3.UP, deg_to_rad(90.0 - _now.look)), waist + chest.y * NECK)
	for side: String in ["a", "b"]:
		# 모델의 오른쪽(-X)이 화면에 가깝다.
		var mirror := Vector3(-1, 1, 1) if side == "a" else Vector3.ONE
		var out := 1.0 if side == "a" else -1.0
		var shoulder := waist + chest * (SHOULDER * mirror)
		var hand: Vector3 = shoulder + _now["hand_" + side] + Vector3(0, breath * 0.8, 0)
		var elbow := _bend(_parts["arm_" + side], _parts["forearm_" + side], shoulder, hand, ARM, FOREARM, Vector3(-0.5, -1.0, 0.55 * out), Vector3(-0.5, 1, 0))
		_parts["fist_" + side].transform = Transform3D(_aim(elbow - hand, Vector3(-0.5, 1, 0)), hand + (elbow - hand).normalized() * FIST)
		var foot := Basis(Vector3.UP, deg_to_rad(90.0 - (52.0 if side == "a" else 18.0))) * Basis(Vector3.RIGHT, deg_to_rad(_now["heel_" + side]))
		var ankle: Vector3 = _now["foot_" + side] + Vector3(0, step if side == "b" else 0.0, 0) + foot.y * ANKLE
		_bend(_parts["thigh_" + side], _parts["shin_" + side], hip + hips * (PELVIS * mirror), ankle, THIGH, SHIN, Vector3(1, 0.1, 0.35 * out), Vector3(1, 0, 0.3 * out))
		_parts["foot_" + side].transform = Transform3D(foot, ankle)


## from에서 to까지 두 마디를 놓고 가운데 관절의 자리를 돌려준다. 닿지 않으면 두 마디가 조금 늘어난다. 관절은 pole 쪽으로 꺾인다.
func _bend(upper: Node3D, lower: Node3D, from: Vector3, to: Vector3, first: float, second: float, pole: Vector3, front: Vector3) -> Vector3:
	var way := to - from
	var far := maxf(0.02, way.length())
	var stretch := clampf(far / (first + second), 1.0, STRETCH)
	first *= stretch
	second *= stretch
	far = clampf(far, absf(first - second) + 0.001, first + second)
	var along := way.normalized()
	var reach := (first * first - second * second + far * far) / (2.0 * far)
	var joint := from + along * reach + (pole - along * pole.dot(along)).normalized() * sqrt(maxf(0.0, first * first - reach * reach))
	upper.transform = Transform3D(_aim(from - joint, front).scaled_local(Vector3(1, stretch, 1)), from)
	lower.transform = Transform3D(_aim(joint - to, front).scaled_local(Vector3(1, stretch, 1)), joint)
	return joint


## 아래(-Y)로 뻗은 모델을 up의 반대쪽으로 향하게 한다. 모델의 앞은 front 쪽을 본다.
static func _aim(up: Vector3, front: Vector3) -> Basis:
	var y := up.normalized()
	var z := (front - y * front.dot(y)).normalized()
	return Basis(y.cross(z), y, z)
