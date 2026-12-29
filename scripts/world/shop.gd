class_name Shop
extends Node3D
## 가게 단계별 바닥, 벽, 장식, 하늘과 빛.

const BOUNDS := Rect2(-16.5, -7.2, 33.6, 14.6)

const THEMES: Array[Dictionary] = [
	{ # 골목
		"floor": [3, "ddd8ec", "d0c9e4", "bbb1d4", 1.1], "wall": [3, "f3b9a6", "eba994", "fbe3d6", 0.7], "wall_height": 2.6,
		"sky": ["8fb8f0", "ffd9d2", "f1cfd8"], "sun": ["ffe2c4", 0.85], "ambient": 0.52, "stars": 0.0,
	},
	{ # 문방구
		"floor": [2, "f2d3ab", "e8c08f", "cf9f6d", 1.0], "wall": [7, "c9efdf", "b2e4cf", "ffffff", 0.7], "wall_height": 4.2,
		"sky": ["bfe3f7", "fdf3e4", "f6e2cf"], "sun": ["fff0d8", 0.75], "ambient": 0.55, "stars": 0.0,
	},
	{ # 오락실
		"floor": [4, "b3a6e6", "ffd3ea", "c6f4ff", 1.3], "wall": [8, "c6baf3", "b9abec", "ffffff", 1.2], "wall_height": 4.4,
		"sky": ["9384dd", "d9bdf2", "b3a6e6"], "sun": ["ffe6f6", 0.62], "ambient": 0.52, "stars": 0.0,
	},
	{ # 쇼핑몰
		"floor": [1, "f4ebee", "ecd7e2", "d9c2d2", 1.6], "wall": [8, "fff1f4", "ffe3ea", "ffffff", 1.5], "wall_height": 5.0,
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

var level := 0
var _spinners: Array[Dictionary] = []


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
	plane.size = Vector2(90, 60)
	ground.mesh = plane
	ground.material_override = pattern(theme.floor, false)
	add_child(ground)
	var height: float = theme.wall_height
	var center := BOUNDS.get_center()
	var material := pattern(theme.wall, true)
	_wall(Vector3(BOUNDS.size.x + 1.0, height, 0.3), Vector3(center.x, height / 2, BOUNDS.position.y - 0.45), material)
	for side: float in [BOUNDS.position.x - 0.45, BOUNDS.end.x + 0.45]:
		_wall(Vector3(0.3, height, BOUNDS.size.y - 3.0), Vector3(side, height / 2, center.y - 1.8), material)


func _wall(size: Vector3, at: Vector3, material: Material) -> void:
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


func _build_bounds() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	for item: Array in [[Vector3.RIGHT, BOUNDS.position.x], [Vector3.LEFT, -BOUNDS.end.x], [Vector3.BACK, BOUNDS.position.y], [Vector3.FORWARD, -BOUNDS.end.y]]:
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
	return node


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


func _lamp(at: Vector3, color: Color, energy := 1.4, reach := 7.0) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	add_child(light)


func _alley() -> void:
	var names := ["city/building-small-a", "city/building-small-b", "city/building-small-c", "city/building-small-d", "city/building-garage"]
	for i in 9:
		_kenney(names[i % names.size()], Vector3(-20.0 + i * 5.0, 0, -11.6), 0.0, 5.0)
	for i in 4:
		_kenney("city/grass-trees-tall" if i % 2 else "city/grass-trees", Vector3(-20.5, 0, -7.0 + i * 5.0), i * 90.0, 4.5)
		_kenney("city/grass-trees" if i % 2 else "city/grass-trees-tall", Vector3(21.2, 0, -7.0 + i * 5.0), i * 90.0, 4.5)
	for x: float in [-16.0, -5.9, 16.6]:
		_prop("lamp_post", Vector3(x, 0, -7.0))
		_lamp(Vector3(x, 2.6, -6.2), Color("ffdf9e"), 1.2, 6.0)
	_prop("trash_cans", Vector3(-16.0, 0, -2.4), 70.0)
	_prop("crates", Vector3(16.2, 0, -1.4), -60.0)
	_prop("bench", Vector3(-6.5, 0, 6.6), 180.0)
	_prop("planter", Vector3(4.5, 0, 6.7))
	for i in 3:
		_cloud(Vector3(-16.0 + i * 15.0, 9.0 + (i % 2) * 1.5, -20.0), 3.2)


func _cloud(at: Vector3, size: float) -> void:
	_kenney("platformer/cloud", at, 0.0, size)


func _stationery() -> void:
	_banner("문방구", Vector3(6.3, 3.75, -7.3), Color("ff9f8a"))
	_prop("notebooks_shelf", Vector3(-16.1, 0, -2.3), 90.0)
	_prop("notebooks_shelf", Vector3(16.7, 0, -3.6), -90.0)
	_prop("notebooks_shelf", Vector3(16.7, 0, -1.4), -90.0)
	_prop("pencils", Vector3(-16.0, 0, 0.4), 30.0, 0.8)
	_prop("pencils", Vector3(16.3, 0, 0.9), -20.0, 0.8)
	_prop("gumball", Vector3(-6.0, 0, 6.8), 180.0)
	_prop("gumball", Vector3(-5.0, 0, 6.8), 180.0)
	_prop("planter", Vector3(4.5, 0, 6.8))
	for x: float in [-9.0, -2.0, 13.0]:
		_window(Vector3(x, 3.2, -7.28))


func _window(at: Vector3) -> void:
	var frame := Toys.box(Vector3(2.7, 1.2, 0.08), Color("fffaf6"))
	frame.position = at
	add_child(frame)
	for i in 2:
		var pane := Toys.box(Vector3(1.2, 1.0, 0.04), Color("bfe6fb"), 0.2)
		pane.position = at + Vector3((i - 0.5) * 1.3, 0, 0.05)
		add_child(pane)


func _arcade() -> void:
	_banner("오락실", Vector3(6.3, 3.85, -7.3), Color("ff7fb5"))
	for i in 4:
		_prop("arcade", Vector3(-16.1, 0, -3.4 + i * 1.25), 90.0)
	for i in 4:
		_prop("arcade", Vector3(16.7, 0, -4.4 + i * 1.25), -90.0)
	_prop("dance_machine", Vector3(-6.0, 0, 6.3), 180.0, 0.55)
	_prop("vending", Vector3(5.2, 0, 6.9), 180.0, 0.6)
	var colors := [Color("ff9fd6"), Color("8fe8ff"), Color("ffe08a"), Color("c3a5ff")]
	for i in 7:
		_lamp(Vector3(-15.0 + i * 5.2, 3.2, -5.6), colors[i % 4], 1.1, 6.0)
		var tube := Toys.box(Vector3(3.6, 0.09, 0.09), colors[i % 4])
		tube.material_override = Toys.paint(colors[i % 4], 0.5, 1.6)
		tube.position = Vector3(-15.0 + i * 5.2, 3.2, -7.3)
		add_child(tube)


func _mall() -> void:
	_banner("쇼핑몰", Vector3(6.3, 4.3, -7.3), Color("9c82ea"))
	_prop("fountain", Vector3(-1.0, 0, 3.0), 0.0, 0.9)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var round_shape := CylinderShape3D.new()
	round_shape.radius = 1.4
	round_shape.height = 2.0
	shape.shape = round_shape
	body.add_child(shape)
	body.position = Vector3(-1.0, 1.0, 3.0)
	add_child(body)
	for i in 3:
		_prop("mannequin", Vector3(-16.0, 0, -3.2 + i * 1.3), 80.0)
		_prop("mannequin", Vector3(16.6, 0, -3.8 + i * 1.3), -80.0)
	for x: float in [-7.5, 5.5]:
		_prop("planter", Vector3(x, 0, 6.8))
	_prop("bench", Vector3(-5.0, 0, 6.8), 180.0)
	_prop("bench", Vector3(3.0, 0, 6.8), 180.0)
	for i in 8:
		_window(Vector3(-15.0 + i * 4.4, 3.9, -7.28))


func _park() -> void:
	var wheel := _prop("ferris_wheel", Vector3(-9.0, 0, -13.5), 0.0, 1.35)
	wheel.position.y = -0.2
	var ride := _prop("carousel", Vector3(5.0, 0, -12.5), 0.0, 1.5)
	_spin(ride, Vector3.UP, 0.35)
	_prop("balloon_cart", Vector3(-15.9, 0, -2.4), 60.0)
	_prop("balloon_cart", Vector3(16.4, 0, -2.0), -60.0)
	for x: float in [-19.5, 17.5]:
		_kenney("racing/decoration-tents", Vector3(x, 0, -12.5), 0.0, 1.0)
	for i in 6:
		_kenney("city/grass-trees-tall" if i % 2 else "city/grass-trees", Vector3(-22.0 + i * 9.0, 0, -18.0), i * 90.0, 5.0)
	for i in 4:
		_cloud(Vector3(-20.0 + i * 13.0, 11.0 + (i % 2) * 2.0, -26.0), 4.0)
	for x: float in [-6.5, 4.5]:
		_prop("planter", Vector3(x, 0, 6.8))
	for i in 12:
		_kenney("platformer/flag", Vector3(-16.0 + i * 3.0, 0.9, -7.65), 0.0, 0.9)


func _space() -> void:
	_prop("rocket", Vector3(-16.5, 0, -9.8), 20.0, 1.5)
	var big := _prop("planet_ring", Vector3(4.0, 6.5, -24.0), 0.0, 3.6)
	_spin(big, Vector3.UP, 0.05)
	var small := _prop("planet_moon", Vector3(-9.0, 8.5, -28.0), 0.0, 2.2)
	_spin(small, Vector3.UP, 0.08)
	_spin(_prop("planet_moon", Vector3(18.0, 5.0, -20.0), 0.0, 1.2), Vector3.UP, 0.1)
	for item: Array in [[Vector3(-15.9, 0, -2.2), 0.9], [Vector3(16.3, 0, -2.4), 1.0], [Vector3(-6.4, 0, 6.8), 0.7], [Vector3(4.6, 0, 6.8), 0.7], [Vector3(10.0, 0, -10.0), 1.8], [Vector3(-7.0, 0, -11.0), 2.0]]:
		_prop("moon_rock", item[0], (item[0] as Vector3).x * 40.0, item[1])
	for x: float in [-12.0, 0.0, 12.0]:
		_lamp(Vector3(x, 3.6, 1.5), Color("d9c8ff"), 1.3, 11.0)
