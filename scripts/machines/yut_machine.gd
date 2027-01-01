class_name YutMachine
extends Machine
## 윷놀이: 윷을 던져 한 줄로 이어진 55칸을 나아간다. 5칸마다 있는 꽝 칸에 서면 실패하고,
## 그 전에 멈추면 지나온 번호의 인형을 받는다. 뒤로 가는 도(빽도)는 없다.

enum State { READY, THROW, MOVE, LOST, PRIZE }

const SQUARES := 55
const GROUP := 5
const PRIZES := 10
## 상품의 사다리: [등급, 개수]를 값이 싼 것부터 늘어놓았다. 번호마다 서로 다른 칸을 골라, 같은 상품이 두 번 놓이지 않고 뒷 번호일수록 비싸다.
const RUNGS: Array[Vector2i] = [
	Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 1), Vector2i(0, 3), Vector2i(1, 2), Vector2i(2, 1), Vector2i(1, 3), Vector2i(2, 2), Vector2i(3, 1), Vector2i(2, 3),
	Vector2i(3, 2), Vector2i(4, 1), Vector2i(3, 3), Vector2i(4, 2), Vector2i(5, 1), Vector2i(4, 3), Vector2i(5, 2), Vector2i(6, 1), Vector2i(5, 3), Vector2i(6, 2), Vector2i(6, 3),
]
## 번호마다 처음 고르는 사다리의 칸. 마지막 번호에는 그 가게에서 나오는 가장 높은 등급을 놓는다.
const FIRST_RUNG: Array[int] = [1, 3, 4, 5, 7, 8, 9, 10, 11]
## '높은 등급 확률' 1단계마다 상품이 사다리를 한 칸 오를 확률.
const RAISE := 0.36
const RESULTS: Array[String] = ["", "도", "개", "걸", "윷", "모"]
const RESULT_COLORS: Array[Color] = [Color.WHITE, Color("ff9fb0"), Color("e0b98a"), Color("9fcf8f"), Color("ffb84f"), Color("ff7fa5")]
const STICKS := 4

## 계단의 높이와 깊이. 한 층에 15칸씩 놓고 층마다 방향을 바꿔 이어 간다.
const PER_ROW := 15
const ROW_Y: Array[float] = [0.99, 1.27, 1.57, 1.91]
const ROW_Z: Array[float] = [0.2, -0.1, -0.4, -0.68]
const GAP := 0.126
const SLOPE := 0.64
const SIZES: Array[float] = [0.195, 0.205, 0.215, 0.22, 0.225, 0.235, 0.24, 0.245, 0.32, 0.4]
const HORSE := 0.16
const START := Vector3(-0.86, 0.935, 0.44)
const BUTTON := Vector3(0.36, 0.945, 1.06)

const THROW_TIME := 1.0
const HOP_TIME := 0.18
const LOST_TIME := 1.3
const PRIZE_TIME := 1.0
## 단추를 계속 누르고 있으면 말이 멈춘 뒤 이만큼 기다렸다가 다시 던진다.
const HOLD_TIME := 0.45

var state := State.READY
## 말이 서 있는 칸. 0이면 아직 출발하지 않았다.
var at := 0
var playing := false
## 번호마다 놓인 인형과 그 개수. 인형이 비어 있으면 -1.
var prizes: Array[int] = []
var counts: Array[int] = []
## 이번 판에 지워진 꽝의 번호(1~10).
var cleared: Array[int] = []
var shield := 0

## 던진 윷의 배가 보이면 1인 비트 4개와, 지금까지 던진 횟수(0~255에서 돈다).
var _faces := 0b0101
var _throws := 0
var _left := 0
var _taken := 0
var _timer := 0.0
var _refill_wait := 0.0
## 윷을 던진 단추를 아직 놓지 않았는지.
var _holding := false
var _time := 0.0
var _tiles: Array[MeshInstance3D] = []
var _dolls: Array[MeshInstance3D] = []
var _many: Array[Label3D] = []
var _pops: Array[float] = []
var _sticks: Array[MeshInstance3D] = []
var _horse: MeshInstance3D
var _bubble: MeshInstance3D
var _button: MeshInstance3D
var _stop_label: Label3D
var _press := 0.0
var _pop_shield := 0.0
## 아직 상품에 적용하지 않은 '높은 등급 확률'의 단계 수.
var _raises := 0
var _painted := ""


func _build() -> void:
	prizes.resize(PRIZES)
	prizes.fill(-1)
	counts.resize(PRIZES)
	counts.fill(1)
	for square in range(1, SQUARES + 1):
		var tile := Toys.make("machines/yut_tile")
		tile.position = _tile_place(square)
		tile.rotation.x = -SLOPE
		add_child(tile)
		_tiles.append(tile)
		if square % GROUP == 0:
			var bang := Toys.label("꽝", 0.058)
			bang.position = Vector3(0, 0.002, 0.017)
			tile.add_child(bang)
	for number in range(1, PRIZES + 1):
		var doll := Toys.doll(0, SIZES[number - 1])
		doll.visible = false
		add_child(doll)
		_dolls.append(doll)
		_pops.append(1.0)
		var sign_label := Toys.label(str(number), 0.1 + 0.004 * number, Color("fff8ea"), Color("d98a3a"))
		sign_label.position = prize_place(number) + Vector3(-SIZES[number - 1] * 0.55 - 0.055, 0.07, 0.03)
		add_child(sign_label)
		var many := Toys.label("", 0.1 + 0.003 * number, Color("ff6f94"), Color("fffaf4"))
		many.position = prize_place(number) + Vector3(SIZES[number - 1] * 0.5 + 0.035, 0.05, 0.06)
		add_child(many)
		_many.append(many)
	for i in STICKS:
		var stick := Toys.make("machines/yut_stick")
		add_child(stick)
		_sticks.append(stick)
	_horse = Toys.make("machines/yut_horse", HORSE)
	add_child(_horse)
	_bubble = MeshInstance3D.new()
	_bubble.mesh = SphereMesh.new()
	var film := StandardMaterial3D.new()
	film.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	film.albedo_color = Color(0.55, 0.85, 1.0, 0.3)
	film.roughness = 0.1
	film.rim_enabled = true
	film.rim = 1.0
	_bubble.material_override = film
	_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bubble)
	var base := Toys.make("machines/stop_base")
	base.position = BUTTON
	base.rotation.x = 0.24
	add_child(base)
	_button = Toys.make("machines/stop_button")
	base.add_child(_button)
	_stop_label = Toys.label("STOP", 0.085)
	_stop_label.position = Vector3(0, 0.068, 0)
	_stop_label.rotation.x = -PI / 2
	_button.add_child(_stop_label)
	_roll_cleared()
	shield = level("yut_shield")


# ------------------------------------------------------------------ 규칙
static func is_bang(square: int) -> bool:
	return square > 0 and square % GROUP == 0


func is_deadly(square: int) -> bool:
	return is_bang(square) and not cleared.has(square / GROUP)


## 이 칸에서 멈추면 받는 인형의 번호. 첫 꽝을 지나기 전에는 0이다.
static func number_at(square: int) -> int:
	return clampi((square - 1) / GROUP, 0, PRIZES)


func can_stop() -> bool:
	return playing and state == State.READY and number_at(at) > 0 and prizes[number_at(at) - 1] >= 0


## 배가 보이는 윷가락의 수로 나아갈 칸을 정한다. 하나도 없으면 모.
static func steps_of(faces: int) -> int:
	var flat := 0
	for i in STICKS:
		flat += faces >> i & 1
	return flat if flat > 0 else 5


func pace() -> float:
	return boost("yut_speed") * Game.rush()


func busy() -> bool:
	return playing


## 다음 판에 지울 꽝을 미리 정해, 돈을 내기 전에도 볼 수 있게 한다.
func _roll_cleared() -> void:
	var numbers := range(1, PRIZES + 1)
	numbers.shuffle()
	cleared.assign(numbers.slice(0, Data.CLEAR_COUNT[level("yut_clear")]))
	cleared.sort()


func _step(delta: float) -> void:
	_refill_wait -= delta
	if _refill_wait <= 0.0:
		refill()
	_timer += delta * pace()
	_holding = input_hold and (_holding or input_fire)
	match state:
		State.READY:
			if playing and number_at(at) == PRIZES:
				# 마지막 번호에 닿으면 더 갈 곳이 없으므로 바로 받는다.
				if can_stop():
					_take_prize()
			elif input_stop:
				_press = 1.0
				if can_stop():
					_take_prize()
				else:
					sound.emit("clunk")
			elif (input_fire or _holding and playing and _timer >= HOLD_TIME) and (playing or pay()):
				playing = true
				_throw()
		State.THROW:
			if _timer >= THROW_TIME:
				_left = steps_of(_faces)
				message.emit(RESULTS[_left] + ("!" if _left > 3 else ""), RESULT_COLORS[_left])
				sound.emit("cheer" if _left > 3 else "yut_land")
				_enter(State.MOVE)
		State.MOVE:
			if _timer >= HOP_TIME:
				_hop()
		State.LOST:
			if _timer >= LOST_TIME:
				_end_game()
		State.PRIZE:
			if _timer >= PRIZE_TIME:
				var doll := prizes[_taken - 1]
				prizes[_taken - 1] = -1
				_refill_wait = 0.5
				release(doll, counts[_taken - 1])
				_end_game()
	_draw(delta)


func _enter(next: State) -> void:
	state = next
	_timer = 0.0


func _throw() -> void:
	_faces = randi() % (1 << STICKS)
	_throws = (_throws + 1) % 256
	sound.emit("yut_throw")
	_enter(State.THROW)


func _hop() -> void:
	at += 1
	_left -= 1
	_timer = 0.0
	if _left > 0:
		sound.emit("hop")
		return
	if is_deadly(at):
		if shield > 0:
			# 방패가 대신 깨지면서 말을 다음 칸으로 튕겨 보낸다. 마지막 칸에서는 바로 앞 칸으로 돌아온다.
			shield -= 1
			_pop_shield = 1.0
			sound.emit("shield")
			impact.emit(_horse.position + Vector3(0, 0.15, 0), 0.7, Color("9fd3ff"))
			if at < SQUARES:
				_left = 1
				return
			at -= 1
		else:
			sound.emit("bang")
			impact.emit(_horse.position + Vector3(0, 0.1, 0), 0.9, Color("cdbfd8"))
			_enter(State.LOST)
			return
	sound.emit("hop")
	_enter(State.READY)


func _take_prize() -> void:
	_taken = number_at(at)
	trick("far_yut", _taken)
	sound.emit("stop")
	_enter(State.PRIZE)


func _end_game() -> void:
	_reset_game()
	finish_attempt()


func _reset_game() -> void:
	playing = false
	at = 0
	_left = 0
	shield = level("yut_shield")
	_roll_cleared()
	_enter(State.READY)


# ------------------------------------------------------------------ 상품
## 번호에 놓인 상품이 사다리의 몇째 칸인지. 비어 있으면 -1.
func rung(number: int) -> int:
	return RUNGS.find(Vector2i(Data.DOLLS[prizes[number - 1]].grade, counts[number - 1])) if prizes[number - 1] >= 0 else -1


## 번호에 놓인 상품의 가치. 등급의 값에 개수를 곱한다.
func prize_worth(number: int) -> float:
	return Data.worth(prizes[number - 1]) * counts[number - 1] if prizes[number - 1] >= 0 else 0.0


func dolls_inside() -> Array:
	return range(PRIZES).filter(func(i: int) -> bool: return prizes[i] >= 0).map(func(i: int) -> Array: return [prizes[i], _dolls[i]])


## 번호에 놓을 상품을 앞뒤 번호의 사이에서 고른다. 빈 번호가 하나뿐일 때도 적어도 있던 칸은 비어 있다.
func _place_prize(number: int) -> void:
	var top := Data.top_grade(Game.level("shop"))
	var luck := range(Game.level("luck")).filter(func(_step: int) -> bool: return randf() < RAISE).size()
	var goal := 0
	if number == PRIZES:
		goal = RUNGS.find(Vector2i(top, 1 + mini(2, luck / 2)))
	else:
		goal = FIRST_RUNG[number - 1] + luck
	# 가장 귀한 등급은 마지막 번호에만 놓는다.
	var low := RUNGS.find(Vector2i(top, 1)) if number == PRIZES else number - 1
	var high := RUNGS.find(Vector2i(top, 3)) if number == PRIZES else RUNGS.find(Vector2i(top, 1)) - (PRIZES - number)
	for i in PRIZES:
		if i < number - 1:
			low = maxi(low, rung(i + 1) + number - 1 - i)
		elif i > number - 1 and prizes[i] >= 0:
			high = mini(high, rung(i + 1) - (i - number + 1))
	_put(number, clampi(goal, mini(low, high), high))


func _put(number: int, step: int) -> void:
	var picked := RUNGS[step]
	var shiny := prizes[number - 1] >= 0 and Data.is_shiny(prizes[number - 1])
	var doll := Game.doll_of(kind, picked.x)
	prizes[number - 1] = Data.shiny(doll) if shiny else Game.maybe_shiny(doll)
	counts[number - 1] = picked.y


func refill(instant := false) -> void:
	for i in PRIZES:
		if prizes[i] >= 0:
			continue
		_place_prize(i + 1)
		_pops[i] = 1.0 if instant else 0.0
		if not instant:
			_refill_wait = 0.15
			return


## 높은 등급 확률을 사면 이미 놓인 상품도 같은 확률로 사다리를 한 칸 오른다. 뒷 번호부터 올려 자리를 비워 준다.
func _raise_prizes() -> void:
	var top := Data.top_grade(Game.level("shop"))
	for number in range(PRIZES, 0, -1):
		var step := rung(number)
		if step < 0 or state == State.PRIZE and number == _taken or randf() >= RAISE:
			continue
		var next := RUNGS.find(Vector2i(top, mini(3, counts[number - 1] + 1))) if number == PRIZES else step + 1
		if number < PRIZES and next >= (rung(number + 1) if prizes[number] >= 0 else RUNGS.find(Vector2i(top, 1))) or next == step:
			continue
		_put(number, next)
		_pops[number - 1] = 0.0


func _on_upgraded(id: String) -> void:
	if id == "luck":
		_raises += 1
	super(id)


func _concerns(id: String) -> bool:
	return id == "luck" or super(id)


func _apply_levels() -> void:
	if mirror:
		_raises = 0
		return
	while _raises > 0:
		_raises -= 1
		_raise_prizes()
	if playing:
		return
	shield = level("yut_shield")
	if cleared.size() != Data.CLEAR_COUNT[level("yut_clear")]:
		_roll_cleared()


# ------------------------------------------------------------------ 모습
static func _column(square: int) -> int:
	var column := (square - 1) % PER_ROW
	return PER_ROW - 1 - column if (square - 1) / PER_ROW % 2 == 1 else column


## 말이 이 칸에 섰을 때의 자리.
static func square_place(square: int) -> Vector3:
	if square <= 0:
		return START
	var row := (square - 1) / PER_ROW
	return Vector3((_column(square) - (PER_ROW - 1) / 2.0) * GAP, ROW_Y[row] + 0.002, ROW_Z[row] - 0.045)


static func _tile_place(square: int) -> Vector3:
	return square_place(square) + Vector3(0, -0.041, 0.079)


static func prize_place(number: int) -> Vector3:
	var first := square_place(number * GROUP + 1)
	var last := square_place(number * GROUP + 4)
	return (first + last) / 2.0 + Vector3(0, 0, -0.11 if number < 9 else -0.1)


func _draw(delta: float) -> void:
	_time += delta
	_press = move_toward(_press, 0.0, delta * 5.0)
	_pop_shield = move_toward(_pop_shield, 0.0, delta * 3.0)
	_paint_tiles()
	_draw_dolls(delta)
	_draw_sticks()
	_draw_horse()
	var ready := can_stop()
	var beat := 0.5 + 0.5 * sin(_time * 7.0) if ready else 0.0
	_button.position.y = -0.022 * _press
	_button.scale = Vector3.ONE * (1.0 + beat * 0.06)
	_button.set_instance_shader_parameter("glow", 0.15 + beat * 0.45 if ready else 0.0)
	_button.set_instance_shader_parameter("tint", Color.WHITE if ready else Color(0.82, 0.78, 0.84))


## 칸의 색은 말이 움직이거나 꽝이 지워질 때만 다시 칠한다.
func _paint_tiles() -> void:
	var now := "%d %s %d" % [at, cleared, state]
	if now == _painted:
		return
	_painted = now
	for square in range(1, SQUARES + 1):
		var tile := _tiles[square - 1]
		var bang := is_bang(square)
		var open := bang and not is_deadly(square)
		tile.mesh = Toys.mesh("machines/yut_tile_flower" if open else "machines/yut_tile_bang" if bang else "machines/yut_tile")
		if bang:
			(tile.get_child(0) as Label3D).visible = not open
		else:
			var color := Data.GRADE_COLORS[0].lerp(Color("ffd9a0"), 0.7) if number_at(square) == 0 else Color.from_hsv(0.08 + number_at(square) * 0.085, 0.32, 1.0)
			tile.set_instance_shader_parameter("tint", color)
		tile.set_instance_shader_parameter("glow", 0.55 if square == at else (0.12 if square < at else 0.0))
		tile.scale = Vector3.ONE * (1.12 if square == at else 1.0)


func _draw_dolls(delta: float) -> void:
	for i in PRIZES:
		var node := _dolls[i]
		node.visible = prizes[i] >= 0
		if not node.visible:
			_many[i].visible = false
			continue
		Toys.set_doll(node, prizes[i])
		_many[i].text = "×%d" % counts[i] if counts[i] > 1 else ""
		_many[i].visible = not (state == State.PRIZE and i == _taken - 1)
		_pops[i] = minf(1.0, _pops[i] + delta * 3.0)
		var place := prize_place(i + 1)
		var size := SIZES[i] * ease(_pops[i], 0.35)
		node.rotation = Vector3.ZERO
		if state == State.PRIZE and i == _taken - 1:
			# 인형이 자리에서 뛰어내려 출구로 들어간다.
			var part := clampf(_timer / PRIZE_TIME, 0.0, 1.0)
			place = place.lerp(Vector3(-0.66, 0.93, 0.66), smoothstep(0.1, 0.9, part)) + Vector3(0, sin(minf(1.0, part * 1.1) * PI) * 0.35, 0)
			size *= 1.0 - smoothstep(0.88, 1.0, part)
			node.rotation = Vector3(0, part * TAU, 0)
		elif playing and state == State.READY and i == number_at(at) - 1:
			# 지금 멈추면 받는 인형이 폴짝거린다.
			place.y += absf(sin(_time * 5.0)) * 0.03
			node.rotation.z = sin(_time * 5.0) * 0.08
		node.position = place
		node.scale = Vector3.ONE * maxf(0.001, size)


## 0~1 사이의 값. 같은 던지기에서는 언제나 같아, 함께 보는 사람에게도 같은 자리에 떨어진다.
func _scatter(stick: int, salt: int) -> float:
	return fposmod(sin(_throws * 12.9898 + stick * 78.233 + salt * 37.719) * 43758.5453, 1.0)


func _draw_sticks() -> void:
	var part := clampf(_timer / THROW_TIME, 0.0, 1.0) if state == State.THROW else 1.0
	for i in STICKS:
		var rest := Vector3((i - 1.5) * 0.335 + (_scatter(i, 1) - 0.5) * 0.05, 0.965, 0.57 + (_scatter(i, 2) - 0.5) * 0.16)
		var turn := Basis(Vector3.UP, (_scatter(i, 3) - 0.5) * 1.1)
		var roll := 0.0 if _faces >> i & 1 else PI
		# 손에서 떠올라 구르며 떨어지고, 바닥에서 한 번 튄다.
		var fly := clampf(part / 0.72, 0.0, 1.0)
		var hop := clampf((part - 0.72) / 0.28, 0.0, 1.0)
		var from := Vector3((i - 1.5) * 0.06, 1.02, 0.72)
		var spin := (1.0 - fly) * (9.0 + 3.0 * _scatter(i, 4)) + (1.0 - hop) * sin(hop * PI) * 0.4
		var node := _sticks[i]
		node.position = from.lerp(rest, fly) + Vector3(0, 4.0 * fly * (1.0 - fly) * (0.6 + 0.16 * _scatter(i, 5)) + sin(hop * PI) * 0.05, 0)
		node.basis = turn * Basis(Vector3.FORWARD, (1.0 - fly) * (_scatter(i, 6) - 0.5) * 7.0) * Basis(Vector3.RIGHT, roll + spin)


func _draw_horse() -> void:
	var here := square_place(at)
	var size := HORSE
	var lean := Vector3.ZERO
	if state == State.MOVE:
		var part := clampf(_timer / HOP_TIME, 0.0, 1.0)
		var next := square_place(mini(at + 1, SQUARES))
		here = here.lerp(next, part) + Vector3(0, sin(part * PI) * (0.09 + maxf(0.0, next.y - here.y) * 0.5), 0)
		lean.z = sin(part * PI) * 0.2 * signf(here.x - next.x)
	elif state == State.LOST:
		# 몸을 떨다가 빙글 돌며 아래로 떨어진다.
		var part := clampf(_timer / LOST_TIME, 0.0, 1.0)
		var fall := clampf((part - 0.55) / 0.45, 0.0, 1.0)
		here += Vector3(sin(_time * 60.0) * 0.006 * (1.0 - fall), 0.12 * sin(fall * PI) - fall * fall * 0.5, 0.25 * fall)
		lean = Vector3(fall * 5.0, 0, 0)
		size *= 1.0 - smoothstep(0.7, 1.0, fall)
	elif state == State.PRIZE:
		here.y += absf(sin(_time * 9.0)) * 0.07
	else:
		here.y += absf(sin(_time * 3.0)) * 0.006
	_horse.mesh = Toys.mesh("machines/yut_horse_sad" if state == State.LOST else "machines/yut_horse")
	_horse.position = here
	_horse.rotation = lean
	_horse.scale = Vector3.ONE * maxf(0.001, size)
	_bubble.visible = shield > 0 or _pop_shield > 0.0
	_bubble.position = here + Vector3(0, HORSE * 0.5, 0)
	_bubble.scale = Vector3.ONE * (0.2 + 0.006 * sin(_time * 4.0) + (0.25 * (1.0 - _pop_shield) if _pop_shield > 0.0 and shield == 0 else 0.0))
	_bubble.transparency = 1.0 - _pop_shield if _pop_shield > 0.0 and shield == 0 else 0.0


## STOP 단추를 눌렀으면 멈추고, 다른 곳을 눌렀으면 윷을 던진다.
func click(origin: Vector3, direction: Vector3) -> void:
	var from := to_local(origin)
	var along := (global_basis.inverse() * direction).normalized()
	var spot := BUTTON + Vector3(0, 0.05, 0)
	var nearest := from + along * maxf(0.0, (spot - from).dot(along))
	if nearest.distance_to(spot) < 0.14:
		input_stop = true
	else:
		input_fire = true


func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 2.2, 3.2)).looking_at(Vector3(0, 1.4, 0))


# ------------------------------------------------------------------ 저장과 함께하기
## 움직이는 중이면 끝까지 움직인 결과를 적는다.
func _save_state() -> Dictionary:
	if on_shift:
		var saved := {"prizes": prizes.duplicate(), "counts": counts.duplicate(), "at": 0, "playing": false, "cleared": cleared.duplicate(), "shield": level("yut_shield"), "faces": _faces}
		saved.merge(_kept, true)
		saved.erase("wins")
		return saved
	var place := at
	var guard := shield
	var on := playing
	if state == State.THROW:
		place += steps_of(_faces)
	elif state == State.MOVE:
		place += _left
	if state == State.LOST:
		on = false
	elif is_deadly(place):
		on = on and guard > 0
		place += 1 if place < SQUARES else -1
		guard -= 1
	if not on:
		return {"prizes": prizes.duplicate(), "counts": counts.duplicate(), "at": 0, "playing": false, "cleared": cleared.duplicate(), "shield": level("yut_shield"), "faces": _faces}
	return {"prizes": prizes.duplicate(), "counts": counts.duplicate(), "at": place, "playing": true, "cleared": cleared.duplicate(), "shield": guard, "faces": _faces}


func _load_state(data: Dictionary) -> void:
	var saved: Array = data.get("prizes", [])
	var saved_counts: Array = data.get("counts", [])
	var top := Data.top_grade(Game.level("shop"))
	var before := -1
	for i in mini(saved.size(), PRIZES):
		var doll := int(saved[i])
		prizes[i] = doll if doll >= 0 and doll < Data.GIFT and Data.DOLLS[doll].kind == kind else -1
		counts[i] = clampi(int(saved_counts[i]), 1, 3) if i < saved_counts.size() else 1
		if prizes[i] < 0:
			continue
		# 앞 번호와 겹치거나 순서가 어긋난 상품은 새로 놓는다. 가게를 옮겨 더 높은 등급이 열리면 마지막 상품도 새로 놓는다.
		var step := rung(i + 1)
		if step <= maxi(before, i - 1) or (int(Data.DOLLS[doll].grade) == top) != (i == PRIZES - 1):
			prizes[i] = -1
		else:
			before = step
	at = clampi(int(data.get("at", 0)), 0, SQUARES - 1)
	playing = bool(data.get("playing", false)) and at > 0
	if not playing:
		at = 0
	_faces = int(data.get("faces", _faces)) & 15
	shield = clampi(int(data.get("shield", shield)), 0, Data.upgrade("yut_shield").max)
	var numbers: Array[int] = []
	for number: Variant in data.get("cleared", []):
		if int(number) >= 1 and int(number) <= PRIZES and not numbers.has(int(number)):
			numbers.append(int(number))
	cleared = numbers
	if is_deadly(at) or (not playing and cleared.size() != Data.CLEAR_COUNT[level("yut_clear")]):
		_reset_game()


## 말이 멈춰 있으면 판이 끝나지 않았어도 다음 사람이 이어서 할 수 있다.
func settled() -> bool:
	return state == State.READY


func _resume(data: Dictionary) -> void:
	_left = 0
	_enter(State.READY)
	if not data.is_empty():
		_load_state(data)
	elif is_deadly(at):
		_reset_game()


func _dropping() -> Array[int]:
	var dolls: Array[int] = []
	if state == State.PRIZE:
		for i in counts[_taken - 1]:
			dolls.append(prizes[_taken - 1])
	return dolls


func _clear_dropping() -> void:
	if state == State.PRIZE:
		prizes[_taken - 1] = -1
		_reset_game()


func _round() -> Dictionary:
	return {"at": at, "playing": true, "cleared": cleared.duplicate(), "shield": shield} if playing else {}


func _set_round(saved: Dictionary) -> void:
	_reset_game()
	if saved.get("playing", false):
		playing = true
		at = saved.at
		cleared.assign(saved.cleared)
		shield = saved.shield


## 점원은 두 손으로 윷을 던져 올리고, 멈출 때는 단추를 누른다.
func grips() -> Array[Vector3]:
	var up := sin(clampf(_timer / THROW_TIME * 2.2, 0.0, 1.0) * PI) if state == State.THROW else 0.0
	return [Vector3(-0.06, 1.02 + 0.42 * up, 1.1 - 0.1 * up), BUTTON + Vector3(0.0, 0.07 - 0.03 * _press + 0.42 * up, 0.0)]


func strokes() -> int:
	return _throws


func write_net(_full: bool) -> PackedByteArray:
	var out := StreamPeerBuffer.new()
	for value: int in [state, at, _left, _faces, _throws, shield, _taken, 1 if playing else 0]:
		out.put_u8(value)
	var mask := 0
	for number in cleared:
		mask |= 1 << number
	out.put_u16(mask)
	for i in PRIZES:
		out.put_u8(prizes[i] if prizes[i] >= 0 else 255)
		out.put_u8(counts[i])
	return out.data_array


func read_net(data: PackedByteArray) -> void:
	if data.size() != 10 + PRIZES * 2:
		return
	var feed := StreamPeerBuffer.new()
	feed.data_array = data
	var next := mini(feed.get_u8(), State.PRIZE) as State
	var place := mini(feed.get_u8(), SQUARES)
	if next != state or place != at:
		# 같은 움직임의 이어지는 장면이 아니면 처음부터 보여 준다.
		_enter(next)
	at = place
	_left = feed.get_u8()
	_faces = feed.get_u8() & 15
	_throws = feed.get_u8()
	var guard := mini(feed.get_u8(), Data.upgrade("yut_shield").max)
	if guard < shield and next == State.MOVE:
		_pop_shield = 1.0
	shield = guard
	_taken = clampi(feed.get_u8(), 1, PRIZES)
	playing = feed.get_u8() > 0
	var mask := feed.get_u16()
	cleared.clear()
	for number in range(1, PRIZES + 1):
		if mask & 1 << number:
			cleared.append(number)
	for i in PRIZES:
		var doll := feed.get_u8()
		doll = doll if doll < Data.DOLLS.size() else -1
		if doll >= 0 and prizes[i] != doll:
			_pops[i] = 0.0
		prizes[i] = doll
		counts[i] = clampi(feed.get_u8(), 1, 3)


func _follow(delta: float) -> void:
	_timer += delta * pace()
	_draw(delta)
