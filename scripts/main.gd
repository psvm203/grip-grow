extends Node3D
## 게임 진행: 가게를 만들고, 주인공과 설비, 카메라, 화면을 연결한다.

enum Mode { TITLE, WALK, MACHINE, DRAWER }

## 기계에서 세게 맞았을 때 화면이 당겨지는 각도(시야각).
const PUNCH := 1.3
## 기계가 놓이는 자리의 x 좌표. 여럿이 플레이할 때 추가로 설치하는 기계는 맞은편 줄에 마주 보게 놓는다.
const BACK_Z := -6.0
const BACK_SLOTS := {
	"clip": -7.7, "auto_clip": -4.6, "claw": -1.5, "auto_claw": 1.6,
	"push": 4.7, "auto_push": 7.8, "gun": 10.9, "auto_gun": 14.0,
	"yut": 17.1, "auto_yut": 20.2, "hoop": 23.3, "auto_hoop": 26.4,
}
const FRONT_Z := 6.2
const FRONT_SLOTS := {"clip_2": -4.95, "claw_2": -2.45, "push_2": 0.05, "gun_2": 2.55, "yut_2": 5.05, "hoop_2": 7.55}
## 이 빠르기(m/s)부터 시야가 넓어지고, 가장 빠를 때 이만큼(도) 넓어진다. LEAN은 옆으로 1m/s 움직일 때 기우는 정도(라디안)다.
const RUSH_FROM := 4.0
const RUSH_FOV := 9.0
const LEAN := 0.0042
## 한 번에 뽑은 개수를 알리는 글자의 자리. 이어서 뽑기를 축하하는 글자와 겹치지 않게 아래에 둔다.
const MANY_AT := Vector3(-0.1, 1.12, 1.0)
## 한 자리에서 이어서 보여 주는 업그레이드 그림의 수.
const MOST_PICTURES := 5
## 추가로 설치한 기계는 처음 기계와 다른 색으로 보여 준다(색상환에서 돌리는 정도).
const HUES := {
	"auto_claw": -0.16, "auto_push": 0.09, "auto_clip": 0.09, "auto_gun": 0.13, "auto_yut": -0.1, "auto_hoop": 0.12,
	"claw_2": 0.16, "push_2": -0.2, "clip_2": 0.34, "gun_2": 0.4, "yut_2": 0.3, "hoop_2": 0.5,
}
const BELT_PATH: PackedVector3Array = [Vector3(-9.4, 0, -2.95), Vector3(16.0, 0, -2.95), Vector3(16.0, 0, 5.8), Vector3(14.9, 0, 5.8)]
const FRONT_BELT_PATH: PackedVector3Array = [Vector3(-6.3, 0, 3.15), Vector3(10.9, 0, 3.15), Vector3(10.9, 0, 5.8), Vector3(11.7, 0, 5.8)]
const COUNTER_AT := Vector3(13.3, 0, 5.6)
## 이보다 오른쪽에 있는 판매대와 벨트의 끝은 가게가 넓어지면 함께 밀려난다.
const RIGHT_SIDE := 10.0
const WITHDRAW_TIME := 1.0
const EYE := 1.5
## 친구를 다시 건드릴 수 있을 때까지의 시간(밀리초).
const WAVE_REST := 450
const LOOK_SPEED := 0.0022
const LOOK_LIMIT := 1.35
const START := Vector3(-11.5, 0, 4.8)
## 함께 시작할 때 서로 겹치지 않게 비켜서는 거리.
const START_GAPS: Array[float] = [0.0, 1.1, -1.1, 2.2]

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
var atm_show: AtmShow
var exchange_show: ExchangeShow
var shop: Shop
var counter_show: CounterShow
var together: Together
var customer: Customer
var balloon: GiftBalloon
var hidden: HiddenDoll
var crowd: Crowd
var showcase: Showcase
var bell: ContestBell
var wheel: PrizeWheel
var _lamps_were := 0
var _contesting := false
var _wide := 0.0
var _lean := 0.0
var _contest_tick := 0
## 창을 연 동안 산 업그레이드.
var _bought: Array[String] = []
## 기계에서 무언가 맞았을 때 화면을 당기는 정도(0~1).
var _punch := 0.0
var _many_text: Label3D
## 마지막으로 친구를 건드린 때(밀리초).
var _waved_at := 0

var _marks: WishMarks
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
## 교환기에 넣은 돈 전체(원). 진행도를 보여 줄 때 쓴다.
var _exchange_total := 0
## 들고 있는 지폐 한 장의 금액.
var _note := 0
var _flying_bill: Bill
## 피버 타임이 시작될 때까지 뽑은 인형 수와, 마지막으로 센 남은 시간(초).
var _fever_from := -1
var _fever_tick := 0
var _sell_wait := 0.0
## 이번에 판매대에 이어서 올려놓은 인형 수.
var _hauled := 0
var _pick_wait := 0.0
var _sold_sum := 0.0
var _sold_wait := 0.0
var _sale_total := 0.0
var _sale_label: Label3D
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
	showcase = Showcase.new()
	camera.add_child(showcase)
	hud = Hud.new()
	add_child(hud)
	together = Together.new(self)
	add_child(together)
	build_world()
	hud.start_pressed.connect(start_game)
	hud.restart_pressed.connect(_restart)
	hud.leave_pressed.connect(leave)
	hud.window_changed.connect(func() -> void:
		_update_frozen()
		if hud.open_window() == null:
			_show_bought())
	hud.settings.restart_requested.connect(_restart)
	hud.drawer.closed.connect(leave)
	hud.drawer.cell_changed.connect(func(index: int) -> void: cabinet.select(index))
	Game.upgraded.connect(_on_upgraded)
	Game.fever_changed.connect(_on_fever)
	Game.order_changed.connect(_on_order)
	Game.balloon_changed.connect(_on_balloon)
	Game.hider_changed.connect(_on_hider)
	Net.found.connect(_on_found)
	Net.popped.connect(_on_popped)
	Game.trophy_won.connect(_on_trophy)
	Game.set_reached.connect(_on_set)
	Game.lucky_changed.connect(_on_lucky)
	Game.contest_changed.connect(_on_contest)
	Game.contest_over.connect(_on_contest_over)
	Game.wheel_changed.connect(_on_wheel)
	Net.wheel_won.connect(_on_wheel_won)
	Net.claimed.connect(_on_claimed)
	Net.entered.connect(_on_entered)
	Net.left.connect(_on_left)
	Net.room_changed.connect(_place_extras)
	if Game.settings.fullscreen and DisplayServer.get_name() != "headless":
		SettingsWindow.apply_fullscreen()
	hud.show_title(FileAccess.file_exists(Game.save_path))
	_update_frozen()
	camera.global_transform = _wanted_view()
	camera.fov = _wanted_fov()


func start_game() -> void:
	Game.started = true
	hud.hide_title()
	mode = Mode.WALK
	_change_view(1.1)
	_update_frozen()
	_play_music()
	if not Game.visiting:
		_welcome_back()


## 가게를 비운 동안 자동 기계가 번 스타를 건넨다.
func _welcome_back() -> void:
	var stars := Game.take_away_income()
	if stars <= 0.0:
		return
	await get_tree().create_timer(1.3).timeout
	if mode == Mode.TITLE:
		return
	Sfx.play("cheer")
	hud.toast("쉬는 동안 로봇이 벌어 두었어요 +%s" % Data.short(stars), Color("d99a1e"), "ui_star", "ui_star")
	_rain_stars(14, _ahead(2.4, -1.6))


## 별이 at 둘레에 쏟아졌다가 하나씩 지갑으로 날아간다.
func _rain_stars(count: int, at: Vector3) -> void:
	for i in count:
		var star := Toys.make("machines/star", 0.2)
		star.set_instance_shader_parameter("glow", 0.25)
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(star)
		star.global_position = at + Vector3(randf_range(-1.1, 1.1), randf_range(0.0, 0.5), randf_range(-1.1, 1.1))
		var tween := star.create_tween()
		tween.tween_interval(i * 0.06)
		tween.tween_property(star, "position:y", 0.9 + randf() * 0.7, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tween.tween_callback(func() -> void:
			Effects.fly(star, counter_show.wallet, 0.45, 0.1, func() -> void:
				star.queue_free()
				Sfx.play("star", 0.0, 1.0 + i * 0.04)
				hud.bump("star"), TAU))


func _play_music() -> void:
	if mode != Mode.TITLE:
		Sfx.play_music("fever" if Game.in_fever() else Data.SHOP_MUSIC[Game.level("shop")])


func _restart() -> void:
	hud.transition("새로운 시작!", func() -> void:
		leave()
		_clear_world()
		Game.erase_save()
		build_world()
		hud.refresh_all()
		if mode == Mode.TITLE:
			start_game())


# ------------------------------------------------------------------ 함께하기
## 친구의 가게에 들어간다. 내 가게는 저장해 두었다가 나올 때 다시 연다.
func _on_entered(data: Dictionary) -> void:
	leave()
	hud.close_windows()
	if Game.started:
		Game.save_game()
	_clear_world()
	Game.visit(data.game)
	Game.players = Net.people.size()
	build_world()
	for key: String in data.belts:
		if belts().has(key):
			(belts()[key] as Conveyor).set_items(data.belts[key])
	hud.refresh_all()
	start_game()
	Net.ask_machines()
	hud.transition("%s 님의 가게에 왔어요!" % Net.name_of(Net.HOST_ID), Callable(), true)


## 친구의 가게에서 나와 내 가게의 제목 화면으로 돌아간다.
func _on_left(reason: String) -> void:
	if Game.quitting:
		# 게임을 끄는 중이면 놀러 가 있는 동안 바꾼 설정만 내 저장에 남긴다.
		process_mode = Node.PROCESS_MODE_DISABLED
		_clear_world()
		Game.go_home()
		if FileAccess.file_exists(Game.save_path):
			Game.save_game()
		return
	leave()
	hud.close_windows()
	_clear_world()
	Game.go_home()
	build_world()
	hud.refresh_all()
	mode = Mode.TITLE
	hud.show_title(FileAccess.file_exists(Game.save_path), reason)
	_view_blend = 1.0
	_update_frozen()
	hud.transition("내 가게로 돌아왔어요", Callable(), true)


## 여럿이 되면 전에 추가로 설치해 둔 기계를 다시 놓는다. 혼자가 되어도 가게를 새로 만들 때까지는 치우지 않는다.
func _place_extras() -> void:
	for key: String in FRONT_SLOTS:
		if _is_installed(key) and Game.has_machine(machine_kind(key)) and not machines.has(key):
			_place_machine(key)
	_place_conveyor()


## 다른 사람에게 보여 줄 내 위치: [위치, 바라보는 방향, 기계를 조작하는 중인지]
func pose() -> Array:
	if current:
		var at := (stations[current.key] as Station).pad_position()
		return [Vector2(at.x, at.z), current.global_rotation.y, true]
	var place := player.global_position
	return [Vector2(snappedf(place.x, 0.001), snappedf(place.z, 0.001)), snappedf(look_yaw, 0.01), false]


## 다른 사람에게 보여 줄 내 가방과 손.
func look() -> Dictionary:
	return {"dolls": Array(Game.bag_top()), "note": _note if Game.bill > 0 and Game.level("card") == 0 else 0}


func belts() -> Dictionary:
	var result := {}
	for belt: Conveyor in [conveyor, front_conveyor]:
		if belt:
			result[belt.key] = belt
	return result


func lift_at(at: Vector3) -> float:
	return Conveyor.HEIGHT if _over_belt(at) else 0.0


# ------------------------------------------------------------------ 가게 만들기
func _clear_world() -> void:
	for machine: Machine in machines.values():
		machine.hand_in()
	machines.clear()
	stations.clear()
	conveyor = null
	front_conveyor = null
	cabinet = null
	balloon = null
	hidden = null
	wheel = null
	showcase.clear()
	if world:
		world.free()
		world = null


func build_world() -> void:
	_clear_world()
	Net.forget_machines()
	_gather_leftovers()
	_last_machine = "claw"
	world = Node3D.new()
	# 가게의 물건은 화면을 그릴 때마다 움직인다. 물리 주기로 움직이는 기계와 주인공만 따로 보간한다.
	world.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(world)
	var level := Game.level("shop")
	shop = Shop.create(level)
	world.add_child(shop)
	_apply_light(Shop.THEMES[level])
	_add_station("atm", "machines/atm", "ATM", Vector3(1.4, 2.0, 1.0), Vector3(0, 0, 1.95), 2.36, Vector3(-16.1, 0, 3.4), PI / 2)
	_add_station("exchange", "machines/exchanger", "크레딧 교환기", Vector3(1.3, 2.0, 0.95), Vector3(0, 0, 2.0), 2.56, Vector3(-14.4, 0, -6.4))
	_add_station("counter", "machines/counter", "판매대", Vector3(2.8, 1.2, 1.2), Vector3(0, 0, 1.6), 2.75, _in_shop(COUNTER_AT), PI)
	_add_shows()
	var drawer := _add_station("drawer", "", "서랍장", Vector3(3.1, 2.4, 0.8), Vector3(0, 0, 1.5), 2.95, Vector3(-11.3, 0, -6.6))
	cabinet = DrawerCabinet.new()
	drawer.add_child(cabinet)
	for key: String in BACK_SLOTS.keys() + FRONT_SLOTS.keys():
		_place_machine(key)
	_place_conveyor()
	_place_luck()
	_lamps_were = Game.lamps
	if level >= Data.WHEEL_SHOP:
		wheel = PrizeWheel.new()
		world.add_child(wheel)
	player = Player.new()
	player.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	player.position = START + Vector3(START_GAPS[Net.my_color()], 0, 0)
	world.add_child(player)
	turn_view(0.8, -0.05)
	_guide = Toys.make("machines/pin_arrow", 2.6)
	(_guide as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(_guide as MeshInstance3D).set_instance_shader_parameter("glow", 0.35)
	world.add_child(_guide)
	_play_music()


## 혼자일 때는 놓지 않는 추가 기계 앞에 인형이 남아 있으면 처음 기계로 옮긴다.
func _gather_leftovers() -> void:
	for key: String in FRONT_SLOTS:
		if not _is_installed(key) and not Game.tray(key).is_empty():
			Game.tray(machine_kind(key)).append_array(Game.tray(key))
			Game.trays.erase(key)
	var belt: Array = Game.trays.get("belt_front", [])
	if not belt.is_empty() and not FRONT_SLOTS.keys().any(_is_installed):
		Game.tray("belt").append_array(belt)
		Game.trays.erase("belt_front")


## ATM, 크레딧 교환기, 판매대의 연출을 붙인다.
func _add_shows() -> void:
	_note = Data.ATM_NOTES[Game.level("atm")][0]
	_exchange_total = Game.exchange_left
	atm_show = AtmShow.create(stations.atm.model)
	stations.atm.add_child(atm_show)
	exchange_show = ExchangeShow.create(stations.exchange.model)
	exchange_show.wallet = _wallet_place.bind(Vector2(-0.7, 0.68), PI / 2)
	exchange_show.arrived.connect(func(_value: int, streak: int) -> void:
		Sfx.play("coin", 0.0, 1.0 + minf(streak, 16) * 0.045)
		hud.bump("credit")
		Game.learn("exchange"))
	stations.exchange.add_child(exchange_show)
	counter_show = CounterShow.new()
	counter_show.wallet = _wallet_place.bind(Vector2(-0.86, 0.86), 0.0)
	counter_show.paid.connect(func(price: float) -> void:
		_sold_sum += price
		if not counter_show.muted:
			Sfx.play("ching", 0.0 if _near_station() == stations.counter else -8.0))
	counter_show.star_arrived.connect(func(streak: int) -> void:
		Sfx.play("star", 0.0, 1.0 + minf(streak, 20) * 0.04)
		hud.bump("star"))
	counter_show.hauled.connect(func(_count: int) -> void:
		if is_instance_valid(_sale_label):
			_sold_wait = 1.5
			_sale_label.scale = Vector3.ONE * 1.8)
	stations.counter.add_child(counter_show)
	bell = ContestBell.new()
	stations.counter.add_child(bell)
	# 대회 도중에 들어오거나 이어서 하면 알리지 않고 이어 간다.
	_contesting = not Game.contest.is_empty()
	Sfx.hurry(_contesting)
	customer = Customer.new()
	stations.counter.add_child(customer)
	counter_show.customer = customer
	_marks = WishMarks.new()
	_marks.machines = machines
	world.add_child(_marks)
	_on_balloon()
	_on_hider()
	crowd = Crowd.new(self)
	world.add_child(crowd)
	shop.danced.connect(crowd.dance)


## 화면 왼쪽 위 지갑이 있는 곳. at은 화면 가운데가 0, 끝이 1인 좌표.
## tilt만큼 눕혀서 납작한 동전도 앞면이 보이게 한다.
func _wallet_place(at: Vector2, tilt: float) -> Transform3D:
	var up := tan(deg_to_rad(camera.fov / 2.0)) * 0.7
	var view := get_viewport().get_visible_rect().size
	var spot := Vector3(at.x * up * view.x / view.y, at.y * up, -0.7)
	return camera.global_transform * Transform3D(Basis(Vector3.RIGHT, tilt).scaled(Vector3.ONE * 0.08), spot)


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
	# 추가한 기계는 여럿이 플레이할 때만 놓는다.
	return not FRONT_SLOTS.has(key) or (Game.players > 1 and Game.level(machine_kind(key) + "_add") > 0)


## 설치한 기계를 놓는다. 아직 사지 않은 기계의 자리는 비워 둔다.
func _place_machine(key: String) -> void:
	var kind := machine_kind(key)
	var old := world.get_node_or_null("slot_" + key)
	if old:
		old.free()
	if not Game.has_machine(kind) or not _is_installed(key):
		return
	var auto := key.begins_with("auto_")
	# 자동 기계는 앞에 설 필요가 없으므로 바닥의 원을 그리지 않는다.
	var station := Station.create(key, "", "", Vector3(2.4, 2.4, 2.1), Vector3(0, 0, 2.05), 3.2, not auto)
	station.reach = 0.95
	var machine := Machine.create(kind, auto)
	machine.key = key
	machine.hue = HUES.get(key, 0.0)
	machine.mirror = not Net.runs(key)
	station.add_child(machine)
	machine.message.connect(_on_machine_message.bind(machine))
	machine.sound.connect(_on_machine_sound.bind(machine))
	machine.impact.connect(_on_machine_impact.bind(machine))
	machine.streak_reached.connect(_on_streak.bind(machine))
	machine.many_won.connect(_on_many.bind(machine))
	machine.won.connect(func(doll: int, boxed: bool) -> void:
		if machine == current:
			showcase.offer(doll, Game.collected[doll] == 0, boxed)
		crowd.cheer(key, not auto and (boxed or Data.is_shiny(doll) or int(Data.DOLLS[doll].grade) >= Showcase.RARE)))
	if not auto:
		machine.attempt_started.connect(func() -> void: Game.learn(kind))
		machine.attempt_ended.connect(func(won: int) -> void:
			if won == 0 and machine == current:
				crowd.sigh(key))
	machines[key] = machine
	stations[key] = station
	station.name = "slot_" + key
	var front := FRONT_SLOTS.has(key)
	station.position = Vector3(FRONT_SLOTS[key], 0, FRONT_Z) if front else Vector3(BACK_SLOTS[key], 0, BACK_Z)
	station.rotation.y = PI if front else 0.0
	world.add_child(station)


func _place_conveyor() -> void:
	if Game.level("conveyor") == 0:
		return
	if conveyor == null:
		conveyor = _add_belt(BELT_PATH, "belt")
	if front_conveyor == null and FRONT_SLOTS.keys().any(_is_installed):
		front_conveyor = _add_belt(FRONT_BELT_PATH, "belt_front")


## 가게가 넓어지면 오른쪽 끝에 있는 설비를 그만큼 옮긴다.
static func _in_shop(at: Vector3) -> Vector3:
	return at + Vector3(Shop.extra(Game.level("shop")) if at.x > RIGHT_SIDE else 0.0, 0, 0)


func _add_belt(path: PackedVector3Array, key: String) -> Conveyor:
	var belt := Conveyor.new()
	world.add_child(belt)
	belt.setup(Array(path).map(_in_shop), key)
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
	elif id.ends_with("_add"):
		_install(id.trim_suffix("_add") + "_2")
		_place_conveyor()
	elif id.begins_with("auto_"):
		_install(id)
	elif id == "conveyor":
		_place_conveyor()
	elif id == "claw_aim":
		Game.learn("upgrade")
	if mode == Mode.TITLE or id == "shop":
		return
	if not _bought.has(id):
		_bought.append(id)
	if hud.open_window() == null:
		_show_bought()


## 업그레이드가 어디에 쓰이는지 알 수 있게, 창을 닫으면 그 자리에서 그림이 튀어 오른다.
func _show_bought() -> void:
	var spots := {}
	for id in _bought:
		var picture := Data.picture(id, Game.level(id) - 1)
		var keys := _improved_by(id).filter(func(key: String) -> bool: return stations.has(key))
		# 정해진 자리가 없으면 눈앞에 보여 준다.
		for key: String in keys if not keys.is_empty() else [""]:
			var nth: int = spots.get(key, 0)
			if nth >= MOST_PICTURES:
				continue
			spots[key] = nth + 1
			get_tree().create_timer(0.2 + nth * 0.4).timeout.connect(func() -> void:
				if key.is_empty():
					if mode == Mode.WALK:
						_pop_picture(picture, _ahead(2.2), 0.32)
				elif stations.has(key) and (current == null or machines.get(key) != current):
					_pop_picture(picture, (stations[key] as Station).to_global(Vector3(0, 2.0, 1.45) if machines.has(key) else Vector3(0, 1.9, 0.8))))
	_bought.clear()


## 업그레이드로 좋아진 것이 있는 자리.
func _improved_by(id: String) -> Array:
	var info := Data.upgrade(id)
	if info.has("kind"):
		if id.ends_with("_wait"):
			return ["auto_" + info.kind]
		return machines.keys().filter(func(key: String) -> bool: return machine_kind(key) == info.kind)
	return {"atm": ["atm"], "exchange": ["exchange"], "coin": ["exchange"], "price": ["counter"], "order": ["counter"]}.get(id, [])


func _pop_picture(picture: String, at: Vector3, size := 0.7) -> void:
	var sprite := Sprite3D.new()
	sprite.texture = Ui.texture(picture)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.no_depth_test = true
	sprite.render_priority = 5
	sprite.pixel_size = size / sprite.texture.get_width()
	world.add_child(sprite)
	sprite.global_position = at
	Effects.burst(world, at, Color("ffe28a"), 12, "sparkle", 3.0 * size, 0.25 * size)
	if at.distance_to(camera.global_position) < 12.0:
		Sfx.play("shield", -6.0)
	var tween := sprite.create_tween()
	tween.tween_property(sprite, "scale", Vector3.ONE, 0.3).from(Vector3.ONE * 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(sprite, "global_position", at + Vector3(0, 0.45, 0), 1.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "transparency", 1.0, 0.3)
	tween.tween_callback(sprite.queue_free)


func _install(key: String) -> void:
	_place_machine(key)
	_place_luck()
	Effects.burst(world, (stations[key] as Station).to_global(Vector3(0, 2, 1.2)), Color("ffe28a"), 40)


func _announce_shop() -> void:
	var level := Game.level("shop")
	for kind in Data.KINDS:
		if int(Data.MACHINES[kind].shop) == level:
			hud.toast("새 기계 %s 설치!" % Data.MACHINES[kind].name, Data.MACHINES[kind].color)
	hud.toast("%s 등급 인형이 나와요" % Data.GRADES[Data.top_grade(level)], Data.GRADE_COLORS[Data.top_grade(level)])
	if level == Data.CONTEST_SHOP:
		hud.toast("판매대의 종을 치면 뽑기 대회가 열려요", Color("e0668a"), "ui_bell")
	if level == Data.WHEEL_SHOP:
		hud.toast("미션을 마치면 행운의 돌림판을 돌려요", Color("e0668a"), "ui_wheel")


func _on_machine_message(text: String, color: Color, machine: Machine) -> void:
	if machine == current:
		hud.pop_message(text, color)


func _on_machine_sound(sound: String, machine: Machine) -> void:
	if machine == current:
		Sfx.play(sound, 0.0, machine.win_pitch() if sound == "win" else 1.0)
	elif sound == "win" and mode != Mode.TITLE:
		Sfx.play(sound, -14.0)
	if sound == "win":
		celebrate(machine)


## 맞은 자리에서 반짝이가 튀고 화면이 살짝 당겨졌다 돌아온다.
func _on_machine_impact(at: Vector3, power: float, color: Color, machine: Machine) -> void:
	if machine != current:
		return
	_punch = maxf(_punch, power)
	Effects.burst(world, machine.to_global(at), color, 3 + int(power * 9.0), "sparkle", 0.9 + power * 1.3, 0.07 + power * 0.06)


## 이어서 뽑을수록 크게 축하한다.
func _on_streak(count: int, machine: Machine) -> void:
	if machine != current:
		return
	crowd.cheer(machine.key, true)
	var at := machine.to_global(Vector3(0, 1.55, 1.0))
	Effects.confetti(world, at, mini(20 + count * 8, 90), 0.8)
	Effects.float_text(world, at, "%d연속!" % count, Color.from_hsv(fposmod(0.13 - 0.06 * (count - Machine.STREAK_CHEER), 1.0), 0.42, 1.0), minf(0.17 + 0.012 * count, 0.3))
	Sfx.play("fever_end", -4.0, 1.0 + 0.06 * mini(count - Machine.STREAK_CHEER, 8))


## 한 번에 여러 개가 쏟아지면 몇 개째인지 크게 센다. 같은 글자를 고쳐 가며 키운다.
func _on_many(count: int, machine: Machine) -> void:
	if machine != current:
		return
	if is_instance_valid(_many_text):
		_many_text.free()
	_many_text = Effects.float_text(world, machine.to_global(MANY_AT), "한 번에 %d개!" % count, Color("fff0a8").lerp(Color("ff9ec4"), minf((count - 2) / 6.0, 1.0)), minf(0.1 + 0.01 * count, 0.17))


## 인형이 나온 기계 앞에 반짝이를 뿌린다.
func celebrate(machine: Machine) -> void:
	Effects.burst(world, machine.to_global(Machine.TRAY_AT + Vector3(0, 0.3, 0.1)), Color("fff0a8"), 14, "sparkle", 2.2)


# ------------------------------------------------------------------ 피버 타임, 손님, 풍선
func _on_fever(on: bool) -> void:
	if mode == Mode.TITLE:
		return
	Sfx.play("fever_start" if on else "fever_end")
	_play_music()
	if not on:
		if _fever_from >= 0 and Game.total_dolls > _fever_from:
			hud.toast("피버 타임에 인형 %d개를 뽑았어요!" % (Game.total_dolls - _fever_from), Color("ff6fa5"), "up_fever")
		return
	for machine: Machine in machines.values():
		if machine.global_position.distance_to(camera.global_position) < 11.0:
			Effects.confetti(world, machine.to_global(Vector3(0, 2.7, 1.1)), 34)


## 피버 타임에 뽑은 인형을 세고, 끝나기 직전에는 1초마다 점점 높은 소리로 재촉한다.
func _count_fever() -> void:
	if not Game.in_fever():
		_fever_from = -1
		return
	if _fever_from < 0:
		_fever_from = Game.total_dolls
	var left := ceili(Game.fever_left)
	if left != _fever_tick and left <= Hud.FEVER_LAST:
		Sfx.play("beep", 0.0, 1.0 + 0.09 * (Hud.FEVER_LAST - left))
	_fever_tick = left


func _on_lucky() -> void:
	_place_luck()
	if Game.lucky.is_empty() or mode == Mode.TITLE:
		return
	Sfx.play("order_come", 0.0, 1.25)
	hud.toast("행운의 기계! %s 인형을 %d개씩 줘요" % [Data.with_eun(Data.MACHINES[Game.lucky].name), Data.LUCKY_COPIES], Color("d99a1e"), "ui_star")


## 행운의 기계 위에 별을 띄운다. 한 대 더 놓은 기계에도 함께 띄운다.
func _place_luck() -> void:
	for key: String in stations:
		var old := stations[key].get_node_or_null("Lucky") as LuckySign
		if old:
			old.name = "Leaving"
			old.leave()
		if machines.has(key) and Game.is_lucky(key):
			var sign_node := LuckySign.new()
			sign_node.name = "Lucky"
			stations[key].add_child(sign_node)


## 뽑은 인형 수가 이정표에 닿았다. 목표를 이룬 마지막 트로피는 엔딩이 대신 축하한다.
func _on_trophy(index: int, stars: float) -> void:
	cabinet.trophies.receive(index)
	if mode == Mode.TITLE or index == Data.TROPHIES.size() - 1:
		return
	showcase.offer_trophy(index)
	hud.toast("인형 %s개 트로피!%s" % [Data.comma(Data.TROPHIES[index][0]), " +" + Data.short(stars) if stars > 0.0 else ""], Color("d99a1e"), "ui_goal", "ui_star" if stars > 0.0 else "")


## 뽑기 대회가 시작되거나 끝났다. 누가 인형을 뽑았을 때도 불린다.
func _on_contest() -> void:
	var on := not Game.contest.is_empty()
	if on == _contesting:
		return
	_contesting = on
	Sfx.hurry(on)
	if mode == Mode.TITLE:
		return
	Sfx.play("whistle")
	if on:
		hud.toast("뽑기 대회 시작! %d초 동안 많이 뽑아 보세요" % int(Data.CONTEST_TIME), Color("e0668a"), "ui_bell")
		crowd.applaud()


func _on_contest_over(scores: Dictionary, record: bool, stars: float) -> void:
	if mode == Mode.TITLE:
		return
	var first := Hud.top_of(scores)
	if first == 0:
		hud.toast("뽑기 대회 끝! 다음에는 꼭 뽑아 봐요", Ui.SOFT, "ui_bell")
		return
	var alone := Net.people.size() < 2
	showcase.offer_contest(int(scores.get(Net.my_id(), 0)) if not alone else int(scores[first]), record and (alone or first == Net.my_id()))
	var text := "뽑기 대회 끝!" if alone else "뽑기 대회 1등은 %s! %d개" % ["나" if first == Net.my_id() else Net.name_of(first) + " 님", scores[first]]
	hud.toast("%s +%s" % [text, Data.short(stars)], Color("e0668a"), "ui_bell", "ui_star")
	Sfx.play("clap")
	crowd.applaud()


## 미션을 마쳐 전구가 다 켜지면 돌림판을 돌릴 수 있다고 알린다.
func _on_wheel() -> void:
	var filled := Game.lamps == _lamps_were + 1 and Game.lamps % Data.WHEEL_LAMPS == 0
	_lamps_were = Game.lamps
	if filled and is_instance_valid(wheel) and mode != Mode.TITLE:
		Sfx.play("order_come", -2.0, 1.12)
		hud.toast("행운의 돌림판을 돌릴 수 있어요!", Color("e0668a"), "ui_wheel")


## 피버 타임과 행운의 기계는 시작할 때 스스로 알리므로 여기서는 나머지만 보여 준다.
func _on_wheel_won(by: int, gift: String, amount: float, fresh: bool, bagged: bool) -> void:
	if mode == Mode.TITLE or not is_instance_valid(wheel):
		return
	wheel.celebrate()
	crowd.applaud()
	var mine := by == Net.my_id()
	match gift:
		"star":
			var spot := wheel.to_global(Vector3(0, 0.4, 0.9))
			if spot.distance_to(camera.global_position) < PrizeWheel.HEAR:
				_rain_stars(14, spot)
			Sfx.play("fanfare_rare")
			hud.toast("행운의 돌림판! +%s" % Data.short(amount), Color("d99a1e"), "ui_wheel", "ui_star")
		"again":
			Sfx.play("fanfare_new")
			hud.toast("한 번 더 돌릴 수 있어요!", Color("e0668a"), "ui_wheel")
		"gift", "shiny":
			if mine:
				showcase.offer(int(amount), fresh, gift == "gift")
				if not bagged:
					hud.toast("가방이 꽉 차서 인형 뽑기 앞에 두었어요", Ui.SOFT)
			else:
				hud.toast("%s 님이 돌림판에서 %s 받았어요!" % [Net.name_of(by), Data.with_eul(Data.DOLLS[int(amount)].name)], Net.color_of(by), "doll_" + String(Data.DOLLS[int(amount)].id))


## 한 기계의 인형을 여러 종류 모았다.
func _on_set(kind: String, step: int) -> void:
	if mode == Mode.TITLE:
		return
	showcase.offer_crown(step)
	hud.toast("%s 인형 %d종을 모았어요! 수입 +%d%%p" % [Data.MACHINES[kind].name, Data.SET_STEPS[step], Data.SET_BONUS[step]], (Data.MACHINES[kind].color as Color).darkened(0.1), "ui_crown_%d" % (step + 1))


func _on_order(happy: bool) -> void:
	if not Game.order.is_empty():
		customer.come()
		if mode != Mode.TITLE:
			Sfx.play("order_come")
			hud.toast("손님이 %s 찾아요!" % Data.with_eul(Data.DOLLS[int(Game.order.doll)].name), Color("e0668a"), "doll_" + String(Data.DOLLS[int(Game.order.doll)].id))
	elif happy:
		customer.expect()
	else:
		customer.go()


func _on_balloon() -> void:
	if Game.balloon.is_empty():
		if is_instance_valid(balloon):
			balloon.leave()
		return
	balloon = GiftBalloon.create(Game.balloon, Shop.extra(Game.level("shop")))
	world.add_child(balloon)
	if mode != Mode.TITLE:
		Sfx.play("balloon_come")
		hud.toast("선물 풍선이 떠다녀요!", Color("ff86ac"), "prop_balloon")


## 풍선을 바라보고 있으면 클릭해서 터뜨릴 수 있다.
func _aims_balloon() -> bool:
	return is_instance_valid(balloon) and not balloon.leaving and mode == Mode.WALK and balloon.is_aimed(camera.global_position, -camera.global_basis.z)


func _on_popped(id: int, by: int, gift: String, amount: float) -> void:
	if not is_instance_valid(balloon) or balloon.id != id:
		return
	var at := balloon.global_position
	balloon.burst()
	balloon = null
	Sfx.play("balloon_pop")
	var mine := by == Net.my_id()
	if not mine:
		hud.toast("%s 님이 선물 풍선을 터뜨렸어요!" % Net.name_of(by), Net.color_of(by), "prop_balloon")
	if gift == "star" or gift == "credit" and mine:
		var label := Effects.float_text(world, at, "+" + Data.short(amount), Color("ffe48a") if gift == "star" else Color("e9ecff"), 0.4)
		Effects.set_icon(label, "ui_" + gift)


func _on_hider() -> void:
	if is_instance_valid(hidden) and not hidden.leaving:
		hidden.leave()
	if Game.hider.is_empty():
		return
	hidden = HiddenDoll.create(Game.hider, shop)
	world.add_child(hidden)
	if mode != Mode.TITLE:
		hud.toast("인형이 어딘가에 숨었어요!", Color("ff86ac"))


func _aims_wheel() -> bool:
	return mode == Mode.WALK and is_instance_valid(wheel) and wheel.is_aimed(camera.global_position, -camera.global_basis.z)


func _aims_bell() -> bool:
	return mode == Mode.WALK and is_instance_valid(bell) and bell.is_aimed(camera.global_position, -camera.global_basis.z)


func _aims_hidden() -> bool:
	return is_instance_valid(hidden) and mode == Mode.WALK and hidden.is_aimed(camera.global_position, -camera.global_basis.z)


func _on_found(id: int, by: int, doll: int, fresh: bool, bagged: bool) -> void:
	var mine := by == Net.my_id()
	if is_instance_valid(hidden) and hidden.id == id:
		var goal := func() -> Transform3D: return Transform3D(Basis.from_scale(Vector3.ONE * 0.2), _ahead(0.45, 0.6))
		hidden.jump_out(goal if mine else Callable())
		hidden = null
	if mode == Mode.TITLE:
		return
	Sfx.play("hello", 0.0 if mine else -8.0)
	var info := Data.DOLLS[doll]
	if not mine:
		hud.toast("%s 님이 숨은 %s 찾았어요!" % [Net.name_of(by), Data.with_eul(info.name)], Net.color_of(by), "doll_" + info.id)
		return
	showcase.offer(doll, fresh)
	if not bagged:
		hud.toast("가방이 꽉 차서 인형 뽑기 앞에 두었어요", Ui.SOFT)


# ------------------------------------------------------------------ 입력
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen"):
		Game.settings.fullscreen = not Game.settings.fullscreen
		SettingsWindow.apply_fullscreen()
		return
	if mode == Mode.TITLE:
		if hud.open_window():
			if event.is_action_pressed("back") and not hud.open_window().step_back():
				hud.close_windows()
		elif event.is_action_pressed("action"):
			start_game()
		return
	if event is InputEventMouseMotion:
		_mouse_aim = true
		if mode == Mode.WALK and hud.open_window() == null:
			var turn: Vector2 = event.screen_relative * LOOK_SPEED * float(Game.settings.look)
			turn_view(look_yaw - turn.x, look_pitch - turn.y)
	if hud.ending.visible:
		if event.is_action_pressed("back"):
			hud.ending.close()
		return
	if event.is_action_pressed("back"):
		if hud.open_window():
			if not hud.open_window().step_back():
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
		elif event.is_action_pressed("menu_together"):
			hud.open_together()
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
			elif click:
				current.click(camera.project_ray_origin(event.position), camera.project_ray_normal(event.position))
			elif press:
				current.input_fire = true
			elif event.is_action_pressed("down"):
				current.input_stop = true
		Mode.DRAWER:
			if event.is_action_pressed("interact"):
				leave()
			elif click:
				_pick_drawer_cell(event.position)


func _interact() -> void:
	if _aims_balloon():
		Game.learn("balloon")
		Net.pop(balloon.id)
		return
	if _aims_hidden():
		Game.learn("hider")
		Net.find(hidden.id)
		return
	if _aims_wheel():
		if Game.can_spin():
			Game.learn("wheel")
			wheel.push()
			Net.spin_wheel()
		elif Game.spin.is_empty():
			wheel.nudge()
		return
	if _aims_bell():
		bell.ring()
		if Game.can_ring():
			Game.learn("contest")
			Net.ring_bell()
		return
	var near := _near_station()
	if near == null or not _faces(near) or near.kind != "drawer" and not machines.has(near.kind):
		_poke()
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
			Game.learn("robot")
			Net.cheer(near.kind)
			return
		Net.claim(near.kind)
	_update_frozen()


## 바라보고 있는 친구, 점원, 손님, 소품을 톡 건드린다. 소품에 숨어 있던 크레딧은 나만 갖는다.
func _poke() -> void:
	var way := -camera.global_basis.z
	var buddy := together.aimed_friend(camera.global_position, way)
	if buddy:
		if Time.get_ticks_msec() - _waved_at > WAVE_REST:
			_waved_at = Time.get_ticks_msec()
			Net.wave(buddy)
		return
	for doll: Node3D in _dolls_around():
		if doll.is_aimed(camera.global_position, way):
			doll.poke()
			return
	var index := shop.aimed_toy(camera.global_position, way)
	if index < 0:
		return
	Net.trick("poke")
	var at: Variant = shop.poke(index)
	if at != null and not Game.level("card"):
		var amount := Data.COIN_VALUE[Game.level("coin")]
		Game.add_credit(amount)
		Sfx.play("coin")
		Effects.set_icon(Effects.float_text(world, Vector3(at.x, minf(at.y + 0.3, 1.9), at.z), "+%d" % amount, Color("e9ecff"), 0.4), "ui_credit")


## 건드릴 수 있는 점원, 손님, 구경꾼.
func _dolls_around() -> Array:
	return [customer, counter_show] + crowd.visitors


func _aims_toy() -> bool:
	var way := -camera.global_basis.z
	return _dolls_around().any(func(doll: Node3D) -> bool: return doll.is_aimed(camera.global_position, way)) or shop.aimed_toy(camera.global_position, way) >= 0 or together.aimed_friend(camera.global_position, way) > 0


## 기계를 써도 되면 바로 조작을 시작한다. 그사이 다른 일을 하고 있으면 together가 기계를 다시 내놓는다.
func _on_claimed(key: String, ok: bool) -> void:
	if not machines.has(key) or mode != Mode.WALK or hud.open_window():
		return
	if not ok:
		Sfx.play("deny")
		hud.toast(_taken_text(key), Ui.SOFT)
		return
	current = machines[key]
	current.set_played(true)
	_last_machine = key
	mode = Mode.MACHINE
	_change_view()
	hud.show_machine(current)
	crowd.gather(key)
	Sfx.play("click")
	_update_frozen()


func _taken_text(key: String) -> String:
	return "%s 님이 뽑는 중이에요" % Net.name_of(Net.occupants.get(key, 0))


func leave() -> void:
	if mode == Mode.MACHINE or mode == Mode.DRAWER:
		# 보고 있던 기계를 그대로 바라본 채 물러난다.
		turn_view(current.global_rotation.y if current else cabinet.global_rotation.y, -0.12)
		_change_view()
	if current:
		current.set_played(false)
		current = null
		showcase.clear()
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
	if hud.open_window():
		current.clear_input()
		return
	var move := Input.get_vector("left", "right", "up", "down")
	current.input_move = move
	current.input_hold = Input.is_action_pressed("action") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if current.uses_mouse():
		if move != Vector2.ZERO:
			_mouse_aim = false
		current.input_aiming = false
		if _mouse_aim and _view_blend >= 1.0:
			var mouse := get_viewport().get_mouse_position()
			current.aim_from_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))


func _process(delta: float) -> void:
	_move_camera(delta)
	FeverLights.update(delta)
	if mode == Mode.TITLE:
		_guide.visible = false
		_feed_conveyor()
		return
	var near := _near_station()
	for key: String in stations:
		(stations[key] as Station).set_active(stations[key] == near)
	counter_show.watch = player.global_position
	if is_instance_valid(hidden):
		hidden.ear = player.global_position
	counter_show.muted = mode == Mode.MACHINE
	customer.watch = player.global_position
	_marks.eye = camera.global_position
	_run_atm(near, delta)
	_run_exchanger(near, delta)
	_run_counter(near, delta)
	_update_bills()
	_run_pickup(near, delta)
	_feed_conveyor()
	_flush_sales(delta)
	_update_guide(near)
	player.lift = lift_at(player.global_position)
	if current:
		hud.update_machine(current)
	_count_fever()
	if _contesting and ceili(Game.contest_left) != _contest_tick:
		_contest_tick = ceili(Game.contest_left)
		if _contest_tick <= 5 and _contest_tick > 0:
			Sfx.play("beep")
	hud.stars_on_the_way = counter_show.pending
	hud.credits_on_the_way = exchange_show.flying


func _over_belt(at: Vector3) -> bool:
	return conveyor and conveyor.covers(at) or front_conveyor and front_conveyor.covers(at)


func _run_atm(near: Station, delta: float) -> void:
	var atm: Station = stations.atm
	if near != atm or Game.bill > 0 or Game.level("card") > 0:
		_withdraw = 0.0
		atm_show.work(-1.0)
		atm.progress = -1.0
		atm.note = "신용카드가 있어서 인출하지 않아도 돼요" if Game.level("card") > 0 else "인출한 돈을 크레딧으로 바꿔 오세요"
		return
	_withdraw += delta / WITHDRAW_TIME
	var notes: Array = Data.ATM_NOTES[Game.level("atm")]
	atm_show.work(minf(_withdraw, 1.0), notes[0], notes[1])
	atm.note = "%s 인출 중" % Data.won(Data.ATM_BILL[Game.level("atm")])
	atm.progress = _withdraw
	if _withdraw >= 1.0:
		_withdraw = 0.0
		Game.withdraw()
		Game.learn("atm")
		_note = notes[0]
		_to_hand(atm_show.release())
		Sfx.play("cash")
		Effects.float_text(world, atm.to_global(Vector3(0, 1.32, 0.62)), "+%s" % Data.won(Game.bill), Color("b5ebcb"), 0.15)


## 지폐가 손으로 날아온다.
func _to_hand(bills: Array[Bill]) -> void:
	for i in bills.size():
		var bill := bills[i]
		bill.reparent(world)
		bill.morph(Bill.SIZE.y / 2.0, 1.5, 0.4)
		Effects.fly(bill, _hands.bill_place.bind(i), 0.45, 0.12, bill.queue_free)
	_flying_bill = bills[0]


## 손에 든 지폐를 맞춘다. 날아오는 중인 지폐는 뺀다.
func _update_bills() -> void:
	var shown := not is_instance_valid(_flying_bill) and Game.level("card") == 0
	_hands.show_bills(_note, _notes_left() if shown else 0)


func _notes_left() -> int:
	return ceili(float(Game.bill) / _note)


## 원 안에 들어가면 지폐를 모두 넣고, 그 뒤에는 어디에 있든 교환이 이어진다. 접시에 쌓인 크레딧은 원 안에 있을 때만 챙긴다.
func _run_exchanger(near: Station, delta: float) -> void:
	var box: Station = stations.exchange
	exchange_show.near = near == box
	if near == box and Game.bill > 0 and Game.level("card") == 0:
		var places: Array[Transform3D] = []
		for i in _notes_left():
			places.append(_hands.bill_place(i))
		exchange_show.insert(_note, places)
		_exchange_total = Game.exchange_left + Game.bill
		var bonus := Game.insert_bill()
		if bonus > 0:
			exchange_show.burst(bonus)
	if Game.exchange_left > 0:
		_exchange += Data.EXCHANGE_RATE[Game.level("exchange")] * delta
		while _exchange >= 1.0 and Game.exchange_left > 0:
			_exchange -= 1.0
			exchange_show.drop(Game.drop_credit())
	else:
		_exchange = 0.0
	box.icon = ""
	box.progress = -1.0
	if Game.exchange_left > 0:
		box.note = "교환하는 동안 다른 곳에 다녀와도 돼요"
		box.progress = clampf(1.0 - float(Game.exchange_left) / _exchange_total, 0.0, 1.0)
	elif Game.exchange_ready + exchange_show.flying > 0:
		box.note = "+%d" % (Game.exchange_ready + exchange_show.flying)
		box.icon = "ui_credit"
	elif Game.level("card") > 0:
		box.note = "신용카드가 있어서 바꾸지 않아도 돼요"
	else:
		box.note = "크레딧을 모두 챙겼어요" if Game.can_play() else "ATM에서 돈을 찾아 오세요"


func _run_counter(near: Station, delta: float) -> void:
	_sell_wait -= delta
	var counter: Station = stations.counter
	if near != counter:
		_hauled = 0
	if near != counter or Game.bag.is_empty() or _sell_wait > 0.0:
		return
	_sell_wait = clampf(1.4 / Game.bag.size(), 0.05, 0.22)
	var from := _hands.load_place()
	var hurry := 1.0 - _sell_wait / 0.22
	var doll := Game.take_from_bag()
	_hauled += 1
	if Game.bag.is_empty():
		counter_show.finish(_hauled)
		_hauled = 0
	Sfx.play("pickup")
	Game.learn("counter")
	if Net.is_guest():
		# 방 주인이 값을 치르면 함께하는 모두의 화면에 판매하는 모습이 나온다.
		Net.ask_sell(doll, from, hurry)
		return
	var wanted := Game.is_wanted(doll)
	var price := Game.sell(doll)
	show_sale(doll, from, price, hurry, true, wanted)
	Net.tell_sale(doll, from, price, hurry, Net.HOST_ID, wanted)


## 컨베이어로 도착한 인형을 판다.
func _sell(doll: int, at: Vector3) -> void:
	if Net.is_guest():
		return
	var wanted := Game.is_wanted(doll)
	var price := Game.sell(doll)
	show_sale(doll, at, price, 0.6, false, wanted)
	Net.tell_sale(doll, at, price, 0.6, 0, wanted)


## 판매대가 멀거나 바쁘면 연출을 건너뛰고 금액만 더한다.
func show_sale(doll: int, from: Vector3, price: float, hurry: float, to_player: bool, wanted: bool) -> void:
	if wanted or counter_show.has_room() and camera.global_position.distance_to(from) < 15.0:
		counter_show.sell(doll, from, price, hurry, to_player, wanted)
		return
	_sold_sum += price
	if mode != Mode.MACHINE:
		Sfx.play("sell", -8.0)


## 연달아 팔면 금액을 한 글자에 더해 가며 보여 주고, 멈추면 사라진다.
func _flush_sales(delta: float) -> void:
	_sold_wait -= delta
	if _sold_sum > 0.0:
		if not is_instance_valid(_sale_label):
			_sale_total = 0.0
			_sale_label = Effects.big_text(world, (stations.counter as Station).to_global(Vector3(0.28, 1.66, 0.2)), 0.135, Color("ffe48a"))
		_sale_total += _sold_sum
		_sold_sum = 0.0
		_sold_wait = 0.9
		_sale_label.text = "+" + Data.short(_sale_total)
		Effects.set_icon(_sale_label, "ui_star")
		_sale_label.scale = Vector3.ONE * 1.25
	elif is_instance_valid(_sale_label) and _sold_wait <= 0.0:
		_sale_label.transparency += delta * 4.0
		(_sale_label.get_node("Icon") as Sprite3D).transparency = _sale_label.transparency
		if _sale_label.transparency >= 1.0:
			_sale_label.free()
			return
	if is_instance_valid(_sale_label):
		_sale_label.scale = _sale_label.scale.lerp(Vector3.ONE, 1.0 - exp(-delta * 12.0))


func _run_pickup(near: Station, delta: float) -> void:
	_pick_wait -= delta
	if conveyor or near == null or not machines.has(near.kind) or _pick_wait > 0.0:
		return
	var machine: Machine = machines[near.kind]
	# 손님은 달라고 한 인형이 도착하기 전에 다음 인형을 부탁할 수 있다.
	if Game.tray(machine.key).size() <= Net.asked or Game.bag.size() + Net.asked >= Game.bag_size():
		return
	_pick_wait = 0.09
	if Net.is_guest():
		Net.ask_doll(machine.key)
		return
	var doll := Game.take_from_tray(machine.key)
	Game.take_to_bag(doll)
	show_pickup(machine, doll)


## 기계 앞의 인형을 챙기는 모습.
func show_pickup(machine: Machine, doll: int) -> void:
	Game.learn("pickup")
	Sfx.play("pickup")
	if mode == Mode.WALK:
		Effects.fly_doll(world, doll, machine.to_global(Machine.TRAY_AT), _ahead(0.45, 0.6), 0.22)


func _feed_conveyor() -> void:
	if conveyor == null or Net.is_guest():
		return
	for key: String in machines:
		var machine: Machine = machines[key]
		if Game.tray(key).is_empty():
			continue
		var at := machine.to_global(Machine.TRAY_AT)
		var belt := front_conveyor if FRONT_SLOTS.has(key) else conveyor
		var entry := belt.entry_for(at.x)
		if belt.is_free(entry):
			var doll := Game.take_from_tray(key)
			belt.put(doll, at, entry)
			Net.tell_belt(belt.key, doll, at, entry)


## 다음에 갈 곳: [설비, 안내 문구, 할 일의 이름]
func _next_goal() -> Array:
	var waiting := ""
	if conveyor == null:
		for key: String in machines:
			if not Game.tray(key).is_empty():
				waiting = key
				break
	if Game.bag.size() >= Game.bag_size() or (not Game.bag.is_empty() and waiting.is_empty() and not Game.can_play()):
		return ["counter", "판매대에 인형을 가져가세요", "counter"]
	if waiting:
		return [waiting, "기계 앞에서 인형을 챙기세요", "pickup"]
	if Game.can_play():
		# 새로 들어온 기계를 먼저 알려 준다. 이전하는 동안에는 아직 놓이지 않았다.
		var machine := _last_machine
		for kind in Data.KINDS:
			if machines.has(kind) and not Game.knows(kind):
				machine = kind
		# 다른 사람이 쓰는 중이면 비어 있는 같은 종류의 기계를 알려 준다.
		for key: String in machines:
			if Net.is_taken(machine) and machine_kind(key) == machine_kind(machine) and not (machines[key] as Machine).auto and not Net.is_taken(key):
				machine = key
		return [machine, "%s 앞에서 클릭하세요" % Data.MACHINES[machine_kind(machine)].name, machine_kind(machine)]
	if Game.bill > 0:
		return ["exchange", "크레딧 교환기에 지폐를 넣으세요", "exchange"]
	if Game.exchange_left + Game.exchange_ready > 0:
		return ["exchange", "크레딧 교환기에서 크레딧을 챙기세요", "exchange"]
	return ["atm", "ATM에서 돈을 인출하세요", "atm"]


## 처음 해 보는 일만 화살표와 문구로 알려 준다. 한 번 해 본 일은 다시 안내하지 않는다.
func _update_guide(near: Station) -> void:
	var goal := _next_goal()
	var target: Station = stations[goal[0]]
	var shopping := UpgradeWindow.teaching()
	_guide.visible = mode == Mode.WALK and not shopping and not Game.knows(goal[2]) and target != near
	var time := Time.get_ticks_msec() / 1000.0
	_guide.position = target.pad_position() + Vector3(0, 1.0 + sin(time * 4.0) * 0.14, 0)
	_guide.rotation.y = sin(time * 1.6) * 0.5
	var way := Basis(Vector3.UP, -look_yaw) * (target.pad_position() - player.global_position)
	var hint := ""
	var ready := false
	if mode == Mode.WALK and hud.open_window() == null:
		if _aims_balloon():
			ready = true
			hint = "" if Game.knows("balloon") else "클릭해서 선물 풍선 터뜨리기"
		elif _aims_hidden():
			ready = true
			hint = "" if Game.knows("hider") else "클릭해서 숨은 인형 찾기"
		elif _aims_wheel():
			ready = true
			if Game.can_spin():
				hint = "" if Game.knows("wheel") else "클릭해서 돌림판 돌리기"
			elif Game.spin.is_empty() and not Game.knows("wheel"):
				hint = "미션을 %d개 더 마치면 돌릴 수 있어요" % (Data.WHEEL_LAMPS - Game.lamps)
		elif _aims_bell():
			ready = true
			hint = "" if Game.knows("contest") or not Game.can_ring() else "클릭해서 뽑기 대회 열기"
		elif near and machines.has(near.kind) and _faces(near):
			var machine: Machine = machines[near.kind]
			ready = machine.auto or not Net.is_taken(near.kind)
			if machine.auto:
				hint = "" if Game.knows("robot") else "클릭해서 로봇 응원하기"
			elif ready:
				hint = "클릭해서 %s 시작" % Data.MACHINES[machine.kind].name
			else:
				hint = _taken_text(near.kind)
		elif near and near.kind == "drawer" and _faces(near):
			ready = true
			hint = "클릭해서 서랍장 꾸미기"
		elif shopping:
			hint = "숫자 1을 눌러 '%s'를 사 보세요" % Data.upgrade("claw_aim").name
		elif not Game.knows(goal[2]):
			hint = goal[1]
		ready = ready or _aims_toy()
	var working := mode == Mode.WALK and near != null and not near.note.is_empty()
	# 설비가 움직이는 동안에는 연출이 가려지지 않게 안내를 하나만 보여 준다.
	if working and near.progress >= 0.0:
		hint = ""
	hud.set_hint(hint, atan2(way.x, -way.z) if _guide.visible and hint == goal[1] else NAN)
	hud.set_aimed(ready)
	hud.point_upgrades(shopping and mode == Mode.WALK)
	hud.set_work(near.note if working else "", near.progress if working else -1.0, near.icon if working else "")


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


## 빨리 달리면 시야가 조금 넓어지고, 탈것을 타고 옆으로 가면 살짝 기운다.
func _rush(delta: float) -> void:
	var going := player.velocity if mode == Mode.WALK else Vector3.ZERO
	var weight := 1.0 - exp(-delta * 5.0)
	_wide = lerpf(_wide, RUSH_FOV * smoothstep(RUSH_FROM, Data.WALK_SPEED[-1], going.length()), weight)
	var riding := Game.level("speed") >= 3
	_lean = lerpf(_lean, -(Basis(Vector3.UP, -look_yaw) * going).x * LEAN if riding else 0.0, weight)
	# 시야가 넓어져도 손과 가방은 같은 크기로 보이게 한다.
	var stretch := tan(deg_to_rad(camera.fov + _wide) / 2.0) / tan(deg_to_rad(camera.fov) / 2.0)
	_hands.scale = Vector3(stretch, stretch, 1.0)
	camera.fov += _wide
	camera.rotate_object_local(Vector3.BACK, _lean)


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
	_punch *= exp(-delta * 9.0)
	camera.fov = fov - PUNCH * _punch
	_rush(delta)
	_hands.sway(delta, player.velocity.length())
