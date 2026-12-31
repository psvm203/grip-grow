class_name Showcase
extends Node3D
## 처음 뽑은 인형을 화면 오른쪽에 크게 보여 준다. 이미 뽑아 본 인형은 선물 상자에서 나왔을 때만 잠깐 보여 준다. 카메라의 자식으로 쓰며, 조작을 막지 않는다.

const PLACE := Vector3(0.33, -0.02, -1.0)
const SIZE := 0.27
## 이 등급부터 더 크게 축하한다.
const RARE := 3
## 뒤를 보고 나타나 한 바퀴 반을 돌고, 이만큼(시간의 비율) 지나면 얼굴을 보인 채 멈춘다.
const SPIN := 0.62

var _queue: Array[Dictionary] = []
var _busy := false


## 보여 줄 만한 인형인지 살펴 차례에 넣는다. fresh는 처음 뽑은 인형인지, boxed는 선물 상자에 들어 있었는지 나타낸다.
func offer(doll: int, fresh: bool, boxed := false) -> void:
	var grade: int = Data.DOLLS[doll].grade
	var shiny := Data.is_shiny(doll)
	if not fresh and not boxed:
		return
	# 밀려 있으면 귀한 것만 남긴다.
	if _queue.size() >= 2 and not shiny:
		return
	_queue.append({"doll": doll, "fresh": fresh, "shiny": shiny, "grade": grade, "boxed": boxed})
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
		if item.fresh:
			_present(item)
		else:
			_peek(item))


## 상자에서 나온 인형이 앞을 보고 톡 튀어 올랐다가 사라진다. 이미 뽑아 본 인형이라 빙글 돌지 않는다.
func _peek(item: Dictionary) -> void:
	var toy := Toys.doll(item.doll, SIZE * 0.8)
	toy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	toy.position = PLACE + Vector3(0, -SIZE * 0.5, 0)
	toy.rotation.y = facing()
	add_child(toy)
	var size := toy.scale
	var tween := toy.create_tween()
	tween.tween_property(toy, "scale", size, 0.22).from(size * 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(toy, "position:y", toy.position.y + 0.05, 0.22).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.7)
	tween.tween_property(toy, "scale", size * 0.02, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		toy.queue_free()
		_next())


static func _make_rays(color: Color, shiny: bool, size: float) -> MeshInstance3D:
	var rays := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	rays.mesh = quad
	var glow := ShaderMaterial.new()
	glow.shader = load("res://shaders/rays.gdshader")
	glow.set_shader_parameter("color", color)
	glow.set_shader_parameter("rainbow", 1.0 if shiny else 0.0)
	glow.set_shader_parameter("power", 0.6 if shiny else 0.85)
	glow.render_priority = 9
	rays.material_override = glow
	rays.position.z = -0.12
	rays.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return rays


## 연출에 쓰는 재질을 제목 화면에서 눈에 안 보일 만큼 작게 한 번씩 그려 둔다. 처음 쓰는 순간에 셰이더를 만드느라 멈칫하지 않는다.
static func warm_up(camera: Camera3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var stand := Node3D.new()
	stand.scale = Vector3.ONE * 0.002
	stand.position.z = -1.5
	camera.add_child(stand)
	stand.add_child(_make_rays(Color.WHITE, true, 1.0))
	for value: int in Data.COIN_VALUE:
		stand.add_child(Credit.create(value))
	var toy := Toys.doll(Data.shiny(0), SIZE)
	toy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stand.add_child(toy)
	var label := Effects.big_text(stand, stand.global_position, 0.1, Color.WHITE, "+0123456789")
	Effects.set_icon(label, "ui_star")
	var word := Toys.label("0", 0.05, Color.WHITE, Color.BLACK)
	word.no_depth_test = true
	stand.add_child(word)
	for sprite: String in Effects.SPRITES:
		Effects.burst(stand, stand.global_position, Color(1, 1, 1, 0), 2, sprite, 0.0, 0.01)
	Effects.confetti(stand, stand.global_position, 2, 0.02)
	stand.create_tween().tween_callback(stand.queue_free).set_delay(1.0)


func _present(item: Dictionary) -> void:
	var color: Color = Color("ffd45c") if item.shiny else Data.GRADE_COLORS[item.grade]
	var stand := Node3D.new()
	stand.position = PLACE
	add_child(stand)
	stand.add_child(_make_rays(color, item.shiny, 0.8 if item.shiny or item.grade >= RARE else 0.6))
	var spin := Node3D.new()
	stand.add_child(spin)
	var words := "%s %s" % [Data.GRADES[item.grade], Data.DOLLS[item.doll].name]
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
	Sfx.play("fanfare_shiny" if item.shiny else "fanfare_rare" if item.grade >= RARE else "fanfare_new")
	if item.shiny or item.grade >= RARE:
		Effects.confetti(self, to_global(PLACE + Vector3(0, 0.1, -0.2)), 64 if item.shiny else 40, 0.6)
	var time: float = 2.6 if item.shiny else 1.9 if item.grade >= RARE else 1.5
	stand.scale = Vector3.ONE * 0.05
	var tween := stand.create_tween()
	tween.tween_property(stand, "scale", Vector3.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(spin, "rotation:y", TAU + facing(), time * SPIN).from(-PI).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_interval(time * (1.0 - SPIN))
	tween.tween_property(stand, "scale", Vector3.ONE * 0.01, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		stand.queue_free()
		_next())


## 화면 오른쪽에 선 인형이 카메라를 똑바로 바라보는 각도.
static func facing() -> float:
	return atan2(-PLACE.x, -PLACE.z)
