class_name Station
extends Node3D
## ATM, 동전 교환기, 판매대, 서랍장처럼 가까이 가면 동작하는 설비.

var kind := ""
var pad := Vector3.ZERO
var reach := 1.15
var active := false

var _pad_mesh: MeshInstance3D
var _pad_material: StandardMaterial3D
var _bubble: Label3D
var _bar_back: MeshInstance3D
var _bar: MeshInstance3D
var _progress := -1.0


static func create(kind_name: String, model: String, title: String, size: Vector3, pad_offset: Vector3, title_height: float) -> Station:
	var station := Station.new()
	station.kind = kind_name
	station.pad = pad_offset
	if model:
		station.add_child(Toys.make(model))
	station.add_collider(size)
	station._build_pad()
	station._build_bubble(title_height)
	if title:
		var label := Toys.label(title, 0.3, Color.WHITE, Color("6b5a78"))
		label.position = Vector3(0, title_height, 0.3)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		station.add_child(label)
	return station


func add_collider(size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y / 2
	body.add_child(shape)
	add_child(body)


func _build_pad() -> void:
	_pad_mesh = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.62
	ring.outer_radius = 0.72
	ring.rings = 40
	ring.ring_segments = 6
	_pad_mesh.mesh = ring
	_pad_mesh.scale = Vector3(1, 0.3, 1)
	_pad_material = Toys.paint(Color("fff6fb"), 0.6)
	_pad_mesh.material_override = _pad_material
	_pad_mesh.position = pad + Vector3(0, 0.02, 0)
	_pad_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pad_mesh)


func _build_bubble(height: float) -> void:
	_bubble = Toys.label("", 0.28, Color("fff3c4"), Color("6b5a78"))
	_bubble.position = Vector3(0, height + 0.42, 0.3)
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.no_depth_test = true
	add_child(_bubble)
	_bar_back = Toys.box(Vector3(1.0, 0.13, 0.03), Color("6b5a78"))
	_bar = Toys.box(Vector3(0.94, 0.08, 0.04), Color("ffd35c"))
	(_bar.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for node: MeshInstance3D in [_bar_back, _bar]:
		node.position = pad + Vector3(0, 1.95, 0)
		node.rotation.x = -0.75
		node.visible = false
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func pad_position() -> Vector3:
	return to_global(pad)


func is_near(point: Vector3) -> bool:
	var gap := pad_position() - point
	return Vector2(gap.x, gap.z).length() < reach


func set_active(value: bool) -> void:
	if active == value:
		return
	active = value
	_pad_material.albedo_color = Color("ffb3cf") if value else Color("fff6fb")


func say(text: String) -> void:
	_bubble.text = text


## 0~1 진행 막대. 음수면 숨긴다.
func progress(value: float) -> void:
	_progress = value
	_bar.visible = value >= 0.0
	_bar_back.visible = value >= 0.0
	if value >= 0.0:
		_bar.scale.x = maxf(0.01, value)
		_bar.position.x = pad.x - 0.47 * (1.0 - value)
