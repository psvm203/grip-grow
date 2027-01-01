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
## 피버 타임이 시작되거나 끝났다.
signal fever_changed(on: bool)
## 손님이 오거나, 주문한 인형을 모두 받거나(happy), 그냥 돌아갔다.
signal order_changed(happy: bool)
signal hider_changed
## 행운이 다른 기계로 옮겨 갔거나 떠났다.
signal lucky_changed

## 2: 판매 수입을 원 대신 스타(1/100)로, 동전을 원 대신 크레딧(100원 = 1)으로 센다.
## 3: 스타를 정수로 세고, 인형 수와 자동 기계의 대기시간 업그레이드를 기계마다 나눈다.
## 4: 밀어내기 한 줄이 4개로 바뀌고, 길 안내를 한 번씩만 보여 준다.
## 5: 따로 놓던 자동 기계 대신 인형 점원이 원래 기계를 조작한다.
## 6: 교환이 끝날 때까지 교환기 앞에서 기다리므로, 교환기에 남겨 두던 돈과 크레딧이 없어졌다.
## 7: 손님이 인형을 여러 개 주문한다. 선물 풍선, 뽑기 대회, 돌림판, 스티커 북이 없어졌다.
## 8: 가게를 옮겨도 인형값이 2배가 되지 않는다. 컨베이어 대신 거북이 직원이 인형을 나르고, 행운은 기계 한 대에만 온다.
## 9: 지역이 일곱 곳으로 늘고 차례가 바뀌었다. 다트와 볼링의 인형이 늘어 반짝이 인형의 번호가 밀렸다. 기계는 종류마다 2대까지만 놓는다.
## 10: 거북이 수레 업그레이드가 없어지고, 수레의 크기가 인형 가방을 따른다.
const SAVE_VERSION := 10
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
## 기계 시험장에 와 있는지. 여기에서 한 일은 저장하지 않는다.
var practicing := false
## 시험장에서 있는 곳. TRIAL_ROOM이면 시험할 기계를 모아 둔 방이고, 0부터는 그 지역의 가게다.
const TRIAL_ROOM := -1
var practice_place := TRIAL_ROOM
var _events_before := true
var quitting := false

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
## 가게를 비운 시간(초). 다시 시작할 때 그동안 점원이 번 스타를 받는다.
var away := 0.0
var goal_done := false
var trays := {}
var machine_states := {}
var missions: Array[Dictionary] = []
var missions_done := 0
## 미션을 고르는 가게 단계와, 그 목록(Data.MISSIONS)에서 아직 꺼내지 않은 미션의 번호들, 목록을 마친 뒤에 꺼낸 미션의 수. 방 주인만 쓴다.
var mission_stage := -1
var mission_left: Array[int] = []
var mission_round := 0
## 이어서 해야 하는 미션을 사람마다 어디까지 했는지: 종류 → {사람: 횟수}.
var _tries := {}
## 이어서 한 횟수 가운데 이미 미션에 다 쓴 만큼: 종류 → {사람: 횟수}.
var _spent := {}
var drawer: Array[Dictionary] = []
## 이미 해 봐서 더는 길을 안내하지 않는 일.
var learned: Array[String] = []
## 피버 타임까지 뽑은 인형 수, 지금까지 피버 타임을 연 횟수, 불빛을 새로 채우기 시작했을 때의 인원, 남은 시간(초).
var heat := 0
var fevers := 0
var fever_crowd := 1
var fever_left := 0.0
## 손님의 주문: {"id", "wants": [[원하는 인형, 남은 수], ...], "who": 손님의 모습, "wear", "color"}. 손님이 없으면 비어 있다.
var order := {}
## 손님이 더 기다리는 시간이나, 다음 손님이 올 때까지 남은 시간(초).
var order_wait := 0.0
var orders_done := 0
## 소품 뒤에 숨은 인형: {id, doll, spot(어느 소품인지, 0~1)}. 숨지 않았으면 비어 있다.
var hider := {}
var hider_wait := 0.0
## 행운이 온 기계(없으면 빈칸)와 남은 시간, 다음 행운까지 남은 시간.
var lucky := ""
var lucky_left := 0.0
var lucky_wait := 0.0
## 기계마다 요즘 사람이 쓴 시간(초). 방 주인만 센다.
var used := {}
## 마지막 반짝이 인형 뒤로 나온 인형 수.
var shiny_wait := 0
## 내 가게에 놀러 왔던 손님의 지폐, 크레딧, 가방. 다시 오면 돌려준다.
var guests := {}
var settings := {"music": 0.6, "sound": 0.8, "look": 1.0, "fullscreen": false, "third": false}

## 기계가 저장 직전에 자신의 상태를 machine_states에 적는다.
signal saving

var saving_enabled := true
## 피버 타임과 손님, 반짝이 인형이 저절로 나오는지. 정해진 값을 확인하는 검사에서는 끈다.
var events_enabled := true
var _autosave := 0.0
var _income_factor := -1.0
## 판매 가격에서 1스타가 되지 못한 나머지. 다음 판매에 더한다.
var _change := 0.0
## 마지막으로 판 인형으로 마친 미션의 보상.
var sale_reward := 0.0
var _orders := 0
var _hiders := 0


func _ready() -> void:
	reset()
	get_tree().auto_accept_quit = false


func _process(delta: float) -> void:
	if not started:
		return
	play_seconds += delta
	_autosave += delta
	_run_fever(delta)
	_run_luck(delta)
	if not visiting:
		_run_visitors(delta)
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
	bag = []
	levels = {}
	for item in Data.UPGRADES:
		levels[item.id] = 0
	collected = []
	collected.resize(Data.GIFT)
	collected.fill(0)
	total_dolls = 0
	total_sold = 0
	total_earned = 0.0
	play_seconds = 0.0
	away = 0.0
	goal_done = false
	trays = {}
	machine_states = {}
	missions = []
	missions_done = 0
	mission_stage = -1
	mission_left = []
	mission_round = 0
	_tries = {}
	_spent = {}
	learned = []
	guests = {}
	heat = 0
	fevers = 0
	fever_crowd = players
	fever_left = 0.0
	order = {}
	order_wait = 25.0
	orders_done = 0
	hider = {}
	hider_wait = 110.0
	lucky = ""
	lucky_left = 0.0
	lucky_wait = 40.0
	used = {}
	# 첫 반짝이 인형은 조금 일찍 만난다.
	shiny_wait = 45
	_change = 0.0
	sale_reward = 0.0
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
	return Data.MACHINES.has(kind) and level("shop") >= int(Data.MACHINES[kind].shop)


## 기계를 해금하지 않았거나, 먼저 끝내야 할 업그레이드가 남았으면 잠긴다. 시험 기계의 업그레이드는 시험장에서만 열린다. 잠긴 업그레이드는 화면에 나오지 않는다.
func is_locked(id: String) -> bool:
	var item := Data.upgrade(id)
	if item.has("kind") and not (in_trial_room() if TrialMachine.KINDS.has(item.kind) else has_machine(item.kind)):
		return true
	return item.has("need") and not item.need.all(is_max)


## 화면에는 보이지만 먼저 갖춰야 할 것이 있는 업그레이드의 조건. 바로 살 수 있으면 비어 있다.
## 혼자서는 기계를 함께 돌릴 점원이 있어야 한 대 더 놓을 수 있고, 가게를 옮기려면 지금 지역의 인형을 종류마다 하나씩은 뽑아야 한다.
func missing(id: String) -> String:
	if is_max(id):
		return ""
	if id == "shop":
		var dolls := local_dolls()
		var found := dolls.filter(func(doll: int) -> bool: return collected[doll] > 0).size()
		return "" if found == dolls.size() else "이 지역 인형 모두 뽑기 (%d/%d)" % [found, dolls.size()]
	var first: String = Data.upgrade(id).get("alone", "")
	return "%s 필요" % Data.upgrade(first).name if not first.is_empty() and players < 2 and level(first) == 0 else ""


## 지금 지역에서 처음 나온 기계들.
func local_kinds() -> Array:
	return Data.KINDS.filter(func(kind: String) -> bool: return int(Data.MACHINES[kind].shop) == level("shop"))


## 지금 지역에서 처음 나온 기계들의 인형 가운데 이 지역에서 뽑을 수 있는 것. 종류마다 하나씩 뽑으면 다음 지역으로 옮길 수 있다.
func local_dolls() -> Array[int]:
	var result: Array[int] = []
	for kind: String in local_kinds():
		result.append_array(Data.dolls_of(kind).filter(func(doll: int) -> bool: return int(Data.DOLLS[doll].grade) <= Data.top_grade(level("shop"))))
	return result


func can_buy(id: String) -> bool:
	return not is_max(id) and not is_locked(id) and missing(id).is_empty() and money >= cost(id)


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
	for doll in collected.size():
		for step in album_steps(doll):
			percent += Data.ALBUM_BONUS[step]
	return percent


## 한 기계의 인형을 몇 종류 모았는지.
func set_count(kind: String, counts := collected) -> int:
	return Data.dolls_of(kind).filter(func(doll: int) -> bool: return counts[doll] > 0).size()


## 도감에서 지금까지 채운 단계 수. 반짝이 인형은 모으기만 하고 단계를 세지 않는다.
func album_steps(doll: int) -> int:
	if Data.is_shiny(doll):
		return 0
	return Data.ALBUM_STEPS.filter(func(goal: int) -> bool: return collected[doll] >= goal).size()


## 도감과 지역이 더해 주는 수입(%).
func bonus_percent() -> int:
	return album_percent() + Data.SHOP_BONUS * level("shop")


## 도감을 채운 정도(0~1). 모든 인형을 100개씩 모아야 1이 된다.
func album_progress() -> float:
	var most: int = Data.ALBUM_STEPS[-1]
	var sum := 0
	for doll in Data.PLAIN_DOLLS.size():
		sum += mini(collected[doll], most)
	return float(sum) / (Data.PLAIN_DOLLS.size() * most)


func income_factor() -> float:
	if _income_factor < 0.0:
		_income_factor = Data.PRICE_MULT[level("price")] * Data.BET[level("bet")] * (1.0 + bonus_percent() / 100.0)
	return _income_factor


## 인형의 정확한 가치. 실제로 받는 스타는 정수이고, 소수점 아래는 모아 두었다가 다음 판매에 더한다.
func doll_price(doll: int) -> float:
	var info := Data.DOLLS[doll]
	return Data.BASE_PRICE * Data.worth(doll) * Data.MACHINES[info.kind].mult * income_factor()


## 소품을 건드리면 나오는 스타.
func tip_stars() -> float:
	return Data.nice(maxf(1.0, mean_price() * Data.TIP_WORTH))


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


## 소품에서 나온 스타를 받는다. 최근 수입과 미션에는 넣지 않는다.
func take_tip() -> float:
	return _gift(tip_stars())


func _gift(stars: float) -> float:
	money += stars
	total_earned += stars
	money_changed.emit()
	return stars


## 가게를 비운 동안 인형 점원이 번 스타를 받는다. 최근 수입과 미션에는 넣지 않는다.
func take_away_income() -> float:
	var dolls := 0.0
	for kind in Data.KINDS:
		if level(kind + "_clerk") > 0:
			dolls += away / (Data.clerk_rest(level(kind + "_wait")) + Data.AWAY_TRY) * Data.AWAY_LUCK
	away = 0.0
	return 0.0 if dolls < 1.0 or visiting else _gift(Data.nice(dolls * mean_price()))


## 기계를 할 수 있을 만큼 크레딧이 있으면 손이 차서 더 인출하지 않는다.
func can_withdraw() -> bool:
	return bill == 0 and coins < play_cost() and level("card") == 0


func withdraw() -> bool:
	if not can_withdraw():
		return false
	bill = Data.ATM_BILL[level("atm")]
	wallet_changed.emit()
	return true


## 들고 있는 지폐를 바꾸면 나올 동전들. 큰 동전부터 나온다.
func exchange_coins() -> Array[int]:
	var result: Array[int] = []
	var left := bill / Data.WON_PER_CREDIT
	while left > 0:
		result.append(next_credit(left))
		left -= result[-1]
	return result


## 들고 있는 지폐를 모두 바꾸는 데 걸리는 시간(초).
func exchange_time() -> float:
	return exchange_coins().size() / Data.EXCHANGE_RATE[level("exchange")]


## 교환을 마치고 지폐를 크레딧으로 바꾼다. 가끔은 같은 양의 크레딧을 덤으로 준다. 덤으로 나온 크레딧을 돌려준다.
func exchange() -> int:
	var credits := bill / Data.WON_PER_CREDIT
	var bonus := credits if events_enabled and knows("exchange") and randf() < Data.EXCHANGE_BONUS else 0
	bill = 0
	coins += credits + bonus
	wallet_changed.emit()
	return bonus


## 남은 크레딧을 넘지 않는 가장 큰 동전.
func next_credit(left: int) -> int:
	var value := 0
	for i in level("coin") + 1:
		if Data.COIN_VALUE[i] <= left:
			value = Data.COIN_VALUE[i]
	return value


## 1회에 쓰는 크레딧.
func play_cost() -> int:
	return Data.BET[level("bet")]


## 신용카드가 있거나 피버 타임이면 크레딧을 쓰지 않는다.
func plays_free() -> bool:
	return level("card") > 0 or in_fever()


func add_credit(amount: int) -> void:
	coins += amount
	wallet_changed.emit()


func can_play() -> bool:
	return plays_free() or coins >= play_cost()


func pay_play() -> bool:
	if plays_free():
		return true
	if coins < play_cost():
		return false
	coins -= play_cost()
	wallet_changed.emit()
	return true


# ------------------------------------------------------------------ 인형
func roll_doll(kind: String) -> int:
	return maybe_shiny(doll_of(kind, _roll_grade(kind)))


## 기계에 새로 들어오는 인형의 등급별 확률. 지금 지역에서 아직 뽑지 못한 인형은 조금 더 자주 나온다.
func chances_of(kind: String) -> Array[float]:
	var chances := Data.grade_chances(level("shop"), level("luck"))
	if not local_kinds().has(kind):
		return chances
	var more := 0.0
	for doll: int in Data.dolls_of(kind):
		var grade: int = Data.DOLLS[doll].grade
		if grade > 0 and grade <= Data.top_grade(level("shop")) and collected[doll] == 0 and chances[grade] < Data.LOCAL_CHANCE:
			more += Data.LOCAL_CHANCE - chances[grade]
			chances[grade] = Data.LOCAL_CHANCE
	chances[0] -= more
	return chances


func _roll_grade(kind: String) -> int:
	var chances := chances_of(kind)
	var pick := randf()
	for grade in chances.size():
		pick -= chances[grade]
		if pick <= 0.0:
			return grade
	return 0


## 정해진 등급의 인형. 일반 등급은 두 종류 가운데 하나다.
func doll_of(kind: String, grade: int) -> int:
	return Data.dolls_of(kind).filter(func(doll: int) -> bool: return Data.DOLLS[doll].grade == grade).pick_random()


## 가끔 인형을 반짝이 인형으로 바꾼다. 확률이 높아지면 오래 기다리는 한도도 함께 줄어든다.
func maybe_shiny(doll: int) -> int:
	if not events_enabled:
		return doll
	shiny_wait += 1
	if randf() >= Data.SHINY_CHANCE * boost("shiny") and shiny_wait < Data.SHINY_LATEST / boost("shiny"):
		return doll
	shiny_wait = 0
	return Data.shiny(doll)


## 사람이 하는 기계에 새로 넣을 인형. 가끔 선물 상자를 섞는다. inside는 이미 들어 있는 인형이다.
func stock_doll(kind: String, inside: Array, room: int) -> int:
	if events_enabled and total_sold > 0 and randf() < Data.GIFT_CHANCE and inside.count(Data.GIFT) <= room / Data.GIFT_ROOM:
		return Data.GIFT
	return roll_doll(kind)


## 선물 상자를 연다. 여러 번 뽑은 것 가운데 가장 귀한 인형이 들어 있다.
func open_gift(kind: String) -> int:
	var best := 0
	for i in Data.GIFT_ROLLS:
		best = maxi(best, _roll_grade(kind))
	var doll := doll_of(kind, best)
	return Data.shiny(doll) if randf() < Data.GIFT_SHINY else doll


func win_doll(doll: int) -> void:
	var info := Data.DOLLS[doll]
	total_dolls += 1
	# 반짝이 인형은 원래 인형의 칸에도 함께 센다.
	_collect(Data.plain(doll))
	var types := ["win", "win_" + info.kind]
	if Data.is_shiny(doll):
		_collect(doll)
		types.append("shiny")
	for grade in range(1, int(info.grade) + 1):
		types.append("grade_%d" % grade)
	progress_missions(types, 1.0)
	doll_won.emit(doll, info.kind)
	if not goal_done and total_dolls >= Data.GOAL:
		goal_done = true
		goal_reached.emit()


func _collect(doll: int) -> void:
	var before := album_steps(doll)
	collected[doll] += 1
	for step in range(before, album_steps(doll)):
		_income_factor = -1.0
		album_reached.emit(doll, step)


func bag_size() -> int:
	return Data.BAG_SIZE[level("bag")]


func take_to_bag(doll: int) -> bool:
	if bag.size() >= bag_size():
		return false
	bag.append(doll)
	bag_changed.emit()
	return true


## 인형을 팔고 받은 스타를 돌려준다. 손님이 주문한 인형이면 값을 몇 배로 받는다. 팔면서 마친 미션의 보상은 sale_reward에 따로 적는다.
func sell(doll: int) -> float:
	var wanted := is_wanted(doll)
	var worth := doll_price(doll) * (order_price() if wanted else 1) + _change
	var price := floorf(worth + 0.0001)
	_change = maxf(0.0, worth - price)
	sale_reward = 0.0
	total_sold += 1
	add_money(price)
	progress_missions(["sell"], 1.0)
	doll_sold.emit(doll, price)
	if wanted:
		_fill_order(Data.plain(doll))
	return price


## 가방에서 가장 나중에 넣은 인형을 꺼낸다.
func take_from_bag() -> int:
	var doll: int = bag.pop_back()
	bag_changed.emit()
	return doll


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


# ------------------------------------------------------------------ 피버 타임
func in_fever() -> bool:
	return fever_left > 0.0


## 다음 피버 타임까지 뽑아야 하는 인형 수. 할 때마다 조금씩 늘어나고, 불빛을 새로 채우기 시작했을 때의 인원만큼 곱한다.
func heat_goal() -> int:
	return mini(Data.FEVER_FIRST + Data.FEVER_MORE * fevers, Data.FEVER_MOST) * fever_crowd


func fever_time() -> float:
	return Data.FEVER_TIME[level("fever")]


## 불빛이 차오른 정도(0~1). 피버 타임에는 남은 시간을 나타낸다.
func glow() -> float:
	return clampf(fever_left / fever_time() if in_fever() else float(heat) / heat_goal(), 0.0, 1.0)


## 사람이 직접 인형을 뽑을 때마다 불빛이 한 칸씩 찬다.
func warm_up(amount := 1) -> void:
	if not events_enabled or in_fever():
		return
	heat += amount
	if heat >= heat_goal():
		start_fever()


func start_fever() -> void:
	heat = 0
	fevers += 1
	fever_crowd = players
	fever_left = fever_time()
	progress_missions(["fever"], 1.0)
	wallet_changed.emit()
	fever_changed.emit(true)


func _run_fever(delta: float) -> void:
	if not in_fever():
		return
	# 손님의 화면에서는 방 주인이 끝났다고 알려 줄 때까지 기다린다.
	fever_left = maxf(0.05 if visiting else 0.0, fever_left - delta)
	if not in_fever():
		_end_fever()


func _end_fever() -> void:
	fever_left = 0.0
	wallet_changed.emit()
	fever_changed.emit(false)


## 기계와 걸음의 빠르기. 피버 타임에는 두 배가 된다.
func rush() -> float:
	return Data.FEVER_SPEED if in_fever() else 1.0


## 기계에서 인형이 하나 나올 때 실제로 받는 개수. key는 사람이 직접 뽑은 기계이고, 점원이 뽑았으면 비워 둔다.
func doll_copies(key := "") -> int:
	return Data.LUCKY_COPIES if is_lucky(key) else 1


func is_lucky(key: String) -> bool:
	return not lucky.is_empty() and key == lucky


## 그 종류의 설치한 기계들: claw, claw_2, claw_3, ...
func machine_keys(kind: String) -> Array[String]:
	var keys: Array[String] = []
	if has_machine(kind):
		keys.append(kind)
		for number in level(kind + "_add"):
			keys.append("%s_%d" % [kind, number + 2])
	return keys


# ------------------------------------------------------------------ 손님
## 첫 판매를 해 본 뒤부터 손님이 찾아온다. 방 주인의 게임에서만 부른다.
func _run_visitors(delta: float) -> void:
	if not events_enabled or total_sold == 0:
		return
	order_wait -= delta
	if order_wait <= 0.0:
		if order.is_empty():
			call_customer()
		else:
			_end_order(false)
	hider_wait -= delta
	if hider_wait <= 0.0:
		if hider.is_empty():
			send_hider()
		else:
			_end_hider()
	_watch_machines(delta)
	if lucky.is_empty():
		lucky_wait -= delta
		if lucky_wait <= 0.0:
			bring_luck()


## 사람이 기계를 쓰는 시간을 센다. 오래된 것일수록 적게 남는다.
func _watch_machines(delta: float) -> void:
	for key: String in used:
		used[key] *= pow(0.5, delta / Data.USED_HALF)
	for key: String in Net.occupants:
		used[key] = used.get(key, 0.0) + delta


## 요즘 가장 덜 쓴 종류를 고르고, 그 종류에서 가장 덜 쓴 기계에 행운이 온다. 기계가 한 종류뿐이면 오지 않는다.
func bring_luck() -> void:
	lucky_wait = Data.LUCKY_REST
	var kinds := Data.KINDS.filter(has_machine)
	if kinds.size() < 2:
		return
	var use := func(key: String) -> float: return used.get(key, 0.0)
	var kind: String = _least(kinds, func(each: String) -> float:
		return machine_keys(each).map(use).reduce(func(sum: float, seconds: float) -> float: return sum + seconds, 0.0))
	lucky = _least(machine_keys(kind), use)
	lucky_left = Data.LUCKY_TIME
	lucky_changed.emit()


## 값이 가장 작은 것. 비슷하게 작은 것이 여럿이면 그 가운데 아무거나 고른다.
static func _least(list: Array, value: Callable) -> Variant:
	var low: float = list.map(value).min()
	return list.filter(func(item: Variant) -> bool: return value.call(item) <= low + 1.0).pick_random()


## 함께하는 사람의 화면에서도 남은 시간을 세지만, 끝내는 것은 방 주인이다.
func _run_luck(delta: float) -> void:
	if lucky.is_empty():
		return
	lucky_left = maxf(0.0, lucky_left - delta)
	if lucky_left <= 0.0 and not visiting:
		lucky = ""
		lucky_changed.emit()


func is_wanted(doll: int) -> bool:
	return not order.is_empty() and order.wants.any(func(want: Array) -> bool: return want[0] == Data.plain(doll))


func order_price() -> int:
	return Data.ORDER_PRICE[level("order")]


## 지금 어렵지 않게 뽑을 수 있는 등급들.
func _open_grades() -> Array:
	var chances := Data.grade_chances(level("shop"), level("luck"))
	return range(chances.size()).filter(func(grade: int) -> bool: return chances[grade] >= Data.ORDER_CHANCE)


## 손님이 지금 뽑을 수 있는 인형을 주문한다. 주문을 들어줄수록, 큰 가게일수록 여러 종류를 여러 개씩 찾는다.
func call_customer() -> void:
	var grades := _open_grades()
	var chances := Data.grade_chances(level("shop"), level("luck"))
	var left := randi_range(1, clampi(1 + orders_done / 2, 1, mini(2 + level("shop"), Data.ORDER_MOST)))
	var wants := []
	while left > 0 and wants.size() < Data.ORDER_KINDS:
		var doll := doll_of(Data.KINDS.filter(has_machine).pick_random(), grades.pick_random())
		if wants.any(func(want: Array) -> bool: return want[0] == doll):
			break
		var count := randi_range(1, left) if chances[Data.DOLLS[doll].grade] >= Data.ORDER_COMMON else 1
		wants.append([doll, count])
		left -= count
	_orders += 1
	var who := range(Data.PLAIN_DOLLS.size()).filter(func(doll: int) -> bool: return not wants.any(func(want: Array) -> bool: return want[0] == doll)).pick_random() as int
	order = {"id": _orders, "wants": wants, "who": who, "wear": randi_range(1, Data.WEARS.size() - 1), "color": randi() % Data.PALETTE.size()}
	order_wait = Data.ORDER_PATIENCE
	order_changed.emit(false)


## 주문한 인형 하나를 건넸다. 남은 것이 있으면 손님이 더 기다린다.
func _fill_order(doll: int) -> void:
	# 함께하는 사람에게 바뀐 것을 알아보게 새로 만든다.
	var wants := []
	for want: Array in order.wants:
		var count: int = want[1] - int(want[0] == doll)
		if count > 0:
			wants.append([want[0], count])
	if wants.is_empty():
		_end_order(true)
		return
	order = order.duplicate()
	order.wants = wants
	order_wait = maxf(order_wait, Data.ORDER_MORE)


func _end_order(happy: bool) -> void:
	order = {}
	orders_done += int(happy)
	order_wait = randf_range(Data.ORDER_REST.x, Data.ORDER_REST.y)
	order_changed.emit(happy)
	if happy:
		progress_missions(["order"], 1.0)


## 인형 하나가 소품 뒤에 숨는다. 도감에 없는 인형이 있으면 그 가운데 가장 흔한 인형이, 없으면 아무나 숨는다.
## 너무 귀한 인형은 숨지 않지만, 다음 지역으로 가려면 뽑아야 하는 인형은 귀해도 숨는다.
func send_hider() -> void:
	var grades := _open_grades()
	var dolls: Array[int] = []
	for kind in Data.KINDS.filter(has_machine):
		dolls.append_array(Data.dolls_of(kind).filter(func(doll: int) -> bool: return grades.has(int(Data.DOLLS[doll].grade))))
	for doll in local_dolls():
		if collected[doll] == 0 and not dolls.has(doll):
			dolls.append(doll)
	var fresh := dolls.filter(func(doll: int) -> bool: return collected[doll] == 0)
	if not fresh.is_empty():
		var easiest: int = fresh.map(func(doll: int) -> int: return Data.DOLLS[doll].grade).min()
		dolls.assign(fresh.filter(func(doll: int) -> bool: return Data.DOLLS[doll].grade == easiest))
	var chosen: int = dolls.pick_random()
	_hiders += 1
	hider = {"id": _hiders, "doll": Data.shiny(chosen) if randf() < Data.HIDE_SHINY else chosen, "spot": randf()}
	hider_wait = Data.HIDE_TIME
	hider_changed.emit()


func _end_hider() -> void:
	hider = {}
	hider_wait = randf_range(Data.HIDE_REST.x, Data.HIDE_REST.y)
	hider_changed.emit()


## 숨은 인형을 찾아 그 인형을 돌려준다. 뽑은 인형으로 친다. 이미 찾았으면 -1.
func find_hider(id: int) -> int:
	if hider.is_empty() or int(hider.id) != id:
		return -1
	var doll := int(hider.doll)
	_end_hider()
	win_doll(doll)
	progress_missions(["hider"], 1.0)
	return doll


# ------------------------------------------------------------------ 미션
const MISSION_SLOTS := 3
## 미션에 필요한 인형 값 대비 보상의 비율.
const MISSION_REWARD := 0.25
## 윷놀이는 인형을 적게 주는 대신 귀한 인형을 준다.
const YUT_MISSION := 0.2
## 기계마다 솜씨를 겨루는 미션: 기계 → [종류, 처음 목표, 가장 큰 목표, 할 일].
## 이어서 해야 하는 것(streak_)은 한 번 놓치면 0부터 다시 센다.
const TRICKS := {
	"claw": [["streak_claw", 2, 4, "인형 뽑기에서 %d번 이어서 뽑기"]],
	"push": [["top_push", 1, 8, "위 선반의 인형 %d개 밀어내기"]],
	"dart": [["streak_dart", 2, 5, "다트로 풍선 %d번 이어서 맞히기"]],
	"clip": [["exact_clip", 2, 9, "빨래집게 %d번 활짝 벌리기"]],
	"gun": [["head_gun", 3, 14, "코르크로 머리 %d번 맞히기"]],
	"yut": [["far_yut", 3, 6, "윷놀이에서 %d번 상품까지 가기"]],
	"bowl": [["multi_bowl", 2, 4, "볼링공 하나로 인형 %d개 쓰러뜨리기"]],
	"hoop": [["streak_hoop", 2, 5, "농구공 %d번 이어서 넣기"]],
}
## 센 것을 더하지 않고, 한 번에 얼마나 해냈는지를 그대로 적는 미션.
const RECORDS: Array[String] = ["streak_claw", "streak_dart", "far_yut", "multi_bowl", "streak_hoop"]
## 가게에서 벌어지는 일로 채우는 미션: 종류 → [처음 목표, 가장 큰 목표, 할 일].
const EVENTS := {
	"fever": [1, 1, "피버 타임 %d번 열기"], "order": [1, 4, "손님 주문 %d번 들어주기"],
	"shiny": [1, 2, "반짝이 인형 %d개 뽑기"],
	"hider": [1, 2, "숨은 인형 %d개 찾기"], "gift": [1, 3, "선물 상자 %d개 열기"],
}
## 가게의 미션 목록을 다 마치면 [뽑기, 기계로 뽑기, 솜씨, 판매, 사건]을 차례로 되풀이한다. 사건은 이 순서로 나온다.
const ROUND := 5
const ROUND_EVENTS: Array[String] = ["order", "gift", "hider", "fever"]


func fill_missions() -> void:
	while missions.size() < MISSION_SLOTS:
		missions.append(_new_mission())
	missions_changed.emit()


## 다음 미션. 가게마다 정해진 목록에서 차례로 꺼내므로 누구에게나 같은 미션이 같은 순서로 나온다.
func _new_mission() -> Dictionary:
	var stage := level("shop")
	if mission_stage != stage:
		mission_stage = stage
		mission_left.assign(range(Data.MISSIONS[stage].size()))
	# 하고 있는 미션과 종류가 같으면 그 뒤의 미션을 먼저 꺼낸다.
	var busy := missions.map(func(mission: Dictionary) -> String: return mission.type)
	for index in mission_left:
		var next: Array = Data.MISSIONS[stage][index]
		if not busy.has(next[0]):
			mission_left.erase(index)
			return _make_mission(next[0], next[1], next[2] if next.size() > 2 else next[1])
	var item := _round_mission(mission_round)
	for i in ROUND:
		mission_round += 1
		if not busy.has(item[0]):
			break
		item = _round_mission(mission_round)
	return _make_mission(item[0], item[1], item[2])


## 목록을 마친 뒤의 nth번째 미션: [종류, 목표, 인형 몇 개만큼의 일인지]. 뽑은 인형이 많을수록 목표가 커진다.
func _round_mission(nth: int) -> Array:
	var kinds := Data.KINDS.filter(has_machine)
	var turn := nth / ROUND
	var kind: String = kinds[turn % kinds.size()]
	var scale := 1.0 + sqrt(float(total_dolls)) / 4.0
	match nth % ROUND:
		0: return ["win", roundf(8.0 * scale), roundf(8.0 * scale)]
		1: return ["win_" + kind, maxf(1.0, roundf(7.0 * scale * (YUT_MISSION if kind == "yut" else 1.0))), 7.0 * scale]
		2:
			var trick: Array = TRICKS[kind][0]
			return [trick[0], mini(trick[2], trick[1] + turn / kinds.size()), 10.0 * scale]
		3: return ["sell", roundf(8.0 * scale), roundf(8.0 * scale)]
	var event := ROUND_EVENTS[turn % ROUND_EVENTS.size()]
	return [event, EVENTS[event][1], 10.0 * scale]


## 여럿이 함께할 때 만든 미션은 인원만큼 목표와 보상이 커진다. 이어서 하는 미션은 한 번에 할 횟수(each)를 그대로 두고 여러 번 하게 한다.
func _make_mission(type: String, goal: float, dolls: float) -> Dictionary:
	var mission := {"type": type, "goal": float(goal) * players, "now": 0.0, "reward": Data.nice(maxf(Data.BASE_PRICE, dolls * mean_price() * MISSION_REWARD) * players)}
	if type in RECORDS:
		mission.each = float(goal)
	return mission


## 솜씨와 사건 미션의 [처음 목표, 가장 큰 목표, 할 일]. 그 밖의 미션이면 비어 있다.
static func _special(type: String) -> Array:
	for trick: Array in TRICKS.get(type.get_slice("_", 1), []):
		if trick[0] == type:
			return trick.slice(1)
	return EVENTS.get(type, [])


func _is_mission(type: String) -> bool:
	return type in ["win", "sell", "earn"] or type.begins_with("win_") or type.begins_with("grade_") or not _special(type).is_empty()


## 할 일과 진행 상황. 예: 인형 12개 뽑기 (9/12)
func mission_text(mission: Dictionary) -> String:
	return "%s (%s/%s)" % [_mission_task(mission), Data.short(mission.now), Data.short(mission.goal)]


static func _mission_task(mission: Dictionary) -> String:
	var goal: float = mission.goal
	var type: String = mission.type
	var special := _special(type)
	if not special.is_empty():
		var each := int(mission.get("each", goal))
		return special[2] % each + (" ×%d" % (int(goal) / each) if each < int(goal) else "")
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
	for i in missions.size():
		if types.has(missions[i].type):
			missions[i].now = minf(missions[i].goal, missions[i].now + amount)
			changed = true
	if changed:
		_finish_missions()
		missions_changed.emit()


## 이어서 해낸 횟수처럼 지금까지의 값을 그대로 적는 미션. 함께할 때는 가장 잘하고 있는 사람의 값을 모두에게 보여 준다.
func reach_mission(type: String, value: float, who := 1) -> void:
	var tries: Dictionary = _tries.get_or_add(type, {})
	# 한 번 해내서 이미 센 횟수는 빼고 센다.
	var spent: Dictionary = _spent.get_or_add(type, {})
	if value < spent.get(who, 0.0):
		spent.erase(who)
	tries[who] = value - spent.get(who, 0.0)
	for i in missions.size():
		var mission := missions[i]
		if mission.type != type:
			continue
		var each: float = mission.get("each", mission.goal)
		# 여러 번 해야 하는 미션은 한 번 해낼 때마다 그만큼을 채워 두고, 그 사람은 처음부터 다시 센다.
		var done: float = mission.get("done", 0.0)
		var best: float = tries.values().max()
		if best >= each:
			done += each
			mission.done = done
			tries[who] = 0.0
			if type.begins_with("streak_"):
				spent[who] = value
			best = 0.0 if done >= mission.goal else tries.values().max()
		var now := minf(mission.goal, done + best)
		if mission.now != now:
			mission.now = now
			_finish_missions()
			missions_changed.emit()
		return


## 방을 나간 사람이 이어서 하던 것은 미션에서 뺀다.
func forget_tries(who: int) -> void:
	for type: String in _tries:
		_spent.get(type, {}).erase(who)
		if (_tries[type] as Dictionary).erase(who):
			reach_mission(type, 0.0, 0)


## 다 채운 미션은 바로 보상을 주고 새 미션으로 바꾼다.
func _finish_missions() -> void:
	for i in missions.size():
		if missions[i].now < missions[i].goal:
			continue
		var reward: float = missions[i].reward
		missions_done += 1
		sale_reward += reward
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
		"doll": return value == -1 or (value >= 0 and value < Data.GIFT and collected[value] > 0)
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
		boxes[key] = trays[key]
	return {
		"money": money, "levels": levels, "collected": collected, "trays": boxes, "missions": missions, "drawer": drawer,
		"totals": [total_dolls, total_sold, total_earned, missions_done, goal_done],
		"fever": [heat, fevers, in_fever(), fever_crowd], "order": [order, orders_done], "hider": hider, "lucky": lucky,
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
	if news.has("fever"):
		_apply_fever(news.fever)
	if news.has("order") and news.order != [order, orders_done]:
		var happy: bool = news.order[1] > orders_done
		var same: bool = not order.is_empty() and news.order[0].get("id") == order.id
		order = news.order[0]
		orders_done = news.order[1]
		if not same:
			order_changed.emit(happy)
	if news.has("hider") and news.hider != hider:
		hider = news.hider
		hider_wait = Data.HIDE_TIME
		hider_changed.emit()
	if news.has("lucky") and news.lucky != lucky:
		lucky = news.lucky
		lucky_left = Data.LUCKY_TIME
		lucky_changed.emit()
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
		if collected[doll] <= old_collected[doll]:
			continue
		var now := album_steps(doll)
		var count := collected[doll]
		collected[doll] = old_collected[doll]
		var before := album_steps(doll)
		collected[doll] = count
		for step in range(before, now):
			album_reached.emit(doll, step)
		doll_won.emit(doll, Data.DOLLS[doll].kind)
	if news.has("missions"):
		missions_changed.emit()
	for i in drawer.size():
		if old_drawer[i] != drawer[i]:
			drawer_changed.emit(i)
	if goal_done and not had_goal:
		goal_reached.emit()


## 방 주인이 알려 준 피버 타임. 남은 시간은 시작한 때부터 여기서 센다.
func _apply_fever(state: Array) -> void:
	heat = state[0]
	fevers = state[1]
	fever_crowd = state[3]
	if state[2] and not in_fever():
		fever_left = fever_time()
		wallet_changed.emit()
		fever_changed.emit(true)
	elif not state[2] and in_fever():
		_end_fever()


## 사람마다 따로 갖는 것. 가방은 방 주인이 직접 센다.
func personal() -> Dictionary:
	return {"bill": bill, "coins": coins, "learned": learned}


## 손님의 기록. 처음 온 손님이면 빈 지갑과 빈손으로 시작한다.
func guest(id: String) -> Dictionary:
	var record: Dictionary = guests.get(id, {})
	# 다시 넣어 가장 최근에 온 손님이 맨 뒤에 있게 한다.
	guests.erase(id)
	guests[id] = record
	while guests.size() > MAX_GUESTS:
		guests.erase(guests.keys()[0])
	record.merge({"name": "", "bill": 0, "coins": 0, "bag": [], "learned": []})
	return record


## 손님이 보낸 지폐와 크레딧을 기록에 적는다.
func update_guest(record: Dictionary, news: Dictionary) -> void:
	for key: String in ["bill", "coins"]:
		if news.get(key) is int:
			record[key] = clampi(news[key], 0, 1_000_000_000)
	if news.get("learned") is Array:
		record.learned = news.learned.filter(func(step: Variant) -> bool: return step is String and step.length() < 20).slice(0, 30)


## 다른 사람의 가게로 들어간다. 설정과 이미 해 본 일은 내 것을 그대로 쓴다.
func visit(data: Dictionary) -> void:
	var kept := settings.duplicate()
	var known := learned.duplicate()
	_end_practice()
	from_dict(data)
	settings = kept
	for step in known:
		learn(step)
	visiting = true
	if data.has("practice"):
		_events_before = events_enabled
		practicing = true
		practice_place = clampi(int(data.practice), TRIAL_ROOM, Data.SHOPS.size() - 1)
		_skip_guide()


## 기계 시험장에 들어간다. 크레딧 없이 놀 수 있고, 안내와 이벤트는 나오지 않는다.
func start_practice() -> void:
	var kept := settings.duplicate()
	reset()
	settings = kept
	practicing = true
	_events_before = events_enabled
	total_sold = 1
	levels.card = 1
	levels.speed = 3
	levels.bag = 3
	practice_at(TRIAL_ROOM)
	_skip_guide()


## 시험장에서는 길을 안내하지 않는다.
func _skip_guide() -> void:
	for step: String in ["atm", "exchange", "pickup", "counter", "upgrade", "leave", "hider", "cheer", "fever"] + TrialMachine.KINDS:
		learn(step)


## 시험할 기계를 모아 둔 방에 있는지.
func in_trial_room() -> bool:
	return practicing and practice_place == TRIAL_ROOM


## 시험장에서 다른 곳으로 옮긴다. 가게에서는 손님과 피버 타임 같은 일도 벌어진다.
func practice_at(place: int) -> void:
	practice_place = place
	levels.shop = 1 if place == TRIAL_ROOM else place
	events_enabled = _events_before and place != TRIAL_ROOM
	_fill_purse()
	_income_factor = -1.0


## 시험장에서는 남은 업그레이드를 모두 살 만큼 스타를 채워 준다.
func _fill_purse() -> void:
	var total := 0.0
	for item in Data.UPGRADES:
		for step in range(level(item.id), int(item.max)):
			total += Data.upgrade_cost(item.id, step)
	money = maxf(money, total)


## 시험장에서 모든 업그레이드를 한꺼번에 끝까지 올리거나 처음으로 되돌린다. 지금 있는 지역은 바꾸지 않는다.
func practice_upgrades(on: bool) -> void:
	if not practicing:
		return
	for item in Data.UPGRADES:
		if item.id != "shop":
			levels[item.id] = int(item.max) if on else 0
	_fill_purse()
	while bag.size() > bag_size():
		bag.pop_back()
	_income_factor = -1.0
	money_changed.emit()


## 시험장에서 도감을 가득 채운다.
func practice_dolls() -> void:
	if not practicing:
		return
	for doll in collected.size():
		collected[doll] = maxi(collected[doll], Data.ALBUM_STEPS[-1])
	_income_factor = -1.0
	money_changed.emit()


func _end_practice() -> void:
	if practicing:
		practicing = false
		events_enabled = _events_before


## 내 가게로 돌아온다.
func go_home() -> void:
	_end_practice()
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
		"learned": learned,
		"collected": _collected_by_id(), "total_dolls": total_dolls, "total_sold": total_sold, "total_earned": total_earned,
		"play_seconds": play_seconds, "goal_done": goal_done, "trays": trays, "machines": machine_states,
		"missions": missions, "missions_done": missions_done, "mission_stage": mission_stage, "mission_left": mission_left, "mission_round": mission_round, "drawer": drawer, "settings": settings, "guests": guests,
		"heat": heat, "fevers": fevers, "fever_crowd": fever_crowd, "fever_left": fever_left, "order": order, "order_wait": order_wait, "orders_done": orders_done,
		"hider": hider, "hider_wait": hider_wait, "shiny_wait": shiny_wait,
		"lucky": lucky, "lucky_left": lucky_left, "lucky_wait": lucky_wait, "used": used,
	}


func _collected_by_id() -> Dictionary:
	var result := {}
	for i in Data.GIFT:
		result[Data.DOLLS[i].id] = collected[i]
	return result


func from_dict(data: Dictionary) -> void:
	reset()
	data = _upgrade_save(data)
	money = float(data.get("money", 0.0))
	bill = int(data.get("bill", 0))
	coins = int(data.get("coins", 0))
	learned.assign(data.get("learned", []))
	bag.assign(_valid_dolls(data.get("bag", [])))
	var saved_levels: Dictionary = data.get("levels", {})
	for item in Data.UPGRADES:
		levels[item.id] = clampi(int(saved_levels.get(item.id, 0)), 0, item.max)
	var saved_collected: Dictionary = data.get("collected", {})
	for i in Data.GIFT:
		collected[i] = int(saved_collected.get(Data.DOLLS[i].id, 0))
	total_dolls = int(data.get("total_dolls", 0))
	total_sold = int(data.get("total_sold", 0))
	total_earned = float(data.get("total_earned", 0.0))
	play_seconds = float(data.get("play_seconds", 0.0))
	var gone := Time.get_unix_time_from_system() - float(data.get("saved_at", INF))
	away = minf(gone, Data.AWAY_MOST) if gone >= Data.AWAY_LEAST else 0.0
	goal_done = bool(data.get("goal_done", false))
	for key: String in data.get("trays", {}):
		trays[key] = _valid_dolls(data.trays[key])
	machine_states = data.get("machines", {})
	var saved_missions: Array = data.get("missions", [])
	# 이제 없는 미션은 새 미션으로 바꾼다.
	if not saved_missions.is_empty():
		missions.assign(saved_missions.filter(func(mission: Dictionary) -> bool: return _is_mission(mission.type)))
	missions_done = int(data.get("missions_done", 0))
	mission_stage = clampi(int(data.get("mission_stage", -1)), -1, Data.MISSIONS.size() - 1)
	mission_left.clear()
	if mission_stage >= 0:
		for index: Variant in data.get("mission_left", []):
			if int(index) in range(Data.MISSIONS[mission_stage].size()):
				mission_left.append(int(index))
	mission_round = int(data.get("mission_round", 0))
	var saved_drawer: Array = data.get("drawer", [])
	for i in mini(saved_drawer.size(), DRAWER_CELLS):
		for field: String in drawer[i]:
			drawer[i][field] = int(saved_drawer[i].get(field, drawer[i][field]))
	var saved_settings: Dictionary = data.get("settings", {})
	for key: String in settings:
		settings[key] = saved_settings.get(key, settings[key])
	_load_guests(data.get("guests", {}))
	_load_visitors(data)
	_income_factor = -1.0
	fill_missions()
	_finish_missions()


func _load_visitors(data: Dictionary) -> void:
	heat = int(data.get("heat", heat))
	fevers = int(data.get("fevers", fevers))
	fever_crowd = clampi(int(data.get("fever_crowd", 1)), 1, Net.MAX_PEOPLE)
	fever_left = clampf(float(data.get("fever_left", 0.0)), 0.0, fever_time())
	shiny_wait = int(data.get("shiny_wait", shiny_wait))
	order_wait = float(data.get("order_wait", order_wait))
	orders_done = int(data.get("orders_done", 0))
	hider_wait = float(data.get("hider_wait", hider_wait))
	lucky_wait = float(data.get("lucky_wait", lucky_wait))
	var installed: Array[String] = []
	for kind in Data.KINDS:
		installed.append_array(machine_keys(kind))
	for key: String in data.get("used", {}):
		if installed.has(key):
			used[key] = float(data.used[key])
	if String(data.get("lucky", "")) in installed:
		lucky = data.lucky
		lucky_left = clampf(float(data.get("lucky_left", 0.0)), 0.0, Data.LUCKY_TIME)
	_load_order(data.get("order", {}))
	var hidden: Dictionary = data.get("hider", {})
	if int(hidden.get("doll", -1)) in range(Data.GIFT):
		_hiders = int(hidden.get("id", 0))
		hider = {"id": _hiders, "doll": int(hidden.doll), "spot": float(hidden.get("spot", 0.0))}


func _load_order(saved: Dictionary) -> void:
	var wants := []
	for want: Array in saved.get("wants", []):
		if int(want[0]) in range(Data.PLAIN_DOLLS.size()) and int(want[1]) > 0:
			wants.append([int(want[0]), int(want[1])])
	if wants.is_empty():
		return
	_orders = int(saved.get("id", 0))
	order = {"id": _orders, "wants": wants, "who": clampi(int(saved.get("who", 0)), 0, Data.PLAIN_DOLLS.size() - 1),
		"wear": clampi(int(saved.get("wear", 0)), 0, Data.WEARS.size() - 1), "color": clampi(int(saved.get("color", 0)), 0, Data.PALETTE.size() - 1)}


func _load_guests(saved: Dictionary) -> void:
	for id: String in saved:
		var record := guest(id)
		var old: Dictionary = saved[id]
		record.name = str(old.get("name", ""))
		for key: String in ["bill", "coins"]:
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
	if version < 4:
		# 한 줄에 놓는 인형 수가 달라진 밀어내기는 새로 채운다.
		(data.get("machines", {}) as Dictionary).erase("push")
		# 이미 해 본 일은 다시 안내하지 않는다.
		if int(data.get("total_sold", 0)) > 0:
			data.learned = ["atm", "exchange", "pickup", "counter"] + OLD_KINDS.slice(0, int(data.get("levels", {}).get("shop", 0)) + 1)
	if version < 5:
		_hire_clerks(data)
	if version < 6:
		_empty_exchanger(data)
	if version < 8:
		_reprice(data)
	if version < 9:
		_move_regions(data)
	if version < 10:
		_return_cart(data)
	return data


## 없어진 거북이 수레 업그레이드에 쓴 스타를 돌려준다.
static func _return_cart(data: Dictionary) -> void:
	var old_levels: Dictionary = data.get("levels", {})
	for step in int(old_levels.get("turtle_load", 0)):
		data.money = float(data.get("money", 0.0)) + Data.nice(12000.0 * pow(5.0, step))
	old_levels.erase("turtle_load")


## 예전 지역이 지금의 어느 지역인지: 골목, 문방구, 오락실, 쇼핑몰, 놀이공원, 우주. 쓰던 기계를 모두 그대로 쓸 수 있는 곳으로 옮긴다.
const OLD_SHOPS: Array[int] = [0, 1, 3, 3, 4, 6]
const OLD_DOLLS := 48
## 지역마다 기계가 하나씩 열리던 때의 차례.
const OLD_KINDS: Array[String] = ["claw", "push", "clip", "gun", "yut", "hoop"]


## 지역과 인형이 늘면서 달라진 번호를 고친다. 기계 속 인형은 새로 채운다.
static func _move_regions(data: Dictionary) -> void:
	# 하나씩만 주문하던 때의 손님
	var old_order: Dictionary = data.get("order", {})
	if old_order.has("doll"):
		old_order.wants = [[old_order.doll, 1]]
	var old_levels: Dictionary = data.get("levels", {})
	old_levels.shop = OLD_SHOPS[clampi(int(old_levels.get("shop", 0)), 0, OLD_SHOPS.size() - 1)]
	data.levels = old_levels
	data.machines = {}
	data.mission_stage = -1
	var move := func(value: Variant) -> int: return _move_doll(int(value))
	for box: Dictionary in [data] + (data.get("guests", {}) as Dictionary).values():
		box.bag = (box.get("bag", []) as Array).map(move)
	var old_trays: Dictionary = data.get("trays", {})
	for key: String in old_trays:
		old_trays[key] = (old_trays[key] as Array).map(move)
	for want: Array in old_order.get("wants", []):
		want[0] = move.call(want[0])
	for cell: Dictionary in (data.get("drawer", []) as Array) + [data.get("hider", {})]:
		if cell.has("doll"):
			cell.doll = move.call(cell.doll)


## 반짝이 인형과 선물 상자의 번호는 새로 생긴 인형의 수만큼 밀린다.
static func _move_doll(doll: int) -> int:
	return doll + doll / OLD_DOLLS * (Data.PLAIN_DOLLS.size() - OLD_DOLLS) if doll >= 0 else doll


## 교환기에 남아 있던 돈과 크레딧을 모두 챙겨 준다. 인형을 뽑아 본 사람에게는 처음 뽑는 법을 다시 안내하지 않는다.
static func _empty_exchanger(data: Dictionary) -> void:
	for wallet: Dictionary in [data] + (data.get("guests", {}) as Dictionary).values():
		wallet.coins = int(wallet.get("coins", 0)) + int(wallet.get("exchange_ready", 0)) + int(wallet.get("exchange_left", 0)) / Data.WON_PER_CREDIT
		wallet.erase("exchange_ready")
		wallet.erase("exchange_left")
		var known: Array = wallet.get("learned", [])
		if known.has("pickup") or int(wallet.get("total_dolls", 0)) > 0:
			wallet.learned = known + ["catch", "leave"]


## 가게를 옮길 때마다 인형값이 2배가 되던 것이 없어지고 물건값도 그만큼 싸졌다. 갖고 있던 스타도 같은 비율로 바꿔, 살 수 있는 것이 그대로이게 한다.
## 컨베이어를 산 사람에게는 가장 빠른 거북이 직원이 온다. 벨트 위에 있던 인형은 거북이가 나른다.
static func _reprice(data: Dictionary) -> void:
	var old_levels: Dictionary = data.get("levels", {})
	var rate := pow(2.0, int(old_levels.get("shop", 0)))
	data.money = floorf(float(data.get("money", 0.0)) / rate)
	for mission: Dictionary in data.get("missions", []):
		for key: String in ["reward", "goal", "now"] if mission.type == "earn" else ["reward"]:
			mission[key] = floorf(float(mission[key]) / rate) if key == "now" else maxf(1.0, roundf(float(mission[key]) / rate))
	var bought := int(old_levels.get("conveyor", 0)) > 0
	old_levels.erase("conveyor")
	if bought:
		old_levels.turtle = Data.upgrade("turtle").max
	var old_trays: Dictionary = data.get("trays", {})
	for key: String in ["belt", "belt_front"]:
		if old_trays.has(key):
			var goal := "turtle" if bought else "claw"
			old_trays[goal] = old_trays.get(goal, []) + old_trays[key]
			old_trays.erase(key)


## 따로 놓던 자동 기계를 없애고, 그 자리를 인형 점원으로 바꾼다. 앞에 나와 있던 인형은 원래 기계로 옮긴다.
static func _hire_clerks(data: Dictionary) -> void:
	var old_levels: Dictionary = data.get("levels", {})
	var old_trays: Dictionary = data.get("trays", {})
	for kind in Data.KINDS:
		var old := "auto_" + kind
		if old_levels.has(old):
			old_levels[kind + "_clerk"] = old_levels[old]
			old_levels.erase(old)
		if old_trays.has(old):
			old_trays[kind] = old_trays.get(kind, []) + old_trays[old]
			old_trays.erase(old)
		(data.get("machines", {}) as Dictionary).erase(old)
	# 로봇을 응원한 일은 점원을 응원한 것으로 친다.
	var known: Array = data.get("learned", [])
	if known.has("robot"):
		known[known.find("robot")] = "cheer"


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
	var old_levels: Dictionary = data.get("levels", {})
	var count := int(old_levels.get("count", 0))
	for id: String in ["claw_count", "push_lines", "gun_lines"]:
		old_levels[id] = count
	for kind in Data.KINDS:
		old_levels[kind + "_wait"] = old_levels.get("auto_wait", 0) if int(old_levels.get("auto_" + kind, 0)) > 0 else 0
	# 5단계였던 판매 가격은 배율이 같거나 조금 더 높은 단계로 옮긴다.
	old_levels.price = [0, 2, 4, 6, 9, 10][clampi(int(old_levels.get("price", 0)), 0, 5)]
	# 혼자 플레이할 때는 쓸 수 없게 된 추가 기계는 값을 돌려주고, 나와 있던 인형은 첫 기계로 옮긴다.
	data.money += 10.0 * int(old_levels.get("claw_add", 0))
	old_levels.claw_add = 0
	data.levels = old_levels
	var old_trays: Dictionary = data.get("trays", {})
	for key: String in old_trays.keys():
		if key.begins_with("claw_") or key == "belt_front":
			old_trays["claw"] = old_trays.get("claw", []) + old_trays[key]
			old_trays.erase(key)
	data.trays = old_trays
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
		func(doll: int) -> bool: return doll >= 0 and doll < Data.GIFT)


func save_game() -> void:
	_autosave = 0.0
	if not saving_enabled or visiting or practicing:
		return
	saving.emit()
	var data := to_dict()
	data.saved_at = Time.get_unix_time_from_system()
	_write(data)


## 저장된 가게는 그대로 두고 설정만 바꾸어 적는다. 저장된 가게가 없으면 아무것도 하지 않는다.
func save_settings() -> void:
	if not saving_enabled or not FileAccess.file_exists(save_path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if data is Dictionary:
		data.settings = settings
		_write(data)


## 쓰는 도중 꺼져도 기존 저장이 남도록 임시 파일을 만든 뒤 바꾼다.
func _write(data: Dictionary) -> void:
	var temp := save_path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_error("저장 실패: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data))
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
