extends Node
## 기계별 1회 시간, 성공률, 분당 수입을 로봇으로 측정한다. 화면 없이 빠르게 돌린다.
##   godot --headless --fixed-fps 60 --path . res://dev/balance.tscn -- kind=claw level=0 count=24 seconds=240
## level은 전용 업그레이드의 진행 비율(0~1), one은 하나만 최대로 올릴 업그레이드, dolls는 인형 수(줄 수) 단계만 따로 정할 때 쓴다.

var kind := "claw"
var progress := 0.0
var copies := 24
var seconds := 240.0
var think := -1.0
var one := ""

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
	Game.saving_enabled = false
	seed(12345)
	for item in Data.UPGRADES:
		if item.cat == kind:
			Game.levels[item.id] = floori(item.max * progress + 0.001)
	if one:
		Game.levels[one] = Data.upgrade(one).max
	if dolls >= 0 and Machine.COUNT_UPGRADE.has(kind):
		Game.levels[Machine.COUNT_UPGRADE[kind]] = dolls
	Game.levels["shop"] = Data.MACHINES[kind].shop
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
		bot.think_time = think if think >= 0.0 else {"claw": 3.4, "push": 5.4, "clip": 3.9, "gun": 4.8}[kind]
		bot.aim_time = 1.1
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
	var income: float = 60.0 * wins / total * Data.MACHINES[kind].mult
	print("RESULT %s level=%.2f%s dolls=%d attempts=%d time=%.2fs per_try=%.3f wins/min=%.2f income=%.2f cpu=%.0fus" % [
		kind, progress, " one=" + one if one else "", _machines[0].target_count(), attempts, each, rate, 60.0 * wins / total, income,
		(Time.get_ticks_usec() - _started) / (_time * 60.0) / copies])
	get_tree().quit()
