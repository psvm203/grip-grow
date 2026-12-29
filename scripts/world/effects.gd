class_name Effects
extends RefCounted
## 반짝이, 떠오르는 글자 같은 짧은 연출.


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


static func burst(parent: Node3D, at: Vector3, color: Color, amount := 18, sprite := "sparkle", power := 2.6) -> void:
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
	particles.draw_pass_1 = sprite_mesh("res://assets/kenney/sprites/%s.png" % sprite, 0.2)
	parent.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	particles.finished.connect(particles.queue_free)


static func float_text(parent: Node3D, at: Vector3, text: String, color: Color, size := 0.34) -> void:
	var label := Toys.label(text, size, color, Color("5c4a68"))
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 5
	label.outline_render_priority = 4
	parent.add_child(label)
	label.global_position = at
	label.scale = Vector3.ONE * 0.4
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "global_position", at + Vector3(0, 0.45, 0), 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "transparency", 1.0, 0.25)
	tween.tween_callback(label.queue_free)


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
