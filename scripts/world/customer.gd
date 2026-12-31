class_name Customer
extends Node3D
## 인형을 주문하러 온 손님. 판매대 오른쪽에 서서 말풍선으로 원하는 인형을 보여 주고, 모두 받으면 안고 돌아간다.
## 여러 개를 주문했으면 나누어 가져다주어도 되고, 받을 때마다 남은 인형을 다시 보여 준다.
## 판매대의 자식으로 쓴다.

const SPOT := Vector3(1.86, 0, 1.0)
const DOOR := Vector3(1.0, 0, 4.6)
## 주문한 인형을 받을 때는 잘 보이게 판매대 위로 뛰어오른다.
const STAGE := Vector3(1.02, 0.99, -0.02)
const SIZE := 1.25
## 뛰는 횟수와 걸리는 시간(초): [오갈 때, 판매대에 오르내릴 때]
const HOPS: Array[int] = [5, 1]
const WALK_TIME: Array[float] = [1.7, 0.42]
## 받기로 한 인형이 오지 않아도 이만큼(초) 뒤에는 돌아간다.
const LAST_WAIT := 4.0
## 인형을 받고 기뻐하는 시간(초): [더 받을 것이 있을 때, 다 받았을 때]
const CHEER_TIME: Array[float] = [1.3, 2.0]
## 안고 있는 인형을 놓는 자리. 더 많이 받아도 이만큼만 보여 준다.
const HOLD: Array[Vector3] = [Vector3(0, 0.3, 0.45), Vector3(-0.25, 0.24, 0.38), Vector3(0.25, 0.24, 0.38)]
const THANKS: Array[String] = ["고마워요!\n꼭 갖고 싶었어요!", "와, 이거예요!\n이거!", "드디어 만났다!", "평생 아낄게요!", "최고의 가게예요!", "꼬옥… 행복해요."]

enum Mood { AWAY, COMING, WAITING, CLIMBING, CHEERING, RETURNING, LEAVING }

var mood := Mood.AWAY
## 바라볼 곳(주인공의 위치).
var watch := Vector3.ZERO

var _body: Node3D
## 받아서 안고 있는 인형과, 판매대에서 날아오는 중인 인형의 수.
var _toys: Array[MeshInstance3D] = []
var _due := 0
var _jelly: Jelly
var _bubble: SpeechBubble
var _walk := 1.0
var _from := DOOR
var _to := SPOT
var _phase := 0.0
var _wait := 0.0
## 크레딧에 맞아 하는 말이 끝날 때까지 남은 시간(초).
var _talk := 0.0


func _ready() -> void:
	_bubble = SpeechBubble.new()
	add_child(_bubble)
	visible = false
	if not Game.order.is_empty():
		_dress()
		_stay()


## 새로 온 손님을 맞는다.
func come() -> void:
	_dress()
	_set_out(Mood.COMING, DOOR, SPOT)
	_puff()


## 주문한 인형 하나를 받기로 했다. 판매대 위로 뛰어올라 기다린다.
func expect() -> void:
	if mood == Mood.AWAY or mood == Mood.LEAVING:
		return
	_due += 1
	_wait = LAST_WAIT
	if mood != Mood.CLIMBING and mood != Mood.CHEERING:
		_bubble.hush()
		_set_out(Mood.CLIMBING, position * Vector3(1, 0, 1), STAGE)


func go() -> void:
	if mood != Mood.AWAY and mood != Mood.LEAVING:
		_bubble.hush()
		_set_out(Mood.LEAVING, position, DOOR)


## 손님을 바라보고 있는지 알려 준다.
func is_aimed(from: Vector3, way: Vector3, reach := Shop.POKE_REACH) -> bool:
	return mood == Mood.WAITING and Shop.aim_gap(self, AABB(Vector3(-0.45, 0, -0.45), Vector3(0.9, SIZE, 0.9)), from, way) < reach


## 손님을 톡 건드린다.
func poke() -> void:
	_jelly.kick(2.2)
	Sfx.play("talk", 0.0, randf_range(1.1, 1.4))
	Effects.burst(get_parent(), to_global(Vector3(0, SIZE, 0.2)), Color.WHITE, 5, "heart", 1.8, 0.14)


## 던진 크레딧에 맞았다. 한마디 한 뒤에 원하는 인형을 다시 보여 준다.
func hit(line: int) -> void:
	_jelly.kick(3.0)
	Sfx.play("talk", 0.0, randf_range(1.1, 1.4))
	_bubble.position = Vector3(-0.1, SIZE + 0.42, 0)
	_bubble.say(HitTalk.customer(line))
	_talk = SpeechBubble.time_for(HitTalk.customer(line)) + 0.4


## 인형을 안는 자리(판매대 기준).
static func arms() -> Vector3:
	return STAGE + Vector3(-0.1, 0.4, 0.4)


## 기다리던 인형을 품에 안았다.
func receive(doll: int) -> void:
	if mood != Mood.CLIMBING and mood != Mood.CHEERING:
		return
	mood = Mood.CHEERING
	position = STAGE
	_due = maxi(0, _due - 1)
	_wait = LAST_WAIT if _due > 0 else CHEER_TIME[int(Game.order.is_empty())]
	var toy := Toys.doll(doll, 0.36)
	toy.position = HOLD[_toys.size() % HOLD.size()]
	_body.add_child(toy)
	_toys.append(toy)
	if _toys.size() > HOLD.size():
		_toys.pop_front().queue_free()
	_jelly.kick(1.6)
	_bubble.position = Vector3(-0.55, SIZE + 0.16, 0.2)
	_bubble.say(THANKS.pick_random())
	Effects.burst(get_parent(), to_global(Vector3(0, 1.2, 0.3)), Color.WHITE, 18, "heart", 3.0, 0.2)
	Effects.burst(get_parent(), to_global(Vector3(0, 0.8, 0.3)), Color("ffe28a"), 22, "sparkle", 3.2, 0.18)


func _set_out(next: Mood, from: Vector3, to: Vector3) -> void:
	mood = next
	_from = from
	_to = to
	_walk = 0.0
	_step()


func _dress() -> void:
	if is_instance_valid(_body):
		_body.queue_free()
	_body = Node3D.new()
	add_child(_body)
	var look := DrawerCabinet.dressed_doll({"doll": int(Game.order.who), "wear": int(Game.order.wear), "wear_color": int(Game.order.color)}, SIZE, Vector3.ZERO)
	_body.add_child(look)
	_jelly = Jelly.new(look)
	_toys.clear()
	_due = 0
	visible = true


func _stay() -> void:
	mood = Mood.WAITING
	position = SPOT
	_wait = LAST_WAIT
	_talk = 0.0
	_ask()


func _ask() -> void:
	if Game.order.is_empty():
		return
	_bubble.position = Vector3(-0.1, SIZE + 0.72, 0)
	_bubble.ask(Game.order.wants.map(func(want: Array) -> Array: return ["doll_" + String(Data.DOLLS[want[0]].id), wish(want[0], want[1])]))


## 원하는 인형과 수: 토끼X2. 하나면 수를 적지 않는다.
static func wish(doll: int, count: int) -> String:
	return String(Data.DOLLS[doll].name) + ("X%d" % count if count > 1 else "")


func _puff() -> void:
	if is_inside_tree():
		Effects.burst(get_parent(), get_parent().to_global(DOOR + Vector3(0, 0.6, 0)), Color("fff6fb"), 16, "sparkle", 2.0, 0.28)


## 통통 뛰며 오간다. 문 앞에서는 작아져 사라진다.
func _step() -> void:
	var climb := int(_climbs())
	position = _from.lerp(_to, _walk) + Vector3(0, absf(sin(_walk * PI * HOPS[climb])) * [0.28, 0.5][climb], 0)
	# 판매대 위에서는 화면을 가리지 않게 조금 작아진다.
	var small := lerpf(1.0, 0.8, clampf(position.y, 0.0, 1.0))
	scale = Vector3.ONE * maxf(0.001, small * smoothstep(0.0, 0.9, position.distance_to(DOOR)))


## 판매대에 오르거나 내려오는 중인지.
func _climbs() -> bool:
	return mood == Mood.CLIMBING or mood == Mood.RETURNING


func _process(delta: float) -> void:
	if mood == Mood.AWAY:
		return
	_phase += delta
	_jelly.step(delta)
	var way: Vector3 = (get_parent() as Node3D).to_local(watch) - position
	var turn := atan2(way.x, way.z)
	match mood:
		Mood.COMING, Mood.CLIMBING, Mood.RETURNING, Mood.LEAVING:
			var climb := int(_climbs())
			var hop := floori(_walk * HOPS[climb])
			_walk = minf(1.0, _walk + delta / WALK_TIME[climb])
			_step()
			if floori(_walk * HOPS[climb]) != hop:
				_jelly.kick(0.9)
			if climb == 0:
				turn = atan2(_to.x - _from.x, _to.z - _from.z)
			if _walk >= 1.0:
				_arrive()
		Mood.WAITING:
			# 가끔 발돋움하며 가게 안을 두리번거린다.
			var peek := smoothstep(0.75, 1.0, sin(_phase * 0.9))
			_body.position.y = absf(sin(_phase * 8.0)) * 0.07 * peek
			_body.rotation.z = sin(_phase * 1.6) * 0.03
			if _talk > 0.0:
				_talk -= delta
				if _talk <= 0.0:
					_ask()
			# 주문이 끝났는데 인형이 오지 않으면 돌아간다.
			_wait = _wait - delta if Game.order.is_empty() else LAST_WAIT
			if _wait <= 0.0:
				go()
		Mood.CHEERING:
			if not _toys.is_empty():
				_body.position.y = absf(sin(_phase * 8.5)) * 0.2
				_body.rotation.z = sin(_phase * 8.5) * 0.08
			_wait -= delta
			if _wait <= 0.0:
				_body.position.y = 0.0
				_body.rotation.z = 0.0
				_due = 0
				if Game.order.is_empty():
					go()
				else:
					_bubble.hush()
					_set_out(Mood.RETURNING, STAGE, SPOT)
	_body.rotation.y = lerp_angle(_body.rotation.y, turn, 1.0 - exp(-delta * 7.0))


func _arrive() -> void:
	match mood:
		Mood.COMING, Mood.RETURNING: _stay()
		Mood.CLIMBING: mood = Mood.CHEERING
		Mood.LEAVING:
			_puff()
			mood = Mood.AWAY
			visible = false
