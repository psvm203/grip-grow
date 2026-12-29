extends Node3D
## 게임 진행: 가게를 만들고, 주인공과 설비, 카메라, 화면을 연결한다.

enum Mode { TITLE, WALK, MACHINE, DRAWER }

const MACHINE_Z := -6.0
## 왼쪽부터 기계가 놓이는 자리.
const SLOTS := {
	"clip": -7.7, "auto_clip": -4.6, "claw": -1.5, "auto_claw": 1.6,
	"push": 4.7, "auto_push": 7.8, "gun": 10.9, "auto_gun": 14.0,
}
const BELT_PATH: PackedVector3Array = [Vector3(-9.4, 0, -2.95), Vector3(16.0, 0, -2.95), Vector3(16.0, 0, 2.6), Vector3(14.9, 0, 2.6)]
const VIEW_OFFSET := Vector3(0, 6.7, 8.6)
const WITHDRAW_TIME := 1.0

var mode := Mode.TITLE
var player: Player
var hud: Hud
var camera: Camera3D
var world: Node3D
var machines := {}
var stations := {}
var conveyor: Conveyor
var cabinet: DrawerCabinet
var current: Machine

var _environment: WorldEnvironment
var _sun: DirectionalLight3D
var _guide: Node3D
var _pointer: Node3D
var _look := Vector3.ZERO
var _withdraw := 0.0
var _exchange := 0.0
var _sell_wait := 0.0
var _pick_wait := 0.0
var _sold_sum := 0.0
var _sold_wait := 0.0
var _mouse_aim := true
var _last_kind := "claw"
var _hint := ""


func _ready() -> void:
	Game.load_game()
	Sfx.apply_volume()
	_environment = WorldEnvironment.new()
	add_child(_environment)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-56, -34, 0)
	_sun.shadow_enabled = true
	_sun.shadow_blur = 1.8
	_sun.shadow_normal_bias = 2.5
	_sun.shadow_bias = 0.06
	_sun.shadow_opacity = 0.75
	_sun.directional_shadow_max_distance = 42.0
	add_child(_sun)
	camera = Camera3D.new()
	camera.fov = 42.0
	add_child(camera)
	hud = Hud.new()
	add_child(hud)
	build_world()
	hud.start_pressed.connect(start_game)
	hud.leave_pressed.connect(leave)
	hud.window_changed.connect(_update_frozen)
	hud.settings.restart_requested.connect(_restart)
	hud.drawer.closed.connect(leave)
	hud.drawer.cell_changed.connect(func(index: int) -> void: cabinet.select(index))
	Game.upgraded.connect(_on_upgraded)
	if Game.settings.fullscreen and DisplayServer.get_name() != "headless":
		SettingsWindow.apply_fullscreen()
	hud.show_title(FileAccess.file_exists(Game.save_path))
	_update_frozen()
	camera.global_transform = _wanted_view()


func start_game() -> void:
	hud.hide_title()
	mode = Mode.WALK
	_update_frozen()
	Sfx.play_music()


func _restart() -> void:
	hud.transition("새로운 시작!", func() -> void:
		leave()
		if world:
			world.free()
			world = null
		Game.erase_save()
		build_world()
		hud.refresh_all())


# ------------------------------------------------------------------ 가게 만들기
func build_world() -> void:
	if world:
		world.free()
	machines.clear()
	stations.clear()
	conveyor = null
	world = Node3D.new()
	add_child(world)
	var level := Game.level("shop")
	world.add_child(Shop.create(level))
	_apply_light(Shop.THEMES[level])
	_add_station("atm", "machines/atm", "ATM", Vector3(1.4, 2.0, 1.0), Vector3(0, 0, 1.35), 2.55, Vector3(-14.4, 0, 3.7))
	_add_station("exchange", "machines/exchanger", "동전 교환기", Vector3(1.3, 2.0, 0.95), Vector3(0, 0, 1.3), 2.65, Vector3(-14.4, 0, -6.4))
	_add_station("counter", "machines/counter", "판매대", Vector3(2.8, 1.2, 1.2), Vector3(0, 0, 1.45), 2.95, Vector3(13.3, 0, 2.4))
	var drawer := _add_station("drawer", "", "서랍장", Vector3(3.1, 2.4, 0.8), Vector3(0, 0, 1.2), 2.85, Vector3(-11.3, 0, -6.6))
	cabinet = DrawerCabinet.new()
	drawer.add_child(cabinet)
	for kind in Data.KINDS:
		_place_machine(kind)
		_place_machine("auto_" + kind)
	_place_conveyor()
	player = Player.new()
	player.position = Vector3(-11.5, 0, 4.8)
	world.add_child(player)
	_guide = Toys.make("machines/pin_arrow", 2.6)
	(_guide as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(_guide as MeshInstance3D).set_instance_shader_parameter("glow", 0.35)
	world.add_child(_guide)
	# 목적지가 화면 밖에 있을 때 발밑에서 방향을 알려 주는 화살표
	_pointer = Node3D.new()
	var tip := Toys.make("machines/pin_arrow", 1.7)
	tip.rotation.x = -PI / 2
	tip.position = Vector3(0, 0.05, 0.95)
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tip.set_instance_shader_parameter("glow", 0.35)
	_pointer.add_child(tip)
	world.add_child(_pointer)


func _apply_light(theme: Dictionary) -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/sky.gdshader")
	material.set_shader_parameter("top", Color(theme.sky[0]))
	material.set_shader_parameter("horizon", Color(theme.sky[1]))
	material.set_shader_parameter("bottom", Color(theme.sky[2]))
	material.set_shader_parameter("stars", theme.stars)
	sky.sky_material = material
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(theme.sky[1]).lerp(Color.WHITE, 0.55)
	env.ambient_light_energy = theme.ambient
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.ssao_enabled = true
	env.ssao_radius = 0.7
	env.ssao_intensity = 1.6
	env.ssao_light_affect = 0.15
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.04
	_environment.environment = env
	_sun.light_color = Color(theme.sun[0])
	_sun.light_energy = theme.sun[1]


func _add_station(kind: String, model: String, title: String, size: Vector3, pad: Vector3, height: float, at: Vector3) -> Station:
	var station := Station.create(kind, model, title, size, pad, height)
	station.position = at
	world.add_child(station)
	stations[kind] = station
	return station


## 살 수 있는 자리면 기계를, 아니면 빈 자리 안내를 놓는다.
func _place_machine(key: String) -> void:
	var auto := key.begins_with("auto_")
	var kind := key.trim_prefix("auto_")
	var old := world.get_node_or_null("slot_" + key)
	if old:
		old.free()
	var at := Vector3(SLOTS[key], 0, MACHINE_Z)
	var slot: Node3D
	if Game.has_machine(kind) and (not auto or Game.level(key) > 0):
		var station := Station.create(key, "", "", Vector3(2.4, 2.4, 2.1), Vector3(0, 0, 2.05), 3.2)
		station.reach = 0.95
		var machine := Machine.create(kind, auto)
		station.add_child(machine)
		machine.message.connect(_on_machine_message.bind(machine))
		machine.sound.connect(_on_machine_sound.bind(machine))
		machine.attempt_ended.connect(func(_won: int) -> void: pass)
		machines[key] = machine
		stations[key] = station
		slot = station
	else:
		slot = Node3D.new()
		var tile := Toys.box(Vector3(2.4, 0.04, 2.1), Color(1, 1, 1), 0.8)
		(tile.material_override as StandardMaterial3D).albedo_color = Data.MACHINES[kind].color.lightened(0.55)
		slot.add_child(tile)
		var text := "자동 %s\n설치할 자리" % Data.MACHINES[kind].name if Game.has_machine(kind) else "%s\n%s에서 설치" % [("자동 " if auto else "") + Data.MACHINES[kind].name, Data.SHOPS[Data.MACHINES[kind].shop]]
		var post := Toys.box(Vector3(0.09, 0.8, 0.09), Color("fffaf6"))
		post.position = Vector3(0, 0.4, 0.4)
		slot.add_child(post)
		var board := Toys.box(Vector3(2.0, 0.86, 0.09), Data.MACHINES[kind].color.lightened(0.25), 0.7)
		board.position = Vector3(0, 1.1, 0.42)
		board.rotation.x = -0.3
		slot.add_child(board)
		var label := Toys.label(text, 0.27)
		label.position.z = 0.055
		board.add_child(label)
	slot.name = "slot_" + key
	slot.position = at
	world.add_child(slot)


func _place_conveyor() -> void:
	if Game.level("conveyor") == 0 or conveyor:
		return
	conveyor = Conveyor.new()
	world.add_child(conveyor)
	conveyor.setup(BELT_PATH)
	conveyor.arrived.connect(func(doll: int, at: Vector3) -> void: _sell(doll, at))


func _on_upgraded(id: String) -> void:
	if id == "shop":
		var text: String = "%s 이전했어요!" % Data.with_ro(Data.SHOPS[Game.level("shop")])
		hud.close_windows()
		Sfx.play("move_shop")
		hud.transition(text, func() -> void:
			leave()
			build_world()
			Game.save_game()
			hud.refresh_all()
			_announce_shop())
	elif id.begins_with("auto_") and id != "auto_wait":
		_place_machine(id)
		Effects.burst(world, (stations[id] as Node3D).global_position + Vector3(0, 2, 1.2), Color("ffe28a"), 40)
	elif id == "conveyor":
		_place_conveyor()
		conveyor.refresh()
	if player and mode == Mode.WALK:
		Effects.burst(world, player.global_position + Vector3(0, 1.4, 0), Color("ffc2d9"), 20)


func _announce_shop() -> void:
	var level := Game.level("shop")
	for kind in Data.KINDS:
		if int(Data.MACHINES[kind].shop) == level:
			hud.toast("새 기계 %s 설치!" % Data.MACHINES[kind].name, Data.MACHINES[kind].color)
	hud.toast("%s 등급 인형이 나와요" % Data.GRADES[Data.top_grade(level)], Data.GRADE_COLORS[Data.top_grade(level)])


func _on_machine_message(text: String, color: Color, machine: Machine) -> void:
	if machine == current:
		hud.pop_message(text, color)


func _on_machine_sound(sound: String, machine: Machine) -> void:
	if machine == current:
		Sfx.play(sound)
	elif sound == "win" and mode != Mode.TITLE:
		Sfx.play(sound, -14.0)
	if sound == "win":
		var at := machine.to_global(Machine.TRAY_AT + Vector3(0, 0.3, 0.1))
		Effects.burst(world, at, Color("fff0a8"), 14, "sparkle", 2.2)


# ------------------------------------------------------------------ 입력
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen"):
		Game.settings.fullscreen = not Game.settings.fullscreen
		SettingsWindow.apply_fullscreen()
		return
	if mode == Mode.TITLE:
		if event.is_action_pressed("action"):
			start_game()
		return
	if event is InputEventMouseMotion:
		_mouse_aim = true
	if event.is_action_pressed("back"):
		if hud.open_window():
			hud.close_windows()
		elif mode == Mode.WALK:
			hud.open_settings()
		else:
			leave()
		return
	if mode != Mode.DRAWER:
		if event.is_action_pressed("menu_upgrade"):
			hud.open_upgrades()
		elif event.is_action_pressed("menu_album"):
			hud.open_album()
		elif event.is_action_pressed("menu_mission"):
			hud.claim_all()
		elif event.is_action_pressed("menu_settings"):
			hud.open_settings()
	if hud.open_window():
		return
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var press := event.is_action_pressed("action")
	match mode:
		Mode.WALK:
			if click or press or event.is_action_pressed("interact"):
				_interact()
		Mode.MACHINE:
			if event.is_action_pressed("interact") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
				leave()
			elif click or press:
				current.input_fire = true
		Mode.DRAWER:
			if event.is_action_pressed("interact"):
				leave()
			elif click:
				_pick_drawer_cell(event.position)


func _interact() -> void:
	var near := _near_station()
	if near == null:
		return
	if near.kind == "drawer":
		mode = Mode.DRAWER
		hud.drawer.open(0)
		hud.set_play_visible(false)
		Sfx.play("click")
	elif machines.has(near.kind):
		var machine: Machine = machines[near.kind]
		if machine.auto:
			hud.toast("로봇이 알아서 뽑고 있어요", Ui.SOFT)
			return
		current = machine
		current.set_played(true)
		_last_kind = machine.kind
		mode = Mode.MACHINE
		hud.show_machine(machine)
		Sfx.play("click")
	_update_frozen()


func leave() -> void:
	if current:
		current.set_played(false)
		current = null
	if cabinet and mode == Mode.DRAWER:
		cabinet.select(-1)
	hud.drawer.visible = false
	hud.set_play_visible(mode != Mode.TITLE)
	hud.show_machine(null)
	if mode != Mode.TITLE:
		mode = Mode.WALK
	_update_frozen()


func _update_frozen() -> void:
	player.frozen = mode != Mode.WALK or hud.open_window() != null
	player.visible = mode != Mode.MACHINE and mode != Mode.DRAWER


func _pick_drawer_cell(screen: Vector2) -> void:
	var origin := cabinet.to_local(camera.project_ray_origin(screen))
	var way := cabinet.global_basis.inverse() * camera.project_ray_normal(screen)
	var hit := origin + way * ((0.25 - origin.z) / way.z)
	for i in Game.DRAWER_CELLS:
		var at := DrawerCabinet.cell_position(i) + Vector3(0, 0.33, 0)
		if absf(hit.x - at.x) < 0.34 and absf(hit.y - at.y) < 0.34:
			hud.drawer.select(i)
			Sfx.play("click")
			return


# ------------------------------------------------------------------ 진행
func _near_station() -> Station:
	var best: Station = null
	var distance := INF
	for key: String in stations:
		var station: Station = stations[key]
		var gap := station.pad_position().distance_to(player.global_position)
		if station.is_near(player.global_position) and gap < distance:
			best = station
			distance = gap
	return best


func _physics_process(_delta: float) -> void:
	if mode != Mode.MACHINE or current == null:
		return
	var blocked := hud.open_window() != null
	var move := Vector2.ZERO if blocked else Input.get_vector("left", "right", "up", "down")
	current.input_move = move
	if current is GunMachine:
		if move != Vector2.ZERO:
			_mouse_aim = false
		current.input_aiming = false
		if _mouse_aim and not blocked:
			var mouse := get_viewport().get_mouse_position()
			(current as GunMachine).aim_from_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))


func _process(delta: float) -> void:
	_move_camera(delta)
	if mode == Mode.TITLE:
		_guide.visible = false
		_pointer.visible = false
		_feed_conveyor()
		return
	var near := _near_station()
	for key: String in stations:
		(stations[key] as Station).set_active(stations[key] == near)
	_run_atm(near, delta)
	_run_exchanger(near, delta)
	_run_counter(near, delta)
	_run_pickup(near, delta)
	_feed_conveyor()
	_flush_sales(delta)
	_update_guide(near)
	player.lift = Conveyor.HEIGHT if conveyor and _over_belt(player.global_position) else 0.0
	if current:
		hud.update_machine(current)


func _over_belt(at: Vector3) -> bool:
	return at.x > -9.6 and absf(at.z + 2.95) < 0.42 or at.x > 15.6 and at.z > -3.3 and at.z < 2.9


func _run_atm(near: Station, delta: float) -> void:
	var atm: Station = stations.atm
	if near != atm or Game.bill > 0 or Game.level("card") > 0:
		_withdraw = 0.0
		atm.progress(-1.0)
		atm.say("신용카드 사용 중" if Game.level("card") > 0 else ("동전으로 바꿔 오세요" if near == atm else ""))
		return
	_withdraw += delta / WITHDRAW_TIME
	atm.say("%s 인출 중" % Data.money(Data.ATM_BILL[Game.level("atm")]))
	atm.progress(_withdraw)
	if _withdraw >= 1.0:
		_withdraw = 0.0
		Game.withdraw()
		Sfx.play("cash")
		Effects.float_text(world, player.global_position + Vector3(0, 1.8, 0), "+%s" % Data.money(Game.bill), Color("b5ebcb"))


func _run_exchanger(near: Station, delta: float) -> void:
	var box: Station = stations.exchange
	if near != box or Game.bill <= 0:
		_exchange = 0.0
		box.progress(-1.0)
		box.say("신용카드 사용 중" if Game.level("card") > 0 else ("ATM에서 돈을 찾아 오세요" if near == box and Game.coins < Data.PLAY_COST else ""))
		return
	_exchange += Data.EXCHANGE_RATE[Game.level("exchange")] * delta
	while _exchange >= 1.0 and Game.exchange_coin():
		_exchange -= 1.0
		Sfx.play("coin")
	var full := float(Data.ATM_BILL[Game.level("atm")])
	box.say("동전 %s원" % Data.comma(Game.coins))
	box.progress(clampf(1.0 - Game.bill / full, 0.0, 1.0))


func _run_counter(near: Station, delta: float) -> void:
	_sell_wait -= delta
	var counter: Station = stations.counter
	if near != counter or Game.bag.is_empty() or _sell_wait > 0.0:
		return
	_sell_wait = clampf(1.4 / Game.bag.size(), 0.05, 0.22)
	var from := player.global_position + Vector3(0, 1.1, 0)
	var doll: int = Game.bag[-1]
	Game.sell_from_bag()
	_sold_sum += Game.doll_price(doll)
	Sfx.play("sell")
	Effects.fly_doll(world, doll, from, counter.global_position + Vector3(randf_range(-0.7, 0.3), 1.1, 0), 0.35)


func _sell(doll: int, _at: Vector3) -> void:
	_sold_sum += Game.sell(doll)
	if mode != Mode.MACHINE:
		Sfx.play("sell", -8.0)


## 짧은 시간에 여러 개를 팔면 금액을 합쳐서 보여 준다.
func _flush_sales(delta: float) -> void:
	_sold_wait -= delta
	if _sold_sum <= 0.0 or _sold_wait > 0.0:
		return
	_sold_wait = 0.35
	var at := (stations.counter as Station).global_position + Vector3(randf_range(-0.5, 0.5), 1.7, 0.4)
	Effects.float_text(world, at, "+" + Data.money(_sold_sum), Color("ffe48a"))
	_sold_sum = 0.0


func _run_pickup(near: Station, delta: float) -> void:
	_pick_wait -= delta
	if conveyor or near == null or not machines.has(near.kind) or _pick_wait > 0.0:
		return
	var machine: Machine = machines[near.kind]
	if Game.tray(machine.key).is_empty() or Game.bag.size() >= Game.bag_size():
		return
	_pick_wait = 0.09
	var doll := machine.take_from_tray()
	Game.take_to_bag(doll)
	Sfx.play("pickup")
	if mode == Mode.WALK:
		Effects.fly_doll(world, doll, machine.to_global(Machine.TRAY_AT), player.global_position + Vector3(0, 1.1, 0), 0.22)


func _feed_conveyor() -> void:
	if conveyor == null:
		return
	for key: String in machines:
		var machine: Machine = machines[key]
		if Game.tray(key).is_empty():
			continue
		var at := machine.to_global(Machine.TRAY_AT)
		var entry := conveyor.entry_for(at.x)
		if conveyor.is_free(entry):
			conveyor.put(machine.take_from_tray(), at, entry)


## 다음에 갈 곳을 고르고 화살표와 안내 문구로 알려 준다.
func _next_goal() -> Array:
	var waiting := ""
	if conveyor == null:
		for key: String in machines:
			if not Game.tray(key).is_empty():
				waiting = key
				break
	if Game.bag.size() >= Game.bag_size() or (not Game.bag.is_empty() and waiting.is_empty() and not Game.can_play()):
		return ["counter", "판매대에 인형을 가져가세요"]
	if waiting:
		return [waiting, "기계 앞에서 인형을 챙기세요"]
	if Game.can_play():
		return [_last_kind, "%s 앞에서 클릭하세요" % Data.MACHINES[_last_kind].name]
	if Game.bill > 0:
		return ["exchange", "동전 교환기에서 동전으로 바꾸세요"]
	return ["atm", "ATM에서 돈을 인출하세요"]


func _update_guide(near: Station) -> void:
	var goal := _next_goal()
	var target: Station = stations[goal[0]]
	_guide.visible = Game.settings.guide and mode == Mode.WALK and target != near
	var time := Time.get_ticks_msec() / 1000.0
	_guide.position = target.pad_position() + Vector3(0, 1.0 + sin(time * 4.0) * 0.14, 0)
	_guide.rotation.y = sin(time * 1.6) * 0.5
	var way := target.pad_position() - player.global_position
	_pointer.visible = _guide.visible and way.length() > 3.0
	_pointer.position = player.global_position
	_pointer.rotation.y = atan2(way.x, way.z)
	var hint := ""
	if mode == Mode.WALK and hud.open_window() == null:
		if near and machines.has(near.kind):
			hint = "로봇이 자동으로 뽑고 있어요" if (machines[near.kind] as Machine).auto else "클릭해서 %s 시작" % Data.MACHINES[(machines[near.kind] as Machine).kind].name
		elif near and near.kind == "drawer":
			hint = "클릭해서 서랍장 꾸미기"
		elif Game.settings.guide and Game.level("card") == 0:
			hint = goal[1]
	hud.set_hint(hint)


# ------------------------------------------------------------------ 카메라
func _wanted_view() -> Transform3D:
	if mode == Mode.MACHINE and current:
		return current.global_transform * current.view()
	if mode == Mode.DRAWER:
		var at := cabinet.global_position + Vector3(0.95, 1.55, 3.6)
		return Transform3D(Basis.IDENTITY, at).looking_at(at + Vector3(0, -0.07, -1))
	if mode == Mode.TITLE:
		var time := Time.get_ticks_msec() / 1000.0
		var from := Vector3(-1.5 + sin(time * 0.25) * 1.6, 2.7, 1.9)
		return Transform3D(Basis.IDENTITY, from).looking_at(Vector3(-1.5, 1.75, -6.0))
	var focus := player.global_position
	focus.x = clampf(focus.x, -11.0, 11.6)
	focus.z = clampf(focus.z, -3.2, 3.4)
	return Transform3D(Basis.IDENTITY, focus + VIEW_OFFSET).looking_at(focus + Vector3(0, 1.0, -0.9))


func _move_camera(delta: float) -> void:
	var wanted := _wanted_view()
	var weight := 1.0 - exp(-delta * 7.0)
	camera.global_transform = Transform3D(
		Basis(camera.global_basis.get_rotation_quaternion().slerp(wanted.basis.get_rotation_quaternion(), weight)),
		camera.global_position.lerp(wanted.origin, weight))
	var fov := 42.0 if mode == Mode.WALK or mode == Mode.TITLE else 48.0
	camera.fov = lerpf(camera.fov, fov, weight)
