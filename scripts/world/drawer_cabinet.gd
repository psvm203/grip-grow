class_name DrawerCabinet
extends Node3D
## 서랍장에 놓인 인형과 꾸미기를 보여 준다. 4열 3행.

const COLUMNS := 4
const CELL := 0.62

var trophies: TrophyShelf
var _cells: Array[Node3D] = []
var _select: Node3D


func _ready() -> void:
	var chest := Toys.make("machines/drawer")
	add_child(chest)
	trophies = TrophyShelf.new()
	# 아래에서 올려다보아도 받침대까지 보이게 앞쪽 끝에 놓는다.
	var top := chest.mesh.get_aabb().end
	trophies.position = Vector3(0, top.y, top.z - 0.16)
	add_child(trophies)
	for i in Game.DRAWER_CELLS:
		var cell := Node3D.new()
		cell.position = cell_position(i)
		add_child(cell)
		_cells.append(cell)
		refresh(i)
	_select = Node3D.new()
	for side: float in [-1.0, 1.0]:
		for upright: bool in [true, false]:
			var bar := Toys.box(Vector3(0.05, 0.75, 0.05) if upright else Vector3(0.75, 0.05, 0.05), Color("ff7fa8"))
			bar.material_override = Toys.paint(Color("ff7fa8"), 0.4, 0.5)
			bar.position = Vector3(side * 0.35, 0, 0) if upright else Vector3(0, side * 0.35, 0)
			_select.add_child(bar)
	_select.visible = false
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 1.5, 1.6)
	lamp.light_color = Color("fff3ea")
	lamp.light_energy = 0.6
	lamp.omni_range = 3.2
	add_child(lamp)
	add_child(_select)
	Game.drawer_changed.connect(refresh)


static func cell_position(index: int) -> Vector3:
	return Vector3((index % COLUMNS - 1.5) * 0.71, 0.26 + (2 - index / COLUMNS) * 0.73, 0.0)


func select(index: int) -> void:
	_select.visible = index >= 0
	if index >= 0:
		_select.position = cell_position(index) + Vector3(0, 0.33, 0.34)


func refresh(index: int) -> void:
	var cell := _cells[index]
	for child in cell.get_children():
		child.queue_free()
	var data: Dictionary = Game.drawer[index]
	var wall := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(CELL + 0.02, CELL + 0.04)
	wall.mesh = quad
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/wallpaper.gdshader")
	wall.material_override = material
	wall.set_instance_shader_parameter("pattern", data.paper)
	wall.set_instance_shader_parameter("paper", Data.PALETTE[data.paper_color])
	wall.position = Vector3(0, 0.33, -0.23)
	cell.add_child(wall)
	if data.doll >= 0:
		cell.add_child(dressed_doll(data, 0.46, Vector3(-0.06 if data.prop > 0 else 0.0, 0.0, 0.0)))
	if data.prop > 0:
		var prop := Toys.make("decor/" + Data.PROPS[data.prop].id, 0.55)
		prop.position = Vector3(0.21, 0.0, 0.12)
		cell.add_child(prop)


static func dressed_doll(data: Dictionary, size: float, at: Vector3) -> Node3D:
	var toy := Toys.doll(data.doll, size)
	Toys.no_halo(toy)
	toy.position = at
	if data.wear > 0:
		var info: Dictionary = Data.WEARS[data.wear]
		var wear := Toys.make("decor/" + info.id, info.scale)
		# 인형마다 키가 달라 실제 높이에 맞춰 옮긴다.
		var box := toy.mesh.get_aabb()
		wear.position = Vector3(box.get_center().x, info.at.y * box.size.y, info.at.z * box.size.z)
		if info.id == "wear_glasses":
			wear.position.z = box.end.z * 0.92
		wear.set_instance_shader_parameter("tint", Data.PALETTE[data.wear_color])
		toy.add_child(wear)
	return toy
