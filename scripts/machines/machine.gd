class_name Machine
extends Node3D
## 네 기계의 공통 부분: 몸통, 입력, 동전, 인형 배출구.
## 사람과 로봇(MachineBot)은 모두 input_* 값만 바꿔 기계를 조작한다.

signal attempt_started
signal attempt_ended(won: int)
signal message(text: String, color: Color)
signal sound(name: String)

## 기계마다 안에 들어가는 인형 수를 늘리는 업그레이드. 빨래집게에는 없다.
const COUNT_UPGRADE := {"claw": "claw_count", "push": "push_lines", "gun": "gun_lines"}
const TRAY_AT := Vector3(-0.66, 0.24, 1.13)
const TRAY_SHOWN := 5
## 기계 안 공간(미터)
const LEFT := -1.0
const RIGHT := 1.0
const BACK := -0.9
const FRONT := 0.8
const FLOOR := 0.92

var kind := ""
var key := ""
var auto := false
var played := false
var free_play := false
## 몸통의 색을 색상환에서 돌리는 정도.
var hue := 0.0

var input_move := Vector2.ZERO
var input_aim := Vector2.ZERO
var input_aiming := false
var input_fire := false

var attempts := 0
var wins := 0
var _attempt_wins := 0
var _tray_nodes: Array[MeshInstance3D] = []
var _tray_label: Label3D
var _bot: MachineBot
var _rest := 0.0
var _ready_to_run := false


static func create(kind_name: String, is_auto: bool) -> Machine:
	var machine: Machine
	match kind_name:
		"claw": machine = ClawMachine.new()
		"push": machine = PushMachine.new()
		"clip": machine = ClipMachine.new()
		_: machine = GunMachine.new()
	machine.kind = kind_name
	machine.auto = is_auto
	machine.key = ("auto_" if is_auto else "") + kind_name
	machine.free_play = is_auto
	# 물리 주기(초당 60번)로 움직이는 부품을 화면 주사율에 맞춰 부드럽게 보여 준다.
	machine.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	return machine


func _ready() -> void:
	var cabinet := Toys.make("machines/%s_cabinet" % {"claw": "claw", "push": "pusher", "clip": "clip", "gun": "gun"}[kind])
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
	_tray_label = Toys.label("", 0.2, Color.WHITE, Color("6b5a78"))
	_tray_label.position = Vector3(-0.66, 0.72, 1.12)
	_tray_label.no_depth_test = true
	add_child(_tray_label)
	if auto:
		var robot := Toys.make("machines/auto_robot", 0.9)
		robot.position = Vector3(0.0, 2.74, -0.2)
		robot.name = "Robot"
		add_child(robot)
		_bot = MachineBot.new(self)
	_build()
	var state: Dictionary = Game.machine_states.get(key, {})
	if not state.is_empty():
		_load_state(state)
	refill(true)
	Game.upgraded.connect(_on_upgraded)
	Game.saving.connect(_store_state)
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


func set_played(value: bool) -> void:
	played = value
	clear_input()
	# 직접 조작할 때는 앞 유리를 치워 안이 또렷하게 보이게 한다.
	var glass := get_node_or_null("FrontGlass") as Node3D
	if glass:
		glass.visible = not value


func _physics_process(delta: float) -> void:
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


func _animate_robot(_delta: float) -> void:
	var robot := get_node_or_null("Robot") as Node3D
	if robot:
		var time := Time.get_ticks_msec() / 1000.0
		robot.rotation.y = sin(time * 1.3) * 0.25
		robot.rotation.z = input_move.x * 0.12
		robot.position.y = 2.74 + absf(sin(time * 3.0)) * 0.03


func clear_input() -> void:
	input_move = Vector2.ZERO
	input_fire = false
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
	attempt_ended.emit(_attempt_wins)


## 인형이 배출구로 나왔다.
func release(doll: int) -> void:
	wins += 1
	_attempt_wins += 1
	Game.win_doll(doll)
	Game.tray(key).append(doll)
	update_tray()
	sound.emit("win")
	var info := Data.DOLLS[doll]
	message.emit("%s %s!" % [Data.GRADES[info.grade], info.name], Data.GRADE_COLORS[info.grade])


func take_from_tray() -> int:
	var tray := Game.tray(key)
	if tray.is_empty():
		return -1
	var doll: int = tray.pop_front()
	update_tray()
	return doll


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
		refill(true)
	_apply_levels()


func _store_state() -> void:
	if _ready_to_run:
		Game.machine_states[key] = _save_state()


# 아래는 기계마다 다르게 만든다.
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


## 확대했을 때의 카메라 위치(기계 기준).
func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 2.1, 3.3)).looking_at(Vector3(0, 1.62, 0))
