class_name LakeMonster
extends Node3D
## 호수와 분수대에 사는 괴물. 크레딧을 여러 번 던져 넣으면 물이 부글거리다가 튀어나와 한마디 하고, 받은 크레딧을 뱉어 내고 들어간다.
## 처음 만난 가게에는 모아 둔 스타도 준다. 게임 어디에서도 알려 주지 않는다.

## 솟아오르는 순간. 가까이 있던 사람의 화면이 흔들린다.
signal emerged

## 이만큼 던져 넣으면 나온다.
const GOAL := 5
const DEEP := 1.5
## 부글거리는 시간과 나와 있는 시간(초).
const BOIL := 1.1
const STAY := 5.6
const SINK := 0.9
const WATER := Color("bfe9ff")
const FIRST := "크아아앙!\n…놀랐느냐?"
const GIFT := "잔돈이 마음에 든다.\n모아 둔 스타를 주마!"
const AGAIN: Array[String] = ["누가 자꾸\n동전을 던지느냐!", "소원은 하나만\n빌거라!", "내 지붕에\n동전이 쌓였다!", "또 너로구나!\n반갑다!", "동전은 돌려주마.\n간지럽다!", "낮잠 자는데\n비가 오는 줄 알았다!"]
const HURT: Array[String] = ["아얏!", "콧구멍에\n들어갔다!", "퉤! 맛없다!", "괴물한테\n이러기냐!"]

var up := false
## 물의 자리: Shop.water와 같다.
var _water := {}
var _count := 0
var _age := 0.0
var _gift := false
## 크레딧을 뱉어 줄 곳. 비어 있으면 물가로 뱉는다.
var _hand: Callable
var _said := 0
var _spat := 0
var _bubble_wait := 0.0
var _body: MeshInstance3D
var _jelly: Jelly
var _bubble: SpeechBubble


static func create(water: Dictionary) -> LakeMonster:
	var monster := LakeMonster.new()
	monster._water = water
	monster.position = water.at + Vector3(0, water.surface, 0)
	return monster


func _ready() -> void:
	_body = Toys.make("props/lake_monster", _water.size)
	_body.visible = false
	add_child(_body)
	_jelly = Jelly.new(_body)
	_bubble = SpeechBubble.new()
	_bubble.position = Vector3(0, 1.75 * _water.size, 0)
	add_child(_bubble)


## 크레딧 하나가 물에 빠졌다. 방 주인의 게임에서만 세고, 돌려준 수로 모두가 똑같이 보여 준다.
func count() -> int:
	if up:
		return 0
	_count += 1
	if _count < GOAL:
		return _count
	_count = 0
	return GOAL


## 크레딧이 빠진 자리에 물이 튄다. 많이 빠질수록 크게 부글거린다.
func drop(number: int, at: Vector3) -> void:
	Sfx.play("splash", -9.0 + number, 1.7 - number * 0.08)
	Effects.burst(get_parent(), at, WATER, 6 + number * 2, "sparkle", 1.6 + number * 0.2, 0.12)
	if number > 1 and not up:
		_boil(number * 2)


func _boil(amount: int) -> void:
	Sfx.play("bubbles", -8.0 + amount * 0.6, randf_range(0.9, 1.2))
	Effects.burst(get_parent(), global_position + Vector3(randf_range(-0.4, 0.4), 0.05, randf_range(-0.3, 0.3)), Color.WHITE, amount, "sparkle", 1.2, 0.16)


## 물 위로 나온다. toward를 바라보고, hand가 있으면 그리로 크레딧을 뱉는다.
func rise(toward: Vector3, gift: bool, hand := Callable()) -> void:
	up = true
	_age = 0.0
	_said = 0
	_spat = 0
	_bubble_wait = 0.0
	_gift = gift
	_hand = hand
	var way: Vector3 = (toward - _water.at) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.1 else Vector3.BACK
	position = _water.at + Vector3(0, _water.surface, 0) + way * _water.aside
	rotation.y = atan2(way.x, way.z)


func _process(delta: float) -> void:
	if not up:
		return
	var before := _age
	_age += delta
	if _age < BOIL:
		_bubble_wait -= delta
		if _bubble_wait <= 0.0:
			_bubble_wait = 0.16
			_boil(8)
		return
	if before < BOIL:
		_body.visible = true
		_jelly.kick(3.5)
		Sfx.play("splash", 2.0, 0.8)
		Sfx.play("roar")
		for i in 3:
			Effects.burst(get_parent(), global_position + Vector3(0, 0.2 + i * 0.25, 0), WATER, 26, "sparkle", 3.4 + i, 0.24)
		emerged.emit()
	var t := _age - BOIL
	var out := t - STAY
	var high := 1.0 - pow(1.0 - minf(1.0, t / 0.45), 3.0)
	if out > 0.0:
		high = 1.0 - ease(minf(1.0, out / SINK), 2.2)
	_body.position.y = (high - 1.0) * DEEP * _water.size + sin(_age * 2.6) * 0.03
	_body.rotation = Vector3(sin(_age * 2.0) * 0.04, 0, sin(_age * 2.3) * 0.07)
	_jelly.step(delta)
	if t > 0.4 and _said == 0:
		_said = 1
		_bubble.say(FIRST if _gift else AGAIN.pick_random())
	if _gift and t > 2.7 and _said == 1:
		_said = 2
		_bubble.say(GIFT)
	if t > 1.2 + _spat * 0.16 and _spat < GOAL:
		_spit()
	if out > 0.0 and out - delta <= 0.0:
		_bubble.hush()
		Sfx.play("bubbles", 0.0, 0.8)
		Effects.burst(get_parent(), global_position + Vector3(0, 0.1, 0), WATER, 20, "sparkle", 2.2, 0.2)
	if out > SINK:
		up = false
		_body.visible = false


## 받았던 크레딧을 하나씩 뱉는다.
func _spit() -> void:
	_spat += 1
	_jelly.kick(1.4)
	Sfx.play("plop", -4.0, 0.9 + _spat * 0.08)
	var coin := Credit.create(1)
	coin.scale = Vector3.ONE * 1.5
	get_parent().add_child(coin)
	coin.global_position = _body.to_global(Vector3(0, 0.84, 0.42))
	var spot := to_global(Vector3(randf_range(-0.8, 0.8), 0, _water.shore + randf() * 0.5)) * Vector3(1, 0, 1)
	var goal: Callable = _hand if _hand.is_valid() else func() -> Transform3D: return Transform3D(Basis.from_scale(Vector3.ONE * 1.5), spot)
	Effects.fly(coin, goal, 0.6, 0.7, func() -> void:
		coin.queue_free()
		Sfx.play("clink", -6.0), TAU * 2.0)


func is_aimed(from: Vector3, way: Vector3, reach := Shop.POKE_REACH) -> bool:
	return up and _age > BOIL + 0.4 and Shop.aim_gap(_body, AABB(Vector3(-0.42, 0, -0.4), Vector3(0.84, 1.3, 0.75)), from, way) < reach


func poke() -> void:
	_jelly.kick(2.4)
	Sfx.play("talk", 0.0, 0.6)
	Effects.burst(get_parent(), _body.to_global(Vector3(0, 1.2, 0.2)), Color.WHITE, 6, "heart", 1.8, 0.16)


func hit(line: int) -> void:
	_jelly.kick(3.0)
	Sfx.play("talk", 0.0, 0.55)
	if _said > 0 and _age - BOIL < STAY - 1.0:
		_bubble.say(HURT[line % HURT.size()])
