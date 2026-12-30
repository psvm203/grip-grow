class_name Machine
extends Node3D
## 모든 기계의 공통 부분: 몸통, 입력, 동전, 인형 배출구.
## 사람과 로봇(MachineBot)은 모두 input_* 값만 바꿔 기계를 조작한다.
## 함께할 때는 한 사람의 게임에서만 기계가 실제로 움직이고(조작하는 사람, 아무도 없으면 방 주인),
## 나머지 게임에서는 write_net으로 보낸 모습을 read_net으로 받아 따라 보여 준다(mirror).

signal attempt_started
signal attempt_ended(won: int)
signal message(text: String, color: Color)
signal sound(name: String)
## 무언가에 부딪히거나 맞았다. at은 기계 안의 위치, power는 세기(0~1)다.
signal impact(at: Vector3, power: float, color: Color)
## 인형이 나왔다. 아직 개수를 세기 전에 알린다. boxed는 선물 상자에서 나왔는지 나타낸다.
signal won(doll: int, boxed: bool)
## 한 번도 놓치지 않고 이어서 뽑은 횟수가 STREAK_CHEER 이상이다.
signal streak_reached(count: int)
## 한 번에 여러 개를 뽑았다. 두 번째 인형부터 나올 때마다 알린다.
signal many_won(count: int)

const CABINETS := {"claw": "claw", "push": "pusher", "clip": "clip", "gun": "gun", "yut": "yut", "hoop": "hoop"}
## 안에 들어가는 인형 수를 늘리는 업그레이드. 나머지 기계는 늘 10개다.
const COUNT_UPGRADE := {"claw": "claw_count", "push": "push_lines", "gun": "gun_lines"}
const TRAY_AT := Vector3(-0.66, 0.24, 1.13)
const TRAY_SHOWN := 5
## 기계 안 공간(미터)
const LEFT := -1.0
const RIGHT := 1.0
const BACK := -0.9
const FRONT := 0.8
const FLOOR := 0.92
## 자동 기계의 로봇이 앉은 자리와, 응원을 받으면 뛰어내리는 자리.
const ROBOT_HOME := Vector3(0, 2.74, -0.2)
const ROBOT_STAGE := Vector3(0.12, 1.0, 1.12)
## 응원을 받은 로봇이 다시 뽑기까지 걸리는 시간(초).
const CHEER_REST := 0.5
const CROWN_AT := Vector3(0, 2.97, 0.92)
const CROWN_SIZE := 0.62
## 이만큼 이어서 뽑으면 축하한다.
const STREAK_CHEER := 3
## 1초에 모습을 보내는 횟수.
const NET_RATE := 15.0
## 인형마다 붙이는 번호의 개수. 보내는 쪽과 받는 쪽이 같은 인형을 같은 번호로 부른다.
const SLOTS := 128

var kind := ""
var key := ""
var auto := false
var played := false
var free_play := false
## 다른 사람의 게임에서 움직이는 기계를 따라 보여 주기만 하는 중인지.
var mirror := false
## 몸통의 색을 색상환에서 돌리는 정도.
var hue := 0.0

var input_move := Vector2.ZERO
var input_aim := Vector2.ZERO
var input_aiming := false
var input_fire := false
## 발사 단추를 누르고 있는 동안 참이다. 농구에서 힘을 모을 때 쓴다.
var input_hold := false
## 윷놀이에서 멈추는 단추.
var input_stop := false

var attempts := 0
var wins := 0
## 이어서 성공한 횟수.
var streak := 0
var _attempt_wins := 0
var _hooray := 0.0
var _doze := 0.0
var _tray_nodes: Array[MeshInstance3D] = []
var _tray_label: Label3D
var _crown: MeshInstance3D
var _bot: MachineBot
var _rest := 0.0
var _ready_to_run := false
## 따라 보여 줄 때 지금 모습에서 새로 받은 모습까지 부드럽게 옮겨 간다.
var _tool_from := PackedFloat32Array()
var _tool_to := PackedFloat32Array()
var _tool_time := 1.0
## 번호: [처음 모습, 새 모습, 진행도(0~1)]
var _glides := {}
## 번호마다 마지막으로 보낸 모습. 바뀐 인형만 보내려고 적어 둔다.
var _sent := {}


static func create(kind_name: String, is_auto: bool) -> Machine:
	var machine: Machine
	match kind_name:
		"claw": machine = ClawMachine.new()
		"push": machine = PushMachine.new()
		"clip": machine = ClipMachine.new()
		"gun": machine = GunMachine.new()
		"yut": machine = YutMachine.new()
		_: machine = HoopMachine.new()
	machine.kind = kind_name
	machine.auto = is_auto
	machine.key = ("auto_" if is_auto else "") + kind_name
	machine.free_play = is_auto
	# 물리 주기(초당 60번)로 움직이는 부품을 화면 주사율에 맞춰 부드럽게 보여 준다.
	machine.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	return machine


func _ready() -> void:
	var cabinet := Toys.make("machines/%s_cabinet" % CABINETS[kind])
	cabinet.set_instance_shader_parameter("hue", hue)
	add_child(cabinet)
	_build_glass()
	var sign_label := Toys.label(("자동 " if auto else "") + Data.MACHINES[kind].name, 0.24)
	sign_label.position = Vector3(0, 2.8, 1.04)
	add_child(sign_label)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2.3, 0.35)
	lamp.light_color = Color("fff3ea")
	lamp.light_energy = 0.32
	lamp.omni_range = 2.4
	lamp.omni_attenuation = 0.8
	add_child(lamp)
	add_child(FeverLights.new())
	_tray_label = Toys.label("", 0.2, Color.WHITE, Color("6b5a78"))
	_tray_label.position = Vector3(-0.66, 0.72, 1.12)
	_tray_label.no_depth_test = true
	add_child(_tray_label)
	if auto:
		var robot := Toys.make("machines/auto_robot", 0.9)
		robot.position = ROBOT_HOME
		robot.name = "Robot"
		add_child(robot)
		_bot = MachineBot.new(self)
	_build()
	var state: Dictionary = Game.machine_states.get(key, {})
	if not state.is_empty():
		_load_state(state)
	if not mirror:
		refill(true)
	wear_crown()
	Game.set_reached.connect(func(done: String, _step: int) -> void:
		if done == kind:
			wear_crown(true))
	Game.upgraded.connect(_on_upgraded)
	Game.saving.connect(_store_state)
	Game.tray_changed.connect(func(changed: String) -> void:
		if changed == key:
			update_tray())
	update_tray()
	_ready_to_run = true


func _exit_tree() -> void:
	_store_state()


func _build_glass() -> void:
	for side in [-1.0, 1.0]:
		var pane := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(1.74, 1.54)
		pane.mesh = quad
		pane.material_override = Toys.glass()
		pane.position = Vector3(side * 1.1, 1.69, -0.05)
		pane.rotation.y = PI / 2
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pane)
	if kind == "gun":
		return
	var front := MeshInstance3D.new()
	front.name = "FrontGlass"
	var front_quad := QuadMesh.new()
	front_quad.size = Vector2(2.1, 1.54)
	front.mesh = front_quad
	front.material_override = Toys.glass()
	front.position = Vector3(0, 1.69, 0.87)
	front.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(front)


## 이 기계의 인형을 여러 종류 모으면 간판 위에 왕관을 씌운다.
func wear_crown(fresh := false) -> void:
	var step := Game.set_steps(kind) - 1
	if step < 0:
		return
	if _crown == null:
		_crown = Toys.make(Data.SET_CROWNS[step])
		_crown.position = CROWN_AT
		_crown.rotation.x = 0.12
		_crown.scale = Vector3.ONE * CROWN_SIZE
		add_child(_crown)
	_crown.mesh = Toys.mesh(Data.SET_CROWNS[step])
	if fresh and is_inside_tree():
		var tween := _crown.create_tween()
		tween.tween_property(_crown, "position:y", CROWN_AT.y, 0.6).from(CROWN_AT.y + 1.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(_crown, "scale", Vector3.ONE * CROWN_SIZE, 0.4).from(Vector3.ONE * 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_played(value: bool) -> void:
	played = value
	clear_input()
	# 직접 조작할 때는 앞 유리를 치워 안이 또렷하게 보이게 한다.
	var glass := get_node_or_null("FrontGlass") as Node3D
	if glass:
		glass.visible = not value


func _physics_process(delta: float) -> void:
	if mirror:
		if auto:
			_animate_robot(delta)
		_follow(delta)
		return
	if auto:
		if busy():
			_rest = Data.auto_wait(Game.level(kind + "_wait"))
			_bot.drive(delta)
		elif _rest > 0.0:
			_rest -= delta
			clear_input()
		else:
			_bot.drive(delta)
		_animate_robot(delta)
	elif not played:
		clear_input()
	_step(delta)
	input_fire = false
	input_stop = false


## 로봇을 응원하면 쉬던 로봇이 벌떡 일어나 바로 뽑는다.
func cheer_robot() -> void:
	_hooray = 1.0
	_rest = minf(_rest, CHEER_REST)


## 응원을 받은 로봇의 자리. 지붕에서 조작판으로 뛰어내려 두 번 깡충거리고 돌아간다. t는 0~1.
static func _robot_place(t: float) -> Vector3:
	if t < 0.28 or t > 0.72:
		var way := t / 0.28 if t < 0.5 else (1.0 - t) / 0.28
		return ROBOT_HOME.lerp(ROBOT_STAGE, way) + Vector3(0, sin(way * PI) * 0.75, 0)
	return ROBOT_STAGE + Vector3(0, absf(sin((t - 0.28) / 0.44 * TAU)) * 0.2, 0)


## 쉬는 로봇은 꾸벅꾸벅 졸고, 응원을 받으면 뛰어내려 빙글 돈다.
func _animate_robot(delta: float) -> void:
	var robot := get_node_or_null("Robot") as Node3D
	if robot:
		var time := Time.get_ticks_msec() / 1000.0
		_hooray = maxf(0.0, _hooray - delta / 2.0)
		_doze = move_toward(_doze, 0.0 if busy() or _hooray > 0.0 else 1.0, delta * (0.7 if _hooray <= 0.0 else 5.0))
		var asleep := smoothstep(0.6, 1.0, _doze)
		robot.rotation.y = sin(time * 1.3) * 0.25 * (1.0 - asleep) + smoothstep(0.3, 0.7, 1.0 - _hooray) * TAU
		robot.rotation.x = asleep * (0.24 + 0.07 * sin(time * 1.9))
		robot.rotation.z = input_move.x * 0.12
		robot.position = _robot_place(1.0 - _hooray) + Vector3(0, absf(sin(time * 3.0)) * 0.03 * (1.0 - asleep), 0)


func clear_input() -> void:
	input_move = Vector2.ZERO
	input_fire = false
	input_hold = false
	input_stop = false
	input_aiming = false


## 1회 비용을 낸다. 낼 돈이 없으면 false.
func pay() -> bool:
	if not free_play and not Game.pay_play():
		message.emit("크레딧이 부족해요!", Color("ff7f8f"))
		sound.emit("deny")
		return false
	attempts += 1
	_attempt_wins = 0
	attempt_started.emit()
	return true


func finish_attempt() -> void:
	streak = streak + 1 if _attempt_wins > 0 else 0
	attempt_ended.emit(_attempt_wins)


## 사람이 직접 조작해 해낸 일을 미션에 알린다. value는 이어서 해낸 횟수처럼 그대로 적을 값이다.
func trick(type: String, value := -1) -> void:
	if played and not auto and not mirror:
		Net.trick(type, value)


## 새로 채울 인형을 고른다.
func next_doll() -> int:
	return Game.roll_doll(kind) if auto else Game.stock_doll(kind, dolls_inside().map(func(pair: Array) -> int: return pair[0]), target_count())


## 인형이 배출구로 나왔다. 선물 상자는 나오면서 열린다.
func release(doll: int) -> void:
	wins += 1
	_attempt_wins += 1
	var boxed := doll == Data.GIFT
	if boxed:
		doll = Game.open_gift(kind)
		trick("gift")
	won.emit(doll, boxed)
	_dolls_hop()
	var copies := Game.doll_copies("" if auto else key)
	Net.win(key, doll)
	sound.emit("win")
	var info := Data.DOLLS[doll]
	message.emit("%s %s%s!" % [Data.GRADES[info.grade], info.name, " %d개" % copies if copies > 1 else ""], Data.GRADE_COLORS[info.grade])
	trick("many", _attempt_wins)
	if _attempt_wins == 1:
		trick("streak", streak + 1)
	# 한 번도 놓치지 않고 이어서 뽑으면 축하한다.
	if _attempt_wins == 1 and streak + 1 >= STREAK_CHEER:
		streak_reached.emit(streak + 1)
	if _attempt_wins > 1:
		many_won.emit(_attempt_wins)


## 이어서 뽑을수록, 한 번에 많이 뽑을수록 높아지는 소리의 높이.
func win_pitch() -> float:
	return 1.0 + 0.05 * mini(streak, 8) + 0.07 * mini(maxi(_attempt_wins - 1, 0), 9)


func update_tray() -> void:
	var tray := Game.tray(key)
	while _tray_nodes.size() < mini(tray.size(), TRAY_SHOWN):
		var node := Toys.doll(0, 0.27)
		var i := _tray_nodes.size()
		node.position = TRAY_AT + [Vector3(0, 0, 0), Vector3(-0.2, 0, 0.02), Vector3(0.2, 0, 0.01), Vector3(-0.1, 0.18, -0.03), Vector3(0.11, 0.19, -0.02)][i]
		node.rotation = Vector3(-0.25, [0.0, 0.5, -0.5, 0.2, -0.3][i], 0)
		add_child(node)
		_tray_nodes.append(node)
	for i in _tray_nodes.size():
		_tray_nodes[i].visible = i < tray.size()
		if i < tray.size():
			Toys.set_doll(_tray_nodes[i], tray[i])
	_tray_label.text = "%d개" % tray.size() if tray.size() > TRAY_SHOWN else ""


func _on_upgraded(id: String) -> void:
	if id == COUNT_UPGRADE.get(kind, ""):
		_layout_changed()
		if not mirror:
			refill(true)
	_apply_levels()


func _store_state() -> void:
	if _ready_to_run:
		Game.machine_states[key] = _save_state()


# ------------------------------------------------------------------ 함께하기
## 따라 보여 주던 기계를 넘겨받아 직접 움직인다. state가 비어 있으면 보이던 모습에서 이어 간다.
func take_over(state: Dictionary) -> void:
	mirror = false
	clear_input()
	_glides.clear()
	_tool_time = 1.0
	_resume(state)


## 움직이던 기계의 상태를 돌려주고, 다른 사람이 움직이는 대로 따라 보여 주기 시작한다.
func hand_over() -> Dictionary:
	var state := _save_state()
	mirror = true
	clear_input()
	_glides.clear()
	_tool_time = 1.0
	return state


## 가게를 옮기느라 기계를 치울 때, 나오던 인형을 마저 뽑은 것으로 친다.
func hand_in() -> void:
	if not mirror:
		for doll in _dropping():
			Net.win(key, Game.open_gift(kind) if doll == Data.GIFT else doll)


func write_net(full: bool) -> PackedByteArray:
	var out := StreamPeerBuffer.new()
	out.put_u8(_flags())
	out.put_8(clampi(roundi(input_move.x * 100.0), -100, 100))
	out.put_8(clampi(roundi(input_move.y * 100.0), -100, 100))
	for value in _tool():
		out.put_half(value)
	_write_items(out, full)
	return out.data_array


func read_net(data: PackedByteArray) -> void:
	_tool_from = _tool()
	if data.size() < 3 + _tool_from.size() * 2:
		return
	var feed := StreamPeerBuffer.new()
	feed.data_array = data
	_read_flags(feed.get_u8())
	input_move = Vector2(feed.get_8(), feed.get_8()) / 100.0
	_tool_to = PackedFloat32Array()
	for i in _tool_from.size():
		var value := feed.get_half()
		_tool_to.append(value if is_finite(value) else _tool_from[i])
	_tool_time = 0.0
	_read_items(feed)


## 있는 인형의 번호를 한 비트씩 적고, 그 뒤에 달라진 인형의 모습만 적는다.
func _write_items(out: StreamPeerBuffer, full: bool) -> void:
	var mask := PackedByteArray()
	mask.resize(SLOTS / 8)
	var changed := PackedByteArray()
	var items := _items(full)
	for slot: int in items:
		mask[slot >> 3] |= 1 << (slot & 7)
		var data: PackedByteArray = items[slot]
		if data.is_empty() or (not full and _sent.get(slot) == data):
			continue
		_sent[slot] = data
		changed.append(slot)
		changed.append_array(data)
	out.put_data(mask)
	if not changed.is_empty():
		out.put_data(changed)


func _read_items(feed: StreamPeerBuffer) -> void:
	if feed.get_available_bytes() < SLOTS / 8:
		return
	var mask: PackedByteArray = feed.get_data(SLOTS / 8)[1]
	for slot: int in _slots():
		if not mask[slot >> 3] & 1 << (slot & 7):
			_glides.erase(slot)
			_remove_item(slot)
	while feed.get_available_bytes() > _item_bytes():
		var slot := feed.get_u8()
		var doll := feed.get_u8()
		if slot >= SLOTS or doll >= Data.DOLLS.size():
			return
		_glides[slot] = _read_item(feed, slot, doll) + [0.0]


func _follow(delta: float) -> void:
	# 다음 모습이 조금 늦게 와도 멈칫하지 않게 보내는 간격보다 살짝 길게 움직인다.
	var step := delta * NET_RATE * 0.85
	if _tool_time < 1.0:
		_tool_time = minf(1.0, _tool_time + step)
		var values := _tool_to.duplicate()
		for i in values.size():
			values[i] = lerpf(_tool_from[i], _tool_to[i], _tool_time)
		_set_tool(values)
	for slot: int in _glides.keys():
		var glide: Array = _glides[slot]
		glide[2] = minf(1.0, glide[2] + step)
		_move_item(slot, glide[0], glide[1], glide[2])
		if glide[2] >= 1.0:
			_glides.erase(slot)
	_draw(delta)


## 쓰지 않는 번호 가운데 가장 작은 것.
func _free_slot() -> int:
	var used := _slots()
	for slot in SLOTS:
		if not used.has(slot):
			return slot
	return SLOTS - 1


# 아래는 기계마다 다르게 만든다.
## 친구가 뽑혀 나가면 남은 인형들이 깡충거린다.
func _dolls_hop() -> void: pass
## 아직 뽑지 않은 인형: [[인형, 모습], ...]
func dolls_inside() -> Array: return []
## 다른 사람에게 넘겨도 될 만큼 움직임이 끝났는지 알려 준다.
func settled() -> bool: return not busy()
## 넘겨받은 상태로 맞춘다.
func _resume(_state: Dictionary) -> void: pass
## 이미 떨어졌지만 아직 출구로 나오지 않은 인형.
func _dropping() -> Array[int]: return []
## 기계가 하는 일을 나타내는 숫자(0~255).
func _flags() -> int: return 0
func _read_flags(_flags_now: int) -> void: pass
## 집게나 봉처럼 움직이는 부품의 위치.
func _tool() -> PackedFloat32Array: return []
func _set_tool(_values: PackedFloat32Array) -> void: pass
## 인형의 번호.
func _slots() -> Array: return []
## 번호마다 인형의 모습을 _item_bytes만큼의 바이트로 적는다. 첫 바이트는 인형의 종류다. 멈춰 있으면 비워도 된다.
func _items(_full: bool) -> Dictionary: return {}
func _item_bytes() -> int: return 0
## 받은 모습을 [지금 모습, 새 모습]으로 돌려준다. 처음 보는 인형이면 만든다.
func _read_item(_feed: StreamPeerBuffer, _slot: int, _doll: int) -> Array: return [null, null]
func _move_item(_slot: int, _from: Variant, _to: Variant, _weight: float) -> void: pass
func _remove_item(_slot: int) -> void: pass
func _draw(_delta: float) -> void: pass
## 기계 안에 유지하는 인형 수.
func target_count() -> int: return Data.DOLL_COUNT[0]
func _build() -> void: pass
func _step(_delta: float) -> void: pass
func _apply_levels() -> void: pass
func _layout_changed() -> void: pass
func _save_state() -> Dictionary: return {}
func _load_state(_state: Dictionary) -> void: pass
func refill(_instant := false) -> void: pass
func busy() -> bool: return false
## 마우스로 조준하는 기계인지.
func uses_mouse() -> bool: return false
## 화면의 마우스 위치에서 뻗은 선으로 조준한다.
func aim_from_ray(_origin: Vector3, _direction: Vector3) -> void: pass
## 이번 판에 [남은, 전체] 코르크나 공의 수. 세지 않는 기계는 비어 있다.
func shots() -> Array[int]: return []


## 확대해서 보는 동안 화면을 클릭했다. 어디를 눌렀는지 알 수 있게 카메라에서 뻗은 선을 함께 받는다.
func click(_origin: Vector3, _direction: Vector3) -> void:
	input_fire = true


## 확대했을 때의 카메라 위치(기계 기준).
func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 2.1, 3.3)).looking_at(Vector3(0, 1.62, 0))
