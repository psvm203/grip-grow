class_name Toys
extends RefCounted
## 모델을 불러와 공용 재질을 입힌다. 같은 모델은 메시를 공유한다.

## 이 등급부터 뒤에서 빛이 난다.
const AURA_GRADE := 3

static var _meshes := {}
## 인형마다 옷을 맞출 자리. 모델 파일에 적힌 값이다(tools/blender/lib.py의 _write_fit).
static var _fits := {}
static var _soft: ShaderMaterial
static var _glass: StandardMaterial3D
static var _pastel := {}
static var _twinkle: QuadMesh
static var _aura: QuadMesh


static func soft() -> ShaderMaterial:
	if _soft == null:
		_soft = shader("soft")
	return _soft


## 인형을 따로 보여 주는 방(도감, 아이콘)의 빛. 정면이 밋밋하지 않게 앞 왼쪽 위에서 비추고, 뒤쪽 대각선에서 테두리를 밝힌다.
static func light_room(parent: Node) -> Environment:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0, 0, 0, 0)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("fbeef0")
	world.environment.ambient_light_energy = 0.47
	parent.add_child(world)
	for lamp: Array in [[Vector3(-42, -38, 0), 0.7, "fff4e6"], [Vector3(-26, 146, 0), 0.42, "ffeee6"]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = lamp[0]
		light.light_energy = lamp[1]
		light.light_color = Color(lamp[2] as String)
		light.light_specular = 0.6
		light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		light.directional_shadow_max_distance = 12.0
		light.shadow_enabled = true
		light.shadow_blur = 2.5
		light.shadow_bias = 0.03
		light.shadow_normal_bias = 1.5
		light.shadow_opacity = 0.7
		parent.add_child(light)
	return world.environment


## 인형을 따로 보여 주는 방을 화면 속의 작은 화면으로 만든다. 카메라는 at에서 tilt만큼 고개를 숙인다.
static func room(size: Vector2i, fov: float, at: Vector3, tilt: float) -> SubViewport:
	var view := SubViewport.new()
	view.size = size
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.handle_input_locally = false
	view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	light_room(view)
	var camera := Camera3D.new()
	camera.fov = fov
	camera.position = at
	camera.rotation.x = tilt
	view.add_child(camera)
	return view


static func glass() -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.albedo_color = Color(0.86, 0.95, 1.0, 0.08)
		_glass.roughness = 0.35
		_glass.metallic_specular = 0.12
		_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		_glass.shadow_to_opacity = false
	return _glass


## path는 assets/models 아래의 이름(예: "dolls/rabbit").
static func mesh(path: String) -> Mesh:
	if not _meshes.has(path):
		var scene: Node = (load("res://assets/models/%s.glb" % path) as PackedScene).instantiate()
		var found: Array[Node] = scene.find_children("*", "MeshInstance3D", true, false)
		_meshes[path] = (found[0] as MeshInstance3D).mesh
		_fits[path] = found[0].get_meta("extras", {})
		scene.free()
	return _meshes[path]


## 인형의 [eyes: 눈 사이의 절반, 높이, 앞, 좌우, 돌아본 각도, 갸웃한 각도], [neck: 높이, 가로와 앞뒤 반지름, 앞뒤, 좌우], [top: 정수리 높이, 앞뒤, 좌우]
static func fit(index: int) -> Dictionary:
	var path := "dolls/" + Data.shape(index)
	mesh(path)
	return _fits[path]


## 만든 것은 parent가 있으면 그 아래의 at에 붙인다. 아래의 doll, shape, box, label도 같다.
static func make(path: String, scale := 1.0, parent: Node = null, at := Vector3.ZERO) -> MeshInstance3D:
	var node := shape(mesh(path), soft(), null, at)
	node.scale = Vector3.ONE * scale
	if parent:
		parent.add_child(node)
	return node


## 여러 모형을 묶는 빈 마디.
static func group(parent: Node, at := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	_put(node, parent, at)
	return node


## 코드로 만든 모양.
static func shape(form: Mesh, material: Material, parent: Node = null, at := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = form
	node.material_override = material
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_put(node, parent, at)
	return node


static func cube(size: Vector3) -> BoxMesh:
	var form := BoxMesh.new()
	form.size = size
	return form


static func quad(size: Vector2) -> QuadMesh:
	var form := QuadMesh.new()
	form.size = size
	return form


static func ball(radius := 0.5) -> SphereMesh:
	var form := SphereMesh.new()
	form.radius = radius
	form.height = radius * 2.0
	return form


static func rod(radius: float, height: float, sides := 32) -> CylinderMesh:
	var form := CylinderMesh.new()
	form.top_radius = radius
	form.bottom_radius = radius
	form.height = height
	form.radial_segments = sides
	form.rings = 1
	return form


static func ring(inner: float, outer: float, rings: int, sides: int) -> TorusMesh:
	var form := TorusMesh.new()
	form.inner_radius = inner
	form.outer_radius = outer
	form.rings = rings
	form.ring_segments = sides
	return form


## shaders 아래의 셰이더를 입힌 재질.
static func shader(path: String, values := {}) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/%s.gdshader" % path)
	for key: String in values:
		material.set_shader_parameter(key, values[key])
	return material


## 보이지 않는 벽. boxes는 상자마다의 [크기, 자리]다.
static func wall(parent: Node, boxes: Array, layer := 1) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	for item: Array in boxes:
		var side := CollisionShape3D.new()
		var form := BoxShape3D.new()
		form.size = item[0]
		side.shape = form
		side.position = item[1]
		body.add_child(side)
	parent.add_child(body)
	return body


static func _put(node: Node3D, parent: Node, at: Vector3) -> void:
	node.position = at
	if parent:
		parent.add_child(node)


static func doll(index: int, size: float, parent: Node = null, at := Vector3.ZERO) -> MeshInstance3D:
	var node := make("dolls/" + Data.shape(index), size, parent, at)
	_polish(node, index)
	return node


static func set_doll(node: MeshInstance3D, index: int) -> void:
	node.mesh = mesh("dolls/" + Data.shape(index))
	_polish(node, index)


## 귀한 인형의 뒤에 등급 색 후광을 두른다. 반짝이 인형은 스스로 빛나므로 두르지 않는다.
static func _halo(node: MeshInstance3D, index: int) -> void:
	var grade: int = Data.DOLLS[index].grade
	var old := node.get_node_or_null("Aura") as MeshInstance3D
	if grade < AURA_GRADE or Data.is_shiny(index):
		if old:
			old.free()
		return
	if old == null:
		old = MeshInstance3D.new()
		old.name = "Aura"
		if _aura == null:
			_aura = quad(Vector2.ONE * 1.7)
			_aura.material = shader("aura")
		old.mesh = _aura
		old.position.y = 0.48
		old.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(old)
	old.set_instance_shader_parameter("color", Color(Data.GRADE_COLORS[grade], 0.62 + 0.1 * (grade - AURA_GRADE)))


## 옷을 입고 서 있는 인형처럼 후광이 어울리지 않는 곳에서 지운다.
static func no_halo(node: MeshInstance3D) -> void:
	if node.has_node("Aura"):
		node.get_node("Aura").free()


## 반짝이 인형은 금빛으로 칠하고 둘레에 별빛을 띄운다.
static func _polish(node: MeshInstance3D, index: int) -> void:
	var shiny := Data.is_shiny(index)
	_halo(node, index)
	if shiny == node.has_node("Twinkle"):
		return
	node.set_instance_shader_parameter("shiny", 1.0 if shiny else 0.0)
	if not shiny:
		node.get_node("Twinkle").free()
		return
	var lights := CPUParticles3D.new()
	lights.name = "Twinkle"
	lights.amount = 5
	lights.lifetime = 1.1
	lights.local_coords = true
	lights.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	lights.emission_sphere_radius = 0.52
	lights.position.y = 0.5
	lights.gravity = Vector3.ZERO
	lights.angle_max = 90.0
	lights.scale_amount_min = 0.6
	var swell := Curve.new()
	for point: Vector2 in [Vector2(0, 0), Vector2(0.4, 1), Vector2(1, 0)]:
		swell.add_point(point)
	lights.scale_amount_curve = swell
	lights.color = Color("fff3b8")
	if _twinkle == null:
		_twinkle = Effects.sprite_mesh(Effects.SPRITES.sparkle, 0.34).duplicate()
		# 별빛의 크기를 인형의 크기에 맞춘다. 다른 반짝이와 함께 쓰는 재질은 건드리지 않는다.
		_twinkle.material = _twinkle.material.duplicate()
		(_twinkle.material as StandardMaterial3D).billboard_keep_scale = true
	lights.mesh = _twinkle
	lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(lights)


## Kenney 모델에 파스텔 재질을 입힌다.
static func soften(root: Node) -> void:
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in node.mesh.get_surface_count():
			var original := node.mesh.surface_get_material(i) as BaseMaterial3D
			if original == null or original.albedo_texture == null:
				continue
			if not _pastel.has(original.albedo_texture):
				_pastel[original.albedo_texture] = shader("pastel", {"colormap": original.albedo_texture})
			node.set_surface_override_material(i, _pastel[original.albedo_texture])


## 색이 하나인 상자. 코드로 만드는 단순한 부품에 쓴다.
static func box(size: Vector3, color: Color, parent: Node = null, at := Vector3.ZERO, roughness := 0.8) -> MeshInstance3D:
	return shape(cube(size), paint(color, roughness), parent, at)


static func paint(color: Color, roughness := 0.8, emission := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic_specular = 0.3
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	return material


static func label(text: String, size: float, color := Color.WHITE, outline := Color(0, 0, 0, 0), parent: Node = null, at := Vector3.ZERO) -> Label3D:
	var node := Label3D.new()
	node.text = text
	node.font = load("res://assets/fonts/Jua-Regular.ttf")
	node.font_size = 96
	node.pixel_size = size / 96.0
	node.modulate = color
	node.outline_modulate = outline
	node.outline_size = 18 if outline.a > 0.0 else 0
	node.double_sided = false
	_put(node, parent, at)
	return node
