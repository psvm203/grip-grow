class_name Credit
extends RefCounted
## 크레딧 동전. 앞면에는 인물, 뒷면에는 크레딧 수가 있다. 눕힌 상태가 기준이고 앞면이 위를 본다.

const RADIUS := 0.07
const HEIGHT := 0.02

static var _mesh: CylinderMesh
static var _materials := {}


## value는 동전 1개의 크레딧(Data.COIN_VALUE).
static func create(value: int) -> MeshInstance3D:
	if _mesh == null:
		_mesh = CylinderMesh.new()
		_mesh.top_radius = RADIUS
		_mesh.bottom_radius = RADIUS
		_mesh.height = HEIGHT
		_mesh.radial_segments = 32
		_mesh.rings = 1
	var coin := MeshInstance3D.new()
	coin.mesh = _mesh
	coin.material_override = face(value)
	return coin


## 동전의 그림.
static func face(value: int) -> StandardMaterial3D:
	if not _materials.has(value):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load("res://assets/credits/credit_%d.png" % value)
		material.roughness = 0.55
		material.metallic_specular = 0.3
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_materials[value] = material
	return _materials[value]
