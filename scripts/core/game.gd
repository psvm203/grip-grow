extends Node
## 게임 상태, 경제, 저장을 맡는 오토로드(Game).

signal money_changed
signal wallet_changed
signal bag_changed
signal upgraded(id: String)
signal doll_won(doll: int, kind: String)
signal doll_sold(doll: int, price: float)
signal album_reached(doll: int, step: int)
signal missions_changed
signal mission_done(index: int, reward: float)
signal goal_reached
signal drawer_changed(cell: int)
## 기계 앞에 나온 인형이 늘거나 줄었다.
signal tray_changed(key: String)

## 2: 판매 수입을 원 대신 스타(1/100)로, 동전을 원 대신 크레딧(100원 = 1)으로 센다.
## 3: 스타를 정수로 세고, 인형 수와 자동 기계의 대기시간 업그레이드를 기계마다 나눈다.
## 4: 밀어내기 한 줄이 4개로 바뀌고, 길 안내를 한 번씩만 보여 준다.
const SAVE_VERSION := 4
const AUTOSAVE_SECONDS := 15.0
const DRAWER_CELLS := 12
## 기록을 남겨 두는 손님 수. 넘치면 가장 오래전에 온 손님부터 지운다.
const MAX_GUESTS := 40

var save_path := "user://save.json"

## 지금 함께 플레이하는 인원. 저장하지 않는다.
var players := 1
## 제목 화면을 지나 게임을 시작했는지. 그 전에는 저장하지 않는다.
var started := false
## 다른 사람의 가게에 놀러 가 있는지. 그동안 내 저장 파일은 건드리지 않는다.
var visiting := false
var quitting := false

var money := 0.0
var bill := 0
var coins := 0
## 교환기에 넣었지만 아직 크레딧으로 바뀌지 않은 돈(원)과, 접시에 쌓여 있는 크레딧.
var exchange_left := 0
var exchange_ready := 0
var bag: Array[int] = []
var levels := {}
var collected: Array[int] = []
var total_dolls := 0
var total_sold := 0
var total_earned := 0.0
var play_seconds := 0.0
var goal_done := false
var trays := {}
var machine_states := {}
var missions: Array[Dictionary] = []
var missions_done := 0
var drawer: Array[Dictionary] = []
## 이미 해 봐서 더는 길을 안내하지 않는 일.
var learned: Array[String] = []
## 내 가게에 놀러 왔던 손님의 지폐, 크레딧, 가방. 다시 오면 돌려준다.
var guests := {}
var settings := {"music": 0.6, "sound": 0.8, "look": 1.0, "fullscreen": false}

## 기계와 컨베이어가 저장 직전에 자신의 상태를 machine_states, trays에 적는다.
signal saving

var saving_enabled := true
var _autosave := 0.0
var _income_factor := -1.0
## 판매 가격에서 1스타가 되지 못한 나머지. 다음 판매에 더한다.
var _change := 0.0


func _ready() -> void:
	reset()
	get_tree().auto_accept_quit = false


func _process(delta: float) -> void:
	if not started:
		return
	play_seconds += delta
	_autosave += delta
	if _autosave >= AUTOSAVE_SECONDS:
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit()


## 방을 닫거나 방에서 나온 뒤 저장하고 게임을 끝낸다.
func quit() -> void:
	quitting = true
	Net.close()
	if started:
		save_game()
	get_tree().quit()


func reset() -> void:
	money = 0.0
	bill = 0
	coins = 0
	exchange_left = 0
	exchange_ready = 0
	bag = []
	levels = {}
	for item in Data.UPGRADES:
		levels[item.id] = 0
	collected = []
	collected.resize(Data.DOLLS.size())
	collected.fill(0)
	total_dolls = 0
	total_sold = 0
	total_earned = 0.0
	play_seconds = 0.0
	goal_done = false
	trays = {}
	machine_states = {}
	missions = []
	missions_done = 0
	learned = []
	guests = {}
	_change = 0.0
	drawer = []
	for i in DRAWER_CELLS:
		drawer.append(empty_cell(i))
	_income_factor = -1.0
	fill_missions()


static func empty_cell(index: int) -> Dictionary:
	return {"doll": -1, "wear": 0, "wear_color": 0, "prop": 0, "paper": 0, "paper_color": index % Data.PALETTE.size()}


# ------------------------------------------------------------------ 업그레이드
func level(id: String) -> int:
	return levels[id]


## 단계마다 일정한 비율로 변하는 업그레이드의 현재 배율.
func boost(id: String) -> float:
	return pow(Data.BOOST[id], levels[id])


func cost(id: String) -> float:
	return Data.upgrade_cost(id, level(id))


func is_max(id: String) -> bool:
	return level(id) >= int(Data.upgrade(id).max)


func has_machine(kind: String) -> bool:
	return level("shop") >= int(Data.MACHINES[kind].shop)


## 기계를 해금하지 않았거나, 먼저 끝내야 할 업그레이드가 남았거나, 혼자라서 필요 없으면 잠긴다. 잠긴 업그레이드는 화면에 나오지 않는다.
func is_locked(id: String) -> bool:
	var item := Data.upgrade(id)
	if item.has("kind") and not has_machine(item.kind):
		return true
	if item.has("players") and players < 2:
		return true
	return item.has("need") and not item.need.all(is_max)


func can_buy(id: String) -> bool:
	return not is_max(id) and not is_locked(id) and money >= cost(id)


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	if visiting:
		Net.ask_buy(id)
		return true
	money -= cost(id)
	levels[id] += 1
	_income_factor = -1.0
	money_changed.emit()
	upgraded.emit(id)
	if id == "shop":
		save_game()
	return true


# ------------------------------------------------------------------ 돈
func album_percent() -> int:
	var percent := 0
	for count in collected:
		for i in Data.ALBUM_STEPS.size():
			if count >= Data.ALBUM_STEPS[i]:
				percent += Data.ALBUM_BONUS[i]
	return percent


func income_factor() -> float:
	if _income_factor < 0.0:
		_income_factor = Data.PRICE_MULT[level("price")] * Data.BET[level("bet")] * pow(2.0, level("shop")) * (1.0 + album_percent() / 100.0)
	return _income_factor


## 인형의 정확한 가치. 실제로 받는 스타는 정수이고, 소수점 아래는 모아 두었다가 다음 판매에 더한다.
func doll_price(doll: int) -> float:
	var info := Data.DOLLS[doll]
	return Data.BASE_PRICE * Data.GRADE_VALUE[info.grade] * Data.MACHINES[info.kind].mult * income_factor()


## 지금 조건에서 인형 1개의 평균 판매 가격.
func mean_price() -> float:
	var chances := Data.grade_chances(level("shop"), level("luck"))
	var value := 0.0
	for grade in chances.size():
		value += chances[grade] * Data.GRADE_VALUE[grade]
	return Data.BASE_PRICE * value * income_factor()


func add_money(amount: float) -> void:
	money += amount
	total_earned += amount
	progress_missions(["earn"], amount)
	money_changed.emit()


func withdraw() -> bool:
	if bill > 0 or level("card") > 0:
		return false
	bill = Data.ATM_BILL[level("atm")]
	wallet_changed.emit()
	return true


## 들고 있는 지폐를 교환기에 한꺼번에 넣는다. 그 뒤에는 자리를 떠나도 교환이 이어진다.
func insert_bill() -> bool:
	if bill <= 0:
		return false
	exchange_left += bill
	bill = 0
	wallet_changed.emit()
	return true


## 교환기가 동전 1개를 접시에 떨어뜨리고 그 크레딧을 돌려준다. 남은 돈이 없으면 0.
func drop_credit() -> int:
	var value := next_credit(exchange_left / Data.WON_PER_CREDIT)
	exchange_left -= value * Data.WON_PER_CREDIT
	exchange_ready += value
	return value


## 남은 크레딧을 넘지 않는 가장 큰 동전.
func next_credit(left: int) -> int:
	var value := 0
	for i in level("coin") + 1:
		if Data.COIN_VALUE[i] <= left:
			value = Data.COIN_VALUE[i]
	return value


## 접시에 쌓인 크레딧을 챙긴다.
func collect_credit(value: int) -> void:
	exchange_ready -= value
	coins += value
	wallet_changed.emit()


## 1회에 쓰는 크레딧.
func play_cost() -> int:
	return Data.BET[level("bet")]


func can_play() -> bool:
	return level("card") > 0 or coins >= play_cost()


func pay_play() -> bool:
	if level("card") > 0:
		return true
	if coins < play_cost():
		return false
	coins -= play_cost()
	wallet_changed.emit()
	return true


# ------------------------------------------------------------------ 인형
func roll_doll(kind: String) -> int:
	var chances := Data.grade_chances(level("shop"), level("luck"))
	var pick := randf()
	var grade := 0
	for i in chances.size():
		pick -= chances[i]
		if pick <= 0.0:
			grade = i
			break
	var options := Data.dolls_of(kind).filter(func(doll: int) -> bool: return Data.DOLLS[doll].grade == grade)
	return options.pick_random()


func win_doll(doll: int) -> void:
	var info := Data.DOLLS[doll]
	collected[doll] += 1
	total_dolls += 1
	var step := Data.ALBUM_STEPS.find(collected[doll])
	if step >= 0:
		_income_factor = -1.0
		album_reached.emit(doll, step)
	var types := ["win", "win_" + info.kind]
	for grade in range(1, int(info.grade) + 1):
		types.append("grade_%d" % grade)
	progress_missions(types, 1.0)
	doll_won.emit(doll, info.kind)
	if not goal_done and total_dolls >= Data.GOAL:
		goal_done = true
		goal_reached.emit()


func bag_size() -> int:
	return Data.BAG_SIZE[level("bag")]


func take_to_bag(doll: int) -> bool:
	if bag.size() >= bag_size():
		return false
	bag.append(doll)
	bag_changed.emit()
	return true


## 인형을 팔고 받은 스타를 돌려준다.
func sell(doll: int) -> float:
	var worth := doll_price(doll) + _change
	var price := floorf(worth + 0.0001)
	_change = maxf(0.0, worth - price)
	total_sold += 1
	add_money(price)
	progress_missions(["sell"], 1.0)
	doll_sold.emit(doll, price)
	return price


## 가방에서 가장 나중에 넣은 인형을 꺼낸다.
func take_from_bag() -> int:
	var doll: int = bag.pop_back()
	bag_changed.emit()
	return doll


func sell_from_bag() -> float:
	return sell(take_from_bag())


## 가방 위로 보이는 인형. 맨 앞이 가장 나중에 넣은 인형이다.
func bag_top() -> Array[int]:
	var top := bag.slice(-3)
	top.reverse()
	return top


func tray(key: String) -> Array:
	if not trays.has(key):
		trays[key] = []
	return trays[key]


func add_to_tray(key: String, doll: int) -> void:
	tray(key).append(doll)
	tray_changed.emit(key)


## 기계 앞에 나온 인형을 하나 꺼낸다. 없으면 -1.
func take_from_tray(key: String) -> int:
	if tray(key).is_empty():
		return -1
	var doll: int = trays[key].pop_front()
	tray_changed.emit(key)
	return doll


# ------------------------------------------------------------------ 미션
const MISSION_SLOTS := 3
## 미션에 필요한 인형 값 대비 보상의 비율.
const MISSION_REWARD := 0.25
const YUT_MISSION := 0.2


func fill_missions() -> void:
	while missions.size() < MISSION_SLOTS:
		missions.append(_new_mission())
	missions_changed.emit()


func _new_mission() -> Dictionary:
	var types: Array[String] = ["win", "sell", "earn"]
	for kind in Data.KINDS:
		if has_machine(kind):
			types.append("win_" + kind)
	for grade in range(1, Data.top_grade(level("shop")) + 1):
		if grade <= 3 or level("luck") >= grade - 2:
			types.append("grade_%d" % grade)
	for mission in missions:
		types.erase(mission.type)
	var type: String = types.pick_random()
	# 진행할수록 목표가 커진다.
	var scale := 1.0 + sqrt(float(total_dolls)) / 4.0
	var amount := 0.0
	var dolls := 0.0
	match type.get_slice("_", 0):
		"win", "sell":
			amount = roundf(randf_range(5.0, 9.0) * scale)
			dolls = amount
			if type == "win_yut":
				# 윷놀이는 인형을 적게 주는 대신 귀한 인형을 준다.
				amount = maxf(1.0, roundf(amount * YUT_MISSION))
		"earn":
			dolls = roundf(randf_range(5.0, 9.0) * scale)
			amount = Data.nice(dolls * mean_price())
		"grade":
			var grade := int(type.get_slice("_", 1))
			var chances := Data.grade_chances(level("shop"), level("luck"))
			var chance := 0.0
			for i in range(grade, chances.size()):
				chance += chances[i]
			amount = maxf(1.0, roundf(randf_range(6.0, 11.0) * scale * chance))
			dolls = clampf(amount / chance, 5.0, 14.0 * scale)
	return {"type": type, "goal": amount, "now": 0.0, "reward": Data.nice(maxf(Data.BASE_PRICE, dolls * mean_price() * MISSION_REWARD))}


## 할 일과 진행 상황. 예: 인형 12개 뽑기 (9/12)
static func mission_text(mission: Dictionary) -> String:
	return "%s (%s/%s)" % [_mission_task(mission), Data.short(mission.now), Data.short(mission.goal)]


static func _mission_task(mission: Dictionary) -> String:
	var goal: float = mission.goal
	var type: String = mission.type
	if type == "earn":
		return "%s 벌기" % Data.short(goal)
	if type == "sell":
		return "인형 %d개 판매하기" % int(goal)
	if type == "win":
		return "인형 %d개 뽑기" % int(goal)
	var tail := type.get_slice("_", 1)
	if type.begins_with("win_"):
		return "%s 인형 %d개 뽑기" % [Data.with_ro(Data.MACHINES[tail].name), int(goal)]
	var grade := int(tail)
	return "%s 등급%s 인형 %d개 뽑기" % [Data.GRADES[grade], "" if grade == Data.GRADES.size() - 1 else " 이상", int(goal)]


func progress_missions(types: Array, amount: float) -> void:
	var changed := false
	for mission in missions:
		if types.has(mission.type):
			mission.now = minf(mission.goal, mission.now + amount)
			changed = true
	if changed:
		_finish_missions()
		missions_changed.emit()


## 다 채운 미션은 바로 보상을 주고 새 미션으로 바꾼다.
func _finish_missions() -> void:
	for i in missions.size():
		if missions[i].now < missions[i].goal:
			continue
		var reward: float = missions[i].reward
		missions_done += 1
		missions[i] = _new_mission()
		money += reward
		total_earned += reward
		money_changed.emit()
		mission_done.emit(i, reward)


# ------------------------------------------------------------------ 길 안내
func knows(step: String) -> bool:
	return learned.has(step)


func learn(step: String) -> void:
	if not learned.has(step):
		learned.append(step)


# ------------------------------------------------------------------ 서랍장
func set_cell(index: int, field: String, value: int) -> void:
	if visiting:
		Net.ask_cell(index, field, value)
		return
	drawer[index][field] = value
	drawer_changed.emit(index)


func clear_cell(index: int) -> void:
	if visiting:
		Net.ask_cell(index, "", 0)
		return
	drawer[index] = empty_cell(index)
	drawer_changed.emit(index)


## 서랍장에 놓을 수 있는 값인지 확인한다.
func is_cell_value(index: int, field: String, value: int) -> bool:
	if index < 0 or index >= DRAWER_CELLS:
		return false
	match field:
		"doll": return value == -1 or (value >= 0 and value < Data.DOLLS.size() and collected[value] > 0)
		"wear": return value >= 0 and value < Data.WEARS.size()
		"prop": return value >= 0 and value < Data.PROPS.size()
		"paper": return value >= 0 and value < Data.WALLPAPERS.size()
		"wear_color", "paper_color": return value >= 0 and value < Data.PALETTE.size()
	return false


# ------------------------------------------------------------------ 함께하기
## 함께하는 모두가 똑같이 갖는 상태. 이름마다 따로 비교해 바뀐 것만 보낸다.
func shared() -> Dictionary:
	var boxes := {}
	for key: String in trays:
		# 벨트 위의 인형은 가게마다 따로 움직여 보여 준다.
		if not key.begins_with("belt"):
			boxes[key] = trays[key]
	return {
		"money": money, "levels": levels, "collected": collected, "trays": boxes, "missions": missions, "drawer": drawer,
		"totals": [total_dolls, total_sold, total_earned, missions_done, goal_done],
	}


## 방 주인이 보낸 바뀐 상태를 받아들이고, 직접 바꾼 것처럼 화면에 알린다.
func apply_shared(news: Dictionary) -> void:
	var old_levels := levels
	var old_collected := collected
	var old_drawer := drawer
	var had_goal := goal_done
	money = news.get("money", money)
	levels = news.get("levels", levels)
	if news.has("collected"):
		collected = []
		collected.assign(news.collected)
	if news.has("totals"):
		total_dolls = news.totals[0]
		total_sold = news.totals[1]
		total_earned = news.totals[2]
		missions_done = news.totals[3]
		goal_done = news.totals[4]
	if news.has("missions"):
		missions.assign(news.missions)
	if news.has("drawer"):
		drawer = []
		drawer.assign(news.drawer)
	_income_factor = -1.0
	if news.has("trays"):
		for key: String in news.trays:
			if tray(key) != news.trays[key]:
				trays[key] = news.trays[key]
				tray_changed.emit(key)
	if news.has("money"):
		money_changed.emit()
	for id: String in levels:
		if old_levels.get(id, 0) != levels[id]:
			upgraded.emit(id)
	for doll in collected.size():
		var before := old_collected[doll]
		if collected[doll] <= before:
			continue
		for step in Data.ALBUM_STEPS.size():
			if before < Data.ALBUM_STEPS[step] and collected[doll] >= Data.ALBUM_STEPS[step]:
				album_reached.emit(doll, step)
		doll_won.emit(doll, Data.DOLLS[doll].kind)
	if news.has("missions"):
		missions_changed.emit()
	for i in drawer.size():
		if old_drawer[i] != drawer[i]:
			drawer_changed.emit(i)
	if goal_done and not had_goal:
		goal_reached.emit()


## 사람마다 따로 갖는 것. 가방은 방 주인이 직접 센다.
func personal() -> Dictionary:
	return {"bill": bill, "coins": coins, "exchange_left": exchange_left, "exchange_ready": exchange_ready, "learned": learned}


## 손님의 기록. 처음 온 손님이면 빈 지갑과 빈손으로 시작한다.
func guest(id: String) -> Dictionary:
	var record: Dictionary = guests.get(id, {})
	# 다시 넣어 가장 최근에 온 손님이 맨 뒤에 있게 한다.
	guests.erase(id)
	guests[id] = record
	while guests.size() > MAX_GUESTS:
		guests.erase(guests.keys()[0])
	record.merge({"name": "", "bill": 0, "coins": 0, "exchange_left": 0, "exchange_ready": 0, "bag": [], "learned": []})
	return record


## 손님이 보낸 지폐와 크레딧을 기록에 적는다.
static func update_guest(record: Dictionary, news: Dictionary) -> void:
	for key: String in ["bill", "coins", "exchange_left", "exchange_ready"]:
		if news.get(key) is int:
			record[key] = clampi(news[key], 0, 1_000_000_000)
	if news.get("learned") is Array:
		record.learned = news.learned.filter(func(step: Variant) -> bool: return step is String and step.length() < 20).slice(0, 30)


## 다른 사람의 가게로 들어간다. 설정과 이미 해 본 일은 내 것을 그대로 쓴다.
func visit(data: Dictionary) -> void:
	var kept := settings.duplicate()
	var known := learned.duplicate()
	from_dict(data)
	settings = kept
	for step in known:
		learn(step)
	visiting = true


## 내 가게로 돌아온다.
func go_home() -> void:
	visiting = false
	started = false
	players = 1
	var kept := settings.duplicate()
	if not load_game():
		reset()
	settings = kept


# ------------------------------------------------------------------ 저장
func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION, "money": money, "bill": bill, "coins": coins, "bag": bag, "levels": levels,
		"exchange_left": exchange_left, "exchange_ready": exchange_ready, "learned": learned,
		"collected": _collected_by_id(), "total_dolls": total_dolls, "total_sold": total_sold, "total_earned": total_earned,
		"play_seconds": play_seconds, "goal_done": goal_done, "trays": trays, "machines": machine_states,
		"missions": missions, "missions_done": missions_done, "drawer": drawer, "settings": settings, "guests": guests,
	}


func _collected_by_id() -> Dictionary:
	var result := {}
	for i in Data.DOLLS.size():
		result[Data.DOLLS[i].id] = collected[i]
	return result


func from_dict(data: Dictionary) -> void:
	reset()
	data = _upgrade_save(data)
	money = float(data.get("money", 0.0))
	bill = int(data.get("bill", 0))
	coins = int(data.get("coins", 0))
	exchange_left = int(data.get("exchange_left", 0))
	exchange_ready = int(data.get("exchange_ready", 0))
	learned.assign(data.get("learned", []))
	bag.assign(_valid_dolls(data.get("bag", [])))
	var saved_levels: Dictionary = data.get("levels", {})
	for item in Data.UPGRADES:
		levels[item.id] = clampi(int(saved_levels.get(item.id, 0)), 0, item.max)
	var saved_collected: Dictionary = data.get("collected", {})
	for i in Data.DOLLS.size():
		collected[i] = int(saved_collected.get(Data.DOLLS[i].id, 0))
	total_dolls = int(data.get("total_dolls", 0))
	total_sold = int(data.get("total_sold", 0))
	total_earned = float(data.get("total_earned", 0.0))
	play_seconds = float(data.get("play_seconds", 0.0))
	goal_done = bool(data.get("goal_done", false))
	for key: String in data.get("trays", {}):
		trays[key] = _valid_dolls(data.trays[key])
	machine_states = data.get("machines", {})
	var saved_missions: Array = data.get("missions", [])
	if not saved_missions.is_empty():
		missions.assign(saved_missions)
	missions_done = int(data.get("missions_done", 0))
	var saved_drawer: Array = data.get("drawer", [])
	for i in mini(saved_drawer.size(), DRAWER_CELLS):
		for field: String in drawer[i]:
			drawer[i][field] = int(saved_drawer[i].get(field, drawer[i][field]))
	var saved_settings: Dictionary = data.get("settings", {})
	for key: String in settings:
		settings[key] = saved_settings.get(key, settings[key])
	_load_guests(data.get("guests", {}))
	_income_factor = -1.0
	fill_missions()
	_finish_missions()


func _load_guests(saved: Dictionary) -> void:
	for id: String in saved:
		var record := guest(id)
		var old: Dictionary = saved[id]
		record.name = str(old.get("name", ""))
		for key: String in ["bill", "coins", "exchange_left", "exchange_ready"]:
			record[key] = int(old.get(key, 0))
		record.bag = _valid_dolls(old.get("bag", []))
		record.learned = old.get("learned", [])


## 예전 버전의 저장 내용을 지금 형식으로 바꾼다. 원래 내용은 건드리지 않는다.
static func _upgrade_save(old: Dictionary) -> Dictionary:
	var version := int(old.get("version", 1))
	if version >= SAVE_VERSION:
		return old
	var data := old.duplicate(true)
	if version < 3:
		_split_upgrades(data, version)
	# 한 줄에 놓는 인형 수가 달라진 밀어내기는 새로 채운다.
	for key: String in ["push", "auto_push"]:
		(data.get("machines", {}) as Dictionary).erase(key)
	# 이미 해 본 일은 다시 안내하지 않는다.
	if int(data.get("total_sold", 0)) > 0:
		data.learned = ["atm", "exchange", "pickup", "counter"] + Data.KINDS.filter(
			func(kind: String) -> bool: return int(data.get("levels", {}).get("shop", 0)) >= int(Data.MACHINES[kind].shop))
	return data


## 스타를 정수로 바꾸고, 모든 기계가 함께 쓰던 업그레이드를 기계마다 나눈다.
static func _split_upgrades(data: Dictionary, version: int) -> void:
	if version < 2:
		# 돈을 원으로 저장하던 파일
		for key: String in ["money", "total_earned"]:
			data[key] = float(data.get(key, 0.0)) / 100.0
		data.coins = int(data.get("coins", 0)) / Data.WON_PER_CREDIT
		for mission: Dictionary in data.get("missions", []):
			for key: String in ["reward", "goal", "now"] if mission.type == "earn" else ["reward"]:
				mission[key] /= 100.0
	for key: String in ["money", "total_earned"]:
		data[key] = roundf(float(data.get(key, 0.0)))
	for mission: Dictionary in data.get("missions", []):
		for key: String in ["reward", "goal"]:
			mission[key] = maxf(1.0, roundf(mission[key]))
		mission.now = floorf(mission.now)
	var levels: Dictionary = data.get("levels", {})
	var count := int(levels.get("count", 0))
	for id: String in ["claw_count", "push_lines", "gun_lines"]:
		levels[id] = count
	for kind in Data.KINDS:
		levels[kind + "_wait"] = levels.get("auto_wait", 0) if int(levels.get("auto_" + kind, 0)) > 0 else 0
	# 5단계였던 판매 가격은 배율이 같거나 조금 더 높은 단계로 옮긴다.
	levels.price = [0, 2, 4, 6, 9, 10][clampi(int(levels.get("price", 0)), 0, 5)]
	# 혼자 플레이할 때는 쓸 수 없게 된 추가 기계는 값을 돌려주고, 나와 있던 인형은 첫 기계로 옮긴다.
	data.money += 10.0 * int(levels.get("claw_add", 0))
	levels.claw_add = 0
	data.levels = levels
	var trays: Dictionary = data.get("trays", {})
	for key: String in trays.keys():
		if key.begins_with("claw_") or key == "belt_front":
			trays["claw"] = trays.get("claw", []) + trays[key]
			trays.erase(key)
	data.trays = trays
	# 인형을 놓는 자리가 달라진 기계는 새로 채운다.
	var machines: Dictionary = data.get("machines", {})
	for key: String in machines.keys():
		var kind := key.trim_prefix("auto_")
		if kind == "clip" and count == 0:
			var state: Dictionary = machines[key]
			machines[key] = {"pins": state.get("rows", [[]])[0], "angle": state.get("angles", [0.0])[0]}
		elif key.begins_with("claw_") or (count > 0 and kind != "claw"):
			machines.erase(key)
	data.machines = machines


static func _valid_dolls(list: Array) -> Array:
	return list.map(func(value: Variant) -> int: return int(value)).filter(
		func(doll: int) -> bool: return doll >= 0 and doll < Data.DOLLS.size())


func save_game() -> void:
	_autosave = 0.0
	if not saving_enabled or visiting:
		return
	saving.emit()
	# 쓰는 도중 꺼져도 기존 저장이 남도록 임시 파일을 만든 뒤 바꾼다.
	var temp := save_path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_error("저장 실패: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(to_dict()))
	file.close()
	if FileAccess.file_exists(save_path):
		DirAccess.copy_absolute(save_path, save_path + ".bak")
	DirAccess.rename_absolute(temp, save_path)


func load_game() -> bool:
	for path: String in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary:
			from_dict(data)
			return true
		push_warning("저장 파일을 읽을 수 없어 백업을 확인합니다: %s" % path)
	return false


func erase_save() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(save_path + suffix):
			DirAccess.remove_absolute(save_path + suffix)
	var kept := settings.duplicate()
	reset()
	settings = kept
