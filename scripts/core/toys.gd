class_name Toys
extends RefCounted
## 모델을 불러와 공용 재질을 입힌다. 같은 모델은 메시를 공유한다.

static var _meshes := {}
static var _soft: ShaderMaterial
static var _glass: StandardMaterial3D
static var _pastel := {}


static func soft() -> ShaderMaterial:
	if _soft == null:
		_soft = ShaderMaterial.new()
		_soft.shader = load("res://shaders/soft.gdshader")
	return _soft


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
		scene.free()
	return _meshes[path]


static func make(path: String, scale := 1.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh(path)
	node.material_override = soft()
	node.scale = Vector3.ONE * scale
	return node


static func doll(index: int, size: float) -> MeshInstance3D:
	return make("dolls/" + Data.DOLLS[index].id, size)


static func set_doll(node: MeshInstance3D, index: int) -> void:
	node.mesh = mesh("dolls/" + Data.DOLLS[index].id)


## Kenney 모델에 파스텔 재질을 입힌다.
static func soften(root: Node) -> void:
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in node.mesh.get_surface_count():
			var original := node.mesh.surface_get_material(i) as BaseMaterial3D
			if original == null or original.albedo_texture == null:
				continue
			if not _pastel.has(original.albedo_texture):
				var material := ShaderMaterial.new()
				material.shader = load("res://shaders/pastel.gdshader")
				material.set_shader_parameter("colormap", original.albedo_texture)
				_pastel[original.albedo_texture] = material
			node.set_surface_override_material(i, _pastel[original.albedo_texture])


## 색이 하나인 상자. 코드로 만드는 단순한 부품에 쓴다.
static func box(size: Vector3, color: Color, roughness := 0.8) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	node.mesh = shape
	node.material_override = paint(color, roughness)
	return node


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


static func label(text: String, size: float, color := Color.WHITE, outline := Color(0, 0, 0, 0)) -> Label3D:
	var node := Label3D.new()
	node.text = text
	node.font = load("res://assets/fonts/Jua-Regular.ttf")
	node.font_size = 96
	node.pixel_size = size / 96.0
	node.modulate = color
	node.outline_modulate = outline
	node.outline_size = 18 if outline.a > 0.0 else 0
	node.double_sided = false
	return node
