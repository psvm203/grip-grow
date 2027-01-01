extends Node3D
## 게임 진행: 가게를 만들고, 주인공과 설비, 카메라, 화면을 연결한다.

enum Mode { TITLE, WALK, MACHINE, DRAWER }

## 기계에서 세게 맞았을 때 화면이 당겨지는 각도(시야각).
const PUNCH := 1.3
## 기계는 뒷벽을 따라 붙여 놓고, 추가로 설치한 기계는 맞은편에서 마주 본다. 두 줄 모두 가게의 한가운데를 기준으로 좌우가 똑같다.
const BACK_Z := -6.0
const FRONT_Z := 6.2
const MACHINE_GAP := 2.5
const MACHINE_SIZE := Vector2(2.4, 2.1)
## 이 빠르기(m/s)부터 시야가 넓어지고, 가장 빠를 때 이만큼(도) 넓어진다. LEAN은 이동속도 단계마다 옆으로 1m/s 움직일 때 기우는 정도(라디안)다.
const RUSH_FROM := 4.0
const RUSH_FOV := 9.0
const LEAN: Array[float] = [0.0, 0.0, 0.0, 0.0042, 0.0036, 0.0008]
## 한 자리에서 이어서 보여 주는 업그레이드 그림의 수.
const MOST_PICTURES := 5
## 추가로 설치한 기계는 처음 기계와 다른 색으로 보여 준다(색상환에서 돌리는 정도).
const HUES := {
	"claw_2": 0.16, "push_2": -0.2, "dart_2": 0.58, "gun_2": 0.4, "clip_2": 0.34, "yut_2": 0.3, "bowl_2": 0.36, "hoop_2": 0.5,
}
const ATM_AT := Vector3(-16.3, 0, 2.6)
const EXCHANGE_AT := Vector3(-15.4, 0, -6.4)
const DRAWER_AT := Vector3(-12.3, 0, -6.6)
const COUNTER_AT := Vector3(13.4, 0, 5.6)
## 거북이 직원이 쉬는 판매대 옆자리.
const TURTLE_AT := Vector3(10.9, 0, 2.6)
const WITHDRAW_TIME := 1.0
const EYE := 1.5
const FOV := 62.0
## 이보다 높이(m) 떠 있으면 설비를 쓸 수 없다.
const REACH_HEIGHT := 0.9
## 친구를 다시 건드릴 수 있을 때까지의 시간(밀리초).
const WAVE_REST := 450
## 호수 괴물을 처음 만나면 받는 스타. 톡 건드려 나오는 스타의 이만큼 배다.
const LAKE_GIFT := 30
## 크레딧을 다시 던질 수 있을 때까지의 시간(초).
const THROW_REST := 0.16
## 3인칭에서 카메라가 도는 중심의 높이와, 거기에서 물러나는 거리.
const PIVOT := 1.28
const BEHIND := Vector3(0.5, 0.35, 3.3)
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
var turtle: Turtle
var cabinet: DrawerCabinet
var current: Machine
var atm_show: AtmShow
var exchange_show: ExchangeShow
var shop: Shop
var counter_show: CounterShow
var together: Together
var lake: LakeMonster
var customer: Customer
var hidden: HiddenDoll
var showcase: Showcase
var _wide := 0.0
var _lean := 0.0
## 창을 연 동안 산 업그레이드.
var _bought: Array[String] = []
## 기계에서 무언가 맞았을 때 화면을 당기는 정도(0~1).
var _punch := 0.0
## 마지막으로 친구를 건드린 때와 크레딧을 던진 때(밀리초).
var _waved_at := 0
var _throw_rest := 0.0
## 3인칭 카메라가 물러난 정도(0~1). 벽이나 기계에 막히면 줄어든다.
var _back := 1.0

var _environment: WorldEnvironment
var _sun: DirectionalLight3D
var look_yaw := 0.0
var look_pitch := 0.0
## 자동 검사처럼 마우스를 가두면 안 되는 상황에서 끈다.
var capture_mouse := true

var _guide: Node3D
var _hands: Hands
var _view_from := Transform3D.IDENTITY
var _view_fov := 60.0
var _view_blend := 1.0
var _view_time := 1.0
var _withdraw := 0.0
## 크레딧으로 바꾸는 진행도(0~1)와 걸리는 시간(초). 바꾸지 않을 때는 진행도가 음수다.
var _exchange := -1.0
var _exchange_time := 1.0
## 들고 있는 지폐 한 장의 금액.
var _note := 0
var _flying_bill: Bill
## 피버 타임에서 마지막으로 센 남은 시간(초).
var _fever_tick := 0
var _sell_wait := 0.0
## 이번에 판매대에 이어서 올려놓은 인형 수.
var _hauled := 0
var _pick_wait := 0.0
## 방금 계산을 마친 인형의 값.
var _sold_price := 0.0
var _sold_wait := 0.0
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
	Showcase.warm_up(camera)
	hud.start_pressed.connect(start_game)
	hud.restart_pressed.connect(_restart)
	hud.leave_pressed.connect(leave)
	hud.window_changed.connect(func() -> void:
		_update_frozen()
		if hud.open_window() == null:
			_show_bought())
	hud.map.finished.connect(func() -> void:
		_update_frozen()
		_announce_shop())
	hud.settings.restart_requested.connect(_restart)
	hud.settings.title_requested.connect(_to_title)
	hud.trial_pressed.connect(_open_trials)
	hud.trials.upgrades_asked.connect(func(on: bool) -> void: _practice("모든 업그레이드!" if on else "모든 업그레이드 해제!", Game.practice_upgrades.bind(on), true))
	hud.trials.dolls_asked.connect(_collect_all)
	hud.trials.place_asked.connect(func(place: int) -> void: _practice("기계 시험장" if place == Game.TRIAL_ROOM else Data.SHOPS[place], Game.practice_at.bind(place), place == Game.practice_place))
	hud.drawer.closed.connect(leave)
	hud.drawer.cell_changed.connect(func(index: int) -> void: cabinet.select(index))
	Game.upgraded.connect(_on_upgraded)
	Game.fever_changed.connect(_on_fever)
	Game.order_changed.connect(_on_order)
	Game.hider_changed.connect(_on_hider)
	Net.found.connect(_on_found)
	Game.lucky_changed.connect(_on_lucky)
	Net.claimed.connect(_on_claimed)
	Net.entered.connect(_on_entered)
	Net.left.connect(_on_left)
	if Game.settings.fullscreen and DisplayServer.get_name() != "headless":
		SettingsWindow.apply_fullscreen()
	hud.show_title(FileAccess.file_exists(Game.save_path))
	_update_frozen()
	_play_music()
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


## 가게를 비운 동안 점원들이 번 스타를 건넨다.
func _welcome_back() -> void:
	var stars := Game.take_away_income()
	if stars <= 0.0:
		return
	await get_tree().create_timer(1.3).timeout
	if mode == Mode.TITLE:
		return
	Sfx.play("cheer")
	hud.toast("쉬는 동안 점원이 벌어 두었어요 +%s" % Data.short(stars), Color("d99a1e"), "ui_star", "ui_star")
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
				hud.bump(), TAU))


func _play_music() -> void:
	Sfx.play_music("title" if mode == Mode.TITLE else "fever" if Game.in_fever() else Data.SHOP_MUSIC[Game.level("shop")])


## 하던 가게를 저장하고 제목 화면으로 돌아간다. 친구의 가게에 와 있으면 거기에서 나온다.
func _to_title() -> void:
	if Net.is_guest():
		Net.close()
		return
	hud.close_windows()
	if Game.practicing:
		hud.transition("", func() -> void:
			Net.close()
			leave()
			_clear_world()
			Game.go_home()
			build_world()
			hud.show_practice()
			hud.refresh_all()
			_show_title())
		return
	hud.transition("", func() -> void:
		Net.close()
		leave()
		Game.save_game()
		Game.started = false
		_show_title())


## 시험 삼아 만든 기계들을 모아 둔 방으로 간다. 하던 가게는 저장된 그대로 두고 건드리지 않는다.
func _open_trials() -> void:
	hud.close_windows()
	hud.transition("기계 시험장", func() -> void:
		Net.close()
		_clear_world()
		Game.start_practice()
		build_world()
		hud.show_practice()
		hud.refresh_all()
		start_game())


## 시험장에서 무엇을 바꾸고 가게를 다시 짓는다. stay이면 서 있던 자리로 돌아온다.
func _practice(text: String, change: Callable, stay: bool) -> void:
	hud.close_windows()
	hud.transition(text, func() -> void:
		leave()
		var spot := player.global_position
		var look := Vector2(look_yaw, look_pitch)
		_clear_world()
		change.call()
		Net.invite_again()
		build_world()
		if stay:
			player.global_position = Vector3(spot.x, 0, spot.z)
			player.reset_physics_interpolation()
			turn_view(look.x, look.y)
		hud.show_practice()
		hud.refresh_all()
		_play_music())


func _collect_all() -> void:
	Game.practice_dolls()
	Net.invite_again()
	hud.close_windows()
	hud.refresh_all()
	hud.toast("모든 인형을 모았어요!", Color("8a6fd0"), "ui_album")
	Sfx.play("cheer")


func _show_title(notice := "") -> void:
	mode = Mode.TITLE
	hud.map.skip()
	hud.show_title(FileAccess.file_exists(Game.save_path), notice)
	_view_blend = 1.0
	_update_frozen()
	_play_music()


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
	hud.show_practice()
	hud.refresh_all()
	start_game()
	Net.ask_machines()
	hud.transition("%s 님의 %s에 왔어요!" % [Net.name_of(Net.HOST_ID), "시험장" if Game.in_trial_room() else "가게"], Callable(), true)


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
	hud.show_practice()
	hud.refresh_all()
	_show_title(reason)
	hud.transition("내 가게로 돌아왔어요", Callable(), true)


## 다른 사람에게 보여 줄 내 위치: [위치, 바라보는 방향, 기계를 조작하는 중인지]
func pose() -> Array:
	if current:
		var at := (stations[current.key] as Station).pad_position()
		if Net.rivals.has(current.key):
			# 겨루는 두 사람은 구경하는 사람이 그 사이로 볼 수 있게 떨어져 선다.
			at += current.global_basis.x * (0.75 if Net.rivals[current.key] == Net.my_id() else -0.75)
		return [at, current.global_rotation.y, true]
	return [player.global_position.snappedf(0.001), snappedf(look_yaw, 0.01), false]


## 다른 사람에게 보여 줄 내 가방과 손.
func look() -> Dictionary:
	var has_card := Game.level("card") > 0
	return {"dolls": Array(Game.bag_top()), "note": _note if Game.bill > 0 and not has_card else 0, "coin": 0 if has_card else Game.next_credit(Game.coins)}


# ------------------------------------------------------------------ 가게 만들기
func _clear_world() -> void:
	for machine: Machine in machines.values():
		machine.hand_in()
	machines.clear()
	stations.clear()
	turtle = null
	cabinet = null
	hidden = null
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
	_add_station("atm", facility("atm"), "ATM", Vector3(1.4, 2.0, 1.0), Vector3(0, 0, 1.95), 2.36, ATM_AT, PI / 2)
	_add_station("exchange", facility("exchange"), "크레딧 교환기", Vector3(1.3, 2.0, 0.95), Vector3(0, 0, 2.0), 2.56, EXCHANGE_AT)
	_add_station("counter", "machines/counter", "판매대", Vector3(2.8, 1.2, 1.2), Vector3(0, 0, 1.6), 2.75, COUNTER_AT, PI)
	_add_shows()
	var drawer := _add_station("drawer", "", "서랍장", Vector3(3.1, 2.4, 0.8), Vector3(0, 0, 1.5), 2.95, DRAWER_AT)
	cabinet = DrawerCabinet.new()
	drawer.add_child(cabinet)
	if Game.in_trial_room():
		for kind in TrialMachine.KINDS:
			_place_machine(kind)
		_last_machine = TrialMachine.KINDS[0]
	else:
		for kind in Data.KINDS:
			_place_machines(kind)
	_place_turtle()
	_place_luck()
	lake = null
	if shop.water:
		lake = LakeMonster.create(shop.water)
		lake.emerged.connect(func() -> void:
			if lake.global_position.distance_to(player.global_position) < 8.0:
				_punch = 1.6)
		world.add_child(lake)
	player = Player.new()
	player.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	player.position = START + Vector3(START_GAPS[Net.my_color()], 0, 0)
	player.crowd = together.crowd
	player.ceiling = shop.headroom()
	player.crashed.connect(func(id: int, push: Vector3) -> void: Net.bump(id, push))
	world.add_child(player)
	turn_view(0.8, -0.05)
	_guide = Toys.make("machines/pin_arrow", 2.6)
	(_guide as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(_guide as MeshInstance3D).set_instance_shader_parameter("glow", 0.35)
	world.add_child(_guide)
	_play_music()


## 놓지 않은 기계나 없는 거북이 직원 앞으로 인형이 남아 있으면 처음 기계로 옮긴다.
func _gather_leftovers() -> void:
	for key: String in Game.trays.keys():
		var kind := machine_kind(key)
		# 시험 기계의 출구에 놓인 인형은 시험장으로 돌아올 때까지 그대로 둔다.
		if TrialMachine.KINDS.has(kind):
			continue
		var known: bool = Game.level("turtle") > 0 if key == Turtle.TRAY else Game.machine_keys(kind).has(key)
		if not known and not Game.tray(key).is_empty():
			Game.tray(kind if Data.KINDS.has(kind) and Game.has_machine(kind) else "claw").append_array(Game.tray(key))
			Game.trays.erase(key)


## ATM, 크레딧 교환기, 판매대의 연출을 붙인다.
func _add_shows() -> void:
	_note = Data.ATM_NOTES[Game.level("atm")][0]
	_exchange = -1.0
	atm_show = AtmShow.create(stations.atm.model)
	stations.atm.add_child(atm_show)
	exchange_show = ExchangeShow.create(stations.exchange.model)
	exchange_show.wallet = _credit_place
	exchange_show.arrived.connect(func(_value: int, streak: int) -> void:
		Sfx.play("coin", 0.0, 1.0 + minf(streak, 16) * 0.045)
		_hands.bump_credits())
	stations.exchange.add_child(exchange_show)
	counter_show = CounterShow.new()
	counter_show.wallet = _wallet_place
	counter_show.paid.connect(func(price: float) -> void:
		_sold_price = price
		if not counter_show.muted:
			Sfx.play("ching", 0.0 if _near_station() == stations.counter else -8.0))
	counter_show.star_arrived.connect(func(streak: int) -> void:
		Sfx.play("star", 0.0, 1.0 + minf(streak, 20) * 0.04)
		hud.bump())
	stations.counter.add_child(counter_show)
	customer = Customer.new()
	stations.counter.add_child(customer)
	counter_show.customer = customer
	_on_hider()


## 화면 왼쪽 위 지갑이 있는 곳.
func _wallet_place() -> Transform3D:
	var up := tan(deg_to_rad(camera.fov / 2.0)) * 0.7
	var view := get_viewport().get_visible_rect().size
	return camera.global_transform * Transform3D(Basis.from_scale(Vector3.ONE * 0.08), Vector3(-0.86 * up * view.x / view.y, 0.86 * up, -0.7))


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


## ATM과 크레딧 교환기의 모델. 업그레이드할 때마다 모습이 바뀐다.
static func facility(id: String) -> String:
	var level := Game.level(id)
	return "machines/" + {"atm": "atm", "exchange": "exchanger"}[id] + ("_%d" % level if level > 0 else "")


static func machine_kind(key: String) -> String:
	return key.get_slice("_", 0)


## 기계가 놓일 자리와 방향. 그 가게에 있는 기계 종류의 수만큼 가운데에서 양쪽으로 나란히 늘어선다.
static func slot(key: String, shop_level: int) -> Transform3D:
	var trial := TrialMachine.KINDS.find(key)
	if trial >= 0:
		var row := ceili(TrialMachine.KINDS.size() / 2.0)
		var side := 1.0 if trial < row else -1.0
		return Transform3D(Basis.IDENTITY if side > 0.0 else Basis(Vector3.UP, PI), Vector3((trial % row - (row - 1) / 2.0) * side * MACHINE_GAP, 0, BACK_Z if side > 0.0 else FRONT_Z))
	var kinds := Data.KINDS.filter(func(kind: String) -> bool: return int(Data.MACHINES[kind].shop) <= shop_level)
	var x := (kinds.find(machine_kind(key)) - (kinds.size() - 1) / 2.0) * MACHINE_GAP
	if key == machine_kind(key):
		return Transform3D(Basis.IDENTITY, Vector3(x, 0, BACK_Z))
	return Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0, FRONT_Z))


## 산 만큼 기계를 놓는다. 이미 놓은 기계는 그대로 둔다. 새로 놓은 기계의 이름을 돌려준다.
func _place_machines(kind: String) -> Array[String]:
	var placed: Array[String] = []
	for key in Game.machine_keys(kind):
		if not machines.has(key):
			_place_machine(key)
			placed.append(key)
	return placed


func _place_machine(key: String) -> void:
	var kind := machine_kind(key)
	var station := Station.create(key, "", "", Vector3(2.4, 2.4, 2.1), Vector3(0, 0, 2.05), 3.2)
	station.reach = 0.95
	var machine := Machine.create(kind)
	machine.key = key
	machine.hue = HUES.get(key, Machine.info(kind).get("hue", 0.0))
	machine.mirror = not Net.runs(key)
	for mate: Machine in machines.values():
		if mate.kind == kind:
			mate.mates.append(machine)
			machine.mates.append(mate)
	station.add_child(machine)
	machine.message.connect(_on_machine_message.bind(machine))
	machine.sound.connect(_on_machine_sound.bind(machine))
	machine.impact.connect(_on_machine_impact.bind(machine))
	machine.won.connect(func(doll: int, boxed: bool) -> void:
		if machine == current:
			showcase.offer(doll, Game.collected[doll] == 0, boxed))
	machine.attempt_started.connect(func() -> void:
		if not machine.on_shift:
			Game.learn(kind))
	machines[key] = machine
	stations[key] = station
	station.name = "slot_" + key
	station.transform = slot(key, Game.level("shop"))
	# 그 자리에 있던 소품을 치운다.
	shop.make_room(Rect2(Vector2(station.position.x, station.position.z) - MACHINE_SIZE / 2.0, MACHINE_SIZE))
	world.add_child(station)


## 거북이 직원은 방 주인의 게임에서 움직인다.
func _place_turtle() -> void:
	if Game.level("turtle") == 0 or turtle:
		return
	turtle = Turtle.create(machines, shop, TURTLE_AT)
	turtle.follows = Net.is_guest()
	world.add_child(turtle)
	turtle.arrived.connect(_sell)


func _on_upgraded(id: String) -> void:
	if id == "shop":
		hud.close_windows()
		Sfx.play("move_shop")
		hud.transition("", func() -> void:
			leave()
			if Game.practicing:
				Game.practice_at(Game.level("shop"))
				hud.show_practice()
			build_world()
			Game.save_game()
			hud.refresh_all()
			hud.map.play(Game.level("shop") - 1, Game.level("shop"))
			_update_frozen())
	elif id.ends_with("_add"):
		_install(id.trim_suffix("_add"))
	elif id == "turtle" and turtle == null:
		_place_turtle()
		Effects.burst(world, turtle.global_position + Vector3(0, 0.8, 0), Color("ffe28a"), 30)
	elif id in ["atm", "exchange"]:
		var station: Station = stations[id]
		station.set_model(facility(id))
		Effects.burst(world, station.to_global(Vector3(0, 1.6, 0.7)), Color("ffe28a"), 30)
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
		var keys := _improved_by(id).filter(func(key: String) -> bool: return stations.has(key) or key == Turtle.TRAY and turtle != null)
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
				elif (stations.has(key) or key == Turtle.TRAY and turtle != null) and (current == null or machines.get(key) != current):
					_pop_picture(picture, turtle.global_position + Vector3(0, 1.6, 0) if key == Turtle.TRAY else (stations[key] as Station).to_global(Vector3(0, 2.0, 1.45) if machines.has(key) else Vector3(0, 1.9, 0.8))))
	_bought.clear()


## 업그레이드로 좋아진 것이 있는 자리.
func _improved_by(id: String) -> Array:
	var info := Data.upgrade(id)
	if info.has("kind"):
		var only_first := id.ends_with("_wait") or id.ends_with("_clerk")
		return machines.keys().filter(func(key: String) -> bool: return key == info.kind if only_first else machine_kind(key) == info.kind)
	return {"atm": ["atm"], "exchange": ["exchange"], "coin": ["exchange"], "price": ["counter"], "order": ["counter"], "turtle": [Turtle.TRAY]}.get(id, [])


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


func _install(kind: String) -> void:
	var toys := shop.toys.size()
	for key in _place_machines(kind):
		Effects.burst(world, (stations[key] as Station).to_global(Vector3(0, 2, 1.2)), Color("ffe28a"), 40)
	# 소품이 치워졌으면 그 뒤에 숨어 있던 인형도 다른 곳에 숨는다.
	if shop.toys.size() != toys:
		_on_hider()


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
		celebrate(machine)


## 맞은 자리에서 반짝이가 튀고 화면이 살짝 당겨졌다 돌아온다.
func _on_machine_impact(at: Vector3, power: float, color: Color, machine: Machine) -> void:
	if machine != current:
		return
	_punch = maxf(_punch, power)
	Effects.burst(world, machine.to_global(at), color, 3 + int(power * 9.0), "sparkle", 0.9 + power * 1.3, 0.07 + power * 0.06)


## 인형이 나온 기계 앞에 반짝이를 뿌린다.
func celebrate(machine: Machine) -> void:
	Effects.burst(world, machine.to_global(Machine.TRAY_AT + Vector3(0, 0.3, 0.1)), Color("fff0a8"), 14, "sparkle", 2.2)


# ------------------------------------------------------------------ 피버 타임, 손님, 숨은 인형
func _on_fever(on: bool) -> void:
	if mode == Mode.TITLE:
		return
	Sfx.play("fever_start" if on else "fever_end")
	_play_music()
	if not on:
		Game.learn("fever")
		return
	for machine: Machine in machines.values():
		if machine.global_position.distance_to(camera.global_position) < 11.0:
			Effects.confetti(world, machine.to_global(Vector3(0, 2.7, 1.1)), 34)


## 피버 타임이 끝나기 직전에는 1초마다 점점 높은 소리로 재촉한다.
func _count_fever() -> void:
	if not Game.in_fever():
		return
	var left := ceili(Game.fever_left)
	if left != _fever_tick and left <= Hud.FEVER_LAST:
		Sfx.play("beep", 0.0, 1.0 + 0.09 * (Hud.FEVER_LAST - left))
	_fever_tick = left


func _on_lucky() -> void:
	_place_luck()
	if Game.lucky.is_empty() or mode == Mode.TITLE:
		return
	Sfx.play("order_come", 0.0, 1.25)
	hud.toast("행운의 기계! 별이 뜬 %s 인형을 %d개씩 줘요" % [Data.with_eun(Data.MACHINES[machine_kind(Game.lucky)].name), Data.LUCKY_COPIES], Color("d99a1e"), "ui_star")


## 행운의 기계 위에 별을 띄운다.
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


## 손님이 왔거나 돌아간다. 주문한 인형을 받는 모습은 판매대가 보여 준다(CounterShow.sell).
func _on_order(happy: bool) -> void:
	if not Game.order.is_empty():
		customer.come()
		if mode != Mode.TITLE:
			Sfx.play("order_come")
	elif not happy:
		customer.go()


func _on_hider() -> void:
	if is_instance_valid(hidden) and not hidden.leaving:
		hidden.leave()
	if Game.hider.is_empty():
		return
	hidden = HiddenDoll.create(Game.hider, shop)
	world.add_child(hidden)


func _aims_hidden() -> bool:
	return is_instance_valid(hidden) and mode == Mode.WALK and hidden.is_aimed(_sight(), -camera.global_basis.z)


func _on_found(id: int, by: int, doll: int, fresh: bool, bagged: bool) -> void:
	var mine := by == Net.my_id()
	if is_instance_valid(hidden) and hidden.id == id:
		var goal := func() -> Transform3D: return Transform3D(Basis.from_scale(Vector3.ONE * 0.2), _grasp())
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
	if hud.map.playing():
		if event is InputEventKey and event.pressed and not event.echo:
			hud.map.skip()
		return
	if mode == Mode.TITLE:
		if hud.open_window():
			if event.is_action_pressed("back") and not hud.open_window().step_back():
				hud.close_windows()
		elif event.is_action_pressed("back"):
			hud.open_settings()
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
		elif event.is_action_pressed("menu_looks"):
			hud.open_looks()
	if hud.open_window():
		return
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var press := event.is_action_pressed("action")
	match mode:
		Mode.WALK:
			if event.is_action_pressed("view"):
				Game.settings.third = not Game.settings.third
				_change_view(0.3)
				_update_frozen()
			elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
				_throw()
			# 제트부츠를 신으면 스페이스바는 날아오르는 데 쓴다.
			elif click or press and Game.level("speed") != Player.JET or event.is_action_pressed("interact"):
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


## 앞에 있는 것을 쓴다. 쓸 것이 없으면 톡 건드린다.
func _interact() -> void:
	if _aims_hidden():
		Game.learn("hider")
		Net.find(hidden.id)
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
		Net.claim(near.kind)
	_update_frozen()


## 크레딧 하나를 바라보는 쪽으로 던진다. 신용카드가 있으면 줄지 않는다.
func _throw() -> void:
	var has_card := Game.level("card") > 0
	if not has_card and Game.coins <= 0 or _throw_rest > 0.0:
		return
	_throw_rest = THROW_REST
	if not has_card:
		Game.add_credit(-1)
	var from := camera.to_global(Vector3(0.22, -0.2, -0.45))
	if is_third():
		from = player.avatar.credit_place().origin + Vector3(0, 0.25, 0)
	# 손은 눈보다 비켜 있으므로 바라보는 곳을 향해 던진다.
	var speed := ThrownCredit.launch((_sight() - camera.global_basis.z * 7.0 - from).normalized())
	var thrown := ThrownCredit.create(from, speed, _strike)
	thrown.water = shop.water
	thrown.sunk = func(at: Vector3) -> void:
		lake.drop(1, at)
		Net.hit("water", 0)
	world.add_child(thrown)
	Net.throw_credit(from, speed)
	Sfx.play("throw", 0.0, 1.5)


## 던진 크레딧이 지나간 선분에 누가 있었는지 살핀다. 사람과 점원이 맞으면 모두에게 알리고, 소품은 내 화면에서만 건드린다.
func _strike(from: Vector3, way: Vector3, reach: float) -> bool:
	var friend := together.aimed_friend(from, way, reach)
	if friend:
		Net.hit(str(friend), 0)
		return true
	var targets := hit_targets()
	for what: String in targets:
		if targets[what].is_aimed(from, way, reach):
			Net.hit(what, randi() % 1000)
			return true
	var index := shop.aimed_toy(from, way, reach)
	# 분수대와 호수에는 맞지 않고 물에 빠진다.
	if index < 0 or Shop.WATERS.has(shop.toys[index].kind):
		return false
	_poke_toy(index)
	return true


## 크레딧에 맞으면 말을 하는 인형들: 이름 → 인형. 기계의 점원은 기계의 이름으로 부른다.
func hit_targets() -> Dictionary:
	var result := {"customer": customer, "keeper": counter_show}
	if turtle:
		result.turtle = turtle
	if lake and lake.up:
		result.monster = lake
	for key: String in machines:
		if machines[key].clerk:
			result[key] = machines[key].clerk
	return result


## 물에 빠진 크레딧이 number개가 되었다. 다 모이면 괴물이 던진 사람 쪽으로 나와 크레딧을 돌려준다. 처음 만났으면 스타도 준다.
func feed_lake(number: int, by: int) -> void:
	if lake == null or number == 0:
		return
	if number < LakeMonster.GOAL:
		if number > 1:
			lake.drop(number, lake.global_position)
		return
	var mine := by == Net.my_id()
	var gift := number > LakeMonster.GOAL
	var hand := Callable()
	if mine and Game.level("card") == 0:
		Game.add_credit(LakeMonster.GOAL)
		hand = func() -> Transform3D: return Transform3D(Basis(), player.global_position + Vector3(0, 1.1, 0))
	lake.rise(player.global_position if mine else together.place_of(by), gift, hand)
	if gift:
		await get_tree().create_timer(LakeMonster.BOIL + 3.0).timeout
		if lake and mode != Mode.TITLE:
			Sfx.play("cheer")
			_rain_stars(14, lake.global_position + lake.global_basis.z * 1.4 + Vector3(0, 1.8, 0))
			if not Net.is_guest():
				Game.add_money(Data.nice(Game.tip_stars() * LAKE_GIFT))


## 방 주인의 게임에서 물에 빠진 크레딧을 센다. 이 가게에서 괴물을 처음 만나면 GOAL보다 하나 많게 알려 스타를 준다.
func count_drop() -> int:
	if lake == null:
		return 0
	var number := lake.count()
	if number == LakeMonster.GOAL and not Game.learned.has("monster"):
		Game.learn("monster")
		return number + 1
	return number


## 누가 던진 크레딧에 맞아 화면이 움찔한다.
func flinch() -> void:
	_punch = 2.6


## 바라보고 있는 친구, 점원, 손님, 소품을 톡 건드린다.
func _poke() -> void:
	var from := _sight()
	var way := -camera.global_basis.z
	var buddy := together.aimed_friend(from, way)
	if buddy:
		if Time.get_ticks_msec() - _waved_at > WAVE_REST:
			_waved_at = Time.get_ticks_msec()
			Net.wave(buddy)
		return
	for doll: Node3D in hit_targets().values():
		if doll.is_aimed(from, way):
			doll.poke()
			return
	var index := shop.aimed_toy(from, way)
	if index >= 0:
		_poke_toy(index)


## 소품을 건드린다. 가끔 숨어 있던 스타가 튀어나온다.
func _poke_toy(index: int) -> void:
	var at: Variant = shop.poke(index)
	if at == null:
		return
	var stars := Game.tip_stars()
	Net.tip()
	Sfx.play("star")
	Effects.set_icon(Effects.float_text(world, Vector3(at.x, minf(at.y + 0.3, 1.9), at.z), "+" + Data.short(stars), Color("ffe48a"), 0.4), "ui_star")


func _aims_clerk() -> bool:
	return machines.values().any(func(machine: Machine) -> bool: return machine.clerk != null and machine.clerk.is_aimed(_sight(), -camera.global_basis.z))


func _aims_toy() -> bool:
	var from := _sight()
	var way := -camera.global_basis.z
	return hit_targets().values().any(func(doll: Node3D) -> bool: return doll.is_aimed(from, way)) or shop.aimed_toy(from, way) >= 0 or together.aimed_friend(from, way) > 0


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
	Sfx.play("click")
	_update_frozen()


func _taken_text(key: String) -> String:
	if Net.rivals.has(key):
		return "%s 님과 %s 님이 겨루는 중이에요" % [Net.name_of(Net.occupants.get(key, 0)), Net.name_of(Net.rivals[key])]
	return "%s 님이 뽑는 중이에요" % Net.name_of(Net.occupants.get(key, 0))


func leave() -> void:
	if _should_leave():
		Game.learn("leave")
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


## 처음 뽑은 인형이 생겨 기계에서 나가는 법을 알려 줄 때인지.
func _should_leave() -> bool:
	return mode == Mode.MACHINE and current != null and turtle == null and not Game.knows("leave") and not (Game.bag.is_empty() and Game.tray(current.key).is_empty())


func _update_frozen() -> void:
	player.frozen = mode != Mode.WALK or hud.open_window() != null or hud.map.playing()
	player.visible = mode != Mode.MACHINE and mode != Mode.DRAWER
	_hands.visible = mode == Mode.WALK and not is_third() or mode == Mode.MACHINE
	_hands.busy = mode == Mode.MACHINE
	var walking := mode == Mode.WALK and hud.open_window() == null and not hud.map.playing()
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


func is_third() -> bool:
	return Game.settings.third


## 바라보는 선이 시작하는 곳. 3인칭에서는 카메라와 주인공 사이에 있는 것을 건너뛴다.
func _sight() -> Vector3:
	var from := camera.global_position
	if is_third():
		var way := -camera.global_basis.z
		from += way * maxf(0.0, (player.global_position + Vector3(0, PIVOT, 0) - from).dot(way))
	return from


## 손에 쥔 것이 있는 곳. 1인칭에서는 화면 아래의 손, 3인칭에서는 캐릭터의 손이다.
func _credit_place() -> Transform3D:
	return player.avatar.credit_place() if is_third() else _hands.credit_place()


func _bill_place(index: int) -> Transform3D:
	return player.avatar.bill_place().translated(Vector3(0, index * 0.02, 0)) if is_third() else _hands.bill_place(index)


func _load_place() -> Vector3:
	return player.avatar.load_place() if is_third() else _hands.load_place()


## 인형을 챙길 때 인형이 날아가는 곳.
func _grasp() -> Vector3:
	return player.avatar.load_place() if is_third() else _ahead(0.45, 0.6)


# ------------------------------------------------------------------ 진행
func _near_station() -> Station:
	var best: Station = null
	# 날아다니는 동안에는 아래의 설비를 쓰지 않는다.
	if player.global_position.y > REACH_HEIGHT:
		return null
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
	_throw_rest -= delta
	_move_camera(delta)
	FeverLights.update(delta)
	if mode == Mode.TITLE:
		_guide.visible = false
		return
	var near := _near_station()
	for key: String in stations:
		(stations[key] as Station).set_active(stations[key] == near)
	counter_show.watch = player.global_position
	counter_show.muted = mode == Mode.MACHINE
	customer.watch = player.global_position
	_run_atm(near, delta)
	_run_exchanger(near, delta)
	_run_counter(near, delta)
	_update_wallet()
	_run_pickup(near, delta)
	_flush_sales(delta)
	_update_guide(near)
	if current:
		hud.update_machine(current)
	_count_fever()
	hud.stars_on_the_way = counter_show.pending


func _run_atm(near: Station, delta: float) -> void:
	var atm: Station = stations.atm
	if near != atm or not Game.can_withdraw():
		_withdraw = 0.0
		atm_show.work(-1.0)
		atm.progress = -1.0
		if Game.level("card") > 0:
			atm.note = "신용카드가 있어서 인출하지 않아도 돼요"
		else:
			atm.note = "인출한 돈을 크레딧으로 바꿔 오세요" if Game.bill > 0 else "손에 든 크레딧을 쓰면 다시 인출할 수 있어요"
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
		Effects.fly(bill, _bill_place.bind(i), 0.45, 0.12, bill.queue_free)
	_flying_bill = bills[0]


## 손에 든 지폐와 크레딧을 맞춘다. 교환기에 넣었거나 날아오는 중인 것은 뺀다.
func _update_wallet() -> void:
	var has_card := Game.level("card") > 0
	var notes := 0 if has_card or _exchange >= 0.0 or is_instance_valid(_flying_bill) else _notes_left()
	var credits := 0 if has_card else maxi(0, Game.coins - exchange_show.flying)
	_hands.show_bills(_note, notes)
	_hands.show_credits(credits)
	player.show_wallet(_note if notes > 0 else 0, credits)


func _notes_left() -> int:
	return ceili(float(Game.bill) / _note)


## 원 안에 들어가면 지폐를 모두 넣고, 다 바뀔 때까지 서 있으면 크레딧을 받는다. 그 전에 떠나면 지폐를 돌려받는다.
func _run_exchanger(near: Station, delta: float) -> void:
	var box: Station = stations.exchange
	exchange_show.near = near == box
	box.icon = ""
	box.progress = -1.0
	if near == box and Game.bill > 0 and Game.level("card") == 0 and not is_instance_valid(_flying_bill):
		if _exchange < 0.0:
			var places: Array[Transform3D] = []
			for i in _notes_left():
				places.append(_bill_place(i))
			exchange_show.begin(_note, places, Game.exchange_coins())
			_exchange = 0.0
			_exchange_time = Game.exchange_time()
		_exchange += delta / _exchange_time
		exchange_show.work(_exchange)
		box.note = "%s 교환 중" % Data.won(Game.bill)
		box.progress = minf(_exchange, 1.0)
		if _exchange >= 1.0:
			_exchange = -1.0
			var had := Game.coins
			var bonus := Game.exchange()
			exchange_show.finish(Game.coins - had, bonus)
			Game.learn("exchange")
		return
	if _exchange >= 0.0:
		_exchange = -1.0
		_to_hand(exchange_show.cancel())
	if exchange_show.flying > 0:
		box.note = "+%d" % exchange_show.flying
		box.icon = "ui_credit"
	elif Game.level("card") > 0:
		box.note = "신용카드가 있어서 바꾸지 않아도 돼요"
	else:
		box.note = "" if Game.can_play() or Game.bill > 0 else "ATM에서 돈을 찾아 오세요"


func _run_counter(near: Station, delta: float) -> void:
	_sell_wait -= delta
	var counter: Station = stations.counter
	if near != counter:
		_hauled = 0
	if near != counter or Game.bag.is_empty() or _sell_wait > 0.0:
		return
	_sell_wait = clampf(1.4 / Game.bag.size(), 0.05, 0.22)
	var from := _load_place()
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
	show_sale(doll, from, price, Game.sale_reward, hurry, true, wanted)
	Net.tell_sale(doll, from, price, Game.sale_reward, hurry, Net.HOST_ID, wanted)


## 거북이 직원이 싣고 온 인형을 판다.
func _sell(doll: int, at: Vector3) -> void:
	if Net.is_guest():
		return
	var wanted := Game.is_wanted(doll)
	var price := Game.sell(doll)
	show_sale(doll, at, price, Game.sale_reward, 0.6, false, wanted)
	Net.tell_sale(doll, at, price, Game.sale_reward, 0.6, 0, wanted)


## 판매대가 멀거나 바쁘면 연출을 건너뛰고 금액만 더한다. reward는 팔면서 마친 미션의 보상이다.
func show_sale(doll: int, from: Vector3, price: float, reward: float, hurry: float, to_player: bool, wanted: bool) -> void:
	if wanted or counter_show.has_room() and camera.global_position.distance_to(from) < 15.0:
		counter_show.sell(doll, from, price, reward, hurry, to_player, wanted)
		return
	_sold_price = price
	counter_show.add_up(price + reward)
	if mode != Mode.MACHINE:
		Sfx.play("sell", -8.0)


## 방금 판 인형 하나의 값을 판매대 위에 띄운다. 모두 더한 금액은 계산대에 나온다.
func _flush_sales(delta: float) -> void:
	_sold_wait -= delta
	if _sold_price > 0.0:
		if not is_instance_valid(_sale_label):
			_sale_label = Effects.big_text(world, (stations.counter as Station).to_global(Vector3(-0.28, 1.66, 0.2)), 0.135, Color("ffe48a"))
		_sale_label.text = "+" + Data.short(_sold_price)
		_sold_price = 0.0
		_sold_wait = 0.9
		Effects.set_icon(_sale_label, "ui_star")
		_sale_label.scale = Vector3.ONE * 1.25
		_sale_label.transparency = 0.0
		(_sale_label.get_node("Icon") as Sprite3D).transparency = 0.0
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
	if near == null or not machines.has(near.kind) or _pick_wait > 0.0:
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
		Effects.fly_doll(world, doll, machine.to_global(Machine.TRAY_AT), _grasp(), 0.22)


## 다음에 갈 곳: [설비, 안내 문구, 할 일의 이름]
func _next_goal() -> Array:
	var waiting := ""
	if turtle == null:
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
			if Net.is_taken(machine) and machine_kind(key) == machine_kind(machine) and not Net.is_taken(key):
				machine = key
		return [machine, "%s 앞에서 클릭하세요" % Machine.info(machine_kind(machine)).name, machine_kind(machine)]
	if Game.bill > 0:
		return ["exchange", "크레딧 교환기에 지폐를 넣으세요", "exchange"]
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
		if _aims_hidden():
			ready = true
			hint = "" if Game.knows("hider") else "클릭해서 숨은 인형 찾기"
		elif near and machines.has(near.kind) and _faces(near):
			var machine: Machine = machines[near.kind]
			var rival := Net.can_challenge(near.kind)
			ready = rival or not Net.is_taken(near.kind)
			if rival:
				hint = "클릭해서 %s 님에게 도전" % Net.name_of(Net.occupants[near.kind])
			elif ready:
				hint = "클릭해서 %s 시작" % Machine.info(machine.kind).name
			else:
				hint = _taken_text(near.kind)
		elif near and near.kind == "drawer" and _faces(near):
			ready = true
			hint = "클릭해서 서랍장 꾸미기"
		elif shopping:
			hint = "숫자 1을 눌러 '%s'를 사 보세요" % Data.upgrade("claw_aim").name
		elif not Game.knows(goal[2]):
			hint = goal[1]
		if not ready and _aims_toy():
			ready = true
			if not Game.knows("cheer") and _aims_clerk():
				hint = "E를 눌러 점원 응원하기"
	var working := mode == Mode.WALK and near != null and not near.note.is_empty()
	# 설비가 움직이는 동안에는 연출이 가려지지 않게 안내를 하나만 보여 준다.
	if working and near.progress >= 0.0:
		hint = ""
	var leaving := _should_leave()
	if leaving:
		hint = "Esc를 눌러 기계에서 나가세요"
	hud.point_leave(leaving)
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
		var from := Vector3(sin(time * 0.25) * 1.6, 2.7, 1.9)
		return Transform3D(Basis.IDENTITY, from).looking_at(Vector3(0, 1.75, -6.0))
	# 물리 주기 사이의 위치를 써야 걸을 때 화면이 떨리지 않는다.
	var feet := player.get_global_transform_interpolated().origin
	var turn := Basis.from_euler(Vector3(look_pitch, look_yaw, 0))
	if is_third():
		return Transform3D(turn, feet + Vector3(0, PIVOT, 0) + turn * BEHIND * _back)
	return Transform3D(turn, feet + Vector3(0, EYE, 0))


## 3인칭 카메라가 벽이나 기계, 바닥을 뚫지 않게 당긴다. 막히면 바로 다가가고, 트이면 천천히 물러난다.
func _keep_behind(delta: float) -> void:
	var pivot := player.get_global_transform_interpolated().origin + Vector3(0, PIVOT, 0)
	var reach := Basis.from_euler(Vector3(look_pitch, look_yaw, 0)) * BEHIND
	var free := 1.0
	var query := PhysicsRayQueryParameters3D.create(pivot, pivot + reach * 1.1, 1)
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		free = clampf((pivot.distance_to(wall.position) - 0.25) / reach.length(), 0.08, 1.0)
	if reach.y < 0.0:
		free = minf(free, (pivot.y - 0.22) / -reach.y)
	elif shop.has_ceiling():
		free = minf(free, maxf(0.08, (shop.height() - 0.3 - pivot.y) / maxf(reach.y, 0.01)))
	_back = minf(free, lerpf(_back, free, 1.0 - exp(-delta * 6.0)))


func _wanted_fov() -> float:
	return {Mode.TITLE: 42.0, Mode.WALK: FOV}.get(mode, 48.0)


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
	_lean = lerpf(_lean, -(Basis(Vector3.UP, -look_yaw) * going).x * LEAN[Game.level("speed")], weight)
	# 시야가 바뀌어도 손과 가방은 같은 크기로 보이게 한다.
	var stretch := tan(deg_to_rad(camera.fov + _wide) / 2.0) / tan(deg_to_rad(FOV) / 2.0)
	_hands.scale = Vector3(stretch, stretch, 1.0)
	camera.fov += _wide
	camera.rotate_object_local(Vector3.BACK, _lean)


func _move_camera(delta: float) -> void:
	if is_third():
		_keep_behind(delta)
	var view := _wanted_view()
	var fov := _wanted_fov()
	if _view_blend < 1.0:
		_view_blend = minf(1.0, _view_blend + delta / _view_time)
		var weight := smoothstep(0.0, 1.0, _view_blend)
		view = _view_from.interpolate_with(view, weight)
		fov = lerpf(_view_fov, fov, weight)
	camera.global_transform = view
	# 카메라가 너무 다가오면 캐릭터가 화면을 가리지 않게 그림자만 남긴다.
	player.show_self(is_third() and mode == Mode.WALK and view.origin.distance_to(player.global_position + Vector3(0, PIVOT, 0)) > 0.8)
	_punch *= exp(-delta * 9.0)
	camera.fov = fov - PUNCH * _punch
	_rush(delta)
	_hands.sway(delta, player.velocity.length())
