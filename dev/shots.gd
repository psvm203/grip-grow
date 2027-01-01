extends Node
## 게임의 여러 장면을 찍어 그림으로 저장한다(화면 확인용). 실제 저장 파일은 건드리지 않는다.
##   godot --path . res://dev/shots.tscn -- out=폴더 shop=0 only=walk,claw set=claw_aim:1 players=2

var out := "user://shots"
var shop := 0
var only: PackedStringArray = []
var progress := 0.0
var fixed: PackedStringArray = []
## 점원을 찍을 기계. 비어 있으면 모두 찍는다.
var kinds: PackedStringArray = []
## 지금까지 뽑은 인형 수. 비워 두면 가게에 맞춘다.
var dolls := -1
var main: Node


func _ready() -> void:
	for text in OS.get_cmdline_user_args():
		var value := text.get_slice("=", 1)
		match text.get_slice("=", 0):
			"out": out = value
			"shop": shop = int(value)
			"only": only = value.split(",")
			"level": progress = float(value)
			"set": fixed = value.split(",")
			"kinds": kinds = value.split(",")
			"players": Game.players = int(value)
			"dolls": dolls = int(value)
	DirAccess.make_dir_recursive_absolute(out)
	Game.save_path = "user://shots_save.json"
	Net.profile_path = "user://shots_profile.json"
	Game.erase_save()
	Game.saving_enabled = false
	Game.events_enabled = false
	seed(7)
	for item in Data.UPGRADES:
		Game.levels[item.id] = floori(item.max * progress + 0.001)
	Game.levels["shop"] = shop
	for item in fixed:
		Game.levels[item.get_slice(":", 0)] = int(item.get_slice(":", 1))
	Game.money = floorf(12345.0 * pow(30.0, shop))
	Game.coins = 10
	Game.bag.assign([8, 16, 0].slice(0, Game.bag_size()))
	if progress > 0.0 or shop > 0:
		for i in Data.PLAIN_DOLLS.size():
			Game.collected[i] = [130, 45, 12, 3, 0][i % 5] if Data.DOLLS[i].grade <= Data.top_grade(shop) else 0
			Game.collected[Data.shiny(i)] = int(i % 7 == 1 and Game.collected[i] > 0)
		Game.total_dolls = 640 * shop
		for i in Game.DRAWER_CELLS:
			Game.drawer[i] = {"doll": (i * 5) % Data.PLAIN_DOLLS.size(), "wear": i % 8, "wear_color": (i * 3) % 8, "prop": (i * 2 + 1) % 8, "paper": i % 6, "paper_color": (i * 3 + 1) % 8}
	if dolls >= 0:
		Game.total_dolls = dolls
	# main의 _ready가 저장을 읽지 않도록 저장 경로를 바꿔 두었다.
	main = load("res://scenes/main.tscn").instantiate()
	main.capture_mouse = false
	add_child(main)
	await _wait(1.2)
	await _shot("title")
	if _wants("title_save"):
		main.hud.show_title(true)
		await _wait(0.3)
		await _shot("title_save")
	main.start_game()
	await _wait(1.5)
	await _shot("start")
	# 이름, 서 있는 곳, 바라보는 각도(도). 0도는 기계가 있는 안쪽, 180도는 입구 쪽이다.
	for spot: Array in [["atm", main.stations.atm.to_global(Vector3(0.5, 0, 2.6)), 90], ["exchange", main.stations.exchange.to_global(Vector3(0.5, 0, 2.6)), 0], ["back_row", Vector3(0, 0, 4.6), 0], ["front_row", Vector3(0, 0, -4.4), 180],
			["counter", main.stations.counter.to_global(Vector3(0, 0, 2.6)), 180], ["counter_side", main.stations.counter.to_global(Vector3(2.6, 0, 3.0)), 215], ["left", Vector3(9, 0, 0.5), 90], ["right", Vector3(-9, 0, 0.5), -90], ["door", Vector3(-9, 0, 0), 150], ["machine", main.stations.claw.pad_position(), 0],
			["corner", Vector3(-15.5, 0, 0.0), -62], ["corner_2", Vector3(15.5, 0, 0.5), 62]]:
		if not _wants(spot[0]):
			continue
		main.player.global_position = spot[1]
		main.player.reset_physics_interpolation()
		main.turn_view(deg_to_rad(spot[2]), -0.08)
		await _wait(0.6)
		await _shot(spot[0])
	# 설비 연출은 여러 장을 이어서 찍는다.
	for show: Array in [["show_atm", "atm", 12, 0.12], ["show_exchange", "exchange", 16, 0.7 if progress == 0.0 else 0.16], ["show_counter", "counter", 16, 0.11]]:
		if not _wants(show[0]):
			continue
		Game.bag.assign([])
		Game.bill = 0
		Game.levels.card = 0
		if show[1] == "exchange":
			Game.coins = 0
			Game.withdraw()
		elif show[1] == "counter":
			Game.bag.assign([4, 1, 0, 2, 3, 6, 1, 0].slice(0, Game.bag_size()))
		Game.bag_changed.emit()
		Game.wallet_changed.emit()
		main.player.global_position = main.stations[show[1]].pad_position()
		main.player.reset_physics_interpolation()
		main.turn_view(main.stations[show[1]].global_rotation.y, -0.06)
		# 저장하는 동안 연출이 끊기지 않게 다 찍은 뒤에 한꺼번에 저장한다.
		var frames: Array[Image] = []
		for i: int in show[2]:
			await _wait(show[3])
			await RenderingServer.frame_post_draw
			frames.append(get_viewport().get_texture().get_image())
		for i in frames.size():
			frames[i].resize(960, 540)
			frames[i].save_jpg("%s/s%d_%s_%02d.jpg" % [out, shop, show[0], i], 0.9)
	if _wants("hands"):
		await _hand_scenes()
	main.turn_view(0.0, -0.1)
	for kind in Data.KINDS:
		if not Game.has_machine(kind) or not _wants(kind):
			continue
		main.player.global_position = main.stations[kind].pad_position()
		main.turn_view(0.0, 0.0)
		await _wait(0.2)
		main._interact()
		main._mouse_aim = false
		await _wait(1.6)
		await _shot(kind)
		var bot := MachineBot.new(main.current)
		for i in 200:
			bot.drive(1.0 / 60.0)
			main.set_physics_process(false)
			await get_tree().physics_frame
			if main.current.attempts > 0 and i % 4 == 0 and i > 60 and main.current.busy():
				break
		await _wait(0.5)
		await _shot(kind + "_play")
		if kind == "push" and _wants("push_reach"):
			var pushing: PushMachine = main.current
			pushing.state = PushMachine.State.EXTEND
			while pushing.state == PushMachine.State.EXTEND:
				await get_tree().physics_frame
			await _shot("push_reach")
			while pushing.busy():
				await get_tree().physics_frame
		if kind == "push" and _wants("push_turn"):
			var push: PushMachine = main.current
			for side: float in [-1.0, 1.0]:
				var toy: ShelfMachine.Toy = push.standing(1).filter(func(other: ShelfMachine.Toy) -> bool: return push.is_front(other) and other.x * side > 0.2)[0]
				push.rod = Vector2(toy.x + side * 0.09, push.toy_center(toy).y)
				push.input_fire = true
				await _wait(0.1)
				while push.busy():
					await get_tree().physics_frame
			await _shot("push_turn")
		if kind == "gun" and _wants("gun_load"):
			var gun: GunMachine = main.current
			main.set_physics_process(true)
			gun.input_fire = true
			while not gun.is_loading():
				gun.input_fire = true
				await get_tree().physics_frame
			await _shot("gun_load")
		if kind == "yut" and _wants("yut_scenes"):
			await _yut_scenes(main.current)
		if kind == "hoop" and _wants("hoop_scenes"):
			await _hoop_scenes(main.current)
		if kind == "claw":
			var claw: ClawMachine = main.current
			claw.state = ClawMachine.State.CARRY
			claw.height = ClawMachine.TOP
			claw.pos = Vector2(0.5, 0.0)
			claw._held.clear()
			claw._upset = 9.0
			await _wait(0.25)
			await _shot("claw_sad")
			if _wants("claw_hold"):
				await _hold_scenes(claw)
		main.set_physics_process(true)
		main.leave()
	if _wants("fun"):
		await _fun_scenes()
	if _wants("drawer"):
		main.player.global_position = main.stations.drawer.pad_position()
		main.turn_view(0.0, 0.0)
		await _wait(0.2)
		main._interact()
		await _wait(1.4)
		await _shot("drawer")
		main.leave()
	if _wants("hits"):
		await _hit_scenes()
	if _wants("poke"):
		for i in main.shop.toys.size():
			var toy: Dictionary = main.shop.toys[i]
			var spot: Vector3 = toy.node.position
			var inside := Vector3(clampf(spot.x, -13.2, 14.0), 0, 0.6 if absf(spot.x) > 14.0 else 4.2)
			if absf(spot.x) > 14.0:
				inside.z = spot.z
			main.player.global_position = inside
			main.player.reset_physics_interpolation()
			var way: Vector3 = spot + Vector3(0, 0.7, 0) - inside - Vector3(0, 1.6, 0)
			main.turn_view(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
			toy.rest = 0.0
			await _wait(0.15)
			main._interact()
			await _wait(0.09)
			await _shot("poke_%02d_%s" % [i, toy.kind], "poke")
			await _wait(0.75)
			await _shot("trick_%02d_%s" % [i, toy.kind], "poke")
		main.player.global_position = main.stations.counter.pad_position()
		main.turn_view(main.stations.counter.global_rotation.y, -0.05)
		await _wait(0.2)
		main.counter_show.poke()
		await _wait(0.4)
		await _shot("poke_keeper", "poke")
	if _wants("hide"):
		var places: Array = main.shop.toys.filter(func(toy: Dictionary) -> bool: return not HiddenDoll.BARE.has(toy.kind))
		for i in places.size():
			# 같은 소품은 한 번만 찍는다.
			if places.find_custom(func(toy: Dictionary) -> bool: return toy.kind == places[i].kind) != i:
				continue
			Game.send_hider()
			Game.hider.spot = (i + 0.5) / places.size()
			Game.hider_changed.emit()
			var spot: Vector3 = places[i].node.position
			var room := Shop.bounds(Game.level("shop"))
			main.player.global_position = Vector3(clampf(spot.x, room.position.x + 3.6, room.end.x - 3.6), 0, clampf(spot.z, -3.6, 3.4))
			main.player.reset_physics_interpolation()
			var way: Vector3 = spot + Vector3(0, 1.4, 0) - main.player.global_position - Vector3(0, 1.6, 0)
			main.turn_view(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
			await _wait(1.1)
			await _shot("hide_%02d_%s" % [i, places[i].kind], "hide")
			if i == 0:
				main._interact()
				await _wait(0.55)
				await _shot("hide_found", "hide")
				await _wait(1.0)
	if _wants("perf"):
		await _measure()
	if _wants("clerk"):
		await _clerks()
	if _wants("twin"):
		await _twins()
	if _wants("gift"):
		for kind in Data.KINDS:
			if not main.machines.has(kind) or kind == "yut":
				continue
			main.player.global_position = main.stations[kind].pad_position()
			main.player.reset_physics_interpolation()
			main.turn_view(main.stations[kind].global_rotation.y, 0.0)
			await _wait(0.1)
			main._interact()
			if kind == "hoop":
				main.current.rider = Data.GIFT
			else:
				Toys.set_doll(main.current.dolls_inside()[4][1], Data.GIFT)
			await _wait(1.0)
			await _shot("gift_" + kind, "gift")
			main.leave()
			await _wait(0.2)
		main.showcase.offer(Data.dolls_of("claw")[3], true, true)
		for i in 7:
			await _wait(0.16)
			await _shot("gift_open_%d" % i, "gift")
		main.showcase.clear()
	if _wants("bought"):
		main.player.global_position = Vector3(1.5, 0, 0.5)
		main.player.reset_physics_interpolation()
		main.turn_view(-0.15, 0.0)
		main.hud._toggle(main.hud.upgrades)
		await _wait(0.3)
		for id: String in ["claw_h", "claw_force", "price", "push_head", "atm", "exchange", "luck"]:
			if Game.level(id) > 0:
				Game.levels[id] -= 1
			Game.buy(id)
		main.hud.close_windows()
		main.hud.window_changed.emit()
		for i in 4:
			await _wait(0.3)
			await _shot("bought_%d" % i, "bought")
	if _wants("run"):
		main.player.global_position = Vector3(-8, 0, 1.5)
		main.player.reset_physics_interpolation()
		main.turn_view(-PI / 2, 0.0)
		await _wait(0.4)
		await _shot("run_still", "run")
		Input.action_press("up")
		await _wait(0.8)
		await _shot("run_fast", "run")
		Input.action_release("up")
		Input.action_press("left")
		await _wait(0.5)
		await _shot("run_side", "run")
		Input.action_release("left")
		main.turn_view(-PI / 2, -1.35)
		Input.action_press("up")
		await _wait(0.6)
		await _shot("run_down", "run")
		Input.action_release("up")
	if _wants("aura"):
		for kind in Data.KINDS.filter(func(one: String) -> bool: return main.machines.has(one)):
			main.player.global_position = main.stations[kind].pad_position()
			main.player.reset_physics_interpolation()
			await _wait(0.1)
			main._interact()
			await _wait(1.0)
			await _shot("aura_" + kind, "aura")
			main.leave()
			await _wait(0.2)
	if _wants("away"):
		Game.levels.claw_clerk = 1
		Game.away = 3000.0
		main.player.global_position = Vector3(-9.0, 0, 4.0)
		main.turn_view(-0.6, 0.0)
		main._welcome_back()
		await _wait(2.1)
		await _shot("away")
	if _wants("front"):
		for i in 3:
			main.player.global_position = Vector3([-13.0, -3.0, 8.0][i], 0, -1.0)
			main.player.reset_physics_interpolation()
			main.turn_view(PI + [0.0, 0.25, 0.0][i], -0.06)
			await _wait(0.4)
			await _shot("front_%d" % i, "front")
	if _wants("rocket") and shop == 6:
		main.player.global_position = Vector3(9.0, 0, -3.6)
		main.player.reset_physics_interpolation()
		main.turn_view(-0.65, 0.22)
		await _wait(0.3)
		main.shop.poke(main.shop.toys.find_custom(func(toy: Dictionary) -> bool: return toy.kind == "rocket"))
		await _wait(0.8)
		for i in 24:
			await _shot("rocket_%02d" % i, "rocket")
			await _wait(0.4)
	if _wants("haul"):
		var many := mini(Game.bag_size(), 30)
		while Game.bag.size() < many:
			Game.take_to_bag(randi() % 20)
		main.player.global_position = main.stations.counter.pad_position()
		main.player.reset_physics_interpolation()
		main.turn_view(main.stations.counter.global_rotation.y, -0.05)
		await _wait(0.5)
		while main.counter_show._haul > 0 or not Game.bag.is_empty():
			await _wait(0.05)
		for i in 4:
			await _wait(0.2)
			await _shot("haul_%d" % i, "haul")
	if _wants("countdown"):
		main.player.global_position = main.stations.claw.pad_position()
		main.player.reset_physics_interpolation()
		main.turn_view(main.stations.claw.global_rotation.y, -0.05)
		Game.start_fever()
		await _wait(1.0)
		Game.fever_left = 4.0
		await _wait(0.05)
		await _shot("countdown_0", "countdown")
		await _wait(0.5)
		await _shot("countdown_1", "countdown")
		Game.fever_left = 0.1
		await _wait(0.8)
		await _shot("countdown_2", "countdown")
	if _wants("jackpot"):
		main.player.global_position = main.stations.exchange.pad_position()
		main.turn_view(main.stations.exchange.global_rotation.y, -0.05)
		main.exchange_show.near = false
		main.set_physics_process(false)
		var coins: Array[int] = []
		coins.resize(10)
		coins.fill(Data.COIN_VALUE[Game.level("coin")])
		main.exchange_show.begin(1000, [] as Array[Transform3D], coins)
		main.exchange_show.finish(20, 10)
		await _wait(0.6)
		await _shot("jackpot")
		main.set_physics_process(true)
	if _wants("lucky"):
		Game.bring_luck()
		Game.lucky = "push"
		Game.lucky_changed.emit()
		main.player.global_position = Vector3(1.0, 0, 3.0)
		main.turn_view(-0.25, 0.12)
		await _wait(1.2)
		await _shot("lucky")
	if _wants("page"):
		for item: Array in [["page", 2, false], ["page_shiny", 0, true]]:
			Game.collected[Data.shiny(item[1])] = 1
			Game.collected[item[1]] = 12 if item[2] else 7
			main.hud.album.open()
			main.hud.album.read(item[1])
			if item[2]:
				main.hud.album._page._golden = true
				main.hud.album.read(item[1])
			await _wait(1.6)
			if item[2]:
				main.hud.album._page.poke()
				await _wait(0.1)
			await _shot(item[0], "page")
			main.hud.album.close()
	if _wants("looks"):
		for i in LooksWindow.TABS.size():
			Net.set_style(Looks.clean([{}, {"hair": 4, "hat": 0, "clothes": 2, "clothes_color": 0}, {"face": 1, "hat": 5}, {"glasses": 3, "hat": 6, "hair": 5}, {"clothes": 1, "clothes_color": 4, "hat": 2, "hat_color": 3, "hair": 2}, {"hair": 9, "hat": 0, "clothes": 3}][i % 6]))
			main.hud.looks._tab = i
			main.hud.looks.open()
			await _wait(0.5)
			await _shot("looks_%d" % i, "looks")
			main.hud.looks.close()
	if _wants("third"):
		Game.settings.third = true
		main._update_frozen()
		Net.set_style(Looks.clean({"hat": 5, "clothes": 1, "clothes_color": 3}))
		main.player.global_position = Vector3(-8, 0, 1.5)
		main.player.reset_physics_interpolation()
		main.turn_view(-PI / 2, -0.1)
		await _wait(0.8)
		await _shot("third_still", "third")
		Input.action_press("up")
		await _wait(0.9)
		await _shot("third_run", "third")
		main.turn_view(0.4, -0.1)
		await _wait(0.5)
		await _shot("third_turn", "third")
		Input.action_release("up")
		main.player.global_position = main.stations.claw.pad_position()
		main.player.reset_physics_interpolation()
		main.turn_view(0.0, -0.1)
		await _wait(0.8)
		await _shot("third_machine", "third")
		main.player.global_position = main.stations.counter.pad_position()
		main.player.reset_physics_interpolation()
		main.turn_view(main.stations.counter.global_rotation.y, -0.1)
		await _wait(0.8)
		await _shot("third_counter", "third")
		Game.settings.third = false
		main._update_frozen()
	if _wants("bubbles"):
		Game.order = {"id": 1, "wants": [[0, 2], [3, 1], [9, 2]], "who": 5, "wear": 1, "color": 2}
		Game.order_wait = 300.0
		Game.order_changed.emit(false)
		await _wait(2.4)
		var counter: CounterShow = main.counter_show
		for i in 4:
			main.player.global_position = counter.to_global([Vector3(0, 0, 2.6), Vector3(3.8, 0, 3.2), Vector3(-2.4, 0, 3.0), Vector3(2.5, 0, 3.2)][i])
			main.player.reset_physics_interpolation()
			var way: Vector3 = counter.to_global(Vector3(1.0, 0, 0)) - main.player.global_position
			main.turn_view(atan2(-way.x, -way.z), 0.05)
			counter._speak("이 인형은 정말 멋져요!\n많이 가져왔네요!")
			await _wait(0.6)
			await _shot("bubbles_%d" % i, "bubbles")
	if _wants("lake") and main.lake:
		main.player.global_position = main.shop.water.at + Vector3(1.6, 0, 4.4)
		main.player.reset_physics_interpolation()
		main.turn_view(0.3, -0.06)
		await _wait(0.4)
		await _shot("lake_0", "lake")
		main.feed_lake(LakeMonster.GOAL + 1, Net.my_id())
		for i in 4:
			await _wait([1.25, 0.9, 1.3, 1.2][i])
			await _shot("lake_%d" % (i + 1), "lake")
	if _wants("throw"):
		main.player.global_position = Vector3(0, 0, 0.8)
		main.player.reset_physics_interpolation()
		main.turn_view(0.0, 0.0)
		await _wait(0.3)
		main._throw()
		for i in 5:
			await _wait(0.12)
			await _shot("throw_%d" % i, "throw")
	if _wants("turtle"):
		Game.levels.turtle = maxi(1, Game.level("turtle"))
		Game.upgraded.emit("turtle")
		await _wait(0.5)
		for i in 3:
			Game.add_to_tray("claw", Data.dolls_of("claw")[i])
		for i in 10:
			var way: Vector3 = main.turtle.global_position - main.player.global_position
			main.player.global_position = Vector3(main.turtle.global_position.x + 1.6, 0, main.turtle.global_position.z + 3.0)
			main.player.reset_physics_interpolation()
			way = main.turtle.global_position + Vector3(0, 0.4, 0) - main.player.global_position - Vector3(0, 1.6, 0)
			main.turn_view(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
			await _wait(0.7)
			await _shot("turtle_%d" % i, "turtle")
	for item: Array in [["upgrade", main.hud.upgrades], ["album", main.hud.album], ["settings", main.hud.settings]]:
		if _wants(item[0]):
			item[1].open()
			await _wait(0.5)
			await _shot(item[0])
			item[1].close()
	for tab: String in ["move", "money", "doll", "claw", "push", "dart", "gun", "clip", "yut", "bowl", "hoop", "shop"]:
		if _wants(tab + "_up"):
			main.hud.upgrades.category = tab
			main.hud.upgrades.open()
			await _wait(0.4)
			await _shot(tab + "_up")
			(main.hud.upgrades._grid.get_parent().get_parent() as ScrollContainer).scroll_vertical = 9999
			await _wait(0.1)
			await _shot(tab + "_up_end", tab + "_up")
			main.hud.upgrades.close()
	if _wants("together"):
		main.hud.open_together()
		Net.lobby.rooms = {"a": {"address": "192.168.0.7:24750", "name": "곰돌이", "shop": 3, "dolls": 812, "people": 2, "version": Net.version(), "seen": 1e9},
			"b": {"address": "192.168.0.9:24750", "name": "토끼", "shop": 0, "dolls": 31, "people": 4, "version": Net.version(), "seen": 1e9}}
		Net.lobby.rooms_changed.emit()
		await _wait(0.5)
		await _shot("together")
		main.hud.close_windows()
	if _wants("friends"):
		await _show_friends()
	# 앞 가게에서 이 가게로 이사 오는 지도
	if _wants("map") and Game.level("shop") > 0:
		main.hud.map.play(Game.level("shop") - 1, Game.level("shop"))
		main._update_frozen()
		for i in 9:
			await _wait(0.12 if i == 0 else 0.72)
			await _shot("map_%d" % i, "map")
		main.hud.map.skip()
		await _wait(0.6)
	if _wants("ending"):
		Game.total_dolls = Data.GOAL
		Game.play_seconds = 12345.0
		main.hud.refresh_goal()
		main.hud._on_goal()
		for i in 24:
			await _wait(0.95)
			await _shot("ending_%02d" % i, "ending")
	print("SHOTS fps=%d draw=%d prims=%d" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()


## 가장 붐비는 때의 프레임 시간을 잰다: 점원이 모두 일하고, 피버 타임에 여러 사건이 겹쳤다.
func _measure() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var screen := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(screen, true)
	for busy: bool in [false, true]:
		if busy:
			Game.call_customer()
			Game.send_hider()
			Game.bring_luck()
			Game.start_fever()
		main.player.global_position = Vector3(-9.0, 0, 2.6)
		main.player.reset_physics_interpolation()
		main.turn_view(-1.1, -0.05)
		await _wait(2.0)
		var frames: Array[float] = []
		var parts := [0.0, 0.0, 0.0, 0.0]
		var began := Time.get_ticks_usec()
		var last := began
		while last - began < 3000000:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			frames.append((now - last) / 1000.0)
			last = now
			parts[0] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			parts[1] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			parts[2] += RenderingServer.viewport_get_measured_render_time_cpu(screen) + RenderingServer.get_frame_setup_time_cpu()
			parts[3] += RenderingServer.viewport_get_measured_render_time_gpu(screen)
		print("SHOTS perf 게임 %.2f 물리 %.2f 그리기준비 %.2f GPU %.2f (ms)" % parts.map(func(sum: float) -> float: return sum / frames.size()))
		frames.sort()
		print("SHOTS perf busy=%s 평균 %.2fms, 99%% %.2fms, 최악 %.2fms, 그리기 %d" % [busy, (last - began) / 1000.0 / frames.size(), frames[int(frames.size() * 0.99)], frames[-1], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	await _shot("perf")


## 로봇이 기계마다 한 번씩 하고, 맞는 순간을 찍는다.
func _hit_scenes() -> void:
	Game.coins = 99
	for kind in Data.KINDS:
		if not main.machines.has(kind):
			continue
		main.player.global_position = main.stations[kind].pad_position()
		main.player.reset_physics_interpolation()
		await _wait(0.2)
		main._interact()
		await _wait(0.6)
		main.set_physics_process(false)
		var machine: Machine = main.current
		var bot := MachineBot.new(machine)
		bot.think_time = 0.3
		var hit := [0.0]
		var note := func(_at: Vector3, power: float, _color: Color) -> void: hit[0] = maxf(hit[0], power)
		machine.impact.connect(note)
		for i in 60 * 14:
			bot.drive(1.0 / 60.0)
			await get_tree().physics_frame
			if hit[0] >= 0.55:
				break
		await _wait(0.07)
		await _shot("hit_" + kind, "hits")
		machine.impact.disconnect(note)
		main.set_physics_process(true)
		main.leave()
		await _wait(0.5)


## 손님, 귀한 인형, 피버 타임
func _fun_scenes() -> void:
	Game.total_sold = 1
	Game.call_customer()
	Game.order.wants = [[Data.dolls_of("claw")[0], 2], [Data.dolls_of("claw")[1], 1]]
	main.player.global_position = main.stations.counter.to_global(Vector3(0.9, 0, 3.6))
	main.player.reset_physics_interpolation()
	main.turn_view(main.stations.counter.global_rotation.y + 0.36, -0.06)
	await _wait(0.75)
	await _shot("fun_come", "fun")
	await _wait(1.6)
	await _shot("fun_order", "fun")
	Game.bag.assign([Data.dolls_of("claw")[0]])
	main.player.global_position = main.stations.counter.pad_position()
	main.turn_view(main.stations.counter.global_rotation.y, -0.05)
	for i in 5:
		await _wait(0.4)
		await _shot("fun_give_%d" % i, "fun")
	Game.heat = Game.heat_goal() * 7 / 10
	main.player.global_position = main.stations.claw.pad_position()
	main.turn_view(0.0, 0.0)
	await _wait(0.2)
	main._interact()
	await _wait(1.0)
	var claw: ClawMachine = main.current
	main.set_physics_process(false)
	claw.vel = Vector2.ZERO
	var body: RigidBody3D = claw.bodies[3]
	claw.bodies[4].get_child(1).queue_free()
	var golden := Toys.doll(Data.shiny(claw.bodies[4].get_meta("doll")), ClawMachine.DOLL)
	golden.position.y = -ClawMachine.DOLL * 0.49
	claw.bodies[4].add_child(golden)
	claw.state = ClawMachine.State.CARRY
	claw.height = ClawMachine.TOP
	claw.pos = Vector2(0.3, -0.1)
	claw._path = 6.0
	claw._travel = 0.4
	claw._hold(body, Vector3.ZERO, 0.49)
	await _wait(0.45)
	await _shot("fun_slide", "fun")
	main.showcase.offer(Data.shiny(2), true)
	await _wait(0.9)
	await _shot("fun_shiny", "fun")
	await _wait(2.4)
	main.showcase.offer(Data.dolls_of("claw")[4], true)
	Game.start_fever()
	await _wait(0.7)
	await _shot("fun_fever_machine", "fun")
	main.set_physics_process(true)
	main.leave()
	main.showcase.clear()
	main.player.global_position = Vector3(0, 0, 0.8)
	main.player.reset_physics_interpolation()
	main.turn_view(0.0, -0.02)
	await _wait(0.7)
	await _shot("fun_fever", "fun")
	Game.bag.assign([Data.dolls_of("claw")[0], 0, 0].slice(0, Game.bag_size()))
	Game.bag_changed.emit()
	main.player.global_position = main.stations.counter.pad_position()
	main.player.reset_physics_interpolation()
	main.turn_view(main.stations.counter.global_rotation.y + 0.1, -0.02)
	for i in 5:
		await _wait(0.42)
		await _shot("fun_deliver_%d" % i, "fun")


## 윷 던지기, 멈출 수 있을 때, 방패가 깨질 때, 꽝, 상품 받기
func _yut_scenes(yut: YutMachine) -> void:
	yut._reset_game()
	yut.input_fire = true
	await _wait(0.45)
	await _shot("yut_throw", "yut_scenes")
	yut._enter(YutMachine.State.READY)
	yut.at = 23
	yut.playing = true
	yut.shield = 1
	yut._roll_cleared()
	await _wait(0.4)
	await _shot("yut_ready", "yut_scenes")
	yut.at = 24
	yut.cleared.erase(5)
	yut._left = 1
	yut._enter(YutMachine.State.MOVE)
	await _wait(0.26 / yut.pace())
	await _shot("yut_shield", "yut_scenes")
	yut.shield = 0
	yut.at = 24
	yut._left = 1
	yut._enter(YutMachine.State.MOVE)
	await _wait(0.6 / yut.pace())
	await _shot("yut_bang", "yut_scenes")
	yut.at = 38
	yut.playing = true
	yut._enter(YutMachine.State.READY)
	yut.input_stop = true
	await _wait(0.5 / yut.pace())
	await _shot("yut_prize", "yut_scenes")


## 힘 모으기, 불꽃 공, 골, 떨어지는 인형
func _hoop_scenes(hoop: HoopMachine) -> void:
	hoop._reload = 0.0
	hoop.ammo = 3
	hoop._in_attempt = true
	hoop.hot = Game.level("hoop_fire")
	hoop.aim = 0.25
	hoop.input_fire = true
	hoop.input_hold = true
	for i in 30:
		hoop.input_hold = true
		await get_tree().physics_frame
	await _shot("hoop_charge", "hoop_scenes")
	hoop.aim = hoop.hoop_x(HoopMachine.flight_time())
	hoop.input_hold = false
	await _wait(0.75)
	await _shot("hoop_fly", "hoop_scenes")
	hoop.goals = hoop.goals_needed()
	await _wait(0.42)
	await _shot("hoop_fall", "hoop_scenes")
	await _wait(0.5)
	await _shot("hoop_next", "hoop_scenes")


## 연결하지 않고 함께하는 사람이 있는 것처럼 꾸며 찍는다.
func _show_friends() -> void:
	Net.people = {1: {"name": "나나", "color": 0, "won": 12}, 2: {"name": "곰돌이", "color": 1, "won": 31}, 3: {"name": "토끼", "color": 2, "won": 0}, 4: {"name": "펭귄", "color": 3, "won": 8}}
	var styles: Array[Dictionary] = [{}, {"hat": 4, "hat_color": 7, "hair": 2, "hair_color": 3, "clothes": 1, "clothes_color": 4}, {"hat": 5, "hat_color": 8, "hair": 3, "hair_color": 1, "clothes": 2, "clothes_color": 0, "face": 1}, {"hat": 2, "hat_color": 3, "hair": 1, "clothes": 3, "clothes_color": 1, "glasses": 1}]
	for id: int in Net.people:
		Net.people[id].style = Looks.clean(styles[id - 1])
	Net.role = Net.Role.HOST
	Game.players = 4
	Net.room_changed.emit()
	Net.occupants["claw"] = 4
	var stage: Together = main.together
	var at: Vector3 = main.stations.claw.pad_position()
	stage.show_look(2, {"dolls": [1, 4, 9], "note": 0})
	stage.show_look(3, {"dolls": [], "note": 5000})
	main.player.global_position = at + Vector3(1.6, 0, 3.4)
	main.player.reset_physics_interpolation()
	main.turn_view(0.35, -0.12)
	for i in 30:
		stage.show_pose(2, Vector3(at.x - 1.7 + i * 0.03, 0, at.z + 1.0), -PI / 2, false)
		stage.show_pose(3, Vector3(at.x + 1.5, 0, at.z + 0.9), PI - 0.4, false)
		stage.show_pose(4, Vector3(at.x, 0, at.z), 0.0, true)
		await _wait(0.05)
		if i == 25:
			await _shot("friends")
	main.player.global_position = at + Vector3(0.5, 0, 0.5)
	main.turn_view(0.2, -0.1)
	await _wait(0.4)
	await _shot("friends_taken", "friends")
	main.hud.open_together()
	await _wait(0.5)
	await _shot("friends_room", "friends")
	main.hud.close_windows()
	Net.occupants.clear()
	Net.role = Net.Role.ALONE


## 기계마다 점원이 쉬고, 뽑고, 응원을 받고, 비켜 주는 모습.
## 사람이 원래 기계를 쓰는 동안 한 대 더 놓은 기계로 옮겨 가 일하는 점원.
func _twins() -> void:
	for kind in Data.KINDS:
		if not main.machines.has(kind) or not (kinds.is_empty() or kinds.has(kind)):
			continue
		for id: String in ["_clerk", "_add"]:
			Game.levels[kind + id] = Data.upgrade(kind + id).max
			Game.upgraded.emit(kind + id)
		main.machines[kind].set_played(true)
	main.player.global_position = Vector3(1.0, 0, -1.6)
	main.player.reset_physics_interpolation()
	main.turn_view(PI, -0.1)
	await _wait(4.0)
	await _shot("twin_row", "twin")
	main.player.global_position = Vector3(-3.6, 0, 2.6)
	main.player.reset_physics_interpolation()
	main.turn_view(PI + 0.45, -0.18)
	await _wait(1.5)
	await _shot("twin_near", "twin")
	for i in 5:
		main.player.global_position = [Vector3(-11, 0, -0.8), Vector3(-3, 0, 0), Vector3(5, 0, 0), Vector3(13, 0, 0), Vector3(22, 0, 0)][i]
		main.player.reset_physics_interpolation()
		for side in 2:
			main.turn_view(PI * side, -0.12)
			await _wait(0.4)
			await _shot("twin_%d_%d" % [i, side], "twin")
	for kind in Data.KINDS:
		if main.machines.has(kind):
			main.machines[kind].set_played(false)


func _clerks() -> void:
	for kind in Data.KINDS:
		if not main.machines.has(kind) or not (kinds.is_empty() or kinds.has(kind)):
			continue
		Game.levels[kind + "_clerk"] = 1
		Game.upgraded.emit(kind + "_clerk")
		var machine: Machine = main.machines[kind]
		var from: Vector3 = main.stations[kind].to_global(Vector3(1.5, 0, 3.3))
		main.player.global_position = from
		main.player.reset_physics_interpolation()
		var way: Vector3 = machine.to_global(Vector3(0.1, 0, 1.2)) - from
		main.turn_view(atan2(-way.x, -way.z), -0.2)
		await _wait(0.6)
		machine._rest = 20.0
		await _wait(2.4)
		await _shot("clerk_%s_rest" % kind, "clerk")
		machine._rest = 0.0
		for i in 3:
			await _wait(1.3)
			await _shot("clerk_%s_work_%d" % [kind, i], "clerk")
		main.player.global_position = main.stations[kind].pad_position()
		main.player.reset_physics_interpolation()
		main.turn_view(0.0, 0.0)
		await _wait(0.5)
		await _shot("clerk_%s_pad" % kind, "clerk")
		main._interact()
		await _wait(0.15)
		await _shot("clerk_%s_aside" % kind, "clerk")
		await _wait(1.0)
		await _shot("clerk_%s_play" % kind, "clerk")
		main.leave()
		await _wait(0.2)


## 손에 든 크레딧과 지폐, 인형. 걸을 때와 기계 앞에서, 그리고 처음 뽑은 뒤 나가는 안내까지 찍는다.
func _hand_scenes() -> void:
	var bag := Game.level("bag")
	main.player.global_position = Vector3(-6, 0, 0.5)
	main.player.reset_physics_interpolation()
	main.turn_view(0.4, -0.08)
	for scene: Array in [["one", 1, 0, 0, 0], ["few", 7, 0, 1, 0], ["many", 500, 0, 7, 2], ["both", 3, 2000, 14, 5]]:
		Game.coins = scene[1]
		Game.bill = scene[2]
		Game.levels.bag = scene[4]
		Game.bag.clear()
		for i: int in scene[3]:
			Game.bag.append(i % 8)
		main._note = 1000
		Game.bag_changed.emit()
		Game.wallet_changed.emit()
		await _wait(0.4)
		await _shot("hands_" + scene[0], "hands")
	Game.levels.bag = bag
	Game.bag.clear()
	Game.bag_changed.emit()
	Game.bill = 0
	Game.coins = 9
	Game.learned.erase("leave")
	main.player.global_position = main.stations.claw.pad_position()
	main.player.reset_physics_interpolation()
	main.turn_view(0.0, 0.0)
	await _wait(0.2)
	main._interact()
	Game.tray("claw").assign([3])
	Game.tray_changed.emit("claw")
	await _wait(1.0)
	await _shot("hands_machine", "hands")
	main.leave()
	Game.tray("claw").assign([3, 1, 2, 0, 5, 6, 7])
	Game.tray_changed.emit("claw")
	await _wait(0.6)
	await _shot("hands_tray", "hands")
	Game.tray("claw").clear()
	Game.tray_changed.emit("claw")


## 인형을 내려가 집어 들고, 흔들리며 옮기는 모습을 이어서 찍는다. 집게를 가까이에서 보여 준다.
func _hold_scenes(claw: ClawMachine) -> void:
	var eye: Transform3D = claw.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.72, 2.1)).looking_at(Vector3(0, 1.6, 0))
	claw._upset = 0.0
	claw.state = ClawMachine.State.MOVE
	var target: RigidBody3D = claw.bodies.filter(func(body: RigidBody3D) -> bool: return body.position.x > 0.0)[0]
	claw.pos = Vector2(target.position.x, target.position.z)
	claw.vel = Vector2.ZERO
	claw._swing = Vector2.ZERO
	claw._swing_vel = Vector2.ZERO
	claw.free_play = true
	claw.input_fire = true
	var shots: Array[Image] = []
	for i in 12:
		await _wait(0.35 if claw.state != ClawMachine.State.CLOSE else 0.12)
		if claw.state == ClawMachine.State.MOVE:
			break
		var hub := claw._hub.position
		main.camera.global_transform = Transform3D(eye.basis, claw.to_global(Vector3(hub.x, hub.y - 0.08 * claw._hub.scale.x, hub.z + 1.0 + 0.6 * (claw._hub.scale.x - 0.7))))
		main.set_process(false)
		main.hud.visible = false
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		shots.append(get_viewport().get_texture().get_image())
	main.set_process(true)
	main.hud.visible = true
	for i in shots.size():
		shots[i].resize(640, 360)
	var sheet := Image.create(640 * 4, 360 * 3, false, shots[0].get_format())
	for i in shots.size():
		sheet.blit_rect(shots[i], Rect2i(0, 0, 640, 360), Vector2i(i % 4 * 640, i / 4 * 360))
	sheet.save_png("%s/s%d_claw_hold.png" % [out, shop])


func _wants(shot: String) -> bool:
	return only.is_empty() or only.has(shot)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot: String, group := "") -> void:
	if not _wants(group if group else shot):
		return
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	picture.save_png("%s/s%d_%s.png" % [out, shop, shot])
