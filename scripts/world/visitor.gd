class_name Visitor
extends Node3D
## 가게를 구경하는 인형 한 명. 통통 뛰어다니다가 멈춰 서서 기계를 들여다보고, 인형이 뽑히면 깡충거린다.

const SPEED := 1.7
const HOP := 0.6
const LINES: Array[String] = ["구경하러 왔어요!", "저도 뽑고 싶어요!", "여기 재밌네요!", "어떤 인형이\n제일 귀해요?", "앗, 간지러워요!", "친구한테도\n알려 줘야지!"]
const CHEERS: Array[String] = ["우와아!", "또 뽑았다!", "대단해요!", "한 번 더!", "최고예요!"]

## 멈춰 서서 바라볼 곳.
var look := Vector3.ZERO
## 이 자리에 더 머물 시간과, 가게에 더 머물 시간(초).
var stay := 0.0
var life := 0.0
var goal := Vector3.ZERO
var leaving := false
## 돌아가서 치워도 된다.
var gone := false
## 벨트 위에서는 그만큼 높이 뛴다.
var lift := 0.0
## 주인공에게 길을 비켜 주려고 옆으로 옮겨 설 만큼.
var dodge := Vector3.ZERO

var _body: Node3D
var _jelly: Jelly
var _bubble: SpeechBubble
var _size := 0.9
var _from := Vector3.ZERO
var _walk := 1.0
var _steps := 1
var _joy := 0.0
var _phase := randf() * 9.0
var _grown := 0.0


static func create(at: Vector3) -> Visitor:
	var visitor := Visitor.new()
	visitor.position = at
	visitor.goal = at
	visitor.life = randf_range(70.0, 160.0)
	return visitor


func _ready() -> void:
	_size = randf_range(0.78, 1.0)
	_body = Node3D.new()
	add_child(_body)
	var look_of := {"doll": randi() % Data.PLAIN_DOLLS.size(), "wear": randi() % Data.WEARS.size(), "wear_color": randi() % Data.PALETTE.size()}
	var toy := DrawerCabinet.dressed_doll(look_of, _size, Vector3.ZERO)
	_body.add_child(toy)
	_jelly = Jelly.new(toy)
	_bubble = SpeechBubble.new()
	_bubble.position.y = _size + 0.55
	add_child(_bubble)
	scale = Vector3.ONE * 0.001


func is_idle() -> bool:
	return _walk >= 1.0 and not leaving


## 지금 비켜 서 있는 만큼.
func dodged() -> Vector3:
	return Vector3(_body.position.x, 0, _body.position.z)


func go(to: Vector3, facing: Vector3) -> void:
	_from = Vector3(position.x, 0, position.z)
	goal = to
	look = facing
	_steps = maxi(1, roundi(_from.distance_to(to) / HOP))
	_walk = 0.0


func leave(door: Vector3) -> void:
	leaving = true
	go(door, door)


## 인형이 뽑힌 것을 보고 기뻐한다.
func cheer(aloud: bool) -> void:
	_joy = randf_range(1.2, 2.0)
	_jelly.kick(1.0)
	if aloud:
		_bubble.say(CHEERS.pick_random())


func dance(seconds: float) -> void:
	_joy = maxf(_joy, seconds + randf_range(-0.6, 0.6))
	_jelly.kick(1.4)


func poke() -> void:
	_jelly.kick(2.2)
	_joy = 0.6
	_bubble.say(LINES.pick_random())
	Sfx.play("giggle", -4.0, randf_range(0.8, 1.25))
	Effects.burst(get_parent(), to_global(Vector3(0, _size, 0.2) + dodged()), Color.WHITE, 5, "heart", 1.8, 0.14)


func is_aimed(from: Vector3, way: Vector3) -> bool:
	return visible and not leaving and Shop.aim_gap(_body, AABB(Vector3(-0.4, 0, -0.4), Vector3(0.8, _size, 0.8)), from, way) < Shop.POKE_REACH


func _process(delta: float) -> void:
	_phase += delta
	_jelly.step(delta)
	life -= delta
	_joy = maxf(0.0, _joy - delta)
	_grown = move_toward(_grown, 0.0 if leaving and _walk > 0.9 else 1.0, delta * 3.0)
	scale = Vector3.ONE * maxf(0.001, _grown)
	gone = leaving and _grown <= 0.0
	var facing := look - position
	if _walk < 1.0:
		var hop := floori(_walk * _steps)
		_walk = minf(1.0, _walk + delta * SPEED / maxf(HOP, _from.distance_to(goal)))
		position = _from.lerp(goal, _walk) + Vector3(0, absf(sin(_walk * PI * _steps)) * 0.17 + lift, 0)
		facing = goal - _from
		if floori(_walk * _steps) != hop:
			_jelly.kick(0.8)
	else:
		stay -= delta
		position.y = lerpf(position.y, lift, minf(1.0, delta * 12.0))
	var aside := dodged().lerp(dodge, 1.0 - exp(-delta * 9.0))
	if dodge.length() > 0.2 and dodged() == Vector3.ZERO:
		_jelly.kick(1.0)
	_body.position = aside if aside.length() > 0.001 else Vector3.ZERO
	_bubble.position = Vector3(aside.x, _bubble.position.y, aside.z)
	_body.position.y = absf(sin(_phase * 8.5)) * 0.17 * smoothstep(0.0, 0.4, _joy)
	_body.rotation.z = sin(_phase * 1.7) * 0.03 + sin(_phase * 8.5) * 0.08 * smoothstep(0.0, 0.4, _joy)
	if Vector2(facing.x, facing.z).length() > 0.05:
		_body.rotation.y = lerp_angle(_body.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-delta * 7.0))
