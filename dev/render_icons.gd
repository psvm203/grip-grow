extends Node
## 모델을 그려 assets/icons에 그림으로 저장한다. 화면이 필요하므로 --headless 없이 실행한다.
##   godot --path . res://dev/render_icons.tscn [-- ui_star up_coin]   이름을 주면 그것만 그린다.
##   -- look=폴더 rabbit look/hair_bob   인형이나 다른 모델의 파일을 바로 읽어 앞, 비스듬한 앞, 바로 옆모습을 폴더에 크게 그린다. 에셋은 건드리지 않는다.

const SIZE := 192


func _ready() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(SIZE, SIZE)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_8X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var environment := Toys.light_room(viewport)
	# 별이나 화살표처럼 앞이 납작한 그림은 칙칙해지지 않게 앞에서도 비춘다.
	var front := DirectionalLight3D.new()
	front.rotation_degrees = Vector3(-10, -8, 0)
	front.light_energy = 0.42
	front.light_specular = 0.0
	front.visible = false
	viewport.add_child(front)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	viewport.add_child(camera)
	var only := OS.get_cmdline_user_args()
	if not only.is_empty() and only[0].begins_with("look="):
		await _look(viewport, camera, environment, only[0].get_slice("=", 1), only.slice(1))
		return
	var saved := 0
	for folder: Array in [["dolls", "doll_"], ["icons", ""], ["decor", ""]]:
		front.visible = folder[0] != "dolls"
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
	saved += await _looks(viewport, camera, only)
	if only.is_empty() or only.has("ui_friends"):
		# 함께하기 아이콘은 모습이 다른 두 사람의 얼굴로 만든다.
		for i in 2:
			var head := _head([{"hair": 1, "hair_color": 2, "hat": 3, "hat_color": 4}, {}][i])
			viewport.add_child(head)
			head.position = Vector3([0.24, -0.24][i], Avatar.NECK + [0.1, 0.0][i], [-0.5, 0.0][i])
			head.rotation.y = [-0.3, 0.3][i]
		camera.size = 1.3
		camera.position = Vector3(0.02, 1.14, 6)
		for i in 3:
			await RenderingServer.frame_post_draw
		viewport.get_texture().get_image().save_png("res://assets/icons/ui_friends.png")
		saved += 1
	print("아이콘 %d개 저장" % saved)
	get_tree().quit()


## 사람의 머리. style에 적지 않은 것은 처음 모습이다.
func _head(style: Dictionary) -> Node3D:
	var looks := Looks.clean(style)
	var node := Node3D.new()
	for part: Array in [["skin_head", Looks.color(looks, "skin")], [Looks.shape(looks, "face"), Color.WHITE], [Looks.shape(looks, "hair"), Looks.color(looks, "hair_color")], [Looks.shape(looks, "hat"), Looks.color(looks, "hat_color")]]:
		if part[0]:
			node.add_child(Looks.model(part[0], part[1]))
	return node


## 꾸미기 창의 그림. 모자, 머리, 안경은 얼굴에 얹어 그린다.
func _looks(viewport: SubViewport, camera: Camera3D, only: PackedStringArray) -> int:
	var saved := 0
	for field: String in Looks.SHAPES:
		for shape: Array in Looks.SHAPES[field]:
			if shape[0].is_empty() or not (only.is_empty() or only.has("look_" + shape[0]) or only.has("looks")):
				continue
			var which: int = Looks.SHAPES[field].find(shape)
			var paint: Color = Looks.BRIGHT[[0, 6, 3, 4, 7, 2, 1, 5][which % 8]]
			var node := Node3D.new()
			if field == "clothes":
				node.add_child(Looks.model("plain_" + shape[0]))
				node.add_child(Looks.model("clothes_" + shape[0], paint))
			else:
				node.add_child(Looks.model("skin_head", Looks.COLORS.skin[1]))
				node.add_child(Looks.model(shape[0] if field == "face" else "face_smile"))
				if field != "face":
					node.add_child(Looks.model(shape[0] if field == "hair" else "hair_bob", Looks.COLORS.hair_color[0]))
				if field in ["hat", "glasses"]:
					node.add_child(Looks.model(shape[0], paint if field == "hat" else Color.WHITE))
			viewport.add_child(node)
			node.rotation = Vector3(0.1, 0.3, 0)
			var box := AABB()
			for part: MeshInstance3D in node.get_children():
				var mine := node.transform * part.mesh.get_aabb()
				box = mine if box.size == Vector3.ZERO else box.merge(mine)
			camera.size = maxf(box.size.x, box.size.y) * 1.08
			camera.position = box.get_center() + Vector3(0, 0, 6)
			for i in 3:
				await RenderingServer.frame_post_draw
			viewport.get_texture().get_image().save_png("res://assets/icons/look_%s.png" % shape[0])
			saved += 1
			node.queue_free()
	return saved


## 모델 하나를 세 방향에서 나란히 그린다. 이름을 주지 않으면 인형을 모두 그린다.
func _look(viewport: SubViewport, camera: Camera3D, environment: Environment, folder: String, names: PackedStringArray) -> void:
	viewport.size = Vector2i(SIZE * 6, SIZE * 2)
	viewport.transparent_bg = false
	environment.background_color = Color("f3ecf6")
	DirAccess.make_dir_recursive_absolute(folder)
	if names.is_empty():
		for file in DirAccess.get_files_at("res://assets/models/dolls"):
			if file.ends_with(".glb"):
				names.append(file.get_basename())
	for item in names:
		var is_doll := not item.contains("/")
		var state := GLTFState.new()
		var reader := GLTFDocument.new()
		reader.append_from_file(ProjectSettings.globalize_path("res://assets/models/%s.glb" % ("dolls/" + item if is_doll else item)), state)
		var scene := reader.generate_scene(state)
		var mesh := (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		var copies: Array[MeshInstance3D] = []
		var box := mesh.get_aabb()
		# 인형이 아닌 모델은 크기가 제각각이라 화면에 맞춘다.
		var fit := 1.0 if is_doll else 1.05 / maxf(box.size.y, maxf(box.size.x, box.size.z))
		for i in 3:
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.material_override = Toys.soft()
			node.rotation = Vector3(0.12, [0.0, 0.45, PI / 2.0][i], 0)
			node.scale = Vector3.ONE * fit
			node.position = Vector3((i - 1) * 1.3, 0.0 if is_doll else 0.52 - box.get_center().y * fit, 0)
			viewport.add_child(node)
			copies.append(node)
		camera.size = 1.3
		camera.position = Vector3(0, 0.52, 6)
		for i in 3:
			await RenderingServer.frame_post_draw
		viewport.get_texture().get_image().save_png(folder.path_join(item.get_file() + ".png"))
		for node in copies:
			node.queue_free()
		scene.queue_free()
	get_tree().quit()
