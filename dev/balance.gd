extends Node
## 기계별 1회 시간, 성공률, 분당 수입을 로봇으로 측정한다. 화면 없이 빠르게 돌린다.
##   godot --headless --fixed-fps 60 --path . res://dev/balance.tscn -- kind=claw level=0 count=24 seconds=240
## 분당 수입은 일반 등급 인형 1개의 가격을 1로 본 값이다. 윷놀이는 번호마다 등급이 달라 뽑은 인형의 등급 가격을 함께 센다.
## level은 전용 업그레이드의 진행 비율(0~1), one은 하나만 최대로 올릴 업그레이드, dolls는 인형 수(줄 수) 단계만 따로 정할 때 쓴다.
## saves는 미끄러지는 인형을 꽉 쥐는 솜씨의 배율이다(0이면 쥐지 않는다).
## shop과 luck은 가게와 '높은 등급 확률'의 단계다(기본은 기계가 해금되는 가게와 0단계).

var kind := "claw"
var progress := 0.0
var copies := 24
var seconds := 240.0
var think := -1.0
var one := ""
var shop := -1
var luck := 0
var saves := 1.0

var _machines: Array[Machine] = []
var _bots: Array[MachineBot] = []
var _time := 0.0
var _started := 0


func _ready() -> void:
	var dolls := -1
	for text in OS.get_cmdline_user_args():
		var value := text.get_slice("=", 1)
		match text.get_slice("=", 0):
			"kind": kind = value
			"level": progress = float(value)
			"count": copies = int(value)
			"seconds": seconds = float(value)
			"dolls": dolls = int(value)
			"think": think = float(value)
			"one": one = value
			"shop": shop = int(value)
			"luck": luck = int(value)
			"saves": saves = float(value)
	Game.saving_enabled = false
	seed(12345)
	for item in Data.UPGRADES:
		if item.cat == kind:
			Game.levels[item.id] = floori(item.max * progress + 0.001)
	if one:
		Game.levels[one] = Data.upgrade(one).max
	if dolls >= 0 and Machine.COUNT_UPGRADE.has(kind):
		Game.levels[Machine.COUNT_UPGRADE[kind]] = dolls
	Game.levels["shop"] = shop if shop >= 0 else int(Data.MACHINES[kind].shop)
	Game.levels["luck"] = luck
	Game.collected.fill(0)
	Game.events_enabled = false
	Game.learn("squeeze")
	for i in copies:
		var machine := Machine.create(kind, false)
		machine.free_play = true
		machine.played = true
		machine.key = "%s_%d" % [kind, i]
		machine.position = Vector3((i % 8) * 4.0, 0, (i / 8) * 4.0)
		add_child(machine)
		_machines.append(machine)
		var bot := MachineBot.new(machine)
		# 사람이 다음 목표를 고르는 시간
		bot.think_time = think if think >= 0.0 else {"claw": 3.4, "push": 5.4, "clip": 3.9, "gun": 4.8, "yut": 1.6, "hoop": 1.8}[kind]
		bot.aim_time = {"yut": 0.7, "hoop": 0.8}.get(kind, 1.1)
		bot.saves = saves
		_bots.append(bot)


func _physics_process(delta: float) -> void:
	if _started == 0:
		_started = Time.get_ticks_usec()
	_time += delta
	for bot in _bots:
		bot.drive(delta)
	if _time < seconds:
		return
	var attempts := 0
	var wins := 0
	for machine in _machines:
		attempts += machine.attempts
		wins += machine.wins
	var total := _time * copies
	var each := total / maxi(1, attempts)
	var rate := float(wins) / maxi(1, attempts)
	# 인형마다 등급 가격을 더해, 인형을 뽑을 때 나오는 등급의 평균 가격으로 나눈다.
	var worth := 0.0
	for doll in Data.PLAIN_DOLLS.size():
		worth += Game.collected[doll] * Data.GRADE_VALUE[Data.PLAIN_DOLLS[doll].grade]
	var chances := Data.grade_chances(Game.level("shop"), luck)
	var mean := 0.0
	for grade in chances.size():
		mean += chances[grade] * Data.GRADE_VALUE[grade]
	var fair: float = 60.0 * worth / mean / total * Data.MACHINES[kind].mult
	var income: float = fair if kind == "yut" else 60.0 * wins / total * Data.MACHINES[kind].mult
	print("RESULT %s level=%.2f%s dolls=%d attempts=%d time=%.2fs per_try=%.3f wins/min=%.2f income=%.2f (등급까지 %.2f) cpu=%.0fus" % [
		kind, progress, " one=" + one if one else "", _machines[0].target_count(), attempts, each, rate, 60.0 * wins / total, income, fair,
		(Time.get_ticks_usec() - _started) / (_time * 60.0) / copies])
	get_tree().quit()
