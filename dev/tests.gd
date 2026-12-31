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

	# 탈것, 가방, 가게는 살 물건의 이름을 제목으로 쓰고 '운동화 → 스케이트' 같은 문구는 쓰지 않는다.
	same([Data.title("speed", 2), Data.title("speed", 5), Data.title("bag", 1), Data.title("shop", 1)], ["스케이트", "제트부츠", "에코백", "오락실"], "업그레이드 제목")
	same([Data.title("price", 0), Data.title("price", 1), Data.title("price", 9)], ["예쁜 가격표", "반짝 스티커", "세상에 하나뿐"], "판매 가격도 다음 단계의 이름을 쓴다")
	check(not UpgradeWindow.change_text(Data.upgrade("price"), 1, 2).contains("반짝 스티커"), "예쁜 가격표 → 반짝 스티커는 보여 주지 않는다")
	same(UpgradeWindow.change_text(Data.upgrade("speed"), 2, 3), "초속 4.8m → 초속 6.0m", "탈것은 효과만 보여 준다")
	same(UpgradeWindow.change_text(Data.upgrade("shop"), 1, 2), "", "가게는 이름만 보여 준다")
	same([Data.title("coin", 0), Data.title("bet", 0)], ["크레딧 가치", "더블로 가"], "바뀐 이름")
	for kind in Data.KINDS:
		same([Data.upgrade_cost(kind + "_add", 0), int(Data.upgrade(kind + "_add").max)], [10.0, 1], "%s 추가 설치는 10스타, 1대" % kind)
	same(Data.UPGRADES.filter(func(item: Dictionary) -> bool: return item.cat == "claw").slice(0, 2).map(func(item: Dictionary) -> String: return item.id), ["claw_aim", "claw_keep"], "인형 뽑기 탭의 순서")
	Game.money = 1e15
	check(not Game.can_buy("conveyor"), "가방을 다 사기 전에는 컨베이어를 살 수 없다")
	check(not Game.can_buy("card"), "화폐 업그레이드 전에는 신용카드를 살 수 없다")
	check(not Game.can_buy("claw_wait"), "점원이 없으면 쉬는 시간을 살 수 없다")
	check(not Game.can_buy("push_speed") and not Game.can_buy("push_clerk"), "문방구 전에는 밀어내기 업그레이드를 살 수 없다")
	for i in 5:
		check(Game.buy("bag"), "가방 %d단계" % (i + 1))
	check(not Game.buy("bag"), "끝까지 산 업그레이드는 더 살 수 없다")
	check(Game.can_buy("conveyor"), "가방을 다 사면 컨베이어가 열린다")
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
		# 새 기계가 들어와 옮겨 갈 무렵에 고용할 수 있는 값이다.
		var next := int(Data.MACHINES[kind].shop) + 1
		check(next >= Data.upgrade("shop").max or Data.upgrade_cost(kind + "_clerk", 0) < Data.upgrade_cost("shop", next), "%s 점원의 값" % kind)
	same([Data.upgrade("claw_aim").cost, Data.upgrade("claw_keep").cost], [5.0, 50.0], "집게 예상 위치 5, 포기하지 않는 집게 50")
	same(Data.upgrade_cost("claw_count", 0), 50.0, "기계 속 인형 수 50")
	same([Data.upgrade("price").max, Data.upgrade("conveyor").max], [10, 1], "판매 가격 10단계, 컨베이어 1단계")
	var price := Game.doll_price(0)
	Game.buy("shop")
	check(absf(Game.doll_price(0) - price * 2.0) < 0.001, "이전하면 판매 금액 2배")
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
	check(Game.has_machine("push") and not Game.has_machine("clip"), "문방구에서 밀어내기만 열린다")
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
	check(Game.missions[1].now == 0.0 and Game.missions.size() == 3, "끝난 자리에 새 미션이 온다")

	# 잠긴 업그레이드는 목록에 나오지 않는다.
	Game.reset()
	var shown := func(cat: String) -> Array: return UpgradeWindow.open_items(cat).map(func(item: Dictionary) -> String: return item.id)
	same(shown.call("move"), ["speed", "bag"], "가방을 다 사기 전에는 컨베이어를 숨긴다")
	same(shown.call("push"), [], "밀어내기 업그레이드를 숨긴다")
	check(shown.call("claw").has("claw_clerk") and not shown.call("claw").has("claw_wait"), "점원을 고용하기 전에는 쉬는 시간을 숨긴다")
	Game.levels.shop = 5
	# 추가 설치는 늘 보인다. 혼자서는 점원이 있어야 살 수 있고, 여럿이면 바로 살 수 있다.
	Game.money = 1e12
	for kind in Data.KINDS:
		var add := kind + "_add"
		check(shown.call(kind).has(add), "혼자여도 %s 추가 설치를 보여 준다" % kind)
		same([Game.missing(add), Game.can_buy(add), Game.buy(add)], [kind + "_clerk", false, false], "점원이 없으면 %s 추가 설치를 살 수 없다" % kind)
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
	same([card.change.text, card.lock.visible, card.buy.disabled], ["사격 점원 필요", true, true], "살 수 없는 까닭을 카드에 적는다")
	Game.levels.gun_clerk = 1
	window.show_category("gun")
	card = window._cards.gun_add
	same([card.change.text, card.lock.visible, card.buy.disabled], ["", false, false], "점원을 두면 조건을 지운다")
	window.free()
	Game.levels.gun_clerk = 0
	Game.money = 0.0
	Game.levels.shop = 0
	Game.levels.claw_clerk = 1
	check(shown.call("claw").has("claw_wait"), "점원을 고용하면 쉬는 시간이 나타난다")
	Game.levels.bag = 5
	Game.levels.shop = 1
	same(shown.call("move"), ["speed", "bag", "conveyor"], "조건을 채우면 컨베이어가 나타난다")
	same(shown.call("push"), ["push_speed", "push_force", "push_head", "push_slick", "push_lines", "push_clerk", "push_add"], "문방구에서 밀어내기 업그레이드가 나타난다")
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
	same(Game.money, 121.0, "정수로 바꾸고 추가 설치 비용 20을 돌려준다")
	same([Game.level("claw_count"), Game.level("push_lines"), Game.level("gun_lines")], [2, 2, 2], "인형 수는 기계마다 이어진다")
	same([Game.level("claw_wait"), Game.level("push_wait")], [4, 0], "대기시간은 산 자동 기계의 점원에게만 이어진다")
	same([Game.level("price"), Game.level("conveyor"), Game.level("claw_add")], [6, 1, 0], "판매 가격, 컨베이어, 추가 설치")
	check(Data.PRICE_MULT[6] >= 3.0, "판매 가격은 낮아지지 않는다")
	same(Game.tray("claw"), [0, 1, 2, 3], "추가 기계의 인형은 첫 기계로 옮긴다")
	same([Game.level("claw_clerk"), Game.level("push_clerk"), Game.levels.has("auto_claw")], [1, 0, false], "자동 기계는 점원이 된다")
	same(Game.machine_states.keys(), ["claw"], "배치가 달라진 기계는 새로 채운다")
	Game.from_dict({"version": 2, "levels": {}, "machines": {"clip": {"rows": [[[5, 0.3]]], "angles": [1.5]}}})
	check(Game.machine_states.clip.pins == [[5, 0.3]] and Game.machine_states.clip.angle == 1.5, "벌어진 빨래집게는 이어진다")
	# 밀어내기 한 줄이 5개이고 길 안내를 설정에서 끄던 파일
	Game.from_dict({"version": 3, "money": 1140.0, "total_sold": 97, "levels": {"shop": 1, "price": 3}, "settings": {"guide": false, "music": 0.3},
		"machines": {"claw": {"dolls": []}, "push": {"dolls": []}, "auto_push": {"dolls": []}}})
	same([Game.money, Game.level("price"), Game.settings.music], [1140.0, 3, 0.3], "3번 형식은 그대로 이어진다")
	same(Game.machine_states.keys(), ["claw"], "밀어내기만 새로 채운다")
	check(not Game.settings.has("guide"), "없어진 설정은 버린다")
	check(["atm", "exchange", "pickup", "counter", "claw", "push"].all(Game.knows) and not Game.knows("clip"), "해 본 일은 다시 안내하지 않는다")
	# 자동 기계를 따로 놓던 파일
	var old := {"version": 4, "money": 10.0, "total_sold": 5, "levels": {"shop": 2, "auto_claw": 1, "claw_wait": 3, "auto_push": 1}, "learned": ["atm", "robot"],
		"records": {"robot": 7, "order": 2}, "trays": {"claw": [0], "auto_claw": [1, 2], "auto_push": [8]}, "machines": {"push": {"dolls": []}, "auto_push": {"dolls": []}}}
	Game.from_dict(old)
	same([Game.level("claw_clerk"), Game.level("push_clerk"), Game.level("clip_clerk"), Game.level("claw_wait")], [1, 1, 0, 3], "산 자동 기계마다 점원이 온다")
	same([Game.tray("claw"), Game.tray("push"), Game.trays.has("auto_claw")], [[0, 1, 2], [8], false], "자동 기계가 뽑아 둔 인형은 원래 기계로 옮긴다")
	same(Game.machine_states.keys(), ["push"], "자동 기계는 치운다")
	same([Game.records, Game.learned], [{"cheer": 7, "order": 2}, ["atm", "cheer"]], "로봇을 응원한 일은 점원을 응원한 것으로 친다")
	check(old.levels.has("auto_claw") and old.trays.has("auto_claw"), "읽은 내용은 건드리지 않는다")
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
	Game.levels.shop = 3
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
	Game.machine_states.yut = {"at": 13, "playing": true, "prizes": [32, 33, 34, 34, 35, 35, 36, 36, 37, 38], "cleared": [4, 9], "shield": 1}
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
	Game.money = 1e12
	Game.buy("shop")
	await wait(3.0)
	same(Game.level("shop"), 4, "가게 이전")
	_check_states(toy_z, pin_doll, claw_dolls, "가게 이전")
	var yut: YutMachine = main.machines.yut
	same([yut.at, yut.playing, yut.cleared, yut.shield], [13, true, [4, 9] as Array[int], 1], "하던 윷놀이가 이어진다")
	same(yut.prizes, [32, 33, 34, 34, 35, 35, 36, 36, 37, 38] as Array[int], "윷놀이 상품이 그대로다")
	Game.save_game()
	Game.buy("shop")
	await wait(3.0)
	yut = main.machines.yut
	same([yut.at, Data.DOLLS[yut.prizes[9]].grade, yut.prizes.slice(0, 9)], [13, 6, [32, 33, 34, 34, 35, 35, 36, 36, 37] as Array[int]], "더 높은 등급이 열리면 마지막 상품만 바뀐다")
	var hoop: HoopMachine = main.machines.hoop
	same([hoop.rider, hoop.goals, hoop.ammo, hoop.busy()], [42, 2, 1, true], "하던 농구가 이어진다")
	same(hoop.crowd, [40, 41, 42, 43, 40, 41, 40, 40, 41] as Array[int], "관중석의 인형이 그대로다")
	check(walkable_counter(), "넓어진 가게에서 판매대와 벨트의 끝이 맞닿는다")
	same(main.mode, main.Mode.WALK, "이전 뒤에 걸을 수 있다")


## 판매대가 벽 안에 있고, 벨트가 판매대 옆에서 끝나는지 본다.
func walkable_counter() -> bool:
	var counter: Vector3 = main.stations.counter.position
	return Shop.bounds(Game.level("shop")).has_point(Vector2(counter.x, counter.z)) and flat(main._in_shop(main.BELT_PATH[-1]) - counter).length() < 1.8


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
	Game.levels.shop = 5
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
	var since := Engine.get_physics_frames()
	check(await until(func() -> bool: return claw._face.mesh == Toys.mesh("machines/claw_hub"), 5.0), "표정이 돌아온다")
	check(absf((Engine.get_physics_frames() - since) / 60.0 - 1.0) < 0.1, "1초만 운다")
	await until(func() -> bool: return not claw.busy(), 15.0)
	# 포기하지 않는 집게: 빈손이어도 출구로 가지 않고 그 자리에 머문다.
	Game.levels.claw_keep = 1
	claw.pos = Vector2(0.6, -0.6)
	claw.input_fire = true
	await wait(0.1)
	check(claw.busy(), "뽑기 시작")
	await until(func() -> bool: return not claw.busy(), 15.0)
	await until(func() -> bool: return claw.height == ClawMachine.TOP, 5.0)
	check(claw.pos.distance_to(Vector2(0.6, -0.6)) < 0.01, "빈손이면 그 자리에 머문다 %s" % claw.pos)
	Game.levels.claw_keep = 0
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
		Game.levels.claw_steady = level
		claw._swing = Vector2.ZERO
		claw._swing_vel = Vector2.ZERO
		var most := 0.0
		for i in 90:
			claw._update_look(1.0 / 60.0, Vector2(2.0, 0) if i < 15 else Vector2.ZERO)
			most = maxf(most, claw._swing.length())
		swings.append(most)
	Game.levels.claw_steady = 0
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
	for key: String in main.BACK_SLOTS.keys() + main.FRONT_SLOTS.keys():
		var installed: bool = main.machines.has(key)
		same(main.world.get_node_or_null("slot_" + key) != null, installed, "%s 자리" % key)
	same(main.machines.size(), 6, "기계 6대만 보인다")

	# 기계마다 1대씩 더 놓을 수 있다. 혼자서는 점원이 있어야 한다.
	Game.money = 60.0
	check(not Game.buy("claw_add"), "점원이 없으면 혼자서는 추가 설치할 수 없다")
	Game.players = 2
	for kind in Data.KINDS:
		check(not main.machines.has(kind + "_2") and Game.buy(kind + "_add"), "%s 추가 설치" % kind)
		check(main.machines.has(kind + "_2") and not Game.can_buy(kind + "_add"), "%s은(는) 1대만 더 놓는다" % kind)
		check(main.machines.has(kind + "_2") and main.machines[kind + "_2"].hue != main.machines[kind].hue, "추가한 %s은(는) 색이 다르다" % kind)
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
	same(main.machines.size(), 12, "다시 혼자가 되어도 설치한 기계는 그대로 있다")

	# 새로하기
	Game.set_cell(0, "doll", 1)
	main._restart()
	await wait(3.0)
	same(Game.level("shop"), 0, "다시 시작하면 골목")
	same(Game.coins, 0, "다시 시작하면 크레딧 없음")
	same(main.machines.keys(), ["claw"], "다시 시작하면 인형 뽑기 1대만 있다")
	same(main.machines.claw.bodies.size(), 10, "새 인형 10개")
	same(main.mode, main.Mode.WALK, "다시 시작한 뒤 걸을 수 있다")


# ------------------------------------------------------------------ 윷놀이와 농구
func _test_games() -> void:
	Game.levels.shop = 5
	Game.coins = 100
	await open_game()
	main.start_game()
	await wait(1.5)
	await _check_yut()
	await _check_hoop()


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
	var grades: Array = yut.prizes.map(func(doll: int) -> int: return Data.DOLLS[doll].grade)
	var sorted := grades.duplicate()
	sorted.sort()
	same([grades, grades[-1]], [sorted, 6], "뒷 번호일수록 등급이 높고 마지막은 가장 높은 등급")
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
	var wins := yut.wins
	var spot: Vector2 = main.camera.unproject_position(yut.to_global(YutMachine.BUTTON + Vector3(0, 0.05, 0)))
	var low := spot.y / main.get_viewport().get_visible_rect().size.y
	check(low < 0.85, "STOP 단추가 조작 안내에 가려지지 않는다(%.2f)" % low)
	await click(get_window().get_final_transform() * spot)
	same(yut.state, YutMachine.State.PRIZE, "STOP 단추를 누르면 멈춘다")
	await until(func() -> bool: return not yut.playing, 4.0)
	await wait(0.2)
	same([yut.wins, yut.at, Game.bag], [wins + 1, 0, [doll] as Array[int]], "번호에 맞는 인형을 받고 처음으로 돌아간다")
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
	same([yut.at, yut.wins], [0, wins + 1], "꽝이면 인형 없이 끝난다")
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
		yut.cleared = [10]
		yut.shield = start[1]
		play.call(start[0], start[2])
		await until(func() -> bool: return not yut.playing, 6.0)
		same([yut.wins, Game.tray("yut").back()], [wins + 1, doll], "%d칸에서 10번 상품" % start[0])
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
			var there := hoop.hoop_x(HoopMachine.flight_time())
			hoop.aim = there + (offset if there < 0.0 else -offset)
			return hoop.charge >= power, 2.0)
		hold.call(false)
		await wait(0.05)
		await until(func() -> bool: return not hoop._in_air(), 4.0)
	hoop.goals = 0
	hoop.rider = 40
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
	Game.levels.hoop_fire = 2
	Game.levels.hoop_count = 5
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
	for child in main.hud._title.get_child(0).get_children():
		if child is Button and child.text == text:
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
	Game.levels.conveyor = 0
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
	var hauls := []
	counter.hauled.connect(func(count: int) -> void: hauls.append([count, counter._toys]))
	await stand_at("counter")
	check(await until(func() -> bool: return Game.bag.is_empty(), 12.0), "인형 50개 판매")
	check(Game.money >= before + worth - 1.0, "연출을 건너뛰어도 금액은 모두 받는다")
	check(await until(func() -> bool: return counter._toys == 0 and counter._stars == 0 and counter.pending == 0.0, 5.0), "50개를 팔아도 남지 않는다")
	check(await until(func() -> bool: return not is_instance_valid(main._sale_label), 3.0), "판매 금액 글자가 사라진다")
	same(hauls, [[50, 0]], "한꺼번에 많이 팔면 계산이 끝난 뒤 한 번 축하한다")
	for i in CounterShow.HAUL - 1:
		Game.take_to_bag(0)
	await stand_at("counter")
	await until(func() -> bool: return Game.bag.is_empty() and counter._toys == 0, 6.0)
	await wait(0.7)
	same(hauls.size(), 1, "조금 팔면 축하하지 않는다")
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
	# 추가한 기계의 인형은 맞은편 벨트로 나간다.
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
		same(Game.tray(kind).size(), made[kind], "컨베이어가 없으면 %s 배출구에 쌓인다" % kind)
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
	await click()
	await wait(0.05)
	check(claw._rest <= Machine.CHEER_REST and claw.clerk._joy > 0.0 and Game.knows("cheer"), "응원하면 바로 일어난다")
	check(await until(claw.busy, 6.0), "곧 뽑기 시작한다")
	await wait(0.1)
	check(not main.hud._hint.text.contains("응원"), "한 번 해 보면 다시 알려 주지 않는다")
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
	same(stored + Game.bag.size() + Game.total_sold, Game.total_dolls + 3, "뽑은 인형 = 판 인형 + 남은 인형")
	check(Game.tray("claw_2").is_empty(), "맞은편 벨트가 인형을 가져간다")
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
	Game.levels.conveyor = 0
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
		same([main.current, machine.shots()], [machine, [] if not kind in ["gun", "hoop"] else [machine.shots()[1], machine.shots()[1]]], "%s에서 새 판을 기다린다" % kind)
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
	Game.levels.gun_count = 0
	Game.levels.hoop_count = 0
	Game.levels.yut_clear = 5
	var gun: GunMachine = main.machines.gun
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


# ------------------------------------------------------------------ 반짝이 인형, 피버 타임, 손님, 풍선
func _test_fun() -> void:
	_check_shiny()
	_check_fever()
	_check_orders()
	_check_balloon()
	_check_tricks()
	_check_trophies()
	_check_luck()
	_check_news()
	await open_game()
	main.start_game()
	Game.coins = 50
	await _check_slip()
	await _check_customer()
	await _check_popping()
	await _check_poking()
	await _check_hiding()
	await _check_jackpot()
	await _check_away()
	await _check_streak()
	await _check_gift()
	await _check_crowns()
	await _check_bought()
	await _check_contest()
	await _check_wheel()
	await _check_pokes()
	await _check_stickers()
	_check_halo()
	await _check_fever_shop()
	Game.total_dolls = 9
	Game.collected[0] = 5
	Net.win("claw", 0)
	await wait(0.1)
	same(main.cabinet.trophies.get_child_count(), 1, "서랍장 위에 트로피가 놓인다")
	check(main.showcase._busy, "트로피를 화면에 크게 보여 준다")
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
	same(Game.album_percent(), Data.ALBUM_BONUS[0] + Data.ALBUM_SHINY, "반짝이 인형의 도감 보너스")
	Game.win_doll(Data.shiny(2))
	same(Game.album_percent(), Data.ALBUM_BONUS[0] + Data.ALBUM_SHINY, "반짝이 인형의 도감 보너스는 한 번만")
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
	same([Game.total_dolls - before, Game.tray("claw").count(1)], [2, 2], "피버 타임에는 두 개씩 나온다")
	same([Game.pay_play(), Game.coins, Game.heat], [true, 3, 0], "피버 타임에는 크레딧을 쓰지 않고 불빛도 새로 차지 않는다")
	Game._run_fever(10.0)
	var saved := Game.to_dict()
	Game.from_dict(JSON.parse_string(JSON.stringify(saved)))
	check(absf(Game.fever_left - (Data.FEVER_TIME[0] - 10.0)) < 0.01, "피버 타임의 남은 시간을 저장한다")
	Game._run_fever(100.0)
	check(not Game.in_fever(), "시간이 지나면 끝난다")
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
	check(Game.order.is_empty() and Game.balloon.is_empty(), "첫 판매를 하기 전에는 아무도 오지 않는다")
	Game.total_sold = 1
	Game._run_visitors(26.0)
	check(not Game.order.is_empty(), "첫 판매를 마치면 손님이 온다")
	Game.events_enabled = false
	for shop in Data.SHOPS.size():
		Game.levels.shop = shop
		var chances := Data.grade_chances(shop, 0)
		for i in 60:
			Game.call_customer()
			var info := Data.DOLLS[Game.order.doll]
			check(Game.has_machine(info.kind) and chances[info.grade] >= Data.ORDER_CHANCE and Game.order.who != Game.order.doll, "%s에서 뽑을 수 있는 인형만 주문한다(%s)" % [Data.SHOPS[shop], info.name])
	Game.reset()
	Game.missions.assign([{"type": "order", "goal": 2.0, "now": 0.0, "reward": 5.0}])
	Game.call_customer()
	Game.order.doll = 1
	var plain := Game.doll_price(1)
	same(Game.sell(0), floorf(Game.doll_price(0)), "주문하지 않은 인형은 제값에 판다")
	check(not Game.order.is_empty(), "다른 인형을 팔아도 손님은 기다린다")
	var saved := Game.to_dict()
	Game.from_dict(JSON.parse_string(JSON.stringify(saved)))
	check(Game.is_wanted(1) and Game.is_wanted(Data.shiny(1)) and not Game.is_wanted(0), "주문을 저장하고, 반짝이 인형도 받아 준다")
	Game._change = 0.0
	same(Game.sell(1), floorf(plain * Data.ORDER_PRICE[0]), "주문한 인형은 값을 %d배로 받는다" % Data.ORDER_PRICE[0])
	same([Game.order.is_empty(), Game.orders_done, Game.missions[0].now], [true, 1, 1.0], "손님이 받고 돌아가며 미션이 오른다")
	check(Game.order_wait >= Data.ORDER_REST.x and Game.order_wait <= Data.ORDER_REST.y, "다음 손님은 쉬었다가 온다")
	Game.levels.order = 5
	same(Game.order_price(), Data.ORDER_PRICE[5], "단골 손님 업그레이드")


func _check_balloon() -> void:
	Game.reset()
	Game.total_sold = 1
	var gifts := {}
	for i in 200:
		Game.levels.card = i % 2
		Game.fever_left = 0.0
		Game.send_balloon()
		var id: int = Game.balloon.id
		same(Game.pop_balloon(id + 1), [], "다른 풍선은 터지지 않는다")
		var before := Game.money
		var gift := Game.pop_balloon(id)
		gifts[gift[0]] = true
		check(Game.pop_balloon(id).is_empty(), "같은 풍선은 한 번만 터진다")
		if gift[0] == "star":
			check(gift[1] >= 1.0 and Game.money >= before + gift[1], "풍선에서 스타가 나온다")
		elif gift[0] == "fever":
			check(Game.in_fever(), "풍선으로 피버 타임이 시작된다")
		else:
			check(i % 2 == 0 and gift[1] > 0, "신용카드가 없을 때만 크레딧이 나온다")
	same(gifts.size(), 3, "선물은 세 가지다")
	Game.fever_left = 0.0
	Game.events_enabled = true
	Game.order_wait = 1e9
	Game.balloon_wait = 1.0
	Game._run_visitors(1.5)
	check(not Game.balloon.is_empty() and Game.balloon_wait == Data.BALLOON_TIME, "때가 되면 풍선이 온다")
	Game._run_visitors(Data.BALLOON_TIME + 1.0)
	check(Game.balloon.is_empty() and Game.balloon_wait >= Data.BALLOON_REST.x, "터뜨리지 않으면 지나간다")
	Game.events_enabled = false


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
	# 예전 저장에 남아 있는, 이제 없는 미션과 기록은 버린다.
	var old: Dictionary = JSON.parse_string(JSON.stringify(Game.to_dict()))
	old.missions = [{"type": "save_claw", "goal": 2.0, "now": 1.0, "reward": 9.0}, {"type": "sell", "goal": 4.0, "now": 2.0, "reward": 9.0}]
	old.records = {"save_claw": 12, "order": 1}
	Game.from_dict(old)
	check(Game.missions.size() == Game.MISSION_SLOTS and Game.missions.all(func(mission: Dictionary) -> bool: return Game._is_mission(mission.type)), "없어진 미션은 새 미션으로 바뀐다")
	same([Game.missions[0].type, Game.missions[0].now, Game.records], ["sell", 2.0, {"order": 1}], "남은 미션과 기록은 그대로다")


func _check_trophies() -> void:
	Game.reset()
	var won: Array = []
	var note := func(index: int, stars: float) -> void: won.append([index, stars > 0.0])
	Game.trophy_won.connect(note)
	var before := Game.money
	for i in 60:
		Game.win_doll(0)
	same([won, Game.trophies()], [[[0, true], [1, true]], 2], "인형 10개와 50개에서 트로피를 받는다")
	check(Game.money > before, "트로피와 함께 스타를 받는다")
	won.clear()
	Game.apply_shared({"totals": [205, 0, 0.0, 0, false]})
	same(won, [[2, false], [3, false]], "함께하는 사람도 트로피를 본다")
	Game.trophy_won.disconnect(note)
	for i in Data.TROPHIES.size():
		check(ResourceLoader.exists("res://assets/models/dolls/%s.glb" % Data.TROPHIES[i][1]), "트로피 인형 %s" % Data.TROPHIES[i][1])
	check(Data.TROPHIES[-1][0] == Data.GOAL, "마지막 트로피는 목표와 같다")


func _check_luck() -> void:
	Game.reset()
	Game.total_sold = 1
	Game.bring_luck()
	same(Game.lucky, "", "기계가 한 종류뿐이면 행운의 기계는 없다")
	Game.levels.shop = 2
	var last := ""
	for i in 30:
		Game.bring_luck()
		check(Game.has_machine(Game.lucky) and Game.lucky != last, "행운은 늘 다른 기계로 옮겨 간다")
		last = Game.lucky
	Game.lucky = "push"
	var before := Game.total_dolls
	Net.win("push", 8)
	Net.win("push_2", 8)
	Net.win("push", 8, true)
	Net.win("claw", 0)
	same(Game.total_dolls - before, 2 + 2 + 1 + 1, "행운의 기계에서 직접 뽑으면 두 개씩 나온다")
	Game.start_fever()
	same([Game.doll_copies("push"), Game.doll_copies("claw"), Game.doll_copies()], [4, 2, 2], "피버 타임과 겹치면 네 개")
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
		check(stories.size() == 2 and stories.all(func(text: String) -> bool: return text.length() > 15 and text.length() < 80), "%s의 이야기" % Data.PLAIN_DOLLS[doll].name)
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
	var on_balloon := func() -> void: seen.append(["balloon", Game.balloon.is_empty()])
	Game.order_changed.connect(on_order)
	Game.fever_changed.connect(on_fever)
	Game.balloon_changed.connect(on_balloon)
	var order := {"doll": 1, "who": 2, "wear": 1, "color": 0}
	for news: Dictionary in [{"fever": [3, 0, false]}, {"fever": [0, 1, true]}, {"fever": [0, 1, true]}, {"order": [order, 0]}, {"order": [order, 0]}, {"order": [{}, 1]},
			{"order": [order, 1]}, {"order": [{}, 1]}, {"balloon": {"id": 4, "way": 0.2}}, {"balloon": {}}, {"fever": [0, 1, false]}]:
		Game.apply_shared(news)
	same(seen, [["fever", true], ["order", false], ["order", true], ["order", false], ["order", false], ["balloon", false], ["balloon", true], ["fever", false]], "함께하는 사람에게 전해지는 소식")
	Game.order_changed.disconnect(on_order)
	Game.fever_changed.disconnect(on_fever)
	Game.balloon_changed.disconnect(on_balloon)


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
	Game.call_customer()
	Game.order.doll = 0
	var customer: Customer = main.customer
	same(customer.mood, Customer.Mood.COMING, "손님이 들어온다")
	check(await until(func() -> bool: return customer.mood == Customer.Mood.WAITING, 3.0), "판매대 옆에서 기다린다")
	check(main.hud._order.visible, "주문을 화면에 보여 준다")
	await stand_at("claw")
	await wait(0.6)
	var wanted: int = main.machines.claw.dolls_inside().filter(func(pair: Array) -> bool: return Data.plain(pair[0]) == 0).size()
	same(main._marks._targets.size(), wanted, "기계 속에서 손님이 찾는 인형에 하트를 띄운다")
	Game.missions.assign([])
	Game.bag.assign([0])
	await stand_at("counter")
	check(await until(func() -> bool: return customer.mood == Customer.Mood.CHEERING and is_instance_valid(customer._toy), 5.0), "주문한 인형을 받아 안는다")
	same([Game.orders_done, main.hud._order.visible], [1, false], "주문을 마친다")
	check(await until(func() -> bool: return customer.mood == Customer.Mood.AWAY and not customer.visible, 6.0), "손님이 돌아간다")
	Game.call_customer()
	await wait(2.2)
	Game._end_order(false)
	check(await until(func() -> bool: return customer.mood == Customer.Mood.AWAY, 4.0), "기다리다 지친 손님도 돌아간다")


func _check_popping() -> void:
	Game.levels.card = 1
	Game.send_balloon()
	var balloon: GiftBalloon = main.balloon
	check(is_instance_valid(balloon), "풍선이 나타난다")
	balloon._age = Data.BALLOON_TIME * 0.5
	await wait(0.1)
	main.player.global_position = Vector3(balloon.position.x, 0, 4.5)
	look_at_point(balloon.global_position)
	main.turn_view(main.look_yaw + 1.0, 0.0)
	await wait(0.05)
	await click()
	check(not Game.balloon.is_empty(), "다른 곳을 보고 클릭하면 터지지 않는다")
	look_at_point(balloon.global_position)
	await wait(0.1)
	check(main._aims_balloon(), "풍선을 바라본다")
	await click()
	check(Game.balloon.is_empty() and Game.knows("balloon"), "바라보고 클릭하면 터진다")
	await wait(0.6)
	check(not is_instance_valid(balloon), "터진 풍선은 사라진다")
	Game.levels.card = 0
	Game.fever_left = 0.0


func _check_poking() -> void:
	Game.levels.card = 0
	var shop: Shop = main.shop
	for toy in shop.toys:
		check(Shop.bounds(0).has_point(Vector2(toy.node.position.x, toy.node.position.z)), "%s에 다가갈 수 있다" % toy.kind)
	var index := shop.toys.find_custom(func(toy: Dictionary) -> bool: return toy.kind == "planter")
	var planter: Node3D = shop.toys[index].node
	main.player.global_position = Vector3(planter.position.x, 0, 4.2)
	look_at_point(planter.position)
	main.turn_view(main.look_yaw, -0.42)
	await wait(0.1)
	check(main._aims_toy(), "화분을 바라본다")
	shop.toys[index].rest = 0.0
	Game.coins = 0
	await click()
	await wait(0.04)
	check(Game.coins == 1 and planter.scale != Vector3.ONE, "소품을 건드리면 말랑하게 눌리고 숨은 동전이 나온다")
	await click()
	same(Game.coins, 1, "동전은 한동안 다시 나오지 않는다")
	await wait(1.5)
	check(planter.scale.is_equal_approx(Vector3.ONE), "원래 모양으로 돌아온다")
	shop.toys[index].rest = 0.0
	Game.levels.card = 1
	await click()
	same(Game.coins, 1, "신용카드가 있으면 동전이 나오지 않는다")
	Game.levels.card = 0
	main.turn_view(main.look_yaw + PI, 0.3)
	await wait(0.1)
	check(not main._aims_toy(), "아무것도 없는 곳은 건드리지 못한다")

	await stand_at("counter")
	look_at_point(main.counter_show.to_global(CounterShow.KEEPER + Vector3(0, 1.0, 0)))
	await wait(0.1)
	main.counter_show._talk_wait = 0.0
	await click()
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
	check(half > 0.0 and Game.money == half and Game._pace == 0.0, "점원이 비운 동안 번다(%s)" % half)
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
	Game.records.clear()
	for i in 5:
		claw._attempt_wins = 0
		claw.release(0)
		claw.release(1)
		claw.finish_attempt()
	same([claw.streak, Game.records.streak, Game.records.many], [5, 5, 2], "이어서 뽑은 횟수와 한 번에 뽑은 개수를 적는다")
	claw._attempt_wins = 0
	claw.finish_attempt()
	claw.release(0)
	claw.finish_attempt()
	same([claw.streak, Game.records.streak], [1, 5], "놓치면 처음부터 다시 센다")
	await press("back")
	Game.trays.clear()


func _check_contest() -> void:
	var shop_was := Game.level("shop")
	Game.levels.shop = 0
	Game.ring_bell()
	same([Game.can_ring(), Game.contest], [false, {}], "골목에는 종이 없다")
	Game.levels.shop = maxi(1, shop_was)
	Game.contest_wait = 0.0
	Game.contest_best = 0
	var over: Array = []
	var note := func(scores: Dictionary, record: bool, stars: float) -> void: over.append([scores, record, stars > 0.0])
	Game.contest_over.connect(note)
	await wait(0.1)
	main.player.global_position = main.stations.counter.pad_position()
	main.player.reset_physics_interpolation()
	await wait(0.1)
	var way: Vector3 = main.bell.global_position + Vector3(0, 0.15, 0) - main.camera.global_position
	main.turn_view(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
	await wait(0.1)
	check(main._aims_bell(), "종을 바라본다")
	await click()
	check(not Game.contest.is_empty() and Game.knows("contest") and not Game.can_ring(), "종을 치면 대회가 열린다")
	main.machines.claw.release(0)
	main.machines.claw.release(1)
	same(Game.contest.scores, {1: 2}, "직접 뽑은 인형을 센다")
	Net.win("claw", 0, true)
	same(Game.contest.scores, {1: 2}, "점원이 뽑은 인형은 세지 않는다")
	await wait(0.1)
	check(main.hud._contest.visible and main.hud._contest_score.text.contains("2개"), "화면에 남은 시간과 개수를 보여 준다")
	# 저장했다가 이어서 해도 대회가 이어진다.
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Game.to_dict()))
	Game.contest = {}
	Game.from_dict(kept)
	same(Game.contest, {"scores": {1: 2}}, "대회 중에 저장해도 점수가 남는다")
	Game.contest_left = 0.05
	check(await until(func() -> bool: return not over.is_empty(), 1.0), "시간이 다 되면 끝난다")
	same([over, Game.contest, Game.contest_best, Game.can_ring()], [[[{1: 2}, true, true]], {}, 2, false], "신기록과 상금을 받고 종이 쉰다")
	Game.contest_wait = 0.0
	Game.ring_bell()
	Game.score_contest(1)
	Game._end_contest()
	same([over[-1], Game.contest_best], [[{1: 1}, false, true], 2], "기록보다 적으면 신기록이 아니다")
	Game.contest_wait = 0.0
	Game.ring_bell()
	Game._end_contest()
	same(over[-1], [{}, false, false], "하나도 뽑지 못하면 상금이 없다")
	Game.contest_over.disconnect(note)
	Game.levels.shop = shop_was
	Game.trays.clear()
	main.showcase.clear()
	await wait(0.1)


func _check_stickers() -> void:
	Game.reset()
	var got: Array = []
	var note := func(type: String, step: int, stars: float) -> void: got.append([type, step, stars > 0.0])
	Game.sticker_won.connect(note)
	for type: String in Data.STICKERS:
		var info: Array = Data.STICKERS[type]
		check(Ui.texture(info[0]) != null and info[2].size() == 3 and info[2][0] < info[2][1] and info[2][1] < info[2][2], "%s 스티커의 그림과 목표" % type)
	Game.progress_missions(["order"], 1.0)
	Net.trick("streak", 4)
	Net.trick("streak", 2)
	same([Game.records, got], [{"order": 1, "streak": 4}, []], "횟수는 더하고 기록은 가장 좋은 것만 남긴다")
	var purse := Game.money
	Net.trick("streak", 11)
	same(got, [["streak", 0, true], ["streak", 1, true]], "한꺼번에 넘은 목표의 스티커를 모두 받는다")
	check(Game.money > purse and Game.sticker_steps("streak") == 2 and Game.sticker_count() == 2, "스티커마다 스타를 받는다")
	Game.note("fever", 5)
	Game.note("nothing", 9)
	same([got.size(), Game.records.has("nothing")], [3, false], "모르는 기록은 적지 않는다")
	same([Game.is_sticker_open("streak"), Game.is_sticker_open("head_gun"), Game.is_sticker_open("wheel"), Game.is_sticker_open("cheer")], [true, false, false, false], "만나지 못한 기계의 스티커는 숨긴다")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Game.to_dict()))
	got.clear()
	Game.from_dict(kept)
	same([Game.records, got], [{"order": 1, "streak": 11, "fever": 5}, []], "저장해도 기록이 남고 다시 받지 않는다")
	kept.erase("records")
	kept.fevers = 6
	Game.from_dict(kept)
	same(Game.records, {"fever": 6}, "스티커 북이 없던 저장은 세어 둔 것만 옮긴다")
	Game.note("order", 3)
	check(main.hud._album_dot.visible, "새 스티커가 있으면 도감 단추에 점을 띄운다")
	main.hud.open_album()
	check(not main.hud._album_dot.visible and main.hud.album._tab == 1, "도감을 열면 새로 생긴 쪽을 보여 준다")
	await wait(0.1)
	same(main.hud.album._bonus.text, "스티커 2/51", "모은 스티커 수를 보여 준다")
	same((main.hud.album._list.get_child(0) as GridContainer).get_child_count(), Data.STICKERS.keys().filter(Game.is_sticker_open).size(), "만난 것만 보여 준다")
	main.hud.album.show_tab(0)
	main.hud.close_windows()
	Game.sticker_won.disconnect(note)
	Game.reset()
	main.build_world()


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
			main.player.global_position = Vector3(-15.7, 0, -4.6)
			Input.action_press("up")
			main.turn_view(0.0, 0.1)
			await wait(1.2)
			Input.action_release("up")
			var eye: Vector3 = main.player.global_position + Vector3(0, 1.5, 0)
			same(shop.aimed_toy(eye, (places[rocket].origin + Vector3(0, 2.5, 0) - eye).normalized()), rocket, "교환기 옆에서 로켓에 손이 닿는다")
		check(await until(func() -> bool: return shop.get_child_count() == before, 9.0), "%s: 재롱이 끝나면 치운다" % Data.SHOPS[shop_level])
		check(await until(func() -> bool: return range(shop.toys.size()).all(func(i: int) -> bool: return (shop.toys[i].node as Node3D).transform.is_equal_approx(places[i])), 10.0), "%s: 소품이 제자리로 돌아온다" % Data.SHOPS[shop_level])
	Game.reset()
	main.build_world()


func _check_wheel() -> void:
	var pegs := Game.wheel_pegs()
	same(TAU / pegs, TAU / 24, "돌림판의 못은 모델과 같이 24개다")
	Game.reset()
	Game.levels.shop = Data.WHEEL_SHOP - 1
	main.build_world()
	Game.lamps = Data.WHEEL_LAMPS
	check(main.wheel == null and not Game.can_spin(), "오락실 전에는 돌림판이 없다")
	Game.levels.shop = Data.WHEEL_SHOP
	Game.lamps = 0
	main.build_world()
	var wheel: PrizeWheel = main.wheel
	main.player.global_position = Vector3(PrizeWheel.AT.x, 0, PrizeWheel.AT.z - 2.6)
	main.player.reset_physics_interpolation()
	main.turn_view(PI, 0.0)
	await wait(0.2)
	check(main._aims_wheel() and main.hud._hint.text.contains("3개 더"), "돌림판을 바라보면 무엇을 해야 하는지 알려 준다")
	await click()
	same(Game.spin, {}, "전구가 다 켜지기 전에는 돌릴 수 없다")
	for i in 3:
		Game.missions[0].now = Game.missions[0].goal
		Game._finish_missions()
	same([Game.lamps, Game.can_spin()], [3, true], "미션을 마칠 때마다 전구가 켜진다")
	await click()
	same([Game.lamps, Game.spin.is_empty(), Game.can_spin(), Game.knows("wheel")], [0, false, false, true], "돌리면 전구가 꺼진다")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Game.to_dict()))
	same(int(kept.lamps), 3, "도는 중에 저장하면 돌리기 전으로 남긴다")
	var got: Array = []
	var note := func(_by: int, gift: String, amount: float, _fresh: bool, _bagged: bool) -> void: got.append([gift, amount])
	Net.wheel_won.connect(note)
	for slot in Data.WHEEL.size():
		Game.trays.clear()
		Game.bag.clear()
		Game.fever_left = 0.0
		Game.lucky = ""
		Game.lamps = 3
		var before := [Game.money, Game.total_dolls]
		Game.spin = {"slot": slot, "at": 0.5, "by": 1}
		Game.spin_left = Data.WHEEL_TIME
		await get_tree().process_frame
		await get_tree().process_frame
		check(wheel._to < wheel._from - TAU * 4.0, "여러 바퀴를 돈다")
		Game.spin_left = 0.01
		await wait(0.1)
		var turned := fposmod(wheel._disc.rotation.z - sin(wheel._swing * 14.0) * 0.05 * wheel._swing, TAU) / TAU * pegs
		var start := 0
		for i in slot:
			start += int(Data.WHEEL[i][1])
		check(turned > start and turned < start + int(Data.WHEEL[slot][1]), "바늘이 %d번 칸을 가리킨다" % slot)
		same(got.back()[0], Data.WHEEL[slot][0], "그 칸의 선물이 나온다")
		match Data.WHEEL[slot][0]:
			"star": check(Game.money > before[0], "스타를 받는다")
			"again": same(Game.lamps, 6, "한 번 더 돌릴 수 있다")
			"fever": check(Game.in_fever(), "피버 타임이 열린다")
			"lucky": check(not Game.lucky.is_empty(), "행운의 기계가 정해진다")
			"gift", "shiny":
				same([Game.bag, Game.total_dolls], [[int(got.back()[1])] as Array[int], int(before[1]) + 1], "인형이 가방에 들어온다")
				check(Data.WHEEL[slot][0] == "gift" or Data.is_shiny(Game.bag[0]), "반짝이 칸에서는 반짝이 인형이 나온다")
		same(Game.spin, {}, "멈춘다")
	Net.wheel_won.disconnect(note)
	var counts := {}
	for i in 6000:
		Game.spin = {}
		Game.lamps = 3
		Game.spin_wheel(1)
		counts[Game.spin.slot] = counts.get(Game.spin.slot, 0) + 1
	for slot in Data.WHEEL.size():
		check(absf(counts[slot] / 6000.0 - float(Data.WHEEL[slot][1]) / pegs) < 0.025, "칸의 폭만큼 나온다")
	Game.reset()
	main.build_world()
	main.showcase.clear()
	await wait(0.1)


func _check_bought() -> void:
	for info in Data.UPGRADES:
		for key: String in main._improved_by(info.id):
			check(main.stations.has(key), "%s 업그레이드의 자리 %s" % [info.id, key])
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


func _check_crowns() -> void:
	Game.collected.fill(0)
	Game._income_factor = -1.0
	var claw: Machine = main.machines.claw
	if claw._crown:
		claw._crown.free()
	var got: Array = []
	var note := func(kind: String, step: int) -> void: got.append([kind, step])
	Game.set_reached.connect(note)
	var dolls := Data.dolls_of("claw")
	for i in 4:
		Game.win_doll(dolls[i])
	Game.win_doll(dolls[0])
	same([got, Game.set_count("claw"), claw._crown == null], [[], 4, true], "네 종류로는 왕관을 받지 못한다")
	var before := Game.album_percent()
	Game.win_doll(Data.shiny(dolls[4]))
	same([got, Game.album_percent() - before], [[["claw", 0]], Data.ALBUM_BONUS[0] + Data.ALBUM_SHINY + Data.SET_BONUS[0]], "다섯 종류를 모으면 은 왕관을 받는다")
	check(claw._crown != null and claw._crown.mesh == Toys.mesh(Data.SET_CROWNS[0]), "기계가 은 왕관을 쓴다")
	for i in range(5, 8):
		Game.win_doll(dolls[i])
	same([got, claw._crown.mesh == Toys.mesh(Data.SET_CROWNS[1])], [[["claw", 0], ["claw", 1]], true], "모두 모으면 금 왕관으로 바뀐다")
	# 손님의 게임에서도 같은 왕관을 받는다.
	var news := Game.collected.duplicate()
	Game.collected.fill(0)
	got.clear()
	Game.apply_shared({"collected": news})
	same(got, [["claw", 0], ["claw", 1]], "함께하는 사람도 왕관을 본다")
	Game.set_reached.disconnect(note)
	main.showcase.clear()
	Game.trays.clear()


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
	Game.total_dolls = main._fever_from + 7
	for i in 7:
		main.hud.toast("알림 %d" % i, Color.WHITE)
	same(main.hud._toasts.get_child_count(), Hud.TOASTS, "알림이 화면을 덮지 않는다")
	main.hud._machine_card.visible = true
	main.hud.toast("알림", Color.WHITE)
	same(main.hud._toasts.get_child_count(), Hud.TOASTS_PLAYING, "기계를 조작하는 동안에는 알림을 더 적게 보여 준다")
	main.hud._machine_card.visible = false
	main.hud._toasts.get_children().map(func(card: Node) -> void: card.free())
	Game.fever_left = 0.05
	await wait(0.2)
	check(main.hud._toasts.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return label.text.contains("인형 7개")), "피버 타임에 뽑은 인형 수를 알려 준다")
	await wait(0.6)
	check(not main.hud._fever.visible and not Game.in_fever(), "피버 타임이 끝난다")
	same(Sfx._tune, "alley", "가게 음악으로 돌아온다")
	# Urban Dreams의 곡은 저장소에 없을 수 있지만, 있다면 피버 타임까지 모두 있어야 한다.
	var tunes: Array[String] = Data.SHOP_MUSIC + (["fever"] as Array[String])
	var bought := tunes.filter(func(tune: String) -> bool: return Sfx.tune_path(tune) == Sfx.BGM % tune)
	check(bought.is_empty() or bought.size() == tunes.size(), "배경음악은 한 묶음으로 맞춘다 %s" % [bought])
	check(tunes.all(func(tune: String) -> bool: return ResourceLoader.exists(Sfx.A + "music_%s.ogg" % tune)), "곡이 없을 때 틀 음악이 있다")
	for shop in Data.SHOPS.size():
		Sfx.play_music(Data.SHOP_MUSIC[shop])
		var stream: AudioStreamOggVorbis = Sfx._tunes[Data.SHOP_MUSIC[shop]].stream
		check(stream.loop and stream.get_length() > 25.0, "%s의 음악이 끊임없이 흐른다" % Data.SHOPS[shop])
	await wait(2.0)
	same(Sfx._tunes.values().filter(func(player: AudioStreamPlayer) -> bool: return not player.stream_paused).size(), 1, "한 번에 한 곡만 흐른다")
	Sfx.play_music("alley")


# ------------------------------------------------------------------ 오래 놀기
## 모든 사건을 켜 둔 채 가게를 옮겨 가며 로봇이 이것저것 해 본다. 오류가 나거나 셈이 어긋나지 않는지 본다.
func _test_soak() -> void:
	await open_game()
	main.start_game()
	Game.events_enabled = true
	Game.total_sold = 1
	Game.order_wait = 3.0
	Game.balloon_wait = 5.0
	Game.hider_wait = 4.0
	for shop in Data.SHOPS.size():
		if shop > 0:
			# 모든 일이 벌어지는 도중에 옮겨도 새 가게가 다 만들어져야 한다.
			Game.call_customer()
			Game.send_balloon()
			Game.send_hider()
			Game.bring_luck()
			Game.contest_wait = 0.0
			Game.ring_bell()
			Game.start_fever()
			Game.lamps = 6
			Game.spin_wheel(1)
			Game.money = Game.cost("shop")
			check(Game.buy("shop"), "%s 이전한다" % Data.with_ro(Data.SHOPS[shop]))
			await wait(2.6)
			check(main.shop.is_inside_tree() and main.stations.has("drawer") and main.machines.has(Data.KINDS[shop]) and is_instance_valid(main.player) and main.bell.visible, "%s의 설비가 모두 있다" % Data.SHOPS[shop])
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
	if not Game.balloon.is_empty():
		Net.pop(int(Game.balloon.id))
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
