class_name FeverLights
extends Node3D
## 기계 앞 기둥에 달린 피버 타임 불빛. 인형을 뽑을 때마다 차오르고, 꼭대기의 별까지 닿으면 피버 타임이 시작된다.
## 모든 기계의 불빛이 재질 하나를 함께 쓴다.

const HEIGHT := 1.42
const SIDE := 1.09
const FRONT := 0.955

static var _material: ShaderMaterial
static var _shown := 0.0
static var _fever := 0.0
static var _flash := 0.0

var _stars: Array[MeshInstance3D] = []


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://shaders/gauge.gdshader")
		_material.set_shader_parameter("height", HEIGHT)
	return _material


## 화면을 그릴 때마다 한 번만 부른다(main).
static func update(delta: float) -> void:
	var goal := Game.glow()
	if goal > _shown + 0.001 and not Game.in_fever():
		_flash = maxf(_flash, 0.7)
	_shown = lerpf(_shown, goal, 1.0 - exp(-delta * 7.0))
	_fever = move_toward(_fever, float(Game.in_fever()), delta * 2.5)
	_flash = maxf(0.0, _flash - delta * 1.8)
	material().set_shader_parameter("fill", _shown)
	material().set_shader_parameter("fever", _fever)
	material().set_shader_parameter("flash", _flash)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var tube := CylinderMesh.new()
	tube.top_radius = 0.03
	tube.bottom_radius = 0.03
	tube.height = HEIGHT
	tube.radial_segments = 12
	tube.rings = 1
	for side: float in [-1.0, 1.0]:
		var light := MeshInstance3D.new()
		light.mesh = tube
		light.material_override = material()
		light.position = Vector3(side * SIDE, 1.68, FRONT)
		light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(light)
		var star := Toys.make("machines/star", 0.17)
		star.position = Vector3(side * SIDE, 2.4, FRONT + 0.05)
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(star)
		_stars.append(star)


func _process(_delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	var near := smoothstep(0.7, 1.0, _shown) * (1.0 - _fever)
	for i in _stars.size():
		var star := _stars[i]
		# 거의 다 차면 별이 두근거리고, 피버 타임에는 빙글빙글 돈다.
		star.rotation.y = lerpf(0.0, fmod(time * 4.0, TAU), _fever)
		star.scale = Vector3.ONE * 0.17 * (1.0 + 0.25 * _fever + 0.2 * near * absf(sin(time * 5.0)) + 0.4 * _flash)
		star.set_instance_shader_parameter("glow", 0.1 + 0.5 * near * absf(sin(time * 5.0)) + 0.6 * _fever + _flash * 0.6)
