class_name ToyTricks
extends RefCounted
## 소품을 건드리면 저마다 벌이는 재롱. 내 화면에서만 보이고, 끝나면 모두 제자리로 돌아온다.

const WISHES: Array[String] = ["인형 많이 뽑게\n해 주세요!", "반짝이 인형을\n만나게 해 주세요!", "집게가 튼튼해지게\n해 주세요!", "부자 되게\n해 주세요!", "피버 타임이\n빨리 오게 해 주세요!"]
const CANDY: Array[Color] = [Color("ff8fae"), Color("ffd45c"), Color("8ed9b5"), Color("9ccbf7"), Color("c9b7f5"), Color("ffa98f")]
## 춤 기계를 건드리면 구경꾼들이 함께 춤추는 시간(초).
const DANCE_TIME := 6.0
## 오락기의 신기록이 나올 확률.
const HIGH_SCORE := 0.12


## toy는 Shop.toys의 소품, top은 그 꼭대기다.
static func play(shop: Shop, toy: Dictionary, top: Vector3) -> void:
	var node: Node3D = toy.node
	var front := node.global_basis.z.normalized()
	match toy.kind:
		"gumball":
			_drop_out(shop, _ball(0.085), top * Vector3(1, 0, 1) + Vector3(0, 0.55, 0) + front * 0.35, front)
		"vending":
			_drop_out(shop, _can(), top * Vector3(1, 0, 1) + Vector3(0, 0.4, 0) + front * 0.5, front)
		"arcade":
			_play_arcade(shop, top + front * 0.3)
		"dance_machine":
			_disco(shop, top + front * 0.6)
		"fountain":
			_wish(shop, top)
		"mannequin":
			_move(toy, 1.1, func(t: float) -> Array: return [Vector3.ZERO, Vector3(0, TAU * 2.0 * (1.0 - pow(1.0 - t, 3.0)), 0)])
		"pencils":
			_move(toy, 0.9, func(t: float) -> Array: return [Vector3(0, sin(t * PI) * 0.25, 0), Vector3(0, TAU * (1.0 - pow(1.0 - t, 3.0)), 0)])
		"moon_rock":
			_move(toy, 3.4, func(t: float) -> Array: return [Vector3(0, pow(sin(t * PI), 0.8) * 1.1, 0), Vector3(sin(t * TAU) * 0.3, sin(t * PI) * 0.9, 0)])
		"rocket":
			_launch(shop, toy)
		"crates":
			_move(toy, 0.7, func(t: float) -> Array: return [Vector3(0, absf(sin(t * TAU)) * 0.16 * (1.0 - t), 0), Vector3(0, 0, sin(t * PI * 4.0) * 0.09 * (1.0 - t))])
		"lamp_post":
			_move(toy, 0.9, func(t: float) -> Array: return [Vector3.ZERO, Vector3(0, 0, sin(t * PI * 5.0) * 0.05 * (1.0 - t))])
		"trash_cans":
			_peek(shop, node.global_position + Vector3(0, top.y * 0.55, 0), front)
		"balloon_cart":
			_let_go(shop, top)
		"planter":
			Effects.burst(shop, top, Color.WHITE, 8, "heart", 2.2, 0.17)
		"notebooks_shelf":
			Effects.confetti(shop, top + front * 0.4, 26, 0.6)


## 소품을 잠깐 움직인다. path(0~1)는 [옮길 거리, 돌릴 각도]를 돌려준다. 다시 건드리면 처음부터 한다.
static func _move(toy: Dictionary, time: float, path: Callable) -> void:
	var node: Node3D = toy.node
	if not toy.has("home"):
		toy.home = [node.position, node.rotation]
	if toy.has("moving"):
		(toy.moving as Tween).kill()
	var tween := node.create_tween()
	toy.moving = tween
	tween.tween_method(func(t: float) -> void:
		var pose: Array = path.call(t)
		node.position = toy.home[0] + pose[0]
		node.rotation = toy.home[1] + pose[1], 0.0, 1.0, time)
	tween.tween_callback(func() -> void:
		node.position = toy.home[0]
		node.rotation = toy.home[1])


static func _ball(radius: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	node.mesh = shape
	node.material_override = Toys.paint(CANDY.pick_random(), 0.25)
	return node


static func _can() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = 0.07
	shape.bottom_radius = 0.07
	shape.height = 0.2
	node.mesh = shape
	node.material_override = Toys.paint(CANDY.pick_random(), 0.3)
	return node


## 앞으로 굴러 나와 통통 튀다가 톡 터진다.
static func _drop_out(shop: Shop, thing: Node3D, from: Vector3, front: Vector3) -> void:
	shop.add_child(thing)
	var side := front.cross(Vector3.UP)
	var to := from + front * randf_range(0.7, 1.2) + side * randf_range(-0.7, 0.7)
	var low := 0.08
	var turn := randf_range(5.0, 9.0)
	var tween := thing.create_tween()
	tween.tween_method(func(t: float) -> void:
		var way := 1.0 - pow(1.0 - t, 1.7)
		# 떨어진 뒤로 점점 낮게 세 번 튄다.
		var height := lerpf(from.y, low, t / 0.3 * t / 0.3) if t < 0.3 else low + absf(sin((t - 0.3) / 0.7 * PI * 3.0)) * 0.34 * pow(1.0 - t, 1.3)
		thing.global_position = Vector3(lerpf(from.x, to.x, way), height, lerpf(from.z, to.z, way))
		thing.rotation = Vector3(way * turn, way * 2.0, 0), 0.0, 1.0, 1.5)
	for i in 3:
		tween.parallel().tween_callback(Sfx.play.bind("plop", -6.0 - i * 4.0, 1.4 + i * 0.15)).set_delay(0.45 + i * 0.35)
	tween.tween_interval(0.9)
	tween.tween_callback(func() -> void:
		Effects.burst(shop, thing.global_position, Color.WHITE, 6, "sparkle", 1.2, 0.1)
		Sfx.play("near", -8.0, 1.6)
		thing.queue_free())


## 짧은 게임 소리와 함께 점수가 떠오른다.
static func _play_arcade(shop: Shop, at: Vector3) -> void:
	var best := randf() < HIGH_SCORE
	var tween := shop.create_tween()
	for i in 4:
		tween.tween_callback(Sfx.play.bind("beep", -2.0, [1.0, 1.26, 1.5, 2.0][i] if best else randf_range(0.8, 1.9)))
		tween.tween_interval(0.09)
	tween.tween_callback(func() -> void:
		var score := (randi_range(80, 99) if best else randi_range(1, 60)) * 100
		Effects.float_text(shop, at, "신기록 %s점!" % Data.comma(score) if best else "%s점" % Data.comma(score), Color("ffe48a") if best else Color("e9dcff"), 0.26 if best else 0.2)
		if best:
			Sfx.play("fever_end")
			Effects.confetti(shop, at, 40, 0.8))


## 색색의 불빛이 돌고 구경꾼들이 함께 춤춘다.
static func _disco(shop: Shop, at: Vector3) -> void:
	shop.danced.emit(DANCE_TIME)
	if shop.has_node("Disco"):
		return
	var light := OmniLight3D.new()
	light.name = "Disco"
	light.omni_range = 7.0
	light.position = at + Vector3(0, 0.5, 0)
	shop.add_child(light)
	var tween := light.create_tween()
	tween.tween_method(func(t: float) -> void:
		light.light_color = Color.from_hsv(fmod(floorf(t * DANCE_TIME * 3.0) * 0.23, 1.0), 0.6, 1.0)
		light.light_energy = 2.4 * minf(1.0, (1.0 - t) * 6.0) * (0.6 + 0.4 * absf(sin(t * DANCE_TIME * PI * 3.0))), 0.0, 1.0, DANCE_TIME)
	tween.tween_callback(light.queue_free)


## 동전을 퐁당 던지고 소원을 빈다. 크레딧은 줄지 않는다.
static func _wish(shop: Shop, top: Vector3) -> void:
	var coin := Credit.create(1)
	shop.add_child(coin)
	var view := shop.get_viewport().get_camera_3d()
	var from := view.global_position + view.global_basis * Vector3(0.25, -0.3, -0.6)
	var to := Vector3(top.x, top.y * 0.45, top.z) + (from - top).slide(Vector3.UP).normalized() * 0.75
	var size := coin.scale
	var tween := coin.create_tween()
	tween.tween_method(func(t: float) -> void:
		coin.global_position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 0.7, 0)
		coin.rotation = Vector3(t * 14.0, t * 3.0, 0)
		coin.scale = size, 0.0, 1.0, 0.62)
	tween.tween_callback(func() -> void:
		coin.queue_free()
		Sfx.play("plop", 0.0, 1.5)
		Effects.burst(shop, to, Color("bfeaff"), 26, "sparkle", 3.4, 0.14)
		Effects.float_text(shop, to + Vector3(0, 0.5, 0), WISHES.pick_random(), Color("d8f3ff"), 0.17))


## 쓰레기통 뒤에서 고양이가 고개를 내밀었다가 숨는다.
static func _peek(shop: Shop, at: Vector3, front: Vector3) -> void:
	if shop.has_node("Peek"):
		return
	var cat := Toys.doll(Game.doll_of("claw", 1), 0.62)
	cat.name = "Peek"
	shop.add_child(cat)
	var low := at + front * -0.12 + Vector3(0, -0.45, 0)
	cat.position = low
	cat.rotation.y = atan2(front.x, front.z)
	var tween := cat.create_tween()
	tween.tween_property(cat, "position:y", low.y + 0.62, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		Sfx.play("hello", -4.0, 1.5)
		Effects.float_text(shop, cat.global_position + Vector3(0, 0.75, 0), "야옹!", Color("ffe9c9"), 0.2))
	tween.tween_property(cat, "rotation:z", 0.16, 0.25)
	tween.tween_property(cat, "rotation:z", -0.16, 0.35)
	tween.tween_property(cat, "rotation:z", 0.0, 0.2)
	tween.tween_property(cat, "position:y", low.y, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(cat.queue_free)


## 셋을 세고 하늘 높이 솟았다가 사뿐히 내려앉는다. 나는 동안에는 다시 건드려도 그대로 난다.
static func _launch(shop: Shop, toy: Dictionary) -> void:
	if toy.has("moving") and (toy.moving as Tween).is_running():
		return
	var node: Node3D = toy.node
	var count := 1.5
	_move(toy, 7.5, func(t: float) -> Array:
		var now := t * 7.5
		var shake := minf(now / count, 1.0) * 0.05 * float(now < 3.0 or now > 5.2 and now < 7.0)
		var high := 0.0
		if now > count:
			high = 32.0 * pow(clampf((now - count) / 2.2, 0.0, 1.0), 2.4) if now < 4.7 else 32.0 * pow(clampf(1.0 - (now - 4.7) / 2.4, 0.0, 1.0), 2.2)
		return [Vector3(sin(now * 61.0) * shake, high, cos(now * 53.0) * shake), Vector3(0, high * 0.12, 0)])
	var at := node.global_position + Vector3(1.0, 2.6, 1.4)
	var tween := shop.create_tween()
	for word: String in ["3", "2", "1"]:
		tween.tween_callback(func() -> void:
			Sfx.play("beep", 0.0, 0.9)
			Effects.float_text(shop, at, word, Color("ffe48a"), 0.42))
		tween.tween_interval(count / 3.0)
	tween.tween_callback(func() -> void:
		Sfx.play("fire", 4.0, 0.55)
		Sfx.play("cheer")
		shop.danced.emit(1.5)
		Effects.float_text(shop, at, "발사!", Color("ff9ec4"), 0.5))
	for i in 34:
		tween.tween_callback(func() -> void:
			if node.position.y < 14.0:
				Effects.burst(shop, node.global_position + Vector3(0, 0.3, 0), Color("ffc06b") if i % 2 else Color("ff8fa8"), 9, "sparkle", 2.6, 0.42))
		tween.tween_interval(0.16)
	tween.tween_callback(Sfx.play.bind("bounce", 0.0, 0.7))


## 풍선 하나가 줄을 놓치고 하늘로 떠오른다.
static func _let_go(shop: Shop, at: Vector3) -> void:
	var balloon := _ball(0.21)
	balloon.scale.y = 1.15
	var string := Toys.box(Vector3(0.012, 0.6, 0.012), Color.WHITE)
	string.position.y = -0.5
	balloon.add_child(string)
	shop.add_child(balloon)
	var drift := Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.0, 1.0))
	var tween := balloon.create_tween()
	tween.tween_method(func(t: float) -> void:
		balloon.global_position = at + drift * t + Vector3(sin(t * 11.0) * 0.18, t * 8.5, 0)
		balloon.rotation.z = sin(t * 11.0 + 1.0) * 0.14, 0.0, 1.0, 5.0)
	tween.tween_callback(func() -> void:
		Effects.burst(shop, balloon.global_position, Color.WHITE, 8, "sparkle", 2.0, 0.2)
		Sfx.play("balloon_pop", -14.0, 1.3)
		balloon.queue_free())
