class_name Effects
extends RefCounted
## 반짝이, 떠오르는 글자 같은 짧은 연출.


const SPRITES := {"sparkle": "res://assets/kenney/sprites/sparkle.png", "heart": "res://assets/effects/heart.png"}


static func sprite_mesh(path: String, size: float) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(path)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	quad.material = material
	return quad


static func burst(parent: Node3D, at: Vector3, color: Color, amount := 18, sprite := "sparkle", power := 2.6, size := 0.2) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var particles := GPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = 0.9
	particles.one_shot = true
	particles.explosiveness = 0.95
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3.UP
	process.spread = 70.0
	process.initial_velocity_min = power * 0.5
	process.initial_velocity_max = power
	process.gravity = Vector3(0, -5.0, 0)
	process.angle_min = -180.0
	process.angle_max = 180.0
	process.scale_min = 0.5
	process.scale_max = 1.2
	var fade := CurveTexture.new()
	fade.curve = Curve.new()
	fade.curve.add_point(Vector2(0, 1))
	fade.curve.add_point(Vector2(0.6, 0.9))
	fade.curve.add_point(Vector2(1, 0))
	process.scale_curve = fade
	process.color = color
	particles.process_material = process
	particles.draw_pass_1 = sprite_mesh(SPRITES[sprite], size)
	parent.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	particles.finished.connect(particles.queue_free)


## 알록달록한 종이 가루. 피버 타임이나 풍선처럼 크게 축하할 때 쓴다. size는 퍼지는 정도다.
static func confetti(parent: Node3D, at: Vector3, amount := 40, size := 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var paper := QuadMesh.new()
	paper.size = Vector2(0.075, 0.05) * size
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	# 눈앞까지 날아온 종이가 화면을 가리지 않게 한다.
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	material.distance_fade_min_distance = 0.45
	material.distance_fade_max_distance = 0.8
	paper.material = material
	var particles := CPUParticles3D.new()
	particles.mesh = paper
	particles.amount = amount
	particles.lifetime = 1.8
	particles.one_shot = true
	particles.explosiveness = 0.96
	particles.direction = Vector3.UP
	particles.spread = 80.0
	particles.initial_velocity_min = 1.4 * size
	particles.initial_velocity_max = 4.2 * size
	particles.gravity = Vector3(0, -3.2, 0) * size
	particles.damping_min = 0.8
	particles.damping_max = 1.6
	particles.angular_velocity_min = -420.0
	particles.angular_velocity_max = 420.0
	particles.angle_max = 360.0
	particles.particle_flag_rotate_y = true
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
	colors.colors = PackedColorArray([Color("ff9fbd"), Color("ffd45c"), Color("8ed9b5"), Color("9ccbf7"), Color("c9b7f5")])
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	particles.color_initial_ramp = colors
	var fade := Curve.new()
	for point: Vector2 in [Vector2(0, 1), Vector2(0.75, 1), Vector2(1, 0)]:
		fade.add_point(point)
	particles.scale_amount_curve = fade
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	particles.finished.connect(particles.queue_free)


## 다른 물건에 가려지지 않고 늘 화면을 바라보는 글자.
static func big_text(parent: Node3D, at: Vector3, size: float, color: Color, text := "") -> Label3D:
	var label := Toys.label(text, size, color, Color("5c4a68"))
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 5
	label.outline_render_priority = 4
	parent.add_child(label)
	label.global_position = at
	return label


static func float_text(parent: Node3D, at: Vector3, text: String, color: Color, size := 0.34) -> Label3D:
	var label := big_text(parent, at, size, color, text)
	label.scale = Vector3.ONE * 0.4
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "global_position", at + Vector3(0, 0.45, 0), 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "transparency", 1.0, 0.25)
	tween.tween_callback(label.queue_free)
	return label


## 글자 왼쪽에 아이콘을 붙인다. 글자가 바뀌면 다시 불러 자리를 맞춘다.
static func set_icon(label: Label3D, picture: String) -> void:
	var sprite := label.get_node_or_null("Icon") as Sprite3D
	if sprite == null:
		sprite = Sprite3D.new()
		sprite.name = "Icon"
		sprite.texture = Ui.texture(picture)
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.no_depth_test = true
		sprite.render_priority = 5
		sprite.pixel_size = label.pixel_size * label.font_size * 1.15 / sprite.texture.get_width()
		label.add_child(sprite)
	# 글자와 아이콘을 합친 폭의 가운데가 원래 자리에 오게 한다. 둘 다 화면을 향하므로 픽셀 단위로 민다.
	var wide := label.font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x
	var own := sprite.texture.get_width() * sprite.pixel_size / label.pixel_size
	label.offset.x = own * 0.55
	sprite.offset.x = -(wide / 2.0) * label.pixel_size / sprite.pixel_size


## 물건을 움직이는 목적지까지 날려 보낸다. goal은 도착할 Transform3D를 돌려준다. 다 날아가면 done을 부른다.
static func fly(node: Node3D, goal: Callable, time: float, arc: float, done: Callable, spin := 0.0) -> void:
	var from := node.global_transform
	var tween := node.create_tween()
	tween.tween_method(func(t: float) -> void:
		var now := from.interpolate_with(goal.call(), t)
		now.origin.y += sin(t * PI) * arc
		now.basis *= Basis(Vector3.UP, spin * t)
		node.global_transform = now, 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(done)


## 인형이 포물선을 그리며 날아간다.
static func fly_doll(parent: Node3D, doll: int, from: Vector3, to: Vector3, time := 0.4, size := 0.3) -> void:
	var toy := Toys.doll(doll, size)
	parent.add_child(toy)
	toy.global_position = from
	var tween := toy.create_tween()
	tween.tween_method(func(t: float) -> void:
		toy.global_position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 0.3, 0)
		toy.rotation.y = t * TAU, 0.0, 1.0, time)
	tween.tween_callback(toy.queue_free)
