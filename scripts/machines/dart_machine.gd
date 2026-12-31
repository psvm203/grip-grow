class_name DartMachine
extends Machine
## 다트: 풍선에 매달린 인형을 떨어뜨린다. 좌우로 오가는 세로줄을 멈추고, 위아래로 오가는 가로줄을 멈추면 두 줄이 만난 곳으로 다트가 날아간다.
## 인형마다 풍선이 여러 개이고, 터진 풍선은 다음 시도에도 그대로다. 모두 터지면 인형이 떨어진다.

enum State { SIDE, HEIGHT, FLY }

class Prize:
	var doll := -1
	## 남은 풍선을 한 비트씩 나타낸다.
	var left := 0
	var falling := false
	var fall_speed := 0.0
	var fall_y := 0.0
	var sag := 0.0
	var pop := 1.0
	var swing := 0.0
	var home := Vector3.ZERO
	var node: Node3D
	var toy: MeshInstance3D
	var balloons: Array[MeshInstance3D] = []
	var strings: Array[MeshInstance3D] = []


const COLUMNS := 5
const ROWS: Array[float] = [1.5, 2.2]
const COLUMN_GAP := 0.39
const DEPTH := -0.42
const DOLL := 0.33
## 풍선의 반지름과, 인형의 손에서 풍선 다발까지의 높이(m).
const BALLOON := 0.074
const STRING := 0.13
## 등급마다 매단 풍선의 수.
const BALLOONS: Array[int] = [2, 2, 3, 3, 4, 4, 5]
## 풍선 수에 따른 다발의 모양.
const BUNCH: Array[Array] = [
	[], [Vector2(0, 0)], [Vector2(-0.075, 0), Vector2(0.075, 0.015)], [Vector2(-0.08, -0.03), Vector2(0.08, -0.03), Vector2(0, 0.075)],
	[Vector2(-0.125, 0.0), Vector2(0.125, 0.0), Vector2(-0.045, 0.085), Vector2(0.05, -0.06)],
	[Vector2(-0.13, -0.02), Vector2(0.13, -0.02), Vector2(-0.075, 0.095), Vector2(0.075, 0.095), Vector2(0, -0.035)],
]
const COLORS: Array[Color] = [Color("ff8fa8"), Color("ffd45c"), Color("8fd0f7"), Color("a5e3a0"), Color("c9b0f7")]
## 조준선이 오가는 자리.
const AREA := Rect2(-0.98, 1.0, 1.96, 1.42)
const LINE_Z := DEPTH + 0.2
## 조준선의 빠르기(m/s)와 다트의 반지름(m).
const LINE_SPEED := 1.62
const TIP := 0.012
const FLIGHT := 0.22
## 다음 다트를 꺼내는 시간(초).
const TAKE_OUT := 0.75
const REFILL := 0.35
const START_Z := 1.5

var state := State.SIDE
var line := Vector2(0.0, 1.0)
var ammo := 0

var prizes: Array[Prize] = []
var _way := Vector2(1.0, 1.0)
var _time := 0.0
var _reload := 0.0
var _flight := 0.0
var _in_attempt := false
var _settle := 0.0
var _refill_wait := 0.0
var _side_bar: MeshInstance3D
var _high_bar: MeshInstance3D
var _cross: MeshInstance3D
var _dart: MeshInstance3D
## 던진 횟수(0~255에서 돈다).
var _throws := -1
## 사람이 이어서 맞힌 횟수.
var _run_of_hits := 0


func _build() -> void:
	for row in ROWS.size():
		for column in COLUMNS:
			# 두 줄을 반 칸씩 어긋나게 매단다.
			var x := (column - (COLUMNS - 1) / 2.0) * COLUMN_GAP + (0.05 if row else -0.05)
			prizes.append(_make_prize(Vector3(x, ROWS[row], DEPTH)))
	_side_bar = _bar(Vector3(0.016, AREA.size.y + 0.08, 0.012), Color("ff5f7f"))
	_high_bar = _bar(Vector3(AREA.size.x + 0.08, 0.016, 0.012), Color("4fa8f0"))
	_cross = _bar(Vector3(0.05, 0.05, 0.016), Color("fff3a8"))
	_cross.rotation.z = PI / 4.0
	_dart = Toys.make("machines/dart")
	add_child(_dart)
	_apply_levels()


func _bar(size: Vector3, color: Color) -> MeshInstance3D:
	var bar := Toys.box(size, color, 0.4)
	bar.material_override = Toys.paint(color, 0.4, 0.8)
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bar)
	return bar


func _make_prize(at: Vector3) -> Prize:
	var prize := Prize.new()
	prize.home = at
	prize.node = Node3D.new()
	prize.node.position = at
	add_child(prize.node)
	prize.toy = Toys.doll(0, DOLL)
	prize.toy.visible = false
	prize.node.add_child(prize.toy)
	for i in BALLOONS[-1]:
		var balloon := Toys.make("machines/balloon", BALLOON)
		balloon.set_instance_shader_parameter("tint", COLORS[(i * 2 + prizes.size()) % COLORS.size()])
		prize.node.add_child(balloon)
		prize.balloons.append(balloon)
		var string := Toys.box(Vector3(0.005, 1.0, 0.005), Color.WHITE)
		string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		prize.node.add_child(string)
		prize.strings.append(string)
	return prize


func _apply_levels() -> void:
	_dart.scale = Vector3.ONE * lerpf(0.9, 1.6, level("dart_size") / 5.0)
	ammo = mini(ammo, dart_total())


func dart_total() -> int:
	return Data.DART_COUNT[level("dart_count")]


## 다트가 닿는 반지름(m).
func reach() -> float:
	return BALLOON * 0.92 + TIP + 0.05 * (boost("dart_size") - 1.0)


func line_speed() -> float:
	return LINE_SPEED * boost("dart_slow")


func reload_time() -> float:
	return TAKE_OUT * boost("dart_reload")


func busy() -> bool:
	return _in_attempt


## 다발 속 풍선의 자리(기계 기준).
func balloon_at(prize: Prize, index: int) -> Vector2:
	var place: Vector2 = BUNCH[BALLOONS[_grade(prize)]][index]
	return Vector2(prize.node.position.x + place.x, prize.node.position.y + place.y - prize.sag)


func _grade(prize: Prize) -> int:
	return Data.DOLLS[prize.doll].grade


## 맞힐 수 있는 인형. 새로 매달리는 중인 인형은 아직 없는 것으로 친다.
func solid() -> Array[Prize]:
	return prizes.filter(func(prize: Prize) -> bool: return prize.doll >= 0 and not prize.falling and prize.pop >= 1.0)


func _step(delta: float) -> void:
	_time += delta
	_restock(delta)
	_reload = maxf(0.0, _reload - delta * Game.rush())
	match state:
		State.SIDE:
			_sweep(0, delta)
			if input_fire and _reload <= 0.0 and _take():
				state = State.HEIGHT
				line.y = AREA.position.y
				_way.y = 1.0
				sound.emit("tick")
		State.HEIGHT:
			_sweep(1, delta)
			if input_fire:
				_throw()
		State.FLY:
			_flight -= delta
			if _flight <= 0.0:
				_land()
	if _in_attempt and ammo == 0 and state == State.SIDE and not prizes.any(func(prize: Prize) -> bool: return prize.falling):
		_settle -= delta
		if _settle <= 0.0:
			_in_attempt = false
			finish_attempt()
	else:
		_settle = 0.25
	_draw(delta)


## 줄이 끝에서 끝까지 오간다. 누르는 순간을 겨루는 놀이라 피버 타임에도 빨라지지 않는다.
func _sweep(axis: int, delta: float) -> void:
	line[axis] += _way[axis] * line_speed() * delta
	if line[axis] <= AREA.position[axis] or line[axis] >= AREA.end[axis]:
		line[axis] = clampf(line[axis], AREA.position[axis], AREA.end[axis])
		_way[axis] = 1.0 if line[axis] <= AREA.position[axis] else -1.0


## 다트를 하나 꺼낸다. 남은 다트가 없으면 돈을 낸다.
func _take() -> bool:
	if ammo > 0:
		return true
	if _in_attempt or not pay():
		return false
	_in_attempt = true
	ammo = dart_total()
	return true


func _throw() -> void:
	state = State.FLY
	_flight = FLIGHT
	ammo -= 1
	_throws = (_throws + 1) % 256
	sound.emit("shoot")


func _land() -> void:
	state = State.SIDE
	_reload = reload_time()
	if mirror:
		return
	var best: Prize = null
	var which := -1
	var nearest := reach()
	for prize in solid():
		for i in BALLOONS[_grade(prize)]:
			if prize.left & 1 << i:
				var gap := balloon_at(prize, i).distance_to(line)
				if gap < nearest:
					nearest = gap
					best = prize
					which = i
	if best == null:
		if played:
			trick("streak_dart", 0)
			_run_of_hits = 0
		sound.emit("clunk")
		impact.emit(Vector3(line.x, line.y, LINE_Z), 0.15, Color("fff3c4"))
		return
	if played:
		_run_of_hits += 1
		trick("streak_dart", _run_of_hits)
	_burst(best, which, 1.0)
	# 함께 터지는 풍선: 가까운 것부터.
	var others: Array[Array] = []
	for prize in solid():
		for i in BALLOONS[_grade(prize)]:
			if prize.left & 1 << i:
				others.append([balloon_at(prize, i).distance_to(line), prize, i])
	others.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for item: Array in others.slice(0, Data.DART_POP[level("dart_pop")]):
		_burst(item[1], item[2], 0.5)


func _burst(prize: Prize, index: int, power: float) -> void:
	var at := balloon_at(prize, index)
	prize.left &= ~(1 << index)
	prize.swing = 1.0
	_pop_at(Vector3(at.x, at.y, DEPTH + 0.06), power, COLORS[(index * 2 + prizes.find(prize)) % COLORS.size()])
	if prize.left == 0:
		prize.falling = true
		prize.fall_speed = 0.0
		prize.fall_y = 0.0


func _pop_at(at: Vector3, power: float, color: Color) -> void:
	sound.emit("balloon_pop")
	impact.emit(at, power, color)


## 빈자리에 새 인형을 매단다.
func _restock(delta: float) -> void:
	_refill_wait -= delta
	if _refill_wait > 0.0:
		return
	for prize in prizes:
		if prize.doll < 0:
			_hang(prize, next_doll())
			prize.pop = 0.0
			_refill_wait = REFILL
			return


func _hang(prize: Prize, doll: int, left := -1) -> void:
	prize.doll = doll
	prize.left = (1 << BALLOONS[_grade(prize)]) - 1 if left < 0 else left
	prize.falling = false
	prize.fall_y = 0.0
	prize.sag = 0.0
	prize.toy.visible = true
	Toys.set_doll(prize.toy, doll)


func refill(instant := false) -> void:
	if not instant:
		return
	for prize in prizes:
		if prize.doll < 0:
			_hang(prize, next_doll())


func _draw(delta: float) -> void:
	for i in prizes.size():
		_draw_prize(prizes[i], i, delta)
	var aiming := played or on_shift or mirror and state != State.SIDE
	_side_bar.visible = aiming and (_reload <= 0.0 or state != State.SIDE)
	_side_bar.position = Vector3(line.x, AREA.get_center().y, LINE_Z)
	_high_bar.visible = aiming and state != State.SIDE
	_high_bar.position = Vector3(AREA.get_center().x, line.y, LINE_Z + 0.004)
	_cross.visible = _high_bar.visible
	_cross.position = Vector3(line.x, line.y, LINE_Z + 0.006)
	# 다트는 겨누는 곳을 따라다니다가 날아가 꽂힌다.
	var start := Vector3(line.x * 0.35 + 0.1, 1.2 + (line.y - 1.2) * 0.2, START_Z)
	if state == State.FLY:
		var t := 1.0 - _flight / FLIGHT
		_dart.position = start.lerp(Vector3(line.x, line.y, DEPTH + 0.1), t) + Vector3(0, sin(t * PI) * 0.05, 0)
		_dart.visible = true
	else:
		_dart.visible = (played or on_shift) and _reload < reload_time() * 0.5
		_dart.position = start
	_dart.look_at_from_position(to_global(_dart.position), to_global(Vector3(line.x, line.y, DEPTH)))


func _draw_prize(prize: Prize, index: int, delta: float) -> void:
	if prize.doll < 0:
		for i in prize.balloons.size():
			prize.balloons[i].visible = false
			prize.strings[i].visible = false
		return
	prize.pop = minf(1.0, prize.pop + delta * 2.2)
	prize.swing = move_toward(prize.swing, 0.0, delta * 0.8)
	var full := BALLOONS[_grade(prize)]
	var count := 0
	for i in full:
		count += int(prize.left & 1 << i > 0)
	# 풍선이 줄어들수록 인형이 아래로 처진다.
	prize.sag = lerpf(prize.sag, 0.055 * (full - count), 1.0 - exp(-delta * 6.0))
	if prize.falling:
		prize.fall_speed += 9.0 * delta
		prize.fall_y -= prize.fall_speed * delta
		if prize.node.position.y + prize.fall_y - STRING - DOLL < FLOOR - 0.35:
			var doll := prize.doll
			prize.falling = false
			prize.doll = -1
			prize.toy.visible = false
			_refill_wait = maxf(_refill_wait, 0.4)
			if not mirror:
				release(doll)
			return
	var grown := ease(prize.pop, 0.35)
	prize.node.position = prize.home + Vector3(sin(_time * 0.9 + index * 1.9) * 0.018, sin(_time * 1.4 + index * 2.3) * 0.014 + (1.0 - grown) * 0.3, 0)
	prize.toy.scale = Vector3.ONE * DOLL * grown
	prize.toy.position = Vector3(0, -STRING - DOLL - prize.sag + prize.fall_y, 0)
	prize.toy.rotation = Vector3(prize.fall_y * 1.2, 0, sin(_time * 7.0) * 0.28 * prize.swing + sin(_time * 1.7 + index) * 0.05)
	var hand := Vector3(0, -STRING - prize.sag, 0)
	for i in prize.balloons.size():
		var shown := i < full and prize.left & 1 << i > 0
		prize.balloons[i].visible = shown
		prize.strings[i].visible = shown
		if not shown:
			continue
		var place: Vector2 = BUNCH[full][i]
		var top := Vector3(place.x, place.y - prize.sag, 0.03 * (i % 2))
		prize.balloons[i].position = top
		prize.balloons[i].scale = Vector3.ONE * BALLOON * grown
		var knot := top - Vector3(0, BALLOON * 1.15, 0)
		var along := knot - hand
		prize.strings[i].position = (knot + hand) / 2.0
		prize.strings[i].scale.y = maxf(0.01, along.length())
		prize.strings[i].rotation.z = -atan2(along.x, along.y)


func dolls_inside() -> Array:
	return prizes.filter(func(prize: Prize) -> bool: return prize.doll >= 0 and not prize.falling).map(func(prize: Prize) -> Array: return [prize.doll, prize.toy])


func _save_state() -> Dictionary:
	return {"ammo": int(_player_round().get("ammo", 0)), "prizes": prizes.map(func(prize: Prize) -> Array:
		return [-1, 0] if prize.falling else [prize.doll, prize.left])}


func _load_state(saved: Dictionary) -> void:
	var list: Array = saved.get("prizes", [])
	for i in mini(list.size(), prizes.size()):
		var doll := int(list[i][0])
		if doll < 0 or doll >= Data.DOLLS.size():
			continue
		var left := int(list[i][1]) & (1 << BALLOONS[Data.DOLLS[doll].grade]) - 1
		_hang(prizes[i], doll, left if left > 0 else -1)
	ammo = clampi(int(saved.get("ammo", 0)), 0, dart_total())
	_in_attempt = ammo > 0


# ------------------------------------------------------------------ 함께하기
func settled() -> bool:
	return state != State.FLY and not prizes.any(func(prize: Prize) -> bool: return prize.falling) and (ammo > 0 or not _in_attempt)


func _round() -> Dictionary:
	return {"ammo": ammo}


func _set_round(saved: Dictionary) -> void:
	ammo = mini(int(saved.get("ammo", 0)), dart_total())
	_in_attempt = ammo > 0
	state = State.SIDE
	_reload = 0.0
	_run_of_hits = 0


func _resume(saved: Dictionary) -> void:
	state = State.SIDE
	_reload = 0.0
	_run_of_hits = 0
	if saved.is_empty():
		return
	for prize in prizes:
		prize.falling = false
		prize.doll = -1
		prize.toy.visible = false
	_load_state(saved)


func hand_over() -> Dictionary:
	_throws = -1
	return super()


func _dropping() -> Array[int]:
	var dolls: Array[int] = []
	for prize in prizes:
		if prize.falling:
			dolls.append(prize.doll)
	return dolls


func _clear_dropping() -> void:
	for prize in prizes:
		if prize.falling:
			prize.falling = false
			prize.doll = -1
			prize.toy.visible = false


func strokes() -> int:
	return maxi(0, _throws) * 2 + int(state == State.HEIGHT)


func shots() -> Array[int]:
	var total := dart_total()
	return [ammo if _in_attempt else total, total]


func _follow(delta: float) -> void:
	_time += delta
	_reload = maxf(0.0, _reload - delta * Game.rush())
	if state == State.FLY:
		_flight -= delta
		if _flight <= 0.0:
			_land()
	super(delta)


func _tool() -> PackedFloat32Array:
	return [line.x, line.y]


func _set_tool(values: PackedFloat32Array) -> void:
	line = Vector2(values[0], values[1])


func _flags() -> int:
	return state


func _read_flags(flags: int) -> void:
	if state != State.FLY and flags != State.FLY:
		state = clampi(flags, State.SIDE, State.HEIGHT) as State


## 던진 횟수와 남은 다트, 인형마다 종류(없으면 255)와 남은 풍선(떨어지는 중이면 255)을 보낸다.
func _write_items(out: StreamPeerBuffer, _full: bool) -> void:
	out.put_u8(maxi(0, _throws))
	out.put_u8(ammo)
	for prize in prizes:
		out.put_u8(prize.doll if prize.doll >= 0 else 255)
		out.put_u8(255 if prize.falling else prize.left)


func _read_items(feed: StreamPeerBuffer) -> void:
	if feed.get_available_bytes() != 2 + prizes.size() * 2:
		return
	var throws := feed.get_u8()
	ammo = feed.get_u8()
	if _throws >= 0 and throws != _throws:
		state = State.FLY
		_flight = FLIGHT
	_throws = throws
	for prize in prizes:
		var doll := feed.get_u8()
		var left := feed.get_u8()
		if doll >= Data.DOLLS.size():
			# 떨어지던 인형은 끝까지 떨어지게 둔다.
			if not prize.falling:
				prize.doll = -1
				prize.toy.visible = false
			continue
		if prize.doll < 0 and left == 255:
			continue
		if prize.doll != doll:
			_hang(prize, doll)
			prize.pop = 0.0
		if left == 255:
			if not prize.falling:
				_show_pops(prize, 0)
				prize.falling = true
				prize.fall_speed = 0.0
				prize.fall_y = 0.0
		else:
			_show_pops(prize, left)


## 따라 보여 주는 기계에서 사라진 풍선을 터뜨린다.
func _show_pops(prize: Prize, left: int) -> void:
	for i in BALLOONS[_grade(prize)]:
		if prize.left & 1 << i and not left & 1 << i:
			var at := balloon_at(prize, i)
			_pop_at(Vector3(at.x, at.y, DEPTH + 0.06), 0.6, COLORS[(i * 2 + prizes.find(prize)) % COLORS.size()])
			prize.swing = 1.0
	prize.left = left


func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 1.95, 3.05)).looking_at(Vector3(0, 1.66, 0))
