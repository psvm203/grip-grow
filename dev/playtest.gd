extends Node
## 실제 게임 장면을 처음부터 끝까지 로봇이 플레이한다. 걷기, 인출, 교환, 뽑기, 판매, 구매를 모두 거친다.
##   godot --headless --fixed-fps 60 --path . res://dev/playtest.tscn -- minutes=30 skip=0
## shots=폴더 every=초: 창을 띄워 그 시간마다 화면을 찍는다(--headless 없이 실행한다).
## skip: 앞에서부터 이만큼의 구매를 이미 끝낸 상태로 시작한다(economy.gd의 싼 것부터 사는 순서).

## 사람이 다음 목표를 고르고 조준하는 시간(balance.gd와 같다).
const THINK := {"claw": 3.4, "push": 5.4, "dart": 0.6, "clip": 3.9, "gun": 3.0, "yut": 1.6, "bowl": 2.0, "hoop": 1.8}

## 이만큼 모으면 팔러 간다.
const ENOUGH := 20
## 기계마다 이만큼(초) 해 보고 벌이를 재고, 이만큼 지나면 다시 해 본다.
const TRY_TIME := 40.0
const RETRY_TIME := 900.0

var minutes := 20.0
var skip := 0
var shots := ""
var every := 20.0
var _next_shot := 5.0
var main: Node3D
var bot: MachineBot
var time := 0.0
var _stops: Array[Vector3] = []
var _goal := ""
var _last_income := 0.0
var _next_report := 300.0
var _fever_time := 0.0
var _next_errand := 0.0
## 점원이 뽑아 둔 인형만 챙기러 가는 길인지.
var _errand := false
var _rates := {}
var _retry := {}
var _spent := 0.0
var _earned := 0.0
var _leave_now := false
## 지난 보고 뒤로 무엇을 하며 시간을 보냈는지(초).
var _where := {}


func _ready() -> void:
	for text in OS.get_cmdline_user_args():
		var value := text.get_slice("=", 1)
		match text.get_slice("=", 0):
			"minutes": minutes = float(value)
			"skip": skip = int(value)
			"shots": shots = value
			"every": every = float(value)
	Game.save_path = "user://playtest_%d.json" % skip
	Net.profile_path = "user://playtest_profile.json"
	Game.erase_save()
	Game.saving_enabled = false
	seed(5)
	for i in skip:
		var pick := _cheapest()
		Game.levels[pick] += 1
		if pick == "shop":
			# 지역마다 인형을 모두 하나씩 뽑아야 다음 지역으로 갈 수 있다.
			for doll in Game.local_dolls():
				Game.collected[doll] += 1
	Game._income_factor = -1.0
	# 여기까지 왔다면 피버 타임도 여러 번 지났을 것이다.
	Game.fevers = floori(skip / 6.0)
	process_physics_priority = -10
	main = load("res://scenes/main.tscn").instantiate()
	main.capture_mouse = false
	add_child(main)
	main.start_game()
	Game.doll_won.connect(func(doll: int, kind: String) -> void:
		if main.current and main.current.kind == kind:
			_earned += Game.doll_price(Data.plain(doll)))
	Game.upgraded.connect(func(id: String) -> void:
		print("PLAY %5.1f분 %s %d (인형 %d)" % [time / 60.0, id, Game.level(id), Game.total_dolls])
		if id == "shop":
			# 가게를 옮기면 설비의 자리가 달라지므로 갈 곳을 다시 정한다.
			_goal = ""
			_stops.clear())


func _cheapest() -> String:
	var pick := ""
	var best := 0.0
	for item in Data.UPGRADES:
		if Game.is_max(item.id) or Game.is_locked(item.id) or not Game.missing(item.id).is_empty():
			continue
		var appeal := (8.0 if item.id == "shop" else 1.0) / Game.cost(item.id)
		if appeal > best:
			best = appeal
			pick = item.id
	return pick


func _steer(way: Vector2) -> void:
	for pair: Array in [["left", -way.x], ["right", way.x], ["up", -way.y], ["down", way.y]]:
		if pair[1] > 0.0:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


## 해 보니 가장 많이 벌리는 기계. 이따금 다른 기계도 다시 해 본다.
func _best_machine() -> String:
	var kinds := Data.KINDS.filter(func(kind: String) -> bool: return Game.has_machine(kind) and main.stations.has(kind))
	if not Game.missing("shop").is_empty():
		return Data.DOLLS[Game.local_dolls().filter(func(doll: int) -> bool: return Game.collected[doll] == 0)[0]].kind
	for kind: String in kinds:
		if time >= float(_retry.get(kind, 0.0)):
			return kind
	kinds.sort_custom(func(a: String, b: String) -> bool: return _rates.get(a, 0.0) > _rates.get(b, 0.0))
	return kinds[0]


## 기계 앞에서 보낸 시간과 뽑은 인형의 값으로 벌이를 잰다. 가끔 나오는 반짝이 인형은 보통 인형으로 친다.
func _measure(kind: String, delta: float) -> void:
	_spent += delta
	if _spent < TRY_TIME:
		return
	_rates[kind] = _earned / _spent
	_retry[kind] = time + RETRY_TIME
	_spent = 0.0
	_earned = 0.0
	if _best_machine() != kind:
		_leave_now = true


func _physics_process(delta: float) -> void:
	time += delta
	_fever_time += delta if Game.in_fever() else 0.0
	var doing: String = "%s 하기" % main.current.key if main.mode == main.Mode.MACHINE else _goal
	_where[doing] = roundi(float(_where.get(doing, 0.0)) * 60.0 + delta * 60.0) / 60.0
	if time >= _next_report or time >= minutes * 60.0:
		print("PLAY skip=%d %5.1f분 수입 %s/분, 인형 %d, 피버 %d%%, 미션 %d" % [skip, time / 60.0, Data.short((Game.total_earned - _last_income) / (300.0 - maxf(0.0, _next_report - time)) * 60.0), Game.total_dolls, 100.0 * _fever_time / time, Game.missions_done])
		_last_income = Game.total_earned
		print("PLAY 벌이(인형 값/분): ", _rates.keys().map(func(kind: String) -> String: return "%s %s" % [kind, Data.short(_rates[kind] * 60.0)]))
		print("PLAY 보낸 시간(초): ", _where, " 크레딧 ", Game.coins, " 지폐 ", Game.bill)
		_where.clear()
		_next_report += 300.0
	# 엔딩은 사람이 눌러야 넘어가므로 목표를 이루면 마친다.
	if Game.total_dolls >= Data.GOAL:
		print("PLAY 목표 달성 %.1f분" % (time / 60.0))
		minutes = 0.0
	if time >= minutes * 60.0:
		set_physics_process(false)
		get_tree().quit()
		return
	if shots and time >= _next_shot:
		_next_shot += every
		get_viewport().get_texture().get_image().save_jpg("%s/p%d_%04d.jpg" % [shots, skip, int(time)], 0.85)
	if main.mode == main.Mode.MACHINE:
		var machine: Machine = main.current
		machine.input_fire = false
		if main.is_physics_processing():
			main.set_physics_process(false)
		bot.drive(delta)
		_measure(machine.kind, delta)
		var full := main.turtle == null and Game.tray(machine.key).size() + Game.bag.size() >= Game.bag_size()
		if not machine.busy() and (_leave_now or full or not Game.can_play() or Game.can_buy(_cheapest())):
			_leave_now = false
			machine.clear_input()
			main.leave()
			main.set_physics_process(true)
		return
	if Game.can_buy(_cheapest()):
		Game.buy(_cheapest())
		return
	# 걸어가는 시간은 세지 않고 그 자리에서 돌린다.
	if _goal.is_empty() or _stops.is_empty():
		_choose()
	# 가게를 옮기는 연출이 끝나면 설비가 다른 자리에 있으므로 늘 지금 자리로 간다.
	if _stops.size() == 1:
		_stops[0] = main.stations[_goal].pad_position()
	var gap := _stops[0] - (main.player as Node3D).global_position
	var flat := Vector2(gap.x, gap.z)
	if flat.length() < 0.4:
		if _stops.size() > 1:
			_stops.pop_front()
			return
		_steer(Vector2.ZERO)
		if _done():
			_goal = ""
			_stops.clear()
	else:
		main.turn_view(atan2(-flat.x, -flat.y), 0.0)
		_steer(Vector2(0, -1))


func _choose() -> void:
	_goal = main._next_goal()[0]
	# 점원이 뽑아 둔 인형은 이따금만 챙기러 가고, 가방이 다 차기를 기다리지 않고 판다.
	_errand = false
	if _goal in Data.KINDS and _goal != _best_machine() and not Game.tray(_goal).is_empty():
		_errand = time >= _next_errand
		if not _errand:
			_goal = _best_machine() if Game.can_play() else "exchange" if Game.bill > 0 else "atm"
		else:
			_next_errand = time + 60.0 / main.machines.size()
	if Game.bag.size() >= mini(Game.bag_size(), ENOUGH):
		_goal = "counter"
		_errand = false
	if _goal in Data.KINDS and Game.tray(_goal).is_empty():
		_goal = _best_machine()
	_stops = [main.stations[_goal].pad_position()]


func _done() -> bool:
	match _goal:
		"atm": return Game.bill > 0 or Game.level("card") > 0
		"exchange": return Game.bill == 0
		"counter": return Game.bag.is_empty()
	if _errand:
		return Game.tray(_goal).is_empty() or Game.bag.size() >= Game.bag_size()
	if not Game.tray(_goal).is_empty() and Game.bag.size() < Game.bag_size() and main.turtle == null:
		return false
	if Game.bag.size() >= Game.bag_size() or not Game.can_play():
		return true
	var way: Vector3 = main.stations[_goal].global_position - main.player.global_position
	main.turn_view(atan2(-way.x, -way.z), 0.0)
	main._interact()
	if main.mode == main.Mode.MACHINE:
		bot = MachineBot.new(main.current)
		bot.think_time = THINK[main.current.kind]
		bot.aim_time = {"yut": 0.7, "hoop": 0.8}.get(main.current.kind, 1.1)
	return true
