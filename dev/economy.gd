extends Node
## 진행 속도 예측. 실제 가격과 공식을 쓰고, 기계 성능은 dev/balance.gd로 잰 값을 근사한 식을 쓴다.
##   godot --headless --path . res://dev/economy.tscn -- skill=1.0 policy=cheap verbose=1
## policy=best: 투자 대비 효과가 가장 큰 것부터 산다. policy=cheap: 싼 것부터 사면서 이전 자금을 모은다.

const UPGRADE_SECONDS := 5.0
## 사람이 헤매거나 쉬는 시간을 반영한 효율.
const FOCUS := 0.85
## 인형 수(줄 수) 단계에 따른 [배율, 포화]. 인형이 적으면 업그레이드를 해도 한 번에 뽑을 수 있는 수가 막힌다.
const DENSITY := {"claw": [[1.0, 0.16], [1.08, 0.08], [1.2, 0.0], [1.3, 0.0]], "push": [[1.0, 0.48], [1.2, 0.1], [1.4, 0.15], [1.7, 0.2]], "gun": [[1.0, 0.0], [1.33, 0.0], [1.45, 0.0], [1.6, 0.0]]}
const Main := preload("res://scripts/main.gd")
## 윷놀이의 수입은 상품의 값어치로, 인형 수는 1회에 받는 개수로 따로 센다.
const YUT_DOLLS := 0.9
const ATM_TO_EXCHANGE := 7.1
## 거북이 직원이 한 번 다녀오는 거리(m).
const TURTLE_TRIP := 34.0
## 손님이 주문한 인형을 골라 뽑아 건네는 데 걸리는 시간(분). 인형을 빨리 뽑을수록 짧아진다.
const ORDER_FIND := 6.0
## 숨은 인형을 하나 찾는 데 걸리는 시간(분). 쉬는 시간에 찾아다니는 시간을 더했다. 셋 가운데 하나는 놓친다.
const HIDER_EVERY := 6.0

var skill := 1.0
var policy := "best"
var verbose := false
var collected: Array[float] = []
## 업그레이드를 산 뒤의 수입을 어림하는 중인지. 새 지역의 첫 인형을 뽑는 잠깐 동안의 수입은 빼고 견준다.
var _guessing := false
var _hunt := 0.0


func _ready() -> void:
	for text in OS.get_cmdline_user_args():
		var value := text.get_slice("=", 1)
		match text.get_slice("=", 0):
			"skill": skill = float(value)
			"policy": policy = value
			"verbose": verbose = value == "1"
	Game.saving_enabled = false
	collected.resize(Data.DOLLS.size())
	collected.fill(0.0)
	_run()
	get_tree().quit()


func l(id: String) -> int:
	return Game.level(id)


## [시도당 시간, 시도당 개수]
func machine_rate(kind: String, clerk: bool) -> Array[float]:
	var time := 0.0
	var wins := 0.0
	match kind:
		"claw":
			wins = 0.47 * pow(1.125, l("claw_force")) * pow(1.078, l("claw_legs")) * pow(1.094, l("claw_size")) * pow(1.15, l("claw_magnet"))
			time = 1.4 + 3.3 / Game.boost("claw_h") + 2.9 / Game.boost("claw_v") - l("claw_keep") * 1.7 / Game.boost("claw_h") * maxf(0.0, 1.0 - wins)
			time += 0.15 if clerk else 3.4
		"push":
			wins = 0.31 * pow(1.17, l("push_force")) * pow(1.17, l("push_slick")) * pow(1.059, l("push_head"))
			time = 0.2 + 2.3 / Game.boost("push_speed") + (0.15 if clerk else 5.4)
		"dart":
			var darts := Data.DART_COUNT[l("dart_count")]
			wins = 0.3 * darts / 3.0 * pow(1.17, l("dart_slow") + l("dart_size")) * (1.0 + 0.7 * Data.DART_POP[l("dart_pop")])
			time = 1.1 + darts * (0.7 + (0.0 if clerk else 0.6) + 0.6 * Game.boost("dart_reload")) + wins * 0.6
		"clip":
			wins = 0.24 * pow(1.2, l("clip_arrow")) * pow(1.12, l("clip_loose")) * pow(1.45, l("clip_multi"))
			# 빈 빨래집게는 천천히 다시 차므로 한꺼번에 많이 벌려도 다 떨어지지는 않는다.
			wins /= 1.0 + 0.1 * wins
			time = 1.1 + (0.15 if clerk else 4.6)
		"gun":
			var corks := Data.CORK_COUNT[l("gun_count")]
			wins = 0.38 * corks / 3.0 * pow(1.07, l("gun_power")) * pow(1.07, l("gun_size")) * pow(1.047, l("gun_steady")) * (1.0 + 0.6 * l("gun_bounce"))
			time = 0.45 + corks * (0.63 if clerk else 1.13) + 2.4 * Game.boost("gun_reload")
		"yut":
			wins = 0.34 * pow(1.28, l("yut_clear")) * pow(3.0, l("yut_shield"))
			time = (8.0 + 1.1 * l("yut_clear") + 6.0 * l("yut_shield")) * (0.2 + 0.8 / Game.boost("yut_speed")) + (0.15 if clerk else 1.6)
		"bowl":
			var rolls := 1 + l("bowl_count")
			wins = 0.222 * rolls * pow(1.15, l("bowl_power") + l("bowl_size")) * pow(1.04, l("bowl_slow")) * pow(1.25, l("bowl_domino"))
			time = (1.2 if clerk else 3.2) + rolls * (1.3 + 1.55 * Game.boost("bowl_reload"))
		"hoop":
			var balls := Data.BALL_COUNT[l("hoop_count")]
			wins = 0.47 * balls / 3.0 * pow(1.115, l("hoop_size")) * pow(1.03, l("hoop_slow")) * pow(1.14, l("hoop_magnet")) * pow(1.21, l("hoop_fire"))
			time = balls * (1.44 + 1.3 * Game.boost("hoop_reload")) + (0.6 if clerk else 2.3)
	if DENSITY.has(kind):
		var density: Array = DENSITY[kind][l(kind + ("_count" if kind == "claw" else "_lines"))]
		wins = wins * density[0] / (1.0 + wins * density[1])
	if clerk:
		time += Data.clerk_rest(l(kind + "_wait"))
	else:
		wins *= skill
	return [time, wins]


## 한 사람이 기계 하나를 계속 할 때 분당 인형 수(이동과 환전 포함).
func manual_dolls(kind: String) -> float:
	var rate := machine_rate(kind, false)
	var speed := Data.WALK_SPEED[l("speed")] * 0.92
	var seconds := rate[0]
	var far := _far(kind)
	if l("card") == 0:
		var credits := Data.ATM_BILL[l("atm")] / Data.WON_PER_CREDIT
		var plays := float(credits) / Game.play_cost()
		var trip: float = (far[0] + ATM_TO_EXCHANGE + far[1]) / speed + 1.2 + credits / float(Data.COIN_VALUE[l("coin")]) / Data.EXCHANGE_RATE[l("exchange")]
		seconds += trip / plays
	if l("turtle") == 0:
		seconds += (far[2] * 2.0 / speed + 1.0) * rate[1] / Data.BAG_SIZE[l("bag")]
	return 60.0 * rate[1] / seconds * FOCUS


## 기계 앞에서 [ATM, 교환기, 판매대]까지의 거리(m).
func _far(kind: String) -> Array[float]:
	var spot := Main.slot(kind, l("shop")) * Vector3(0, 0, 2.05)
	return [spot.distance_to(Main.ATM_AT + Vector3(1.95, 0, 0)), spot.distance_to(Main.EXCHANGE_AT + Vector3(0, 0, 2.0)), spot.distance_to(Main.COUNTER_AT - Vector3(0, 0, 1.6))]


func clerk_dolls(kind: String) -> float:
	if l(kind + "_clerk") == 0:
		return 0.0
	var rate := machine_rate(kind, true)
	var dolls := 60.0 * rate[1] / rate[0]
	if l("turtle") == 0:
		# 직접 옮겨야 하므로 가방 크기만큼만 얹어 간다.
		dolls = minf(dolls, 1.2 * Data.BAG_SIZE[l("bag")]) * 0.6
	return dolls


## {분당 인형, 분당 수입, 기계별 분당 인형}
func totals() -> Dictionary:
	var best := "claw"
	var best_income := 0.0
	var by_kind := {}
	for kind in Data.KINDS:
		by_kind[kind] = 0.0
		if Game.has_machine(kind):
			by_kind[kind] = clerk_dolls(kind)
			var income: float = manual_dolls(kind) * Data.MACHINES[kind].mult
			if income > best_income:
				best_income = income
				best = kind
	# 새 지역에 가면 그곳의 인형을 뽑을 때까지 새 기계를 한다.
	if not _guessing and not Game.missing("shop").is_empty():
		for doll in Game.local_dolls():
			if Game.collected[doll] == 0:
				best = Data.DOLLS[doll].kind
	# 사람이 하는 동안 점원은 한 대 더 놓은 기계로 옮겨 간다. 없으면 쉰다.
	var by_hand := manual_dolls(best) * (1.0 + lucky_share())
	by_kind[best] = by_hand + (by_kind[best] if l(best + "_add") > 0 else 0.0)
	# 피버 타임에는 두 배로 빠르다.
	var fever := fever_share(by_hand) * (Data.FEVER_SPEED - 1.0)
	var dolls := 0.0
	var income := 0.0
	for kind in Data.KINDS:
		by_kind[kind] *= 1.0 + fever
		income += by_kind[kind] * Data.MACHINES[kind].mult * Game.mean_price()
	by_kind.yut *= minf(1.0, YUT_DOLLS / machine_rate("yut", false)[1])
	for kind in Data.KINDS:
		dolls += by_kind[kind]
	if l("turtle") > 0:
		# 거북이 직원이 다 나르지 못한 인형은 사람이 가방으로 나른다.
		var load := Data.cart_size(l("bag")) * Data.TURTLE_SPEED[l("turtle")] / TURTLE_TRIP * 60.0 + Data.BAG_SIZE[l("bag")]
		income *= minf(1.0, load / maxf(dolls, 0.1))
	income *= 1.0 + (Data.SHINY_VALUE - 1.0) * shiny_share()
	income *= 1.0 + 3.0 * Game.MISSION_REWARD * 0.6
	# 손님은 여러 개를 함께 주문하기도 한다. 두 번째부터는 골라 뽑는 시간이 조금 덜 든다.
	var wanted := (1.0 + mini(2 + l("shop"), Data.ORDER_MOST)) / 2.0
	var order_minutes := (Data.ORDER_REST.x + Data.ORDER_REST.y) / 120.0 + ORDER_FIND * (0.4 + 0.6 * wanted) / maxf(dolls, 0.1) + 0.5
	income += Game.mean_price() * (Game.order_price() - 1.0) * wanted / order_minutes
	return {"dolls": dolls, "income": income, "by_kind": by_kind, "best": best, "fever": fever_share(by_hand)}


## 행운의 기계로 옮겨 다니며 더 버는 비율. 행운의 기계가 덜 키운 기계이면 이득이 줄어드는 것까지 어림한다.
func lucky_share() -> float:
	if l("shop") == 0:
		return 0.0
	return Data.LUCKY_TIME / (Data.LUCKY_TIME + Data.LUCKY_REST) * (Data.LUCKY_COPIES - 1.0) * 0.5


## 피버 타임인 시간의 비율. 직접 뽑은 인형만 불빛을 채운다.
func fever_share(by_hand: float) -> float:
	var warm := Game.heat_goal() / maxf(by_hand, 0.1) * 60.0
	return Game.fever_time() / (Game.fever_time() + warm)


## 뽑은 인형 가운데 반짝이 인형의 비율. 오래 나오지 않으면 꼭 나오는 것까지 센다.
func shiny_share() -> float:
	var chance := Data.SHINY_CHANCE * Game.boost("shiny")
	return chance / (1.0 - pow(1.0 - chance, Data.SHINY_LATEST / Game.boost("shiny")))


func collect(by_kind: Dictionary, minutes: float) -> void:
	# 다음 지역으로 가려고 찾는 인형은 가끔 소품 뒤에 숨어 있기도 하다.
	_hunt += minutes
	while _hunt > HIDER_EVERY:
		_hunt -= HIDER_EVERY
		var left := Game.local_dolls().filter(func(doll: int) -> bool: return Game.collected[doll] == 0)
		left.sort_custom(func(a: int, b: int) -> bool: return Data.DOLLS[a].grade < Data.DOLLS[b].grade)
		if not left.is_empty():
			collected[left[0]] += 1.0
			Game.collected[left[0]] += 1
	var chances := {}
	for kind in Data.KINDS:
		chances[kind] = Game.chances_of(kind)
	for doll in Data.PLAIN_DOLLS.size():
		var info := Data.PLAIN_DOLLS[doll]
		var share: float = chances[info.kind][info.grade] * (0.5 if info.grade == 0 else 1.0)
		collected[doll] += by_kind[info.kind] * minutes * share
		Game.collected[doll] = int(collected[doll])
		Game.collected[Data.shiny(doll)] = int(collected[doll] * shiny_share())
	Game._income_factor = -1.0


func _run() -> void:
	var minutes := 0.0
	var dolls := 0.0
	var goal_time := -1.0
	var fevers := 0.0
	var order: Array[String] = []
	var waits: Array[float] = []
	var shop_times: Array[String] = []
	var found_times: Array[String] = []
	while minutes < 900.0:
		var now := totals()
		# 투자 대비 수입 증가가 가장 큰 업그레이드를 고른다.
		var pick := ""
		var best := 0.0
		for item in Data.UPGRADES:
			var id: String = item.id
			if Game.is_max(id) or Game.is_locked(id) or not Game.missing(id).is_empty():
				continue
			var cost := Game.cost(id)
			if policy == "cheap":
				var appeal := (8.0 if id == "shop" else 1.0) / cost
				if appeal > best:
					best = appeal
					pick = id
				continue
			Game.levels[id] += 1
			Game._income_factor = -1.0
			_guessing = true
			var gain: float = totals().income / now.income - 1.0
			_guessing = false
			Game.levels[id] -= 1
			Game._income_factor = -1.0
			# 당장 효과가 작아도 조건을 여는 업그레이드는 언젠가 산다.
			var wait: float = maxf(cost - Game.money, 0.0) / now.income + cost / now.income * 0.35 + 0.2
			var score := (gain + 0.01) / wait
			if score > best:
				best = score
				pick = id
		var spent := 0.0
		if pick.is_empty():
			spent = 1.0
		else:
			spent = maxf(Game.cost(pick) - Game.money, 0.0) / now.income + UPGRADE_SECONDS / 60.0
		if goal_time < 0.0 and dolls + now.dolls * spent >= Data.GOAL:
			goal_time = minutes + (Data.GOAL - dolls) / now.dolls
		var was_missing := not Game.missing("shop").is_empty()
		minutes += spent
		dolls += now.dolls * spent
		fevers += now.fever * spent * 60.0 / Game.fever_time()
		Game.fevers = int(fevers)
		Game.money += now.income * spent
		collect(now.by_kind, spent)
		if was_missing and Game.missing("shop").is_empty():
			found_times.append("%s %.0f분" % [Data.SHOPS[l("shop")], minutes])
		if pick.is_empty():
			if goal_time >= 0.0:
				break
			continue
		waits.append(spent)
		Game.money -= Game.cost(pick)
		Game.levels[pick] += 1
		Game._income_factor = -1.0
		order.append(pick)
		if pick == "shop":
			shop_times.append("%s %.0f분(인형 %d개, 하나에 %s)" % [Data.SHOPS[l("shop")], minutes, dolls, Data.short(Game.mean_price())])
		if verbose:
			print("%6.1f분 %-12s %d  대기 %4.1f분  인형 %6d (%5.1f/분) 수입 %s/분  주로 %s" % [
				minutes, pick, l(pick), spent, dolls, now.dolls, Data.short(now.income), now.best])
	var long := waits.filter(func(wait: float) -> bool: return wait > 10.0).size()
	waits.sort()
	print("RESULT %s skill=%.2f 목표 %d개 달성 %.0f분(%.1f시간) | 구매 %d회 | 모두 구매 %.0f분 | 대기 중앙 %.1f분, 최대 %.1f분, 10분 초과 %d회 | 도감 +%d%%" % [
		policy, skill, Data.GOAL, goal_time, goal_time / 60.0, order.size(), minutes, waits[waits.size() / 2], waits[-1], long, Game.album_percent()])
	print("RESULT 가게: ", ", ".join(shop_times))
	print("RESULT 그 지역의 인형을 모두 뽑은 때: ", ", ".join(found_times))
	if verbose:
		for cat in Data.CATEGORIES:
			var sum := 0.0
			for item in Data.UPGRADES:
				if item.cat == cat.id:
					for level in int(item.max):
						sum += Data.upgrade_cost(item.id, level)
			print("COST %s %s" % [cat.name, Data.short(sum)])
