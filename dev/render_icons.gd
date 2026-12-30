extends Node
## 모델을 그려 assets/icons에 그림으로 저장한다. 화면이 필요하므로 --headless 없이 실행한다.
##   godot --path . res://dev/render_icons.tscn [-- ui_star up_coin]   이름을 주면 그것만 그린다.

const SIZE := 192


func _ready() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(SIZE, SIZE)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_8X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0, 0, 0, 0)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("fff2f6")
	environment.environment.ambient_light_energy = 0.55
	viewport.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	sun.light_energy = 0.75
	viewport.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	viewport.add_child(camera)
	var only := OS.get_cmdline_user_args()
	var saved := 0
	for folder: Array in [["dolls", "doll_"], ["icons", ""], ["decor", ""]]:
		for file in DirAccess.get_files_at("res://assets/models/" + folder[0]):
			if not file.ends_with(".glb"):
				continue
			var name_only := file.get_basename()
			if not only.is_empty() and not only.has(name_only):
				continue
			var node := Toys.make("%s/%s" % [folder[0], name_only])
			viewport.add_child(node)
			var turn := -0.38 if folder[0] == "dolls" else -0.3
			node.rotation = Vector3(0.12, -turn, 0)
			var box := node.transform * node.mesh.get_aabb()
			var middle := box.get_center()
			camera.size = maxf(box.size.x, box.size.y) * 1.08
			camera.position = middle + Vector3(0, 0, 6)
			# 인형은 반짝이는 모습도 한 장 더 그린다.
			for ending: String in ["", "_shiny"] if folder[0] == "dolls" else [""]:
				node.set_instance_shader_parameter("shiny", 0.0 if ending.is_empty() else 1.0)
				for i in 3:
					await RenderingServer.frame_post_draw
				viewport.get_texture().get_image().save_png("res://assets/icons/%s%s%s.png" % [folder[1], name_only, ending])
				saved += 1
			node.queue_free()
	if only.is_empty() or only.has("ui_friends"):
		# 함께하기 아이콘은 모자 색이 다른 두 사람의 얼굴로 만든다.
		for i in 2:
			var avatar := Avatar.create([3, 0][i], false)
			viewport.add_child(avatar)
			avatar.position = Vector3([0.24, -0.24][i], [0.1, 0.0][i], [-0.5, 0.0][i])
			avatar.rotation.y = [-0.3, 0.3][i]
			for part: MeshInstance3D in avatar.find_children("*", "MeshInstance3D", true, false):
				part.visible = part.mesh == Toys.mesh("player/player_head")
		camera.size = 1.22
		camera.position = Vector3(0, 1.04, 6)
		for i in 3:
			await RenderingServer.frame_post_draw
		viewport.get_texture().get_image().save_png("res://assets/icons/ui_friends.png")
		saved += 1
	print("아이콘 %d개 저장" % saved)
	get_tree().quit()
