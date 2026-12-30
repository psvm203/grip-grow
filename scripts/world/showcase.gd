class_name Showcase
extends Node3D
## 귀하거나 처음 보는 인형을 뽑으면 화면 오른쪽에 크게 보여 준다. 카메라의 자식으로 쓰며, 조작을 막지 않는다.

const PLACE := Vector3(0.33, -0.02, -1.0)
const SIZE := 0.27
## 이 등급부터 늘 보여 준다.
const RARE := 3

var _queue: Array[Dictionary] = []
var _busy := false


## 보여 줄 만한 인형인지 살펴 차례에 넣는다. fresh는 처음 뽑은 인형인지, boxed는 선물 상자에 들어 있었는지 나타낸다.
func offer(doll: int, fresh: bool, boxed := false) -> void:
	var grade: int = Data.DOLLS[doll].grade
	var shiny := Data.is_shiny(doll)
	if not shiny and not fresh and not boxed and grade < RARE:
		return
	# 밀려 있으면 귀한 것만 남긴다.
	if _queue.size() >= 2 and not shiny:
		return
	_queue.append({"doll": doll, "fresh": fresh, "shiny": shiny, "grade": grade, "boxed": boxed})
	if not _busy:
		_next()


## 새로 받은 트로피를 보여 준다. 다른 인형보다 먼저 나온다.
func offer_trophy(index: int) -> void:
	_queue.push_front({"trophy": index, "doll": 0, "fresh": false, "shiny": true, "grade": RARE})
	if not _busy:
		_next()


## 기계가 받은 왕관을 보여 준다.
func offer_crown(step: int) -> void:
	_queue.push_front({"crown": step, "doll": 0, "fresh": false, "shiny": step > 0, "grade": RARE})
	if not _busy:
		_next()


## 뽑기 대회에서 뽑은 인형 수를 보여 준다.
func offer_contest(count: int, record: bool) -> void:
	_queue.push_front({"contest": count, "record": record, "doll": 0, "fresh": false, "shiny": record, "grade": RARE})
	if not _busy:
		_next()


func clear() -> void:
	_queue.clear()
	for child in get_children():
		child.queue_free()
	_busy = false


func _next() -> void:
	_busy = not _queue.is_empty()
	if not _busy:
		return
	var item: Dictionary = _queue.pop_front()
	if item.get("boxed", false):
		_unwrap(item)
	else:
		_present(item)


## 선물 상자가 덜컹거리다가 터지면서 인형이 나온다.
func _unwrap(item: Dictionary) -> void:
	var box := Toys.doll(Data.GIFT, SIZE)
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var stand := Node3D.new()
	stand.position = PLACE + Vector3(0, -SIZE * 0.5, 0)
	add_child(stand)
	stand.add_child(box)
	Sfx.play("rattle")
	var tween := stand.create_tween()
	tween.tween_property(stand, "scale", Vector3.ONE, 0.18).from(Vector3.ONE * 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# 덜컹거릴 때마다 조금씩 부풀어 오른다.
	for i in 3:
		var side := 0.2 if i % 2 == 0 else -0.2
		tween.tween_property(box, "rotation:z", side, 0.07)
		tween.parallel().tween_property(box, "position:y", 0.03 + 0.01 * i, 0.07)
		tween.tween_property(box, "rotation:z", -side, 0.07)
		tween.parallel().tween_property(box, "position:y", 0.0, 0.07)
		tween.tween_property(box, "rotation:z", 0.0, 0.05)
		tween.parallel().tween_property(box, "scale", Vector3.ONE * SIZE * (1.0 + 0.09 * (i + 1)), 0.05)
	tween.tween_property(box, "scale", Vector3(1.35, 0.6, 1.35) * SIZE, 0.08)
	tween.tween_property(box, "scale", Vector3(0.7, 1.5, 0.7) * SIZE, 0.05)
	tween.tween_callback(func() -> void:
		stand.queue_free()
		Sfx.play("balloon_pop", -6.0)
		Effects.confetti(self, to_global(PLACE + Vector3(0, 0.05, -0.2)), 60, 0.6)
		_present(item))


func _present(item: Dictionary) -> void:
	var color: Color = Color("ffd45c") if item.shiny else Data.GRADE_COLORS[item.grade]
	var stand := Node3D.new()
	stand.position = PLACE
	add_child(stand)
	var rays := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * (0.8 if item.shiny or item.grade >= RARE else 0.6)
	rays.mesh = quad
	var glow := ShaderMaterial.new()
	glow.shader = load("res://shaders/rays.gdshader")
	glow.set_shader_parameter("color", color)
	glow.set_shader_parameter("rainbow", 1.0 if item.shiny else 0.0)
	glow.set_shader_parameter("power", 0.6 if item.shiny else 0.85)
	glow.render_priority = 9
	rays.material_override = glow
	rays.position.z = -0.12
	rays.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stand.add_child(rays)
	var spin := Node3D.new()
	stand.add_child(spin)
	var words := "%s %s" % [Data.GRADES[item.grade], Data.DOLLS[item.doll].name]
	if item.has("trophy"):
		var trophy := TrophyShelf.make(item.trophy, SIZE * 0.8)
		trophy.position.y = -SIZE * 0.55
		spin.add_child(trophy)
		words = "인형 %s개 트로피" % Data.comma(Data.TROPHIES[item.trophy][0])
	elif item.has("crown"):
		var crown := Toys.make(Data.SET_CROWNS[item.crown], SIZE)
		crown.position.y = -SIZE * 0.25
		crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spin.add_child(crown)
		words = Data.SET_NAMES[item.crown]
		color = Color("a9c4f5") if item.crown == 0 else color
	elif item.has("contest"):
		var bell := Toys.make("machines/contest_bell", SIZE * 2.6)
		bell.position.y = -SIZE * 0.45
		bell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spin.add_child(bell)
		words = ("신기록 %d개!" if item.record else "%d개 뽑았어요") % item.contest
	else:
		var toy := Toys.doll(item.doll, SIZE)
		toy.position.y = -SIZE * 0.5
		toy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spin.add_child(toy)
	var label := Toys.label(words, 0.05, color.lerp(Color.WHITE, 0.25), color.darkened(0.55))
	label.position = Vector3(0, -SIZE * 0.5 - 0.05, 0.05)
	label.no_depth_test = true
	label.render_priority = 11
	label.outline_render_priority = 10
	stand.add_child(label)
	if item.fresh:
		var badge := Toys.label("NEW!", 0.062, Color("fff4b8"), Color("d9527c"))
		badge.position = Vector3(-0.15, SIZE * 0.5 + 0.02, 0.06)
		badge.rotation.z = 0.2
		badge.no_depth_test = true
		badge.render_priority = 11
		badge.outline_render_priority = 10
		stand.add_child(badge)
	Sfx.play("trophy" if item.has("trophy") or item.has("crown") or item.has("contest") else "fanfare_shiny" if item.shiny else "fanfare_rare" if item.grade >= RARE else "fanfare_new")
	if item.shiny or item.grade >= RARE:
		Effects.confetti(self, to_global(PLACE + Vector3(0, 0.1, -0.2)), 64 if item.shiny else 40, 0.6)
	var time: float = 2.6 if item.shiny else 1.9 if item.grade >= RARE else 1.5
	stand.scale = Vector3.ONE * 0.05
	var tween := stand.create_tween()
	tween.tween_property(stand, "scale", Vector3.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(spin, "rotation:y", TAU * (1.0 + time * 0.35), time).from(-PI).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(stand, "scale", Vector3.ONE * 0.01, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		stand.queue_free()
		_next())
