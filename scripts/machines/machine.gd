class_name Machine
extends Node3D
## 모든 기계의 공통 부분: 몸통, 입력, 동전, 인형 배출구.
## 사람과 인형 점원(MachineBot이 대신 생각한다)은 모두 input_* 값만 바꿔 기계를 조작한다.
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

const TRAY_AT := Vector3(-0.66, 0.24, 1.13)
const TRAY_SHOWN := 5
## 기계 안 공간(미터)
const LEFT := -1.0
const RIGHT := 1.0
const BACK := -0.9
const FRONT := 0.8
const FLOOR := 0.92
## 조작판의 단추.
const BUTTON_AT := Vector3(0.55, 0.99, 1.1)
## 레버의 손잡이(레버 모델 기준).
const STICK_TOP := Vector3(0, 0.25, 0)
## 응원을 받은 점원이 다시 뽑기까지 걸리는 시간(초)과, 자리에 와서 숨을 고르는 시간(초).
const CHEER_REST := 0.5
const SETTLE_IN := 1.0
## 피버 타임에 손으로 움직이는 레버와 봉은 이보다(m/s) 빨라지지 않는다.
const HAND_LIMIT := 1.4
## 1초에 모습을 보내는 횟수.
const NET_RATE := 15.0
## 인형마다 붙이는 번호의 개수. 보내는 쪽과 받는 쪽이 같은 인형을 같은 번호로 부른다.
const SLOTS := 128

var kind := ""
var key := ""
var played := false
var free_play := false
## 다른 사람의 게임에서 움직이는 기계를 따라 보여 주기만 하는 중인지.
var mirror := false
## 이 기계를 맡은 인형 점원(고용하기 전에는 없다)과, 지금 점원이 조작하는 중인지.
var clerk: Clerk
var on_shift := false
## 같은 종류의 다른 기계. 점원 한 명이 그 사이를 오가며 맡는다.
var mates: Array[Machine] = []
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
## 1크레딧으로 여러 번 쏘거나 던지는 기계(사격, 다트, 볼링, 농구)에 남은 수.
var ammo := 0
## 돈을 낸 판을 아직 마치지 않았는지와, 다 쏜 뒤 마칠 때까지 남은 시간.
var _in_attempt := false
var _settle := 0.0
## 쏘거나 던지거나 누른 횟수(0~255에서 돈다). 따라 보여 줄 때 -1이면 아직 받지 못했다.
var _strokes := -1
var _tray_nodes: Array[MeshInstance3D] = []
var _tray_label: Label3D
var _bot: MachineBot
var _rest := 0.0
var _cheered := false
## 따라 보여 주는 기계에 점원이 와 있는지. 방 주인이 알려 준다.
var _clerk_here := false
## 점원이 맡기 전에 사람이 하다 만 판. 사람이 다시 잡으면 돌려준다.
var _kept := {}
var _ready_to_run := false
## 이번 판에 쓰는 업그레이드 단계. 판을 하는 동안 산 업그레이드는 그 판을 마친 뒤에 적용한다.
var _levels := {}
var _outdated := false
## 따라 보여 줄 때 지금 모습에서 새로 받은 모습까지 부드럽게 옮겨 간다.
var _tool_from := PackedFloat32Array()
var _tool_to := PackedFloat32Array()
var _tool_time := 1.0
## 번호: [처음 모습, 새 모습, 진행도(0~1)]
var _glides := {}
## 번호마다 마지막으로 보낸 모습. 바뀐 인형만 보내려고 적어 둔다.
var _sent := {}


static func create(kind_name: String) -> Machine:
	var machine: Machine
	if TrialMachine.INFO.has(kind_name):
		machine = TrialMachine.make(kind_name)
	else:
		match kind_name:
			"claw": machine = ClawMachine.new()
			"push": machine = PushMachine.new()
			"dart": machine = DartMachine.new()
			"bowl": machine = BowlMachine.new()
			"clip": machine = ClipMachine.new()
			"gun": machine = GunMachine.new()
			"yut": machine = YutMachine.new()
			_: machine = HoopMachine.new()
	machine.kind = kind_name
	machine.key = kind_name
	# 물리 주기(초당 60번)로 움직이는 부품을 화면 주사율에 맞춰 부드럽게 보여 준다.
	machine.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	return machine


## 기계의 이름과 조작법, 색.
static func info(kind_name: String) -> Dictionary:
	return TrialMachine.INFO[kind_name] if TrialMachine.INFO.has(kind_name) else Data.MACHINES[kind_name]


func _ready() -> void:
	_read_levels()
	var cabinet := Toys.make("tests/cabinet" if self is TrialMachine else "machines/%s_cabinet" % ("pusher" if kind == "push" else kind))
	cabinet.set_instance_shader_parameter("hue", hue)
	add_child(cabinet)
	_build_glass()
	var sign_label := Toys.label(info(kind).name, 0.24)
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
	_tray_label = Toys.label("", 0.16, Color.WHITE, Color("6b5a78"))
	_tray_label.no_depth_test = true
	add_child(_tray_label)
	_build()
	var state: Dictionary = Game.machine_states.get(key, {})
	if not state.is_empty():
		_load_state(state)
	elif not mirror:
		refill(true)
	Game.upgraded.connect(_on_upgraded)
	Game.saving.connect(_store_state)
	Game.tray_changed.connect(func(changed: String) -> void:
		if changed == key:
			update_tray())
	update_tray()
	_hire()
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
	if kind in ["gun", "mole"]:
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


func set_played(value: bool) -> void:
	if value:
		make_way()
	played = value
	clear_input()
	# 직접 조작할 때는 앞 유리를 치워 안이 또렷하게 보이게 한다.
	var glass := get_node_or_null("FrontGlass") as Node3D
	if glass:
		glass.visible = not value


func _physics_process(delta: float) -> void:
	if _outdated and not in_round():
		_adopt_levels()
	if mirror:
		on_shift = clerk != null and _clerk_here and not Net.occupants.has(key)
		_follow(delta)
		return
	if clerk and not on_shift and not in_use() and settled() and _is_clerk_free():
		_start_shift()
	if on_shift:
		_work(delta)
	elif not played:
		clear_input()
	_step(delta)
	input_fire = false
	input_stop = false


# ------------------------------------------------------------------ 업그레이드
## 이번 판에 적용된 이 기계의 업그레이드 단계와 배율.
func level(id: String) -> int:
	return _levels[id]


func boost(id: String) -> float:
	return pow(Data.BOOST[id], _levels[id])


## 돈을 낸 판을 아직 마치지 않았는지. 하다 만 판을 두고 자리를 떠났으면 하는 중으로 치지 않는다.
func in_round() -> bool:
	return busy() and (in_use() or on_shift) or not settled()


func _read_levels() -> void:
	for item in Data.UPGRADES:
		if item.get("kind", "") == kind:
			_levels[item.id] = Game.level(item.id)


func _on_upgraded(id: String) -> void:
	if not _concerns(id):
		return
	_hire()
	_outdated = true
	if not in_round():
		_adopt_levels()


func _concerns(id: String) -> bool:
	return Data.upgrade(id).get("kind", "") == kind


## 그동안 산 업그레이드를 기계에 적용한다.
func _adopt_levels() -> void:
	_outdated = false
	var before := target_count()
	_read_levels()
	if target_count() != before:
		_layout_changed()
		if not mirror:
			refill(true)
	_apply_levels()


# ------------------------------------------------------------------ 인형 점원
## 점원을 고용했으면 조작판 앞에 발판을 놓는다. 추가로 놓은 기계에도 놓아 두고, 점원은 그 가운데 한 곳에만 선다.
func _hire() -> void:
	if clerk or Game.level(kind + "_clerk") == 0:
		return
	clerk = Clerk.create(self)
	add_child(clerk)
	_bot = MachineBot.new(self)
	_bot.spares_gifts = true


## 사람이 쓰고 있는지.
func in_use() -> bool:
	return played or Net.occupants.has(key)


## 점원이 이 기계를 맡으러 올 수 있는지. 추가로 놓은 기계에는 앞 번호의 기계를 모두 사람이 쓸 때 온다.
## 한번 온 점원은 누가 쓰겠다고 할 때까지 그 자리에서 계속 일한다.
func _is_clerk_free() -> bool:
	return mates.all(func(mate: Machine) -> bool: return not mate.on_shift and (key < mate.key or mate.in_use()))


## 아무도 쓰지 않는 기계를 점원이 맡는다. 사람이 하다 만 판은 따로 챙겨 둔다.
func _start_shift() -> void:
	_kept = _round()
	_kept.wins = _attempt_wins
	_set_round({})
	_rest = SETTLE_IN
	_cheered = false
	on_shift = true


## 사람이 기계를 쓰려 하면 점원은 하던 판을 그만두고 비켜 준다. 이미 떨어지던 인형은 점원이 뽑은 것으로 친다.
func make_way() -> void:
	if mirror or not on_shift:
		return
	hand_in()
	_set_round(_kept)
	_attempt_wins = _kept.wins
	_kept = {}
	on_shift = false
	clear_input()


## 한 판을 마치면 쉬었다가 다시 뽑는다.
func _work(delta: float) -> void:
	if busy():
		_rest = Data.clerk_rest(level(kind + "_wait"))
	elif _rest > 0.0:
		if _cheered:
			_rest = minf(_rest, CHEER_REST)
			_cheered = false
		_rest -= delta * Game.rush()
		clear_input()
		return
	_bot.drive(delta)


## 점원을 응원하면 쉬던 점원이 벌떡 일어나 바로 뽑는다. 뽑는 중이었으면 다음 판을 쉬지 않고 이어서 한다.
func cheer() -> void:
	_cheered = true
	if clerk:
		clerk.cheer()


## 저장할 때 적을, 사람이 하다 만 판.
func _player_round() -> Dictionary:
	return _kept if on_shift else _round()


func clear_input() -> void:
	input_move = Vector2.ZERO
	input_fire = false
	input_hold = false
	input_stop = false
	input_aiming = false


## 크레딧이 모자란다고 알린다.
func refuse() -> void:
	message.emit("크레딧이 부족해요!", Color("ff7f8f"))
	sound.emit("deny")


## 1회 비용을 낸다. 낼 돈이 없으면 false.
func pay() -> bool:
	if not free_play and not on_shift and not Game.pay_play():
		refuse()
		return false
	attempts += 1
	_attempt_wins = 0
	attempt_started.emit()
	return true


func finish_attempt() -> void:
	if not on_shift:
		streak = streak + 1 if _attempt_wins > 0 else 0
	attempt_ended.emit(_attempt_wins)


## 남은 것이 없으면 돈을 내고 한 판에 쏠 만큼 채운다. 쏠 것이 없으면 false.
func load_ammo() -> bool:
	if ammo > 0:
		return true
	if _in_attempt or not pay():
		return false
	_in_attempt = true
	ammo = ammo_total()
	return true


## 다 쏜 뒤 기계 안이 잠잠해지면 판을 마친다.
func _settle_attempt(calm: bool, delta: float) -> void:
	if not (_in_attempt and ammo == 0 and calm):
		_settle = 0.25
		return
	_settle -= delta
	if _settle <= 0.0:
		_in_attempt = false
		finish_attempt()


func _restore_ammo(saved: Dictionary, otherwise := 0) -> void:
	ammo = clampi(int(saved.get("ammo", otherwise)), 0, ammo_total())
	_in_attempt = ammo > 0


## 사람이 직접 조작해 해낸 일을 미션에 알린다. value는 이어서 해낸 횟수처럼 그대로 적을 값이다.
func trick(type: String, value := -1) -> void:
	if played and not mirror:
		Net.trick(type, value)


## 밀어내기와 빨래집게에 새 인형이 하나 들어오기까지 걸리는 시간(초).
func stock_time() -> float:
	return Data.STOCK_TIME * boost(kind + "_stock")


## 새로 채울 인형을 고른다. 점원이 하는 동안에는 선물 상자를 넣지 않는다.
func next_doll() -> int:
	return Game.roll_doll(kind) if on_shift else Game.stock_doll(kind, dolls_inside().map(func(pair: Array) -> int: return pair[0]), target_count())


## 인형이 배출구로 나왔다. 선물 상자는 나오면서 열린다. 윷놀이의 상품은 같은 인형이 count개일 수 있다.
func release(doll: int, count := 1) -> void:
	wins += count
	_attempt_wins += count
	var boxed := doll == Data.GIFT
	if boxed:
		doll = Game.open_gift(kind)
		trick("gift")
	won.emit(doll, boxed)
	var copies := Game.doll_copies("" if on_shift else key) * count
	for i in count:
		Net.win(key, doll, on_shift)
	sound.emit("win")
	var info := Data.DOLLS[doll]
	message.emit("%s %s%s!" % [Data.GRADES[info.grade], info.name, " %d개" % copies if copies > 1 else ""], Data.GRADE_COLORS[info.grade])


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
	_tray_label.text = "%d개" % tray.size() if not tray.is_empty() else ""
	# 셋까지는 한 줄로, 그보다 많으면 두 층으로 쌓이므로 그 위에 띄운다.
	_tray_label.position = TRAY_AT + Vector3(0, 0.38 if tray.size() <= 3 else 0.56, 0.02)


func _store_state() -> void:
	if _ready_to_run:
		Game.machine_states[key] = _save_state()


# ------------------------------------------------------------------ 함께하기
## 따라 보여 주던 기계를 넘겨받아 직접 움직인다. state가 비어 있으면 보이던 모습에서 이어 간다.
func take_over(state: Dictionary) -> void:
	mirror = false
	on_shift = false
	_clerk_here = false
	clear_input()
	_glides.clear()
	_tool_time = 1.0
	_resume(state)


## 움직이던 기계의 상태를 돌려주고, 다른 사람이 움직이는 대로 따라 보여 주기 시작한다.
func hand_over() -> Dictionary:
	var state := _save_state()
	mirror = true
	_strokes = -1
	clear_input()
	_glides.clear()
	_tool_time = 1.0
	return state


## 가게를 옮기느라 기계를 치우거나 점원이 비켜 줄 때, 나오던 인형을 마저 뽑은 것으로 친다.
func hand_in() -> void:
	if mirror:
		return
	var dolls := _dropping()
	_clear_dropping()
	for doll in dolls:
		Net.win(key, Game.open_gift(kind) if doll == Data.GIFT else doll, on_shift)


## 다른 사람에게 보낼 모습. 어느 기계든 맨 앞에 점원이 와 있는지를 적고, 그 뒤에 기계의 모습을 적는다.
func net_view(full: bool) -> PackedByteArray:
	var data := PackedByteArray([int(on_shift)])
	data.append_array(write_net(full))
	return data


func show_net_view(data: PackedByteArray) -> void:
	if data.is_empty():
		return
	_clerk_here = data[0] > 0
	read_net(data.slice(1))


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
## 아직 뽑지 않은 인형: [[인형, 모습], ...]
func dolls_inside() -> Array: return []
## 다른 사람에게 넘겨도 될 만큼 움직임이 끝났는지 알려 준다.
func settled() -> bool: return not busy()
## 넘겨받은 상태로 맞춘다.
func _resume(_state: Dictionary) -> void: pass
## 이미 떨어졌지만 아직 출구로 나오지 않은 인형.
func _dropping() -> Array[int]: return []
## 그 인형들을 세지 않고 치운다.
func _clear_dropping() -> void: pass
## 돈을 내고 아직 끝내지 않은 판. 남은 코르크처럼 자리를 떠나도 남아 있는 것만 적는다.
func _round() -> Dictionary: return {"ammo": ammo}
## 하던 판을 바로 그만두고 적어 둔 판으로 바꾼다. 비어 있으면 새 판을 기다린다.
func _set_round(saved: Dictionary) -> void: _restore_ammo(saved)
## 점원이 [왼손, 오른손]을 얹는 자리.
func grips() -> Array[Vector3]: return [Vector3(-0.12, 0.98, 1.12), BUTTON_AT]
## 점원은 이 수가 바뀔 때마다 손을 놀린다.
func strokes() -> int: return _strokes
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
func busy() -> bool: return _in_attempt
## 1회에 쏘거나 던지는 수. 세지 않는 기계는 0이다.
func ammo_total() -> int: return 0
## 마우스로 겨누는 평면(기계 기준). 마우스로 겨누지 않는 기계는 비어 있다.
func aim_plane() -> Plane: return Plane()
## 그 평면 위의 한 점을 겨눈 곳(input_aim)으로 바꾼다.
func _aim_at(spot: Vector3) -> Vector2: return Vector2(spot.x, spot.y)
## 손으로 움직이는 레버와 봉에 흐르는 시간. 피버 타임에는 두 배로 빠르지만, 맞추기 어려울 만큼 빨라지지는 않는다.
static func hand_time(delta: float, speed: float) -> float:
	return delta * clampf(HAND_LIMIT / speed, 1.0, Game.rush())


## 이번 판에 [남은, 전체] 코르크나 공의 수. 세지 않는 기계는 비어 있다.
func shots() -> Array[int]:
	var total := ammo_total()
	if total == 0:
		return []
	return [ammo if _in_attempt else total, total]


func uses_mouse() -> bool:
	return aim_plane() != Plane()


## 화면의 마우스 위치에서 뻗은 선으로 조준한다.
func aim_from_ray(origin: Vector3, direction: Vector3) -> void:
	var spot: Variant = aim_plane().intersects_ray(to_local(origin), global_basis.inverse() * direction)
	if spot != null:
		input_aim = _aim_at(spot)
		input_aiming = true


## 카메라에서 뻗은 선이 기계 안의 한 점을 비켜 가는 거리.
func ray_gap(origin: Vector3, direction: Vector3, spot: Vector3) -> float:
	var from := to_local(origin)
	var along := (global_basis.inverse() * direction).normalized()
	return spot.distance_to(from + along * maxf(0.0, (spot - from).dot(along)))


## 확대해서 보는 동안 화면을 클릭했다. 어디를 눌렀는지 알 수 있게 카메라에서 뻗은 선을 함께 받는다.
func click(_origin: Vector3, _direction: Vector3) -> void:
	input_fire = true


## 확대했을 때의 카메라 위치(기계 기준).
func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 2.1, 3.3)).looking_at(Vector3(0, 1.62, 0))
