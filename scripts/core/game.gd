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
signal goal_reached
signal drawer_changed(cell: int)
signal toast(text: String, color: Color)

const SAVE_VERSION := 1
const AUTOSAVE_SECONDS := 15.0
const DRAWER_CELLS := 12

var save_path := "user://save.json"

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
var settings := {"music": 0.6, "sound": 0.8, "guide": true, "fullscreen": false}

## 기계와 컨베이어가 저장 직전에 자신의 상태를 machine_states, trays에 적는다.
signal saving

var saving_enabled := true
var _autosave := 0.0
var _income_factor := -1.0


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


func has_any_auto() -> bool:
	return Data.KINDS.any(func(kind: String) -> bool: return level("auto_" + kind) > 0)


## 아직 살 수 없는 이유. 살 수 있으면 빈 문자열을 돌려준다.
func lock_reason(id: String) -> String:
	var item := Data.upgrade(id)
	if item.has("kind") and not has_machine(item.kind):
		return "%s 이전하면 열려요" % Data.with_ro(Data.SHOPS[Data.MACHINES[item.kind].shop])
	if item.has("any_auto") and not has_any_auto():
		return "자동 기계를 먼저\n설치하세요"
	if item.has("need"):
		var missing: Array[String] = []
		for other: String in item.need:
			if not is_max(other):
				missing.append(Data.upgrade(other).name)
		if not missing.is_empty():
			return "%s\n업그레이드를 먼저 끝내세요" % "·".join(missing)
	return ""


func can_buy(id: String) -> bool:
	return not is_max(id) and lock_reason(id).is_empty() and money >= cost(id)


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
		_income_factor = Data.PRICE_MULT[level("price")] * pow(2.0, level("shop")) * (1.0 + album_percent() / 100.0)
	return _income_factor


func doll_price(doll: int) -> float:
	var info := Data.DOLLS[doll]
	return roundf(Data.BASE_PRICE * Data.GRADE_VALUE[info.grade] * Data.MACHINES[info.kind].mult * income_factor() / 10.0) * 10.0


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
	progress_missions("earn", amount)
	money_changed.emit()


func withdraw() -> bool:
	if bill > 0 or level("card") > 0:
		return false
	bill = Data.ATM_BILL[level("atm")]
	wallet_changed.emit()
	return true


## 지폐에서 동전 1개를 바꾼다. 남은 지폐가 없으면 false.
func exchange_coin() -> bool:
	if bill <= 0:
		return false
	var value := mini(Data.COIN_VALUE[level("coin")], bill)
	bill -= value
	coins += value
	wallet_changed.emit()
	return true


func can_play() -> bool:
	return level("card") > 0 or coins >= Data.PLAY_COST


func pay_play() -> bool:
	if level("card") > 0:
		return true
	if coins < Data.PLAY_COST:
		return false
	coins -= Data.PLAY_COST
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
	progress_missions("win", 1.0)
	progress_missions("win_" + info.kind, 1.0)
	for grade in range(1, int(info.grade) + 1):
		progress_missions("grade_%d" % grade, 1.0)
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


func sell(doll: int) -> float:
	var price := doll_price(doll)
	total_sold += 1
	add_money(price)
	progress_missions("sell", 1.0)
	doll_sold.emit(doll, price)
	return price


func sell_from_bag() -> int:
	if bag.is_empty():
		return -1
	var doll: int = bag.pop_back()
	bag_changed.emit()
	sell(doll)
	return doll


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
	return {"type": type, "goal": amount, "now": 0.0, "reward": Data.nice(maxf(500.0, dolls * mean_price() * MISSION_REWARD))}


static func mission_text(mission: Dictionary) -> String:
	var goal: float = mission.goal
	var type: String = mission.type
	if type == "earn":
		return "%s 벌기" % Data.money(goal)
	if type == "sell":
		return "인형 %d개 판매하기" % int(goal)
	if type == "win":
		return "인형 %d개 뽑기" % int(goal)
	var tail := type.get_slice("_", 1)
	if type.begins_with("win_"):
		return "%s 인형 %d개 뽑기" % [Data.with_ro(Data.MACHINES[tail].name), int(goal)]
	var grade := int(tail)
	return "%s 등급%s 인형 %d개 뽑기" % [Data.GRADES[grade], "" if grade == Data.GRADES.size() - 1 else " 이상", int(goal)]


func progress_missions(type: String, amount: float) -> void:
	var changed := false
	for mission in missions:
		if mission.type == type and mission.now < mission.goal:
			mission.now = minf(mission.goal, mission.now + amount)
			changed = true
	if changed:
		missions_changed.emit()


func claim_mission(index: int) -> bool:
	if index >= missions.size() or missions[index].now < missions[index].goal:
		return false
	var reward: float = missions[index].reward
	missions_done += 1
	missions[index] = _new_mission()
	money += reward
	total_earned += reward
	money_changed.emit()
	missions_changed.emit()
	toast.emit("미션 보상 +%s" % Data.money(reward), Color("ffb84d"))
	return true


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
