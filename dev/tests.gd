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
	same(Data.short(1234.0), "1,234", "천 단위")
	same(Data.short(5.9), "5", "소수점 아래는 버린다")
	same(Data.short(123456.0), "12.34만", "만 단위")
	same(Data.short(120000.0), "12만", "딱 떨어지는 만 단위")
	same(Data.won(1000), "1,000원", "지폐")
	same(Data.with_ro("문방구"), "문방구로", "받침 없는 조사")
	same(Data.with_ro("쇼핑몰"), "쇼핑몰로", "ㄹ 받침 조사")
	same(Data.with_ro("놀이공원"), "놀이공원으로", "받침 있는 조사")
	for item in Data.UPGRADES:
		check(Data.CATEGORIES.any(func(cat: Dictionary) -> bool: return cat.id == item.cat), "%s 탭이 있다" % item.id)
		same(UpgradeWindow.change_text(item, 0, 1).is_empty(), item.max == 1, "%s 효과는 단계가 있을 때만 보여 준다" % item.id)
		for level in int(item.max):
			var cost := Data.upgrade_cost(item.id, level)
			check(cost >= 1.0 and cost == floorf(cost), "%s 가격은 정수" % item.id)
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
	check(not Game.can_buy("claw_wait"), "자동 기계가 없으면 대기시간을 살 수 없다")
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
	check(Game.can_buy("claw_wait"), "자동 기계를 사면 대기시간이 열린다")
	check(not Game.can_buy("push_wait"), "다른 기계의 대기시간은 따로 열린다")
	check(absf(Data.auto_wait(0) - Data.AUTO_WAIT) < 0.001, "처음 대기시간")
	check(absf(Data.auto_wait(1) - Data.AUTO_WAIT * 0.8) < 0.001, "대기시간 20% 감소")
	same([Data.upgrade("claw_aim").cost, Data.upgrade("claw_keep").cost], [10.0, 50.0], "집게 예상 위치 10, 포기하지 않는 집게 50")
	same([Data.upgrade("price").max, Data.upgrade("conveyor").max], [10, 1], "판매 가격 10단계, 컨베이어 1단계")
	var price := Game.doll_price(0)
	Game.buy("shop")
	check(absf(Game.doll_price(0) - price * 2.0) < 0.001, "이전하면 판매 금액 2배")
	# 두 배 걸기: 살 때마다 1회 비용과 인형의 가치가 함께 2배가 된다.
	for level in 4:
		price = Game.doll_price(0)
		check(Game.buy("bet"), "두 배 걸기 %d단계" % (level + 1))
		same(Game.play_cost(), 2 << level, "1회 비용")
		check(absf(Game.doll_price(0) - price * 2.0) < 0.001, "인형 가치")
	check(Game.is_max("bet"), "최대 16배")
	Game.coins = 15
	check(not Game.can_play() and not Game.pay_play(), "16크레딧보다 적으면 뽑을 수 없다")
	Game.coins = 17
	check(Game.pay_play(), "16크레딧으로 뽑는다")
	same(Game.coins, 1, "16크레딧을 쓴다")
	check(Game.has_machine("push") and not Game.has_machine("clip"), "문방구에서 밀어내기만 열린다")
	Game.money = 8.0
	check(not Game.buy("price"), "돈이 모자라면 살 수 없다")
	same(Game.money, 8.0, "실패한 구매는 돈을 쓰지 않는다")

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

	# 스타는 언제나 정수로 받고, 버려진 나머지는 다음 판매에 더한다.
	Game.reset()
	Game.levels.price = 1
	Game.missions.assign([])
	var worth := 0.0
	for i in 40:
		worth += Game.doll_price(i % 5)
		var paid := Game.sell(i % 5)
		check(paid == floorf(paid) and Game.money == floorf(Game.money), "정수로 받는다 (%s)" % paid)
	check(absf(Game.money - worth) < 1.001, "여러 번 팔면 정확한 값과 같다 (%s, %s)" % [Game.money, worth])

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
			check(mission.goal >= 1.0 and mission.reward >= 1.0 and not Game.mission_text(mission).is_empty(), "미션 %s" % mission)
			check(mission.goal == floorf(mission.goal) and mission.reward == floorf(mission.reward), "미션 목표와 보상은 정수 %s" % mission)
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
	check(shown.call("claw").has("auto_claw") and not shown.call("claw").has("claw_wait"), "자동 기계를 사기 전에는 대기시간을 숨긴다")
	check(not shown.call("claw").has("claw_add"), "혼자 플레이하면 추가 설치를 숨긴다")
	Game.players = 3
	check(shown.call("claw").has("claw_add"), "여럿이 플레이하면 추가 설치가 나타난다")
	Game.levels.claw_add = 2
	check(not shown.call("claw").has("claw_add"), "인원만큼 설치하면 숨긴다")
	Game.players = 1
	Game.levels.claw_add = 0
	Game.levels.auto_claw = 1
	check(shown.call("claw").has("claw_wait"), "자동 기계를 사면 대기시간이 나타난다")
	Game.levels.bag = 5
	Game.levels.shop = 1
	same(shown.call("move"), ["speed", "bag", "conveyor"], "조건을 채우면 컨베이어가 나타난다")
	same(shown.call("push"), ["push_speed", "push_force", "push_head", "push_slick", "push_lines", "auto_push"], "문방구에서 밀어내기 업그레이드가 나타난다")
	same(Data.CATEGORIES.map(func(cat: Dictionary) -> String: return cat.id).has("auto"), false, "자동 탭은 없다")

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
	Game.money = 1234567890.0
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
	same(Game.money, 47.0, "예전 돈 1/100을 반올림하고 끝낸 미션 보상을 더한다")
	check(absf(Game.missions[0].goal - 120.0) < 0.001 and Game.missions[1].goal == 14.0, "예전 미션 목표")
	Game.from_dict(JSON.parse_string(JSON.stringify(Game.to_dict())))
	same(Game.coins, 13, "한 번만 바꾼다")
	# 인형 수와 자동 대기시간이 공통 업그레이드였던 파일
	Game.from_dict({"version": 2, "money": 100.6, "total_dolls": 28, "levels": {"count": 2, "auto_wait": 4, "auto_claw": 1, "price": 3, "conveyor": 3, "claw_add": 2, "shop": 1, "bag": 5},
		"trays": {"claw": [0], "claw_2": [1, 2], "belt_front": [3], "belt": [4]},
		"machines": {"claw": {"dolls": []}, "claw_2": {"dolls": []}, "push": {"dolls": []}, "auto_claw": {"dolls": []}}})
	same(Game.money, 121.0, "정수로 바꾸고 추가 설치 비용 20을 돌려준다")
	same([Game.level("claw_count"), Game.level("push_lines"), Game.level("gun_lines")], [2, 2, 2], "인형 수는 기계마다 이어진다")
	same([Game.level("claw_wait"), Game.level("push_wait")], [4, 0], "대기시간은 산 자동 기계에만 이어진다")
	same([Game.level("price"), Game.level("conveyor"), Game.level("claw_add")], [6, 1, 0], "판매 가격, 컨베이어, 추가 설치")
	check(Data.PRICE_MULT[6] >= 3.0, "판매 가격은 낮아지지 않는다")
	same(Game.tray("claw"), [0, 1, 2, 3], "추가 기계의 인형은 첫 기계로 옮긴다")
	same(Game.machine_states.keys(), ["claw", "auto_claw"], "배치가 달라진 기계는 새로 채운다")
	Game.from_dict({"version": 2, "levels": {}, "machines": {"clip": {"rows": [[[5, 0.3]]], "angles": [1.5]}}})
	check(Game.machine_states.clip.pins == [[5, 0.3]] and Game.machine_states.clip.angle == 1.5, "벌어진 빨래집게는 이어진다")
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
	var pin := clip.pins[0]
	pin.open = 0.45
	var pin_doll := pin.doll
	var toy_z := toy.z
	var claw_dolls := _claw_dolls()
	Game.bill = 1000
	Game.save_game()
	main.free()
	Game.reset()
	await open_game()
	same(main.hud._bill.text, "1,000원", "들고 있던 지폐를 이어서 보여 준다")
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
	var pin := (main.machines.clip as ClipMachine).pins[0]
	check(absf(pin.open - 0.45) < 0.001 and pin.doll == pin_doll, "%s: 벌어진 정도 유지" % when)
	same(_claw_dolls(), claw_dolls, "%s: 집게 기계 속 인형 유지" % when)


# ------------------------------------------------------------------ 처음부터 판매까지
func _test_loop() -> void:
	await open_game()
	same(main.mode, main.Mode.TITLE, "제목 화면으로 시작")
	check(not main.hud._bill_chip.visible, "지폐가 없으면 0원을 보여 주지 않는다")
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
	check(main.hud._bill_chip.visible, "지폐를 들면 금액을 보여 준다")
	check(await walk("exchange"), "교환기까지 걷기")
	var frames := Engine.get_physics_frames()
	check(await until(func() -> bool: return Game.coins == 10, 20.0), "크레딧 교환")
	var taken := (Engine.get_physics_frames() - frames) / 60.0
	check(absf(taken - 10.0 / Data.EXCHANGE_RATE[0]) < 1.0, "교환 시간은 크레딧 개수에 비례 (%.1f초)" % taken)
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
	check(Game.money >= Data.BASE_PRICE, "판매 금액 %s" % Data.short(Game.money))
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
			var push := machine as PushMachine
			check(push.standing().any(func(toy: ShelfMachine.Toy) -> bool: return absf(toy.yaw) > 0.001 or toy.z < push.line_z(0) - 0.01) or push.wins > 0, "인형이 밀렸다")
			same(push.rod, push.home(), "밀고 나면 봉이 처음 자리로 돌아온다")
			await _check_turning(push)
		else:
			var clip := machine as ClipMachine
			var pin := clip.pins[0]
			var said: Array[String] = []
			clip.message.connect(func(text: String, _color: Color) -> void: said.append(text))
			# 판정 전에 고리가 한 번 더 움직이는 만큼 앞에 둔다. 먼저 빨래집게 사이를 눌러 빗나간다.
			clip.angle -= clip.pin_angle(0) + clip.ring_speed() / 60.0 + PI / clip.pins.size()
			clip.input_fire = true
			await wait(0.05)
			check(clip.pins.all(func(p: ClipMachine.Pin) -> bool: return p.open == 0.0), "사이를 누르면 빗나간다")
			await until(func() -> bool: return not clip.busy(), 5.0)
			clip.angle -= clip.pin_angle(0) + clip.ring_speed() / 60.0 - 0.06 / ClipMachine.RING
			clip.input_fire = true
			await wait(0.05)
			check(pin.open > 0.0 and pin.open < 1.0, "아슬아슬하면 조금 벌어진다 (%.2f)" % pin.open)
			await until(func() -> bool: return not clip.busy(), 5.0)
			same(said, [] as Array[String], "판정을 글로 보여 주지 않는다")
			clip.angle -= clip.pin_angle(0) + clip.ring_speed() / 60.0
			var wins := clip.wins
			coins = Game.coins
			clip.input_fire = true
			await wait(0.05)
			check(pin.falling or clip.wins > wins, "정확하면 바로 떨어진다")
			await until(func() -> bool: return clip.wins > wins and not clip.busy(), 5.0)
			same(clip.wins, wins + 1, "떨어진 인형이 배출구로 나온다")
			same(Game.coins, coins - 1, "빨래집게 1회에 1크레딧")
			check(await until(func() -> bool: return clip.pins.all(func(p: ClipMachine.Pin) -> bool: return p.doll >= 0 and not p.falling), 6.0), "빈 빨래집게를 다시 채운다")
		await press("back")
		check(main.current == null, "%s 나가기" % kind)

	# 크레딧이 없으면 시작하지 않는다.
	Game.coins = 0
	await stand_at("push")
	await click()
	var attempts: int = main.current.attempts
	await click()
	await wait(0.2)
	same(main.current.attempts, attempts, "크레딧이 없으면 뽑을 수 없다")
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
	await wait(0.05)
	check(not claw._marker.visible, "사기 전에는 집게가 내려갈 자리를 보여 주지 않는다")
	Game.levels.claw_aim = 1
	await wait(0.05)
	check(claw._marker.visible, "집게 예상 위치")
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

	# 줄 수를 늘리면 바로 채운다.
	for kind: String in ["push", "gun"]:
		var shelf: ShelfMachine = main.machines[kind]
		for level in 3:
			Game.levels[kind + "_lines"] = level
			Game.money = 1e12
			check(Game.buy(kind + "_lines"), "%s 인형 줄 수 %d" % [kind, level + 2])
			await until(func() -> bool: return shelf.standing().size() == 10 * (level + 2), 12.0)
			same(shelf.standing().size(), 10 * (level + 2), "%s %d줄" % [kind, level + 2])
	same(main.machines.clip.pins.size(), 10, "빨래집게는 늘 10개")
	same(claw.target_count(), 10, "인형 수는 기계마다 따로 늘어난다")

	# 사지 않은 기계의 자리에는 아무것도 없다.
	for key: String in main.BACK_SLOTS.keys() + main.FRONT_SLOTS.keys():
		var installed: bool = main.machines.has(key)
		same(main.world.get_node_or_null("slot_" + key) != null, installed, "%s 자리" % key)
	same(main.machines.size(), 4, "기계 4대만 보인다")

	# 인형 뽑기 추가 설치는 여럿이 플레이할 때만 된다.
	Game.money = 30.0
	check(not Game.buy("claw_add"), "혼자서는 추가 설치할 수 없다")
	Game.players = 4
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

	Game.players = 1

	# 새로하기
	Game.set_cell(0, "doll", 1)
	main._restart()
	await wait(3.0)
	same(Game.level("shop"), 0, "다시 시작하면 골목")
	same(Game.coins, 0, "다시 시작하면 크레딧 없음")
	same(main.machines.keys(), ["claw"], "다시 시작하면 인형 뽑기 1대만 있다")
	same(main.machines.claw.bodies.size(), 10, "새 인형 10개")
	same(main.mode, main.Mode.WALK, "다시 시작한 뒤 걸을 수 있다")


## 인형의 한쪽을 밀면 그쪽은 뒤로 가고 반대쪽은 앞으로 나온다.
func _check_turning(push: PushMachine) -> void:
	for side: float in [-1.0, 1.0]:
		var toy: ShelfMachine.Toy = null
		for other in push.standing(0):
			if push.is_front(other) and absf(other.yaw) < 0.001 and other.vel == Vector2.ZERO and (toy == null or other.mass() < toy.mass()):
				toy = other
		check(toy != null, "밀지 않은 인형이 남아 있다")
		if toy == null:
			return
		var edge := func(way: float) -> float: return toy.z + (Basis(Vector3.UP, toy.yaw) * Vector3(way * push.radius, 0, 0)).z
		push.rod = Vector2(toy.x + side * 0.08, push.toy_center(toy).y)
		var hit: float = edge.call(side)
		var far: float = edge.call(-side)
		var from := toy.z
		push.input_fire = true
		await wait(0.1)
		await until(func() -> bool: return not push.busy(), 15.0)
		check(toy.yaw * side > 0.2, "%s쪽을 밀면 돈다 (%.2f)" % ["오른" if side > 0.0 else "왼", toy.yaw])
		check(edge.call(side) < hit - 0.02 and edge.call(-side) > far + 0.005, "민 쪽은 뒤로, 반대쪽은 앞으로 (%.3f, %.3f)" % [edge.call(side) - hit, edge.call(-side) - far])
		check(from - toy.z < push.push_distance() / push.weight(toy) * 0.8, "가운데를 밀 때보다 조금만 밀린다")
		await wait(0.5)


# ------------------------------------------------------------------ 제목 화면과 엔딩
func _test_ending() -> void:
	# 저장이 있으면 제목 화면에 '새로하기'가 나오고, 한 번 더 확인한 뒤에 지운다.
	Game.money = 500.0
	Game.total_dolls = 77
	Game.save_game()
	Game.reset()
	await open_game()
	var fresh := _title_button("새로하기")
	check(fresh != null and _title_button("이어서 하기") != null, "이어서 하기와 새로하기")
	if fresh == null:
		return
	fresh.pressed.emit()
	await wait(1.0)
	same(Game.total_dolls, 77, "한 번 눌러서는 지우지 않는다")
	same(main.mode, main.Mode.TITLE, "한 번 더 묻는다")
	fresh.pressed.emit()
	await wait(3.0)
	same([Game.total_dolls, Game.money, main.mode], [0, 0.0, main.Mode.WALK], "새로 시작한다")
	check(not main.hud.title_open() and main.hud._play.visible, "바로 플레이한다")

	# 목표를 이루면 엔딩이 나온다.
	same(main.hud._percent.text, "0.0%", "처음 퍼센트")
	Game.total_dolls = Data.GOAL / 2 - 1
	Game.win_doll(0)
	same(main.hud._percent.text, "50.0%", "절반")
	Game.total_dolls = Data.GOAL - 2
	Game.win_doll(0)
	same(main.hud._percent.text, "99.9%", "끝나기 전에는 100%가 아니다")
	Game.play_seconds = 3.0 * 3600.0 + 25.0 * 60.0 + 10.0
	Game.win_doll(1)
	same(main.hud._percent.text, "100.0%", "목표 달성")
	var ending: Ending = main.hud.ending
	check(ending.visible and main.player.frozen, "엔딩이 열리고 걷지 않는다")
	await wait(6.4)
	same(ending._dolls.text, Data.comma(Data.GOAL) + "개", "뽑은 인형 수")
	same(ending._time.text, "3시간 25분", "플레이 타임")
	await until(func() -> bool: return ending._letters[-1].modulate.a > 0.9, 6.0)
	check(ending._letters.all(func(letter: Label) -> bool: return letter.modulate.a > 0.9), "제목이 모두 나온다")
	await until(func() -> bool: return not ending._button.disabled, 8.0)
	await wait(1.0)
	var left := ending._letters.filter(func(letter: Label) -> bool: return letter.modulate.a > 0.05)
	same("".join(left.map(func(letter: Label) -> String: return letter.text)), "GG", "제목이 GG로 바뀐다")
	var middle: float = (left[0].get_global_rect().get_center().x + left[-1].get_global_rect().get_center().x) / 2.0
	check(absf(middle - ending.size.x / 2.0) < 12.0, "GG가 가운데에 모인다")
	check(ending._button.modulate.a > 0.9, "계속하기 버튼")
	ending._button.pressed.emit()
	await wait(0.2)
	check(not ending.visible and not main.player.frozen, "계속 플레이할 수 있다")


func _title_button(text: String) -> Button:
	for child in main.hud._title.get_child(0).get_children():
		if child is Button and child.text == text:
			return child
	return null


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
	same(main.hud._coins.text, "10", "지갑 표시")
	check(not main.hud._bill_chip.visible, "지폐를 다 쓰면 0원을 보여 주지 않는다")
	check(show.bill == null and _held_bills() == 0, "지폐를 다 썼다")
	# 판매대: 계산이 끝나야 금액이 오르고, 점원이 인형을 가져간다.
	Game.take_to_bag(0)
	await stand_at("counter")
	var counter: CounterShow = main.counter_show
	check(Game.bag.is_empty() and Game.money > 0.0 and counter.pending == Game.money, "판매대에 올린 인형은 계산을 기다린다")
	check(await until(func() -> bool: return counter.pending == 0.0, 2.0), "계산")
	check(await until(func() -> bool: return counter._toys == 0 and counter._stars == 0, 3.0), "인형과 별이 남지 않는다")
	await wait(1.0)
	same(main.hud._money.text, Data.short(Game.money), "스타 표시")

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
	for id: String in ["claw_count", "push_lines", "gun_lines"]:
		Game.levels[id] = 1
	Game.levels.conveyor = 0
	for kind in Data.KINDS:
		Game.levels[kind + "_wait"] = 5
	Game.players = Data.MAX_PLAYERS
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
		check(main.stations["auto_" + kind]._pad_mesh == null and main.stations[kind]._pad_mesh != null, "자동 %s 앞에는 원이 없다" % kind)
	same(Game.total_sold, 0, "옮기기 전에는 팔리지 않는다")
	check(Game.can_play() and Game.coins == 0, "신용카드가 있으면 동전 없이 뽑는다")
	Game.money = 1e12
	Game.buy("conveyor")
	var earned := Game.total_earned
	same(Game.level("conveyor"), 1, "컨베이어 구매")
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
