class_name ToyTricks
extends RefCounted
## 소품을 건드리면 저마다 벌이는 재롱. 내 화면에서만 보인다.

const CANDY: Array[Color] = [Color("ff8fae"), Color("ffd45c"), Color("8ed9b5"), Color("9ccbf7"), Color("c9b7f5"), Color("ffa98f")]
## 춤 기계의 불빛이 도는 시간(초).
const DANCE_TIME := 6.0
## 오락기의 신기록이 나올 확률.
const HIGH_SCORE := 0.12
## 로켓이 수 하나를 세는 시간(초)과, 새 로켓이 기다리는 땅속의 깊이(m).
const COUNT := 0.5
const DEPTH := 7.0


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
		"mannequin":
			_move(toy, 1.1, func(t: float) -> Array: return [Vector3.ZERO, Vector3(0, TAU * 2.0 * (1.0 - pow(1.0 - t, 3.0)), 0)])
		"lollipop_tree":
			_move(toy, 1.6, func(t: float) -> Array: return [Vector3.ZERO, Vector3(0, TAU * 3.0 * (1.0 - pow(1.0 - t, 3.0)), 0)])
		"candy_cane", "coral":
			_move(toy, 1.0, func(t: float) -> Array: return [Vector3.ZERO, Vector3(0, 0, sin(t * PI * 5.0) * 0.1 * (1.0 - t))])
		"macarons", "ice_cream":
			_move(toy, 0.8, func(t: float) -> Array: return [Vector3(0, absf(sin(t * TAU)) * 0.3 * (1.0 - t), 0), Vector3(0, 0, sin(t * PI * 4.0) * 0.07 * (1.0 - t))])
		"donut":
			_move(toy, 1.2, func(t: float) -> Array: return [Vector3(0, sin(t * PI) * 0.55, 0), Vector3(0, TAU * smoothstep(0.0, 1.0, t), 0)])
		"cupcake":
			Effects.confetti(shop, top, 30, 0.7)
		"fish_tank":
			_move(toy, 2.4, func(t: float) -> Array: return [Vector3.ZERO, Vector3(0, TAU * smoothstep(0.0, 1.0, t), 0)])
			_bubble_up(shop, node, 1.2)
		"clam":
			_show_pearl(shop, node)
		"submarine":
			_move(toy, 3.0, func(t: float) -> Array: return [Vector3(0, sin(t * PI) * 0.35, 0), Vector3(sin(t * TAU) * 0.05, sin(t * TAU) * 0.3, sin(t * TAU) * 0.16)])
			_bubble_up(shop, node, 1.6)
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


## 물방울이 보글보글 올라온다.
static func _bubble_up(shop: Shop, node: Node3D, high: float) -> void:
	var tween := shop.create_tween()
	for i in 6:
		tween.tween_callback(func() -> void:
			Sfx.play("plop", -9.0, randf_range(1.4, 2.0))
			Effects.burst(shop, node.global_position + Vector3(randf_range(-0.4, 0.4), high * randf(), randf_range(-0.4, 0.4)) + node.global_basis.z * 0.5, Color("d5f4ff"), 4, "sparkle", 1.6, 0.16))
		tween.tween_interval(0.22)


## 조개가 품고 있던 진주가 떠올라 한 바퀴 돌고 돌아간다.
static func _show_pearl(shop: Shop, node: Node3D) -> void:
	if shop.has_node("Pearl"):
		return
	var pearl := _ball(0.16)
	pearl.name = "Pearl"
	pearl.material_override = Toys.paint(Color("fffaf2"), 0.1, 0.35)
	shop.add_child(pearl)
	var low := node.global_transform * Vector3(0, 0.46, 0.1)
	var tween := pearl.create_tween()
	tween.tween_method(func(t: float) -> void:
		pearl.global_position = low + Vector3(sin(t * TAU) * 0.3, sin(t * PI) * 1.0, 0), 0.0, 1.0, 2.0)
	tween.tween_callback(pearl.queue_free)
	Effects.burst(shop, low + Vector3(0, 0.6, 0), Color("fffaf2"), 14, "sparkle", 2.0, 0.2)


## 색색의 불빛이 돈다.
static func _disco(shop: Shop, at: Vector3) -> void:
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


## 셋을 세고 하늘 높이 날아가 돌아오지 않는다. 잠시 뒤 땅이 흔들리다가 새 로켓이 흙을 뚫고 튀어나온다.
## 그동안에는 다시 건드려도 그대로 이어진다.
static func _launch(shop: Shop, toy: Dictionary) -> void:
	if toy.has("moving") and (toy.moving as Tween).is_running():
		return
	var node: MeshInstance3D = toy.node
	if not toy.has("home"):
		toy.home = [node.position, node.rotation]
	var home: Vector3 = toy.home[0]
	var turn: Vector3 = toy.home[1]
	var at := home + Vector3(0, 2.6, 1.4)
	var tween := node.create_tween()
	toy.moving = tween
	for word: String in ["3", "2", "1"]:
		tween.tween_callback(func() -> void:
			Sfx.play("beep", 0.0, 0.9)
			Effects.float_text(shop, at, word, Color("ffe48a"), 0.42))
		tween.tween_method(func(t: float) -> void:
			node.position = home + Vector3(sin(t * 31.0), 0, cos(t * 27.0)) * 0.05, 0.0, 1.0, COUNT)
	tween.tween_callback(func() -> void:
		Sfx.play("fire", 4.0, 0.55)
		Sfx.play("cheer")
		Effects.float_text(shop, at, "발사!", Color("ff9ec4"), 0.5))
	var puffs := [0]
	tween.tween_method(func(t: float) -> void:
		var high := 60.0 * pow(t, 2.4)
		node.position = home + Vector3(0, high, 0)
		node.rotation = turn + Vector3(0, high * 0.1, 0)
		if high < 26.0 and int(t * 24.0) > puffs[0]:
			puffs[0] = int(t * 24.0)
			Effects.burst(shop, node.position + Vector3(0, 0.3, 0), Color("ffc06b") if puffs[0] % 2 else Color("ff8fa8"), 9, "sparkle", 2.6, 0.42), 0.0, 1.0, 3.0)
	tween.tween_callback(func() -> void:
		# 이제부터는 새 로켓이다.
		node.position = home + Vector3(0, -DEPTH, 0)
		node.rotation = turn
		node.set_instance_shader_parameter("hue", randf_range(0.12, 0.88)))
	tween.tween_interval(1.2)
	var clods: Array[MeshInstance3D] = []
	tween.tween_callback(func() -> void:
		Sfx.play("squeeze", 2.0, 0.4)
		for i in 9:
			var clod := Toys.make("props/moon_rock", randf_range(0.5, 0.8))
			clod.position = home + Vector3(sin(i * TAU / 9.0), 0, cos(i * TAU / 9.0)) * 1.25 + Vector3(0, -0.8, 0)
			clod.rotation.y = i * 2.1
			shop.add_child(clod)
			clods.append(clod))
	# 땅이 들썩이며 흙이 부풀어 오른다.
	tween.tween_method(func(t: float) -> void:
		for i in clods.size():
			clods[i].position.y = lerpf(-0.8, -0.1, t) + sin(t * 40.0 + i * 2.0) * 0.06
		if randf() < 0.3:
			Effects.burst(shop, home + Vector3(randf_range(-1.0, 1.0), 0.2, randf_range(-1.0, 1.0)), Color("c9c2ea"), 3, "sparkle", 1.8, 0.24), 0.0, 1.0, 1.4)
	tween.tween_callback(func() -> void:
		Sfx.play("clunk", 5.0, 0.6)
		Sfx.play("fire", 2.0, 0.8)
		Effects.burst(shop, home + Vector3(0, 0.4, 0), Color("d9d3f3"), 40, "sparkle", 5.0, 0.5)
		Effects.confetti(shop, home + Vector3(0, 2.0, 1.0), 40, 1.0)
		for clod in clods:
			var out := (clod.position - home) * Vector3(1, 0, 1)
			var hop := clod.create_tween()
			hop.tween_method(func(t: float) -> void:
				clod.position = home + out * (1.0 + t * 0.9) + Vector3(0, sin(t * PI) * 1.4 - t * 1.4, 0)
				clod.rotation.x = t * 3.0, 0.0, 1.0, 0.9)
			hop.tween_callback(clod.queue_free))
	tween.tween_property(node, "position:y", home.y + 1.1, 0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(node, "position:y", home.y, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(func() -> void:
		toy.jelly.kick(2.0)
		Sfx.play("bounce", 0.0, 0.7)
		Effects.float_text(shop, at, "쑥!", Color("ffe48a"), 0.5))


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
