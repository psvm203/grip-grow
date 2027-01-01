extends Node
## 기능 검사. 실제 게임 장면을 키 입력과 클릭으로 조작한다. 실제 저장 파일은 건드리지 않는다.
##   sh dev/tests.sh            전체(묶음마다 동시에 실행)
##   sh dev/tests.sh rules      한 묶음만
## 묶음 이름 뒤에 숫자를 더 적어 직접 실행하면 그 숫자로 난수를 정한다. 예: -- soak 3

const SAVE := "user://test_%s.json"

var main: Node3D
var _failed := 0
var _checked := 0
var _group := ""


func _ready() -> void:
	_group = OS.get_cmdline_user_args()[0]
	Game.save_path = SAVE % "_".join(OS.get_cmdline_user_args())
	Net.profile_path = "user://tests_profile.json"
	Game.erase_save()
	Game._autosave = -1e9
	Game.events_enabled = false
	var picked := OS.get_cmdline_user_args()
	seed(int(picked[1]) if picked.size() > 1 else 11)
	await call("_test_" + _group)
	if main:
		main.queue_free()
		await get_tree().process_frame
	same(Node.get_orphan_node_ids().map(func(id: int) -> String: return str(instance_from_id(id))), [], "끝낼 때 경고가 나지 않게, 만들고 버려 둔 노드가 없다")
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


func click(at := Vector2(800, 450), button := MOUSE_BUTTON_LEFT) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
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


## 다음 지역으로 옮긴다. 이동하는 장면은 건너뛴다.
func move_shop() -> void:
	check(Game.buy("shop"), "%s 이전한다" % Data.with_ro(Data.SHOPS[mini(Game.level("shop"), Data.SHOPS.size() - 1)]))
	await until(func() -> bool: return main.hud.map.playing(), 3.0)
	main.hud.map.skip()
	await until(func() -> bool: return not main.player.frozen, 3.0)


## 업그레이드 단계를 바로 정하고, 산 것처럼 알린다. 기계는 하던 판을 마친 뒤에 적용한다.
func grant(id: String, level: int) -> void:
	Game.levels[id] = level
	Game.upgraded.emit(id)


# ------------------------------------------------------------------ 규칙
func _test_rules() -> void:
	_check_exported_files()
	same(Data.short(1234.0), "1,234", "천 단위")
	same(Data.short(5.9), "5", "소수점 아래는 버린다")
	same(Data.short(123456.0), "12.34만", "만 단위")
	same(Data.short(120000.0), "12만", "딱 떨어지는 만 단위")
	same(Data.won(1000), "1,000원", "지폐")
	same(Data.with_ro("과자나라"), "과자나라로", "받침 없는 조사")
	same(Data.with_ro("쇼핑몰"), "쇼핑몰로", "ㄹ 받침 조사")
	same(Data.with_ro("놀이공원"), "놀이공원으로", "받침 있는 조사")
	for item in Data.UPGRADES:
		check(Data.CATEGORIES.any(func(cat: Dictionary) -> bool: return cat.id == item.cat), "%s 탭이 있다" % item.id)
		same(UpgradeWindow.change_text(item, 0, 1).is_empty(), item.max == 1 or item.id == "shop", "%s 효과는 단계가 있을 때만 보여 준다" % item.id)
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
		for level in int(item.max) + 1:
			check(FileAccess.file_exists("res://assets/icons/%s.png" % Data.picture(item.id, level)), "%s %d단계 아이콘" % [item.id, level])
			check(not Data.title(item.id, level).is_empty(), "%s %d단계 제목" % [item.id, level])
			check(not Data.effect(item.id, level).contains("%p"), "%s의 효과는 퍼센트로 적는다" % item.id)
		check(not item.desc.contains(".") and not item.desc.contains("%p"), "%s 설명에는 온점을 찍지 않는다" % item.id)
	for kind in Data.KINDS:
		for grade in Data.GRADES.size():
			check(Data.dolls_of(kind).any(func(doll: int) -> bool: return Data.DOLLS[doll].grade == grade), "%s에 등급 %d 인형이 있다" % [kind, grade])
	for shop in Data.SHOPS.size():
		for luck in 6:
			var chances := Data.grade_chances(shop, luck)
			var sum := 0.0
			for chance in chances:
				sum += chance
			check(absf(sum - 1.0) < 0.001, "등급 확률의 합은 1")

	# 탈것, 가방, 가게는 살 물건의 이름을 제목으로 쓰고 '운동화 → 스케이트' 같은 문구는 쓰지 않는다.
	same([Data.title("speed", 2), Data.title("speed", 5), Data.title("bag", 1), Data.title("shop", 1)], ["스케이트", "제트부츠", "에코백", "쇼핑몰"], "업그레이드 제목")
	same([Data.title("price", 0), Data.title("price", 1), Data.title("price", 9)], ["예쁜 가격표", "반짝 스티커", "세상에 하나뿐"], "판매 가격도 다음 단계의 이름을 쓴다")
	check(not UpgradeWindow.change_text(Data.upgrade("price"), 1, 2).contains("반짝 스티커"), "예쁜 가격표 → 반짝 스티커는 보여 주지 않는다")
	same(UpgradeWindow.change_text(Data.upgrade("speed"), 2, 3), "초속 4.8m → 6.0m", "탈것은 효과만 보여 준다")
	same(UpgradeWindow.change_text(Data.upgrade("shop"), 1, 2), "", "가게는 이름만 보여 준다")
	same([Data.title("coin", 0), Data.title("bet", 0)], ["크레딧 가치", "더블로 가"], "바뀐 이름")
	for kind in Data.KINDS:
		same([Data.upgrade_cost(kind + "_add", 0), int(Data.upgrade(kind + "_add").max)], [10.0, 1], "%s 추가 설치는 10스타, 1대만" % kind)
		same(Data.upgrade(kind + "_add").desc, "%s 기계를 1대 추가로 설치한다" % Data.MACHINES[kind].name, "%s 추가 설치의 설명" % kind)
	for i in range(1, Data.KINDS.size()):
		check(Data.MACHINES[Data.KINDS[i]].mult > Data.MACHINES[Data.KINDS[i - 1]].mult and Data.MACHINES[Data.KINDS[i]].shop >= Data.MACHINES[Data.KINDS[i - 1]].shop, "%s의 인형은 앞의 기계보다 비싸다" % Data.KINDS[i])
	same(Data.UPGRADES.filter(func(item: Dictionary) -> bool: return item.cat == "claw").slice(0, 2).map(func(item: Dictionary) -> String: return item.id), ["claw_aim", "claw_keep"], "인형 뽑기 탭의 순서")
	# 이전 단계보다 값이 지나치게 뛰지 않는다. 수입이 크게 뛰는 가게만 다르다.
	for item in Data.UPGRADES:
		if item.max > 1 and item.id != "shop":
			check(item.grow <= 8.0, "%s 값은 한 단계에 8배 넘게 오르지 않는다" % item.id)
	same([Data.upgrade_cost("price", 0), Data.upgrade_cost("speed", 2) < 500.0], [130.0, true], "예쁜 가격표는 130스타, 스케이트는 500스타가 안 된다")
	Game.money = 1e15
	check(Game.can_buy("turtle"), "거북이 직원은 다른 업그레이드 없이도 부를 수 있다")
	check(Data.upgrade_cost("turtle", 0) > Data.upgrade_cost("bag", 4) * 5.0, "그 대신 가방을 모두 사는 것보다 훨씬 비싸다")
	check(not Game.can_buy("card"), "화폐 업그레이드 전에는 신용카드를 살 수 없다")
	check(not Game.can_buy("claw_wait"), "점원이 없으면 쉬는 시간을 살 수 없다")
	check(not Game.can_buy("push_speed") and not Game.can_buy("push_clerk"), "오락실 전에는 밀어내기 업그레이드를 살 수 없다")
	for i in 5:
		check(Game.buy("bag"), "가방 %d단계" % (i + 1))
	check(not Game.buy("bag"), "끝까지 산 업그레이드는 더 살 수 없다")
	for id: String in ["atm", "exchange", "coin"]:
		check(not Game.can_buy("card"), "%s 전에는 신용카드가 잠겨 있다" % id)
		while Game.buy(id):
			pass
	check(Game.can_buy("card"), "화폐 업그레이드를 끝내면 신용카드가 열린다")
	Game.buy("claw_clerk")
	check(Game.can_buy("claw_wait"), "점원을 고용하면 쉬는 시간이 열린다")
	check(not Game.can_buy("push_wait"), "다른 점원의 쉬는 시간은 따로 열린다")
	check(absf(Data.clerk_rest(0) - Data.CLERK_REST) < 0.001, "처음 쉬는 시간")
	check(absf(Data.clerk_rest(1) - Data.CLERK_REST * 0.8) < 0.001, "쉬는 시간 20% 감소")
	for kind in Data.KINDS:
		# 새 기계가 들어온 뒤로 두 지역 안에 고용할 수 있는 값이다.
		var next := int(Data.MACHINES[kind].shop) + 2
		check(next >= Data.upgrade("shop").max or Data.upgrade_cost(kind + "_clerk", 0) < Data.upgrade_cost("shop", next), "%s 점원의 값" % kind)
	same([Data.upgrade("claw_aim").cost, Data.upgrade("claw_keep").cost], [5.0, 50.0], "집게 예상 위치 5, 포기하지 않는 집게 50")
	same(Data.upgrade_cost("claw_count", 0), 50.0, "기계 속 인형 수 50")
	same([Data.upgrade("price").max, Data.upgrade("turtle").max], [10, 5], "판매 가격 10단계, 거북이 직원 5단계")
	check(range(5).all(func(level: int) -> bool: return Data.TURTLE_SPEED[level + 1] > Data.TURTLE_SPEED[level] and Data.cart_size(level + 1) > Data.cart_size(level)), "거북이는 단계마다 빨라지고, 가방이 커지면 많이 싣는다")
	for kind: String in ["push", "clip"]:
		same([Data.upgrade(kind + "_stock").kind, Data.effect(kind + "_stock", 0), Data.effect(kind + "_stock", 1)], [kind, "60초에 1개", "42초에 1개"], "%s 재입고 시간" % kind)
	same([Data.bought_text("speed", 3), Data.bought_text("claw_force", 2), Data.bought_text("claw_aim", 1), Data.bought_text("claw_clerk", 1), Data.bought_text("push_add", 1), Data.bought_text("turtle", 1)],
		["스케이트를 샀어요!", "집게 힘이 2단계가 되었어요!", "집게 예상 위치를 샀어요!", "인형 뽑기 점원이 왔어요!", "밀어내기를 추가 설치했어요!", "거북이 직원이 왔어요!"], "산 것을 알리는 말")
	var price := Game.doll_price(0)
	var bonus_before := 1.0 + Game.bonus_percent() / 100.0
	check(Game.missing("shop").is_empty() and Game.buy("shop"), "이 지역의 인형을 뽑지 않아도 옮길 수 있다")
	check(absf(Game.doll_price(0) / price - (bonus_before + 0.5) / bonus_before) < 0.001, "지역을 옮기면 수익이 50% 늘어난다")
	# 지금 지역에서 아직 뽑지 못한 귀한 인형은 조금 더 자주 나온다.
	Game.levels.shop = 3
	check(Data.grade_chances(3, Game.level("luck"))[4] < Data.LOCAL_CHANCE and is_equal_approx(Game.chances_of("clip")[4], Data.LOCAL_CHANCE), "찾는 인형은 더 자주 나온다")
	check(is_equal_approx(Game.chances_of("clip").reduce(func(sum: float, chance: float) -> float: return sum + chance, 0.0), 1.0), "확률의 합은 1")
	same(Game.chances_of("gun"), Data.grade_chances(3, Game.level("luck")), "다른 지역의 기계는 그대로다")
	Game.collected[Data.dolls_of("clip")[5]] = 1
	same(Game.chances_of("clip")[4], Data.grade_chances(3, Game.level("luck"))[4], "뽑고 나면 원래대로 돌아온다")
	Game.levels.shop = 1
	Game._income_factor = -1.0
	# 더블로 가: 살 때마다 1회 비용과 인형의 가치가 함께 2배가 된다.
	for level in 4:
		price = Game.doll_price(0)
		check(Game.buy("bet"), "더블로 가 %d단계" % (level + 1))
		same(Game.play_cost(), 2 << level, "1회 비용")
		check(absf(Game.doll_price(0) - price * 2.0) < 0.001, "인형 가치")
	check(Game.is_max("bet"), "최대 16배")
	Game.coins = 15
	check(not Game.can_play() and not Game.pay_play(), "16크레딧보다 적으면 뽑을 수 없다")
	Game.coins = 17
	check(Game.pay_play(), "16크레딧으로 뽑는다")
	same(Game.coins, 1, "16크레딧을 쓴다")
	check(Game.has_machine("push") and Game.has_machine("dart") and not Game.has_machine("gun"), "오락실에서 밀어내기와 다트가 열린다")
	Game.money = 3.0
	check(not Game.buy("price"), "돈이 모자라면 살 수 없다")
	same(Game.money, 3.0, "실패한 구매는 돈을 쓰지 않는다")

	Game.reset()
	check(Game.withdraw(), "인출")
	same(Game.money, 0.0, "인출해도 보유한 돈은 그대로")
	same(Game.bill, 1000, "천원 인출")
	check(not Game.withdraw(), "지폐를 들고 있으면 다시 인출하지 않는다")
	Game.events_enabled = true
	Game.learn("exchange")
	var given := 0
	for i in 400:
		Game.coins = 0
		Game.bill = 1000
		var bonus := Game.exchange()
		given += int(bonus > 0)
		if bonus not in [0, 10] or Game.coins != 10 + bonus or Game.bill != 0:
			check(false, "덤은 넣은 돈만큼이다(%d)" % bonus)
	check(given > 20 and given < 85, "교환기가 가끔 덤을 준다(400번 중 %d번)" % given)
	Game.events_enabled = false
	Game.learned.erase("exchange")
	Game.coins = 0
	Game.bill = 1000
	same(Game.exchange_coins(), [1, 1, 1, 1, 1, 1, 1, 1, 1, 1] as Array[int], "천원은 100원 10개")
	check(absf(Game.exchange_time() - 10.0 / Data.EXCHANGE_RATE[0]) < 0.001, "교환 시간은 크레딧 개수에 비례한다")
	same([Game.bill, Game.coins], [1000, 0], "다 바뀌기 전에는 지폐를 들고 있는 것으로 친다")
	same([Game.exchange(), Game.bill, Game.coins], [0, 0, 10], "다 바뀌면 크레딧을 받는다")
	check(not Game.can_withdraw() and not Game.withdraw(), "크레딧이 있으면 인출할 수 없다")
	Game.levels.bet = 2
	Game.coins = 3
	check(Game.can_withdraw() and Game.withdraw(), "기계를 할 수 없을 만큼 적으면 인출할 수 있다")
	same([Game.bill, Game.coins], [1000, 3], "남은 크레딧은 그대로다")
	Game.exchange()
	same(Game.coins, 13, "남은 크레딧에 더해진다")
	Game.levels.bet = 0
	# 큰 동전으로 나누어떨어지지 않아도 있는 동전으로만 내준다.
	Game.levels.coin = 2
	Game.bill = 900
	same(Game.exchange_coins(), [5, 2, 2] as Array[int], "9크레딧은 5, 2, 2")
	Game.bill = 0
	Game.levels.coin = 0
	Game.coins = 10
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
	same(Data.ALBUM_BONUS, [4, 8, 16] as Array[int], "도감 보너스는 4, 8, 16")
	same(Game.album_percent(), Data.ALBUM_BONUS[0] + Data.ALBUM_BONUS[1] + Data.ALBUM_BONUS[2], "도감 보너스")
	check(absf(Game.income_factor() - (1.0 + Game.album_percent() / 100.0)) < 0.0001, "도감 보너스가 수입에 반영된다")

	Game.reset()
	same(Game.missions.size(), 3, "미션 3개")
	for shop in Data.SHOPS.size():
		for mood in 6:
			for doll in Data.DOLLS.size():
				for line: String in KeeperTalk.LINES[shop][mood]:
					var said := KeeperTalk.fill(line, Data.DOLLS[doll].name)
					if said.contains("{") or said.split("\n").size() > 2:
						check(false, "점원의 말: %s" % said)
	same(KeeperTalk.fill("{을} {이} {은}", "펭귄") + KeeperTalk.fill("{을} {이} {은}", "토끼"), "펭귄을 펭귄이 펭귄은토끼를 토끼 토끼는", "조사")
	for key: String in ["music", "sound", "look"]:
		for number in 101:
			same(SettingsWindow.to_shown(key, SettingsWindow.to_setting(key, number)), float(number), "%s 설정 %d" % [key, number])
	same(SettingsWindow.to_shown("look", 1.0), 50.0, "마우스 감도 1배는 50")
	for level in 6:
		# 미션은 가게마다 정해진 차례로 나오고, 목록을 마친 뒤에도 끊이지 않는다.
		var orders := []
		for run in 2:
			Game.reset()
			Game.levels.shop = level
			Game.total_dolls = 100
			Game.missions.clear()
			Game.mission_stage = -1
			seed(run + 1)
			var types := []
			for i in 60:
				var mission := Game._new_mission()
				types.append([mission.type, mission.goal])
				check(mission.goal >= 1.0 and mission.reward >= 1.0 and not Game.mission_text(mission).is_empty(), "미션 %s" % mission)
				check(mission.goal == floorf(mission.goal) and mission.reward == floorf(mission.reward), "미션 목표와 보상은 정수 %s" % mission)
				check(Game._is_mission(mission.type), "불러올 수 있는 미션 %s" % mission.type)
				var tail: String = mission.type.get_slice("_", 1)
				check(tail not in Data.KINDS or Game.has_machine(tail), "%s에서 할 수 있는 미션 %s" % [Data.SHOPS[level], mission.type])
				check(not mission.type.begins_with("grade_") or Data.grade_chances(level, 0)[int(tail)] > 0.0, "%s에서 나오는 등급 %s" % [Data.SHOPS[level], mission.type])
			orders.append(types)
		same(orders[0], orders[1], "%s의 미션은 늘 같다" % Data.SHOPS[level])
		same(orders[0].slice(0, Data.MISSIONS[level].size()).map(func(item: Array) -> Array: return [item[0], item[1]]), Data.MISSIONS[level].map(func(item: Array) -> Array: return [item[0], float(item[1])]), "%s의 미션은 적힌 차례대로 나온다" % Data.SHOPS[level])
	Game.reset()
	var done: Array = []
	Game.mission_done.connect(func(index: int, reward: float) -> void: done.append([index, reward]))
	Game.missions[1] = {"type": "win", "goal": 2.0, "now": 0.0, "reward": 7.0}
	Game.missions[0].type = "sell"
	Game.missions[2].type = "earn"
	Game.win_doll(0)
	same(Game.mission_text(Game.missions[1]), "인형 2개 뽑기 (1/2)", "미션 진행 상황")
	same(Game.money, 0.0, "끝나지 않은 미션은 보상이 없다")
	Game.win_doll(0)
	same(Game.money, 7.0, "미션을 채우면 바로 보상을 받는다")
	same(done, [[1, 7.0]], "미션 완료를 한 번 알린다")
	_check_crowd()
	check(Game.missions[1].now == 0.0 and Game.missions.size() == 3, "끝난 자리에 새 미션이 온다")

	# 잠긴 업그레이드는 목록에 나오지 않는다.
	Game.reset()
	var shown := func(cat: String) -> Array: return UpgradeWindow.open_items(cat).map(func(item: Dictionary) -> String: return item.id)
	same(shown.call("push"), [], "밀어내기 업그레이드를 숨긴다")
	check(shown.call("claw").has("claw_clerk") and not shown.call("claw").has("claw_wait"), "점원을 고용하기 전에는 쉬는 시간을 숨긴다")
	Game.levels.shop = 6
	# 추가 설치는 늘 보인다. 혼자서는 점원이 있어야 살 수 있고, 여럿이면 바로 살 수 있다.
	Game.money = 1e12
	for kind in Data.KINDS:
		var add := kind + "_add"
		check(shown.call(kind).has(add), "혼자여도 %s 추가 설치를 보여 준다" % kind)
		same([Game.missing(add), Game.can_buy(add), Game.buy(add)], [Data.upgrade(kind + "_clerk").name + " 필요", false, false], "점원이 없으면 %s 추가 설치를 살 수 없다" % kind)
		Game.players = 2
		same([Game.missing(add), Game.can_buy(add)], ["", true], "여럿이면 점원이 없어도 %s 추가 설치를 살 수 있다" % kind)
		Game.players = 1
		Game.levels[kind + "_clerk"] = 1
		same([Game.missing(add), Game.can_buy(add)], ["", true], "점원이 있으면 혼자서도 %s 추가 설치를 살 수 있다" % kind)
		Game.levels[kind + "_clerk"] = 0
	var window: UpgradeWindow = UpgradeWindow.new()
	window.category = "gun"
	add_child(window)
	window.open()
	var card: Dictionary = window._cards.gun_add
	same([card.change.text.replace("\u2060", ""), card.lock.visible, card.buy.disabled], ["사격 점원 필요", true, true], "살 수 없는 까닭을 카드에 적는다")
	Game.levels.gun_clerk = 1
	window.show_category("gun")
	card = window._cards.gun_add
	same([card.change.text, card.lock.visible, card.buy.disabled], ["", false, false], "점원을 두면 조건을 지운다")
	# 다 산 업그레이드는 바로 뒤로 간다.
	check(card.card.get_index() < window._shown - 1, "사기 전에는 앞에 있다")
	card.buy.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	same([Game.level("gun_add"), card.buy.text, card.card.get_index()], [1, "완료", window._shown - 1], "다 산 업그레이드는 기다리지 않고 맨 뒤로 간다")
	check(window._cards.values().filter(func(parts: Dictionary) -> bool: return parts.card.visible).size() == window._shown and not window._cards.has("claw_h"), "잠긴 업그레이드는 숨긴다")
	Game.levels.gun_add = 0
	await _check_card_texts(window)
	window.free()
	Game.levels.gun_clerk = 0
	Game.money = 0.0
	Game.levels.shop = 0
	Game.levels.claw_clerk = 1
	check(shown.call("claw").has("claw_wait"), "점원을 고용하면 쉬는 시간이 나타난다")
	same(shown.call("move"), ["speed", "bag", "turtle"], "거북이 직원은 처음부터 보인다")
	Game.levels.shop = 1
	same(shown.call("push"), ["push_speed", "push_force", "push_head", "push_slick", "push_lines", "push_stock", "push_clerk", "push_add"], "오락실에서 밀어내기 업그레이드가 나타난다")
	Game.levels.shop = 4
	same(shown.call("yut"), ["yut_speed", "yut_clear", "yut_shield", "yut_clerk", "yut_add"], "놀이공원에서 윷놀이 업그레이드가 나타난다")
	same(shown.call("hoop"), [], "우주 전에는 농구 업그레이드를 숨긴다")

	Game.reset()
	var reached := [0]
	Game.goal_reached.connect(func() -> void: reached[0] += 1)
	Game.total_dolls = Data.GOAL - 1
	Game.win_doll(0)
	Game.win_doll(0)
	same(reached[0], 1, "목표 달성은 한 번만 알린다")


## 어떤 업그레이드의 어느 단계에서도 글이 카드 밖으로 나가지 않는다.
func _check_card_texts(window: UpgradeWindow) -> void:
	var before := Game.levels.duplicate()
	var bad: Array[String] = []
	for item in Data.CATEGORIES:
		for step in 11:
			for info in Data.UPGRADES:
				Game.levels[info.id] = mini(step, info.max)
			Game.levels.shop = clampi(step, 0, 6) if item.id == "shop" else 6
			if step == 0:
				# 살 수 없는 까닭을 적은 모습
				for kind in Data.KINDS:
					Game.levels[kind + "_clerk"] = 0
			window.show_category(item.id)
			await get_tree().process_frame
			for id: String in window._cards:
				var parts: Dictionary = window._cards[id]
				if not parts.card.visible:
					continue
				var inside: Rect2 = (parts.card as Control).get_global_rect()
				if inside.size.y > 230.0:
					bad.append("%s %d단계 카드가 길다(%.0f)" % [id, step, inside.size.y])
				for label: Label in (parts.card as Control).find_children("*", "Label", true, false):
					if label.text.is_empty() or not label.is_visible_in_tree():
						continue
					var room := label.get_global_rect()
					var need := label.get_theme_font("font").get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, room.size.x if label.autowrap_mode != TextServer.AUTOWRAP_OFF else -1.0, label.get_theme_font_size("font_size"))
					if not inside.grow(-8.0).encloses(room) or need.x > room.size.x + 1.0 or label.get_theme_font_size("font_size") < 14:
						bad.append("%s %d단계: %s (%s, %s, %d)" % [id, step, label.text.replace("\n", " / "), room, need, label.get_theme_font_size("font_size")])
				var buy: Button = parts.buy
				if not inside.encloses(buy.get_global_rect()) or buy.size.x > 200.0:
					bad.append("%s %d단계 단추" % [id, step])
	check(bad.is_empty(), "글이 카드 밖으로 나가지 않는다: %s" % ", ".join(bad.slice(0, 8)))
	Game.levels = before
	window.show_category("gun")


## 여럿이 함께할 때는 미션과 피버 타임의 요구치가 만든 때의 인원만큼 커진다.
func _check_crowd() -> void:
	Game.reset()
	var one := Game._make_mission("win", 5, 5)
	Game.players = 3
	var three := Game._make_mission("win", 5, 5)
	same([one.goal, three.goal], [5.0, 15.0], "세 명이면 미션의 목표가 3배")
	check(three.reward > one.reward * 2.5, "보상도 함께 커진다(%s, %s)" % [one.reward, three.reward])
	# 이어서 하는 미션은 한 번에 할 횟수를 그대로 두고, 세 번 해내게 한다.
	Game.missions.assign([Game._make_mission("streak_claw", 2, 8)])
	same(Game.mission_text(Game.missions[0]), "인형 뽑기에서 2번 이어서 뽑기 ×3 (0/6)", "여러 번 하는 미션의 문구")
	for step: Array in [[1, 1.0, 1.0], [1, 2.0, 2.0], [1, 3.0, 3.0], [2, 1.0, 3.0], [2, 0.0, 3.0], [1, 4.0, 4.0], [1, 0.0, 4.0], [2, 1.0, 5.0]]:
		Game.reach_mission("streak_claw", step[1], step[0])
		same(Game.missions[0].now, step[2], "%d번 사람이 %d번 이어서 했을 때" % [step[0], step[1]])
	var before := Game.money
	Game.reach_mission("streak_claw", 2.0, 2)
	check(Game.money > before, "세 번 해내면 보상을 받는다")
	Game.missions.assign([])
	same([Game.fever_crowd, Game.heat_goal()], [1, Data.FEVER_FIRST], "불빛을 채우던 중에 사람이 들어와도 요구치는 그대로다")
	Game.start_fever()
	same([Game.fever_crowd, Game.heat_goal()], [3, (Data.FEVER_FIRST + Data.FEVER_MORE) * 3], "피버 타임이 시작되면 그때의 인원만큼 커진다")
	Game.players = 1
	same(Game.heat_goal(), (Data.FEVER_FIRST + Data.FEVER_MORE) * 3, "사람이 나가도 다음 피버 타임까지는 그대로다")
	Game.reset()


## 게임 코드가 쓰는 파일이 실제로 있고, 내보낸 게임에도 들어가는지 본다. 빠지면 배포용 exe에서만 죽는다.
func _check_exported_files() -> void:
	var preset := ConfigFile.new()
	preset.load("res://export_presets.cfg")
	var excluded: PackedStringArray = str(preset.get_value("preset.0", "exclude_filter")).split(",")
	var model := RegEx.create_from_string("(?:Toys\\.make|Toys\\.mesh|\\bmodel)\\(\"([^\"%]+/[^\"%]+)\"[,)]")
	var shader := RegEx.create_from_string("\\bshader\\(\"(\\w+)\"[,)]")
	var file := RegEx.create_from_string("\"res://([^\"%]+\\.\\w+)\"")
	var found := 0
	for folder in ["", "core", "machines", "machines/trial", "ui", "world"]:
		for script in DirAccess.get_files_at("res://scripts/" + folder):
			if not script.ends_with(".gd"):
				continue
			var code := FileAccess.get_file_as_string("res://scripts".path_join(folder).path_join(script))
			var used: Array = model.search_all(code).map(func(hit: RegExMatch) -> String: return "assets/models/%s.glb" % hit.get_string(1))
			used.append_array(shader.search_all(code).map(func(hit: RegExMatch) -> String: return "shaders/%s.gdshader" % hit.get_string(1)))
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
	Game.learn("atm")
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
	same(Game.money, 60.0, "정수로 바꾸고 추가 설치 비용 20을 돌려준 뒤, 없어진 이전 보너스만큼 나눈다")
	same([Game.level("claw_count"), Game.level("push_lines"), Game.level("gun_lines")], [2, 2, 2], "인형 수는 기계마다 이어진다")
	same([Game.level("claw_wait"), Game.level("push_wait")], [4, 0], "대기시간은 산 자동 기계의 점원에게만 이어진다")
	same([Game.level("price"), Game.level("turtle"), Game.level("claw_add")], [6, 5, 0], "판매 가격, 컨베이어 대신 오는 거북이, 추가 설치")
	check(Data.PRICE_MULT[6] >= 3.0, "판매 가격은 낮아지지 않는다")
	same([Game.tray("claw"), Game.tray(Turtle.TRAY)], [[0, 1, 2, 3], [4]], "추가 기계의 인형은 첫 기계로, 벨트 위의 인형은 수레로 옮긴다")
	same([Game.level("claw_clerk"), Game.level("push_clerk"), Game.levels.has("auto_claw")], [1, 0, false], "자동 기계는 점원이 된다")
	same(Game.machine_states.keys(), [], "배치가 달라진 기계는 새로 채운다")
	# 밀어내기 한 줄이 5개이고 길 안내를 설정에서 끄던 파일
	Game.from_dict({"version": 3, "money": 1140.0, "total_sold": 97, "levels": {"shop": 1, "price": 3}, "settings": {"guide": false, "music": 0.3},
		"machines": {"claw": {"dolls": []}, "push": {"dolls": []}, "auto_push": {"dolls": []}}})
	same([Game.money, Game.level("price"), Game.settings.music], [570.0, 3, 0.3], "3번 형식은 그대로 이어진다")
	check(not Game.settings.has("guide"), "없어진 설정은 버린다")
	check(["atm", "exchange", "pickup", "counter", "claw", "push"].all(Game.knows) and not Game.knows("clip") and not Game.knows("dart"), "해 본 일은 다시 안내하지 않는다")
	# 자동 기계를 따로 놓던 파일
	var old := {"version": 4, "money": 10.0, "total_sold": 5, "levels": {"shop": 2, "auto_claw": 1, "claw_wait": 3, "auto_push": 1}, "learned": ["atm", "robot"],
		"records": {"robot": 7, "order": 2}, "trays": {"claw": [0], "auto_claw": [1, 2], "auto_push": [8]}, "machines": {"push": {"dolls": []}, "auto_push": {"dolls": []}}}
	Game.from_dict(old)
	same([Game.level("claw_clerk"), Game.level("push_clerk"), Game.level("clip_clerk"), Game.level("claw_wait")], [1, 1, 0, 3], "산 자동 기계마다 점원이 온다")
	same([Game.tray("claw"), Game.tray("push"), Game.trays.has("auto_claw")], [[0, 1, 2], [8], false], "자동 기계가 뽑아 둔 인형은 원래 기계로 옮긴다")
	same(Game.learned, ["atm", "cheer"], "로봇을 응원한 일은 점원을 응원한 것으로 친다")
	check(old.levels.has("auto_claw") and old.trays.has("auto_claw"), "읽은 내용은 건드리지 않는다")
	# 가게를 옮길 때마다 인형값이 2배가 되던 파일
	Game.from_dict({"version": 7, "money": 8005.0, "levels": {"shop": 3, "claw_clerk": 1, "claw_add": 1}, "lucky": "push", "lucky_left": 30.0, "trays": {"belt": [7], "claw_2": [1]},
		"missions": [{"type": "earn", "goal": 600000.0, "now": 80.0, "reward": 8000.0}, {"type": "win", "goal": 45.0, "now": 9.0, "reward": 800.0}]})
	same([Game.money, Game.level("turtle"), Game.level("claw_add")], [1000.0, 0, 1], "스타를 3번 이전한 만큼 나누고, 컨베이어가 없었으면 거북이도 없다")
	same([Game.missions[0].goal, Game.missions[0].now, Game.missions[0].reward, Game.missions[1].goal, Game.missions[1].now, Game.missions[1].reward], [75000.0, 10.0, 1000.0, 45.0, 9.0, 100.0], "미션의 스타도 함께 나눈다")
	same([Game.lucky, Game.tray("claw"), Game.tray("claw_2")], ["push", [7], [1]], "행운과 벨트 위의 인형을 이어받는다")
	# 지역이 여섯 곳이고 인형이 48종이던 파일
	Game.from_dict({"version": 8, "levels": {"shop": 2, "turtle": 3, "claw_add": 3}, "bag": [3, 47, 48 + 5], "trays": {"claw": [48, 2]}, "collected": {"rabbit": 4}, "drawer": [{"doll": 50, "wear": 1}],
		"order": {"id": 1, "wants": [[49, 1]], "who": 1}, "hider": {"id": 2, "doll": 48 + 1, "spot": 0.2}, "machines": {"claw": {"dolls": []}}, "guests": {"손님": {"bag": [48]}}})
	var plain := Data.PLAIN_DOLLS.size()
	same([Data.SHOPS[Game.level("shop")], Game.has_machine("clip")], ["수족관", true], "쓰던 기계를 모두 쓸 수 있는 지역으로 옮긴다")
	same([Game.level("turtle"), Game.level("claw_add")], [3, 1], "거북이는 그대로 일하고, 추가 설치는 1대까지다")
	# 거북이 수레를 따로 사던 파일
	Game.from_dict({"version": 9, "money": 100.0, "levels": {"shop": 3, "bag": 5, "turtle": 2, "turtle_load": 2}})
	same([Game.money, Game.levels.has("turtle_load"), Data.cart_size(Game.level("bag"))], [72100.0, false, 500], "없어진 수레 업그레이드의 값은 돌려준다")
	Game.from_dict({"version": 8, "levels": {"shop": 2, "turtle": 3, "claw_add": 3}, "bag": [3, 47, 48 + 5], "trays": {"claw": [48, 2]}, "collected": {"rabbit": 4}, "drawer": [{"doll": 50, "wear": 1}],
		"order": {"id": 1, "wants": [[49, 1]], "who": 1}, "hider": {"id": 2, "doll": 48 + 1, "spot": 0.2}, "machines": {"claw": {"dolls": []}}, "guests": {"손님": {"bag": [48]}}})
	same([Game.bag, Game.tray("claw"), Game.drawer[0].doll, Game.hider.doll, Game.guests["손님"].bag], [[3, 47, plain + 5] as Array[int], [plain, 2], plain + 2, plain + 1, [plain]], "반짝이 인형의 번호가 밀려도 같은 인형이다")
	same(Game.collected[0], 4, "도감은 그대로다")
	# 바꾼 크레딧을 교환기에 쌓아 두던 파일
	Game.from_dict({"version": 5, "coins": 4, "bill": 1000, "exchange_left": 700, "exchange_ready": 3, "total_dolls": 6, "learned": ["atm", "exchange", "pickup"],
		"missions": [{"type": "sell", "goal": 9.0, "now": 5.0, "reward": 20.0}], "guests": {"손님": {"bill": 0, "coins": 1, "exchange_left": 500, "exchange_ready": 2, "learned": ["atm"]}}})
	same([Game.coins, Game.bill], [14, 1000], "교환기에 있던 돈은 손으로 옮긴다")
	check(["catch", "leave", "pickup"].all(Game.knows), "뽑아 본 사람에게는 첫 인형을 봐주거나 나가는 법을 안내하지 않는다")
	same([Game.missions.size(), Game.missions[0].type, Game.missions[0].now], [3, "sell", 5.0], "하던 미션은 이어진다")
	same([Game.guests["손님"].coins, Game.guests["손님"].has("exchange_left")], [8, false], "손님의 크레딧도 옮긴다")
	var kept := JSON.stringify(JSON.parse_string(JSON.stringify(Game.to_dict())))
	Game.from_dict(JSON.parse_string(kept))
	same(JSON.stringify(JSON.parse_string(JSON.stringify(Game.to_dict()))), kept, "한 번만 옮긴다")
	Game.erase_save()
	check(not Game.load_game(), "지운 저장은 불러오지 않는다")
	same(Game.total_dolls, 0, "처음부터 다시")

	# 기계 상태가 나가기, 저장, 이전, 다시 켜기를 거쳐도 이어지는지 본다.
	Game.levels.shop = 4
	await open_game()
	main.start_game()
	await wait(3.0)
	var push: PushMachine = main.machines.push
	var clip: ClipMachine = main.machines.clip
	var gun: GunMachine = main.machines.gun
	var toy: ShelfMachine.Toy = push.standing()[0]
	toy.z -= 0.04
	toy.yaw_goal = 0.4
	var target: ShelfMachine.Toy = gun.standing()[0]
	target.tilt = 0.2
	target.tilt_target = 0.2
	var pin := clip.pins[0]
	pin.open = 0.45
	var pin_doll := pin.doll
	var toy_z := toy.z
	var claw_dolls := _claw_dolls()
	Game.machine_states.bowl = {"dolls": []}
	Game.machine_states.hoop = {"rider": 42, "goals": 2, "crowd": [40, 41, 42, 43, 40, 41, 40, 40, 41], "ammo": 1, "hot": 0, "phase": 0.5}
	Game.coins = 47
	Game.save_game()
	main.free()
	Game.reset()
	await open_game()
	main.start_game()
	await wait(0.1)
	same(main._hands._credit_label.text, "47", "들고 있던 크레딧을 그대로 들고 있다")
	_check_states(toy_z, pin_doll, claw_dolls, "다시 켜기")
	var yut: YutMachine = main.machines.yut
	yut.at = 13
	yut.playing = true
	yut.cleared.assign([4, 9])
	yut.shield = 1
	var prizes := yut.prizes.duplicate()
	var counts := yut.counts.duplicate()
	Game.save_game()
	Game.money = 1e12
	await move_shop()
	await wait(1.0)
	same(Game.level("shop"), 5, "가게 이전")
	_check_states(toy_z, pin_doll, claw_dolls, "가게 이전")
	yut = main.machines.yut
	same([yut.at, yut.playing, yut.cleared, yut.shield], [13, true, [4, 9] as Array[int], 1], "하던 윷놀이가 이어진다")
	same([yut.prizes, yut.counts], [prizes, counts], "윷놀이 상품이 그대로다")
	Game.save_game()
	await move_shop()
	await wait(1.0)
	yut = main.machines.yut
	same([yut.at, Data.DOLLS[yut.prizes[9]].grade, yut.prizes.slice(0, 9), yut.counts.slice(0, 9)], [13, 6, prizes.slice(0, 9), counts.slice(0, 9)], "더 높은 등급이 열리면 마지막 상품만 바뀐다")
	var hoop: HoopMachine = main.machines.hoop
	same([hoop.rider, hoop.goals, hoop.ammo, hoop.busy()], [42, 2, 1, true], "하던 농구가 이어진다")
	same(hoop.crowd, [40, 41, 42, 43, 40, 41, 40, 40, 41] as Array[int], "관중석의 인형이 그대로다")
	check(walkable_counter(), "넓어진 가게에서 거북이가 판매대 옆에 선다")
	same(main.mode, main.Mode.WALK, "이전 뒤에 걸을 수 있다")


## 판매대가 벽 안에 있고, 거북이가 쉬는 곳이 판매대 옆인지 본다.
func walkable_counter() -> bool:
	var counter: Vector3 = main.stations.counter.position
	return Shop.bounds(Game.level("shop")).has_point(Vector2(counter.x, counter.z)) and Shop.bounds(Game.level("shop")).has_point(Vector2(main.TURTLE_AT.x, main.TURTLE_AT.z)) and flat(main.TURTLE_AT - counter).length() < 4.2


func _claw_dolls() -> Array:
	var list: Array = main.machines.claw.bodies.map(func(body: RigidBody3D) -> int: return body.get_meta("doll"))
	list.sort()
	return list


func _check_states(toy_z: float, pin_doll: int, claw_dolls: Array, when: String) -> void:
	var push: PushMachine = main.machines.push
	check(push.standing().any(func(toy: ShelfMachine.Toy) -> bool: return absf(toy.z - toy_z) < 0.002 and absf(toy.yaw_goal - 0.4) < 0.002), "%s: 밀린 위치 유지" % when)
	var gun: GunMachine = main.machines.gun
	check(gun.standing().any(func(toy: ShelfMachine.Toy) -> bool: return absf(toy.tilt_target - 0.2) < 0.002), "%s: 기울기 유지" % when)
	var pin := (main.machines.clip as ClipMachine).pins[0]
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
	check(main._guide.visible and main._next_goal()[0] == "atm", "처음에는 ATM을 가리킨다")
	check(await walk("atm"), "ATM까지 걷기")
	check(await until(func() -> bool: return Game.bill == 1000, 3.0), "가까이 가면 천원 인출")
	check(await walk("exchange"), "교환기까지 걷기")
	check(await until(func() -> bool: return main._exchange >= 0.0, 2.0), "원 안에 들어가면 지폐를 넣는다")
	var frames := Engine.get_physics_frames()
	check(await until(func() -> bool: return Game.bill == 0, 20.0), "크레딧 교환")
	var taken := (Engine.get_physics_frames() - frames) / 60.0
	check(absf(taken - 10.0 / Data.EXCHANGE_RATE[0]) < 1.0, "교환 시간은 크레딧 개수에 비례 (%.1f초)" % taken)
	same(Game.coins, 10, "10크레딧을 받는다")
	check(await until(func() -> bool: return main._hands._credits == 10, 3.0), "크레딧이 손으로 날아온다")
	await wait(0.6)
	check(Game.knows("atm") and Game.knows("exchange") and main._guide.visible and main._next_goal()[0] == "claw", "이제 인형 뽑기를 가리킨다")
	check(await walk("claw"), "인형 뽑기까지 걷기")
	main.turn_view(main.look_yaw + PI, 0.0)
	await click()
	same([main.mode, Game.coins, main.world.get_children().any(func(node: Node) -> bool: return node is ThrownCredit)], [main.Mode.WALK, 10, false], "기계를 등지고 클릭하면 시작하지 않고, 크레딧도 던지지 않는다")
	await click(Vector2(800, 450), MOUSE_BUTTON_RIGHT)
	same([Game.coins, main.world.get_children().any(func(node: Node) -> bool: return node is ThrownCredit)], [9, true], "오른쪽 클릭으로 크레딧을 던진다")
	Game.add_credit(1)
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
	check(speed > 0.1 and claw.vel.x > speed * 0.8, "레버 관성 (%.2f → %.2f)" % [speed, claw.vel.x])
	await wait(1.0)
	check(absf(claw.vel.x) < 0.01, "잠시 뒤 멈춘다")
	var bot := MachineBot.new(claw)
	var plays := 0
	while Game.tray("claw").is_empty() and Game.total_dolls == 0 and plays < 10:
		plays += 1
		await _play(claw, bot)
	same(Game.coins, 10 - plays, "1회에 1크레딧")
	same(main._hands._credit_label.text, str(Game.coins), "손에 든 크레딧도 줄어든다")
	same(Game.total_dolls, claw.wins, "뽑은 인형 수")
	check(Game.total_dolls > 0, "10번 안에 하나는 뽑는다")
	await wait(0.1)
	check(main.hud._hint_card.visible and main.hud._hint.text.contains("Esc") and not Game.knows("leave"), "처음 뽑으면 Esc로 나가는 법을 알려 준다: %s" % main.hud._hint.text)
	check(await until(func() -> bool: return claw.bodies.size() == 10, 5.0), "뽑힌 만큼 다시 채운다")
	await press("back")
	same(main.mode, main.Mode.WALK, "Esc로 나가기")
	await wait(0.3)
	check(Game.knows("leave") and not main.hud._hint.text.contains("Esc"), "한 번 나가 보면 다시 안내하지 않는다")
	same(Game.bag.size(), 1, "기계 앞에서 1개를 든다")
	same([main._hands._doll_label.visible, main._hands._doll_label.text], [true, "1개"], "왼손 위에 인형 수를 보여 준다")
	check(await walk("counter"), "판매대까지 걷기")
	check(await until(func() -> bool: return Game.bag.is_empty() and Game.money > 0.0, 3.0), "판매")
	check(Game.money >= Data.BASE_PRICE, "판매 금액 %s" % Data.short(Game.money))
	check(main.counter_show._bubble.visible and not main.counter_show._said.is_empty(), "점원이 말을 건다: %s" % main.counter_show._said)
	# 첫 판매를 마치면 집게 예상 위치를 사 보게 하고, 그 뒤로는 안내하지 않는다.
	await wait(0.1)
	check(main.hud._hint.text.contains("집게 예상 위치") and not main._guide.visible, "집게 예상 위치를 사 보라고 알려 준다: %s" % main.hud._hint.text)
	await press("menu_upgrade")
	same(main.hud.upgrades.category, "claw", "인형 뽑기 탭이 열린다")
	main.hud.upgrades._cards.claw_aim.buy.pressed.emit()
	same(Game.level("claw_aim"), 1, "첫 판매 금액으로 살 수 있다")
	await press("back")
	check(Game.knows("upgrade"), "업그레이드 안내를 마친다")
	Game.coins = 0
	await wait(0.1)
	same(main._next_goal()[0], "atm", "크레딧이 없으면 ATM에 갈 차례")
	check(not main._guide.visible and not main.hud._hint_card.visible, "해 본 일은 다시 가리키지 않는다")
	Game.coins = 1
	await wait(0.1)
	check(not main._guide.visible, "인형 뽑기도 다시 가리키지 않는다")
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
	Game.levels.shop = 6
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
			var began := Time.get_ticks_msec()
			for i in 3:
				await until(func() -> bool: return gun._reload <= 0.0, 5.0)
				await click()
			var spent := (Time.get_ticks_msec() - began) / 1000.0
			check(gun.shots()[0] == 0 and spent < 2.0, "세 발을 이어서 쏜다(%.1f초)" % spent)
			check(gun.is_loading() and absf(gun.reload_time() - 2.4) < 0.01, "다 쏘면 2.4초 동안 장전한다")
			gun.input_fire = true
			await wait(0.2)
			same([gun.attempts, Game.coins], [1, coins - 1], "장전하는 동안에는 쏘지 못한다")
			check(await until(func() -> bool: return not gun.is_loading() and not gun.busy(), 8.0), "장전을 마친다")
			same(Game.coins, coins - 1, "3발에 1크레딧")
			same(gun.attempts, 1, "3발이 1회")
		elif kind == "push":
			await _play(machine, MachineBot.new(machine))
			await _play(machine, MachineBot.new(machine))
			same(Game.coins, coins - 2, "밀어내기 1회에 1크레딧")
			var push := machine as PushMachine
			check(push.standing().any(func(toy: ShelfMachine.Toy) -> bool: return absf(toy.yaw_goal) > 0.001 or toy.z < push.line_z(0) - 0.01) or push.wins > 0, "인형이 밀렸다")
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
			var hung := func() -> int: return clip.pins.filter(func(p: ClipMachine.Pin) -> bool: return p.doll >= 0 and not p.falling).size()
			await wait(40.0)
			same(hung.call(), 9, "빈 빨래집게는 금방 채워지지 않는다")
			check(await until(func() -> bool: return hung.call() == 10, 22.0), "60초에 하나씩 채운다")
			for p in clip.pins:
				p.open = 1.0
				p.falling = true
				p.fall_speed = 0.0
				p.fall_y = 0.0
			check(await until(func() -> bool: return hung.call() == 10, 4.0), "모두 뽑으면 바로 다 채운다")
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
	var rod: Vector2 = main.current.rod
	steer(Vector2(1, -1))
	await wait(0.4)
	steer(Vector2.ZERO)
	same(main.current.rod, rod, "크레딧이 없으면 봉도 움직이지 않는다")
	main.leave()
	await _check_stock()
	await _check_midgame()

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
	# 옷은 모델에 적힌 자리에 맞춘다. 눈자루가 긴 꽃게나 배에 얼굴이 있는 볼링핀도 있으므로, 눈, 목, 정수리가 모두 몸 안에 있는지 본다.
	for i in Data.PLAIN_DOLLS.size():
		var fit := Toys.fit(i)
		var body := Toys.mesh("dolls/" + Data.shape(i)).get_aabb().grow(0.02)
		check(fit.eyes.size() == 6 and fit.neck.size() == 5 and fit.top.size() == 3 and fit.neck[0] > 0.09 and fit.neck[0] < fit.top[0]
				and body.has_point(Vector3(fit.eyes[3], fit.eyes[1], fit.eyes[2]))
				and body.has_point(Vector3(fit.neck[4], fit.neck[0], fit.neck[3]))
				and body.has_point(Vector3(fit.top[2], fit.top[0], fit.top[1])),
				"%s에 옷을 맞출 자리: %s" % [Data.DOLLS[i].name, fit])

	# 놓치면 우는 표정을 짓고, 다시 조작할 수 있게 되면 돌아온다.
	var claw: ClawMachine = main.machines.claw
	claw.free_play = true
	claw.played = true
	await wait(0.05)
	check(not claw._marker.visible, "사기 전에는 집게가 내려갈 자리를 보여 주지 않는다")
	grant("claw_aim", 1)
	await wait(0.05)
	check(claw._marker.visible, "집게 예상 위치")
	claw.pos = Vector2(0.6, -0.6)
	for body in claw.bodies:
		body.freeze = true
		body.position = Vector3(-0.4, 1.1, 0.0)
	same(claw._face.mesh, Toys.mesh("machines/claw_hub"), "평소 표정")
	claw.input_fire = true
	check(await until(func() -> bool: return claw._face.mesh == Toys.mesh("machines/claw_hub_sad"), 12.0), "빈손이면 우는 표정")
	var since := Engine.get_physics_frames()
	check(await until(func() -> bool: return claw._face.mesh == Toys.mesh("machines/claw_hub"), 5.0), "표정이 돌아온다")
	check(absf((Engine.get_physics_frames() - since) / 60.0 - 1.0) < 0.1, "1초만 운다")
	await until(func() -> bool: return not claw.busy(), 15.0)
	# 포기하지 않는 집게: 빈손이어도 출구로 가지 않고 그 자리에 머문다.
	grant("claw_keep", 1)
	claw.pos = Vector2(0.6, -0.6)
	claw.input_fire = true
	await wait(0.1)
	check(claw.busy(), "뽑기 시작")
	await until(func() -> bool: return not claw.busy(), 15.0)
	await until(func() -> bool: return claw.height == ClawMachine.TOP, 5.0)
	check(claw.pos.distance_to(Vector2(0.6, -0.6)) < 0.01, "빈손이면 그 자리에 머문다 %s" % claw.pos)
	grant("claw_keep", 0)
	# 옮기다 놓친 자리가 출구 위면 출구로 나오고, 아니면 안에 남는다.
	for spot: Array in [[Vector2(0.3, 0.0), 0], [ClawMachine.EXIT + Vector2(0.12, -0.1), 1]]:
		var wins := claw.wins
		_lift(claw, spot[0], [0.5])
		claw._travel = 0.5
		await until(func() -> bool: return not claw.busy(), 10.0)
		same(claw.wins - wins, spot[1], "%s에서 놓친 인형" % spot[0])
	# 여러 개를 들었을 때 일부만 떨어뜨리면 울지 않고, 모두 떨어뜨리면 운다.
	for slips: Array in [[0.2, INF], [0.2, 0.35]]:
		var before_wins := claw.wins
		var cried := [false]
		await until(func() -> bool: return claw.bodies.size() >= 2 and claw._upset == 0.0, 5.0)
		_lift(claw, Vector2(0.6, -0.6), slips)
		await until(func() -> bool:
			cried[0] = cried[0] or claw._upset > 0.0
			return not claw.busy(), 10.0)
		same([claw.wins - before_wins, cried[0]], [int(slips[1] == INF), slips[1] < INF], "둘 중 %s 떨어뜨렸을 때" % ["하나만" if slips[1] == INF else "모두"])
	# 들린 인형은 끝까지 들고 갈 때도 조금씩 미끄러지고, 집게가 흔들리면 함께 흔들린다.
	await until(func() -> bool: return claw.bodies.size() >= 1 and claw._upset == 0.0, 5.0)
	for kept: float in [INF, 0.9]:
		var sags := []
		for i in 200:
			var total := 0.0
			for slide: Array in ClawMachine._plan_slides(kept):
				total += slide[1]
			sags.append(total)
		check(sags.min() > 0.4 and sags.max() < 0.9, "미끄러지는 정도는 결과와 상관없다")
	_lift(claw, Vector2(0.8, -0.8), [INF])
	var item: Dictionary = claw._held[0]
	var sways := [0.0, 0.0]
	await until(func() -> bool:
		if not claw._held.is_empty():
			sways[0] = maxf(sways[0], (item.sway as Vector2).length())
			sways[1] = maxf(sways[1], item.sag)
		return not claw.busy(), 10.0)
	check(sways[0] > 0.05, "인형도 흔들린다 (%.2f)" % sways[0])
	check(sways[1] > 0.02, "성공해도 조금씩 미끄러진다 (%.3f)" % sways[1])
	# 흔들림 감소를 사면 같은 움직임에도 덜 흔들린다.
	var swings := []
	for level: int in [0, 5]:
		grant("claw_steady", level)
		claw._swing = Vector2.ZERO
		claw._swing_vel = Vector2.ZERO
		var most := 0.0
		for i in 90:
			claw._update_look(1.0 / 60.0, Vector2(2.0, 0) if i < 15 else Vector2.ZERO)
			most = maxf(most, claw._swing.length())
		swings.append(most)
	grant("claw_steady", 0)
	check(swings[1] < swings[0] * 0.6, "흔들림 감소 (%.2f → %.2f)" % swings)
	# 처음 집은 인형은 꼭 뽑힌다. 집지 못하면 기회가 남고, 한 번 뽑으면 끝난다.
	Game.learned.erase("catch")
	claw.pos = Vector2(0.6, -0.6)
	claw.vel = Vector2.ZERO
	claw.height = ClawMachine.TOP
	claw._swing = Vector2.ZERO
	claw._swing_vel = Vector2.ZERO
	claw._grab()
	check(claw._held.is_empty() and not Game.knows("catch"), "아무것도 집지 못하면 기회가 남는다")
	for i in 60:
		_reach_for(claw)
		check(claw._held.size() == 1 and claw._held[0].slip == INF and claw._held[0].sure, "처음 집은 인형은 놓치지 않는다")
	claw.state = ClawMachine.State.CARRY
	claw._travel = 0.0
	claw._path = 3.0
	var firsts := claw.wins
	await until(func() -> bool: return not claw.busy(), 10.0)
	same([claw.wins - firsts, Game.knows("catch")], [1, true], "첫 인형을 뽑으면 기회를 쓴다")
	await until(func() -> bool: return claw.bodies.size() >= 1, 5.0)
	var lost := 0
	for i in 60:
		_reach_for(claw)
		lost += int(claw._held[0].slip < INF)
	check(lost > 5, "그다음부터는 놓칠 수 있다 (60번 중 %d번)" % lost)
	claw._held.clear()
	claw.state = ClawMachine.State.MOVE
	for body in claw.bodies:
		body.freeze = false
		body.collision_layer = 2
		body.collision_mask = 2
	claw.free_play = false
	claw.played = false

	# 줄 수를 늘리면 바로 채운다.
	for kind: String in ["push", "gun"]:
		var shelf: ShelfMachine = main.machines[kind]
		for level in 3:
			Game.levels[kind + "_lines"] = level
			Game.money = 1e12
			check(Game.buy(kind + "_lines"), "%s 인형 줄 수 %d" % [kind, level + 2])
			var full := (8 if kind == "push" else 10) * (level + 2)
			await until(func() -> bool: return shelf.standing().size() == full, 12.0)
			same(shelf.standing().size(), full, "%s %d줄" % [kind, level + 2])
	same(main.machines.clip.pins.size(), 10, "빨래집게는 늘 10개")
	same(claw.target_count(), 10, "인형 수는 기계마다 따로 늘어난다")

	# 사지 않은 기계의 자리에는 아무것도 없다.
	for kind in Data.KINDS:
		check(main.world.has_node("slot_" + kind) and not main.world.has_node("slot_" + kind + "_2"), "%s 자리" % kind)
	same(main.machines.size(), 8, "기계 8대만 보인다")

	# 기계마다 1대씩 더 놓을 수 있다. 혼자서는 점원이 있어야 한다.
	Game.money = 80.0
	check(not Game.buy("claw_add"), "점원이 없으면 혼자서는 추가 설치할 수 없다")
	Game.players = 2
	for kind in Data.KINDS:
		var key := kind + "_2"
		check(not main.machines.has(key) and Game.buy(kind + "_add"), "%s 추가 설치" % kind)
		check(main.machines.has(key), "%s을(를) 바로 놓는다" % key)
		check(not Game.can_buy(kind + "_add") and Game.machine_keys(kind).size() == 2, "%s은(는) 모두 2대까지다" % kind)
		check(main.machines[kind].hue != main.machines[key].hue, "%s 두 대는 색이 다르다" % kind)
	_check_rooms()
	same(Game.money, 0.0, "1대에 10스타")
	Game.coins = 3
	for kind: String in ["claw_2", "push_2"]:
		await stand_at(kind)
		await click()
		same(main.current, main.machines[kind], "추가한 기계로 뽑기")
		if main.current:
			await _play(main.current, MachineBot.new(main.current))
		await press("back")
	same(Game.coins, 1, "추가한 기계도 1크레딧")
	Game.players = 1
	main.build_world()
	await wait(0.3)
	same(main.machines.size(), 16, "다시 혼자가 되어도 설치한 기계는 그대로 있다")

	# 새로하기
	Game.set_cell(0, "doll", 1)
	main._restart()
	await wait(3.0)
	same(Game.level("shop"), 0, "다시 시작하면 골목")
	same(Game.coins, 0, "다시 시작하면 크레딧 없음")
	same(main.machines.keys(), ["claw"], "다시 시작하면 인형 뽑기 1대만 있다")
	same(main.machines.claw.bodies.size(), 10, "새 인형 10개")
	same(main.mode, main.Mode.WALK, "다시 시작한 뒤 걸을 수 있다")


## 기계를 모두 놓아도 서로 겹치지 않고, 다른 설비와 소품을 가리지 않으며, 거북이가 지나갈 수 있다.
func _check_rooms() -> void:
	for level in range(1, Data.SHOPS.size()):
		var areas := {}
		for kind in Data.KINDS:
			if Data.MACHINES[kind].shop > level:
				continue
			for number in 2:
				var key := kind if number == 0 else "%s_%d" % [kind, number + 1]
				var at: Transform3D = main.slot(key, level)
				areas[key] = Rect2(at.origin.x - 1.12, at.origin.z - 0.95, 2.24, 1.9)
				# 두 줄 모두 틈 없이 붙어 있고, 가운데를 기준으로 좌우가 같다.
				check(Data.KINDS.any(func(other: String) -> bool: return Data.MACHINES[other].shop <= level and absf(main.slot(other if number == 0 else other + "_2", level).origin.x + at.origin.x) < 0.001), "%s에서 %s의 줄은 좌우가 같다" % [Data.SHOPS[level], key])
				check(Shop.bounds(level).grow(1.4).encloses(areas[key]), "%s에서 %s이(가) 벽 안에 있다" % [Data.SHOPS[level], key])
		for key: String in areas:
			for other: String in areas:
				check(key >= other or not (areas[key] as Rect2).intersects(areas[other]), "%s에서 %s와(과) %s이(가) 겹치지 않는다" % [Data.SHOPS[level], key, other])


## 모두 뽑으면 기다리지 않고 다 채우고, 재입고 시간 감소를 사면 빨리 들어온다.
func _check_stock() -> void:
	var push: PushMachine = main.machines.push
	await until(push.settled, 5.0)
	push.refill(true)
	var full := push.standing().size()
	push._remove_item(push.standing()[0].slot)
	await wait(50.0)
	same(push.standing().size(), full - 1, "뽑은 자리는 60초 동안 비어 있다")
	check(await until(func() -> bool: return push.standing().size() == full, 12.0), "60초가 지나면 하나가 들어온다")
	grant("push_stock", 5)
	push._remove_item(push.standing()[0].slot)
	check(await until(func() -> bool: return push.standing().size() == full, 12.0), "재입고 시간 감소를 사면 빨리 들어온다")
	grant("push_stock", 0)
	for toy in push.standing():
		push._remove_item(toy.slot)
	check(await until(func() -> bool: return push.standing().size() == full, 3.0), "모두 뽑으면 바로 다 채운다")


## 한 판을 하는 동안 산 업그레이드는 그 판이 끝난 뒤에 적용된다.
func _check_midgame() -> void:
	var claw: ClawMachine = main.machines.claw
	claw.free_play = true
	claw.played = true
	await until(claw.settled, 5.0)
	var speed := claw.max_speed()
	claw.input_fire = true
	await wait(0.2)
	check(claw.busy(), "한 판을 시작한다")
	grant("claw_h", 5)
	await wait(0.1)
	same(claw.max_speed(), speed, "판을 하는 동안에는 그대로다")
	await until(func() -> bool: return not claw.busy() and claw.settled(), 20.0)
	await wait(0.1)
	check(claw.max_speed() > speed * 2.0, "판이 끝나면 빨라진다")
	grant("claw_h", 0)
	# 기뻐하던 표정이 돌아올 때까지 기다린다.
	await wait(ClawMachine.GLAD_TIME)
	claw.free_play = false
	claw.played = false


# ------------------------------------------------------------------ 윷놀이, 농구, 다트, 볼링
func _test_games() -> void:
	Game.levels.shop = 6
	Game.coins = 100
	await open_game()
	main.start_game()
	await wait(1.5)
	await _check_yut()
	await _check_hoop()
	await _check_dart()
	await _check_bowl()


func _check_dart() -> void:
	var dart: DartMachine = main.machines.dart
	Game.coins = 10
	await stand_at("dart")
	await click()
	same(main.current, dart, "다트 확대")
	await until(func() -> bool: return dart.solid().size() == 10, 6.0)
	# 두 번 눌러 세로줄과 가로줄을 멈추면 그 자리로 날아간다.
	var throw_at := func(at: Vector2) -> void:
		await until(func() -> bool: return dart.state == DartMachine.State.SIDE and dart._reload <= 0.0, 4.0)
		dart.line.x = at.x - dart._way.x * dart.line_speed() / 60.0
		dart.input_fire = true
		await get_tree().physics_frame
		await until(func() -> bool: return dart.state == DartMachine.State.HEIGHT, 1.0)
		dart.line = Vector2(at.x, at.y - dart._way.y * dart.line_speed() / 60.0)
		dart.input_fire = true
		await until(func() -> bool: return dart.state == DartMachine.State.SIDE, 2.0)
	var prize := dart.prizes[0]
	dart._hang(prize, 48)
	prize.pop = 1.0
	same(prize.left, 3, "흔한 인형은 풍선 두 개에 매달린다")
	await throw_at.call(dart.balloon_at(prize, 0))
	same([prize.left, dart.ammo, Game.coins], [2, 2, 9], "겨눈 풍선이 터진다")
	await throw_at.call(Vector2(0.95, 1.05))
	same([prize.left, dart.ammo], [2, 1], "빗나가면 터지지 않는다")
	var wins := dart.wins
	await throw_at.call(dart.balloon_at(prize, 1))
	check(await until(func() -> bool: return dart.wins == wins + 1 and not dart.busy(), 4.0), "풍선이 모두 터지면 인형이 떨어진다")
	same(Game.tray("dart"), [48] if Game.bag.has(48) == false else [], "떨어진 인형이 나온다")
	check(await until(func() -> bool: return prize.doll >= 0, 2.0), "빈자리를 다시 채운다")
	check(not dart.solid().has(prize), "새로 매달리는 인형은 아직 맞지 않는다")
	await press("back")
	Game.trays.erase("dart")
	Game.bag.clear()


func _check_bowl() -> void:
	var bowl: BowlMachine = main.machines.bowl
	Game.coins = 10
	await stand_at("bowl")
	await click()
	same([main.current, bowl.standing().size()], [bowl, 10], "볼링핀처럼 선 인형 10개")
	main._mouse_aim = false
	await wait(0.5)
	steer(Vector2(1, 0))
	await wait(0.3)
	steer(Vector2.ZERO)
	check(bowl.ball.x > 0.05, "D로 오른쪽에 자리를 잡는다(%.2f)" % bowl.ball.x)
	# 화살표가 똑바로 앞을 볼 때 가운데에서 굴린다.
	var before := bowl.standing().map(func(toy: ShelfMachine.Toy) -> float: return toy.tilt_target)
	bowl.ball.x = 0.0
	bowl._speed = 0.0
	bowl._phase = 0.0
	bowl.input_fire = true
	await wait(0.05)
	same([bowl.state, Game.coins, bowl.ammo], [BowlMachine.State.ROLL, 9, 0], "1크레딧에 공 하나를 굴린다")
	check(absf(bowl.roll.angle_to(Vector2(0, -1))) < 0.12, "화살표가 가리키는 쪽으로 구른다")
	check(await until(func() -> bool: return not bowl.busy(), 6.0), "공이 돌아온다")
	check(bowl.wins > 0 or bowl.standing().map(func(toy: ShelfMachine.Toy) -> float: return toy.tilt_target) != before, "맞은 인형이 기울거나 쓰러진다")
	await press("back")
	Game.trays.erase("bowl")
	Game.bag.clear()


func _check_yut() -> void:
	# 규칙: 55칸, 5칸마다 꽝, 윷가락 4개의 확률, 상품 번호
	same(range(1, 56).filter(YutMachine.is_bang), [5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55], "5칸의 마지막은 꽝")
	same([0, 4, 6, 9, 11, 14, 46, 49, 51, 54].map(YutMachine.number_at), [0, 0, 1, 1, 2, 2, 9, 9, 10, 10], "칸마다 상품 번호")
	var chances := {}
	for faces in 16:
		chances[YutMachine.steps_of(faces)] = chances.get(YutMachine.steps_of(faces), 0) + 1
	same(chances, {5: 1, 1: 4, 2: 6, 3: 4, 4: 1}, "도 4, 개 6, 걸 4, 윷 1, 모 1 (16가지 가운데)")
	var reach := {0: 1.0}
	for square in range(0, 51):
		if not reach.has(square) or YutMachine.is_bang(square):
			continue
		for faces in 16:
			var next := square + YutMachine.steps_of(faces)
			reach[next] = reach.get(next, 0.0) + reach[square] / 16.0
	var shown: Array[float] = []
	for number in range(1, 11):
		# 이 번호의 칸에 한 번이라도 설 확률
		var arrive := 0.0
		for square in range(number * 5 - 4, number * 5):
			for faces in 16:
				var next := square + YutMachine.steps_of(faces)
				if next > number * 5 and reach.has(square):
					arrive += reach[square] / 16.0
		shown.append(arrive)
	check(absf(shown[0] - 0.542) < 0.01 and shown[9] < 0.01 and range(9).all(func(i: int) -> bool: return shown[i + 1] < shown[i] * 0.65), "뒷 번호일수록 닿기 어렵다 %s" % [shown.map(func(value: float) -> String: return "%.1f%%" % (value * 100.0))])

	var yut: YutMachine = main.machines.yut
	same(Data.DOLLS[yut.prizes[-1]].grade, 6, "마지막 번호의 상품은 가장 높은 등급")
	for luck in 6:
		Game.levels.luck = luck
		for i in 40:
			yut.prizes.fill(-1)
			yut.refill(true)
			var goods := range(1, 11).map(func(number: int) -> Array: return [Data.DOLLS[yut.prizes[number - 1]].grade, yut.counts[number - 1]])
			var worths := range(1, 11).map(yut.prize_worth)
			if not range(10).all(func(n: int) -> bool: return goods.count(goods[n]) == 1) or not range(9).all(func(n: int) -> bool: return worths[n + 1] >= worths[n]) or goods[9][0] != 6:
				check(false, "번호마다 상품이 다르고 뒤로 갈수록 비싸다 %s" % [goods])
	check(yut.counts.any(func(count: int) -> bool: return count > 1), "한 번에 여러 개를 주는 상품도 있다 %s" % [yut.counts])
	Game.levels.luck = 0
	yut.prizes.fill(-1)
	yut.refill(true)
	check(range(9).all(func(i: int) -> bool: return YutMachine.SIZES[i + 1] > YutMachine.SIZES[i]), "뒷 번호일수록 인형이 크다")
	await stand_at("yut")
	await click()
	same(main.current, yut, "윷놀이 확대")
	await wait(0.6)
	var coins := Game.coins
	await press("down")
	check(yut.state == YutMachine.State.READY and not yut.playing, "시작하기 전에는 멈출 것이 없다")
	await click()
	same([yut.state, Game.coins], [YutMachine.State.THROW, coins - 1], "클릭하면 1크레딧을 내고 윷을 던진다")
	var steps := YutMachine.steps_of(yut._faces)
	yut.cleared = [1]
	await until(func() -> bool: return yut.state == YutMachine.State.READY, 6.0)
	same([yut.at, yut.playing], [steps, true], "나온 만큼 나아간다")
	await press("down")
	same([yut.state, yut.at], [YutMachine.State.READY, steps], "1번 앞에서는 멈출 수 없다")
	await press("action")
	same([yut.state, Game.coins], [YutMachine.State.THROW, coins - 1], "이어서 던질 때는 돈을 내지 않는다")
	await until(func() -> bool: return yut.state == YutMachine.State.READY, 6.0)

	# STOP 단추를 눌러 상품을 받는다.
	yut.at = 7
	await wait(0.05)
	var doll := yut.prizes[0]
	var wins := yut.wins + yut.counts[0]
	var spot: Vector2 = main.camera.unproject_position(yut.to_global(YutMachine.BUTTON + Vector3(0, 0.05, 0)))
	var low := spot.y / main.get_viewport().get_visible_rect().size.y
	check(low < 0.85, "STOP 단추가 조작 안내에 가려지지 않는다(%.2f)" % low)
	await click(get_window().get_final_transform() * spot)
	same(yut.state, YutMachine.State.PRIZE, "STOP 단추를 누르면 멈춘다")
	await until(func() -> bool: return not yut.playing, 4.0)
	await wait(0.2)
	same([yut.wins, yut.at, Game.bag], [wins, 0, [doll] as Array[int]], "번호에 맞는 인형을 받고 처음으로 돌아간다")
	check(await until(func() -> bool: return yut.prizes.min() >= 0, 3.0), "빈 상품을 다시 채운다")
	Game.trays.erase("yut")

	# 꽝: 실패하고 처음부터
	var play := func(at: int, left: int) -> void:
		yut.playing = true
		yut.at = at
		yut._left = left
		yut._enter(YutMachine.State.MOVE)
	yut.cleared = []
	yut.shield = 0
	play.call(9, 1)
	await wait(0.4)
	same([yut.state, yut._horse.mesh], [YutMachine.State.LOST, Toys.mesh("machines/yut_horse_sad")], "꽝 칸에 서면 말이 운다")
	await until(func() -> bool: return not yut.playing, 4.0)
	same([yut.at, yut.wins], [0, wins], "꽝이면 인형 없이 끝난다")
	# 꽝을 지나쳐 가는 것은 괜찮다.
	yut.cleared = []
	play.call(9, 2)
	await until(func() -> bool: return yut.state == YutMachine.State.READY, 3.0)
	same([yut.at, yut.playing], [11, true], "꽝을 넘어가면 안전하다")
	# 방패는 한 번만 막아 준다.
	yut.shield = 1
	play.call(14, 1)
	await until(func() -> bool: return yut.state == YutMachine.State.READY, 3.0)
	same([yut.at, yut.shield, yut.playing], [16, 0, true], "방패가 깨지고 다음 칸으로 튕긴다")
	# 지워진 꽝에서는 멈출 수도 있다.
	yut.cleared = [4]
	play.call(19, 1)
	await until(func() -> bool: return yut.state == YutMachine.State.READY, 3.0)
	same([yut.at, yut.can_stop()], [20, true], "지워진 꽝은 안전하다")
	# 마지막 번호에 닿으면 바로 받는다. 마지막 꽝에서 방패를 쓰면 바로 앞 칸으로 돌아온다.
	for start: Array in [[50, 0, 2], [54, 1, 1]]:
		wins = yut.wins
		doll = yut.prizes[9]
		var copies := yut.counts[9]
		yut.cleared = [10]
		yut.shield = start[1]
		play.call(start[0], start[2])
		await until(func() -> bool: return not yut.playing, 6.0)
		same([yut.wins, Game.tray("yut").back()], [wins + copies, doll], "%d칸에서 10번 상품" % start[0])
		await until(func() -> bool: return yut.prizes.min() >= 0, 3.0)
	# 단추를 누르고 있으면 이어서 던진다.
	yut.cleared.assign(range(1, 11))
	var throws := yut._throws
	Input.action_press("action")
	yut.input_fire = true
	await wait(5.5)
	Input.action_release("action")
	check(yut._throws - throws >= 2, "누르고 있으면 계속 던진다(%d번)" % (yut._throws - throws))
	await until(func() -> bool: return yut.state == YutMachine.State.READY, 4.0)
	# 나갔다 와도 그대로다.
	yut.at = 12
	yut.playing = true
	coins = Game.coins
	await press("back")
	await stand_at("yut")
	await click()
	await click()
	same([yut.at, Game.coins, yut.state], [12, coins, YutMachine.State.THROW], "나갔다 와도 하던 판을 이어서 한다")
	await until(func() -> bool: return yut.state == YutMachine.State.READY, 5.0)
	# 업그레이드
	yut._reset_game()
	Game.money = 1e12
	Game.buy("yut_clear")
	Game.buy("yut_shield")
	same([yut.cleared.size(), yut.shield], [1, 1], "꽝 지우기와 방패는 사자마자 다음 판에 쓰인다")
	await press("back")
	Game.trays.erase("yut")


func _check_hoop() -> void:
	var hoop: HoopMachine = main.machines.hoop
	Game.coins = 10
	await stand_at("hoop")
	await click()
	same(main.current, hoop, "농구 확대")
	await wait(0.6)
	main._mouse_aim = false
	hoop.aim = 0.0
	var aim := hoop.aim
	steer(Vector2(1, 0))
	await wait(0.3)
	steer(Vector2.ZERO)
	check(hoop.aim > aim + 0.1, "D로 오른쪽을 겨눈다")
	# 누르고 있으면 힘이 모이고, 창이 열리면 던지지 않고 거둔다.
	var hold := func(down: bool) -> void:
		var event := InputEventAction.new()
		event.action = "action"
		event.pressed = down
		Input.parse_input_event(event)
	hold.call(true)
	await wait(0.3)
	check(hoop.charge > 0.2 and hoop.ammo == 3 and Game.coins == 9, "누르고 있으면 힘이 모인다(%.2f)" % hoop.charge)
	main.hud.open_album()
	await wait(0.1)
	same([hoop.charge, hoop.ammo], [-1.0, 3], "창이 열리면 공을 던지지 않는다")
	main.hud.close_windows()
	hold.call(false)
	await wait(0.1)
	# 골대가 올 자리에 알맞은 힘으로 던지면 들어간다. 빗나가게 던질 때는 조준 한계에 걸리지 않게 가운데 쪽으로 벗어난다.
	var throw_at := func(offset: float, power: float) -> void:
		await until(hoop.can_throw, 4.0)
		hold.call(true)
		await until(func() -> bool:
			# 공은 늘 가운데에서 날아가므로, 골대가 올 자리로 방향만 돌린다.
			var there := hoop.hoop_x(HoopMachine.flight_time())
			hoop.aim = there + (offset if there < 0.0 else -offset)
			return hoop.charge >= power, 2.0)
		hold.call(false)
		await wait(0.05)
		await until(func() -> bool: return not hoop._in_air(), 4.0)
	hoop.goals = 0
	hoop.rider = 40
	hoop.aim = 0.5
	await wait(0.05)
	check(absf(hoop._ready_ball.position.x) < 0.001 and hoop.heading() < -0.2, "겨눈 쪽이 달라도 공은 가운데에 있다")
	var wins := hoop.wins
	await throw_at.call(0.0, HoopMachine.sweet())
	same([hoop.goals, hoop.ammo, Game.coins], [1, 2, 9], "골이 들어간다")
	await throw_at.call(0.0, 0.1)
	same([hoop.goals, hoop.ammo], [1, 1], "힘이 모자라면 들어가지 않는다")
	await throw_at.call(0.45, HoopMachine.sweet())
	same([hoop.goals, hoop.ammo], [1, 0], "빗나가면 들어가지 않는다")
	check(await until(func() -> bool: return not hoop.busy(), 3.0), "공 3개를 던지면 한 판이 끝난다")
	same([hoop.goals, hoop.rider], [1, 40], "넣은 골은 다음 판에도 남는다")
	await throw_at.call(0.0, HoopMachine.sweet())
	await throw_at.call(0.0, HoopMachine.sweet())
	same(Game.coins, 8, "다음 판에 1크레딧")
	check(await until(func() -> bool: return hoop.wins == wins + 1, 4.0), "골을 다 넣으면 인형이 떨어진다")
	same(Game.tray("hoop"), [40], "골대에 앉아 있던 인형이 나온다")
	check(await until(func() -> bool: return hoop.rider >= 0 and hoop.crowd.min() >= 0, 4.0), "다음 인형이 올라타고 관중석을 다시 채운다")
	same(hoop.goals, 0, "새 인형은 처음부터")
	# 높은 등급일수록 골을 더 넣어야 하고 골대가 빠르다.
	var rates: Array[float] = []
	var needs: Array[int] = []
	for doll: int in [40, 42, 43, 44, 45, 46, 47]:
		hoop.rider = doll
		rates.append(hoop.hoop_rate())
		needs.append(hoop.goals_needed())
	check(range(6).all(func(i: int) -> bool: return rates[i + 1] > rates[i] and needs[i + 1] >= needs[i]), "귀한 인형일수록 어렵다 %s" % [needs])
	# 불꽃 슛: 이어서 넣으면 1골, 2골, 3골로 친다.
	await until(func() -> bool: return not hoop.busy() and hoop.settled(), 8.0)
	hoop.ammo = 0
	hoop._in_attempt = false
	grant("hoop_fire", 2)
	grant("hoop_count", 5)
	hoop.rider = 47
	hoop.goals = -20
	hoop.hot = 0
	hoop.ammo = 5
	hoop._in_attempt = true
	var counted: Array[int] = []
	for i in 3:
		await throw_at.call(0.0, HoopMachine.sweet())
		counted.append(hoop.goals)
	same(counted, [-19, -17, -14] as Array[int], "이어서 넣을수록 골을 많이 친다")
	await throw_at.call(0.45, HoopMachine.sweet())
	same([hoop.goals, hoop.hot], [-14, 0], "놓치면 불꽃이 꺼진다")
	# 던지고 바로 자리를 떠도 날아가던 공은 끝까지 간다.
	hoop.goals = hoop.goals_needed() - 1
	wins = hoop.wins
	await until(hoop.can_throw, 4.0)
	hold.call(true)
	await until(func() -> bool:
		hoop.aim = hoop.hoop_x(HoopMachine.flight_time())
		return hoop.charge >= HoopMachine.sweet(), 2.0)
	hold.call(false)
	await wait(0.05)
	await press("back")
	check(main.current == null and not hoop.settled(), "공이 나는 동안 나가기")
	check(await until(func() -> bool: return hoop.wins == wins + 1, 5.0), "나간 뒤에도 골로 친다")
	check(await until(hoop.settled, 1.0), "움직임이 끝난다")


## 인형의 한쪽을 밀면 그쪽으로 돌면서 좌우로 흔들리고, 뒤로는 조금만 간다.
func _check_turning(push: PushMachine) -> void:
	for side: float in [-1.0, 1.0]:
		var toy: ShelfMachine.Toy = null
		for other in push.standing(0):
			if push.is_front(other) and absf(other.yaw_goal) < 0.001 and other.vel == Vector2.ZERO and (toy == null or other.mass() < toy.mass()):
				toy = other
		check(toy != null, "밀지 않은 인형이 남아 있다")
		if toy == null:
			return
		var edge := func(way: float) -> float: return toy.z + (Basis(Vector3.UP, toy.yaw_goal) * Vector3(way * push.radius, 0, 0)).z
		push.rod = Vector2(toy.x + side * 0.08, push.toy_center(toy).y)
		var hit: float = edge.call(side)
		var far: float = edge.call(-side)
		var from := toy.z
		push.input_fire = true
		await wait(0.1)
		# 돌던 방향이 바뀐 횟수
		var turns := [0, 0.0]
		await until(func() -> bool:
			if toy.spin * turns[1] < 0.0:
				turns[0] += 1
			turns[1] = toy.spin
			return not push.busy(), 15.0)
		await until(func() -> bool:
			if toy.spin * turns[1] < 0.0:
				turns[0] += 1
			turns[1] = toy.spin
			return turns[0] >= 3, 6.0)
		check(turns[0] >= 3, "좌우로 흔들린다 (%d번)" % turns[0])
		check(toy.yaw_goal * side > 1.0, "%s쪽을 밀면 많이 돈다 (%.2f)" % ["오른" if side > 0.0 else "왼", toy.yaw_goal])
		check(edge.call(side) < hit - 0.02 and edge.call(-side) > far + 0.005, "민 쪽은 뒤로, 반대쪽은 앞으로 (%.3f, %.3f)" % [edge.call(side) - hit, edge.call(-side) - far])
		check(from - toy.z < push.push_distance() / push.weight(toy) * 0.4, "가운데를 밀 때보다 조금만 밀린다")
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
	for child: Button in main.hud._title.find_children("*", "Button", true, false):
		if child.text == text:
			return child
	return null


## 집게가 at에서 인형을 들고 출구로 가게 한다. slips는 인형마다 떨어뜨리는 때다.
func _lift(claw: ClawMachine, at: Vector2, slips: Array) -> void:
	claw.pos = at
	claw.vel = Vector2.ZERO
	claw._swing = Vector2.ZERO
	claw._swing_vel = Vector2.ZERO
	claw.height = ClawMachine.TOP
	claw._held.clear()
	for i in slips.size():
		var body: RigidBody3D = claw.bodies[i]
		body.position = Vector3(at.x, 1.8, at.y)
		claw._hold(body, ClawMachine._nest(i, slips.size()), slips[i])
		claw._held[-1].blend = 1.0
	claw._travel = 0.0
	claw._path = at.distance_to(ClawMachine.EXIT) / claw.max_speed() + 0.2
	claw.state = ClawMachine.State.CARRY


## 집게 바로 아래에 인형을 하나 두고 집는다.
func _reach_for(claw: ClawMachine) -> void:
	claw._held.clear()
	claw.claw_at = claw.pos
	claw.bodies[0].position = Vector3(claw.pos.x, claw.height - claw._drop() - claw._reach(ClawMachine.BODY), claw.pos.y)
	claw._grab()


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
	# 교환기: 다 바뀔 때까지 기다리면 접시에 쌓인 동전이 손으로 날아온다.
	await stand_at("exchange")
	var show: ExchangeShow = main.exchange_show
	same([Game.bill, Game.coins, show._bills.size(), _held_bills()], [1000, 0, 1, 0], "원 안에 들어가면 지폐를 넣는다")
	check(await until(func() -> bool: return show._coins.size() == 3, 5.0), "교환하는 동안 동전이 쌓인다")
	check(main.stations.exchange.note.contains("교환 중") and main.stations.exchange.progress > 0.2, "얼마나 바뀌었는지 보여 준다: %s" % main.stations.exchange.note)
	await stand_at("claw")
	await wait(0.8)
	same([Game.bill, Game.coins, show._coins.size(), show._bills.size(), _held_bills()], [1000, 0, 0, 0, 1], "다 바뀌기 전에 떠나면 지폐를 돌려받는다")
	await stand_at("exchange")
	check(await until(func() -> bool: return show._coins.size() == 9, 12.0), "처음부터 다시 바꾼다")
	for coin in show._coins.slice(0, 6):
		check(coin.position.y > 0.95 and absf(coin.position.x) < 0.4 and coin.position.z > 0.35 and coin.position.z < 0.95, "동전은 접시 안에 있다 %s" % coin.position)
	check(await until(func() -> bool: return Game.coins == 10, 3.0), "교환이 끝난다")
	same([Game.bill, show.flying], [0, 10], "크레딧이 접시에서 날아온다")
	# 바뀐 크레딧은 자리를 떠나도 손으로 따라온다.
	await stand_at("claw")
	check(await until(func() -> bool: return show.flying == 0 and show._coins.is_empty(), 5.0), "모두 손에 들어온다")
	await wait(0.1)
	same([main._hands._credit_label.text, main._hands._pile.visible, main._hands._coins.filter(func(coin: MeshInstance3D) -> bool: return coin.visible).size()], ["10", true, 10], "오른손에 크레딧을 들고 그 위에 수를 보여 준다")
	check(not main.stations.exchange.note.contains("챙겼어요"), "안내 문구")
	# 크레딧을 들고 있으면 인출할 수 없고, 1회에 쓸 만큼이 안 되면 인출할 수 있다.
	Game.levels.atm = 1
	await stand_at("atm")
	await wait(1.6)
	same([Game.bill, main.atm_show._bills.size()], [0, 0], "크레딧이 있으면 인출하지 않는다")
	check(main.stations.atm.note.contains("크레딧"), "왜 안 되는지 알려 준다: %s" % main.stations.atm.note)
	Game.coins = 1
	Game.levels.bet = 1
	check(await until(func() -> bool: return Game.bill == 2000, 2.0), "크레딧이 모자라면 2천원 인출")
	check(await until(func() -> bool: return _held_bills() == 2, 1.0), "손에 지폐 두 장을 든다")
	check(main._hands._pile.visible, "남은 크레딧도 함께 든다")
	Game.levels.bet = 0
	await stand_at("exchange")
	same([show._bills.size(), _held_bills()], [2, 0], "지폐 두 장이 한 번에 들어간다")
	check(await until(func() -> bool: return Game.coins == 21 and show.flying == 0, 22.0), "남은 크레딧에 더한다")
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
	Game.levels.turtle = 0
	Game.levels.claw_clerk = 0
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
	check(await until(func() -> bool: return show._coins.is_empty() and show.flying == 0, 6.0), "많은 동전도 모두 들어온다")
	same([most[0], Game.coins], [ExchangeShow.MAX_COINS, 500], "접시에 쌓이는 동전 수와 500크레딧")
	for i in 50:
		Game.take_to_bag(i % Data.PLAIN_DOLLS.size())
	var before := Game.money
	var worth := 0.0
	for doll in Game.bag:
		worth += Game.doll_price(doll)
	await stand_at("counter")
	check(await until(func() -> bool: return Game.bag.is_empty(), 12.0), "인형 50개 판매")
	await wait(0.05)
	same([counter._haul, counter._joy <= 1.0], [50, true], "계산이 끝나기를 기다린다")
	check(Game.money >= before + worth - 1.0, "연출을 건너뛰어도 금액은 모두 받는다")
	check(await until(func() -> bool: return counter._toys == 0 and counter._stars == 0 and counter.pending == 0.0, 5.0), "50개를 팔아도 남지 않는다")
	check(await until(func() -> bool: return not is_instance_valid(main._sale_label), 3.0), "판매 금액 글자가 사라진다")
	check(await until(func() -> bool: return counter._haul == 0 and counter._joy > 1.0, 1.0), "한꺼번에 많이 팔면 계산이 끝난 뒤 축하한다")
	for i in CounterShow.HAUL - 1:
		Game.take_to_bag(0)
	await stand_at("counter")
	await until(func() -> bool: return Game.bag.is_empty() and counter._toys == 0, 6.0)
	same(counter._haul, 0, "조금 팔면 축하하지 않는다")
	# 계산대에는 미션 보상을 더한 전체 금액을, 튀어 오르는 글자에는 인형 하나의 값을 보여 준다.
	await wait(CounterShow.SUM_REST + 0.2)
	Game._change = 0.0
	Game.missions.assign([{"type": "sell", "goal": 2.0, "now": 0.0, "reward": 500.0}, {"type": "earn", "goal": 1e18, "now": 0.0, "reward": 1.0}, {"type": "win", "goal": 1e9, "now": 0.0, "reward": 1.0}])
	Game.bag.assign([0, 4])
	var one := floorf(Game.doll_price(0) + Game.doll_price(4)) - floorf(Game.doll_price(4))
	await stand_at("counter")
	await until(func() -> bool: return Game.bag.is_empty() and counter.pending == 0.0, 4.0)
	await wait(0.1)
	var both := floorf(Game.doll_price(0) + Game.doll_price(4)) + 500.0
	same([counter.total, counter._display.text], [both, Data.short(both)], "계산대의 금액")
	same(main._sale_label.text, "+" + Data.short(one), "튀어 오르는 금액")
	# 연출이 진행되는 중에 가게를 옮겨도 문제가 없다.
	Game.take_to_bag(3)
	await stand_at("counter")
	Game.money = 1e13
	Game.levels.shop = 0
	Game.buy("shop")
	check(await until(func() -> bool: return main.hud.map.playing(), 3.0) and main.player.frozen, "지역을 옮기면 지도를 보여 준다")
	same([main.hud.map._from, main.hud.map._to], [0, 1], "골목에서 오락실로 간다")
	check(await until(func() -> bool: return not main.hud.map.playing(), 9.0), "도착하면 지도가 저절로 닫힌다")
	await wait(0.5)
	check(not main.player.frozen and not main.hud.map.visible, "지도가 닫히면 걸을 수 있다")
	Game.buy("shop")
	await until(func() -> bool: return main.hud.map.playing(), 3.0)
	await wait(0.8)
	await click(get_viewport().get_screen_transform() * Vector2(800, 450))
	check(not main.hud.map.playing(), "클릭하면 지도를 건너뛴다")
	check(main.counter_show != counter and main.counter_show.pending == 0.0 and main.hud.stars_on_the_way == 0.0, "이전하면 새 판매대로 시작한다")


# ------------------------------------------------------------------ 자동화
func _test_auto() -> void:
	give_everything()
	for id: String in ["claw_count", "push_lines", "gun_lines"]:
		Game.levels[id] = 1
	Game.levels.turtle = 0
	for kind in Data.KINDS:
		Game.levels[kind + "_wait"] = 5
		Game.levels[kind + "_add"] = 1
	Game.trays = {"claw_2": [0, 1, 2]}
	await open_game()
	main.start_game()
	main.player.global_position = Vector3(0, 0, 4)
	await wait(40.0)
	# 윷놀이는 운이 나쁘면 몇 판을 이어서 지기도 하므로 조금 더 기다려 준다.
	await until(func() -> bool: return Data.KINDS.all(func(kind: String) -> bool: return main.machines[kind].wins > 0), 60.0)
	var made := {}
	for kind in Data.KINDS:
		var machine: Machine = main.machines[kind]
		made[kind] = machine.wins
		check(machine.on_shift and machine.clerk.is_here(), "%s에 점원이 서 있다" % kind)
		check(made[kind] > 0, "%s 점원이 인형을 뽑는다 (%d개)" % [kind, made[kind]])
		same(Game.tray(kind).size(), made[kind], "거북이가 없으면 %s 배출구에 쌓인다" % kind)
		var extra: Machine = main.machines[kind + "_2"]
		check(not extra.on_shift and not extra.clerk.is_here() and extra.attempts == 0, "점원은 한 명이라 더 놓은 %s은(는) 비어 있다" % kind)
	same(main.machines.size(), Data.KINDS.size() * 2, "점원을 고용해도 기계는 늘어나지 않는다")
	same([Game.heat, Game.fevers], [0, 0], "점원이 뽑은 인형은 불빛을 채우지 않는다")
	same(Game.total_sold, 0, "옮기기 전에는 팔리지 않는다")
	check(Game.can_play() and Game.coins == 0, "신용카드가 있으면 동전 없이 뽑는다")
	# 점원을 응원하면 쉬지 않고 바로 뽑는다.
	var claw: Machine = main.machines.claw
	await until(func() -> bool: return claw.settled() and claw._rest > 3.0, 30.0)
	main.player.global_position = main.stations.claw.to_global(Vector3(1.6, 0, 3.2))
	main.player.reset_physics_interpolation()
	await wait(0.1)
	var way: Vector3 = claw.clerk._body.global_position + Vector3(0, 0.3, 0) - main.camera.global_position
	main.turn_view(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
	await wait(0.1)
	check(main.hud._hint.text.contains("응원"), "점원을 응원해 보라고 알려 준다: %s" % main.hud._hint.text)
	await press("interact")
	check(claw._rest <= Machine.CHEER_REST and claw.clerk._joy > 0.0 and Game.knows("cheer"), "응원하면 바로 일어난다")
	check(await until(claw.busy, 6.0), "곧 뽑기 시작한다")
	await wait(0.1)
	check(not main.hud._hint.text.contains("응원"), "한 번 해 보면 다시 알려 주지 않는다")
	Game.money = 1e12
	Game.levels.bag = 1
	Game.buy("turtle")
	var earned := Game.total_earned
	check(Game.level("turtle") == 1 and main.turtle != null, "거북이 직원이 온다")
	check(await until(func() -> bool: return Game.tray(Turtle.TRAY).size() > 0, 40.0), "거북이가 인형을 수레에 싣는다")
	var heaped := [0]
	check(await until(func() -> bool:
		heaped[0] = maxi(heaped[0], Game.tray(Turtle.TRAY).size())
		return Game.total_earned > earned and Game.total_sold > 5, 90.0), "거북이가 인형을 판매대로 날라 판다 (%d개)" % Game.total_sold)
	check(heaped[0] <= Data.cart_size(1), "수레에는 정해진 만큼만 싣는다(%d)" % heaped[0])
	Game.levels.bag = 5
	var slow: float = main.turtle.speed()
	for i in 4:
		Game.buy("turtle")
	check(main.turtle.speed() > slow * 3.0, "단계가 오르면 거북이가 빨라진다")
	await wait(25.0)
	# 수레에 실은 인형도 저장된다.
	Game.saving.emit()
	var stored := 0
	for key: String in Game.trays:
		stored += Game.trays[key].size()
	same(stored + Game.bag.size() + Game.total_sold, Game.total_dolls + 3, "뽑은 인형 = 판 인형 + 남은 인형")
	check(await until(func() -> bool: return Game.tray("claw_2").is_empty(), 40.0), "맞은편 기계의 인형도 가져간다")
	var tries := claw.attempts
	await stand_at("claw")
	await click()
	check(not claw.on_shift and claw.played, "사람이 기계를 쓰면 점원이 비켜 준다")
	await wait(0.6)
	check(not claw.clerk._body.visible, "비켜 준 점원은 화면을 가리지 않는다")
	tries = claw.attempts
	var bot := MachineBot.new(claw)
	await _play(claw, bot)
	check(claw.attempts == tries + 1, "신용카드로 인형 뽑기")
	main.leave()
	check(main.machines.claw_2.on_shift and main.machines.claw_2.clerk.is_here(), "그동안 점원은 옆 기계에서 뽑는다")
	Net.claim("claw_2")
	main.leave()
	check(await until(func() -> bool: return claw.on_shift and claw.clerk.is_here(), 12.0), "옆 기계를 쓰겠다고 하면 원래 기계로 돌아온다")
	await _check_shifts()


## 점원과 사람이 기계를 주고받아도 서로의 판이 섞이지 않는다.
func _check_shifts() -> void:
	Game.levels.turtle = 0
	Game.events_enabled = true
	main.build_world()
	await wait(0.3)
	for kind in Data.KINDS:
		var machine: Machine = main.machines[kind]
		check(await until(func() -> bool: return machine.on_shift, 3.0), "%s 점원이 자리를 잡는다" % kind)
		machine._rest = 0.0
		check(await until(machine.busy, 15.0), "%s 점원이 한 판을 시작한다" % kind)
		await wait([0.0, 0.4, 1.0][randi() % 3])
		var before := [Game.total_dolls, Game.heat, Game.coins]
		var falling := machine._dropping().size()
		Net.claim(kind)
		check(not machine.on_shift and not machine.busy() and machine._dropping().is_empty(), "%s 점원이 하던 판을 바로 그만둔다" % kind)
		same([Game.total_dolls, Game.heat, Game.coins], [before[0] + falling * Game.doll_copies(), before[1], before[2]], "%s에서 떨어지던 인형은 점원이 뽑은 것으로 센다" % kind)
		# 앞에 서 있지 않아도 기계는 잡힌다.
		same([main.current, machine.shots()], [machine, [] if not kind in ["gun", "hoop", "dart", "bowl"] else [machine.shots()[1], machine.shots()[1]]], "%s에서 새 판을 기다린다" % kind)
		# 사람이 한 대를 쓰면 점원은 나머지 한 대로 옮겨 가 나란히 일한다.
		var extra: Machine = main.machines[kind + "_2"]
		check(await until(func() -> bool: return extra.on_shift and extra.clerk.is_here() and not machine.clerk.is_here(), 5.0), "%s 점원이 옆 기계로 옮겨 간다" % kind)
		extra._rest = 0.0
		check(await until(extra.busy, 15.0), "%s 점원이 옆 기계에서 뽑는다" % kind)
		same([main.current, machine.played, extra.played], [machine, true, false], "사람은 %s을(를) 그대로 쓴다" % kind)
		main.leave()
		await wait(1.5)
		same([machine.on_shift, extra.on_shift], [false, true], "%s에서 물러나도 점원은 하던 자리에서 계속 일한다" % kind)
		Net.claim(kind + "_2")
		same([main.current, extra.on_shift], [extra, false], "더 놓은 %s도 바로 비켜 준다" % kind)
		check(await until(func() -> bool: return machine.on_shift, 5.0), "%s 점원이 원래 기계로 돌아온다" % kind)
		main.leave()
	for kind in Data.KINDS:
		same([main.machines[kind], main.machines[kind + "_2"]].filter(func(machine: Machine) -> bool: return machine.on_shift).size(), 1, "%s 점원은 한 명이다" % kind)
	# 옆 기계가 없으면 점원은 사람이 떠나기를 기다린다.
	for kind in Data.KINDS:
		Game.levels[kind + "_add"] = 0
	Game.save_game()
	main.build_world()
	await wait(0.3)
	# 사람이 하다 만 판은 점원이 다녀간 뒤에도 그대로 남는다.
	grant("gun_count", 0)
	grant("hoop_count", 0)
	grant("yut_clear", 5)
	var gun: GunMachine = main.machines.gun
	check(await until(func() -> bool: return gun.level("gun_count") == 0 and main.machines.hoop.level("hoop_count") == 0, 20.0), "점원이 하던 판을 마치면 바뀐다")
	Net.claim("gun")
	gun.input_fire = true
	await wait(0.1)
	same(gun.ammo, 2, "코르크 한 발을 쏜다")
	main.leave()
	check(await until(func() -> bool: return gun.on_shift, 5.0), "코르크가 남아도 점원이 이어받는다")
	gun._rest = 0.0
	check(await until(gun.busy, 5.0), "점원은 새 판을 시작한다")
	var tries := gun.attempts
	Game.saving.emit()
	same(int(Game.machine_states.gun.ammo), 2, "저장할 때는 사람의 남은 코르크를 적는다")
	Net.claim("gun")
	same([gun.ammo, gun.busy()], [2, true], "남은 코르크를 돌려받는다")
	gun._reload = 0.0
	gun.input_fire = true
	await wait(0.1)
	same([gun.ammo, gun.attempts], [1, tries], "이어서 쏜다")
	main.leave()
	var yut: YutMachine = main.machines.yut
	Net.claim("yut")
	yut.playing = true
	yut.at = 7
	yut.shield = 1
	yut.cleared.assign([2])
	main.leave()
	await until(func() -> bool: return yut.on_shift, 3.0)
	yut._rest = 0.0
	await until(yut.busy, 5.0)
	Game.saving.emit()
	same([Game.machine_states.yut.at, Game.machine_states.yut.playing, Game.machine_states.yut.shield], [7, true, 1], "저장할 때는 사람의 말을 적는다")
	await wait(1.5)
	Net.claim("yut")
	same([yut.at, yut.playing, yut.shield, yut.cleared], [7, true, 1, [2]], "말이 서 있던 칸에서 이어서 한다")
	main.leave()
	var hoop: HoopMachine = main.machines.hoop
	Net.claim("hoop")
	hoop._set_round({"ammo": 2, "hot": 1, "row": 3})
	main.leave()
	await until(func() -> bool: return hoop.on_shift, 3.0)
	same([hoop.ammo, hoop.hot], [0, 0], "점원은 식은 공으로 새로 시작한다")
	Net.claim("hoop")
	same([hoop.ammo, hoop.hot, hoop._in_a_row], [2, 1, 3], "남은 공과 불꽃을 돌려받는다")
	main.leave()
	# 점원은 선물 상자를 새로 넣지도, 일부러 뽑지도 않는다.
	var push: PushMachine = main.machines.push
	await until(func() -> bool: return push.on_shift, 3.0)
	Game.total_sold = maxi(1, Game.total_sold)
	check(range(400).all(func(_i: int) -> bool: return push.next_doll() != Data.GIFT), "점원이 하는 동안에는 선물 상자가 들어오지 않는다")
	var picker := MachineBot.new(push)
	picker.spares_gifts = true
	for toy in push.toys:
		toy.doll = Data.GIFT if toy.tier == 0 else toy.doll
	push.state = PushMachine.State.MOVE
	for i in 20:
		picker._target = Vector2.INF
		picker._drive_push(push)
		check(picker._target.y > push.tier_floor(1) - 0.2, "점원은 선물 상자를 남겨 둔다")
	Game.events_enabled = false


# ------------------------------------------------------------------ 반짝이 인형, 피버 타임, 손님, 숨은 인형
func _test_fun() -> void:
	_check_shiny()
	_check_fever()
	_check_orders()
	_check_tricks()
	_check_luck()
	_check_news()
	await open_game()
	main.start_game()
	Game.coins = 50
	await _check_slip()
	await _check_customer()
	await _check_poking()
	await _check_throwing()
	await _check_view()
	await _check_flight()
	await _check_looks()
	await _check_hiding()
	await _check_jackpot()
	await _check_away()
	await _check_streak()
	await _check_gift()
	await _check_bought()
	await _check_pokes()
	_check_halo()
	await _check_fever_shop()
	await _check_showcase()
	await _check_stories()
	Game.levels.shop = 1
	main.build_world()
	Game.lucky = "push"
	Game.lucky_left = 5.0
	Game.lucky_changed.emit()
	await wait(0.1)
	check(main.stations.push.has_node("Lucky") and not main.stations.claw.has_node("Lucky"), "행운의 기계 위에 별이 뜬다")
	Game.lucky = ""
	Game.lucky_changed.emit()
	await wait(0.6)
	check(not main.stations.push.has_node("Lucky"), "행운이 떠나면 별도 사라진다")


func _check_shiny() -> void:
	Game.reset()
	var count := Data.PLAIN_DOLLS.size()
	same([Data.GIFT, Data.shiny(3), Data.plain(count + 3), Data.is_shiny(3), Data.is_shiny(count + 3)], [count * 2, count + 3, 3, false, true], "반짝이 인형의 번호")
	check(Data.DOLLS.size() < 255, "인형 번호를 한 바이트로 보낼 수 있다")
	for doll in count:
		var shiny := Data.shiny(doll)
		check(Data.DOLLS[shiny].kind == Data.DOLLS[doll].kind and Data.DOLLS[shiny].grade == Data.DOLLS[doll].grade and Data.shape(shiny) == Data.DOLLS[doll].id, "반짝이 %s의 정보" % Data.DOLLS[doll].name)
		check(ResourceLoader.exists("res://assets/icons/doll_%s.png" % Data.DOLLS[shiny].id), "반짝이 %s 아이콘" % Data.DOLLS[doll].name)
	same(Game.doll_price(Data.shiny(2)), Game.doll_price(2) * 10.0, "반짝이 인형은 10배로 비싸다")
	Game.win_doll(Data.shiny(2))
	same([Game.total_dolls, Game.collected[2], Game.collected[Data.shiny(2)]], [1, 1, 1], "반짝이 인형은 한 번 뽑은 것으로 세고 원래 인형의 칸도 채운다")
	Game.win_doll(Data.shiny(2))
	same(Game.album_percent(), Data.ALBUM_BONUS[0], "반짝이 인형은 도감 수입을 따로 올리지 않는다")
	same(Game.maybe_shiny(1), 1, "검사하는 동안에는 저절로 나오지 않는다")
	Game.events_enabled = true
	Game.shiny_wait = 0
	var longest := 0
	var found := 0
	for i in 6000:
		if Data.is_shiny(Game.maybe_shiny(0)):
			found += 1
		longest = maxi(longest, Game.shiny_wait)
	check(longest < Data.SHINY_LATEST and found > 100 and found < 260, "반짝이 인형은 늦어도 %d번째에는 나온다(6000개 중 %d개, 가장 긴 기다림 %d)" % [Data.SHINY_LATEST, found, longest])
	Game.levels.shiny = 5
	found = 0
	for i in 6000:
		found += int(Data.is_shiny(Game.maybe_shiny(0)))
	check(found > 420, "반짝이 확률을 사면 더 자주 나온다(%d개)" % found)
	Game.events_enabled = false
	var saved := Game.to_dict()
	Game.reset()
	Game.from_dict(JSON.parse_string(JSON.stringify(saved)))
	same([Game.collected[2], Game.collected[Data.shiny(2)]], [2, 2], "반짝이 인형의 개수를 저장한다")


func _check_fever() -> void:
	Game.reset()
	Game.events_enabled = true
	Game.started = true
	Game.coins = 3
	for i in Data.FEVER_FIRST - 1:
		Net.win("claw", 0)
	check(not Game.in_fever() and Game.glow() > 0.8, "다 차기 전에는 피버 타임이 아니다")
	Net.win("claw", 0, true)
	check(not Game.in_fever(), "점원이 뽑은 인형은 불빛을 채우지 않는다")
	Net.win("claw", 0)
	check(Game.in_fever() and Game.glow() == 1.0, "직접 %d개를 뽑으면 피버 타임이 시작된다" % Data.FEVER_FIRST)
	var before := Game.total_dolls
	Net.win("claw", 1)
	same([Game.total_dolls - before, Game.tray("claw").count(1), Game.rush()], [1, 1, 2.0], "피버 타임에는 인형이 더 나오지 않고 속도가 2배다")
	same([Game.pay_play(), Game.coins, Game.heat], [true, 3, 0], "피버 타임에는 크레딧을 쓰지 않고 불빛도 새로 차지 않는다")
	Game._run_fever(10.0)
	var saved := Game.to_dict()
	Game.from_dict(JSON.parse_string(JSON.stringify(saved)))
	check(absf(Game.fever_left - (Data.FEVER_TIME[0] - 10.0)) < 0.01, "피버 타임의 남은 시간을 저장한다")
	Game._run_fever(100.0)
	same([Game.in_fever(), Game.rush()], [false, 1.0], "시간이 지나면 끝난다")
	same([Game.heat_goal(), Game.pay_play(), Game.coins], [Data.FEVER_FIRST + Data.FEVER_MORE, true, 2], "다음에는 더 많이 뽑아야 하고 다시 크레딧을 쓴다")
	Game.fevers = 1000
	same(Game.heat_goal(), Data.FEVER_MOST, "뽑아야 하는 개수에는 한도가 있다")
	Game.levels.fever = 5
	Game.start_fever()
	same(Game.fever_left, float(Data.FEVER_TIME[5]), "피버 타임 업그레이드")
	Game.started = false
	Game.events_enabled = false


func _check_orders() -> void:
	Game.reset()
	Game.events_enabled = true
	Game._run_visitors(1000.0)
	check(Game.order.is_empty(), "첫 판매를 하기 전에는 아무도 오지 않는다")
	Game.total_sold = 1
	Game._run_visitors(26.0)
	check(not Game.order.is_empty(), "첫 판매를 마치면 손님이 온다")
	same([Game.order.wants.size(), Game.order.wants[0][1]], [1, 1], "처음 오는 손님은 하나만 찾는다")
	Game.events_enabled = false
	for shop in Data.SHOPS.size():
		Game.levels.shop = shop
		Game.orders_done = shop * 4
		var chances := Data.grade_chances(shop, 0)
		var most := [0, 0]
		for i in 120:
			Game.call_customer()
			var wants: Array = Game.order.wants
			var sum := 0
			for want: Array in wants:
				var info := Data.DOLLS[want[0]]
				sum += want[1]
				check(Game.has_machine(info.kind) and chances[info.grade] >= Data.ORDER_CHANCE and Game.order.who != want[0], "%s에서 뽑을 수 있는 인형만 주문한다(%s)" % [Data.SHOPS[shop], info.name])
				check(want[1] == 1 or chances[info.grade] >= Data.ORDER_COMMON, "귀한 인형은 하나씩만 주문한다")
			most = [maxi(most[0], wants.size()), maxi(most[1], sum)]
			check(not wants.is_empty() and wants.size() <= Data.ORDER_KINDS and sum <= Data.ORDER_MOST, "너무 많이 주문하지 않는다")
		if shop > 0:
			check(most[0] > 1 and most[1] > 2, "%s에는 여러 인형을 찾는 손님도 온다 %s" % [Data.SHOPS[shop], most])
	Game.reset()
	Game.missions.assign([{"type": "order", "goal": 2.0, "now": 0.0, "reward": 5.0}])
	Game.call_customer()
	Game.order.wants = [[1, 2], [0, 1]]
	same([Customer.wish(1, 2), Customer.wish(0, 1)], [Data.DOLLS[1].name + "X2", Data.DOLLS[0].name], "여러 개일 때만 수를 적는다")
	var plain := Game.doll_price(1)
	same(Game.sell(2), floorf(Game.doll_price(2)), "주문하지 않은 인형은 제값에 판다")
	same(Game.order.wants, [[1, 2], [0, 1]], "다른 인형을 팔아도 손님은 기다린다")
	var changes: Array = []
	var note := func(happy: bool) -> void: changes.append(happy)
	Game.order_changed.connect(note)
	Game._change = 0.0
	Game.order_wait = 5.0
	same(Game.sell(1), floorf(plain * Data.ORDER_PRICE[0]), "주문한 인형은 값을 %d배로 받는다" % Data.ORDER_PRICE[0])
	same([Game.order.wants, Game.order_wait, Game.orders_done, changes], [[[1, 1], [0, 1]], Data.ORDER_MORE, 0, []], "일부만 가져다주어도 되고, 손님은 더 기다린다")
	var saved := Game.to_dict()
	Game.from_dict(JSON.parse_string(JSON.stringify(saved)))
	same(Game.order.wants, [[1, 1], [0, 1]], "남은 주문을 저장한다")
	check(Game.is_wanted(1) and Game.is_wanted(Data.shiny(1)) and Game.is_wanted(0) and not Game.is_wanted(2), "반짝이 인형도 받아 준다")
	Game.sell(Data.shiny(1))
	same([Game.order.wants, Game.is_wanted(1)], [[[0, 1]], false], "찾던 만큼 받으면 더 찾지 않는다")
	Game.sell(0)
	same([Game.order.is_empty(), Game.orders_done, Game.missions[0].now, changes], [true, 1, 1.0, [true]], "모두 받으면 돌아가며 미션이 오른다")
	Game.order_changed.disconnect(note)
	check(Game.order_wait >= Data.ORDER_REST.x and Game.order_wait <= Data.ORDER_REST.y, "다음 손님은 쉬었다가 온다")
	Game.levels.order = 5
	same(Game.order_price(), Data.ORDER_PRICE[5], "단골 손님 업그레이드")
	same(UpgradeWindow.change_text(Data.upgrade("order"), 0, 1), "보상 4배 → 6배", "단골 손님의 효과")
	# 하나씩만 주문하던 파일
	saved = JSON.parse_string(JSON.stringify(Game.to_dict()))
	saved.version = 6
	saved.order = {"doll": 4, "who": 2, "wear": 1, "color": 0}
	saved.balloon = {"id": 3, "way": 0.5}
	saved.records = {"order": 3, "balloon": 5}
	Game.from_dict(saved)
	same([Game.order.wants, Game.order.who], [[[4, 1]], 2], "예전 주문을 이어받는다")


func _check_tricks() -> void:
	Game.reset()
	var types := {}
	for item: Array in Data.MISSIONS.reduce(func(all: Array, list: Array) -> Array: return all + list, []):
		types[item[0]] = true
	for tricks: Array in Game.TRICKS.values():
		for trick: Array in tricks:
			check(types.has(trick[0]), "미션 %s" % trick[0])
	for type: String in Game.EVENTS:
		check(types.has(type), "미션 %s" % type)
	Game.reset()
	Game.missions.assign([{"type": "streak_claw", "goal": 3.0, "now": 0.0, "reward": 9.0}, {"type": "top_push", "goal": 2.0, "now": 0.0, "reward": 9.0}])
	Net.trick("streak_claw", 2)
	Net.trick("top_push")
	same(Game.missions.map(func(mission: Dictionary) -> float: return mission.now), [2.0, 1.0], "솜씨 미션의 진행")
	same(Game.mission_text(Game.missions[0]), "인형 뽑기에서 3번 이어서 뽑기 (2/3)", "솜씨 미션의 문구")
	Net.trick("streak_claw", 0)
	same(Game.missions[0].now, 0.0, "놓치면 처음부터 다시 센다")
	# 함께할 때는 가장 잘하고 있는 사람의 기록을 보여 주고, 한 사람이 놓쳐도 다른 사람의 기록은 남는다.
	Game.reach_mission("streak_claw", 2.0, 5)
	Game.reach_mission("streak_claw", 1.0, 7)
	same(Game.missions[0].now, 2.0, "다른 사람이 더 적게 해도 줄지 않는다")
	Game.reach_mission("streak_claw", 0.0, 5)
	same(Game.missions[0].now, 1.0, "놓친 사람의 기록만 사라진다")
	Game.forget_tries(7)
	same(Game.missions[0].now, 0.0, "나간 사람의 기록은 뺀다")
	Game.missions.assign([{"type": "streak_claw", "goal": 3.0, "now": 0.0, "reward": 9.0}, {"type": "top_push", "goal": 2.0, "now": 1.0, "reward": 9.0}])
	Net.trick("streak_claw", 3)
	same(Game.money, 9.0, "이어서 해내면 보상을 받는다")
	# 예전 저장에 남아 있는, 이제 없는 미션은 버린다.
	var old: Dictionary = JSON.parse_string(JSON.stringify(Game.to_dict()))
	old.missions = [{"type": "save_claw", "goal": 2.0, "now": 1.0, "reward": 9.0}, {"type": "sell", "goal": 4.0, "now": 2.0, "reward": 9.0}]
	Game.from_dict(old)
	check(Game.missions.size() == Game.MISSION_SLOTS and Game.missions.all(func(mission: Dictionary) -> bool: return Game._is_mission(mission.type)), "없어진 미션은 새 미션으로 바뀐다")
	same([Game.missions[0].type, Game.missions[0].now], ["sell", 2.0], "남은 미션은 그대로다")


func _check_luck() -> void:
	Game.reset()
	Game.total_sold = 1
	Game.bring_luck()
	same(Game.lucky, "", "기계가 한 종류뿐이면 행운의 기계는 없다")
	Game.levels.shop = 2
	Game.levels.push_add = 1
	Game.used = {"claw": 90.0, "push": 40.0, "push_2": 5.0, "dart": 95.0, "gun": 100.0}
	Game.bring_luck()
	same(Game.lucky, "push_2", "요즘 가장 덜 쓴 종류의, 가장 덜 쓴 기계에 행운이 온다")
	Game.used.push_2 = 60.0
	Game.bring_luck()
	same(Game.lucky, "claw", "많이 쓰면 다른 기계로 옮겨 간다")
	Game.used = {}
	var seen := {}
	for i in 60:
		Game.bring_luck()
		seen[Game.lucky] = true
	same(seen.size(), 5, "아무것도 쓰지 않았으면 아무 기계에나 온다")
	Game.used = {"claw": 100.0}
	Net.occupants = {"gun": 1}
	Game._watch_machines(Data.USED_HALF)
	Net.occupants = {}
	same([snappedf(Game.used.claw, 0.01), Game.used.gun], [50.0, Data.USED_HALF], "쓰는 동안 시간을 세고, 오래된 것은 절반씩 줄어든다")
	Game.lucky = "push"
	Game.lucky_left = Data.LUCKY_TIME
	var before := Game.total_dolls
	Net.win("push", 8)
	Net.win("push_2", 8)
	Net.win("push", 8, true)
	Net.win("claw", 0)
	same(Game.total_dolls - before, 2 + 1 + 1 + 1, "행운이 온 기계에서 직접 뽑으면 두 개씩 나온다")
	Game.start_fever()
	same([Game.doll_copies("push"), Game.doll_copies("claw"), Game.doll_copies()], [2, 1, 1], "피버 타임이라고 더 나오지 않는다")
	Game.fever_left = 0.0
	var saved := Game.to_dict()
	Game.reset()
	Game.from_dict(JSON.parse_string(JSON.stringify(saved)))
	same([Game.lucky, Game.lucky_left], ["push", Data.LUCKY_TIME], "행운의 기계를 저장한다")
	Game._run_luck(Data.LUCKY_TIME + 1.0)
	same(Game.lucky, "", "시간이 지나면 행운이 떠난다")


func _check_stories() -> void:
	for doll in Data.PLAIN_DOLLS.size():
		var stories: Array = DollStories.STORIES.get(Data.PLAIN_DOLLS[doll].id, [])
		check(stories.size() == 3 and stories.all(func(text: String) -> bool: return text.length() > 15 and text.length() < 80), "%s의 이야기" % Data.PLAIN_DOLLS[doll].name)
	Game.collected.fill(0)
	Game.collected[0] = 3
	Game.collected[4] = 12
	Game.collected[Data.shiny(4)] = 1
	main.hud.open_album()
	await wait(0.3)
	var album: AlbumWindow = main.hud.album
	var page: DollPage = album._page
	var card: Control = album._list.get_child(1).get_child(1)
	await click(get_viewport().get_screen_transform() * card.get_global_rect().get_center())
	check(not page.visible, "아직 뽑지 못한 인형은 열리지 않는다")
	card = album._list.get_child(1).get_child(0)
	await click(get_viewport().get_screen_transform() * card.get_global_rect().get_center())
	same([page.visible, page.doll], [true, 0], "뽑은 인형을 누르면 이야기를 읽는다")
	page.browse(1)
	same(page.doll, 4, "뽑은 인형끼리만 넘긴다")
	page.browse(1)
	same(page.doll, 0, "끝에서 처음으로 돌아온다")
	page.poke()
	await wait(0.1)
	check(page._toy.scale != Vector3.ONE and page._toy.is_inside_tree(), "콕 찌르면 출렁인다")
	await press("back")
	same([page.visible, album.visible], [false, true], "나가기를 누르면 도감으로 돌아간다")
	await press("back")
	same(album.visible, false, "한 번 더 누르면 도감을 닫는다")


## 방 주인이 보낸 소식으로 손님의 화면에서도 같은 일이 벌어진다.
func _check_news() -> void:
	Game.reset()
	var seen: Array = []
	var on_order := func(happy: bool) -> void: seen.append(["order", happy])
	var on_fever := func(on: bool) -> void: seen.append(["fever", on])
	Game.order_changed.connect(on_order)
	Game.fever_changed.connect(on_fever)
	var order := {"id": 4, "wants": [[1, 2]], "who": 2, "wear": 1, "color": 0}
	var rest := {"id": 4, "wants": [[1, 1]], "who": 2, "wear": 1, "color": 0}
	var other := {"id": 5, "wants": [[1, 1]], "who": 2, "wear": 1, "color": 0}
	for news: Dictionary in [{"fever": [3, 0, false, 1]}, {"fever": [0, 1, true, 2]}, {"fever": [0, 1, true, 2]}, {"order": [order, 0]}, {"order": [order, 0]}, {"order": [rest, 0]}, {"order": [{}, 1]},
			{"order": [other, 1]}, {"order": [{}, 1]}, {"fever": [0, 1, false, 2]}]:
		Game.apply_shared(news)
	same(seen, [["fever", true], ["order", false], ["order", true], ["order", false], ["order", false], ["fever", false]], "함께하는 사람에게 전해지는 소식. 일부만 받았을 때는 새 손님으로 여기지 않는다")
	Game.order_changed.disconnect(on_order)
	Game.fever_changed.disconnect(on_fever)


## 미끄러진 인형은 떨어지고, 그때 눌러도 붙잡지 못한다.
func _check_slip() -> void:
	await stand_at("claw")
	await click()
	await wait(0.6)
	var claw: ClawMachine = main.current
	check(claw != null, "인형 뽑기를 시작한다")
	await until(func() -> bool: return claw.settled() and claw.bodies.size() == claw.target_count(), 12.0)
	claw.pos = Vector2(0.5, -0.3)
	claw.vel = Vector2.ZERO
	claw.height = ClawMachine.TOP
	claw.state = ClawMachine.State.CARRY
	claw.streak = 2
	claw._path = 3.0
	claw._travel = 0.0
	claw._attempt_wins = 0
	var body := claw.bodies[0]
	body.freeze = true
	body.collision_layer = 0
	body.collision_mask = 0
	claw._held.clear()
	claw._hold(body, Vector3.ZERO, 0.55)
	await until(func() -> bool: return claw._travel > 0.45, 3.0)
	var coins := Game.coins
	await click()
	same([claw._held.size(), claw._held[0].slip, Game.coins], [1, 0.55, coins], "옮기는 동안 눌러도 달라지지 않는다")
	check(await until(func() -> bool: return claw._held.is_empty(), 2.0) and claw._upset > 0.0 and claw.bodies.has(body), "미끄러진 인형은 떨어지고 집게가 운다")
	await until(func() -> bool: return claw.state == ClawMachine.State.MOVE, 6.0)
	same(claw.streak, 0, "놓치면 이어서 뽑은 횟수가 0이 된다")
	await until(claw.settled, 6.0)
	await press("back")


func _check_customer() -> void:
	Game.reset()
	Game.total_sold = 1
	Game.order_wait = 1e9
	Game.call_customer()
	Game.order.wants = [[0, 2], [3, 1]]
	var customer: Customer = main.customer
	same([customer.mood, main.hud._toasts.get_child_count()], [Customer.Mood.COMING, 0], "손님이 알림 문구 없이 들어온다")
	check(await until(func() -> bool: return customer.mood == Customer.Mood.WAITING, 3.0), "판매대 옆에서 기다린다")
	same(_bubble_words(customer), [Data.DOLLS[0].name + "X2", Data.DOLLS[3].name], "말풍선으로 찾는 인형을 보여 준다")
	await _check_bubbles(customer)
	Game.missions.assign([])
	Game.bag.assign([0])
	await stand_at("counter")
	check(await until(func() -> bool: return customer.mood == Customer.Mood.CHEERING and not customer._toys.is_empty(), 5.0), "주문한 인형을 받아 안는다")
	same([Game.orders_done, Game.order.wants], [0, [[0, 1], [3, 1]]], "아직 기다리는 인형이 있다")
	check(await until(func() -> bool: return customer.mood == Customer.Mood.WAITING, 5.0), "제자리로 돌아가 다시 기다린다")
	same([_bubble_words(customer), customer.position], [[Data.DOLLS[0].name, Data.DOLLS[3].name], Customer.SPOT], "남은 인형을 보여 준다")
	Game.levels.bag = 2
	Game.bag.assign([3, 0])
	check(await until(func() -> bool: return Game.order.is_empty() and customer._toys.size() == 3, 6.0), "나머지를 한 번에 받아 모두 안는다")
	same(Game.orders_done, 1, "주문을 마친다")
	check(await until(func() -> bool: return customer.mood == Customer.Mood.AWAY and not customer.visible, 7.0), "손님이 돌아간다")
	Game.call_customer()
	await wait(2.2)
	Game._end_order(false)
	check(await until(func() -> bool: return customer.mood == Customer.Mood.AWAY, 4.0), "기다리다 지친 손님도 돌아간다")
	Game.levels.bag = 0


## 말풍선에 적힌 글.
## 점원과 손님이 함께 말해도, 어느 쪽에서 보든 말풍선이 겹치지 않는다.
func _check_bubbles(customer: Customer) -> void:
	var counter: CounterShow = main.counter_show
	var before := [main.player.global_position, main.look_yaw]
	Game.order.wants = [[0, 2], [3, 1], [9, 2]]
	customer._ask()
	var worst := 0.0
	for spot: Vector3 in [Vector3(0, 0, 2.6), Vector3(-1.4, 0, 2.2), Vector3(3.6, 0, 3.4), Vector3(4.2, 0, 0.8), Vector3(-3.0, 0, 3.6), Vector3(1.6, 0, 5.0), Vector3(2.6, 0, 2.9)]:
		counter._speak("이 인형은 정말 멋져요!\n많이 가져왔네요!")
		main.player.global_position = counter.to_global(spot)
		main.player.reset_physics_interpolation()
		var way: Vector3 = counter.to_global(Vector3(1.0, 0, 0)) - main.player.global_position
		main.turn_view(atan2(-way.x, -way.z), 0.05)
		await wait(0.7)
		var camera := get_viewport().get_camera_3d()
		var a := counter._bubble.area(camera)
		var b := customer._bubble.area(camera)
		if not a.has_area() or not b.has_area():
			check(false, "말풍선이 보여야 한다(%s)" % spot)
			continue
		var both := a.intersection(b)
		worst = maxf(worst, minf(both.size.x, both.size.y))
	check(worst < 0.004, "점원과 손님의 말풍선이 겹치지 않는다(%.3f)" % worst)
	counter._bubble.hush()
	Game.order.wants = [[0, 2], [3, 1]]
	customer._ask()
	main.player.global_position = before[0]
	main.turn_view(before[1], 0.0)


func _bubble_words(customer: Customer) -> Array:
	return customer._bubble.find_children("*", "Label3D", true, false).filter(func(label: Label3D) -> bool: return not label.is_queued_for_deletion() and not label.text.is_empty()).map(func(label: Label3D) -> String: return label.text)


## 크게 보여 주는 인형은 얼굴을 보이며 멈춘다.
func _check_showcase() -> void:
	main.showcase.clear()
	main.showcase.offer(0, true)
	await wait(1.5 * Showcase.SPIN + 0.15)
	var stand := main.showcase.get_child(-1) as Node3D
	var toy := stand.find_children("*", "MeshInstance3D", true, false).filter(func(node: MeshInstance3D) -> bool: return node.mesh is ArrayMesh)[0] as Node3D
	var face := toy.global_basis.z.normalized()
	var eye: Vector3 = (main.camera.global_position - toy.global_position).normalized()
	check(flat(face).normalized().dot(flat(eye).normalized()) > 0.98, "회전이 끝나면 카메라를 바라본다(%s, %s)" % [face, eye])
	await wait(0.2)
	check(toy.global_basis.z.normalized().dot(face) > 0.99, "얼굴을 보인 채 멈춰 있다")
	check(await until(func() -> bool: return not main.showcase._busy, 3.0), "다 보여 주면 사라진다")
	for doll: int in [Data.dolls_of("claw")[-1], Data.shiny(0)]:
		main.showcase.offer(doll, false)
		await wait(0.1)
		check(not main.showcase._busy, "뽑아 본 %s은(는) 다시 크게 보여 주지 않는다" % Data.DOLLS[doll].name)


## 크레딧을 던지면 점원과 손님이 말을 하고, 소품이 눌린다.
func _check_throwing() -> void:
	Game.reset()
	main.build_world()
	await wait(0.2)
	var flying := func() -> Array: return main.world.get_children().filter(func(node: Node) -> bool: return node is ThrownCredit)
	Game.coins = 3
	var aim := func(from: Vector3, at: Vector3) -> void:
		main.player.global_position = from
		main.player.reset_physics_interpolation()
		var way: Vector3 = at - from - Vector3(0, main.EYE, 0)
		main.turn_view(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
		await wait(0.15)
	var counter: CounterShow = main.counter_show
	await aim.call(counter.to_global(Vector3(0.3, 0, 4.4)), counter.to_global(CounterShow.KEEPER + Vector3(0, 1.6, 0)))
	await click(Vector2(800, 450), MOUSE_BUTTON_RIGHT)
	same([Game.coins, flying.call().size()], [2, 1], "오른쪽 클릭으로 크레딧 하나를 던진다")
	check(await until(func() -> bool: return (KeeperTalk.LINES[0][6] as Array).has(counter._said), 2.0), "점원이 맞으면 한마디 한다: %s" % counter._said)
	check(await until(func() -> bool: return flying.call().is_empty(), 6.0), "떨어진 크레딧은 사라진다")
	Game.total_sold = 1
	Game.call_customer()
	var customer: Customer = main.customer
	await until(func() -> bool: return customer.mood == Customer.Mood.WAITING, 4.0)
	await aim.call(customer.to_global(Vector3(0, 0, 3.0)), customer.global_position + Vector3(0, 0.5, 0))
	await click(Vector2(800, 450), MOUSE_BUTTON_RIGHT)
	check(await until(func() -> bool: return customer._talk > 0.0, 2.0), "손님도 한마디 한다")
	await wait(0.3)
	await aim.call(Vector3(-6, 0, 0), Vector3(-6, 1.6, -5))
	await click(Vector2(800, 450), MOUSE_BUTTON_RIGHT)
	await wait(0.3)
	await click(Vector2(800, 450), MOUSE_BUTTON_RIGHT)
	same(Game.coins, 0, "크레딧이 없으면 던지지 못한다")
	Game.levels.card = 1
	await click(Vector2(800, 450), MOUSE_BUTTON_RIGHT)
	await wait(0.05)
	check(Game.coins == 0 and not flying.call().is_empty(), "신용카드가 있으면 그냥 던진다")
	await until(func() -> bool: return flying.call().is_empty(), 6.0)
	Game.reset()
	main.build_world()


## 호수나 분수대에 크레딧을 여러 번 던져 넣으면 괴물이 튀어나와 돌려준다.
func _test_lake() -> void:
	await open_game()
	main.start_game()
	# 제목 화면에서 눈높이까지 내려오기를 기다린다.
	await wait(1.5)
	for shop: int in [2, 4]:
		Game.reset()
		Game.levels.shop = shop
		main.build_world()
		await wait(0.2)
		var lake: LakeMonster = main.lake
		check(lake != null and not lake.up, "%s에는 물이 있다" % Data.SHOPS[shop])
		if lake == null:
			continue
		for round_ in 2:
			var money := Game.money
			Game.coins = LakeMonster.GOAL
			var spot: Vector3 = main.shop.water.at + Vector3(0, 0, 4.6)
			main.player.global_position = spot
			main.player.reset_physics_interpolation()
			main.turn_view(0.0, -0.2)
			await wait(0.2)
			for i in LakeMonster.GOAL:
				check(not lake.up, "%d개로는 나오지 않는다" % i)
				main.turn_view(0.0, -0.2)
				await click(Vector2(800, 450), MOUSE_BUTTON_RIGHT)
				await wait(0.75)
			check(await until(func() -> bool: return lake.up, 2.0), "%s에서 크레딧 %d개를 던져 넣으면 괴물이 나온다" % [Data.SHOPS[shop], LakeMonster.GOAL])
			same(Game.coins, LakeMonster.GOAL, "크레딧은 돌려준다")
			await until(func() -> bool: return lake.is_aimed(main._sight(), (lake._body.to_global(Vector3(0, 0.8, 0)) - main._sight()).normalized(), 9.0), 3.0)
			check(main.hit_targets().has("monster"), "나와 있는 동안에는 크레딧에 맞는다")
			Net.hit("monster", 1)
			check(await until(func() -> bool: return not lake.up, 9.0), "다시 물속으로 들어간다")
			same(Game.money > money, round_ == 0, "스타는 처음 만났을 때만 준다")
	Game.reset()
	main.build_world()
	check(main.lake == null, "골목에는 물이 없다")


## V를 누르면 3인칭으로 바뀌고, 카메라는 벽을 뚫지 않는다.
func _check_view() -> void:
	await wait(0.2)
	main.player.global_position = Vector3(-6, 0, 0.5)
	main.player.reset_physics_interpolation()
	main.turn_view(0.0, 0.0)
	await press("view")
	await wait(0.8)
	var eye: Vector3 = main.player.global_position + Vector3(0, main.EYE, 0)
	check(Game.settings.third and main.camera.global_position.distance_to(eye) > 2.0 and main.camera.global_position.z > eye.z + 2.0, "뒤에서 바라본다")
	check(not main._hands.visible and not main.player.avatar.only_shadow, "손 대신 온몸을 보여 준다")
	# 가만히 서서 둘러보면 몸은 그대로 있고 카메라만 얼굴 앞으로 돌아간다. 걸으면 카메라가 보는 쪽으로 돌아선다.
	var body: float = main.player.avatar.rotation.y
	await move_mouse(Vector2(PI / main.LOOK_SPEED, 0))
	await wait(0.8)
	var front: Vector3 = main.player.avatar.global_basis.z
	check(absf(angle_difference(main.player.avatar.rotation.y, body)) < 0.05 and front.dot(main.camera.global_position - main.player.global_position) > 2.0, "가만히 서 있으면 얼굴을 볼 수 있다")
	for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2(1, 1).normalized()]:
		main.player.global_position = Vector3(-4, 0, 0.5)
		main.player.reset_physics_interpolation()
		steer(way)
		await wait(0.6)
		check(main.player.avatar.global_basis.z.dot(Basis(Vector3.UP, main.look_yaw) * Vector3(way.x, 0, way.y)) > 0.95, "걸으면 가는 쪽으로 돌아선다(%s)" % way)
		check(absf(main.camera.global_basis.x.y) < 0.001, "옆으로 가도 화면이 기울지 않는다(%s)" % way)
	steer(Vector2.ZERO)
	main.player.global_position = Vector3(-6, 0, 5.4)
	main.player.reset_physics_interpolation()
	await wait(0.8)
	check(main.camera.global_position.z < Shop.bounds(0).end.y + 1.4, "카메라가 벽을 뚫지 않는다(%.2f)" % main.camera.global_position.z)
	await stand_at("claw")
	await click()
	await wait(0.6)
	check(main.current != null and main._hands.visible, "3인칭에서도 기계를 조작한다")
	await press("back")
	await press("view")
	await wait(0.5)
	check(not Game.settings.third and main._hands.visible and main.player.avatar.only_shadow, "다시 누르면 1인칭으로 돌아온다")


## 제트부츠로 날고, 사람끼리는 서로 비켜서며, 빠르게 맞부딪치면 날아간다.
func _check_flight() -> void:
	var player: Player = main.player
	player.global_position = Vector3(-2, 0, 0)
	player.reset_physics_interpolation()
	main.turn_view(0.0, 0.0)
	Input.action_press("action")
	await wait(0.4)
	check(player.position.y < 0.01, "제트부츠가 없으면 날지 못한다")
	Game.levels.speed = Player.JET
	await wait(0.6)
	check(player.position.y > 1.0 and player.avatar.airborne, "스페이스바를 누르면 떠오른다(%.2f)" % player.position.y)
	check(not main.hud._hint.text.contains("스페이스바를 누르면"), "나는 법은 따로 안내하지 않는다: %s" % main.hud._hint.text)
	await wait(3.0)
	check(player.position.y <= player.ceiling + 0.01, "천장을 넘지 않는다(%.2f)" % player.position.y)
	Input.action_release("action")
	check(await until(func() -> bool: return player.position.y == 0.0, 6.0), "놓으면 내려온다")
	var hits: Array = []
	var note := func(id: int, push: Vector3) -> void: hits.append([id, push])
	player.crashed.connect(note)
	var before := player.crowd
	# 가만히 선 사람과는 겹치지 않게 비켜선다.
	player.crowd = func() -> Array: return [[7, Vector3(-2, 0, -0.2)]]
	player.global_position = Vector3(-2, 0, 0)
	await wait(0.2)
	check(flat(player.global_position - Vector3(-2, 0, -0.2)).length() > Player.WIDTH - 0.03 and hits.is_empty(), "다른 사람과 겹치지 않는다")
	# 양쪽에서 달려와 부딪친다.
	var other := [Vector3(-2, 0, -7.0 + 3.0)]
	player.global_position = Vector3(-2, 0, 4.0)
	player.crowd = func() -> Array:
		other[0] += Vector3(0, 0, 10.0 / 60.0)
		return [[7, other[0]]]
	steer(Vector2(0, -1))
	check(await until(func() -> bool: return not hits.is_empty(), 2.0) and player._flung, "제트부츠로 마주 달려와 부딪치면 날아간다")
	steer(Vector2.ZERO)
	check(not hits.is_empty() and hits[0][0] == 7 and hits[0][1].z < -5.0 and player.velocity.z > 5.0, "서로 반대쪽으로 날아간다 %s" % [hits])
	player.crowd = func() -> Array: return []
	check(await until(func() -> bool: return player.position.y == 0.0 and not player._flung, 5.0), "떨어지면 다시 걷는다")
	player.crowd = before
	player.crashed.disconnect(note)
	Game.levels.speed = 0


## 꾸미기 창에서 고르면 바로 갈아입고, 닫으면 이 컴퓨터에 저장한다.
func _check_looks() -> void:
	for field: String in Looks.SHAPES:
		# 가방을 숨기는 단추에는 지금 가방의 그림을 쓴다.
		for shape: Array in Looks.SHAPES[field] if field != "bag" else []:
			check(shape[0].is_empty() or ResourceLoader.exists("res://assets/icons/look_%s.png" % shape[0]), "%s의 그림" % shape[1])
	Net.set_style(Looks.FIRST)
	await press("menu_looks")
	var window: LooksWindow = main.hud.looks
	check(window.visible and main.player.frozen, "숫자 5로 꾸미기 창을 연다")
	for tab in LooksWindow.TABS.size():
		window._tabs[tab].pressed.emit()
		var field: String = LooksWindow.TABS[tab][1]
		var last := Looks.count(field) - 1
		(window._options.get_child(0).get_child(last) as Button).pressed.emit()
		same([Net.profile.style[field], main.player.avatar.style[field], window._avatar.style[field]], [last, last, last], "%s을(를) 고르면 바로 갈아입는다" % LooksWindow.TABS[tab][0])
	for i in 40:
		window._wear(Looks.random())
		var avatar: Avatar = main.player.avatar
		check(avatar._top > 1.2 and avatar.style == Net.profile.style, "아무렇게나 입어도 잘 맞는다 %s" % avatar.style)
	# 왕관은 어떤 모자보다도 위에 뜬다.
	for hat in Looks.count("hat"):
		Net.set_style(Looks.clean({"hat": hat, "hair": 4}))
		var avatar: Avatar = main.player.avatar
		avatar.crown(true)
		await wait(0.05)
		var crown := avatar._crown.global_transform * avatar._crown.mesh.get_aabb()
		var highest := 0.0
		for part: MeshInstance3D in avatar._head.get_children():
			highest = maxf(highest, (part.global_transform * part.mesh.get_aabb()).end.y)
		check(crown.position.y > highest - 0.02, "왕관이 %s에 가려지지 않는다(%.2f, %.2f)" % [Looks.SHAPES.hat[hat][1], crown.position.y, highest])
		avatar.crown(false)
	await press("back")
	check(not window.visible, "창을 닫는다")
	same(Looks.clean({"hat": 99, "face": "x", "skin": 2.0}), Looks.FIRST.merged({"skin": 2}, true), "잘못된 모습은 처음 모습으로 고친다")


func _check_poking() -> void:
	Game.levels.card = 0
	var shop: Shop = main.shop
	for toy in shop.toys:
		check(Shop.bounds(0).has_point(Vector2(toy.node.position.x, toy.node.position.z)), "%s에 다가갈 수 있다" % toy.kind)
	var index := shop.toys.find_custom(func(toy: Dictionary) -> bool: return toy.kind == "planter")
	var planter: Node3D = shop.toys[index].node
	main.player.global_position = Vector3(planter.position.x, 0, planter.position.z + 2.3)
	look_at_point(planter.position)
	main.turn_view(main.look_yaw, -0.42)
	await wait(0.1)
	check(main._aims_toy(), "화분을 바라본다")
	shop.toys[index].rest = 0.0
	Game.coins = 0
	Game.money = 0.0
	await click()
	check(Game.money == Game.tip_stars() and Game.coins == 0 and planter.scale != Vector3.ONE, "소품을 클릭하면 말랑하게 눌리고 숨은 스타가 나온다")
	await press("interact")
	same(Game.money, Game.tip_stars(), "스타는 한동안 다시 나오지 않는다")
	await wait(1.5)
	check(planter.scale.is_equal_approx(Vector3.ONE), "원래 모양으로 돌아온다")
	Game.money = 0.0
	main.turn_view(main.look_yaw + PI, 0.3)
	await wait(0.1)
	check(not main._aims_toy(), "아무것도 없는 곳은 건드리지 못한다")

	await stand_at("counter")
	look_at_point(main.counter_show.to_global(CounterShow.KEEPER + Vector3(0, 1.0, 0)))
	await wait(0.1)
	main.counter_show._talk_wait = 0.0
	await press("interact")
	check((KeeperTalk.LINES[0][5] as Array).has(main.counter_show._said) and main.counter_show._joy > 0.0, "점원을 건드리면 한마디 한다")


func _check_away() -> void:
	Game.reset()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Game.to_dict()))
	saved.saved_at = Time.get_unix_time_from_system()
	Game.from_dict(saved)
	same(Game.away, 0.0, "방금 저장한 가게는 비운 적이 없다")
	saved.saved_at -= 1800.0
	Game.from_dict(saved)
	check(absf(Game.away - 1800.0) < 5.0, "비운 시간을 센다(%s)" % Game.away)
	same([Game.take_away_income(), Game.money, Game.away], [0.0, 0.0, 0.0], "점원이 없으면 벌지 못한다")
	saved.levels.claw_clerk = 1.0
	Game.from_dict(saved)
	var half := Game.take_away_income()
	check(half > 0.0 and Game.money == half, "점원이 비운 동안 번다(%s)" % half)
	saved.levels.push_clerk = 1.0
	saved.saved_at -= 1e6
	Game.from_dict(saved)
	same(Game.away, Data.AWAY_MOST, "아무리 오래 비워도 한도까지만 센다")
	check(absf(Game.take_away_income() / half - 4.0) < 0.5, "점원이 많고 오래 비울수록 많이 번다")
	same(Game.take_away_income(), 0.0, "한 번만 받는다")
	saved.erase("saved_at")
	Game.from_dict(saved)
	same(Game.away, 0.0, "예전 저장 파일은 비운 시간을 세지 않는다")
	Game.away = 1800.0
	var before := Game.money
	main.start_game()
	await wait(3.6)
	check(Game.money > before, "이어서 하면 비운 동안 번 스타를 받는다")
	Game.reset()
	main.build_world()


func _check_jackpot() -> void:
	Game.reset()
	var show: ExchangeShow = main.exchange_show
	await stand_at("exchange")
	var coins: Array[int] = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
	show.begin(1000, [main._hands.bill_place(0)] as Array[Transform3D], coins)
	Game.coins = 20
	show.finish(20, 10)
	same(show.flying, 20, "덤까지 손으로 날아온다")
	await wait(1.4)
	check(show._coins.size() > 20, "덤이 접시에 쏟아진다(%d)" % show._coins.size())
	check(await until(func() -> bool: return show.flying == 0 and show._coins.is_empty(), 8.0), "덤까지 모두 챙긴다")
	await wait(0.1)
	same([main._hands._credits, show._unsent], [20, 0], "남는 크레딧이 없다")


func _check_halo() -> void:
	var node := Toys.doll(Game.doll_of("claw", 0), 0.3)
	check(not node.has_node("Aura"), "흔한 인형은 빛나지 않는다")
	for grade in range(1, Data.GRADES.size()):
		Toys.set_doll(node, Game.doll_of("claw", grade))
		same(node.has_node("Aura"), grade >= Toys.AURA_GRADE, "%s 등급의 후광" % Data.GRADES[grade])
	Toys.set_doll(node, Data.shiny(Game.doll_of("claw", 6)))
	same([node.has_node("Aura"), node.has_node("Twinkle")], [false, true], "반짝이 인형은 스스로 빛난다")
	node.free()


func _check_streak() -> void:
	await stand_at("claw")
	await click()
	await wait(0.4)
	var claw: Machine = main.current
	for i in 5:
		claw._attempt_wins = 0
		claw.release(0)
		claw.release(1)
		claw.finish_attempt()
	same(claw.streak, 5, "이어서 뽑은 횟수를 센다")
	claw._attempt_wins = 0
	claw.finish_attempt()
	claw.release(0)
	claw.finish_attempt()
	same(claw.streak, 1, "놓치면 처음부터 다시 센다")
	await press("back")
	Game.trays.clear()


## 모든 가게의 소품을 건드려도 재롱이 끝나면 제자리로 돌아오고 남는 것이 없다.
func _check_pokes() -> void:
	for shop_level in Data.SHOPS.size():
		Game.reset()
		Game.levels.shop = shop_level
		main.build_world()
		await wait(0.1)
		var shop: Shop = main.shop
		var before := shop.get_child_count()
		var places := shop.toys.map(func(toy: Dictionary) -> Transform3D: return (toy.node as Node3D).transform)
		for turn in 2:
			for i in shop.toys.size():
				shop.poke(i)
			await wait(0.3)
		if shop.toys.any(func(toy: Dictionary) -> bool: return toy.kind == "dance_machine"):
			check(shop.has_node("Disco"), "춤 기계를 건드리면 색색의 불빛이 돈다")
		var rocket := shop.toys.find_custom(func(toy: Dictionary) -> bool: return toy.kind == "rocket")
		if rocket >= 0:
			var pad: Vector3 = places[rocket].origin
			main.player.global_position = Vector3(pad.x - 1.6, 0, pad.z + 3.2)
			Input.action_press("up")
			main.turn_view(atan2(-(pad.x - main.player.global_position.x), -(pad.z - main.player.global_position.z)), 0.1)
			await wait(1.2)
			Input.action_release("up")
			var eye: Vector3 = main.player.global_position + Vector3(0, 1.5, 0)
			same(shop.aimed_toy(eye, (places[rocket].origin + Vector3(0, 2.5, 0) - eye).normalized()), rocket, "로켓에 손이 닿는다")
		check(await until(func() -> bool: return shop.get_child_count() == before, 9.0), "%s: 재롱이 끝나면 치운다" % Data.SHOPS[shop_level])
		check(await until(func() -> bool: return range(shop.toys.size()).all(func(i: int) -> bool: return (shop.toys[i].node as Node3D).transform.is_equal_approx(places[i])), 10.0), "%s: 소품이 제자리로 돌아온다" % Data.SHOPS[shop_level])
	Game.reset()
	main.build_world()


func _check_bought() -> void:
	for info in Data.UPGRADES:
		for key: String in main._improved_by(info.id):
			check(main.stations.has(key) or key == Turtle.TRAY, "%s 업그레이드의 자리 %s" % [info.id, key])
	var pictures := func() -> int: return main.world.get_children().filter(func(node: Node) -> bool: return node is Sprite3D).size()
	await press("menu_upgrade")
	check(main.hud.upgrades.visible, "업그레이드 창을 연다")
	Game.upgraded.emit("claw_h")
	Game.upgraded.emit("claw_h")
	Game.upgraded.emit("price")
	await wait(0.5)
	same([main._bought.size(), pictures.call()], [2, 0], "창을 연 동안에는 기다린다")
	await press("menu_upgrade")
	check(await until(func() -> bool: return pictures.call() == 2, 1.0), "창을 닫으면 기계와 판매대에서 그림이 튀어 오른다")
	check(await until(func() -> bool: return pictures.call() == 0, 4.0) and main._bought.is_empty(), "그림이 사라진다")


func _check_gift() -> void:
	check(not Data.is_shiny(Data.GIFT) and Data.plain(Data.GIFT) == Data.GIFT and Data.shape(Data.GIFT) == "gift", "선물 상자의 번호")
	Game.total_sold = 0
	Game.events_enabled = true
	check(range(200).all(func(_i: int) -> bool: return Game.stock_doll("claw", [], 10) != Data.GIFT), "첫 판매를 하기 전에는 선물 상자가 없다")
	Game.total_sold = 1
	var boxes := range(3000).filter(func(_i: int) -> bool: return Game.stock_doll("claw", [], 10) == Data.GIFT).size()
	check(boxes > 160 and boxes < 330, "가끔 선물 상자가 섞인다(%d/3000)" % boxes)
	check(range(200).all(func(_i: int) -> bool: return Game.stock_doll("claw", [Data.GIFT], 10) != Data.GIFT), "한 기계에 하나만 들어 있다")
	var total := [0.0, 0.0]
	for i in 600:
		var doll := Game.open_gift("claw")
		check(doll < Data.GIFT and Data.DOLLS[doll].kind == "claw" and Data.DOLLS[doll].grade <= Data.top_grade(Game.level("shop")), "상자에는 그 기계의 인형이 들어 있다")
		total[0] += Data.worth(doll)
		total[1] += Data.worth(Game.roll_doll("claw"))
	check(total[0] > total[1] * 1.15, "상자에는 더 귀한 인형이 들어 있다(%.0f, %.0f)" % total)
	Game.events_enabled = false
	Game.bag.clear()
	for kind: String in ["claw", "push", "clip", "gun", "hoop"]:
		if not main.machines.has(kind):
			continue
		var machine: Machine = main.machines[kind]
		Game.trays.clear()
		var won: Array = []
		var note := func(doll: int, boxed: bool) -> void: won.append([doll, boxed])
		machine.won.connect(note)
		var before := Game.total_dolls
		machine.release(Data.GIFT)
		machine.won.disconnect(note)
		check(won.size() == 1 and won[0][1] and won[0][0] < Data.GIFT, "%s에서 뽑은 상자가 열린다" % kind)
		same([Game.total_dolls, Game.tray(kind)], [before + 1, [won[0][0]]], "%s의 상자에서 나온 인형이 앞에 놓인다" % kind)
		machine.finish_attempt()
	main.showcase.clear()
	main.showcase.offer(0, false, true)
	check(await until(func() -> bool: return main.showcase._busy, 0.5), "흔한 인형이라도 상자가 열리는 모습을 보여 준다")
	check(await until(func() -> bool: return not main.showcase._busy, 6.0), "다 보여 주면 사라진다")
	Game.trays.clear()


func _check_hiding() -> void:
	Game.bag.clear()
	Game.collected.fill(1)
	Game.total_sold = 1
	var missing := Game.doll_of("claw", 1)
	Game.collected[missing] = 0
	Game.hider_wait = 0.0
	Game.events_enabled = true
	Game._run_visitors(0.01)
	Game.events_enabled = false
	same([Data.plain(Game.hider.get("doll", 0)), Game.hider_wait], [missing, Data.HIDE_TIME], "도감에 없는 인형이 숨는다")
	for i in 30:
		Game.collected.fill(1)
		Game.send_hider()
		check(is_instance_valid(main.hidden) and main.hidden.id == Game.hider.id, "인형이 소품 뒤에 숨는다")
	var saved := Game.to_dict()
	var hider := Game.hider.duplicate()
	Game.from_dict(JSON.parse_string(JSON.stringify(saved)))
	same([Game.hider.id, Game.hider.doll, snappedf(Game.hider.spot, 0.0001)], [hider.id, hider.doll, snappedf(hider.spot, 0.0001)], "숨은 인형도 저장한다")
	Game.collected.fill(0)
	await wait(0.1)
	var hidden: HiddenDoll = main.hidden
	var spot := hidden._spot.get_center()
	main.player.global_position = Vector3(clampf(spot.x, -13.0, 13.0), 0, clampf(spot.z, -3.0, 4.0))
	look_at_point(spot)
	main.turn_view(main.look_yaw + 1.2, 0.0)
	await wait(0.1)
	check(not main._aims_hidden(), "다른 곳을 보면 찾지 못한다")
	var far := flat(spot - main.player.global_position).length()
	look_at_point(spot)
	main.turn_view(main.look_yaw, atan2(spot.y - 1.6, far))
	await wait(0.1)
	check(main._aims_hidden(), "숨은 소품을 바라본다")
	var before := Game.total_dolls
	await click()
	same([Game.hider.is_empty(), Game.total_dolls - before, Game.bag, Game.knows("hider")], [true, 1, [int(hider.doll)], true], "찾은 인형은 가방에 들어온다")
	check(Game.find_hider(int(hider.id)) == -1, "한 번만 찾을 수 있다")
	await wait(1.6)
	check(not is_instance_valid(hidden), "찾은 인형은 품에 안긴다")
	Game.send_hider()
	Net.find(int(Game.hider.id))
	same([Game.bag.size(), Game.tray("claw").size()], [1, 1], "가방이 꽉 차면 인형 뽑기 앞에 놓는다")
	Game.send_hider()
	await wait(0.1)
	hidden = main.hidden
	Game._end_hider()
	await wait(0.6)
	check(not is_instance_valid(hidden) and Game.hider_wait >= Data.HIDE_REST.x, "찾지 못하면 사라진다")
	Game.trays.clear()
	Game.bag.clear()


func _check_fever_shop() -> void:
	Game.coins = 0
	Game.start_fever()
	await wait(0.6)
	check(main.hud._fever.visible and FeverLights._fever == 1.0, "피버 타임을 화면과 기계의 불빛으로 보여 준다")
	same([main.hud._fever_perks.visible, main.hud._fever_perks.text], [true, "크레딧 무한, 속도 증가"], "처음에는 효과를 알려 준다")
	same(Sfx._tune, "fever", "피버 타임의 음악")
	await stand_at("claw")
	await click()
	await wait(0.6)
	check(main.current != null, "크레딧이 없어도 기계를 할 수 있다")
	main.current.input_fire = true
	await wait(0.2)
	same(main.current.attempts > 0 and Game.coins == 0, true, "피버 타임에는 공짜로 뽑는다")
	await press("back")
	same(main.hud._fever_label.text, "피버 타임!", "피버 타임을 알린다")
	Game.fever_left = 2.5
	await wait(0.1)
	same(main.hud._fever_label.text, "3", "끝나기 직전에는 남은 시간을 센다")
	for i in 7:
		main.hud.toast("알림 %d" % i, Color.WHITE)
	same(main.hud._toasts.get_child_count(), Hud.TOASTS, "알림이 화면을 덮지 않는다")
	main.hud._machine_card.visible = true
	main.hud.toast("알림", Color.WHITE)
	same(main.hud._toasts.get_child_count(), Hud.TOASTS_PLAYING, "기계를 조작하는 동안에는 알림을 더 적게 보여 준다")
	main.hud._machine_card.visible = false
	main.hud._toasts.get_children().map(func(card: Node) -> void: card.free())
	Game.fever_left = 0.05
	await wait(0.8)
	check(not main.hud._fever.visible and not Game.in_fever(), "피버 타임이 끝난다")
	same(main.hud._toasts.get_child_count(), 0, "끝날 때는 알리지 않는다")
	same(Sfx._tune, "alley", "가게 음악으로 돌아온다")
	Game.start_fever()
	await wait(0.1)
	same([main.hud._fever.visible, main.hud._fever_perks.visible], [true, false], "다음부터는 효과를 다시 알려 주지 않는다")
	Game.fever_left = 0.01
	await wait(0.1)
	var tunes: Array[String] = Data.SHOP_MUSIC + (["fever"] as Array[String])
	check(tunes.all(func(tune: String) -> bool: return ResourceLoader.exists(Sfx.A + "music_%s.ogg" % tune)), "가게마다 음악이 있다")
	for shop in Data.SHOPS.size():
		Sfx.play_music(Data.SHOP_MUSIC[shop])
		var stream: AudioStreamOggVorbis = Sfx._tunes[Data.SHOP_MUSIC[shop]].stream
		check(stream.loop and stream.get_length() > 25.0, "%s의 음악이 끊임없이 흐른다" % Data.SHOPS[shop])
	await wait(2.0)
	same(Sfx._tunes.values().filter(func(player: AudioStreamPlayer) -> bool: return not player.stream_paused).size(), 1, "한 번에 한 곡만 흐른다")
	Sfx.play_music("alley")


# ------------------------------------------------------------------ 제목 화면의 단추와 기계 시험장
func _test_trials() -> void:
	Game.money = 321.0
	Game.total_dolls = 5
	Game.save_game()
	await open_game()
	same(Sfx._tune, "title", "제목 화면의 음악")
	await press("back")
	check(main.hud.settings.visible and main.mode == main.Mode.TITLE, "제목 화면에서 Esc로 설정을 연다")
	await press("back")
	check(not main.hud.settings.visible and main.mode == main.Mode.TITLE, "다시 누르면 닫는다")
	main.start_game()
	await wait(0.5)
	main.hud.open_settings()
	main.hud.settings.title_requested.emit()
	check(await until(func() -> bool: return main.mode == main.Mode.TITLE and main.hud.title_open(), 3.0), "설정에서 타이틀로 돌아간다")
	await wait(1.0)
	main.hud.trial_pressed.emit()
	check(await until(func() -> bool: return Game.practicing and main.mode == main.Mode.WALK, 4.0), "기계 시험장에 들어간다")
	await wait(1.0)
	same(main.machines.keys(), _trial_keys(), "시험할 기계와 가게의 모든 기계가 있다")
	check(_apart(main.stations.values()), "기계와 설비가 서로 겹치지 않는다")
	for kind in Data.KINDS:
		await stand_at(kind)
		await click()
		same([main.current, main.current != null and main.current.pay()], [main.machines[kind], true], "시험장에서 %s도 크레딧 없이 한다" % Data.MACHINES[kind].name)
		await press("back")
	for kind: String in TrialMachine.KINDS:
		await stand_at(kind)
		await click()
		var machine: TrialMachine = main.machines[kind]
		same(main.current, machine, "%s 앞에 앉는다" % kind)
		machine.input_fire = true
		check(await until(func() -> bool: return machine.playing, 1.0), "%s 시작" % kind)
		# 아무렇게나 눌러도 멈추거나 오류가 나지 않는다.
		main.set_physics_process(false)
		for i in 60 * 6:
			machine.input_move = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2.ZERO][randi() % 5] if i % 9 == 0 else machine.input_move
			machine.input_fire = randf() < 0.12
			await get_tree().physics_frame
		main.set_physics_process(true)
		machine.clear_input()
		await press("back")
		check(main.current == null, "%s에서 나온다" % kind)
	await _test_fight()
	same(Game.coins, 0, "시험장에서는 크레딧을 쓰지 않는다")
	await _test_trial_tools()
	Game.save_game()
	main.hud.settings.title_requested.emit()
	check(await until(func() -> bool: return not Game.practicing and main.hud.title_open(), 4.0), "제목 화면으로 돌아온다")
	await wait(0.5)
	same([Game.money, Game.total_dolls, main.machines.keys()], [321.0, 5, ["claw"]], "하던 가게는 그대로다")


func _trial_keys() -> Array:
	return Array(TrialMachine.KINDS + Data.KINDS)


## 설비들이 바닥에서 차지하는 자리가 서로 겹치지 않는지.
func _apart(stations: Array) -> bool:
	var areas := stations.map(func(station: Station) -> Rect2:
		var size: Vector2 = main.MACHINE_SIZE if main.machines.has(station.kind) else Vector2(1.4, 0.9)
		if absf(station.global_basis.x.x) < 0.5:
			size = Vector2(size.y, size.x)
		return Rect2(Vector2(station.position.x, station.position.z) - size / 2.0, size))
	for i in areas.size():
		for k in i:
			if (areas[i] as Rect2).intersects(areas[k]):
				return false
	return true


## 격투 기계: 어떤 기술을 어떻게 막으면 어떤 기술이 딜레이 캐치로 들어가는지 하나하나 해 본다.
func _test_fight() -> void:
	await stand_at("fight")
	await click()
	var trial: FightTrial = main.machines.fight
	main.set_physics_process(false)
	var me := trial.fighters[0]
	var foe := trial.fighters[1]
	trial.playing = false
	# 앞에 앉으면 누르지 않아도 READY, FIGHT와 함께 시작하고, 끝나면 이어서 다음 판을 한다. 이기면 미리 보여 준 인형을 받는다.
	check(await until(func() -> bool: return trial.playing and trial._call.visible and trial._call.text == "READY", 1.0), "앉으면 저절로 시작한다")
	check(await until(func() -> bool: return trial._call.text == "FIGHT" and trial._fighting(), 2.0), "FIGHT와 함께 싸움이 시작된다")
	var gift: int = Data.dolls_of("claw")[trial.prize]
	same(range(8).filter(func(i: int) -> bool: return trial._gifts[i].visible), [trial.prize], "걸린 인형을 보여 준다")
	var had: int = Game.collected[gift]
	foe.hp = 0.0
	check(await until(func() -> bool: return not trial.playing, 4.0), "판이 끝난다")
	same(Game.collected[gift] - had, 3, "한 대도 맞지 않고 이기면 걸려 있던 인형이 3개 나온다")
	check(Data.dolls_of("claw")[trial.prize] != gift, "다음 판에는 다른 인형을 건다")
	check(await until(func() -> bool: return trial.playing, 4.0), "끝나면 저절로 다음 판을 시작한다")
	var ways := {"high": Vector2.UP, "mid": Vector2.RIGHT, "low": Vector2.LEFT}
	var names := {"high": "상단", "mid": "중단", "low": "하단"}
	# 상대가 이 기술을 쓰고 나는 서거나 앉아 있다. 마지막은 그 뒤에 확정으로 들어가는 기술이고, null이면 맞는다.
	for rule: Array in [["high", false, ["high"]], ["mid", false, ["high", "mid", "low"]], ["low", false, null],
			["high", true, ["high", "mid", "low"]], ["mid", true, null], ["low", true, ["high", "mid", "low"]]]:
		var sure := []
		var what := "%s %s" % [names[rule[0]], "앉기" if rule[1] else "대기"]
		for answer: String in ways:
			trial.playing = true
			trial.clock = 2.0
			trial._begin()
			trial._think = 99.0
			trial._start(foe, rule[0])
			trial.input_move = Vector2.DOWN if rule[1] else Vector2.ZERO
			check(await until(func() -> bool: return foe.act == "open" or me.hp < trial.HEALTH, 1.0), "%s: 기술이 닿는다" % what)
			same(me.hp < trial.HEALTH, rule[2] == null, "%s: 맞는지" % what)
			if rule[2] == null:
				break
			# 막고 굳은 동안 눌러도 풀리는 순간 나간다.
			await wait(0.2)
			trial.input_move = ways[answer]
			check(await until(func() -> bool: return me.act == answer, 1.0), "%s: %s을 누른다" % [what, answer])
			trial.input_move = Vector2.ZERO
			await until(func() -> bool: return me.done, 1.0)
			if foe.hp < trial.HEALTH:
				sure.append(answer)
		if rule[2] != null:
			same(sure, rule[2], "%s: 딜레이 캐치" % what)
	# 상대도 같은 규칙으로 되받아친다. 내 상단이 막히면 상대의 상단만 막을 수 없다.
	for answer: String in ways:
		trial.clock = 2.0
		trial._begin()
		trial._think = 99.0
		trial._start(me, "high")
		trial._ducks = false
		await until(func() -> bool: return me.act == "open", 1.0)
		trial._judged = true
		trial._ask(foe, answer)
		trial.input_move = Vector2.DOWN if answer == "low" else Vector2.ZERO
		await until(func() -> bool: return foe.act == answer and foe.done or foe.act == "open", 1.5)
		same(me.hp < trial.HEALTH, answer == "high", "내 상단을 막은 상대의 %s" % names[answer])
	# 중단을 카운터로 맞히면 상대가 무너지고, 세 기술이 모두 이어서 들어간다. 그냥 맞히면 무너지지 않는다.
	for answer: String in ways:
		trial.clock = 2.0
		trial._begin()
		trial._think = 99.0
		trial._start(foe, "low", 0.5)
		trial._start(me, "mid")
		check(await until(func() -> bool: return foe.act == "crumple", 1.0), "중단 카운터: 상대가 무너진다")
		check(trial._counter.get_meta("left") > 0.0, "카운터로 맞히면 그 자리에 알려 준다")
		var left: float = foe.hp
		trial.input_move = ways[answer]
		await wait(0.1)
		trial.input_move = Vector2.ZERO
		check(await until(func() -> bool: return me.act == answer and me.age < 0.1 and not me.done, 2.0), "중단 카운터: 미리 누른 %s이 나간다" % names[answer])
		await until(func() -> bool: return me.done, 1.0)
		same([foe.hp < left, foe.act], [true, "air"], "중단 카운터 뒤의 %s" % names[answer])
	# 상단으로 띄우면 중단과 하단이 이어서 들어간다. 맞자마자 누르든 떨어지기 직전에 누르든 된다.
	for late: float in [0.05, 0.46]:
		trial.clock = 2.0
		trial._begin()
		trial._think = 99.0
		trial._counter.set_meta("left", 0.0)
		foe.merge({"act": "open", "left": 0.6}, true)
		for move: String in ["high", "mid", "low"]:
			trial.input_move = ways[move]
			await until(func() -> bool: return me.act == move and me.done, 1.5)
			trial.input_move = Vector2.ZERO
			await wait(late)
		same(foe.hits, 3, "상단, 중단, 하단이 이어진다(%.2f초 뒤에 누를 때)" % late)
		check(not trial._counter.visible, "카운터가 아니면 글자가 없다")
	trial.clock = 2.0
	trial._begin()
	trial._think = 99.0
	trial._start(me, "mid")
	trial._ducks = true
	await until(func() -> bool: return me.done, 1.0)
	same([foe.act, foe.hp < trial.HEALTH], ["hurt", true], "앉은 상대를 그냥 맞힌 중단")
	# 하단은 그냥 맞혀도 넘어뜨린다.
	for one: Dictionary in [me, foe]:
		var other := foe if one == me else me
		trial.clock = 2.0
		trial._begin()
		trial._think = 99.0
		trial._start(one, "low")
		trial._ducks = false
		check(await until(func() -> bool: return other.act == "down", 1.5) and not FightTrial._free(one), "하단에 맞으면 넘어진다")
	# 벽꽝과 레이지를 상대는 처음부터 쓰고, 나는 업그레이드를 산 뒤부터 쓴다.
	for bought: bool in [false, true]:
		if bought:
			trial.playing = false
			check(Game.buy("fight_wall") and Game.buy("fight_rage"), "시험장에서 벽꽝과 레이지를 산다")
			trial.playing = true
		for victim: Dictionary in [me, foe]:
			trial.clock = 2.0
			trial._begin()
			trial._think = 99.0
			var side := -1.0 if victim == me else 1.0
			victim.merge({"act": "air", "x": side * 0.8, "y": 0.3, "rise": 1.0, "push": side * 2.4}, true)
			await until(func() -> bool: return victim.walled or victim.act == "down", 2.0)
			same(victim.walled, bought or victim == me, "벽꽝(%s, %s)" % ["산 뒤" if bought else "사기 전", "나" if victim == me else "상대"])
		for mine: bool in [true, false]:
			trial.clock = 2.0
			trial._begin()
			trial._think = 99.0
			var one := me if mine else foe
			var other := foe if mine else me
			one.hp = trial.HEALTH * 0.2
			trial._start(one, "mid" if mine else "low")
			trial._ducks = true
			await until(func() -> bool: return one.done, 1.0)
			same(roundi(trial.HEALTH - other.hp), (25 if bought else 22) if mine else 17, "레이지(%s, %s)" % ["산 뒤" if bought else "사기 전", "나" if mine else "상대"])
	# 귀한 인형이 걸릴수록 상대가 강하다: 가만히 있는 나를 더 많이 때리고, 내 기술을 더 잘 막는다.
	var lasted := []
	for stage: int in [0, 7]:
		trial.prize = stage
		trial.clock = 2.0
		trial._begin()
		trial.playing = true
		await until(func() -> bool: return me.hp <= 0.0 or trial.clock > 40.0, 42.0)
		lasted.append(me.hp / trial.HEALTH if me.hp > 0.0 else trial.clock / 1000.0)
		var read := 0
		for i in 60:
			trial._last = ""
			foe.act = ""
			trial._start(me, "low")
			read += int(trial._ducks)
		lasted.append(read)
	check(lasted[2] < lasted[0] and lasted[3] > lasted[1] + 30, "8단계는 1단계보다 강하다: %s" % [lasted])
	trial.playing = false
	main.set_physics_process(true)
	await press("back")


## 시험 도구: 업그레이드와 도감을 한꺼번에 채우고 비우며 여러 지역을 둘러본다.
func _test_trial_tools() -> void:
	var tools: TrialWindow = main.hud.trials
	var levels_of := func() -> Array: return Data.UPGRADES.filter(func(item: Dictionary) -> bool: return item.id != "shop").map(func(item: Dictionary) -> int: return Game.level(item.id))
	var most := Data.UPGRADES.filter(func(item: Dictionary) -> bool: return item.id != "shop").map(func(item: Dictionary) -> int: return int(item.max))
	await press("menu_together")
	check(tools.visible and not main.hud.together.visible, "시험장에서는 4번이 시험 도구다")
	tools.dolls_asked.emit()
	same(Game.album_progress(), 1.0, "모든 인형 수집")
	check(not tools.visible, "고르면 창이 닫힌다")
	tools.upgrades_asked.emit(true)
	check(await until(func() -> bool: return levels_of.call() == most and main.turtle != null, 4.0), "모든 업그레이드")
	same(main.machines.keys(), _trial_keys(), "업그레이드해도 시험장에 그대로 있다")
	await wait(1.6)
	tools.place_asked.emit(6)
	check(await until(func() -> bool: return Game.level("shop") == 6 and main.machines.size() == Data.KINDS.size() * 2, 4.0), "우주로 가면 기계가 두 대씩 있다")
	check(Game.is_locked("fight_wall") and Game.is_locked("fight_rage"), "격투 기계가 없는 곳에서는 그 업그레이드가 나오지 않는다")
	same(levels_of.call(), most, "옮겨도 업그레이드는 그대로다")
	await wait(1.6)
	await press("menu_upgrade")
	check(main.hud.upgrades.visible, "시험장에서도 업그레이드 창을 연다")
	main.hud.close_windows()
	tools.upgrades_asked.emit(false)
	check(await until(func() -> bool: return levels_of.call().max() == 0 and main.machines.size() == Data.KINDS.size() and main.turtle == null, 4.0), "모든 업그레이드 해제")
	var total := 0.0
	for info in Data.UPGRADES:
		for step in int(info.max):
			total += Data.upgrade_cost(info.id, step) if info.id != "shop" else 0.0
	check(Game.money >= total, "시험장에서는 모든 업그레이드를 살 만큼 스타가 있다(%s / %s)" % [Data.short(Game.money), Data.short(total)])
	same(Game.level("shop"), 6, "해제해도 있던 지역에 그대로 있다")
	await wait(1.6)
	tools.place_asked.emit(Game.TRIAL_ROOM)
	check(await until(func() -> bool: return Game.in_trial_room() and main.machines.keys() == _trial_keys(), 4.0), "시험장으로 돌아온다")
	await wait(1.6)


# ------------------------------------------------------------------ 오래 놀기
## 모든 사건을 켜 둔 채 가게를 옮겨 가며 로봇이 이것저것 해 본다. 오류가 나거나 셈이 어긋나지 않는지 본다.
func _test_soak() -> void:
	await open_game()
	main.start_game()
	Game.events_enabled = true
	Game.total_sold = 1
	Game.order_wait = 3.0
	Game.hider_wait = 4.0
	for shop in Data.SHOPS.size():
		if shop > 0:
			# 모든 일이 벌어지는 도중에 옮겨도 새 가게가 다 만들어져야 한다.
			Game.call_customer()
			Game.send_hider()
			Game.bring_luck()
			Game.start_fever()
			Game.money = Game.cost("shop")
			await move_shop()
			await wait(1.0)
			check(main.shop.is_inside_tree() and main.stations.has("drawer") and Data.KINDS.all(func(kind: String) -> bool: return main.machines.has(kind) == Game.has_machine(kind)) and is_instance_valid(main.player), "%s의 설비가 모두 있다" % Data.SHOPS[shop])
			check(not is_instance_valid(main.hidden) or main.hidden.is_inside_tree(), "숨은 인형이 새 가게에 숨는다")
			check(main.machines.keys().all(func(key: String) -> bool: return (main.machines[key] as Machine).is_inside_tree()), "기계가 모두 제자리에 있다")
		Game.lucky_wait = 2.0
		Game.money = floorf(pow(40.0, shop + 1.0))
		for i in 14:
			var goods := Data.UPGRADES.filter(func(item: Dictionary) -> bool: return item.id != "shop" and Game.can_buy(item.id))
			if goods.is_empty():
				break
			Game.buy(goods.pick_random().id)
		var kinds: Array = Data.KINDS.filter(Game.has_machine)
		for turn in 2:
			await _soak_play(kinds[-1 - turn % kinds.size()])
			await _soak_chores()
			_check_books("%s %d번째" % [Data.SHOPS[shop], turn + 1])
		# 떨어지던 인형은 가게를 다시 만들 때 뽑은 것으로 치므로, 다 나온 뒤에 견준다.
		await until(func() -> bool: return main.machines.values().all(func(machine: Machine) -> bool: return machine._dropping().is_empty()), 5.0)
		Game.save_game()
		var before := [Game.total_dolls, Game.money, Game.bag.duplicate(), Game.levels.duplicate()]
		check(Game.load_game(), "저장을 불러온다")
		main.build_world()
		same([Game.total_dolls, Game.money, Game.bag, Game.levels], before, "저장하고 불러와도 그대로다")
		await wait(0.3)
	check(Game.total_dolls > 10 and Game.fevers > 0 and Game.orders_done >= 0, "인형 %d개, 피버 %d번, 주문 %d번" % [Game.total_dolls, Game.fevers, Game.orders_done])


func _soak_play(kind: String) -> void:
	await stand_at(kind)
	Game.coins += 100
	Game.heat = maxi(Game.heat, Game.heat_goal() - 2)
	main._interact()
	await wait(0.5)
	var machine: Machine = main.current
	check(machine != null, "%s 시작" % kind)
	if machine == null:
		return
	main.set_physics_process(false)
	var bot := MachineBot.new(machine)
	for i in 60 * 11:
		bot.drive(1.0 / 60.0)
		await get_tree().physics_frame
		if main.current == null:
			break
	main.set_physics_process(true)
	machine.clear_input()
	await press("back")


func _soak_chores() -> void:
	await stand_at("claw")
	await wait(0.4)
	Game.bill = 0
	Game.withdraw()
	await stand_at("exchange")
	await wait(0.6)
	await stand_at("counter")
	await wait(0.8)
	if not Game.hider.is_empty():
		Net.find(int(Game.hider.id))
	var toy: Dictionary = main.shop.toys.pick_random()
	main.shop.poke(main.shop.toys.find(toy))
	main.counter_show.poke()
	main.hud.open_upgrades()
	await wait(0.1)
	main.hud.open_album()
	main.hud.album.read(randi() % Data.PLAIN_DOLLS.size())
	await wait(0.1)
	main.hud.close_windows()
	await wait(0.1)


## 뽑은 수와 도감, 가방, 돈의 셈이 맞는지 본다.
func _check_books(when: String) -> void:
	var plain := 0
	for i in Data.PLAIN_DOLLS.size():
		plain += Game.collected[i]
	same(plain, Game.total_dolls, "%s: 도감의 합은 뽑은 인형 수와 같다" % when)
	check(Game.bag.size() <= Game.bag_size(), "%s: 가방이 넘치지 않는다" % when)
	check(is_finite(Game.money) and Game.money >= 0.0 and Game.money == floorf(Game.money), "%s: 스타는 정수다(%s)" % [when, Game.money])
	check(Game.coins >= 0 and Game.missions.size() == 3, "%s: 크레딧과 미션" % when)
	for key: String in main.machines:
		var machine: Machine = main.machines[key]
		check(machine.dolls_inside().size() <= machine.target_count() if machine.has_method("target_count") else true, "%s: %s 속 인형이 넘치지 않는다" % [when, key])
