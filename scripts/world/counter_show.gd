class_name CounterShow
extends Node3D
## 판매대 연출. 인형이 판매대에 놓이면 계산대에서 별이 튀어나오고, 점원이 한마디 하며 인형을 받아 안는다.

## 계산이 끝나 금액이 화면에 보여야 할 때.
signal paid(price: float)
signal star_arrived(streak: int)

const TOP := 0.99
const SPOTS: Array[Vector3] = [Vector3(0.0, TOP, 0.24), Vector3(0.8, TOP, 0.2), Vector3(0.4, TOP, 0.32), Vector3(-0.2, TOP, 0.0), Vector3(1.05, TOP, -0.05)]
const REGISTER := Vector3(-0.82, 1.06, -0.1)
const KEEPER := Vector3(0.42, 0, -1.02)
## 점원의 눈높이
const EYES := 1.5
## 가게마다 다른 점원: [인형, 옷, 옷 색]
const KEEPERS := [["bear", 2, 0], ["shiba", 6, 1], ["panda", 1, 0], ["cat", 7, 3], ["fox", 5, 2], ["ginger", 1, 1], ["unicorn", 3, 4]]
const MAX_TOYS := 16
const MAX_STARS := 36
## 점원이 말을 걸 만큼 가까운 거리(m)와, 한꺼번에 많이 판다고 여기는 인형 수.
const TALK_DISTANCE := 7.0
const MANY := 5
## 이만큼 한 번에 팔면 마지막에 점원이 종이 꽃가루를 뿌린다.
const HAUL := 10
## 이만큼(초) 팔지 않으면 다음 판매부터 새로 더한다.
const SUM_REST := 4.0

## 판매대에 놓였지만 아직 계산하지 않은 금액.
var pending := 0.0
## 별이 날아갈 곳(Transform3D)을 돌려주는 함수.
var wallet: Callable
## 기계로 뽑는 동안에는 소리를 내지 않는다.
var muted := false
## 점원이 바라볼 곳.
var watch := Vector3.ZERO
var customer: Customer

var _keeper: Node3D
var _keeper_jelly: Jelly
var _drawer: MeshInstance3D
var _display: Label3D
var _display_jelly: Jelly
## 이어서 판 인형의 값과 그동안 마친 미션의 보상을 더한 금액.
var total := 0.0
var _total_wait := 0.0
var _next := 0
var _toys := 0
var _stars := 0
var _streak := 0
var _joy := 0.0
var _open := 0.0
## 연달아 팔 때 반짝이와 하트가 화면을 덮지 않게 쉬는 시간.
var _spark_wait := 0.0
var _heart_wait := 0.0
var _bubble: SpeechBubble
var _said := ""
var _talk_wait := 0.0
## 한 번에 많이 팔아 축하할 인형 수와, 인형이 다 도착하기를 기다릴 시간(초).
var _haul := 0
var _haul_wait := 0.0
var _phase := 0.0


func _ready() -> void:
	var look: Array = KEEPERS[Game.level("shop")]
	var doll := Data.DOLLS.find_custom(func(info: Dictionary) -> bool: return info.id == look[0])
	_keeper = Node3D.new()
	_keeper.position = KEEPER
	add_child(_keeper)
	# 키가 작은 인형도 얼굴이 판매대 위로 올라오게 눈높이를 맞추어 세운다.
	var size := 1.5
	var body := DrawerCabinet.dressed_doll({"doll": doll, "wear": look[1], "wear_color": look[2]}, size, Vector3(0, EYES - float(Toys.fit(doll).eyes[1]) * size, 0))
	_keeper.add_child(body)
	_keeper_jelly = Jelly.new(body)
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	var shape := CollisionShape3D.new()
	var tube := CylinderShape3D.new()
	tube.radius = 0.42
	tube.height = 1.6
	shape.shape = tube
	shape.position = KEEPER + Vector3(0, 0.8, 0)
	wall.add_child(shape)
	add_child(wall)
	# 점원이 딛고 선 발판
	var step := Toys.box(Vector3(1.0, 0.3, 0.7), Color("f7ddb9"))
	step.position = KEEPER + Vector3(0, 0.15, 0)
	add_child(step)
	_drawer = Toys.box(Vector3(0.4, 0.1, 0.3), Color("fffaf6"))
	_drawer.position = REGISTER
	add_child(_drawer)
	for i in 3:
		var coin := Toys.make("machines/star", 0.1)
		coin.position = Vector3((i - 1) * 0.11, 0.065, 0.07)
		coin.rotation = Vector3(-1.1, 0.3 * i, 0)
		_drawer.add_child(coin)
	_display = Toys.label("", 0.09, Color("ffe48a"))
	_display.position = Vector3(-0.82, 1.385, -0.183)
	_display.rotation.x = deg_to_rad(-14)
	add_child(_display)
	_display_jelly = Jelly.new(_display)
	_bubble = SpeechBubble.new()
	_bubble.position = KEEPER + Vector3(-0.1, 2.12, 0.4)
	add_child(_bubble)


func has_room() -> bool:
	return _toys < MAX_TOYS


## 인형 하나를 판다. reward는 팔면서 마친 미션의 보상이다. hurry(0~1)가 클수록 빨리 넘긴다. to_player가 참이면 별이 주인공에게 날아온다.
func sell(doll: int, from: Vector3, price: float, reward: float, hurry: float, to_player: bool, wanted := false) -> void:
	pending += price
	_toys += 1
	if wanted and customer:
		customer.expect()
	else:
		_talk(doll, wanted)
	var spot := SPOTS[_next % SPOTS.size()]
	_next += 1
	var start := to_local(from)
	var toy := Toys.doll(doll, 0.34)
	add_child(toy)
	toy.position = start
	var size := toy.scale
	var tween := toy.create_tween()
	tween.tween_method(func(t: float) -> void:
		toy.position = start.lerp(spot, t) + Vector3(0, sin(t * PI) * 0.38, 0)
		toy.rotation = Vector3(sin(t * PI) * -0.5, (1.0 - t) * TAU, 0), 0.0, 1.0, lerpf(0.36, 0.22, hurry))
	tween.tween_callback(func() -> void:
		if not muted:
			Sfx.play("plop", 0.0 if to_player else -8.0))
	tween.tween_property(toy, "scale", size * Vector3(1.28, 0.66, 1.28), 0.06).set_ease(Tween.EASE_OUT)
	tween.tween_property(toy, "scale", size, lerpf(0.34, 0.1, hurry)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		pending = maxf(0.0, pending - price)
		_ring(doll, price, reward, 0.0 if wanted else hurry, to_player, wanted))
	# 점원이 인형을 받아 안는다. 주문한 인형은 손님이 받아 안는다.
	var arms := KEEPER + Vector3(0, 0.98, 0.5)
	if wanted and customer:
		arms = Customer.arms()
	tween.tween_interval(lerpf(0.12, 0.0, hurry))
	tween.tween_method(func(t: float) -> void:
		toy.position = spot.lerp(arms, t) + Vector3(0, sin(t * PI) * 0.2, 0)
		toy.scale = size * lerpf(1.0, 0.75, t)
		toy.rotation.y = t * TAU, 0.0, 1.0, lerpf(0.34, 0.2, hurry))
	tween.tween_callback(func() -> void:
		if wanted and customer:
			customer.receive(doll)
			Sfx.play("order_done")
			toy.visible = false
			return
		_joy = 1.0
		_keeper_jelly.kick(1.1)
		if _heart_wait <= 0.0:
			_heart_wait = 0.45
			Effects.burst(self, to_global(KEEPER + Vector3(0, 1.62, 0.5)), Color.WHITE, 7, "heart", 2.0, 0.15))
	tween.tween_property(toy, "scale", Vector3.ONE * 0.01, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		_toys -= 1
		toy.queue_free())


## 들고 온 인형 count개를 모두 올려놓았다. 많이 가져왔으면 계산이 끝날 때 축하한다.
func finish(count: int) -> void:
	if count >= HAUL:
		_haul = count
		_haul_wait = 0.5


func _celebrate() -> void:
	_joy = 1.6
	_keeper_jelly.kick(2.6)
	_display_jelly.kick(5.0)
	Effects.confetti(self, to_global(REGISTER + Vector3(-0.4, 0.5, 0.3)), mini(24 + _haul * 2, 90), 0.8)
	if not muted:
		Sfx.play("cheer", -3.0, 1.1)
		Sfx.play("clap", -6.0)
	_haul = 0


## 점원이 말을 건다. 연달아 팔 때는 앞의 말이 끝난 뒤에, 귀한 인형이면 조금 일찍 다음 말을 한다.
func _talk(doll: int, wanted: bool) -> void:
	var rare := wanted or Data.is_shiny(doll) or int(Data.DOLLS[doll].grade) >= KeeperTalk.RARE
	if muted or _talk_wait > (1.2 if rare else 0.0) or global_position.distance_to(watch) > TALK_DISTANCE:
		return
	_speak(KeeperTalk.pick(Game.level("shop"), doll, Game.bag.size() + 1 >= MANY, wanted, _said))


func _speak(line: String) -> void:
	_said = line
	_talk_wait = SpeechBubble.time_for(_said) + 0.6
	_bubble.say(_said)
	var voice := create_tween()
	for i in 4:
		voice.tween_callback(Sfx.play.bind("talk", 0.0, randf_range(0.9, 1.2)))
		voice.tween_interval(0.075)


## 점원을 바라보고 있는지 알려 준다.
func is_aimed(from: Vector3, way: Vector3, reach := Shop.POKE_REACH) -> bool:
	return Shop.aim_gap(self, AABB(KEEPER + Vector3(-0.45, 0.3, -0.45), Vector3(0.9, 1.6, 0.9)), from, way) < reach


## 점원을 톡 건드린다. 깡충거리며 한마디 한다.
func poke() -> void:
	_joy = maxf(_joy, 0.6)
	_keeper_jelly.kick(2.2)
	Effects.burst(self, to_global(KEEPER + Vector3(0, 1.62, 0.5)), Color.WHITE, 5, "heart", 1.8, 0.14)
	if _talk_wait <= 0.6:
		_speak(KeeperTalk.poked(Game.level("shop"), _said))


## 던진 크레딧에 맞았다.
func hit(line: int) -> void:
	_joy = maxf(_joy, 0.5)
	_keeper_jelly.kick(3.0)
	_speak(KeeperTalk.hit(Game.level("shop"), line))


## 이어서 판 금액을 계산대에 더해서 보여 준다.
func add_up(amount: float) -> void:
	total = amount + (total if _total_wait > 0.0 else 0.0)
	_total_wait = SUM_REST
	_display.text = Data.short(total)
	_display.pixel_size = minf(0.09, 0.62 / maxf(1.0, _display.text.length())) / 96.0
	_display_jelly.kick(3.0)


## 계산대가 열리고 금액이 뜬다. 등급이 높을수록 별이 많이 나온다.
func _ring(doll: int, price: float, reward: float, hurry: float, to_player: bool, wanted: bool) -> void:
	_open = 1.0
	add_up(price + reward)
	paid.emit(price)
	if _spark_wait <= 0.0:
		_spark_wait = 0.3
		Effects.burst(self, to_global(REGISTER + Vector3(0, 0.2, 0.3)), Color("ffe28a"), 8, "sparkle", 1.7, 0.11)
	if not to_player or not wallet.is_valid():
		return
	var count := clampi(2 + int(Data.DOLLS[doll].grade) + (6 if wanted else 0) + (6 if Data.is_shiny(doll) else 0), 2, 14)
	if hurry > 0.5:
		count = ceili(count / 3.0)
	for i in mini(count, MAX_STARS - _stars):
		_stars += 1
		var star := Toys.make("machines/star", 0.15)
		star.set_instance_shader_parameter("glow", 0.25)
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(star)
		star.position = REGISTER + Vector3(0, 0.03, 0.2)
		star.scale = Vector3.ONE * 0.02
		# 위로 튀어 올랐다가 지갑으로 빨려 간다.
		var top := REGISTER + Vector3(randf_range(-0.8, 0.0), randf_range(0.35, 0.65), randf_range(0.2, 0.55))
		var tween := star.create_tween()
		tween.tween_interval(i * 0.045)
		tween.tween_property(star, "position", top, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(star, "scale", Vector3.ONE * 0.15, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(star, "rotation:y", randf_range(-3.0, 3.0), 0.26)
		tween.tween_interval(0.05)
		tween.tween_callback(func() -> void:
			Effects.fly(star, wallet, 0.4, 0.05, func() -> void:
				star.queue_free()
				_stars -= 1
				_streak += 1
				star_arrived.emit(_streak), TAU))


func _process(delta: float) -> void:
	_display_jelly.step(delta)
	_keeper_jelly.step(delta)
	if _stars == 0 and _toys == 0:
		_streak = 0
	if _toys == 0:
		_total_wait -= delta
	_haul_wait -= delta
	if _haul > 0 and _toys == 0 and _haul_wait <= 0.0:
		_celebrate()
	_spark_wait -= delta
	_heart_wait -= delta
	_talk_wait -= delta
	_open = maxf(0.0, _open - delta * 1.6)
	_drawer.position.z = REGISTER.z + 0.24 * smoothstep(0.0, 0.55, _open)
	# 점원은 가만히 있을 때 살짝 흔들리고, 인형을 받으면 깡충거린다.
	_joy = maxf(0.0, _joy - delta * 1.1)
	_phase += delta
	_keeper.position.y = absf(sin(_phase * 9.0)) * 0.13 * smoothstep(0.0, 0.5, _joy)
	_keeper.rotation.z = sin(_phase * 1.7) * 0.02 + sin(_phase * 9.0) * 0.06 * _joy
	var way := to_local(watch) - KEEPER
	var turn := clampf(atan2(way.x, way.z), -0.7, 0.7) if Vector2(way.x, way.z).length() < 7.0 else 0.0
	_keeper.rotation.y = lerp_angle(_keeper.rotation.y, turn, 1.0 - exp(-delta * 5.0))
