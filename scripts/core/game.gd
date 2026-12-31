extends Node
## 게임 상태, 경제, 저장을 맡는 오토로드(Game).

signal money_changed
signal wallet_changed
signal bag_changed
signal upgraded(id: String)
signal doll_won(doll: int, kind: String)
signal doll_sold(doll: int, price: float)
signal album_reached(doll: int, step: int)
## 한 기계의 인형을 여러 종류 모아 왕관을 받았다.
signal set_reached(kind: String, step: int)
signal missions_changed
signal mission_done(index: int, reward: float)
signal goal_reached
signal drawer_changed(cell: int)
## 기계 앞에 나온 인형이 늘거나 줄었다.
signal tray_changed(key: String)
## 피버 타임이 시작되거나 끝났다.
signal fever_changed(on: bool)
## 손님이 오거나, 주문한 인형을 받거나(happy), 그냥 돌아갔다.
signal order_changed(happy: bool)
signal balloon_changed
signal hider_changed
## 뽑은 인형 수가 트로피를 받을 만큼 되었다. stars는 함께 받은 스타다(모르면 0).
## 행운이 다른 기계로 옮겨 갔거나 떠났다.
signal lucky_changed
## 뽑기 대회가 시작되거나 끝나거나, 누가 인형을 뽑았다.
signal contest_changed
## 뽑기 대회가 끝났다. scores는 사람마다 뽑은 인형 수, record는 신기록인지, stars는 상금이다.
signal contest_over(scores: Dictionary, record: bool, stars: float)
## 스티커 북에 새 스티커를 붙였다.
signal sticker_won(type: String, step: int, stars: float)
## 돌림판의 전구가 켜지거나, 돌기 시작하거나, 멈췄다.
signal wheel_changed
## 돌림판이 멈췄다. 방 주인의 게임에서만 알리고, 선물은 Net이 나누어 준다.
signal wheel_stopped(slot: int, by: int)
signal trophy_won(index: int, stars: float)

## 2: 판매 수입을 원 대신 스타(1/100)로, 동전을 원 대신 크레딧(100원 = 1)으로 센다.
## 3: 스타를 정수로 세고, 인형 수와 자동 기계의 대기시간 업그레이드를 기계마다 나눈다.
## 4: 밀어내기 한 줄이 4개로 바뀌고, 길 안내를 한 번씩만 보여 준다.
## 5: 따로 놓던 자동 기계 대신 인형 점원이 원래 기계를 조작한다.
## 6: 교환이 끝날 때까지 교환기 앞에서 기다리므로, 교환기에 남겨 두던 돈과 크레딧이 없어졌다.
const SAVE_VERSION := 6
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
var drawer: Array[Dictionary] = []
## 이미 해 봐서 더는 길을 안내하지 않는 일.
var learned: Array[String] = []
## 피버 타임까지 뽑은 인형 수, 지금까지 피버 타임을 연 횟수, 남은 시간(초).
var heat := 0
var fevers := 0
var fever_left := 0.0
## 손님의 주문: {"doll": 원하는 인형, "who": 손님의 모습, "wear", "color"}. 손님이 없으면 비어 있다.
var order := {}
## 손님이 더 기다리는 시간이나, 다음 손님이 올 때까지 남은 시간(초).
var order_wait := 0.0
var orders_done := 0
## 떠다니는 선물 풍선: {"id", "way": 지나가는 길을 정하는 수(0~1)}. 없으면 비어 있다.
var balloon := {}
var balloon_wait := 0.0
## 소품 뒤에 숨은 인형: {id, doll, spot(어느 소품인지, 0~1)}. 숨지 않았으면 비어 있다.
var hider := {}
var hider_wait := 0.0
## 행운의 기계의 종류(없으면 빈칸)와 남은 시간, 다음 행운까지 남은 시간.
var lucky := ""
var lucky_left := 0.0
var lucky_wait := 0.0
var _last_lucky := ""
## 뽑기 대회가 열리는 동안 사람마다 뽑은 인형 수({"scores": {사람: 수}}, 없으면 빈 사전)와 남은 시간, 종이 쉬는 시간, 가장 좋은 기록.
var contest := {}
var contest_left := 0.0
var contest_wait := 0.0
var contest_best := 0
## 돌림판에 켜진 전구 수(다 켜고 남은 것까지)와, 도는 중이면 {"slot": 멈출 칸, "at": 칸 안의 위치(0~1), "by": 돌린 사람}.
var lamps := 0
var spin := {}
var spin_left := 0.0
## 스티커 북의 기록: 종류 → 횟수나 가장 좋은 기록.
var records := {}
var _bell_ready := false
## 마지막 반짝이 인형 뒤로 나온 인형 수.
var shiny_wait := 0
## 내 가게에 놀러 왔던 손님의 지폐, 크레딧, 가방. 다시 오면 돌려준다.
var guests := {}
var settings := {"music": 0.6, "sound": 0.8, "look": 1.0, "fullscreen": false}

## 기계와 컨베이어가 저장 직전에 자신의 상태를 machine_states, trays에 적는다.
signal saving

var saving_enabled := true
## 피버 타임과 손님, 풍선, 반짝이 인형이 저절로 나오는지. 정해진 값을 확인하는 검사에서는 끈다.
var events_enabled := true
var _autosave := 0.0
var _income_factor := -1.0
## 판매 가격에서 1스타가 되지 못한 나머지. 다음 판매에 더한다.
var _change := 0.0
## 최근의 초당 수입. 풍선에 든 스타의 양을 정할 때 쓴다.
var _pace := 0.0
var _balloons := 0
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
	_run_contest(delta)
	_run_wheel(delta)
	if not visiting:
		_pace *= exp(-delta / PACE_SECONDS)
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
	learned = []
	guests = {}
	heat = 0
	fevers = 0
	fever_left = 0.0
	order = {}
	order_wait = 25.0
	orders_done = 0
	balloon = {}
	balloon_wait = 70.0
	hider = {}
	hider_wait = 110.0
	lucky = ""
	lucky_left = 0.0
	lucky_wait = 40.0
	_last_lucky = ""
	contest = {}
	contest_left = 0.0
	contest_wait = 0.0
	contest_best = 0
	lamps = 0
	spin = {}
	spin_left = 0.0
	records = {}
	_bell_ready = false
	# 첫 반짝이 인형은 조금 일찍 만난다.
	shiny_wait = 45
	_change = 0.0
	_pace = 0.0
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


## 기계를 해금하지 않았거나, 먼저 끝내야 할 업그레이드가 남았으면 잠긴다. 잠긴 업그레이드는 화면에 나오지 않는다.
func is_locked(id: String) -> bool:
	var item := Data.upgrade(id)
	if item.has("kind") and not has_machine(item.kind):
		return true
	return item.has("need") and not item.need.all(is_max)


## 화면에는 보이지만 먼저 사야 하는 업그레이드. 바로 살 수 있으면 비어 있다.
## 혼자서는 기계를 함께 돌릴 점원이 있어야 한 대 더 놓을 수 있다.
func missing(id: String) -> String:
	var first: String = Data.upgrade(id).get("alone", "")
	return first if not first.is_empty() and players < 2 and not is_max(id) and level(first) == 0 else ""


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
			percent += album_bonus(doll, step)
	for kind in Data.KINDS:
		for step in set_steps(kind):
			percent += Data.SET_BONUS[step]
	return percent


## 한 기계의 인형을 몇 종류 모았는지.
func set_count(kind: String, counts := collected) -> int:
	return Data.dolls_of(kind).filter(func(doll: int) -> bool: return counts[doll] > 0).size()


## 한 기계가 받은 왕관의 단계(0~2).
func set_steps(kind: String, counts := collected) -> int:
	var count := set_count(kind, counts)
	return Data.SET_STEPS.filter(func(goal: int) -> bool: return count >= goal).size()


## 도감에서 지금까지 채운 단계 수.
func album_steps(doll: int) -> int:
	if Data.is_shiny(doll):
		return mini(1, collected[doll])
	return Data.ALBUM_STEPS.filter(func(goal: int) -> bool: return collected[doll] >= goal).size()


static func album_bonus(doll: int, step: int) -> int:
	return Data.ALBUM_SHINY if Data.is_shiny(doll) else Data.ALBUM_BONUS[step]


func income_factor() -> float:
	if _income_factor < 0.0:
		_income_factor = Data.PRICE_MULT[level("price")] * Data.BET[level("bet")] * pow(2.0, level("shop")) * (1.0 + album_percent() / 100.0)
	return _income_factor


## 인형의 정확한 가치. 실제로 받는 스타는 정수이고, 소수점 아래는 모아 두었다가 다음 판매에 더한다.
func doll_price(doll: int) -> float:
	var info := Data.DOLLS[doll]
	return Data.BASE_PRICE * Data.worth(doll) * Data.MACHINES[info.kind].mult * income_factor()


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
	_pace += amount / PACE_SECONDS
	progress_missions(["earn"], amount)
	money_changed.emit()


## 가게를 비운 동안 인형 점원이 번 스타를 받는다. 최근 수입과 미션에는 넣지 않는다.
func take_away_income() -> float:
	var dolls := 0.0
	for kind in Data.KINDS:
		if level(kind + "_clerk") > 0:
			dolls += away / (Data.clerk_rest(level(kind + "_wait")) + Data.AWAY_TRY) * Data.AWAY_LUCK
	away = 0.0
	if dolls < 1.0 or visiting:
		return 0.0
	var stars := Data.nice(dolls * mean_price())
	money += stars
	total_earned += stars
	money_changed.emit()
	return stars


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
	return maybe_shiny(doll_of(kind, _roll_grade()))


func _roll_grade() -> int:
	var chances := Data.grade_chances(level("shop"), level("luck"))
	var pick := randf()
	for grade in chances.size():
		pick -= chances[grade]
		if pick <= 0.0:
			return grade
	return 0


## 정해진 등급의 인형. 일반 등급은 두 종류 가운데 하나다.
static func doll_of(kind: String, grade: int) -> int:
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
		best = maxi(best, _roll_grade())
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
	if trophies() > 0 and Data.TROPHIES[trophies() - 1][0] == total_dolls:
		var stars := Data.nice(maxf(mean_price() * Data.TROPHY_DOLLS, _pace * Data.TROPHY_SECONDS))
		add_money(stars)
		trophy_won.emit(trophies() - 1, stars)
	if not goal_done and total_dolls >= Data.GOAL:
		goal_done = true
		goal_reached.emit()


## 지금까지 받은 트로피의 수. 뽑은 인형 수로 정해지므로 따로 저장하지 않는다.
func trophies() -> int:
	return Data.TROPHIES.filter(func(trophy: Array) -> bool: return total_dolls >= trophy[0]).size()


func _collect(doll: int) -> void:
	var kind: String = Data.DOLLS[doll].kind
	var before := album_steps(doll)
	var had := set_steps(kind)
	collected[doll] += 1
	for step in range(before, album_steps(doll)):
		_income_factor = -1.0
		album_reached.emit(doll, step)
	for step in range(had, set_steps(kind)):
		_income_factor = -1.0
		set_reached.emit(kind, step)


func bag_size() -> int:
	return Data.BAG_SIZE[level("bag")]


func take_to_bag(doll: int) -> bool:
	if bag.size() >= bag_size():
		return false
	bag.append(doll)
	bag_changed.emit()
	return true


## 인형을 팔고 받은 스타를 돌려준다. 손님이 주문한 인형이면 값을 몇 배로 받는다.
func sell(doll: int) -> float:
	var wanted := is_wanted(doll)
	var worth := doll_price(doll) * (order_price() if wanted else 1) + _change
	var price := floorf(worth + 0.0001)
	_change = maxf(0.0, worth - price)
	total_sold += 1
	add_money(price)
	progress_missions(["sell"], 1.0)
	doll_sold.emit(doll, price)
	if wanted:
		_end_order(true)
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


# ------------------------------------------------------------------ 피버 타임
func in_fever() -> bool:
	return fever_left > 0.0


## 다음 피버 타임까지 뽑아야 하는 인형 수. 할 때마다 조금씩 늘어난다.
func heat_goal() -> int:
	return mini(Data.FEVER_FIRST + Data.FEVER_MORE * fevers, Data.FEVER_MOST)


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


## 기계에서 인형이 하나 나올 때 실제로 받는 개수. key는 사람이 직접 뽑은 기계이고, 점원이 뽑았으면 비워 둔다.
func doll_copies(key := "") -> int:
	return (2 if in_fever() else 1) * (Data.LUCKY_COPIES if is_lucky(key) else 1)


func is_lucky(key: String) -> bool:
	return not lucky.is_empty() and key.trim_suffix("_2") == lucky


# ------------------------------------------------------------------ 손님과 풍선
## 최근 수입을 어림할 때 돌아보는 시간(초).
const PACE_SECONDS := 60.0


## 첫 판매를 해 본 뒤부터 손님과 풍선이 찾아온다. 방 주인의 게임에서만 부른다.
func _run_visitors(delta: float) -> void:
	if not events_enabled or total_sold == 0:
		return
	order_wait -= delta
	if order_wait <= 0.0:
		if order.is_empty():
			call_customer()
		else:
			_end_order(false)
	balloon_wait -= delta
	if balloon_wait <= 0.0:
		if balloon.is_empty():
			send_balloon()
		else:
			_end_balloon()
	hider_wait -= delta
	if hider_wait <= 0.0:
		if hider.is_empty():
			send_hider()
		else:
			_end_hider()
	if lucky.is_empty():
		lucky_wait -= delta
		if lucky_wait <= 0.0:
			bring_luck()


## 지난번과 다른 기계에 행운이 온다. 기계가 한 종류뿐이면 오지 않는다.
func bring_luck() -> void:
	var kinds := Data.KINDS.filter(has_machine)
	kinds.erase(_last_lucky)
	lucky_wait = randf_range(Data.LUCKY_REST.x, Data.LUCKY_REST.y)
	if kinds.size() < 2 and _last_lucky.is_empty():
		return
	lucky = kinds.pick_random()
	_last_lucky = lucky
	lucky_left = Data.LUCKY_TIME
	lucky_changed.emit()


## 함께하는 사람의 화면에서도 남은 시간을 세지만, 끝내는 것은 방 주인이다.
func _run_luck(delta: float) -> void:
	if lucky.is_empty():
		return
	lucky_left = maxf(0.0, lucky_left - delta)
	if lucky_left <= 0.0 and not visiting:
		lucky = ""
		lucky_changed.emit()


# ------------------------------------------------------------------ 뽑기 대회
func can_ring() -> bool:
	return _bell_ready if visiting else contest.is_empty() and contest_wait <= 0.0 and level("shop") >= Data.CONTEST_SHOP


## 판매대의 종을 쳐서 대회를 연다.
func ring_bell() -> void:
	if not can_ring():
		return
	contest = {"scores": {}}
	contest_left = Data.CONTEST_TIME
	contest_changed.emit()


## 사람이 인형을 직접 뽑을 때마다 한 개로 센다. 피버 타임에 두 개씩 나와도 한 개다.
func score_contest(by: int) -> void:
	if contest.is_empty():
		return
	contest.scores[by] = int(contest.scores.get(by, 0)) + 1
	contest_changed.emit()


## 남은 시간은 저마다 세지만, 끝내는 것은 방 주인이다.
func _run_contest(delta: float) -> void:
	contest_wait = maxf(0.0, contest_wait - delta)
	if contest.is_empty():
		return
	contest_left = maxf(0.0, contest_left - delta)
	if contest_left <= 0.0 and not visiting:
		_end_contest()


func _end_contest() -> void:
	var scores: Dictionary = contest.scores
	var total := 0
	var top := 0
	for count: int in scores.values():
		total += count
		top = maxi(top, count)
	var record := top > contest_best
	var stars := 0.0
	if total > 0:
		stars = Data.nice(maxf(mean_price() * total * Data.CONTEST_PRIZE, _pace * Data.CONTEST_SECONDS) * (2.0 if record else 1.0))
		add_money(stars)
		progress_missions(["contest"], 1.0)
	contest_best = maxi(contest_best, top)
	note("contest_top", top)
	contest = {}
	contest_wait = Data.CONTEST_REST
	contest_changed.emit()
	contest_over.emit(scores, record, stars)


# ------------------------------------------------------------------ 행운의 돌림판
func can_spin() -> bool:
	return spin.is_empty() and lamps >= Data.WHEEL_LAMPS and level("shop") >= Data.WHEEL_SHOP


## 돌림판을 돌린다. 어디에 멈출지는 칸의 폭대로 고른다.
func spin_wheel(by: int) -> void:
	if not can_spin():
		return
	lamps -= Data.WHEEL_LAMPS
	var peg := randi() % wheel_pegs()
	var slot := 0
	while peg >= int(Data.WHEEL[slot][1]):
		peg -= int(Data.WHEEL[slot][1])
		slot += 1
	spin = {"slot": slot, "at": randf_range(0.05, 0.95), "by": by}
	spin_left = Data.WHEEL_TIME
	wheel_changed.emit()
	note("wheel", 1)


## 못 사이의 칸 수. 모든 칸의 폭을 더한 값이다.
static func wheel_pegs() -> int:
	return Data.WHEEL.reduce(func(sum: int, slot: Array) -> int: return sum + int(slot[1]), 0)


## 도는 모습은 저마다 보여 주지만, 멈추는 것은 방 주인이다.
func _run_wheel(delta: float) -> void:
	if spin.is_empty():
		return
	spin_left = maxf(0.0, spin_left - delta)
	if spin_left <= 0.0 and not visiting:
		var stopped := spin
		spin = {}
		wheel_changed.emit()
		wheel_stopped.emit(stopped.slot, stopped.by)


## 멈춘 칸의 선물을 [선물, 스타의 양이나 인형]으로 돌려준다. 인형은 아직 세지 않는다.
func take_prize(slot: int) -> Array:
	var prize: Array = Data.WHEEL[slot]
	match prize[0]:
		"star":
			var stars := Data.nice(maxf(mean_price() * Data.WHEEL_DOLLS, _pace * Data.WHEEL_SECONDS) * prize[2])
			add_money(stars)
			return ["star", stars]
		"again":
			lamps += Data.WHEEL_LAMPS
			wheel_changed.emit()
		"fever":
			start_fever()
		"lucky":
			bring_luck()
		"gift", "shiny":
			var doll := open_gift(Data.KINDS.filter(has_machine).pick_random())
			return [prize[0], Data.shiny(Data.plain(doll)) if prize[0] == "shiny" else doll]
	return [prize[0], 0]


func is_wanted(doll: int) -> bool:
	return not order.is_empty() and Data.plain(doll) == int(order.doll)


func order_price() -> int:
	return Data.ORDER_PRICE[level("order")]


## 지금 어렵지 않게 뽑을 수 있는 등급들.
func _open_grades() -> Array:
	var chances := Data.grade_chances(level("shop"), level("luck"))
	return range(chances.size()).filter(func(grade: int) -> bool: return chances[grade] >= Data.ORDER_CHANCE)


## 손님이 지금 뽑을 수 있는 인형 가운데 하나를 주문한다.
func call_customer() -> void:
	var grades := _open_grades()
	var kind: String = Data.KINDS.filter(has_machine).pick_random()
	var doll := doll_of(kind, grades.pick_random())
	var who := randi() % (Data.PLAIN_DOLLS.size() - 1)
	order = {"doll": doll, "who": who if who < doll else who + 1, "wear": randi_range(1, Data.WEARS.size() - 1), "color": randi() % Data.PALETTE.size()}
	order_wait = Data.ORDER_PATIENCE
	order_changed.emit(false)


func _end_order(happy: bool) -> void:
	order = {}
	orders_done += int(happy)
	order_wait = randf_range(Data.ORDER_REST.x, Data.ORDER_REST.y)
	order_changed.emit(happy)
	if happy:
		progress_missions(["order"], 1.0)


func send_balloon() -> void:
	_balloons += 1
	balloon = {"id": _balloons, "way": randf()}
	balloon_wait = Data.BALLOON_TIME
	balloon_changed.emit()


func _end_balloon() -> void:
	balloon = {}
	balloon_wait = randf_range(Data.BALLOON_REST.x, Data.BALLOON_REST.y)
	balloon_changed.emit()


## 풍선을 터뜨리고 [선물, 양]을 돌려준다. 크레딧은 터뜨린 사람이 갖고, 나머지는 함께 받는다.
## 이미 터졌으면 비어 있다.
func pop_balloon(id: int) -> Array:
	if balloon.is_empty() or int(balloon.id) != id:
		return []
	_end_balloon()
	progress_missions(["balloon"], 1.0)
	var luck := randf()
	if luck < 0.25 and not in_fever():
		start_fever()
		return ["fever", 0]
	if luck < 0.5 and level("card") == 0:
		return ["credit", Data.ATM_BILL[level("atm")] / Data.WON_PER_CREDIT]
	var stars := Data.nice(maxf(mean_price() * Data.BALLOON_DOLLS, _pace * Data.BALLOON_SECONDS))
	add_money(stars)
	return ["star", stars]


## 인형 하나가 소품 뒤에 숨는다. 도감에 없는 인형이 있으면 그 가운데 가장 흔한 인형이, 없으면 아무나 숨는다.
func send_hider() -> void:
	var grades := _open_grades()
	var dolls: Array[int] = []
	for kind in Data.KINDS.filter(has_machine):
		dolls.append_array(Data.dolls_of(kind).filter(func(doll: int) -> bool: return grades.has(int(Data.DOLLS[doll].grade))))
	var missing := dolls.filter(func(doll: int) -> bool: return collected[doll] == 0)
	if not missing.is_empty():
		var easiest: int = missing.map(func(doll: int) -> int: return Data.DOLLS[doll].grade).min()
		dolls.assign(missing.filter(func(doll: int) -> bool: return Data.DOLLS[doll].grade == easiest))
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


# ------------------------------------------------------------------ 스티커 북
## 기록을 적고, 목표에 닿으면 스티커를 붙인다.
func note(type: String, value: int) -> void:
	if not Data.STICKERS.has(type) or value <= 0:
		return
	var had := sticker_steps(type)
	var old := int(records.get(type, 0))
	records[type] = maxi(old, value) if Data.STICKERS[type][3] else old + value
	for step in range(had, sticker_steps(type)):
		var stars := Data.nice(maxf(mean_price() * Data.STICKER_DOLLS[step], _pace * Data.STICKER_SECONDS[step]))
		add_money(stars)
		sticker_won.emit(type, step, stars)


## 이 종류에서 받은 스티커의 수(0~3).
func sticker_steps(type: String) -> int:
	return (Data.STICKERS[type][2] as Array).filter(func(goal: int) -> bool: return int(records.get(type, 0)) >= goal).size()


func sticker_count() -> int:
	return Data.STICKERS.keys().reduce(func(sum: int, type: String) -> int: return sum + sticker_steps(type), 0)


## 아직 만나지 못한 기계나 사건의 스티커는 보여 주지 않는다.
func is_sticker_open(type: String) -> bool:
	var from: Variant = Data.STICKERS[type][4]
	if from is int:
		return level("shop") >= from
	if from == "clerk":
		return Data.KINDS.any(func(kind: String) -> bool: return level(kind + "_clerk") > 0)
	return from == "" or has_machine(from)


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
	"clip": [["exact_clip", 2, 9, "빨래집게 %d번 활짝 벌리기"]],
	"gun": [["head_gun", 3, 14, "코르크로 머리 %d번 맞히기"]],
	"yut": [["far_yut", 3, 6, "윷놀이에서 %d번 상품까지 가기"]],
	"hoop": [["streak_hoop", 2, 5, "농구공 %d번 이어서 넣기"]],
}
## 가게에서 벌어지는 일로 채우는 미션: 종류 → [처음 목표, 가장 큰 목표, 할 일].
const EVENTS := {
	"fever": [1, 1, "피버 타임 %d번 열기"], "order": [1, 4, "손님 주문 %d번 들어주기"],
	"balloon": [1, 3, "선물 풍선 %d개 터뜨리기"], "shiny": [1, 2, "반짝이 인형 %d개 뽑기"],
	"hider": [1, 2, "숨은 인형 %d개 찾기"], "gift": [1, 3, "선물 상자 %d개 열기"],
	"contest": [1, 1, "뽑기 대회 %d번 나가기"],
}
## 가게의 미션 목록을 다 마치면 [뽑기, 기계로 뽑기, 솜씨, 판매, 사건]을 차례로 되풀이한다. 사건은 이 순서로 나온다.
const ROUND := 5
const ROUND_EVENTS: Array[String] = ["order", "gift", "balloon", "contest", "hider", "fever"]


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
		var item: Array = Data.MISSIONS[stage][index]
		if not busy.has(item[0]):
			mission_left.erase(index)
			return _make_mission(item[0], item[1], item[2] if item.size() > 2 else item[1])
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
	var events := ROUND_EVENTS.filter(func(type: String) -> bool: return type != "contest" or level("shop") >= Data.CONTEST_SHOP)
	var event: String = events[turn % events.size()]
	return [event, EVENTS[event][1], 10.0 * scale]


func _make_mission(type: String, goal: float, dolls: float) -> Dictionary:
	return {"type": type, "goal": float(goal), "now": 0.0, "reward": Data.nice(maxf(Data.BASE_PRICE, dolls * mean_price() * MISSION_REWARD))}


## 솜씨와 사건 미션의 [처음 목표, 가장 큰 목표, 할 일]. 그 밖의 미션이면 비어 있다.
static func _special(type: String) -> Array:
	for trick: Array in TRICKS.get(type.get_slice("_", 1), []):
		if trick[0] == type:
			return trick.slice(1)
	return EVENTS.get(type, [])


static func _is_mission(type: String) -> bool:
	return type in ["win", "sell", "earn"] or type.begins_with("win_") or type.begins_with("grade_") or not _special(type).is_empty()


## 할 일과 진행 상황. 예: 인형 12개 뽑기 (9/12)
static func mission_text(mission: Dictionary) -> String:
	return "%s (%s/%s)" % [_mission_task(mission), Data.short(mission.now), Data.short(mission.goal)]


static func _mission_task(mission: Dictionary) -> String:
	var goal: float = mission.goal
	var type: String = mission.type
	var special := _special(type)
	if not special.is_empty():
		return special[2] % int(goal)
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
	for type: String in types:
		note(type, int(amount))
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
	note(type, int(value))
	var tries: Dictionary = _tries.get_or_add(type, {})
	tries[who] = value
	var best: float = tries.values().max()
	for i in missions.size():
		if missions[i].type == type and missions[i].now != minf(missions[i].goal, best):
			missions[i].now = minf(missions[i].goal, best)
			_finish_missions()
			missions_changed.emit()
			return


## 방을 나간 사람이 이어서 하던 것은 미션에서 뺀다.
func forget_tries(who: int) -> void:
	for type: String in _tries:
		if (_tries[type] as Dictionary).erase(who):
			reach_mission(type, 0.0, 0)


## 다 채운 미션은 바로 보상을 주고 새 미션으로 바꾼다.
func _finish_missions() -> void:
	for i in missions.size():
		if missions[i].now < missions[i].goal:
			continue
		var reward: float = missions[i].reward
		missions_done += 1
		lamps = mini(lamps + 1, Data.WHEEL_LAMPS * Data.WHEEL_SAVED)
		wheel_changed.emit()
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
		# 벨트 위의 인형은 가게마다 따로 움직여 보여 준다.
		if not key.begins_with("belt"):
			boxes[key] = trays[key]
	return {
		"money": money, "levels": levels, "collected": collected, "trays": boxes, "missions": missions, "drawer": drawer,
		"totals": [total_dolls, total_sold, total_earned, missions_done, goal_done],
		"fever": [heat, fevers, in_fever()], "order": [order, orders_done], "balloon": balloon, "hider": hider, "lucky": lucky,
		"contest": [contest, can_ring(), contest_best], "wheel": [lamps, spin], "records": records,
	}


## 방 주인이 보낸 바뀐 상태를 받아들이고, 직접 바꾼 것처럼 화면에 알린다.
func apply_shared(news: Dictionary) -> void:
	var old_levels := levels
	var old_collected := collected
	var old_drawer := drawer
	var had_goal := goal_done
	var had_trophies := trophies()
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
		order = news.order[0]
		orders_done = news.order[1]
		order_changed.emit(happy)
	if news.has("balloon") and news.balloon != balloon:
		balloon = news.balloon
		balloon_wait = Data.BALLOON_TIME
		balloon_changed.emit()
	if news.has("hider") and news.hider != hider:
		hider = news.hider
		hider_wait = Data.HIDE_TIME
		hider_changed.emit()
	if news.has("lucky") and news.lucky != lucky:
		lucky = news.lucky
		lucky_left = Data.LUCKY_TIME
		lucky_changed.emit()
	if news.has("contest"):
		if contest.is_empty():
			contest_left = Data.CONTEST_TIME
		contest = news.contest[0]
		_bell_ready = news.contest[1]
		contest_best = news.contest[2]
		contest_changed.emit()
	records = news.get("records", records)
	if news.has("wheel"):
		if spin.is_empty():
			spin_left = Data.WHEEL_TIME
		lamps = news.wheel[0]
		spin = news.wheel[1]
		wheel_changed.emit()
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
	for kind in Data.KINDS:
		for step in range(set_steps(kind, old_collected), set_steps(kind)):
			set_reached.emit(kind, step)
	if news.has("missions"):
		missions_changed.emit()
	for i in drawer.size():
		if old_drawer[i] != drawer[i]:
			drawer_changed.emit(i)
	for index in range(had_trophies, trophies()):
		trophy_won.emit(index, 0.0)
	if goal_done and not had_goal:
		goal_reached.emit()


## 방 주인이 알려 준 피버 타임. 남은 시간은 시작한 때부터 여기서 센다.
func _apply_fever(state: Array) -> void:
	heat = state[0]
	fevers = state[1]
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
static func update_guest(record: Dictionary, news: Dictionary) -> void:
	for key: String in ["bill", "coins"]:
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
		"learned": learned,
		"collected": _collected_by_id(), "total_dolls": total_dolls, "total_sold": total_sold, "total_earned": total_earned,
		"play_seconds": play_seconds, "goal_done": goal_done, "trays": trays, "machines": machine_states,
		"missions": missions, "missions_done": missions_done, "mission_stage": mission_stage, "mission_left": mission_left, "mission_round": mission_round, "drawer": drawer, "settings": settings, "guests": guests,
		"heat": heat, "fevers": fevers, "fever_left": fever_left, "order": order, "order_wait": order_wait, "orders_done": orders_done,
		"balloon": balloon, "balloon_wait": balloon_wait, "hider": hider, "hider_wait": hider_wait, "shiny_wait": shiny_wait,
		"lucky": lucky, "lucky_left": lucky_left, "lucky_wait": lucky_wait,
		"contest": contest, "contest_left": contest_left, "contest_wait": contest_wait, "contest_best": contest_best,
		# 도는 중에 저장하면 돌리기 전으로 되돌려 둔다.
		"lamps": lamps + (0 if spin.is_empty() else Data.WHEEL_LAMPS), "records": records,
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
	fever_left = clampf(float(data.get("fever_left", 0.0)), 0.0, fever_time())
	shiny_wait = int(data.get("shiny_wait", shiny_wait))
	order_wait = float(data.get("order_wait", order_wait))
	orders_done = int(data.get("orders_done", 0))
	balloon_wait = float(data.get("balloon_wait", balloon_wait))
	hider_wait = float(data.get("hider_wait", hider_wait))
	lucky_wait = float(data.get("lucky_wait", lucky_wait))
	if String(data.get("lucky", "")) in Data.KINDS:
		lucky = data.lucky
		_last_lucky = lucky
		lucky_left = clampf(float(data.get("lucky_left", 0.0)), 0.0, Data.LUCKY_TIME)
	contest_wait = clampf(float(data.get("contest_wait", 0.0)), 0.0, Data.CONTEST_REST)
	contest_best = int(data.get("contest_best", 0))
	lamps = int(data.get("lamps", 0))
	# 스티커 북이 없던 때의 저장은 세어 둔 것만 옮겨 적는다.
	var shinies := range(Data.PLAIN_DOLLS.size()).reduce(func(sum: int, doll: int) -> int: return sum + collected[Data.shiny(doll)], 0) as int
	var saved_records: Dictionary = data.get("records", {"fever": fevers, "order": orders_done, "contest_top": contest_best, "shiny": shinies})
	for type: String in saved_records:
		if Data.STICKERS.has(type) and int(saved_records[type]) > 0:
			records[type] = int(saved_records[type])
	var running: Dictionary = data.get("contest", {})
	if running.get("scores") is Dictionary:
		contest = {"scores": {}}
		contest_left = clampf(float(data.get("contest_left", 0.0)), 0.0, Data.CONTEST_TIME)
		for id: Variant in running.scores:
			contest.scores[int(id)] = int(running.scores[id])
	var saved: Dictionary = data.get("order", {})
	if not saved.is_empty() and int(saved.get("doll", -1)) in range(Data.PLAIN_DOLLS.size()):
		order = {"doll": int(saved.doll), "who": clampi(int(saved.get("who", 0)), 0, Data.PLAIN_DOLLS.size() - 1),
			"wear": clampi(int(saved.get("wear", 0)), 0, Data.WEARS.size() - 1), "color": clampi(int(saved.get("color", 0)), 0, Data.PALETTE.size() - 1)}
	var floating: Dictionary = data.get("balloon", {})
	if not floating.is_empty():
		_balloons = int(floating.get("id", 0))
		balloon = {"id": _balloons, "way": float(floating.get("way", 0.0))}
	var hidden: Dictionary = data.get("hider", {})
	if int(hidden.get("doll", -1)) in range(Data.GIFT):
		_hiders = int(hidden.get("id", 0))
		hider = {"id": _hiders, "doll": int(hidden.doll), "spot": float(hidden.get("spot", 0.0))}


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
			data.learned = ["atm", "exchange", "pickup", "counter"] + Data.KINDS.filter(
				func(kind: String) -> bool: return int(data.get("levels", {}).get("shop", 0)) >= int(Data.MACHINES[kind].shop))
	if version < 5:
		_hire_clerks(data)
	_empty_exchanger(data)
	return data


## 교환기에 남아 있던 돈과 크레딧을 모두 챙겨 준다. 인형을 뽑아 본 사람에게는 처음 뽑는 법을 다시 안내하지 않는다.
static func _empty_exchanger(data: Dictionary) -> void:
	for wallet: Dictionary in [data] + (data.get("guests", {}) as Dictionary).values():
		wallet.coins = int(wallet.get("coins", 0)) + int(wallet.get("exchange_ready", 0)) + int(wallet.get("exchange_left", 0)) / Data.WON_PER_CREDIT
		wallet.erase("exchange_ready")
		wallet.erase("exchange_left")
		var learned: Array = wallet.get("learned", [])
		if learned.has("pickup") or int(wallet.get("total_dolls", 0)) > 0:
			wallet.learned = learned + ["catch", "leave"]


## 따로 놓던 자동 기계를 없애고, 그 자리를 인형 점원으로 바꾼다. 앞에 나와 있던 인형은 원래 기계로 옮긴다.
static func _hire_clerks(data: Dictionary) -> void:
	var levels: Dictionary = data.get("levels", {})
	var trays: Dictionary = data.get("trays", {})
	for kind in Data.KINDS:
		var old := "auto_" + kind
		if levels.has(old):
			levels[kind + "_clerk"] = levels[old]
			levels.erase(old)
		if trays.has(old):
			trays[kind] = trays.get(kind, []) + trays[old]
			trays.erase(old)
		(data.get("machines", {}) as Dictionary).erase(old)
	# 로봇을 응원한 일은 점원을 응원한 것으로 친다.
	var learned: Array = data.get("learned", [])
	if learned.has("robot"):
		learned[learned.find("robot")] = "cheer"
	var records: Dictionary = data.get("records", {})
	if records.has("robot"):
		records.cheer = records.robot
		records.erase("robot")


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
		func(doll: int) -> bool: return doll >= 0 and doll < Data.GIFT)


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
	var data := to_dict()
	data.saved_at = Time.get_unix_time_from_system()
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
