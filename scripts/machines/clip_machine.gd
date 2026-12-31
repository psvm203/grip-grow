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
	var pop := 1.0
	var node: Node3D
	var toy: MeshInstance3D
	var halves: Array[MeshInstance3D] = []


const RING := 0.74
const RING_Y := 2.02
const CENTER_Z := -0.05
const SPEED := 0.95
const DOLL := 0.42
## 인형을 모두 뽑은 뒤 다시 채우기까지 걸리는 시간(초).
const ALL_GONE := 0.9

var pins: Array[Pin] = []
var angle := 0.0

var _time := 0.0
var _cool := 0.0
## 다음 인형을 걸 때까지 남은 시간.
var _stock_wait := 0.0
var _in_attempt := false
var _ring: Node3D
var _arrow: MeshInstance3D
var _zone: MeshInstance3D
var _arrow_kick := 0.0
## 누른 횟수(0~255에서 돈다)와, 따라 보여 줄 때 고리가 앞서거나 뒤처진 각도.
var _presses := -1
var _lag := 0.0


func _build() -> void:
	angle = randf() * TAU - PI
	_ring = Node3D.new()
	_ring.position = Vector3(0, RING_Y, CENTER_Z)
	add_child(_ring)
	var hoop := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = RING - 0.018
	torus.outer_radius = RING + 0.018
	torus.rings = 48
	torus.ring_segments = 8
	hoop.mesh = torus
	hoop.material_override = Toys.paint(Color("dfe9fb"), 0.35)
	_ring.add_child(hoop)
	for spoke in 3:
		var bar := Toys.box(Vector3(RING * 2.0, 0.018, 0.03), Color("dfe9fb"), 0.4)
		bar.rotation.y = PI * spoke / 3.0
		_ring.add_child(bar)
	for i in target_count():
		pins.append(_make_pin(TAU * i / target_count()))
	_arrow = Toys.make("machines/pin_arrow")
	add_child(_arrow)
	_zone = Toys.box(Vector3(1, 0.018, 0.02), Color("ff7f8f"), 0.5)
	add_child(_zone)
	_apply_levels()


func _make_pin(at: float) -> Pin:
	var pin := Pin.new()
	pin.node = Node3D.new()
	pin.node.position = Vector3(sin(at) * RING, 0, cos(at) * RING)
	pin.node.rotation.y = at
	_ring.add_child(pin.node)
	for side in [1.0, -1.0]:
		var half := Toys.make("machines/pin_half")
		half.scale.x *= side
		half.position = Vector3(0, -0.02, 0.02)
		pin.node.add_child(half)
		pin.halves.append(half)
	var spring := Toys.make("machines/pin_spring")
	spring.position = Vector3(0, -0.02, 0.02)
	pin.node.add_child(spring)
	pin.toy = Toys.doll(0, DOLL)
	pin.toy.visible = false
	pin.node.add_child(pin.toy)
	return pin


## 인형이 바로 떨어지는 반폭(m). 등급이 높으면 좁아진다.
func exact_half(grade: int) -> float:
	return 0.0145 * boost("clip_arrow") * (1.0 - 0.09 * grade)


func near_half() -> float:
	return 0.095 + 0.008 * level("clip_arrow")


## 빗맞혔을 때 한 번에 벌어지는 정도(최대 1).
func loosen() -> float:
	return 0.14 * boost("clip_loose")


func busy() -> bool:
	return _in_attempt


## 시간에 따라 빨라졌다 느려진다. 피버 타임에도 맞추기 어렵지 않게 같은 빠르기로 돈다.
func ring_speed() -> float:
	return SPEED * (1.0 + 0.35 * sin(_time * 0.9) + 0.12 * sin(_time * 2.3))


func pin_angle(slot: int) -> float:
	return wrapf(angle + TAU * slot / pins.size(), -PI, PI)


func _apply_levels() -> void:
	_arrow.scale = Vector3.ONE * (0.8 + 0.12 * level("clip_arrow"))


func _step(delta: float) -> void:
	_turn(delta)
	_restock(delta)
	if _in_attempt:
		_cool -= delta * Game.rush()
		if _cool <= 0.0 and not pins.any(func(pin: Pin) -> bool: return pin.falling):
			_in_attempt = false
			finish_attempt()
	elif input_fire and pay():
		_press()
	_draw(delta)


## 빈 빨래집게에는 정해진 시간마다 하나씩 새 인형을 건다. 모두 뽑았으면 기다리지 않고 한꺼번에 채운다.
func _restock(delta: float) -> void:
	var empty := pins.filter(func(pin: Pin) -> bool: return pin.doll < 0)
	if empty.is_empty():
		_stock_wait = stock_time()
		return
	if empty.size() == pins.size():
		_stock_wait = minf(_stock_wait, ALL_GONE)
	# 기다리는 동안 재입고 시간을 줄이면 남은 시간도 바로 줄어든다.
	_stock_wait = minf(_stock_wait, stock_time()) - delta
	if _stock_wait > 0.0:
		return
	_stock_wait = stock_time()
	for pin: Pin in empty if empty.size() == pins.size() else [empty.pick_random()]:
		_hang(pin, next_doll(), 0.0)
		pin.pop = 0.0


func _turn(delta: float) -> void:
	_time += delta
	_arrow_kick = move_toward(_arrow_kick, 0.0, delta * 4.0)
	angle = wrapf(angle + ring_speed() * delta, -PI, PI)
	_ring.rotation.y = angle


func _draw(delta: float) -> void:
	for pin in pins:
		_step_pin(pin, delta)
	_arrow.position = Vector3(0, RING_Y + 0.24 - _arrow_kick * 0.06, CENTER_Z + RING + 0.03)
	_zone.scale.x = exact_half(0) * 2.0
	_zone.position = _arrow.position + Vector3(0, -0.14 * _arrow.scale.y, 0.02)


## 화살표에 가까운 빨래집게를 골라 벌린다. 얼마나 맞았는지는 소리와 벌어진 모양으로 알 수 있다.
func _press() -> void:
	_in_attempt = true
	_presses = (_presses + 1) % 256
	_cool = 0.8
	_arrow_kick = 1.0
	var order: Array[Dictionary] = []
	for slot in pins.size():
		if pins[slot].doll >= 0 and not pins[slot].falling and pins[slot].pop >= 1.0:
			order.append({"pin": pins[slot], "distance": absf(pin_angle(slot)) * RING})
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.distance < b.distance)
	if order.is_empty() or order[0].distance > near_half():
		sound.emit("clunk")
		return
	var error: float = order[0].distance
	var exact := false
	# 가운데 빨래집게만 바로 떨어질 수 있고, 함께 벌리는 나머지는 항상 조금씩 벌어진다.
	for i in mini(order.size(), Data.CLIP_MULTI[level("clip_multi")]):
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
	if exact:
		trick("exact_clip")
	sound.emit("exact" if exact else "near")
	impact.emit(Vector3(0, RING_Y, CENTER_Z + RING + 0.05), 1.0 if exact else 0.3, Color("ffd45c") if exact else Color("cfe4ff"))


func _step_pin(pin: Pin, delta: float) -> void:
	pin.shown = lerpf(pin.shown, pin.open, minf(1.0, delta * 14.0))
	pin.pop = minf(1.0, pin.pop + delta * 3.0)
	for i in 2:
		pin.halves[i].rotation.z = (0.08 + pin.shown * 0.42) * (1.0 if i == 0 else -1.0)
	if pin.doll < 0:
		return
	if pin.falling:
		pin.fall_speed += 9.0 * delta
		pin.fall_y -= pin.fall_speed * delta
		if pin.fall_y - DOLL * 1.1 < FLOOR - RING_Y - 0.3:
			var doll := pin.doll
			pin.falling = false
			pin.doll = -1
			pin.toy.visible = false
			if not mirror:
				release(doll)
			return
	# 매달린 인형은 도는 동안 살짝 흔들린다.
	var sway := sin(_time * 2.4 + pin.node.rotation.y * 3.0) * 0.06
	pin.toy.scale = Vector3.ONE * DOLL * ease(pin.pop, 0.35)
	pin.toy.position = Vector3(0, -0.1 - DOLL * 1.08 - pin.shown * 0.025 + (pin.fall_y if pin.falling else 0.0), 0.02)
	pin.toy.rotation = Vector3(pin.fall_y * 0.8 if pin.falling else 0.0, 0, sway + pin.shown * 0.12)


func _hang(pin: Pin, doll: int, open: float) -> void:
	pin.doll = doll
	pin.open = open
	pin.toy.visible = true
	Toys.set_doll(pin.toy, doll)


func dolls_inside() -> Array:
	return pins.filter(func(pin: Pin) -> bool: return pin.doll >= 0 and not pin.falling).map(func(pin: Pin) -> Array: return [pin.doll, pin.toy])


func refill(instant := false) -> void:
	if not instant:
		return
	for pin in pins:
		if pin.doll < 0:
			_hang(pin, next_doll(), 0.0)


func _save_state() -> Dictionary:
	return {"angle": angle, "wait": snappedf(_stock_wait, 0.1), "pins": pins.map(func(pin: Pin) -> Array:
		return [-1, 0.0] if pin.falling else [pin.doll, snappedf(pin.open, 0.0001)])}


func _load_state(state: Dictionary) -> void:
	var saved: Array = state.get("pins", [])
	for i in mini(saved.size(), pins.size()):
		var doll := int(saved[i][0])
		if doll >= 0 and doll < Data.DOLLS.size():
			_hang(pins[i], doll, saved[i][1])
	angle = state.get("angle", angle)
	_stock_wait = clampf(state.get("wait", stock_time()), 0.0, stock_time())


# ------------------------------------------------------------------ 함께하기
func _follow(delta: float) -> void:
	_turn(delta)
	# 조금씩 어긋난 고리의 각도를 눈에 띄지 않게 맞춘다.
	var fix := _lag * minf(1.0, delta * 6.0)
	_lag -= fix
	angle = wrapf(angle + fix, -PI, PI)
	_draw(delta)


## 고리는 보이던 각도에서 이어서 돈다. 그래야 누르려던 때에 맞춰 누를 수 있다.
func _resume(state: Dictionary) -> void:
	_lag = 0.0
	_in_attempt = false
	if state.is_empty():
		return
	var now := angle
	for pin in pins:
		pin.falling = false
		pin.doll = -1
		pin.toy.visible = false
	_load_state(state)
	angle = now


func hand_over() -> Dictionary:
	_in_attempt = false
	_lag = 0.0
	_presses = -1
	return super()


func _dropping() -> Array[int]:
	var dolls: Array[int] = []
	for pin in pins:
		if pin.falling:
			dolls.append(pin.doll)
	return dolls


func _clear_dropping() -> void:
	for pin in pins:
		if pin.falling:
			pin.falling = false
			pin.doll = -1
			pin.toy.visible = false


func _set_round(_saved: Dictionary) -> void:
	_in_attempt = false


func strokes() -> int:
	return _presses


## 각도와 시간, 누른 횟수, 빨래집게마다 인형 종류(없으면 255)와 벌어진 정도(떨어지는 중이면 255)를 보낸다.
func write_net(_full: bool) -> PackedByteArray:
	var out := StreamPeerBuffer.new()
	out.put_half(angle)
	out.put_float(_time)
	out.put_u8(maxi(0, _presses))
	for pin in pins:
		out.put_u8(pin.doll if pin.doll >= 0 else 255)
		out.put_u8(255 if pin.falling else roundi(clampf(pin.open, 0.0, 1.0) * 254.0))
	return out.data_array


func read_net(data: PackedByteArray) -> void:
	if data.size() != 7 + pins.size() * 2:
		return
	var feed := StreamPeerBuffer.new()
	feed.data_array = data
	var now := feed.get_half()
	var time := feed.get_float()
	if not is_finite(now) or not is_finite(time):
		return
	_lag = wrapf(now - angle, -PI, PI)
	if absf(time - _time) > 0.1:
		_time = time
	var presses := feed.get_u8()
	if _presses >= 0 and presses != _presses:
		_arrow_kick = 1.0
	_presses = presses
	for pin in pins:
		var doll := feed.get_u8()
		var open := feed.get_u8()
		if doll >= Data.DOLLS.size():
			# 떨어지던 인형은 끝까지 떨어지게 둔다.
			if not pin.falling:
				pin.doll = -1
				pin.toy.visible = false
			continue
		if pin.doll < 0 and open == 255:
			# 여기서는 이미 다 떨어진 인형이다.
			continue
		if pin.doll != doll:
			_hang(pin, doll, 0.0)
			pin.falling = false
			pin.fall_y = 0.0
			pin.pop = 0.0
		pin.open = open / 254.0 if open < 255 else 1.0
		if open == 255 and not pin.falling:
			pin.falling = true
			pin.fall_speed = 0.0
			pin.fall_y = 0.0


func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 2.2, 3.1)).looking_at(Vector3(0, 1.68, 0))
