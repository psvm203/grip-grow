class_name ClipMachine
extends Machine
## 빨래집게: 도는 고리에 매달린 인형을 화살표에 맞춰 떨어뜨린다.

class Pin:
	var doll := -1
	var open := 0.0
	var shown := 0.0
	var falling := false
	var fall_speed := 0.0
	var fall_y := 0.0
	var wait := 0.0
	var pop := 1.0
	var node: Node3D
	var toy: MeshInstance3D
	var halves: Array[MeshInstance3D] = []


const RING := 0.74
const CENTER_Z := -0.05
## 인형 수에 따른 층 수
const LAYERS := {10: 1, 20: 2, 50: 3, 100: 5}
const SPEED := 0.95

var layers := 1
var layer := 0
var pins: Array = []
var angles: Array[float] = []
var size := 0.33

var _time := 0.0
var _cool := 0.0
var _in_attempt := false
var _layer_wait := 0.0
var _rings: Array[Node3D] = []
var _arrow: MeshInstance3D
var _zone: MeshInstance3D
var _arrow_kick := 0.0


func _build() -> void:
	_build_rings()
	_arrow = Toys.make("machines/pin_arrow")
	add_child(_arrow)
	_zone = Toys.box(Vector3(1, 0.018, 0.02), Color("ff7f8f"), 0.5)
	add_child(_zone)
	_apply_levels()


func _build_rings() -> void:
	for ring in _rings:
		ring.queue_free()
	_rings.clear()
	layers = LAYERS[target_count()]
	size = [0.0, 0.42, 0.36, 0.31, 0.28, 0.235][layers]
	layer = mini(layer, layers - 1)
	while angles.size() < layers:
		angles.append(randf() * TAU)
	var count := target_count()
	for index in layers:
		var ring := Node3D.new()
		ring.position = Vector3(0, layer_y(index), CENTER_Z)
		add_child(ring)
		_rings.append(ring)
		var hoop := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = RING - 0.018
		torus.outer_radius = RING + 0.018
		torus.rings = 48
		torus.ring_segments = 8
		hoop.mesh = torus
		hoop.material_override = Toys.paint(Color("dfe9fb"), 0.35)
		ring.add_child(hoop)
		for spoke in 3:
			var bar := Toys.box(Vector3(RING * 2.0, 0.018, 0.03), Color("dfe9fb"), 0.4)
			bar.rotation.y = PI * spoke / 3.0
			ring.add_child(bar)
		var share := count / layers + (1 if index < count % layers else 0)
		if pins.size() <= index:
			pins.append([])
		var row: Array = pins[index]
		while row.size() < share:
			row.append(Pin.new())
		for i in row.size():
			_build_pin(ring, row[i], TAU * i / row.size())


func _build_pin(ring: Node3D, pin: Pin, angle: float) -> void:
	pin.node = Node3D.new()
	pin.node.position = Vector3(sin(angle) * RING, 0, cos(angle) * RING)
	pin.node.rotation.y = angle
	ring.add_child(pin.node)
	pin.halves.clear()
	var pin_scale := clampf(size * 2.6, 0.62, 1.0)
	for side in [1.0, -1.0]:
		var half := Toys.make("machines/pin_half", pin_scale)
		half.scale.x *= side
		half.position = Vector3(0, -0.02, 0.02)
		pin.node.add_child(half)
		pin.halves.append(half)
	var spring := Toys.make("machines/pin_spring", pin_scale)
	spring.position = Vector3(0, -0.02, 0.02)
	pin.node.add_child(spring)
	pin.toy = Toys.doll(maxi(pin.doll, 0), size)
	pin.toy.visible = pin.doll >= 0
	pin.node.add_child(pin.toy)


func layer_y(index: int) -> float:
	if layers == 1:
		return 2.02
	var gap: float = [0.0, 0.0, 0.62, 0.48, 0.37, 0.29][layers]
	return 2.27 - (layers - 1 - index) * gap


## 정확 판정의 반폭(m). 등급이 높으면 좁아진다.
func exact_half(grade: int) -> float:
	return 0.0145 * pow(1.23, Game.level("clip_arrow")) * (1.0 - 0.09 * grade)


func near_half() -> float:
	return 0.095 + 0.008 * Game.level("clip_arrow")


## '아슬아슬'에서 한 번에 벌어지는 정도(최대 1).
func loosen() -> float:
	return 0.14 * pow(1.25, Game.level("clip_loose"))


func busy() -> bool:
	return _in_attempt


## 층마다 방향과 속도가 다르고, 시간에 따라 빨라졌다 느려진다.
func ring_speed(index: int, time := -1.0) -> float:
	var t := _time if time < 0.0 else time
	var way := 1.0 if index % 2 == 0 else -1.0
	return way * SPEED * (1.0 + 0.35 * sin(t * 0.9 + index * 1.7) + 0.12 * sin(t * 2.3 + index))


func pin_angle(index: int, slot: int) -> float:
	return wrapf(angles[index] + TAU * slot / pins[index].size(), -PI, PI)


func _apply_levels() -> void:
	_zone.scale.x = exact_half(0) * 2.0
	_arrow.scale = Vector3.ONE * (0.8 + 0.12 * Game.level("clip_arrow"))


func _step(delta: float) -> void:
	_time += delta
	_layer_wait -= delta
	_arrow_kick = move_toward(_arrow_kick, 0.0, delta * 4.0)
	for index in layers:
		angles[index] = wrapf(angles[index] + ring_speed(index) * delta, -PI, PI)
		_rings[index].rotation.y = angles[index]
	if absf(input_move.y) > 0.5 and _layer_wait <= 0.0 and layers > 1:
		layer = clampi(layer - int(signf(input_move.y)), 0, layers - 1)
		_layer_wait = 0.22
		sound.emit("tick")
	elif absf(input_move.y) <= 0.5:
		_layer_wait = 0.0
	if _in_attempt:
		_cool -= delta
		if _cool <= 0.0 and not _any_falling():
			_in_attempt = false
			finish_attempt()
	elif input_fire and pay():
		_press()
	for index in layers:
		for pin: Pin in pins[index]:
			_step_pin(pin, delta)
	var y := layer_y(layer) + 0.24 - _arrow_kick * 0.06
	_arrow.position = _arrow.position.lerp(Vector3(0, y, CENTER_Z + RING + 0.03), minf(1.0, delta * 18.0))
	_arrow.visible = played or auto or layers == 1
	_zone.visible = _arrow.visible
	_zone.position = _arrow.position + Vector3(0, -0.14 * _arrow.scale.y, 0.02)


func _any_falling() -> bool:
	for index in layers:
		for pin: Pin in pins[index]:
			if pin.falling:
				return true
	return false


## 화살표에 가까운 빨래집게를 골라 판정한다.
func _press() -> void:
	_in_attempt = true
	_cool = 0.8
	_arrow_kick = 1.0
	var order: Array[Dictionary] = []
	for slot in pins[layer].size():
		var pin: Pin = pins[layer][slot]
		if pin.doll >= 0 and not pin.falling:
			order.append({"pin": pin, "distance": absf(pin_angle(layer, slot)) * RING})
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.distance < b.distance)
	if order.is_empty() or order[0].distance > near_half():
		message.emit("빗나감", Color("b9b2c4"))
		sound.emit("clunk")
		return
	var error: float = order[0].distance
	var exact := false
	# 가운데 빨래집게만 '정확'이 되고, 함께 벌리는 나머지는 항상 '아슬아슬'로 벌어진다.
	for i in mini(order.size(), Data.CLIP_MULTI[Game.level("clip_multi")]):
		var pin: Pin = order[i].pin
		if i == 0 and error <= exact_half(Data.DOLLS[pin.doll].grade):
			pin.open = 1.0
			exact = true
		else:
			var hard := Data.GRADE_HOLD[Data.DOLLS[pin.doll].grade]
			pin.open += loosen() * lerpf(1.0, 0.45, error / near_half()) * lerpf(1.0, hard, 0.7)
		if pin.open >= 1.0:
			pin.open = 1.0
			pin.falling = true
			pin.fall_speed = 0.0
			pin.fall_y = 0.0
	message.emit("정확!" if exact else "아슬아슬", Color("5fa9ef") if exact else Color("ffb84d"))
	sound.emit("exact" if exact else "near")


func _step_pin(pin: Pin, delta: float) -> void:
	pin.shown = lerpf(pin.shown, pin.open, minf(1.0, delta * 14.0))
	pin.pop = minf(1.0, pin.pop + delta * 3.0)
	for i in 2:
		pin.halves[i].rotation.z = (0.08 + pin.shown * 0.42) * (1.0 if i == 0 else -1.0)
	if pin.doll < 0:
		pin.wait -= delta
		if pin.wait <= 0.0:
			pin.doll = Game.roll_doll(kind)
			pin.open = 0.0
			pin.pop = 0.0
			pin.toy.visible = true
			Toys.set_doll(pin.toy, pin.doll)
		return
	if pin.falling:
		pin.fall_speed += 9.0 * delta
		pin.fall_y -= pin.fall_speed * delta
		var ground := FLOOR - pin.node.global_position.y + global_position.y
		if pin.fall_y - size * 1.1 < ground - 0.3:
			var doll := pin.doll
			pin.falling = false
			pin.doll = -1
			pin.wait = 0.9
			pin.toy.visible = false
			release(doll)
			return
	# 매달린 인형은 도는 동안 살짝 흔들린다.
	var sway := sin(_time * 2.4 + pin.node.rotation.y * 3.0) * 0.06
	pin.toy.scale = Vector3.ONE * size * ease(pin.pop, 0.35)
	pin.toy.position = Vector3(0, -0.1 - size * 1.08 - pin.shown * 0.025 + (pin.fall_y if pin.falling else 0.0), 0.02)
	pin.toy.rotation = Vector3(pin.fall_y * 0.8 if pin.falling else 0.0, 0, sway + pin.shown * 0.12)


func refill(instant := false) -> void:
	if not instant:
		return
	for index in layers:
		for pin: Pin in pins[index]:
			if pin.doll < 0:
				pin.wait = 0.0
				pin.doll = Game.roll_doll(kind)
				pin.toy.visible = true
				Toys.set_doll(pin.toy, pin.doll)


func _layout_changed() -> void:
	# 매달려 있던 인형과 벌어진 정도를 새 고리로 옮긴다.
	var kept: Array[Pin] = []
	for row: Array in pins:
		for pin: Pin in row:
			if pin.doll >= 0 and not pin.falling:
				kept.append(pin)
			elif pin.falling:
				release(pin.doll)
	pins.clear()
	_build_rings()
	var slot := 0
	for old in kept:
		var row: Array = pins[slot % layers]
		var target: Pin = row[slot / layers]
		target.doll = old.doll
		target.open = old.open
		target.toy.visible = true
		Toys.set_doll(target.toy, old.doll)
		slot += 1


func _save_state() -> Dictionary:
	var rows := []
	for row: Array in pins:
		rows.append(row.map(func(pin: Pin) -> Array: return [-1 if pin.falling else pin.doll, snappedf(pin.open if not pin.falling else 0.0, 0.0001)]))
	return {"rows": rows, "angles": angles, "layer": layer}


func _load_state(state: Dictionary) -> void:
	var rows: Array = state.get("rows", [])
	for index in mini(rows.size(), layers):
		for slot in mini(rows[index].size(), pins[index].size()):
			var pin: Pin = pins[index][slot]
			var doll := int(rows[index][slot][0])
			if doll >= 0 and doll < Data.DOLLS.size():
				pin.doll = doll
				pin.open = rows[index][slot][1]
				pin.toy.visible = true
				Toys.set_doll(pin.toy, doll)
	var saved_angles: Array = state.get("angles", [])
	for index in mini(saved_angles.size(), angles.size()):
		angles[index] = saved_angles[index]
	layer = clampi(int(state.get("layer", 0)), 0, layers - 1)


func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 2.2, 3.1)).looking_at(Vector3(0, 1.68, 0))


func status() -> String:
	return "정확히 맞추면 바로 떨어져요"
