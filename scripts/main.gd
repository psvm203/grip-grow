extends Node3D
## 게임 진행: 가게를 만들고, 주인공과 설비, 카메라, 화면을 연결한다.

enum Mode { TITLE, WALK, MACHINE, DRAWER }

## 기계가 놓이는 자리의 x 좌표. 추가로 설치하는 인형 뽑기는 맞은편 줄에 마주 보게 놓는다.
const BACK_Z := -6.0
const BACK_SLOTS := {
	"clip": -7.7, "auto_clip": -4.6, "claw": -1.5, "auto_claw": 1.6,
	"push": 4.7, "auto_push": 7.8, "gun": 10.9, "auto_gun": 14.0,
}
const FRONT_Z := 6.2
const FRONT_SLOTS := {"claw_2": -1.5, "claw_3": 1.6, "claw_4": -4.6}
const BELT_PATH: PackedVector3Array = [Vector3(-9.4, 0, -2.95), Vector3(16.0, 0, -2.95), Vector3(16.0, 0, 5.8), Vector3(14.9, 0, 5.8)]
const FRONT_BELT_PATH: PackedVector3Array = [Vector3(-6.3, 0, 3.15), Vector3(10.9, 0, 3.15), Vector3(10.9, 0, 5.8), Vector3(11.7, 0, 5.8)]
const WITHDRAW_TIME := 1.0
const EYE := 1.5
const LOOK_SPEED := 0.0022
const LOOK_LIMIT := 1.35

var mode := Mode.TITLE
var player: Player
var hud: Hud
var camera: Camera3D
var world: Node3D
var machines := {}
var stations := {}
var conveyor: Conveyor
var front_conveyor: Conveyor
var cabinet: DrawerCabinet
var current: Machine

var _environment: WorldEnvironment
var _sun: DirectionalLight3D
var look_yaw := 0.0
var look_pitch := 0.0
## 자동 검사처럼 마우스를 가두면 안 되는 상황에서 끈다.
var capture_mouse := true

var _guide: Node3D
var _hands: Hands
var _lift := 0.0
var _view_from := Transform3D.IDENTITY
var _view_fov := 60.0
var _view_blend := 1.0
var _view_time := 1.0
var _withdraw := 0.0
var _exchange := 0.0
var _sell_wait := 0.0
var _pick_wait := 0.0
var _sold_sum := 0.0
var _sold_wait := 0.0
var _mouse_aim := true
var _last_machine := "claw"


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
	# 해를 등진 쪽(맞은편 줄, 왼쪽 벽)이 어둡지 않게 하는 약한 빛
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18, 128, 0)
	fill.light_energy = 0.16
	fill.light_color = Color("fff0f6")
	fill.light_specular = 0.0
	add_child(fill)
	camera = Camera3D.new()
	camera.near = 0.04
	# 카메라는 화면을 그릴 때마다 직접 움직이므로 물리 보간을 끈다.
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	_hands = Hands.new()
	camera.add_child(_hands)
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
	camera.fov = _wanted_fov()


func start_game() -> void:
	hud.hide_title()
	mode = Mode.WALK
	_change_view(1.1)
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
	front_conveyor = null
	_last_machine = "claw"
	world = Node3D.new()
	# 가게의 물건은 화면을 그릴 때마다 움직인다. 물리 주기로 움직이는 기계와 주인공만 따로 보간한다.
	world.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(world)
	var level := Game.level("shop")
	world.add_child(Shop.create(level))
	_apply_light(Shop.THEMES[level])
	_add_station("atm", "machines/atm", "ATM", Vector3(1.4, 2.0, 1.0), Vector3(0, 0, 1.85), 2.3, Vector3(-16.1, 0, 3.4), PI / 2)
	_add_station("exchange", "machines/exchanger", "동전 교환기", Vector3(1.3, 2.0, 0.95), Vector3(0, 0, 1.8), 2.4, Vector3(-14.4, 0, -6.4))
	_add_station("counter", "machines/counter", "판매대", Vector3(2.8, 1.2, 1.2), Vector3(0, 0, 1.6), 2.75, Vector3(13.3, 0, 5.6), PI)
	var drawer := _add_station("drawer", "", "서랍장", Vector3(3.1, 2.4, 0.8), Vector3(0, 0, 1.5), 2.95, Vector3(-11.3, 0, -6.6))
	cabinet = DrawerCabinet.new()
	drawer.add_child(cabinet)
	for key: String in BACK_SLOTS.keys() + FRONT_SLOTS.keys():
		_place_machine(key)
	_place_conveyor()
	player = Player.new()
	player.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	player.position = Vector3(-11.5, 0, 4.8)
	world.add_child(player)
	turn_view(0.8, -0.05)
	_guide = Toys.make("machines/pin_arrow", 2.6)
	(_guide as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(_guide as MeshInstance3D).set_instance_shader_parameter("glow", 0.35)
	world.add_child(_guide)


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
	# 실외에서는 먼 땅이 하늘과 자연스럽게 이어지도록 흐리게 만든다.
	env.fog_enabled = not theme.has("ceiling")
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(theme.sky[1])
	env.fog_depth_begin = 18.0
	env.fog_depth_end = 95.0
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.04
	_environment.environment = env
	_sun.light_color = Color(theme.sun[0])
	_sun.light_energy = theme.sun[1]


func _add_station(kind: String, model: String, title: String, size: Vector3, pad: Vector3, height: float, at: Vector3, turn := 0.0) -> Station:
	var station := Station.create(kind, model, title, size, pad, height)
	station.position = at
	station.rotation.y = turn
	world.add_child(station)
	stations[kind] = station
	return station


static func machine_kind(key: String) -> String:
	return key.trim_prefix("auto_").get_slice("_", 0)


static func _is_installed(key: String) -> bool:
	if key.begins_with("auto_"):
		return Game.level(key) > 0
	return not FRONT_SLOTS.has(key) or int(key.get_slice("_", 1)) <= 1 + Game.level("claw_add")


## 설치한 기계를 놓는다. 살 수 있는 자리에는 안내판을 세우고, 아직 잠긴 자리는 비워 둔다.
func _place_machine(key: String) -> void:
	var kind := machine_kind(key)
	var old := world.get_node_or_null("slot_" + key)
	if old:
		old.free()
	if not Game.has_machine(kind):
		return
	var slot: Node3D
	if _is_installed(key):
		var station := Station.create(key, "", "", Vector3(2.4, 2.4, 2.1), Vector3(0, 0, 2.05), 3.2)
		station.reach = 0.95
		var machine := Machine.create(kind, key.begins_with("auto_"))
		machine.key = key
		station.add_child(machine)
		machine.message.connect(_on_machine_message.bind(machine))
		machine.sound.connect(_on_machine_sound.bind(machine))
		machines[key] = machine
		stations[key] = station
		slot = station
	else:
		slot = Node3D.new()
		var tile := Toys.box(Vector3(2.4, 0.04, 2.1), Data.MACHINES[kind].color.lightened(0.55), 0.8)
		slot.add_child(tile)
		var post := Toys.box(Vector3(0.09, 0.8, 0.09), Color("fffaf6"))
		post.position = Vector3(0, 0.4, 0.4)
		slot.add_child(post)
		var board := Toys.box(Vector3(2.0, 0.86, 0.09), Data.MACHINES[kind].color.lightened(0.25), 0.7)
		board.position = Vector3(0, 1.1, 0.42)
		board.rotation.x = -0.15
		slot.add_child(board)
		var label := Toys.label("%s %s\n설치할 자리" % ["자동" if key.begins_with("auto_") else "추가", Data.MACHINES[kind].name], 0.27)
		label.position.z = 0.055
		board.add_child(label)
	slot.name = "slot_" + key
	var front := FRONT_SLOTS.has(key)
	slot.position = Vector3(FRONT_SLOTS[key], 0, FRONT_Z) if front else Vector3(BACK_SLOTS[key], 0, BACK_Z)
	slot.rotation.y = PI if front else 0.0
	world.add_child(slot)


func _place_conveyor() -> void:
	if Game.level("conveyor") == 0:
		return
	if conveyor == null:
		conveyor = _add_belt(BELT_PATH, "belt")
	if front_conveyor == null and Game.level("claw_add") > 0:
		front_conveyor = _add_belt(FRONT_BELT_PATH, "belt_front")
	for belt: Conveyor in [conveyor, front_conveyor]:
		if belt:
			belt.refresh()


func _add_belt(path: PackedVector3Array, key: String) -> Conveyor:
	var belt := Conveyor.new()
	world.add_child(belt)
	belt.setup(path, key)
	belt.arrived.connect(_sell)
	return belt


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
	elif id == "claw_add":
		_install("claw_%d" % (1 + Game.level("claw_add")))
		_place_conveyor()
	elif id.begins_with("auto_") and id != "auto_wait":
		_install(id)
	elif id == "conveyor":
		_place_conveyor()
	if player and mode == Mode.WALK:
		Effects.burst(world, _ahead(2.0), Color("ffc2d9"), 20)


func _install(key: String) -> void:
	_place_machine(key)
	Effects.burst(world, (stations[key] as Station).to_global(Vector3(0, 2, 1.2)), Color("ffe28a"), 40)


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
		if mode == Mode.WALK and hud.open_window() == null:
			var turn: Vector2 = event.screen_relative * LOOK_SPEED * float(Game.settings.look)
			turn_view(look_yaw - turn.x, look_pitch - turn.y)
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
	if near == null or not _faces(near):
		return
	if near.kind == "drawer":
		mode = Mode.DRAWER
		_change_view()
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
		_last_machine = machine.key
		mode = Mode.MACHINE
		_change_view()
		hud.show_machine(machine)
		Sfx.play("click")
	_update_frozen()


func leave() -> void:
	if mode == Mode.MACHINE or mode == Mode.DRAWER:
		# 보고 있던 기계를 그대로 바라본 채 물러난다.
		turn_view(current.global_rotation.y if current else cabinet.global_rotation.y, -0.12)
		_change_view()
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
	_hands.visible = mode == Mode.WALK
	var walking := mode == Mode.WALK and hud.open_window() == null
	hud.set_crosshair(walking)
	if capture_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if walking else Input.MOUSE_MODE_VISIBLE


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


func turn_view(yaw: float, pitch: float) -> void:
	look_yaw = wrapf(yaw, -PI, PI)
	look_pitch = clampf(pitch, -LOOK_LIMIT, LOOK_LIMIT)
	player.yaw = look_yaw


## 설비 쪽을 바라보고 있는지 알려 준다.
func _faces(station: Station) -> bool:
	var gap := station.global_position - player.global_position
	gap.y = 0.0
	return gap.normalized().dot(-Basis(Vector3.UP, look_yaw).z) > 0.6


## 눈앞 distance미터 지점.
func _ahead(distance: float, drop := 0.1) -> Vector3:
	return player.global_position + Vector3(0, EYE - drop, 0) - Basis(Vector3.UP, look_yaw).z * distance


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
		if _mouse_aim and not blocked and _view_blend >= 1.0:
			var mouse := get_viewport().get_mouse_position()
			(current as GunMachine).aim_from_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))


func _process(delta: float) -> void:
	_move_camera(delta)
	if mode == Mode.TITLE:
		_guide.visible = false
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
	player.lift = Conveyor.HEIGHT if _over_belt(player.global_position) else 0.0
	if current:
		hud.update_machine(current)


func _over_belt(at: Vector3) -> bool:
	return conveyor and conveyor.covers(at) or front_conveyor and front_conveyor.covers(at)


func _run_atm(near: Station, delta: float) -> void:
	var atm: Station = stations.atm
	if near != atm or Game.bill > 0 or Game.level("card") > 0:
		_withdraw = 0.0
		atm.progress = -1.0
		atm.note = "신용카드가 있어서 인출하지 않아도 돼요" if Game.level("card") > 0 else "인출한 돈을 동전으로 바꿔 오세요"
		return
	_withdraw += delta / WITHDRAW_TIME
	atm.note = "%s 인출 중" % Data.won(Data.ATM_BILL[Game.level("atm")])
	atm.progress = _withdraw
	if _withdraw >= 1.0:
		_withdraw = 0.0
		Game.withdraw()
		Sfx.play("cash")
		Effects.float_text(world, _ahead(1.1), "+%s" % Data.won(Game.bill), Color("b5ebcb"), 0.13)


func _run_exchanger(near: Station, delta: float) -> void:
	var box: Station = stations.exchange
	if near != box or Game.bill <= 0:
		_exchange = 0.0
		box.progress = -1.0
		if Game.level("card") > 0:
			box.note = "신용카드가 있어서 바꾸지 않아도 돼요"
		else:
			box.note = "ATM에서 돈을 찾아 오세요" if Game.coins < Data.PLAY_COST else "%s이 있어요" % Data.credit(Game.coins)
		return
	_exchange += Data.EXCHANGE_RATE[Game.level("exchange")] * delta
	while _exchange >= 1.0 and Game.exchange_coin():
		_exchange -= 1.0
		Sfx.play("coin")
	var full := float(Data.ATM_BILL[Game.level("atm")])
	box.note = "%s 교환" % Data.credit(Game.coins)
	box.progress = clampf(1.0 - Game.bill / full, 0.0, 1.0)


func _run_counter(near: Station, delta: float) -> void:
	_sell_wait -= delta
	var counter: Station = stations.counter
	if near != counter or Game.bag.is_empty() or _sell_wait > 0.0:
		return
	_sell_wait = clampf(1.4 / Game.bag.size(), 0.05, 0.22)
	var from := _ahead(0.6, 0.5)
	var doll: int = Game.bag[-1]
	Game.sell_from_bag()
	_sold_sum += Game.doll_price(doll)
	Sfx.play("sell")
	Effects.fly_doll(world, doll, from, counter.to_global(Vector3(randf_range(-0.7, 0.3), 1.1, 0)), 0.35)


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
	var at := (stations.counter as Station).to_global(Vector3(randf_range(-0.2, 0.2), 1.15, 0.3))
	Effects.float_text(world, at, "+" + Data.star(_sold_sum), Color("ffe48a"), 0.2)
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
		Effects.fly_doll(world, doll, machine.to_global(Machine.TRAY_AT), _ahead(0.45, 0.6), 0.22)


func _feed_conveyor() -> void:
	if conveyor == null:
		return
	for key: String in machines:
		var machine: Machine = machines[key]
		if Game.tray(key).is_empty():
			continue
		var at := machine.to_global(Machine.TRAY_AT)
		var belt := front_conveyor if FRONT_SLOTS.has(key) else conveyor
		var entry := belt.entry_for(at.x)
		if belt.is_free(entry):
			belt.put(machine.take_from_tray(), at, entry)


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
		return [_last_machine, "%s 앞에서 클릭하세요" % Data.MACHINES[machine_kind(_last_machine)].name]
	if Game.bill > 0:
		return ["exchange", "동전 교환기에서 크레딧으로 바꾸세요"]
	return ["atm", "ATM에서 돈을 인출하세요"]


func _update_guide(near: Station) -> void:
	var goal := _next_goal()
	var target: Station = stations[goal[0]]
	_guide.visible = Game.settings.guide and mode == Mode.WALK and target != near
	var time := Time.get_ticks_msec() / 1000.0
	_guide.position = target.pad_position() + Vector3(0, 1.0 + sin(time * 4.0) * 0.14, 0)
	_guide.rotation.y = sin(time * 1.6) * 0.5
	var way := Basis(Vector3.UP, -look_yaw) * (target.pad_position() - player.global_position)
	var hint := ""
	var ready := false
	if mode == Mode.WALK and hud.open_window() == null:
		if near and machines.has(near.kind) and _faces(near):
			ready = not (machines[near.kind] as Machine).auto
			hint = "클릭해서 %s 시작" % Data.MACHINES[(machines[near.kind] as Machine).kind].name if ready else "로봇이 자동으로 뽑고 있어요"
		elif near and near.kind == "drawer" and _faces(near):
			ready = true
			hint = "클릭해서 서랍장 꾸미기"
		elif Game.settings.guide and (Game.level("card") == 0 or goal[0] != _last_machine):
			hint = goal[1]
	hud.set_hint(hint, atan2(way.x, -way.z) if _guide.visible and not ready else NAN)
	hud.set_aimed(ready)
	var working := mode == Mode.WALK and near != null and not near.note.is_empty()
	hud.set_work(near.note if working else "", near.progress if working else -1.0)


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
	# 물리 주기 사이의 위치를 써야 걸을 때 화면이 떨리지 않는다.
	var eye := player.get_global_transform_interpolated().origin + Vector3(0, EYE + _lift, 0)
	return Transform3D(Basis.from_euler(Vector3(look_pitch, look_yaw, 0)), eye)


func _wanted_fov() -> float:
	return {Mode.TITLE: 42.0, Mode.WALK: 62.0}.get(mode, 48.0)


## 지금 화면에서 새 시점까지 부드럽게 옮겨 간다.
func _change_view(seconds := 0.45) -> void:
	_view_from = camera.global_transform
	_view_fov = camera.fov
	_view_blend = 0.0
	_view_time = seconds


func _move_camera(delta: float) -> void:
	_lift = lerpf(_lift, player.lift, 1.0 - exp(-delta * 9.0))
	var view := _wanted_view()
	var fov := _wanted_fov()
	if _view_blend < 1.0:
		_view_blend = minf(1.0, _view_blend + delta / _view_time)
		var weight := smoothstep(0.0, 1.0, _view_blend)
		view = _view_from.interpolate_with(view, weight)
		fov = lerpf(_view_fov, fov, weight)
	camera.global_transform = view
	camera.fov = fov
	_hands.sway(delta, player.velocity.length())
