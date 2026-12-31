extends Node
## 겹친 면 찾기: 색이 다른 두 면이 같은 높이에 겹쳐 있으면 그 자리가 자글자글 깜박인다.
##   godot --headless --path . res://dev/overlap.tscn [-- 가게 번호]
## 기계마다, 가게마다 겹친 넓이(cm²)와 자리를 알려 준다. 축에 나란한 면만 본다.

const GAP := 0.0009
const LEAST := 0.0004

var _found := 0


func _ready() -> void:
	Game.save_path = "user://overlap_save.json"
	Game.saving_enabled = false
	Game.events_enabled = false
	var levels := range(Data.SHOPS.size())
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		levels = [int(args[0])]
	for level: int in levels:
		Game.reset()
		Game.levels.shop = level
		for kind in Data.KINDS:
			Game.levels[kind + "_add"] = 1
		var main: Node = load("res://scenes/main.tscn").instantiate()
		main.capture_mouse = false
		add_child(main)
		Game.levels.shop = level
		main.build_world()
		await get_tree().process_frame
		await get_tree().process_frame
		_scan(main.world, "%s" % Data.SHOPS[level])
		main.free()
	print("%s 겹친 면 %d곳" % ["PASS" if _found == 0 else "FAIL", _found])
	get_tree().quit(1 if _found else 0)


func _scan(root: Node, title: String) -> void:
	var planes := {}
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if not node.is_visible_in_tree() or node.mesh == null or node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var path := node.mesh.resource_path
		if path.contains("/dolls/") or path.contains("/look/") or path.contains("/kenney/"):
			continue
		var plain := node.material_override as BaseMaterial3D
		if plain and plain.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		for surface in node.mesh.get_surface_count():
			_collect(node, surface, planes)
	var reported := {}
	for key: Vector3i in planes:
		var faces: Array = planes[key]
		for other: Array in planes.get(key + Vector3i(0, 0, 1), []):
			for face: Array in faces:
				_compare(face, other, title, reported, key)
		for i in faces.size():
			for j in range(i + 1, faces.size()):
				_compare(faces[i], faces[j], title, reported, key)
	for name: String in reported:
		_found += 1
		var info: Array = reported[name]
		print("%s  %.1fcm²  %s" % [name, info[0] * 10000.0, info[1]])


func _collect(node: MeshInstance3D, surface: int, planes: Dictionary) -> void:
	var arrays := node.mesh.surface_get_arrays(surface)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] else PackedColorArray()
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] else PackedInt32Array(range(points.size()))
	var plain := node.material_override as BaseMaterial3D
	var place := node.global_transform
	for i in range(0, order.size(), 3):
		var a := place * points[order[i]]
		var b := place * points[order[i + 1]]
		var c := place * points[order[i + 2]]
		var normal := (c - a).cross(b - a)
		var area := normal.length() / 2.0
		if area < 0.0002:
			continue
		normal /= area * 2.0
		var axis := normal.abs().max_axis_index()
		# 아래를 보는 면은 바닥에 닿아 보이지 않는다.
		if absf(normal[axis]) < 0.9999 or normal.y < -0.5:
			continue
		var color := plain.albedo_color if plain else colors[order[i]] if not colors.is_empty() else Color.WHITE
		var flat := PackedVector2Array()
		for p: Vector3 in [a, b, c]:
			flat.append(Vector2(p[(axis + 1) % 3], p[(axis + 2) % 3]))
		var depth := (a[axis] + b[axis] + c[axis]) / 3.0
		var box := Rect2(flat[0], Vector2.ZERO).expand(flat[1]).expand(flat[2])
		var key := Vector3i(axis, int(signf(normal[axis])), floori(depth / GAP))
		if not planes.has(key):
			planes[key] = []
		planes[key].append([flat, color, depth, box, node])


func _compare(one: Array, two: Array, title: String, reported: Dictionary, key: Vector3i) -> void:
	if absf(one[2] - two[2]) > GAP or not (one[3] as Rect2).intersects(two[3]):
		return
	var mix: Color = one[1] - two[1]
	if absf(mix.r) + absf(mix.g) + absf(mix.b) < 0.05:
		return
	var area := 0.0
	for shape in Geometry2D.intersect_polygons(one[0], two[0]):
		var sum := 0.0
		for i in shape.size():
			sum += shape[i].cross(shape[(i + 1) % shape.size()])
		area += absf(sum) / 2.0
	if area < LEAST:
		return
	var label := func(node: MeshInstance3D) -> String:
		var file := node.mesh.resource_path.get_file().get_slice(".", 0)
		var owner_name := ""
		var up: Node = node
		while up:
			if up is Machine:
				owner_name = (up as Machine).key + ":"
			up = up.get_parent()
		return owner_name + (file if file else str(node.get_path()).get_slice("/", node.get_path().get_name_count() - 1) + node.mesh.get_class())
	var names := [label.call(one[4]), label.call(two[4])]
	names.sort()
	var name := "%s %s ↔ %s %s" % [title, names[0], names[1], "xyz"[key.x]]
	var had: Array = reported.get(name, [0.0, ""])
	var center: Vector2 = (one[3] as Rect2).intersection(two[3]).get_center()
	var at := Vector3.ZERO
	at[key.x] = one[2]
	at[(key.x + 1) % 3] = center.x
	at[(key.x + 2) % 3] = center.y
	reported[name] = [had[0] + area, "%s %s/%s" % [(one[4] as Node3D).to_local(at).snappedf(0.001), (one[1] as Color).to_html(false), (two[1] as Color).to_html(false)]]
