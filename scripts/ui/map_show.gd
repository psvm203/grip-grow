class_name MapShow
extends Control
## 가게를 옮길 때 보여 주는 지도. 하늘에 뜬 섬을 따라 이삿짐 트럭이 다음 섬으로 달려가고, 도착하면 섬을 가린 구름이 걷힌다.
## 화면을 클릭하거나 아무 키나 누르면 건너뛴다.

signal arrived
signal finished

## 섬이 떠 있는 자리(가게의 순서대로).
const SPOTS: Array[Vector3] = [
	Vector3(-10.4, 0.0, 1.6), Vector3(-6.6, 0.5, -1.4), Vector3(-2.7, 0.1, 1.5), Vector3(1.1, 0.6, -1.5),
	Vector3(4.9, 0.2, 1.4), Vector3(8.7, 0.8, -1.3), Vector3(13.0, 3.6, 0.4),
]
## 트럭이 서는 곳. 섬의 앞마당이다.
const YARD := Vector3(0.1, 0.31, 1.12)
const WAIT := 1.1
const DRIVE := 2.7
const STAY := 2.0
const FADE := 0.45
const TRUCK := 0.85
## 섬에 닿기 전까지는 징검다리를 놓지 않는다.
const EDGE := 1.75
const STONE_GAP := 0.42
const PASSED := Color("ffd45c")
const AHEAD := Color("fffaf6")

var _time := 0.0
var _from := 0
var _to := 1
var _arrived := false
var _leaving := false
var _room: SubViewport
var _stage: Node3D
var _camera: Camera3D
var _islands: Array[MeshInstance3D] = []
var _names: Array[Label3D] = []
var _clouds: Array[Node3D] = []
var _truck: Node3D
var _rider: Avatar
var _stones: MultiMeshInstance3D
## 이번에 건너는 길의 징검다리: 번호 → 길에서의 위치(0~1)
var _steps := {}
var _banner: Label
var _focus := Vector3.ZERO
var _distance := 20.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			skip())
	var view := SubViewportContainer.new()
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.stretch = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	_room = SubViewport.new()
	_room.own_world_3d = true
	_room.msaa_3d = Viewport.MSAA_4X
	_room.handle_input_locally = false
	_room.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	view.add_child(_room)
	_banner = Ui.outlined(Ui.label("", 62, Color("ff8fb3"), HORIZONTAL_ALIGNMENT_CENTER), Color.WHITE, 22)
	_banner.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_banner.offset_bottom = -70
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_banner)


## from 가게에서 to 가게까지 가는 모습을 보여 준다.
func play(from: int, to: int) -> void:
	_from = from
	_to = to
	_time = 0.0
	_arrived = false
	_leaving = false
	_set_stage()
	_focus = Vector3(0.6, 0.6, 0)
	_distance = 25.0
	_banner.text = "새 가게로 이사 가요!"
	_banner.scale = Vector2.ONE
	modulate.a = 0.0
	visible = true
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	_update(0.0)


## 남은 것을 건너뛰고 닫는다.
func skip() -> void:
	if visible and not _leaving:
		_leave()


func _leave() -> void:
	_leaving = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	finished.emit()
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADE)
	tween.tween_callback(func() -> void:
		visible = false
		mouse_filter = Control.MOUSE_FILTER_STOP
		_stage.queue_free())


func playing() -> bool:
	return visible and not _leaving


func _process(delta: float) -> void:
	if visible:
		# 새 가게를 짓느라 멈칫해도 건너뛰지 않는다.
		_update(minf(delta, 0.05))


# ------------------------------------------------------------------ 무대
func _set_stage() -> void:
	if is_instance_valid(_stage):
		_stage.free()
	_stage = Node3D.new()
	_stage.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_room.add_child(_stage)
	_light()
	_camera = Camera3D.new()
	_camera.fov = 32.0
	_stage.add_child(_camera)
	_islands.clear()
	_names.clear()
	_clouds.clear()
	for i in SPOTS.size():
		var island := Toys.make("map/map_%d" % i)
		island.position = SPOTS[i]
		_stage.add_child(island)
		_islands.append(island)
		var known := i < _to
		var label := Toys.label(Data.SHOPS[i] if known else "?", 0.62, Color.WHITE, Color("6b5a78"))
		label.outline_size = 26
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.position = SPOTS[i] + Vector3(0, 2.75, 0)
		_stage.add_child(label)
		_names.append(label)
		var cloud := Node3D.new()
		cloud.position = SPOTS[i] + Vector3(0, 0.55, 0)
		cloud.visible = not known
		_stage.add_child(cloud)
		_clouds.append(cloud)
		if not known:
			_cover(cloud, i)
	for puff: Vector4 in [Vector4(-9, -3.2, -7, 2.6), Vector4(-2, -4.2, -9, 3.2), Vector4(6, -3.4, -8, 2.8), Vector4(13, -2.4, -9, 2.6), Vector4(-13, -3.6, 1, 2.0), Vector4(2.5, -4.4, 2, 1.8), Vector4(9, -4.0, 3, 2.0), Vector4(-5.5, -4.2, 3.5, 1.7)]:
		var drift := Node3D.new()
		drift.position = Vector3(puff.x, puff.y, puff.z)
		_stage.add_child(drift)
		for ball: Vector4 in [Vector4(0, 0.1, 0, 0.62), Vector4(-0.62, -0.05, 0.05, 0.44), Vector4(0.64, -0.03, -0.05, 0.48), Vector4(0.25, 0.32, 0.1, 0.44)]:
			_puff(drift, Vector3(ball.x, ball.y, ball.z) * puff.w, ball.w * puff.w)
	_lay_stones()
	_truck = Node3D.new()
	_stage.add_child(_truck)
	_truck.add_child(Toys.make("map/map_truck", TRUCK))
	_rider = Avatar.create(Net.profile.style)
	_rider.geared = false
	var seat := Node3D.new()
	seat.position = Vector3(0, 0.5, -0.16)
	seat.scale = Vector3.ONE * 0.44
	seat.add_child(_rider)
	_truck.add_child(seat)


func _light() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var paint := ShaderMaterial.new()
	paint.shader = load("res://shaders/sky.gdshader")
	paint.set_shader_parameter("top", Color("8fcdf5"))
	paint.set_shader_parameter("horizon", Color("ffe3ee"))
	paint.set_shader_parameter("bottom", Color("a9dcf7"))
	sky.sky_material = paint
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff0f6")
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	world.environment = env
	_stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -32, 0)
	sun.light_color = Color("fff1dc")
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.shadow_opacity = 0.6
	sun.directional_shadow_max_distance = 40.0
	_stage.add_child(sun)


## 아직 가 보지 않은 섬을 구름으로 가린다.
func _cover(cloud: Node3D, seed_number: int) -> void:
	# 가운데의 큰 덩어리가 높은 지붕을 덮는다.
	_puff(cloud, Vector3(0, 0.62, 0), 1.12)
	for i in 13:
		var turn := i * 2.4 + seed_number
		var out := 1.35 * sqrt((i + 0.5) / 13.0)
		_puff(cloud, Vector3(cos(turn) * out, 0.75 * (1.0 - out / 1.7) + 0.12 * sin(i * 1.7), sin(turn) * out), 0.72 + 0.1 * sin(i * 2.9))


func _puff(parent: Node3D, at: Vector3, radius: float) -> void:
	var ball := MeshInstance3D.new()
	ball.mesh = SphereMesh.new()
	ball.material_override = _cotton()
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ball.position = at
	ball.scale = Vector3(1.0, 0.86, 1.0) * radius * 2.0
	parent.add_child(ball)


static var _white: StandardMaterial3D


static func _cotton() -> StandardMaterial3D:
	if _white == null:
		_white = Toys.paint(Color("fffafc"), 1.0, 0.18)
	return _white


## 섬과 섬 사이의 길. step은 0~1이고, 가운데가 살짝 솟는다.
static func road(leg: int, step: float) -> Vector3:
	var a := SPOTS[leg] + YARD
	var b := SPOTS[leg + 1] + YARD
	var out := Vector3((b.x - a.x) * 0.42, 0.55, 0.9)
	return a.bezier_interpolate(a + out, b + Vector3(-out.x, out.y, out.z), b, step)


func _lay_stones() -> void:
	var places: Array[Vector3] = []
	_steps.clear()
	var colors: Array[Color] = []
	for leg in SPOTS.size() - 1:
		var before := road(leg, 0.0)
		var gone := STONE_GAP
		for i in range(1, 121):
			var step := i / 120.0
			var at := road(leg, step)
			gone += at.distance_to(before)
			before = at
			var near := minf(Vector2(at.x - SPOTS[leg].x, at.z - SPOTS[leg].z).length(), Vector2(at.x - SPOTS[leg + 1].x, at.z - SPOTS[leg + 1].z).length())
			if gone < STONE_GAP or near < EDGE:
				continue
			gone = 0.0
			if leg == _from:
				_steps[places.size()] = step
			places.append(at)
			colors.append(PASSED if leg < _from else AHEAD)
	var mesh := SphereMesh.new()
	mesh.radius = 0.15
	mesh.height = 0.12
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.7
	mesh.material = paint
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, places[i] - Vector3(0, 0.05, 0)))
		many.set_instance_color(i, colors[i])
	_stones = MultiMeshInstance3D.new()
	_stones.multimesh = many
	_stage.add_child(_stones)


# ------------------------------------------------------------------ 움직임
func _update(delta: float) -> void:
	if not is_instance_valid(_stage) or _stage.is_queued_for_deletion():
		return
	var before := _time
	_time += delta
	var step := smoothstep(0.0, 1.0, clampf((_time - WAIT) / DRIVE, 0.0, 1.0))
	var at := road(_from, step)
	var way := road(_from, minf(1.0, step + 0.01)) - road(_from, maxf(0.0, step - 0.01))
	var moving := step > 0.0 and step < 1.0
	# 징검다리를 건널 때마다 통통 튄다.
	var bounce := absf(sin(_time * 11.0)) * (0.05 if moving else 0.012)
	_truck.position = at + Vector3(0, bounce, 0)
	# 섬에 서 있을 때는 비스듬히 앞을 보고, 달릴 때는 길을 바라본다.
	var road_turn := atan2(way.x, way.z)
	var parked := 1.0 - smoothstep(0.0, 0.12, step) * (1.0 - smoothstep(0.88, 1.0, step))
	_truck.rotation = Vector3(-asin(clampf(way.normalized().y, -1.0, 1.0)) * (1.0 - parked), lerp_angle(road_turn, 0.7, parked), sin(_time * 11.0) * 0.03 * float(moving))
	_rider.animate(delta, PI, 0.0)
	if before < WAIT and _time >= WAIT:
		Sfx.play("truck")
	for i: int in _steps:
		if step >= _steps[i] and _stones.multimesh.get_instance_color(i) != PASSED:
			_stones.multimesh.set_instance_color(i, PASSED)
			Sfx.play("plop", -6.0, 0.9 + _steps[i] * 0.7)
	for i in _islands.size():
		var bob := sin(_time * 1.3 + i * 1.9) * 0.05
		if i != _from and i != _to:
			_islands[i].position.y = SPOTS[i].y + bob
			_clouds[i].position.y = SPOTS[i].y + 0.55 + bob
	if not _arrived and _time >= WAIT + DRIVE:
		_arrived = true
		_arrive()
	_look(delta, at, step)
	if _time >= WAIT + DRIVE + STAY and not _leaving:
		_leave()


func _look(delta: float, truck: Vector3, step: float) -> void:
	var focus := truck + Vector3(0.5, 0.75, -0.5)
	var distance := 11.5
	if _arrived:
		focus = SPOTS[_to] + Vector3(0, 0.85, 0)
		distance = 8.6
	elif step <= 0.0:
		distance = 13.0
	var weight := 1.0 - exp(-delta * (2.6 if _time < WAIT + 0.5 else 3.6))
	_focus = _focus.lerp(focus, weight)
	_distance = lerpf(_distance, distance, weight)
	_camera.position = _focus + Vector3(0, 0.46, 0.89) * _distance
	_camera.look_at(_focus)


func _arrive() -> void:
	arrived.emit()
	Sfx.play("fanfare_rare")
	Sfx.play("clap", -4.0)
	var cloud := _clouds[_to]
	for i in cloud.get_child_count():
		var ball := cloud.get_child(i) as Node3D
		var out := Vector3(ball.position.x, 0.25, ball.position.z).normalized() * randf_range(1.2, 2.2)
		var tween := ball.create_tween().set_parallel()
		tween.tween_property(ball, "position", ball.position + out, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(ball, "scale", Vector3.ONE * 0.001, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	var island := _islands[_to]
	island.create_tween().tween_property(island, "scale", Vector3.ONE, 0.8).from(Vector3.ONE * 0.72).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var label := _names[_to]
	label.text = Data.SHOPS[_to]
	label.modulate = Color("ffe48a")
	label.create_tween().tween_property(label, "scale", Vector3.ONE * 1.15, 0.5).from(Vector3.ONE * 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Effects.confetti(_stage, SPOTS[_to] + Vector3(0, 2.2, 0.6), 60)
	Effects.burst(_stage, SPOTS[_to] + Vector3(0, 0.9, 0.8), Color("ffe28a"), 26)
	_banner.text = "%s 도착!" % Data.SHOPS[_to]
	_banner.reset_size()
	_banner.pivot_offset = _banner.size / 2.0
	_banner.create_tween().tween_property(_banner, "scale", Vector2.ONE * 1.25, 0.45).from(Vector2.ONE * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
