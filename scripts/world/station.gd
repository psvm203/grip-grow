class_name Station
extends Node3D
## ATM, 크레딧 교환기, 판매대, 서랍장처럼 가까이 가면 동작하는 설비.

var kind := ""
var pad := Vector3.ZERO
var reach := 1.15
var active := false
## 가까이 있는 동안 화면에 보여 줄 안내와 진행도(0~1, 음수면 숨김).
var note := ""
## 안내 앞에 붙일 아이콘. 비어 있으면 붙이지 않는다.
var icon := ""
var progress := -1.0
## 설비의 몸통. 연출에서 흔들거나 누를 때 쓴다.
var model: MeshInstance3D
var _title: Label3D

var _pad_mesh: MeshInstance3D
var _pad_material: StandardMaterial3D


static func create(kind_name: String, model_path: String, title: String, size: Vector3, pad_offset: Vector3, title_height: float) -> Station:
	var station := Station.new()
	station.kind = kind_name
	station.pad = pad_offset
	if model_path:
		station.model = Toys.make(model_path)
		station.add_child(station.model)
	station.add_collider(size)
	station._build_pad()
	if title:
		var label := Toys.label(title, 0.3, Color.WHITE, Color("6b5a78"))
		label.position = Vector3(0, title_height, 0.3)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		station.add_child(label)
		station._title = label
		station._lift_title()
	return station


## 업그레이드하면 몸통을 새 모습으로 바꾼다. 연출이 붙잡고 있는 노드는 그대로 둔다.
func set_model(path: String) -> void:
	model.mesh = Toys.mesh(path)
	_lift_title()


## 귀나 굴뚝처럼 위로 솟은 것이 이름을 가리지 않게 올린다.
func _lift_title() -> void:
	if model:
		_title.position.y = maxf(_title.position.y, model.mesh.get_aabb().end.y + 0.18)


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
