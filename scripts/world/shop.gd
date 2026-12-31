class_name Shop
extends Node3D
## 가게 단계별 바닥, 벽, 장식, 하늘과 빛.

const BOUNDS := Rect2(-16.5, -7.2, 33.6, 14.6)
## 윷놀이와 농구가 들어오는 가게는 오른쪽으로 이만큼 더 넓다.
const WIDER := 12.4
const WIDE_LEVEL := 4

const FOUNTAIN := Vector3(-8.5, 0, 0.2)
## 분수대가 있는 가게.
const FOUNTAIN_LEVEL := 3

const THEMES: Array[Dictionary] = [
	{ # 골목
		"floor": [3, "ddd8ec", "d0c9e4", "bbb1d4", 1.1], "wall": [3, "f3b9a6", "eba994", "fbe3d6", 0.7], "wall_height": 2.6,
		"sky": ["8fb8f0", "ffd9d2", "f1cfd8"], "sun": ["ffe2c4", 0.85], "ambient": 0.52, "stars": 0.0,
	},
	{ # 문방구
		"floor": [2, "f2d3ab", "e8c08f", "cf9f6d", 1.0], "wall": [7, "c9efdf", "b2e4cf", "ffffff", 0.7], "wall_height": 4.2, "ceiling": "fff7ec",
		"sky": ["bfe3f7", "fdf3e4", "f6e2cf"], "sun": ["fff0d8", 0.75], "ambient": 0.55, "stars": 0.0,
	},
	{ # 오락실
		"floor": [4, "b3a6e6", "ffd3ea", "c6f4ff", 1.3], "wall": [8, "c6baf3", "b9abec", "ffffff", 1.2], "wall_height": 4.4, "ceiling": "cdbff2",
		"sky": ["9384dd", "d9bdf2", "b3a6e6"], "sun": ["ffe6f6", 0.62], "ambient": 0.52, "stars": 0.0,
	},
	{ # 쇼핑몰
		"floor": [1, "f4ebee", "ecd7e2", "d9c2d2", 1.6], "wall": [8, "fff1f4", "ffe3ea", "ffffff", 1.5], "wall_height": 5.0, "ceiling": "fffafc",
		"sky": ["cfe6ff", "fff4f8", "ffe9f0"], "sun": ["fff8f0", 0.7], "ambient": 0.55, "stars": 0.0,
	},
	{ # 놀이공원
		"floor": [5, "c3e2b6", "b3d8a6", "fff6cf", 1.4], "wall": [8, "ffb9cb", "fff7f2", "ffffff", 0.9], "wall_height": 1.1,
		"sky": ["83c4fa", "e9f6ff", "d4efc8"], "sun": ["fff6dc", 0.85], "ambient": 0.55, "stars": 0.0,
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
	"planter": ["plop", 1.1, "a9e3b0"], "lamp_post": ["ching", 0.8, "fff0b3"], "notebooks_shelf": ["bill", 0.8, "ffc9dc"],
	"pencils": ["tip", 0.9, "ffe28a"], "gumball": ["clink", 0.7, "ffb3cb"], "arcade": ["beep", 1.0, "b9a7f5"],
	"dance_machine": ["cheer", 1.2, "ff9fc6"], "vending": ["dispense", 0.8, "a9d8f5"], "fountain": ["hop", 0.7, "a9e0fa"],
	"mannequin": ["talk", 0.6, "f7d9c9"], "balloon_cart": ["spring", 0.7, "ffc2da"], "moon_rock": ["bounce", 0.7, "d3c7f5"],
	"rocket": ["beep", 0.8, "ffc2da"],
}
## 소품에 다시 동전이 숨기까지 걸리는 시간(초): [가장 짧게, 가장 길게]
const COIN_REST: Array[float] = [150.0, 320.0]

var level := 0
## 건드릴 수 있는 소품: {node, jelly, box(소품 기준), kind, rest(동전이 다시 숨기까지 남은 시간)}
var toys: Array[Dictionary] = []
var _spinners: Array[Dictionary] = []
## 가게 안에 놓인 소품: {node, area(바닥에서 차지하는 자리), nodes(함께 치울 것들)}
var _props: Array[Dictionary] = []


## 가게가 오른쪽으로 넓어진 만큼의 거리(m).
static func extra(shop_level: int) -> float:
	return WIDER if shop_level >= WIDE_LEVEL else 0.0


static func bounds(shop_level: int) -> Rect2:
	return BOUNDS.grow_side(SIDE_RIGHT, extra(shop_level))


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
		1: _stationery()
		2: _arcade()
		3: _mall()
		4: _park()
		5: _space()


func _process(delta: float) -> void:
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


## 소품을 톡 건드린다. 말랑하게 눌렸다 튀고, 숨어 있던 동전이 있으면 나온다. 동전이 나온 자리를 돌려준다(없으면 null).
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
	toy.rest = randf_range(COIN_REST[0], COIN_REST[1])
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
	var room := bounds(level)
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
			var lamp := Toys.box(Vector3(2.6, 0.08, 0.7), Color.WHITE)
			lamp.material_override = Toys.paint(Color("fffaf0"), 0.6, 0.75)
			lamp.position = Vector3(BOUNDS.position.x + 3.6 + x * 6.6, height - 0.04, center.y - 3.0 + z * 6.0)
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
	var room := bounds(level)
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
	if bounds(level).has_point(Vector2(at.x, at.z)):
		var box := node.transform * node.mesh.get_aabb()
		_props.append({"node": node, "area": Rect2(box.position.x, box.position.z, box.size.x, box.size.z), "nodes": [node, _block(node)]})
		if POKES.has(model):
			_tease(node, model)
	return node


## 건드릴 수 있는 소품으로 삼는다.
func _tease(node: MeshInstance3D, model: String) -> void:
	toys.append({"node": node, "jelly": Jelly.new(node), "box": node.mesh.get_aabb(), "kind": model, "rest": randf_range(0.0, COIN_REST[0])})


## 가게 안의 소품은 걸어서 통과하지 못하게 한다.
func _block(node: MeshInstance3D) -> StaticBody3D:
	var box := node.mesh.get_aabb()
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = box.size * node.scale
	shape.shape = form
	body.add_child(shape)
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


func _alley() -> void:
	var names := ["city/building-small-a", "city/building-small-b", "city/building-small-c", "city/building-small-d", "city/building-garage"]
	for i in 9:
		_kenney(names[i % names.size()], Vector3(-20.0 + i * 5.0, 0, -11.6), 0.0, 5.0)
		_kenney(names[(i + 2) % names.size()], Vector3(-20.0 + i * 5.0, 0, 12.2), 180.0, 5.0)
	for i in 4:
		_kenney("city/grass-trees-tall" if i % 2 else "city/grass-trees", Vector3(-20.5, 0, -7.0 + i * 5.0), i * 90.0, 4.5)
		_kenney("city/grass-trees" if i % 2 else "city/grass-trees-tall", Vector3(21.2, 0, -7.0 + i * 5.0), i * 90.0, 4.5)
	for x: float in [-16.2, -9.35, 16.6]:
		_lamp_post(Vector3(x, 0, -7.0))
	_prop("trash_cans", Vector3(-16.0, 0, -2.4), 70.0)
	_prop("crates", Vector3(16.2, 0, -1.4), -60.0)
	_prop("bench", Vector3(-8.6, 0, 6.8), 180.0)
	_prop("planter", Vector3(4.6, 0, 6.8))
	_prop("planter", Vector3(8.2, 0, 6.8))
	_lamp_post(Vector3(-10.6, 0, 7.0))
	_lamp_post(Vector3(6.4, 0, 7.0))
	for i in 3:
		_cloud(Vector3(-16.0 + i * 15.0, 9.0 + (i % 2) * 1.5, -20.0), 3.2)
		_cloud(Vector3(-12.0 + i * 14.0, 10.0 - (i % 2) * 1.5, 22.0), 3.2)


func _lamp_post(at: Vector3) -> void:
	_prop("lamp_post", at, 0.0 if at.z < 0.0 else 180.0)
	var light := _lamp(at + Vector3(0, 2.6, 0.8 if at.z < 0.0 else -0.8), Color("ffdf9e"), 1.2, 6.0)
	_props[-1].nodes.append(light)


func _cloud(at: Vector3, size: float) -> void:
	# 1인칭에서 올려다봐도 폭신해 보이도록 공 여러 개를 뭉쳐 만든다.
	var cloud := Node3D.new()
	cloud.position = at
	add_child(cloud)
	for puff: Vector4 in [Vector4(0, 0.1, 0, 0.62), Vector4(-0.62, -0.05, 0.05, 0.44), Vector4(0.64, -0.03, -0.05, 0.48), Vector4(0.25, 0.32, 0.1, 0.44), Vector4(-1.05, -0.12, 0, 0.28), Vector4(1.1, -0.1, 0, 0.3)]:
		var ball := MeshInstance3D.new()
		ball.mesh = SphereMesh.new()
		ball.material_override = Toys.paint(Color("fffafc"), 1.0, 0.3)
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ball.position = Vector3(puff.x, puff.y, puff.z) * size
		ball.scale = Vector3(1.0, 0.8, 0.9) * puff.w * size * 2.0
		cloud.add_child(ball)


func _stationery() -> void:
	_banner("문방구", Vector3(6.3, 3.75, -7.3), Color("ff9f8a"))
	_prop("notebooks_shelf", Vector3(-16.1, 0, -2.3), 90.0)
	_prop("notebooks_shelf", Vector3(16.7, 0, -3.6), -90.0)
	_prop("notebooks_shelf", Vector3(16.7, 0, -1.4), -90.0)
	_prop("pencils", Vector3(-16.0, 0, 0.4), 30.0, 0.8)
	_prop("pencils", Vector3(16.3, 0, 0.9), -20.0, 0.8)
	_prop("gumball", Vector3(-8.0, 0, 6.8), 180.0)
	_prop("gumball", Vector3(-7.0, 0, 6.8), 180.0)
	_prop("planter", Vector3(4.6, 0, 6.8))
	_prop("notebooks_shelf", Vector3(7.4, 0, 6.8), 180.0)
	_door(Vector3(-11.6, 0, 7.66), Color("ff9f8a"))
	for x: float in [-9.0, -2.0, 13.0]:
		_window(Vector3(x, 3.2, -7.28))
	for x: float in [-6.0, 0.0, 6.0]:
		_window(Vector3(x, 3.2, 7.68))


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
	_banner("오락실", Vector3(6.3, 3.85, -7.3), Color("ff7fb5"))
	for i in 4:
		_prop("arcade", Vector3(-16.1, 0, -3.4 + i * 1.25), 90.0)
	for i in 4:
		_prop("arcade", Vector3(16.7, 0, -4.4 + i * 1.25), -90.0)
	_prop("dance_machine", Vector3(2.2, 0, 6.3), 180.0, 0.55)
	_prop("vending", Vector3(5.2, 0, 6.9), 180.0, 0.6)
	_prop("vending", Vector3(6.5, 0, 6.9), 180.0, 0.6)
	_door(Vector3(-11.6, 0, 7.66), Color("ff9fd6"))
	var colors := [Color("ff9fd6"), Color("8fe8ff"), Color("ffe08a"), Color("c3a5ff")]
	for i in 7:
		_lamp(Vector3(-15.0 + i * 5.2, 3.2, -5.6), colors[i % 4], 1.1, 6.0)
		var tube := Toys.box(Vector3(3.6, 0.09, 0.09), colors[i % 4])
		tube.material_override = Toys.paint(colors[i % 4], 0.5, 1.6)
		tube.position = Vector3(-15.0 + i * 5.2, 3.2, -7.3)
		add_child(tube)
		var front := tube.duplicate() as Node3D
		front.position.z = 7.68
		add_child(front)


func _mall() -> void:
	_banner("쇼핑몰", Vector3(6.3, 4.3, -7.3), Color("9c82ea"))
	_prop("fountain", FOUNTAIN, 0.0, 0.9)
	for i in 3:
		_prop("mannequin", Vector3(-16.0, 0, -3.2 + i * 1.3), 80.0)
		_prop("mannequin", Vector3(16.6, 0, -3.8 + i * 1.3), -80.0)
	for x: float in [-7.0, 4.6]:
		_prop("planter", Vector3(x, 0, 6.8))
	_prop("bench", Vector3(-15.0, 0, 6.8), 180.0)
	_prop("bench", Vector3(6.6, 0, 6.8), 180.0)
	_door(Vector3(-12.2, 0, 7.66), Color("c9b7f5"))
	for i in 8:
		_window(Vector3(-15.0 + i * 4.4, 3.9, -7.28))
		_window(Vector3(-15.0 + i * 4.4, 3.9, 7.68))


func _park() -> void:
	var wheel := _prop("ferris_wheel", Vector3(-9.0, 0, -13.5), 0.0, 1.35)
	wheel.position.y = -0.2
	var ride := _prop("carousel", Vector3(5.0, 0, -12.5), 0.0, 1.5)
	_spin(ride, Vector3.UP, 0.35)
	_prop("balloon_cart", Vector3(-15.9, 0, -2.4), 60.0)
	_prop("balloon_cart", Vector3(28.8, 0, -2.0), -60.0)
	var second := _prop("carousel", Vector3(24.0, 0, -13.0), 0.0, 1.3)
	_spin(second, Vector3.UP, -0.3)
	for x: float in [-19.5, 17.5]:
		_kenney("racing/decoration-tents", Vector3(x, 0, -12.5), 0.0, 1.0)
		_kenney("racing/decoration-tents", Vector3(x * 0.6, 0, 13.0), 180.0, 1.0)
	_kenney("racing/decoration-tents", Vector3(25.0, 0, 13.0), 180.0, 1.0)
	for i in 8:
		_kenney("city/grass-trees-tall" if i % 2 else "city/grass-trees", Vector3(-22.0 + i * 9.0, 0, -18.0), i * 90.0, 5.0)
		_kenney("city/grass-trees" if i % 2 else "city/grass-trees-tall", Vector3(-22.0 + i * 9.0, 0, 17.5), i * 90.0, 5.0)
	for i in 4:
		_kenney("city/grass-trees-tall" if i % 2 else "city/grass-trees", Vector3(-23.0, 0, -9.0 + i * 6.5), i * 90.0, 5.0)
		_kenney("city/grass-trees" if i % 2 else "city/grass-trees-tall", Vector3(36.0, 0, -9.0 + i * 6.5), i * 90.0, 5.0)
	for i in 5:
		_cloud(Vector3(-20.0 + i * 13.0, 11.0 + (i % 2) * 2.0, -26.0), 4.0)
		_cloud(Vector3(-20.0 + i * 13.0, 13.0 - (i % 2) * 2.0, 27.0), 4.0)
	for x: float in [-7.4, 10.4, 16.4]:
		_prop("planter", Vector3(x, 0, 6.8))
	_prop("bench", Vector3(13.4, 0, 6.8), 180.0)
	_prop("balloon_cart", Vector3(19.6, 0, 6.5), 200.0)
	for i in 16:
		_kenney("platformer/flag", Vector3(-16.0 + i * 3.0, 0.9, -7.65), 0.0, 0.9)
		_kenney("platformer/flag", Vector3(-16.0 + i * 3.0, 0.9, 7.85), 0.0, 0.9)


func _space() -> void:
	# 울타리 밖에 있지만 손이 닿는다.
	_tease(_prop("rocket", Vector3(-16.5, 0, -9.8), 20.0, 1.5), "rocket")
	var big := _prop("planet_ring", Vector3(4.0, 6.5, -24.0), 0.0, 3.6)
	_spin(big, Vector3.UP, 0.05)
	var small := _prop("planet_moon", Vector3(-9.0, 8.5, -28.0), 0.0, 2.2)
	_spin(small, Vector3.UP, 0.08)
	_spin(_prop("planet_moon", Vector3(18.0, 5.0, -20.0), 0.0, 1.2), Vector3.UP, 0.1)
	_spin(_prop("planet_ring", Vector3(-10.0, 9.0, 32.0), 0.0, 3.0), Vector3.UP, 0.05)
	_spin(_prop("planet_moon", Vector3(14.0, 7.0, 26.0), 0.0, 2.0), Vector3.UP, 0.08)
	for item: Array in [[Vector3(-15.9, 0, -2.2), 0.9], [Vector3(28.7, 0, -2.4), 1.0], [Vector3(-7.4, 0, 6.8), 0.7], [Vector3(10.6, 0, 6.8), 0.7], [Vector3(18.4, 0, 6.6), 0.9], [Vector3(10.0, 0, -10.0), 1.8], [Vector3(-7.0, 0, -11.0), 2.0],
		[Vector3(-2.0, 0, 12.0), 2.2], [Vector3(12.0, 0, 14.0), 1.6], [Vector3(-13.0, 0, 11.5), 1.4], [Vector3(-22.0, 0, 2.0), 1.8], [Vector3(35.4, 0, 1.0), 2.0], [Vector3(24.0, 0, -11.0), 1.7], [Vector3(26.0, 0, 13.0), 2.0]]:
		_prop("moon_rock", item[0], (item[0] as Vector3).x * 40.0, item[1])
	for x: float in [-12.0, 0.0, 12.0, 24.0]:
		_lamp(Vector3(x, 3.6, 1.5), Color("d9c8ff"), 1.3, 11.0)
