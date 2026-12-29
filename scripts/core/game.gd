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

## 2: 판매 수입을 원 대신 스타(1/100)로, 동전을 원 대신 크레딧(100원 = 1)으로 센다.
## 3: 스타를 정수로 세고, 인형 수와 자동 기계의 대기시간 업그레이드를 기계마다 나눈다.
const SAVE_VERSION := 3
const AUTOSAVE_SECONDS := 15.0
const DRAWER_CELLS := 12

var save_path := "user://save.json"

## 지금 함께 플레이하는 인원. 저장하지 않는다.
var players := 1

var money := 0.0
var bill := 0
var coins := 0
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
var settings := {"music": 0.6, "sound": 0.8, "look": 1.0, "guide": true, "fullscreen": false}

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
	play_seconds += delta
	_autosave += delta
	if _autosave >= AUTOSAVE_SECONDS:
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
		get_tree().quit()


func reset() -> void:
	money = 0.0
	bill = 0
	coins = 0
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


## 기계를 해금하지 않았거나, 먼저 끝내야 할 업그레이드가 남았거나, 인원이 모자라면 잠긴다. 잠긴 업그레이드는 화면에 나오지 않는다.
func is_locked(id: String) -> bool:
	var item := Data.upgrade(id)
	if item.has("kind") and not has_machine(item.kind):
		return true
	if item.has("players") and not is_max(id) and level(id) >= players - 1:
		return true
	return item.has("need") and not item.need.all(is_max)


func can_buy(id: String) -> bool:
	return not is_max(id) and not is_locked(id) and money >= cost(id)


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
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


## 지폐로 크레딧 동전 1개를 바꾼다. 남은 지폐가 없으면 false.
func exchange_coin() -> bool:
	if bill <= 0:
		return false
	var value := mini(Data.COIN_VALUE[level("coin")], bill / Data.WON_PER_CREDIT)
	bill -= value * Data.WON_PER_CREDIT
	coins += value
	wallet_changed.emit()
	return true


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


func sell_from_bag() -> float:
	var doll: int = bag.pop_back()
	bag_changed.emit()
	return sell(doll)


func tray(key: String) -> Array:
	if not trays.has(key):
		trays[key] = []
	return trays[key]


# ------------------------------------------------------------------ 미션
const MISSION_SLOTS := 3
## 미션에 필요한 인형 값 대비 보상의 비율.
const MISSION_REWARD := 0.25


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


static func mission_text(mission: Dictionary) -> String:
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


# ------------------------------------------------------------------ 서랍장
func set_cell(index: int, field: String, value: int) -> void:
	drawer[index][field] = value
	drawer_changed.emit(index)


# ------------------------------------------------------------------ 저장
func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION, "money": money, "bill": bill, "coins": coins, "bag": bag, "levels": levels,
		"collected": _collected_by_id(), "total_dolls": total_dolls, "total_sold": total_sold, "total_earned": total_earned,
		"play_seconds": play_seconds, "goal_done": goal_done, "trays": trays, "machines": machine_states,
		"missions": missions, "missions_done": missions_done, "drawer": drawer, "settings": settings,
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
	settings.merge(data.get("settings", {}), true)
	_income_factor = -1.0
	fill_missions()
	_finish_missions()


## 예전 버전의 저장 내용을 지금 형식으로 바꾼다. 원래 내용은 건드리지 않는다.
static func _upgrade_save(old: Dictionary) -> Dictionary:
	var version := int(old.get("version", 1))
	if version >= SAVE_VERSION:
		return old
	var data := old.duplicate(true)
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
	return data


static func _valid_dolls(list: Array) -> Array:
	return list.map(func(value: Variant) -> int: return int(value)).filter(
		func(doll: int) -> bool: return doll >= 0 and doll < Data.DOLLS.size())


func save_game() -> void:
	_autosave = 0.0
	if not saving_enabled:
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
