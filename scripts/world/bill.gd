class_name Bill
extends MeshInstance3D
## 휘어지는 지폐 한 장. 물려 있는 자리가 원점이고, 그림의 위쪽이 -Z를 향한다.

const SIZE := Vector2(0.46, 0.24)

static var _plane: PlaneMesh
static var _materials := {}

var _pin := 0.0
var _bend := 0.0


static func create(note: int) -> Bill:
	var bill := Bill.new()
	bill.setup(note)
	return bill


func setup(note: int) -> void:
	if _plane == null:
		_plane = PlaneMesh.new()
		_plane.size = SIZE
		_plane.subdivide_depth = 12
	if not _materials.has(note):
		var material := ShaderMaterial.new()
		material.shader = load("res://shaders/bill.gdshader")
		material.set_shader_parameter("art", load("res://assets/bills/bill_%d.png" % note))
		material.set_shader_parameter("size", SIZE)
		_materials[note] = material
	mesh = _plane
	material_override = _materials[note]
	extra_cull_margin = 0.2


## out: 물린 자리에서 앞으로 나온 길이. bend: 1m마다 휘는 각도(라디안).
func pose(out: float, bend: float, wave := 0.0) -> void:
	_pin = SIZE.y / 2.0 - out
	_bend = bend
	set_instance_shader_parameter("pin", _pin)
	set_instance_shader_parameter("bend", bend)
	set_instance_shader_parameter("wave", wave)


## 지금 모양에서 새 모양으로 부드럽게 바꾼다.
func morph(out: float, bend: float, time: float) -> void:
	var from := Vector2(SIZE.y / 2.0 - _pin, _bend)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void: pose(lerpf(from.x, out, t), lerpf(from.y, bend, t), 0.22 * sin(t * PI)), 0.0, 1.0, time)
