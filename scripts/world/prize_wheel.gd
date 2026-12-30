class_name PrizeWheel
extends Node3D
## 행운의 돌림판. 미션을 마칠 때마다 전구가 하나씩 켜지고, 다 켜지면 돌려서 선물을 받는다.
## 어디에 멈출지는 방 주인의 게임이 정하고(Game.spin), 여기서는 그 칸까지 도는 모습을 보여 준다.

const AT := Vector3(-9.1, 0, 6.6)
const HUB := Vector3(0, 1.42, 0.08)
const POINTER := Vector3(0, 2.42, 0.13)
const LAMP := Vector3(0.34, 2.6, 0.05)
const PICTURES := {"star": "ui_star", "gift": "doll_gift", "fever": "up_fever", "lucky": "up_luck", "shiny": "doll_bear_shiny"}
## 판의 가운데에서 그림까지의 거리와 그림의 크기(m).
const PICTURE_AT := 0.59
const PICTURE_SIZE := 0.23
const TURNS := 5
## 이만큼 돌았을 때(0~1) 멈춰 서고, 남은 시간은 두근거리며 기다린다.
const STOPS := 0.93
const NUDGE_SECONDS := 2.6
## 이보다 멀면(m) 소리를 내지 않는다.
const HEAR := 12.0

var _disc: MeshInstance3D
var _pointer: MeshInstance3D
var _lamps: Array[MeshInstance3D] = []
var _on: StandardMaterial3D
var _off: StandardMaterial3D
var _jelly: Jelly
var _spin := {}
var _from := 0.0
var _to := 0.0
var _peg := 0
var _flick := 0.0
var _swing := 0.0
var _wait := 1.0
var _age := 0.0


func _ready() -> void:
	position = AT
	rotation.y = PI
	var stand := Toys.make("machines/wheel_stand")
	add_child(stand)
	_jelly = Jelly.new(stand)
	_disc = Toys.make("machines/wheel_disc")
	_disc.position = HUB
	add_child(_disc)
	_pointer = Toys.make("machines/wheel_pointer")
	_pointer.position = POINTER
	add_child(_pointer)
	# 빛을 등지고 서 있으므로 스스로 조금 밝게 한다.
	for part: MeshInstance3D in [stand, _disc, _pointer]:
		part.set_instance_shader_parameter("glow", 0.3)
	_on = Toys.paint(Color("ffd95a"), 0.3, 1.1)
	_off = Toys.paint(Color("d8d0e6"), 0.4)
	for i in Data.WHEEL_LAMPS:
		var lamp := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.085
		ball.height = 0.17
		lamp.mesh = ball
		lamp.position = Vector3((i - (Data.WHEEL_LAMPS - 1) / 2.0) * LAMP.x, LAMP.y, LAMP.z)
		add_child(lamp)
		_lamps.append(lamp)
	var start := 0
	for slot in Data.WHEEL:
		_draw_slot(slot, (start + slot[1] / 2.0) / Game.wheel_pegs() * TAU)
		start += int(slot[1])
	var body := StaticBody3D.new()
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = Vector3(1.8, 2.8, 0.8)
	shape.shape = form
	shape.position = Vector3(0, 1.4, -0.1)
	body.add_child(shape)
	add_child(body)


## 칸에 선물 그림을 그린다. angle은 맨 위에서 시계 방향으로 잰 각도다.
func _draw_slot(slot: Array, angle: float) -> void:
	var holder := Node3D.new()
	holder.rotation.z = -angle
	_disc.add_child(holder)
	if slot[0] == "again":
		var text := Toys.label("한 번\n더!", 0.125, Color("e0668a"), Color.WHITE)
		text.position = Vector3(0, PICTURE_AT + 0.03, 0.06)
		holder.add_child(text)
		return
	var many: bool = slot[0] == "star" and slot[2] > 1.0
	for spot: Vector3 in [Vector3(-0.1, -0.06, 0.055), Vector3(0.1, -0.06, 0.06), Vector3(0, 0.09, 0.065)] if many else [Vector3(0, 0, 0.055)]:
		var picture := Sprite3D.new()
		picture.texture = Ui.texture(PICTURES[slot[0]])
		picture.pixel_size = PICTURE_SIZE * (0.92 if many else 1.0) / picture.texture.get_width()
		picture.position = Vector3(0, PICTURE_AT, 0) + spot
		holder.add_child(picture)


func is_aimed(from: Vector3, way: Vector3) -> bool:
	return Shop.aim_gap(self, AABB(Vector3(-0.95, 0.1, -0.35), Vector3(1.9, 2.8, 0.6)), from, way) < Shop.POKE_REACH


## 손으로 힘껏 돌린다.
func push() -> void:
	_jelly.kick(2.4)
	Sfx.play("throw")


## 아직 돌릴 수 없을 때 건드리면 흔들리기만 한다.
func nudge() -> void:
	_jelly.kick(1.6)
	_swing = 1.0
	Sfx.play("tick")


## 선물이 나왔다.
func celebrate() -> void:
	_jelly.kick(3.0)
	Effects.confetti(get_parent(), to_global(Vector3(0, 2.3, 0.6)), 60)


func _process(delta: float) -> void:
	_age += delta
	_jelly.step(delta)
	_swing = maxf(0.0, _swing - delta * 1.6)
	if Game.spin != _spin:
		_start(Game.spin)
	var turn := _to
	if not _spin.is_empty():
		var done := clampf((1.0 - Game.spin_left / Data.WHEEL_TIME) / STOPS, 0.0, 1.0)
		turn = lerpf(_from, _to, 1.0 - pow(1.0 - done, 3.4))
	_disc.rotation.z = turn + sin(_swing * 14.0) * 0.05 * _swing
	var peg := floori(turn / TAU * Game.wheel_pegs())
	if peg != _peg:
		_peg = peg
		_flick = 1.0
		if _hears():
			Sfx.play("wheel_tick", 0.0, randf_range(0.96, 1.04))
	_flick = move_toward(_flick, 0.0, delta * 7.0)
	_pointer.rotation.z = -0.55 * _flick * _flick
	_light(delta)


func _start(spin: Dictionary) -> void:
	_spin = spin
	_from = fposmod(_to, TAU)
	_to = _from
	if spin.is_empty():
		return
	var pegs := 0.0
	for i in int(spin.slot):
		pegs += Data.WHEEL[i][1]
	var goal: float = (pegs + Data.WHEEL[int(spin.slot)][1] * spin.at) / Game.wheel_pegs() * TAU
	_to = goal - TAU * (TURNS + (1 if goal > _from else 0))
	_peg = floori(_from / TAU * Game.wheel_pegs())


## 켜진 전구를 보여 준다. 돌릴 수 있으면 차례로 깜빡이고 이따금 반짝인다.
func _light(delta: float) -> void:
	var ready_now := Game.can_spin()
	for i in _lamps.size():
		var lit := i < Game.lamps
		if ready_now or not _spin.is_empty():
			lit = int(_age * (9.0 if _spin.is_empty() else 14.0)) % (_lamps.size() + 1) != i
		_lamps[i].material_override = _on if lit else _off
	_wait -= delta
	if ready_now and _wait <= 0.0:
		_wait = NUDGE_SECONDS
		_jelly.kick(1.2)
		_swing = maxf(_swing, 0.7)
		Effects.burst(get_parent(), to_global(Vector3(0, 2.6, 0.2)), Color("ffe28a"), 5, "sparkle", 1.4, 0.12)


func _hears() -> bool:
	var view := get_viewport().get_camera_3d()
	return view != null and view.global_position.distance_to(global_position) < HEAR
