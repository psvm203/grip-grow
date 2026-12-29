extends Node
## 기능 검사. 실제 게임 장면을 키 입력과 클릭으로 조작한다. 실제 저장 파일은 건드리지 않는다.
##   sh dev/tests.sh            전체(묶음마다 동시에 실행)
##   sh dev/tests.sh rules      한 묶음만

const SAVE := "user://test_%s.json"

var main: Node3D
var _failed := 0
var _checked := 0
var _group := ""


func _ready() -> void:
	_group = OS.get_cmdline_user_args()[0]
	Game.save_path = SAVE % _group
	Game.erase_save()
	Game._autosave = -1e9
	seed(11)
	await call("_test_" + _group)
	if main:
		main.queue_free()
		await get_tree().process_frame
	Game.erase_save()
	Game.saving_enabled = false
	print("%s %s: %d개 중 %d개 실패" % ["FAIL" if _failed else "PASS", _group, _checked, _failed])
	get_tree().quit(1 if _failed else 0)


func check(ok: bool, what: String) -> void:
	_checked += 1
	if not ok:
		_failed += 1
		print("FAIL %s: %s" % [_group, what])


func same(got: Variant, wanted: Variant, what: String) -> void:
	check(got == wanted, "%s (기대 %s, 실제 %s)" % [what, wanted, got])


func open_game() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.capture_mouse = false
	add_child(main)
	await wait(0.2)


func wait(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await get_tree().physics_frame


func until(condition: Callable, seconds: float) -> bool:
	for i in ceili(seconds * 60.0):
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()


func press(action: String) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
	await wait(0.05)


func click(at := Vector2(800, 450)) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = down
		Input.parse_input_event(event)
	await wait(0.05)


func steer(way: Vector2) -> void:
	for pair: Array in [["left", -way.x], ["right", way.x], ["up", -way.y], ["down", way.y]]:
		if pair[1] > 0.0:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


## 목적지를 바라보고 앞으로 걷는다. 도착하면 설비를 바라보고 true를 돌려준다.
func walk(station: String, seconds := 30.0) -> bool:
	var target: Vector3 = main.stations[station].pad_position()
	var arrived := await until(func() -> bool:
		look_at_point(target)
		steer(Vector2(0, -1))
		return flat(target - main.player.global_position).length() < 0.35, seconds)
	steer(Vector2.ZERO)
	look_at_point(main.stations[station].global_position)
	return arrived


func flat(way: Vector3) -> Vector2:
	return Vector2(way.x, way.z)


func look_at_point(point: Vector3) -> void:
	var way := flat(point - main.player.global_position)
	main.turn_view(atan2(-way.x, -way.y), 0.0)


## 설비 앞으로 바로 옮겨 가서 바라본다.
func stand_at(station: String) -> void:
	main.player.global_position = main.stations[station].pad_position()
	look_at_point(main.stations[station].global_position)
	await wait(0.1)


func move_mouse(by: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = Vector2(800, 450)
	event.relative = by
	event.screen_relative = by
	Input.parse_input_event(event)
	await wait(0.05)


func give_everything() -> void:
	for item in Data.UPGRADES:
		Game.levels[item.id] = item.max
	Game._income_factor = -1.0


# ------------------------------------------------------------------ 규칙
func _test_rules() -> void:
	_check_exported_files()
	same(Data.star(1234.0), "1,234스타", "천 단위 스타")
	same(Data.star(5.5), "5.5스타", "소수가 있는 스타")
	same(Data.star(5.0), "5스타", "소수가 없는 스타")
	same(Data.star(123456.0), "12.34만스타", "만 단위 스타")
	same(Data.won(1000), "1,000원", "지폐")
	same(Data.credit(10), "10크레딧", "동전")
	same(Data.with_ro("문방구"), "문방구로", "받침 없는 조사")
	same(Data.with_ro("쇼핑몰"), "쇼핑몰로", "ㄹ 받침 조사")
	same(Data.with_ro("놀이공원"), "놀이공원으로", "받침 있는 조사")
	for item in Data.UPGRADES:
		for level in range(1, item.max):
			if item.grow == 1.0:
				same(Data.upgrade_cost(item.id, level), Data.upgrade_cost(item.id, 0), "%s 가격은 항상 같다" % item.id)
				continue
			check(Data.upgrade_cost(item.id, level) > Data.upgrade_cost(item.id, level - 1), "%s 가격은 점점 비싸진다" % item.id)
		if item.has("names"):
			same(item.names.size(), item.max + 1, "%s 이름 개수" % item.id)
		check(FileAccess.file_exists("res://assets/icons/up_%s.png" % item.id), "%s 아이콘" % item.id)
	for kind in Data.KINDS:
		for grade in Data.GRADES.size():
			check(Data.dolls_of(kind).any(func(doll: int) -> bool: return Data.DOLLS[doll].grade == grade), "%s에 등급 %d 인형이 있다" % [kind, grade])
	for shop in 6:
		for luck in 6:
			var chances := Data.grade_chances(shop, luck)
			var sum := 0.0
			for chance in chances:
				sum += chance
			check(absf(sum - 1.0) < 0.001, "등급 확률의 합은 1")

	same(Data.upgrade_cost("claw_add", 0), 10.0, "인형 뽑기 추가 설치는 천원(10스타)")
	same(1 + int(Data.upgrade("claw_add").max), Data.MAX_PLAYERS, "인형 뽑기는 최대 인원만큼 설치")
	Game.money = 1e15
	check(not Game.can_buy("conveyor"), "가방을 다 사기 전에는 컨베이어를 살 수 없다")
	check(not Game.can_buy("card"), "화폐 업그레이드 전에는 신용카드를 살 수 없다")
	check(not Game.can_buy("auto_wait"), "자동 기계가 없으면 대기시간을 살 수 없다")
	check(not Game.can_buy("push_speed") and not Game.can_buy("auto_push"), "문방구 전에는 밀어내기 업그레이드를 살 수 없다")
	for i in 5:
		check(Game.buy("bag"), "가방 %d단계" % (i + 1))
	check(not Game.buy("bag"), "끝까지 산 업그레이드는 더 살 수 없다")
	check(Game.can_buy("conveyor"), "가방을 다 사면 컨베이어가 열린다")
	for id: String in ["atm", "exchange", "coin"]:
		check(not Game.can_buy("card"), "%s 전에는 신용카드가 잠겨 있다" % id)
		while Game.buy(id):
			pass
	check(Game.can_buy("card"), "화폐 업그레이드를 끝내면 신용카드가 열린다")
	Game.buy("auto_claw")
	check(Game.can_buy("auto_wait"), "자동 기계를 사면 대기시간이 열린다")
	check(absf(Machine.auto_wait() - Data.AUTO_WAIT) < 0.001, "처음 대기시간")
	Game.buy("auto_wait")
	check(absf(Machine.auto_wait() - Data.AUTO_WAIT * 0.8) < 0.001, "대기시간 20% 감소")
	var price := Game.doll_price(0)
	Game.buy("shop")
	check(absf(Game.doll_price(0) - price * 2.0) < 0.11, "이전하면 판매 금액 2배")
	check(Game.has_machine("push") and not Game.has_machine("clip"), "문방구에서 밀어내기만 열린다")
	Game.money = 10.0
	check(not Game.buy("price"), "돈이 모자라면 살 수 없다")
	same(Game.money, 10.0, "실패한 구매는 돈을 쓰지 않는다")

	Game.reset()
	check(Game.withdraw(), "인출")
	same(Game.money, 0.0, "인출해도 보유한 돈은 그대로")
	same(Game.bill, 1000, "천원 인출")
	check(not Game.withdraw(), "지폐를 들고 있으면 다시 인출하지 않는다")
	var coins := 0
	while Game.exchange_coin():
		coins += 1
	same(coins, 10, "천원은 100원 10개")
	same(Game.coins, 10, "100원은 1크레딧")
	var plays := 0
	while Game.pay_play():
		plays += 1
	same(plays, 10, "1회에 1크레딧")

	Game.reset()
	for step in [1, 10, 100]:
		while Game.collected[0] < step:
			Game.win_doll(0)
	same(Game.album_percent(), Data.ALBUM_BONUS[0] + Data.ALBUM_BONUS[1] + Data.ALBUM_BONUS[2], "도감 보너스")
	check(absf(Game.income_factor() - (1.0 + Game.album_percent() / 100.0)) < 0.0001, "도감 보너스가 수입에 반영된다")

	Game.reset()
	same(Game.missions.size(), 3, "미션 3개")
	for level in 6:
		Game.levels.shop = level
		for i in 200:
			var mission := Game._new_mission()
			check(mission.goal >= 1.0 and mission.reward > 0.0 and not Game.mission_text(mission).is_empty(), "미션 %s" % mission)
	Game.reset()
	var done: Array = []
	Game.mission_done.connect(func(index: int, reward: float) -> void: done.append([index, reward]))
	Game.missions[1] = {"type": "win", "goal": 2.0, "now": 0.0, "reward": 7.0}
	Game.missions[0].type = "sell"
	Game.missions[2].type = "earn"
	Game.win_doll(0)
	same(Game.money, 0.0, "끝나지 않은 미션은 보상이 없다")
	Game.win_doll(0)
	same(Game.money, 7.0, "미션을 채우면 바로 보상을 받는다")
	same(done, [[1, 7.0]], "미션 완료를 한 번 알린다")
	check(Game.missions[1].now == 0.0 and Game.missions.size() == 3, "끝난 자리에 새 미션이 온다")

	# 잠긴 업그레이드는 목록에 나오지 않는다.
	Game.reset()
	var shown := func(cat: String) -> Array: return UpgradeWindow.open_items(cat).map(func(item: Dictionary) -> String: return item.id)
	same(shown.call("move"), ["speed", "bag"], "가방을 다 사기 전에는 컨베이어를 숨긴다")
	same(shown.call("push"), [], "밀어내기 업그레이드를 숨긴다")
	same(shown.call("auto"), ["auto_claw"], "해금한 기계의 자동 기계만 보여 준다")
	Game.levels.bag = 5
	Game.levels.shop = 1
	same(shown.call("move"), ["speed", "bag", "conveyor"], "조건을 채우면 컨베이어가 나타난다")
	check(shown.call("push").has("push_speed"), "문방구에서 밀어내기 업그레이드가 나타난다")

	Game.reset()
	var reached := [0]
	Game.goal_reached.connect(func() -> void: reached[0] += 1)
	Game.total_dolls = Data.GOAL - 1
	Game.win_doll(0)
	Game.win_doll(0)
	same(reached[0], 1, "목표 달성은 한 번만 알린다")


## 게임 코드가 쓰는 파일이 실제로 있고, 내보낸 게임에도 들어가는지 본다. 빠지면 배포용 exe에서만 죽는다.
func _check_exported_files() -> void:
	var preset := ConfigFile.new()
	preset.load("res://export_presets.cfg")
	var excluded: PackedStringArray = str(preset.get_value("preset.0", "exclude_filter")).split(",")
	var model := RegEx.create_from_string("Toys\\.(?:make|mesh)\\(\"([^\"%]+)\"[,)]")
	var file := RegEx.create_from_string("\"res://([^\"%]+\\.\\w+)\"")
	var found := 0
	for folder in ["", "core", "machines", "ui", "world"]:
		for script in DirAccess.get_files_at("res://scripts/" + folder):
			if not script.ends_with(".gd"):
				continue
			var code := FileAccess.get_file_as_string("res://scripts".path_join(folder).path_join(script))
			var used: Array = model.search_all(code).map(func(hit: RegExMatch) -> String: return "assets/models/%s.glb" % hit.get_string(1))
			used.append_array(file.search_all(code).map(func(hit: RegExMatch) -> String: return hit.get_string(1)))
			for path: String in used:
				found += 1
				check(FileAccess.file_exists("res://" + path), "%s가 쓰는 %s 파일이 있다" % [script, path])
				for pattern in excluded:
					check(not path.match(pattern), "%s가 쓰는 %s 파일이 내보내기에서 빠지지 않는다" % [script, path])
	check(found > 20, "검사한 파일 %d개" % found)


# ------------------------------------------------------------------ 저장
func _test_save() -> void:
	give_everything()
	Game.levels.speed = 2
	Game.money = 1234567890.5
	Game.coins = 7
	Game.bag.assign([1, 5, 9])
	Game.trays = {"claw": [2, 3]}
	Game.collected[4] = 37
	Game.total_dolls = 99
	Game.set_cell(3, "doll", 7)
	Game.set_cell(3, "wear", 2)
	var before := JSON.stringify(Game.to_dict())
	Game.save_game()
	Game.reset()
	check(Game.load_game(), "저장을 불러온다")
	same(JSON.stringify(JSON.parse_string(JSON.stringify(Game.to_dict()))), JSON.stringify(JSON.parse_string(before)), "저장하고 불러오면 같다")
	Game.save_game()
	var broken := FileAccess.open(Game.save_path, FileAccess.WRITE)
	broken.store_string("{\"money\": 12")
	broken.close()
	Game.reset()
	check(Game.load_game(), "저장이 깨지면 백업을 불러온다")
	same(Game.total_dolls, 99, "백업 내용")
	Game.from_dict({"levels": {"speed": 99, "없는것": 3}, "bag": [500, -2, 3], "trays": {"claw": [999, 1]}, "drawer": [{"doll": 2}]})
	same(Game.level("speed"), 5, "범위를 벗어난 단계는 고친다")
	same(Game.bag, [3] as Array[int], "없는 인형은 버린다")
	same(Game.drawer[0].doll, 2, "일부만 있는 서랍장")
	# 원 단위로 저장한 예전 파일
	Game.from_dict({"version": 1, "money": 2260.0, "coins": 1300, "bill": 1000, "total_earned": 19060.0,
		"missions": [{"type": "earn", "goal": 12000.0, "now": 600.0, "reward": 3100.0}, {"type": "sell", "goal": 14.0, "now": 9.0, "reward": 3200.0}, {"type": "win", "goal": 15.0, "now": 15.0, "reward": 2400.0}]})
	same(Game.coins, 13, "예전 동전 1,300원은 13크레딧")
	same(Game.bill, 1000, "지폐는 그대로")
	check(absf(Game.money - 46.6) < 0.001, "예전 돈 1/100과 끝낸 미션 보상 (%s)" % Game.money)
	check(absf(Game.missions[0].goal - 120.0) < 0.001 and Game.missions[1].goal == 14.0, "예전 미션 목표")
	Game.from_dict(JSON.parse_string(JSON.stringify(Game.to_dict())))
	same(Game.coins, 13, "한 번만 바꾼다")
	Game.erase_save()
	check(not Game.load_game(), "지운 저장은 불러오지 않는다")
	same(Game.total_dolls, 0, "처음부터 다시")

	# 기계 상태가 나가기, 저장, 이전, 다시 켜기를 거쳐도 이어지는지 본다.
	Game.levels.shop = 3
	await open_game()
	main.start_game()
	await wait(3.0)
	var push: PushMachine = main.machines.push
	var clip: ClipMachine = main.machines.clip
	var gun: GunMachine = main.machines.gun
	var toy: ShelfMachine.Toy = push.standing()[0]
	toy.z -= 0.04
	toy.yaw = 0.4
	var target: ShelfMachine.Toy = gun.standing()[0]
	target.tilt = 0.2
	target.tilt_target = 0.2
	var pin: ClipMachine.Pin = clip.pins[0][0]
	pin.open = 0.45
	var pin_doll := pin.doll
	var toy_z := toy.z
	var claw_dolls := _claw_dolls()
	Game.save_game()
	main.free()
	Game.reset()
	await open_game()
	main.start_game()
	_check_states(toy_z, pin_doll, claw_dolls, "다시 켜기")
	Game.money = 1e12
	Game.buy("shop")
	await wait(3.0)
	same(Game.level("shop"), 4, "가게 이전")
	_check_states(toy_z, pin_doll, claw_dolls, "가게 이전")
	same(main.mode, main.Mode.WALK, "이전 뒤에 걸을 수 있다")


func _claw_dolls() -> Array:
	var list: Array = main.machines.claw.bodies.map(func(body: RigidBody3D) -> int: return body.get_meta("doll"))
	list.sort()
	return list


func _check_states(toy_z: float, pin_doll: int, claw_dolls: Array, when: String) -> void:
	var push: PushMachine = main.machines.push
	check(push.standing().any(func(toy: ShelfMachine.Toy) -> bool: return absf(toy.z - toy_z) < 0.002 and absf(toy.yaw - 0.4) < 0.002), "%s: 밀린 위치 유지" % when)
	var gun: GunMachine = main.machines.gun
	check(gun.standing().any(func(toy: ShelfMachine.Toy) -> bool: return absf(toy.tilt_target - 0.2) < 0.002), "%s: 기울기 유지" % when)
	var pin: ClipMachine.Pin = (main.machines.clip as ClipMachine).pins[0][0]
	check(absf(pin.open - 0.45) < 0.001 and pin.doll == pin_doll, "%s: 벌어진 정도 유지" % when)
	same(_claw_dolls(), claw_dolls, "%s: 집게 기계 속 인형 유지" % when)


# ------------------------------------------------------------------ 처음부터 판매까지
func _test_loop() -> void:
	await open_game()
	same(main.mode, main.Mode.TITLE, "제목 화면으로 시작")
	await press("action")
	same(main.mode, main.Mode.WALK, "스페이스바로 시작")
	await wait(1.0)
	# 마우스로 둘러보고, 바라보는 쪽으로 걷는다.
	var yaw: float = main.look_yaw
	await move_mouse(Vector2(200, 0))
	check(main.look_yaw < yaw - 0.2, "마우스를 오른쪽으로 움직이면 오른쪽을 본다")
	await move_mouse(Vector2(0, 5000))
	check(main.look_pitch > -1.5, "고개를 끝까지 숙여도 뒤집히지 않는다")
	main.turn_view(PI / 2, 0.0)
	var from: Vector3 = main.player.global_position
	steer(Vector2(0, -1))
	await wait(0.4)
	steer(Vector2.ZERO)
	check(main.player.global_position.x < from.x - 0.5 and absf(main.player.global_position.z - from.z) < 0.1, "왼쪽을 보고 W를 누르면 왼쪽으로 간다")
	check(main.camera.global_position.distance_to(main.player.global_position + Vector3(0, main.EYE, 0)) < 0.2, "카메라는 눈높이에 있다")
	check(await walk("atm"), "ATM까지 걷기")
	check(await until(func() -> bool: return Game.bill == 1000, 3.0), "가까이 가면 천원 인출")
	check(await walk("exchange"), "교환기까지 걷기")
	var frames := Engine.get_physics_frames()
	check(await until(func() -> bool: return Game.coins == 10, 20.0), "동전 교환")
	var taken := (Engine.get_physics_frames() - frames) / 60.0
	check(absf(taken - 10.0 / Data.EXCHANGE_RATE[0]) < 1.0, "교환 시간은 동전 개수에 비례 (%.1f초)" % taken)
	check(await walk("claw"), "인형 뽑기까지 걷기")
	main.turn_view(main.look_yaw + PI, 0.0)
	await click()
	same(main.mode, main.Mode.WALK, "기계를 등지고 클릭하면 시작하지 않는다")
	main.turn_view(main.look_yaw + PI, 0.0)
	await click()
	same(main.mode, main.Mode.MACHINE, "클릭하면 확대")
	await wait(1.5)
	var claw: ClawMachine = main.machines.claw
	same(claw.bodies.size(), 10, "인형 10개")
	# 관성: 손을 떼도 바로 멈추지 않는다.
	steer(Vector2(1, 0))
	await wait(0.6)
	var speed := claw.vel.x
	steer(Vector2.ZERO)
	await wait(0.05)
	check(speed > 0.1 and claw.vel.x > speed * 0.3, "레버 관성 (%.2f → %.2f)" % [speed, claw.vel.x])
	await wait(1.0)
	check(absf(claw.vel.x) < 0.01, "잠시 뒤 멈춘다")
	var bot := MachineBot.new(claw)
	var plays := 0
	while Game.tray("claw").is_empty() and Game.total_dolls == 0 and plays < 10:
		plays += 1
		await _play(claw, bot)
	same(Game.coins, 10 - plays, "1회에 1크레딧")
	same(Game.total_dolls, claw.wins, "뽑은 인형 수")
	check(Game.total_dolls > 0, "10번 안에 하나는 뽑는다")
	check(await until(func() -> bool: return claw.bodies.size() == 10, 5.0), "뽑힌 만큼 다시 채운다")
	await press("back")
	same(main.mode, main.Mode.WALK, "Esc로 나가기")
	await wait(0.3)
	same(Game.bag.size(), 1, "기계 앞에서 1개를 든다")
	check(await walk("counter"), "판매대까지 걷기")
	check(await until(func() -> bool: return Game.bag.is_empty() and Game.money > 0.0, 3.0), "판매")
	check(Game.money >= Data.BASE_PRICE, "판매 금액 %s" % Data.star(Game.money))
	# 창을 연 동안에는 걷지 않고, Esc로 닫는다.
	await press("menu_upgrade")
	check(main.hud.open_window() != null, "Tab으로 업그레이드 창")
	var at: Vector3 = main.player.global_position
	steer(Vector2(-1, 0))
	await wait(0.5)
	steer(Vector2.ZERO)
	check(at.distance_to(main.player.global_position) < 0.3, "창이 열리면 멈춘다")
	await press("back")
	check(main.hud.open_window() == null, "Esc로 창 닫기")


## 로봇의 판단을 실제 방향키와 클릭으로 바꿔 한 번 조작한다.
func _play(machine: Machine, bot: MachineBot) -> void:
	var before := machine.attempts
	var started := await until(func() -> bool:
		# 방금 누른 클릭은 그대로 두고, 로봇이 누르려는 순간에만 새로 클릭한다.
		var clicked := machine.input_fire
		machine.input_fire = false
		bot.drive(1.0 / 60.0)
		var fire := machine.input_fire and not clicked
		machine.input_fire = clicked
		steer(machine.input_move)
		if fire:
			click()
		return machine.attempts > before, 20.0)
	steer(Vector2.ZERO)
	check(started, "%s 조작" % machine.kind)
	await until(func() -> bool: return not machine.busy(), 25.0)


# ------------------------------------------------------------------ 기계와 편의 기능
func _test_machines() -> void:
	Game.levels.shop = 3
	Game.coins = 1000
	await open_game()
	main.start_game()
	await wait(2.0)
	for kind: String in ["push", "clip", "gun"]:
		await stand_at(kind)
		await click()
		same(main.current, main.machines[kind], "%s 확대" % kind)
		if main.current == null:
			continue
		var machine: Machine = main.current
		var coins := Game.coins
		if kind == "gun":
			var gun := machine as GunMachine
			# 창이 없으면 마우스 위치가 화면 밖이라, 가운데를 조준한 상태에서 시작한다.
			main._mouse_aim = false
			gun.aim = Vector2(0, 1.6)
			steer(Vector2(1, 0))
			var from := gun.aim
			await wait(0.4)
			steer(Vector2.ZERO)
			check(gun.aim.x > from.x + 0.1, "방향키로 조준")
			for i in 3:
				await until(func() -> bool: return gun._reload <= 0.0, 5.0)
				await click()
			await until(func() -> bool: return not gun.busy(), 8.0)
			same(Game.coins, coins - 1, "3발에 1크레딧")
			same(gun.attempts, 1, "3발이 1회")
		elif kind == "push":
			await _play(machine, MachineBot.new(machine))
			await _play(machine, MachineBot.new(machine))
			same(Game.coins, coins - 2, "밀어내기 1회에 1크레딧")
			check((machine as PushMachine).standing().any(func(toy: ShelfMachine.Toy) -> bool: return absf(toy.yaw) > 0.001 or toy.z < -0.01) or machine.wins > 0, "인형이 밀렸다")
		else:
			var clip := machine as ClipMachine
			var pin: ClipMachine.Pin = clip.pins[clip.layer][0]
			# 판정 전에 고리가 한 번 더 움직이는 만큼 앞에 둔다.
			clip.angles[clip.layer] -= clip.pin_angle(clip.layer, 0) + clip.ring_speed(clip.layer) / 60.0
			var wins := clip.wins
			clip.input_fire = true
			await wait(0.05)
			check(pin.falling or clip.wins > wins, "정확하면 바로 떨어진다")
			await until(func() -> bool: return clip.wins > wins and not clip.busy(), 5.0)
			same(clip.wins, wins + 1, "떨어진 인형이 배출구로 나온다")
			same(Game.coins, coins - 1, "빨래집게 1회에 1크레딧")
			check(await until(func() -> bool: return clip.pins.all(func(row: Array) -> bool: return row.all(func(p: ClipMachine.Pin) -> bool: return p.doll >= 0 and not p.falling)), 6.0), "빈 빨래집게를 다시 채운다")
		await press("back")
		check(main.current == null, "%s 나가기" % kind)

	# 동전이 없으면 시작하지 않는다.
	Game.coins = 0
	await stand_at("push")
	await click()
	var attempts: int = main.current.attempts
	await click()
	await wait(0.2)
	same(main.current.attempts, attempts, "동전이 없으면 뽑을 수 없다")
	main.leave()

	# 서랍장
	await stand_at("drawer")
	await click()
	same(main.mode, main.Mode.DRAWER, "서랍장 열기")
	Game.collected[0] = 1
	Game.set_cell(0, "doll", 0)
	await wait(0.2)
	await press("back")
	same(main.mode, main.Mode.WALK, "서랍장 닫기")
	same(Game.drawer[0].doll, 0, "서랍장에 놓은 인형")

	# 놓치면 우는 표정을 짓고, 다시 조작할 수 있게 되면 돌아온다.
	var claw: ClawMachine = main.machines.claw
	claw.free_play = true
	claw.played = true
	claw.pos = Vector2(0.6, -0.6)
	for body in claw.bodies:
		body.freeze = true
		body.position = Vector3(-0.4, 1.1, 0.0)
	same(claw._face.mesh, Toys.mesh("machines/claw_hub"), "평소 표정")
	claw.input_fire = true
	check(await until(func() -> bool: return claw._face.mesh == Toys.mesh("machines/claw_hub_sad"), 12.0), "빈손이면 우는 표정")
	await until(func() -> bool: return not claw.busy(), 15.0)
	await wait(1.6)
	same(claw._face.mesh, Toys.mesh("machines/claw_hub"), "표정이 돌아온다")
	for body in claw.bodies:
		body.freeze = false
	claw.free_play = false
	claw.played = false

	# 인형 뽑기 추가 설치
	Game.money = 30.0
	for i in 3:
		check(not main.machines.has("claw_%d" % (i + 2)) and Game.buy("claw_add"), "인형 뽑기 추가 설치 %d" % (i + 1))
		check(main.machines.has("claw_%d" % (i + 2)), "%d번째 인형 뽑기" % (i + 2))
	same(Game.money, 0.0, "1대에 10스타")
	check(not Game.can_buy("claw_add") and Game.is_max("claw_add"), "최대 인원까지만 설치")
	Game.coins = 3
	await stand_at("claw_3")
	await click()
	same(main.current, main.machines.claw_3, "추가한 기계로 뽑기")
	if main.current:
		await _play(main.current, MachineBot.new(main.current))
	same(Game.coins, 2, "추가한 기계도 1크레딧")
	await press("back")

	# 처음부터 다시
	Game.set_cell(0, "doll", 1)
	main._restart()
	await wait(3.0)
	same(Game.level("shop"), 0, "다시 시작하면 골목")
	same(Game.coins, 0, "다시 시작하면 동전 없음")
	same(main.machines.keys(), ["claw"], "다시 시작하면 인형 뽑기 1대만 있다")
	same(main.machines.claw.bodies.size(), 10, "새 인형 10개")
	same(main.mode, main.Mode.WALK, "다시 시작한 뒤 걸을 수 있다")


# ------------------------------------------------------------------ 설비 연출
func _held_bills() -> int:
	return main._hands._bills.filter(func(bill: Bill) -> bool: return bill.visible).size()


func _test_shows() -> void:
	await open_game()
	main.start_game()
	await wait(1.2)
	# ATM: 지폐가 밀려 나왔다가 손으로 날아온다.
	await stand_at("atm")
	await wait(0.6)
	check(not main.atm_show._bills.is_empty() and main.atm_show._out > 0.0, "인출하는 동안 지폐가 나온다")
	same(Game.bill, 0, "다 나오기 전에는 돈을 받지 않는다")
	await stand_at("claw")
	await wait(0.6)
	same(main.atm_show._bills.size(), 0, "중간에 떠나면 지폐가 다시 들어간다")
	await stand_at("atm")
	check(await until(func() -> bool: return Game.bill == 1000, 2.0), "인출")
	check(await until(func() -> bool: return _held_bills() == 1, 1.0), "손에 지폐를 든다")
	# 교환기: 동전이 접시에 쌓였다가 지갑으로 들어온다.
	await stand_at("exchange")
	await until(func() -> bool: return Game.coins == 4, 8.0)
	await wait(0.3)
	var show: ExchangeShow = main.exchange_show
	same(show._coins.size(), 4, "바꾼 만큼 동전이 떨어진다")
	same(show.pending, 4, "쌓인 동전은 아직 지갑에 없다")
	check(show.bill != null and _held_bills() == 0, "지폐는 교환기에 들어가 있다")
	for coin in show._coins:
		check(coin.position.y > 0.95 and absf(coin.position.x) < 0.4 and coin.position.z > 0.35 and coin.position.z < 0.95, "동전은 접시 안에 있다 %s" % coin.position)
	await stand_at("claw")
	check(await until(func() -> bool: return show.pending == 0 and show._coins.is_empty(), 3.0), "떠나면 쌓인 동전이 들어온다")
	check(show.bill == null and _held_bills() == 1, "남은 지폐는 손으로 돌아온다")
	same(Game.coins * Data.WON_PER_CREDIT + Game.bill, 1000, "나갔다 와도 금액은 같다")
	await stand_at("exchange")
	check(await until(func() -> bool: return Game.bill == 0, 8.0), "남은 지폐를 마저 바꾼다")
	check(await until(func() -> bool: return show.pending == 0, 3.0), "동전이 모두 지갑에 들어온다")
	same(Game.coins, 10, "10크레딧")
	await wait(0.1)
	same(main.hud._coins.text, "10크레딧", "지갑 표시")
	check(show.bill == null and _held_bills() == 0, "지폐를 다 썼다")
	# 판매대: 계산이 끝나야 금액이 오르고, 점원이 인형을 가져간다.
	Game.take_to_bag(0)
	await stand_at("counter")
	var counter: CounterShow = main.counter_show
	check(Game.bag.is_empty() and Game.money > 0.0 and counter.pending == Game.money, "판매대에 올린 인형은 계산을 기다린다")
	check(await until(func() -> bool: return counter.pending == 0.0, 2.0), "계산")
	check(await until(func() -> bool: return counter._toys == 0 and counter._stars == 0, 3.0), "인형과 별이 남지 않는다")
	await wait(1.0)
	same(main.hud._money.text, Data.star(Game.money), "스타 표시")

	# 업그레이드를 끝낸 상태에서도 밀리거나 남지 않는다.
	give_everything()
	Game.levels.card = 0
	Game.levels.conveyor = 0
	Game.levels.auto_claw = 0
	Game.levels.shop = 0
	Game.bill = 0
	Game.coins = 0
	await stand_at("atm")
	check(await until(func() -> bool: return Game.bill == 50000, 2.0), "5만원 인출")
	await stand_at("exchange")
	var most := [0]
	await until(func() -> bool:
		most[0] = maxi(most[0], show._coins.size())
		return Game.bill == 0, 12.0)
	same(Game.coins, 500, "500크레딧")
	check(most[0] > 20 and most[0] <= ExchangeShow.MAX_COINS, "접시에 쌓이는 동전 수 %d" % most[0])
	check(await until(func() -> bool: return show.pending == 0 and show._coins.is_empty(), 4.0), "많은 동전도 모두 들어온다")
	for i in 50:
		Game.take_to_bag(i % Data.DOLLS.size())
	var before := Game.money
	var worth := 0.0
	for doll in Game.bag:
		worth += Game.doll_price(doll)
	await stand_at("counter")
	check(await until(func() -> bool: return Game.bag.is_empty(), 12.0), "인형 50개 판매")
	check(Game.money >= before + worth - 1.0, "연출을 건너뛰어도 금액은 모두 받는다")
	check(await until(func() -> bool: return counter._toys == 0 and counter._stars == 0 and counter.pending == 0.0, 5.0), "50개를 팔아도 남지 않는다")
	check(await until(func() -> bool: return not is_instance_valid(main._sale_label), 3.0), "판매 금액 글자가 사라진다")
	# 연출이 진행되는 중에 가게를 옮겨도 문제가 없다.
	Game.take_to_bag(3)
	await stand_at("counter")
	Game.money = 1e13
	Game.levels.shop = 0
	Game.buy("shop")
	await wait(3.0)
	check(main.counter_show != counter and main.counter_show.pending == 0.0 and main.hud.stars_on_the_way == 0.0, "이전하면 새 판매대로 시작한다")


# ------------------------------------------------------------------ 자동화
func _test_auto() -> void:
	give_everything()
	Game.levels.count = 1
	Game.levels.conveyor = 0
	Game.levels.auto_wait = 5
	# 추가한 인형 뽑기의 인형은 맞은편 벨트로 나간다.
	Game.trays = {"claw_2": [0, 1, 2]}
	await open_game()
	main.start_game()
	main.player.global_position = Vector3(0, 0, 4)
	await wait(40.0)
	var made := {}
	for kind in Data.KINDS:
		made[kind] = main.machines["auto_" + kind].wins
		check(made[kind] > 0, "자동 %s이(가) 인형을 뽑는다 (%d개)" % [kind, made[kind]])
		same(Game.tray("auto_" + kind).size(), made[kind], "컨베이어가 없으면 자동 %s 배출구에 쌓인다" % kind)
	same(Game.total_sold, 0, "옮기기 전에는 팔리지 않는다")
	check(Game.can_play() and Game.coins == 0, "신용카드가 있으면 동전 없이 뽑는다")
	Game.levels.conveyor = 2
	Game.money = 1e12
	Game.buy("conveyor")
	var earned := Game.total_earned
	same(Game.level("conveyor"), 3, "컨베이어 구매")
	await wait(20.0)
	check(Game.total_earned > earned and Game.total_sold > 0, "컨베이어가 인형을 팔아 준다 (%d개)" % Game.total_sold)
	# 벨트 위의 인형도 저장된다.
	Game.saving.emit()
	var stored := 0
	for key: String in Game.trays:
		stored += Game.trays[key].size()
	same(stored + Game.total_sold, Game.total_dolls + 3, "뽑은 인형 = 판 인형 + 남은 인형")
	check(Game.tray("claw_2").is_empty(), "맞은편 벨트가 인형을 가져간다")
	var claw: Machine = main.machines.claw
	await stand_at("claw")
	await click()
	var bot := MachineBot.new(claw)
	await _play(claw, bot)
	check(claw.attempts == 1, "신용카드로 인형 뽑기")
