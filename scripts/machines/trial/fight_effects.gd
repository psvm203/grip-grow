class_name FightEffects
extends Node3D
## 철권 기계의 이펙트: 타격 불꽃, 주먹과 발의 궤적, 번개, 불씨, 먼지, 분노의 불길. 판과 재질은 미리 만들어 두고 돌려쓴다.

enum { HIT, GUARD, ELECTRIC, DUST, SWIRL, RAGE }

const SPARKS := 10
const BOLT := Color("5aa2ff")
## 궤적이 남는 길이(프레임).
const TRAIL := 9

var _sparks: Array[MeshInstance3D] = []
var _next := 0
var _rage: Array[MeshInstance3D] = []
## 선수마다 지나온 자리와 궤적의 색.
var _paths: Array[PackedVector3Array] = [[], []]
var _colors: Array[Color] = [Color.WHITE, Color.WHITE]
## 선수마다 몸에 번개가 흐르는 남은 시간(초).
var _zapped: Array[float] = [0.0, 0.0]
## 날아가는 불씨와 반짝이는 가루. at 자리, way 빠르기, left 남은 시간, span 처음 시간(초), wide 굵기, color 색.
var _embers: Array[Dictionary] = []
var _lines := ImmediateMesh.new()
var _stage: Array[ShaderMaterial] = []
var _flash := 0.0
## 화면이 흔들리는 정도(0~1).
var shake := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var quad := QuadMesh.new()
	var paint := ShaderMaterial.new()
	paint.shader = load("res://shaders/fight_spark.gdshader")
	paint.render_priority = 2
	quad.material = paint
	for i in SPARKS:
		_sparks.append(_plate(quad))
	for i in 2:
		var flame := _plate(quad)
		flame.set_instance_shader_parameter("kind", float(RAGE))
		flame.set_instance_shader_parameter("seed", i * 3.1)
		flame.visible = true
		_rage.append(flame)
	var lines := _plate(_lines)
	lines.visible = true
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.vertex_color_use_as_albedo = true
	ink.vertex_color_is_srgb = true
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.no_depth_test = true
	ink.render_priority = 1
	lines.material_override = ink
	_set_stage()


func _plate(shape: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	add_child(node)
	return node


## 뒷벽의 풍경과 금 간 바닥.
func _set_stage() -> void:
	for part: Array in [[Vector2(1.98, 1.44), Vector3(0, Machine.FLOOR + 0.72, -0.86), 0.0], [Vector2(1.94, 0.88), Vector3(0, FightTrial.GROUND + 0.001, -0.05), 1.0]]:
		var quad := QuadMesh.new()
		quad.size = part[0]
		var paint := ShaderMaterial.new()
		paint.shader = load("res://shaders/fight_stage.gdshader")
		paint.set_shader_parameter("ground", part[2])
		quad.material = paint
		_stage.append(paint)
		var node := _plate(quad)
		node.visible = true
		node.position = part[1]
		node.rotation.x = -PI / 2.0 * part[2]


## at에서 불꽃이 터진다.
func spark(kind: int, at: Vector3, size: float, tint: Color, seconds := 0.3) -> void:
	var node := _sparks[_next]
	_next = (_next + 1) % SPARKS
	node.position = at
	node.scale = Vector3(size, size * (0.5 if kind == DUST else 1.0), 1.0)
	node.set_instance_shader_parameter("kind", float(kind))
	node.set_instance_shader_parameter("tint", tint)
	node.set_instance_shader_parameter("seed", randf() * 10.0)
	node.set_instance_shader_parameter("age", 0.0)
	node.set_meta("age", 0.0)
	node.set_meta("span", seconds)
	node.visible = true


## 무대가 color로 물들었다가 돌아온다.
func flash(amount: float, color: Color) -> void:
	_flash = maxf(_flash, amount)
	for paint in _stage:
		paint.set_shader_parameter("flash_color", color)


## 달군 쇠를 내려친 듯 불씨가 사방으로 튄다.
func scatter(at: Vector3, amount: int) -> void:
	for i in amount:
		var turn := randf() * TAU
		var way := Vector3(cos(turn), sin(turn), 0) * randf_range(0.5, 3.4)
		_ember(at + way * 0.03, way, randf_range(0.3, 0.8), randf_range(0.006, 0.015), Color("ffa63d").lerp(Color("ff5a2e"), randf()))


## 주먹이 지나간 자리에 흰 가루가 반짝이며 남는다.
func powder(at: Vector3) -> void:
	for i in 6:
		_ember(at + Vector3(randf_range(-0.07, 0.07), randf_range(-0.05, 0.05), 0.05), Vector3(randf_range(-0.1, 0.1), randf_range(-0.05, 0.12), 0), randf_range(0.2, 0.45), randf_range(0.004, 0.008), Color("fffaf0"))


func _ember(at: Vector3, way: Vector3, span: float, wide: float, color: Color) -> void:
	_embers.append({"at": at, "way": way, "left": span, "span": span, "wide": wide, "color": color})


## 몸에 번개가 흐른다.
func zap(index: int, seconds: float) -> void:
	_zapped[index] = maxf(_zapped[index], seconds)


## 주먹이나 발이 지나온 자리를 잇는다. 빈 색이면 궤적을 거둔다.
func trace(index: int, at: Vector3, color: Color) -> void:
	var path := _paths[index]
	if color.a > 0.0:
		_colors[index] = color
		path.append(at)
	elif not path.is_empty():
		path.remove_at(0)
	if path.size() > TRAIL:
		path.remove_at(0)
	_paths[index] = path


func rage(index: int, at: Vector3, on: bool) -> void:
	var flame := _rage[index]
	flame.position = at + Vector3(0, 0.06, -0.24)
	# 꺼진 동안에도 보이지 않을 만큼 작게 그려 둔다. 첫 불꽃이 터질 때 셰이더를 만드느라 멈칫하지 않는다.
	flame.scale = Vector3(0.95, 1.1, 1.0) if on else Vector3.ONE * 0.002
	flame.set_instance_shader_parameter("tint", Color(1.0, 0.2, 0.24, 0.85))


## bodies는 선수의 몸 가운데, fists는 번개를 두른 주먹의 자리(두르지 않았으면 INF)다.
func step(delta: float, bodies: Array[Vector3], fists: Array[Vector3]) -> void:
	shake *= exp(-delta * 9.0)
	_flash = move_toward(_flash, 0.0, delta * 5.0)
	for paint in _stage:
		paint.set_shader_parameter("flash", _flash)
	for node in _sparks:
		if node.visible:
			var age: float = node.get_meta("age") + delta / node.get_meta("span")
			node.set_meta("age", age)
			node.set_instance_shader_parameter("age", age)
			node.visible = age < 1.0
	_lines.clear_surfaces()
	_lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	# 아무것도 그리지 않아도 면이 비지 않게 한다.
	for i in 3:
		_lines.surface_add_vertex(Vector3.ZERO)
	for i in 2:
		_draw_trail(_paths[i], _colors[i])
		_zapped[i] -= delta
		if _zapped[i] > 0.0:
			for k in 4:
				var turn := randf() * TAU
				var from := bodies[i] + Vector3(cos(turn), sin(turn), 0) * 0.1 + Vector3(0, 0, 0.2)
				_draw_bolt(from, bodies[i] + Vector3(cos(turn + 0.8) * 0.3, sin(turn + 0.8) * 0.34, 0.2), 1.0)
		if fists[i].is_finite():
			for k in 5:
				var turn := randf() * TAU
				_draw_bolt(fists[i] + Vector3(0, 0, 0.06), fists[i] + Vector3(cos(turn), sin(turn), 0.06) * randf_range(0.12, 0.26), 1.2)
	_embers = _embers.filter(func(one: Dictionary) -> bool: return one.left > delta)
	for one in _embers:
		one.left -= delta
		one.way *= exp(-delta * 3.5)
		one.way.y -= delta * 0.9
		one.at += one.way * delta
		# 빠를수록 길게 늘어진다.
		var along: Vector3 = one.way.normalized() * maxf(one.wide, one.way.length() * 0.05)
		var side: Vector3 = one.way.cross(Vector3.BACK).normalized() * one.wide * 0.5
		var color := Color(one.color.lerp(Color.WHITE, 0.45 * one.left / one.span), minf(1.0, 2.0 * one.left / one.span))
		_band(one.at - along, one.at + along, side * 0.2, side, Color(color, 0.0), color)
	_lines.surface_end()


## 뒤로 갈수록 가늘고 옅어지는 띠. 가운데는 희다.
func _draw_trail(path: PackedVector3Array, color: Color) -> void:
	for pass_color: Array in [[Color(color, 0.75), 0.075], [Color(color.lerp(Color.WHITE, 0.8), 0.9), 0.032]]:
		for i in range(1, path.size()):
			var a := path[i - 1]
			var b := path[i]
			var way := Vector2(b.x - a.x, b.y - a.y)
			# 화면 쪽으로 움직일 때는 위아래로 넓은 띠를 그린다.
			var out := Vector3(-way.y, way.x, 0).normalized() if way.length() > 0.012 else Vector3.UP
			var from := float(i - 1) / TRAIL
			var to := float(i) / TRAIL
			_band(a, b, out * pass_color[1] * from, out * pass_color[1] * to, Color(pass_color[0], pass_color[0].a * from), Color(pass_color[0], pass_color[0].a * to))


func _draw_bolt(from: Vector3, to: Vector3, thick: float) -> void:
	var points := PackedVector3Array([from])
	var way := to - from
	var out := Vector3(-way.y, way.x, 0).normalized()
	for i in range(1, 6):
		points.append(from + way * (i / 5.0) + out * randf_range(-0.3, 0.3) * way.length() * (1.0 if i < 5 else 0.0))
	for pair: Array in [[Color(BOLT, 0.55), 0.016], [Color("eef7ff"), 0.005]]:
		for i in range(1, points.size()):
			var side: Vector3 = (points[i] - points[i - 1]).cross(Vector3.BACK).normalized() * pair[1] * thick
			_band(points[i - 1], points[i], side * (1.0 - (i - 1) / 6.0), side * (1.0 - i / 6.0), pair[0], pair[0])


func _band(a: Vector3, b: Vector3, wide_a: Vector3, wide_b: Vector3, color_a: Color, color_b: Color) -> void:
	for corner: Array in [[a - wide_a, color_a], [a + wide_a, color_a], [b + wide_b, color_b], [a - wide_a, color_a], [b + wide_b, color_b], [b - wide_b, color_b]]:
		_lines.surface_set_color(corner[1])
		_lines.surface_add_vertex(corner[0])
