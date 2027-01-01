class_name Shop
extends Node3D
## 가게 단계별 바닥, 벽, 장식, 하늘과 빛.

## 가게의 크기. 가운데(x = 0)를 기준으로 좌우가 똑같다.
const BOUNDS := Rect2(-17.0, -7.2, 34.0, 14.6)
## 하늘이 트인 가게에서 날아오를 수 있는 높이(m).
const SKY := 7.5
## 천장에 머리가 닿지 않게 비워 두는 높이(m).
const HEAD := 1.6

## 물이 있는 가게: 쇼핑몰의 분수대와 놀이공원의 호수. 던진 크레딧이 빠지고, 여러 번 빠지면 괴물이 나온다.
## at: 가운데, wide: 물의 가로와 세로 반지름, rim: 가장자리의 두께, surface: 물의 높이, size와 aside: 괴물의 크기와 가운데에서 비켜난 거리, shore: 뱉은 크레딧이 떨어지는 곳까지.
const WATERS := {
	"fountain": {"at": Vector3(-8.5, 0, 0.2), "wide": Vector2(1.17, 1.17), "rim": 0.36, "surface": 0.41, "size": 0.72, "aside": 0.68, "shore": 1.2},
	"lake": {"at": Vector3(-8.5, 0, 0.2), "wide": Vector2(1.9, 1.52), "rim": 0.3, "surface": 0.13, "size": 1.35, "aside": 0.15, "shore": 2.3},
}

const THEMES: Array[Dictionary] = [
	{ # 골목
		"floor": [3, "ddd8ec", "d0c9e4", "bbb1d4", 1.1], "wall": [3, "f3b9a6", "eba994", "fbe3d6", 0.7], "wall_height": 2.6,
		"sky": ["8fb8f0", "ffd9d2", "f1cfd8"], "sun": ["ffe2c4", 0.85], "ambient": 0.52, "stars": 0.0,
	},
	{ # 오락실
		"floor": [4, "b3a6e6", "ffd3ea", "c6f4ff", 1.3], "wall": [8, "c6baf3", "b9abec", "ffffff", 1.2], "wall_height": 4.4, "ceiling": "cdbff2",
		"sky": ["9384dd", "d9bdf2", "b3a6e6"], "sun": ["ffe6f6", 0.62], "ambient": 0.52, "stars": 0.0,
	},
	{ # 쇼핑몰
		"floor": [1, "f4ebee", "ecd7e2", "d9c2d2", 1.6], "wall": [8, "fff1f4", "ffe3ea", "ffffff", 1.5], "wall_height": 5.0, "ceiling": "fffafc",
		"sky": ["cfe6ff", "fff4f8", "ffe9f0"], "sun": ["fff8f0", 0.7], "ambient": 0.55, "stars": 0.0,
	},
	{ # 수족관
		"floor": [9, "a9dcee", "98d0e8", "c9ecf7", 1.5], "wall": [9, "6fb4dc", "65a9d6", "82c3e4", 1.3], "wall_height": 5.0, "ceiling": "5d9fd0",
		"sky": ["5a9bd6", "a9dcf2", "8fcbe6"], "sun": ["dff4ff", 0.6], "ambient": 0.56, "stars": 0.0,
	},
	{ # 놀이공원
		"floor": [5, "c3e2b6", "b3d8a6", "fff6cf", 1.4], "wall": [8, "ffb9cb", "fff7f2", "ffffff", 0.9], "wall_height": 1.1,
		"sky": ["83c4fa", "e9f6ff", "d4efc8"], "sun": ["fff6dc", 0.85], "ambient": 0.55, "stars": 0.0,
	},
	{ # 과자나라
		"floor": [10, "f6cbdd", "eebad0", "ffeef5", 1.0], "wall": [1, "f6cf9c", "f0c088", "dfa466", 0.55], "wall_height": 1.2,
		"sky": ["ffb8dc", "fff0e2", "ffdcea"], "sun": ["fff2dc", 0.8], "ambient": 0.56, "stars": 0.0,
	},
	{ # 우주
		"floor": [6, "d9d3f3", "c6beea", "b1a6de", 1.6], "wall": [0, "b3a7e6", "b3a7e6", "ffffff", 1.0], "wall_height": 0.7,
		"sky": ["17133f", "5b3f94", "2c2360"], "sun": ["eef0ff", 0.72], "ambient": 0.5, "stars": 1.0,
	},
]

## 소품을 건드릴 수 있는 거리(m).
const POKE_REACH := 4.2
## 소품을 건드리면 나는 소리와 튀는 조각의 색: 이름 → [소리, 음높이, 색]
const POKES := {
	"trash_cans": ["clunk", 1.3, "cfe3ea"], "crates": ["bonk", 0.8, "f3d3a4"], "bench": ["bounce", 1.2, "f3d3a4"],
	"planter": ["plop", 1.1, "a9e3b0"], "lamp_post": ["ching", 0.8, "fff0b3"], "gumball": ["clink", 0.7, "ffb3cb"], "arcade": ["beep", 1.0, "b9a7f5"],
	"dance_machine": ["cheer", 1.2, "ff9fc6"], "vending": ["dispense", 0.8, "a9d8f5"], "fountain": ["hop", 0.7, "a9e0fa"],
	"lake": ["plop", 0.6, "a9e0fa"],
	"mannequin": ["talk", 0.6, "f7d9c9"], "balloon_cart": ["spring", 0.7, "ffc2da"], "moon_rock": ["bounce", 0.7, "d3c7f5"],
	"rocket": ["beep", 0.8, "ffc2da"], "fish_tank": ["plop", 0.8, "bfe9ff"], "coral": ["plop", 1.3, "ffb9a8"],
	"clam": ["ching", 1.2, "fffaf2"], "submarine": ["beep", 0.6, "ffe28a"], "lollipop_tree": ["spring", 1.2, "ffb3d1"],
	"candy_cane": ["ching", 1.4, "ffb3c4"], "cupcake": ["squeeze", 1.1, "ffd3e6"], "donut": ["bounce", 0.9, "ff9fc4"],
	"macarons": ["squeeze", 1.3, "c9b7f5"], "ice_cream": ["plop", 0.7, "fff0d6"],
}
## 해파리 등이 천장의 등을 대신하는 가게.
const AQUARIUM := 3
const FISH: Array[Color] = [Color("ff9f7a"), Color("ffd45c"), Color("ff9fc4"), Color("fff6e8"), Color("b79bf2"), Color("8fe0b8")]
## 소품에 다시 별이 숨기까지 걸리는 시간(초): [가장 짧게, 가장 길게]
const STAR_REST: Array[float] = [150.0, 320.0]

var level := 0
## 건드릴 수 있는 소품: {node, jelly, box(소품 기준), kind, rest(별이 다시 숨기까지 남은 시간)}
var toys: Array[Dictionary] = []
## 물이 있으면 WATERS의 하나.
var water := {}
var _spinners: Array[Dictionary] = []
## 떠다니는 것: {node, home, sway(좌우로 오가는 거리), rise(위아래로 오가는 거리), speed, phase, swims(가는 쪽을 바라보는지)}
var _floaters: Array[Dictionary] = []
var _time := 0.0
## 가게 안에 놓인 소품: {node, area(바닥에서 차지하는 자리), nodes(함께 치울 것들)}
var _props: Array[Dictionary] = []


static func bounds(_shop_level := 0) -> Rect2:
	return BOUNDS


static func create(shop_level: int) -> Shop:
	var shop := Shop.new()
	shop.level = shop_level
	return shop


func _ready() -> void:
	var theme := THEMES[level]
	_build_ground(theme)
	_build_bounds()
	match level:
		0: _alley()
		1: _arcade()
		2: _mall()
		3: _aquarium()
		4: _park()
		5: _candy_land()
		6: _space()


func has_ceiling() -> bool:
	return THEMES[level].has("ceiling")


## 벽의 높이(m).
func height() -> float:
	return THEMES[level].wall_height


## 발이 떠오를 수 있는 가장 높은 곳(m).
func headroom() -> float:
	return height() - HEAD if has_ceiling() else SKY


func _process(delta: float) -> void:
	_time += delta
	for item in _floaters:
		var t: float = _time * item.speed + item.phase
		var node: Node3D = item.node
		node.position = item.home + Vector3(sin(t) * item.sway, sin(t * 2.3 + item.phase) * item.rise, 0)
		if item.swims:
			node.rotation.y = lerp_angle(node.rotation.y, 0.0 if cos(t) > 0.0 else PI, 1.0 - exp(-delta * 5.0))
	for item in _spinners:
		(item.node as Node3D).rotate_object_local(item.axis, item.speed * delta)
	for toy in toys:
		toy.jelly.step(delta)
		toy.rest = maxf(0.0, toy.rest - delta)


## 바라보는 선이 node의 상자에 닿는 곳까지의 거리(m). 닿지 않으면 INF.
static func aim_gap(node: Node3D, box: AABB, from: Vector3, way: Vector3) -> float:
	var back := node.global_transform.affine_inverse()
	var hit: Variant = box.intersects_ray(back * from, back.basis * way)
	return INF if hit == null else (node.global_transform * (hit as Vector3)).distance_to(from)


## 바라보고 있는 소품의 번호. 없으면 -1.
func aimed_toy(from: Vector3, way: Vector3, reach := POKE_REACH) -> int:
	var best := -1
	var nearest := reach
	for i in toys.size():
		var gap := aim_gap(toys[i].node, toys[i].box, from, way)
		if gap < nearest:
			nearest = gap
			best = i
	return best


## 기계를 놓을 자리에 겹친 소품을 치운다. 가로등이면 불빛도 함께 치운다.
func make_room(area: Rect2) -> void:
	for prop: Dictionary in _props.duplicate():
		if not area.intersects(prop.area):
			continue
		_props.erase(prop)
		toys = toys.filter(func(toy: Dictionary) -> bool: return toy.node != prop.node)
		for node: Node in prop.nodes:
			node.queue_free()


## 소품을 톡 건드린다. 말랑하게 눌렸다 튀고, 숨어 있던 별이 있으면 나온다. 별이 나온 자리를 돌려준다(없으면 null).
func poke(index: int) -> Variant:
	var toy := toys[index]
	var info: Array = POKES[toy.kind]
	var node: Node3D = toy.node
	var top: Vector3 = node.global_transform * ((toy.box as AABB).get_center() + Vector3(0, (toy.box as AABB).size.y * 0.5, 0))
	toy.jelly.kick(2.4)
	Sfx.play(info[0], 0.0, info[1])
	Effects.burst(self, top, Color(info[2]), 9, "sparkle", 2.0, 0.16)
	ToyTricks.play(self, toy, top)
	if toy.rest > 0.0:
		return null
	toy.rest = randf_range(STAR_REST[0], STAR_REST[1])
	return top


static func pattern(info: Array, wall: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/floor.gdshader")
	material.set_shader_parameter("pattern", info[0])
	material.set_shader_parameter("color_a", Color(info[1]))
	material.set_shader_parameter("color_b", Color(info[2]))
	material.set_shader_parameter("color_line", Color(info[3]))
	material.set_shader_parameter("size", info[4])
	material.set_shader_parameter("wall", wall)
	return material


func _build_ground(theme: Dictionary) -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(260, 260)
	ground.mesh = plane
	ground.material_override = pattern(theme.floor, false)
	add_child(ground)
	var height: float = theme.wall_height
	var room := BOUNDS
	var center := room.get_center()
	var material := pattern(theme.wall, true)
	_wall(Vector3(room.size.x + 1.0, height, 0.3), Vector3(center.x, height / 2, room.position.y - 0.45), material)
	_wall(Vector3(room.size.x + 1.0, height, 0.3), Vector3(center.x, height / 2, room.end.y + 0.45), material, false)
	for side: float in [room.position.x - 0.45, room.end.x + 0.45]:
		_wall(Vector3(0.3, height, room.size.y + 1.2), Vector3(side, height / 2, center.y), material)
	if theme.has("ceiling"):
		_ceiling(height, Color(theme.ceiling))


## 천장과 등. 햇빛을 가리지 않게 그림자는 끈다.
func _ceiling(height: float, color: Color) -> void:
	var center := BOUNDS.get_center()
	var board := Toys.box(Vector3(BOUNDS.size.x + 1.2, 0.2, BOUNDS.size.y + 1.2), color, 0.9)
	board.material_override = Toys.paint(color, 0.9, 0.12)
	board.position = Vector3(center.x, height + 0.1, center.y)
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(board)
	for x in 5:
		for z in 2:
			if level == AQUARIUM:
				break
			var lamp := Toys.box(Vector3(2.6, 0.08, 0.7), Color.WHITE)
			lamp.material_override = Toys.paint(Color("fffaf0"), 0.6, 0.75)
			lamp.position = Vector3((x - 2) * 6.6, height - 0.04, center.y - 3.0 + z * 6.0)
			lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(lamp)


func _wall(size: Vector3, at: Vector3, material: Material, shadow := true) -> void:
	var wall := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	wall.mesh = box
	wall.material_override = material
	wall.position = at
	add_child(wall)
	var trim := Toys.box(Vector3(size.x + 0.12, 0.14, size.z + 0.12), Color("fffaf6"), 0.6)
	trim.position = at + Vector3(0, size.y / 2, 0)
	add_child(trim)
	var base := Toys.box(Vector3(size.x + 0.08, 0.22, size.z + 0.08), Color("fffaf6"), 0.6)
	base.position = Vector3(at.x, 0.11, at.z)
	add_child(base)
	if not shadow:
		for node: MeshInstance3D in [wall, trim, base]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_bounds() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var room := BOUNDS
	for item: Array in [[Vector3.RIGHT, room.position.x], [Vector3.LEFT, -room.end.x], [Vector3.BACK, room.position.y], [Vector3.FORWARD, -room.end.y]]:
		var shape := CollisionShape3D.new()
		var plane := WorldBoundaryShape3D.new()
		plane.plane = Plane(item[0], item[1])
		shape.shape = plane
		body.add_child(shape)
	add_child(body)


func _prop(model: String, at: Vector3, turn := 0.0, size := 1.0) -> MeshInstance3D:
	var node := Toys.make("props/" + model, size)
	node.position = at
	node.rotation.y = deg_to_rad(turn)
	add_child(node)
	if BOUNDS.has_point(Vector2(at.x, at.z)):
		var box := node.transform * node.mesh.get_aabb()
		_props.append({"node": node, "area": Rect2(box.position.x, box.position.z, box.size.x, box.size.z), "nodes": [node, _block(node)]})
		if POKES.has(model):
			_tease(node, model)
	return node


## 건드릴 수 있는 소품으로 삼는다.
func _tease(node: MeshInstance3D, model: String) -> void:
	toys.append({"node": node, "jelly": Jelly.new(node), "box": node.mesh.get_aabb(), "kind": model, "rest": randf_range(0.0, STAR_REST[0])})


## 가게 안의 소품은 걸어서 통과하지 못하게 한다.
func _block(node: MeshInstance3D) -> StaticBody3D:
	var box := node.mesh.get_aabb()
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	body.add_child(shape)
	if water and node.position == water.at and node.scale == Vector3.ONE:
		# 호수는 둥근 물가를 따라 막는다.
		shape.shape = node.mesh.create_convex_shape(true, true)
		body.position = node.position
	else:
		var form := BoxShape3D.new()
		form.size = box.size * node.scale
		shape.shape = form
		body.position = node.position + node.basis.orthonormalized() * (box.get_center() * node.scale)
	body.rotation = node.rotation
	add_child(body)
	return body


func _kenney(path: String, at: Vector3, turn := 0.0, size := 1.0) -> Node3D:
	var node := (load("res://assets/kenney/%s.glb" % path) as PackedScene).instantiate() as Node3D
	node.position = at
	node.rotation.y = deg_to_rad(turn)
	node.scale = Vector3.ONE * size
	Toys.soften(node)
	add_child(node)
	return node


func _spin(node: Node3D, axis: Vector3, speed: float) -> void:
	_spinners.append({"node": node, "axis": axis, "speed": speed})


func _banner(text: String, at: Vector3, color: Color, size := 0.9) -> void:
	var board := Toys.box(Vector3(text.length() * size * 0.95 + 0.8, size * 1.5, 0.16), color, 0.6)
	board.position = at
	add_child(board)
	var label := Toys.label(text, size)
	label.position = at + Vector3(0, 0, 0.1)
	add_child(label)


func _lamp(at: Vector3, color: Color, energy := 1.4, reach := 7.0) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	add_child(light)
	return light


## 같은 소품을 좌우에 마주 보게 놓는다.
func _pair(model: String, at: Vector3, turn := 0.0, size := 1.0) -> void:
	for side: float in [-1.0, 1.0]:
		_prop(model, Vector3(at.x * side, at.y, at.z), turn * side, size)


func _alley() -> void:
	var names := ["city/building-small-a", "city/building-small-b", "city/building-small-c", "city/building-small-d", "city/building-garage"]
	for i in 9:
		_kenney(names[i % names.size()], Vector3(-20.0 + i * 5.0, 0, -11.6), 0.0, 5.0)
		_kenney(names[(i + 2) % names.size()], Vector3(-20.0 + i * 5.0, 0, 12.2), 180.0, 5.0)
	for i in 4:
		_kenney("city/grass-trees-tall" if i % 2 else "city/grass-trees", Vector3(-21.5, 0, -7.0 + i * 5.0), i * 90.0, 4.5)
		_kenney("city/grass-trees" if i % 2 else "city/grass-trees-tall", Vector3(21.5, 0, -7.0 + i * 5.0), i * 90.0, 4.5)
	for side: float in [-1.0, 1.0]:
		_lamp_post(Vector3(side * 8.6, 0, -7.0))
		_lamp_post(Vector3(side * 9.6, 0, 7.0))
	_prop("trash_cans", Vector3(-16.4, 0, -2.0), 70.0)
	_prop("crates", Vector3(16.3, 0, -2.0), -60.0)
	_pair("bench", Vector3(6.4, 0, 6.8), 180.0)
	_pair("planter", Vector3(4.4, 0, -6.85))
	_prop("planter", Vector3(12.6, 0, -6.85))
	for i in 3:
		_cloud(Vector3(-16.0 + i * 15.0, 9.0 + (i % 2) * 1.5, -20.0), 3.2)
		_cloud(Vector3(-12.0 + i * 14.0, 10.0 - (i % 2) * 1.5, 22.0), 3.2)


func _lamp_post(at: Vector3) -> void:
	_prop("lamp_post", at, 0.0 if at.z < 0.0 else 180.0)
	var light := _lamp(at + Vector3(0, 2.6, 0.8 if at.z < 0.0 else -0.8), Color("ffdf9e"), 1.2, 6.0)
	_props[-1].nodes.append(light)


func _cloud(at: Vector3, size: float, color := Color("fffafc")) -> void:
	# 1인칭에서 올려다봐도 폭신해 보이도록 공 여러 개를 뭉쳐 만든다.
	var cloud := Node3D.new()
	cloud.position = at
	add_child(cloud)
	for puff: Vector4 in [Vector4(0, 0.1, 0, 0.62), Vector4(-0.62, -0.05, 0.05, 0.44), Vector4(0.64, -0.03, -0.05, 0.48), Vector4(0.25, 0.32, 0.1, 0.44), Vector4(-1.05, -0.12, 0, 0.28), Vector4(1.1, -0.1, 0, 0.3)]:
		var ball := MeshInstance3D.new()
		ball.mesh = SphereMesh.new()
		ball.material_override = Toys.paint(color, 1.0, 0.3)
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ball.position = Vector3(puff.x, puff.y, puff.z) * size
		ball.scale = Vector3(1.0, 0.8, 0.9) * puff.w * size * 2.0
		cloud.add_child(ball)


## 벽에 붙인 창문. 앞쪽 벽(z가 양수)에서는 안쪽을 보게 돌린다.
func _window(at: Vector3) -> void:
	var inward := -signf(at.z)
	var frame := Toys.box(Vector3(2.7, 1.2, 0.08), Color("fffaf6"))
	frame.position = at
	add_child(frame)
	for i in 2:
		var pane := Toys.box(Vector3(1.2, 1.0, 0.04), Color("bfe6fb"), 0.2)
		pane.material_override = Toys.paint(Color("bfe6fb"), 0.2, 0.25)
		pane.position = at + Vector3((i - 0.5) * 1.3, 0, 0.05 * inward)
		add_child(pane)


## 앞쪽 벽에 붙인 가게 출입문.
func _door(at: Vector3, color: Color) -> void:
	var frame := Toys.box(Vector3(2.9, 2.75, 0.12), color)
	frame.position = at + Vector3(0, 1.37, 0)
	add_child(frame)
	for side: float in [-1.0, 1.0]:
		var pane := Toys.box(Vector3(1.22, 2.45, 0.06), Color("cdeeff"), 0.2)
		pane.material_override = Toys.paint(Color("cdeeff"), 0.2, 0.3)
		pane.position = at + Vector3(side * 0.67, 1.3, -0.06)
		add_child(pane)
		var handle := Toys.box(Vector3(0.07, 0.6, 0.07), Color("fffaf6"), 0.4)
		handle.position = at + Vector3(side * 0.16, 1.2, -0.13)
		add_child(handle)
	var mat := Toys.box(Vector3(2.6, 0.03, 1.2), color.lightened(0.3), 0.95)
	mat.position = at + Vector3(0, 0.015, -0.85)
	add_child(mat)


func _arcade() -> void:
	_banner("오락실", Vector3(0, 3.85, -7.3), Color("ff7fb5"))
	for i in 3:
		_pair("arcade", Vector3(16.4, 0, -2.7 + i * 1.25), -90.0)
	for i in 3:
		_prop("arcade", Vector3(11.6 + i * 1.25, 0, -6.5))
	_prop("dance_machine", Vector3(-6.4, 0, 6.3), 180.0, 0.55)
	_prop("vending", Vector3(6.0, 0, 6.9), 180.0, 0.6)
	_prop("vending", Vector3(7.3, 0, 6.9), 180.0, 0.6)
	_pair("gumball", Vector3(8.7, 0, 6.8), 180.0)
	_door(Vector3(-12.6, 0, 7.66), Color("ff9fd6"))
	var colors := [Color("ff9fd6"), Color("8fe8ff"), Color("ffe08a"), Color("c3a5ff")]
	for i in 7:
		_lamp(Vector3((i - 3) * 5.2, 3.2, -5.6), colors[i % 4], 1.1, 6.0)
		if i == 3:
			continue
		for z: float in [-7.3, 7.68]:
			var tube := Toys.box(Vector3(3.6, 0.09, 0.09), colors[i % 4])
			tube.material_override = Toys.paint(colors[i % 4], 0.5, 1.6)
			tube.position = Vector3((i - 3) * 5.2, 3.2, z)
			add_child(tube)


func _mall() -> void:
	_banner("쇼핑몰", Vector3(0, 4.3, -7.3), Color("9c82ea"))
	water = WATERS.fountain
	_prop("fountain", water.at, 0.0, 0.9)
	for i in 3:
		_pair("mannequin", Vector3(16.4, 0, -2.9 + i * 1.3), -80.0)
	_pair("planter", Vector3(7.6, 0, -6.85))
	_pair("planter", Vector3(9.4, 0, 6.8))
	_pair("bench", Vector3(7.0, 0, 6.8), 180.0)
	for i in 3:
		_prop("mannequin", Vector3(11.4 + i * 1.3, 0, -6.6))
	_door(Vector3(-12.6, 0, 7.66), Color("c9b7f5"))
	for i in 8:
		if absf(i - 3.5) > 1.0:
			_window(Vector3((i - 3.5) * 4.4, 3.9, -7.28))
		_window(Vector3((i - 3.5) * 4.4, 3.9, 7.68))


## 벽에 붙인 큰 수조. 안에서 물고기가 헤엄친다. turn은 수조가 바라보는 쪽(도)이다.
func _wall_tank(at: Vector3, wide: float, high: float, turn: float, count: int) -> void:
	var tank := Node3D.new()
	tank.position = at
	tank.rotation.y = deg_to_rad(turn)
	add_child(tank)
	var frame := Toys.box(Vector3(wide + 0.36, high + 0.36, 0.1), Color("fffaf6"), 0.5)
	tank.add_child(frame)
	var water := Toys.box(Vector3(wide, high, 0.06), Color("4fb3e6"), 0.15)
	water.material_override = Toys.paint(Color("4fb3e6"), 0.15, 0.55)
	water.position.z = 0.04
	tank.add_child(water)
	var sand := Toys.box(Vector3(wide - 0.02, high * 0.14, 0.08), Color("ffe3b0"), 0.9)
	sand.position = Vector3(0, high * -0.43, 0.06)
	tank.add_child(sand)
	for i in count:
		var fish := Toys.make("props/fish", randf_range(0.9, 1.7))
		fish.set_instance_shader_parameter("tint", FISH[i % FISH.size()])
		fish.set_instance_shader_parameter("glow", 0.12)
		fish.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tank.add_child(fish)
		var sway := randf_range(0.18, 0.4) * wide
		_floaters.append({"node": fish, "home": Vector3(randf_range(-1.0, 1.0) * (wide * 0.46 - sway), randf_range(-0.2, 0.36) * high, 0.17), "sway": sway,
			"rise": 0.05, "speed": randf_range(0.7, 1.3) / sway, "phase": randf() * TAU, "swims": true})
	for i in ceili(wide / 1.4):
		var weed := Toys.make("props/coral", randf_range(0.34, 0.5))
		weed.position = Vector3((i + 0.5) * 1.4 - wide / 2.0, high * -0.4, 0.1)
		weed.scale.z *= 0.2
		weed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tank.add_child(weed)


func _aquarium() -> void:
	_banner("수족관", Vector3(0, 4.2, -7.3), Color("3f8fd0"))
	for side: float in [-1.0, 1.0]:
		_wall_tank(Vector3(side * 9.2, 3.75, -7.28), 11.4, 1.5, 0.0, 9)
		_wall_tank(Vector3(side * 8.7, 3.75, 7.68), 12.4, 1.5, 180.0, 9)
	_wall_tank(Vector3(17.24, 2.5, 0.0), 9.0, 2.9, -90.0, 12)
	_wall_tank(Vector3(-17.24, 3.6, -1.2), 7.0, 1.8, 90.0, 8)
	_pair("fish_tank", Vector3(8.7, 0, -6.2), 30.0)
	_pair("coral", Vector3(16.2, 0, -2.6), -90.0)
	_prop("submarine", Vector3(12.3, 0, -6.3), -14.0, 1.15)
	_prop("clam", Vector3(-8.6, 0, 6.6), 160.0)
	_prop("clam", Vector3(15.6, 0, -6.4), -40.0)
	_prop("coral", Vector3(8.8, 0, 6.7), 180.0)
	_door(Vector3(-12.6, 0, 7.66), Color("5fb6e6"))
	for i in 8:
		var place := Vector3((i % 4 - 1.5) * 7.2 + (1.8 if i > 3 else -1.8), 3.9, -1.9 if i > 3 else 2.4)
		var lamp := Toys.make("props/jelly_lamp", 0.85)
		lamp.set_instance_shader_parameter("glow", 0.45)
		lamp.set_instance_shader_parameter("hue", [0.0, -0.35, 0.12, -0.2][i % 4])
		lamp.rotation.y = i * 1.3
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lamp)
		_floaters.append({"node": lamp, "home": place, "sway": 0.12, "rise": 0.14, "speed": 0.7, "phase": i * 1.7, "swims": false})
		if i % 2 == 0:
			_lamp(place + Vector3(0, -0.5, 0), Color("ffd9ef") if i % 4 else Color("d3ecff"), 0.9, 8.0)


func _park() -> void:
	var wheel := _prop("ferris_wheel", Vector3(-9.5, 0, -13.5), 0.0, 1.35)
	wheel.position.y = -0.2
	_spin(_prop("carousel", Vector3(9.5, 0, -12.8), 0.0, 1.5), Vector3.UP, 0.35)
	_pair("balloon_cart", Vector3(16.1, 0, -2.2), -60.0)
	water = WATERS.lake
	_prop("lake", water.at)
	for side: float in [-1.0, 1.0]:
		_kenney("racing/decoration-tents", Vector3(side * 19.5, 0, -12.5), 0.0, 1.0)
		_kenney("racing/decoration-tents", Vector3(side * 11.0, 0, 13.0), 180.0, 1.0)
		for i in 4:
			_kenney("city/grass-trees-tall" if i % 2 else "city/grass-trees", Vector3(side * 23.0, 0, -9.0 + i * 6.5), i * 90.0, 5.0)
	for i in 7:
		_kenney("city/grass-trees-tall" if i % 2 else "city/grass-trees", Vector3((i - 3) * 8.0, 0, -18.5), i * 90.0, 5.0)
		_kenney("city/grass-trees" if i % 2 else "city/grass-trees-tall", Vector3((i - 3) * 8.0, 0, 17.5), i * 90.0, 5.0)
	for i in 5:
		_cloud(Vector3(-26.0 + i * 13.0, 11.0 + (i % 2) * 2.0, -26.0), 4.0)
		_cloud(Vector3(-26.0 + i * 13.0, 13.0 - (i % 2) * 2.0, 27.0), 4.0)
	_pair("planter", Vector3(9.6, 0, 6.8))
	_prop("planter", Vector3(9.4, 0, -6.85))
	_prop("bench", Vector3(12.0, 0, -6.7))
	_prop("balloon_cart", Vector3(15.2, 0, -6.3), -20.0)
	for i in 12:
		_kenney("platformer/flag", Vector3((i - 5.5) * 3.0, 0.9, -7.65), 0.0, 0.9)
		_kenney("platformer/flag", Vector3((i - 5.5) * 3.0, 0.9, 7.85), 0.0, 0.9)


func _candy_land() -> void:
	for side: float in [-1.0, 1.0]:
		_prop("cookie_house", Vector3(side * 13.0, 0, -13.0), side * -16.0, 1.9)
		_prop("cupcake", Vector3(side * 6.4, 0, -13.5), 0.0, 2.6)
		_prop("ice_cream", Vector3(side * 21.5, 0, -7.0), side * -30.0, 2.0)
		_prop("donut", Vector3(side * 21.0, 0, 2.0), side * -70.0, 1.9)
		_prop("cupcake", Vector3(side * 21.5, 0, 9.0), 0.0, 2.2)
		_prop("ice_cream", Vector3(side * 12.0, 0, 13.0), 180.0, 1.9)
		_prop("macarons", Vector3(side * 5.0, 0, 13.0), 0.0, 2.4)
		for i in 3:
			_prop("lollipop_tree", Vector3(side * (3.2 + i * 6.8), 0, -10.6 - (i % 2) * 1.4), side * -10.0, 1.3 + (i % 2) * 0.4)
			_prop("lollipop_tree", Vector3(side * (8.4 + i * 5.0), 0, 10.4 + (i % 2) * 1.4), 180.0, 1.4 + (i % 2) * 0.4)
		for i in 4:
			_prop("candy_cane", Vector3(side * (2.0 + i * 5.0), 0, -8.4), 0.0, 1.15)
	_prop("donut", Vector3(0, 0, -15.0), 0.0, 3.4)
	_prop("donut", Vector3(0, 0, 14.0), 180.0, 2.6)
	_pair("macarons", Vector3(16.2, 0, -2.2))
	_pair("cupcake", Vector3(9.9, 0, 6.7), 0.0, 0.85)
	_prop("lollipop_tree", Vector3(11.0, 0, -6.7), 0.0, 0.95)
	_prop("donut", Vector3(13.0, 0, -6.7), -12.0, 0.95)
	_prop("candy_cane", Vector3(15.4, 0, -6.5), -30.0)
	for i in 5:
		_cloud(Vector3(-26.0 + i * 13.0, 11.0 + (i % 2) * 2.0, -26.0), 4.0, Color("ffd9ec") if i % 2 else Color("dcefff"))
		_cloud(Vector3(-26.0 + i * 13.0, 13.0 - (i % 2) * 2.0, 27.0), 4.0, Color("dcefff") if i % 2 else Color("ffd9ec"))


func _space() -> void:
	# 울타리 밖에 있지만 손이 닿는다.
	_tease(_prop("rocket", Vector3(13.6, 0, -9.9), -20.0, 1.5), "rocket")
	_spin(_prop("planet_ring", Vector3(-4.0, 6.5, -24.0), 0.0, 3.6), Vector3.UP, 0.05)
	_spin(_prop("planet_moon", Vector3(8.0, 8.5, -28.0), 0.0, 2.2), Vector3.UP, 0.08)
	_spin(_prop("planet_moon", Vector3(-19.0, 5.0, -20.0), 0.0, 1.2), Vector3.UP, 0.1)
	_spin(_prop("planet_ring", Vector3(-10.0, 9.0, 32.0), 0.0, 3.0), Vector3.UP, 0.05)
	_spin(_prop("planet_moon", Vector3(14.0, 7.0, 26.0), 0.0, 2.0), Vector3.UP, 0.08)
	for item: Array in [[Vector3(-16.2, 0, -2.2), 0.9], [Vector3(16.2, 0, -2.2), 0.9], [Vector3(-11.2, 0, 6.8), 0.7], [Vector3(11.4, 0, -6.6), 0.8],
		[Vector3(4.0, 0, -10.0), 1.8], [Vector3(-7.0, 0, -11.0), 2.0], [Vector3(-15.0, 0, -10.6), 1.6], [Vector3(-2.0, 0, 12.0), 2.2], [Vector3(12.0, 0, 13.0), 1.6],
		[Vector3(-13.0, 0, 11.5), 1.4], [Vector3(-22.0, 0, 2.0), 1.8], [Vector3(22.0, 0, 1.0), 2.0], [Vector3(20.0, 0, -11.0), 1.7]]:
		_prop("moon_rock", item[0], (item[0] as Vector3).x * 40.0, item[1])
	for x: float in [-12.0, 0.0, 12.0]:
		_lamp(Vector3(x, 3.6, 0.2), Color("d9c8ff"), 1.3, 12.0)
