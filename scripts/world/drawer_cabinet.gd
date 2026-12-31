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


## 옷을 인형의 눈, 목, 정수리 자리에 맞춘다.
static func _fit_wear(wear: Node3D, id: String, fit: Dictionary) -> void:
	var eyes: Array = fit.eyes
	var neck: Array = fit.neck
	var top: Array = fit.top
	var wide: float = neck[1]
	var deep: float = neck[2]
	match id:
		"wear_glasses":
			wear.scale = Vector3.ONE * clampf(eyes[0] / 0.14, 0.8, 1.5)
			# 눈이 아주 멀리 떨어진 인형은 둥근 얼굴에 안경이 파묻히지 않게 앞으로 뺀다.
			var ahead := 0.015 + maxf(0.0, eyes[0] - 0.21) * 1.6
			wear.position = Vector3(eyes[3], eyes[1], eyes[2]) + Vector3(sin(eyes[4]), 0, cos(eyes[4])) * ahead
			wear.rotation = Vector3(0, eyes[4], eyes[5])
		"wear_scarf":
			wear.scale = Vector3((wide + 0.03) / 0.3, minf(1.0, neck[0] / 0.28), (deep + 0.03) / 0.285)
			wear.position = Vector3(neck[4], neck[0], neck[3])
		"wear_cape":
			# 바닥에 끌리지 않을 만큼만 길게 한다.
			var long := clampf(neck[0] / 0.6, 0.2, 1.1)
			wear.scale = Vector3((wide + 0.02) / 0.25, long, (deep + 0.02) / 0.25)
			wear.position = Vector3(neck[4], neck[0] - 0.17 * long, neck[3])
		"wear_tutu":
			wear.scale = Vector3(0.41 + wide * 2.15, 1.0, 0.41 + deep * 2.25)
			wear.position = Vector3(neck[4], maxf(0.12, neck[0] - 0.1), neck[3])
		"wear_ribbon":
			wear.scale = Vector3.ONE * 0.9
			wear.position = Vector3(top[2], top[0] + 0.03, top[1] + 0.05)
		_:
			wear.scale = Vector3.ONE * 0.95
			wear.position = Vector3(top[2], top[0] - 0.02, top[1])


static func dressed_doll(data: Dictionary, size: float, at: Vector3) -> Node3D:
	var toy := Toys.doll(data.doll, size)
	Toys.no_halo(toy)
	toy.position = at
	if data.wear > 0:
		var info: Dictionary = Data.WEARS[data.wear]
		var wear := Toys.make("decor/" + info.id)
		_fit_wear(wear, info.id, Toys.fit(data.doll))
		wear.set_instance_shader_parameter("tint", Data.PALETTE[data.wear_color])
		toy.add_child(wear)
	return toy
