class_name FightTrial
extends TrialMachine
## 철권: 호랑이가 되어 곰돌이와 겨룬다. 주먹은 빠르고 발차기는 느리지만 세다. 막으면 거의 아프지 않다.

const TIME := 40.0
const HEALTH: Array[float] = [100.0, 130.0]
const EDGE := 0.82
const SIZE := 0.62
const GROUND := FLOOR + 0.07
const WALK := 0.85
## 동작: [맞히는 순간, 끝나는 때(초), 닿는 거리, 아픈 정도, 밀어내는 빠르기]
const MOVES := {"punch": [0.1, 0.28, 0.56, 5.0, 0.6], "kick": [0.26, 0.6, 0.64, 12.0, 2.0]}
## 이만큼 이어서 맞으면 멀리 밀려나, 구석에서 맞기만 하지 않는다.
const CHAIN := 3

## 나와 상대: {root, doll, gloves, x, push, hp, act, age, hit, flash, chain(이어서 맞은 횟수)}
var fighters: Array[Dictionary] = []
var _think := 0.0
var _plan := ""
var _bars: Array[MeshInstance3D] = []


func _set_up() -> void:
	block(Vector3(1.96, 0.06, 0.9), Vector3(0, FLOOR + 0.035, -0.05), Color("ffe3b8"))
	for z in [-0.48, 0.38]:
		for y in [0.2, 0.34]:
			block(Vector3(1.94, 0.02, 0.02), Vector3(0, FLOOR + y, z), Color("ff9fb5") if y > 0.3 else Color("fffaf6")).visible = z < 0.0
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var root := Node3D.new()
		add_child(root)
		var doll := figure("tiger" if i == 0 else "bear", SIZE, Vector3.ZERO, root)
		var gloves: Array[MeshInstance3D] = []
		for k in 2:
			gloves.append(model("tests/glove", Vector3.ZERO, 0.95, root))
		fighters.append({"root": root, "doll": doll, "gloves": gloves, "x": side * 0.45, "push": 0.0, "hp": HEALTH[i], "act": "", "age": 0.0, "hit": false, "flash": 0.0, "chain": 0})
		block(Vector3(0.84, 0.09, 0.03), Vector3(side * 0.47, 2.08, -0.8), Color("fffaf6"))
		var bar := block(Vector3(0.8, 0.055, 0.03), Vector3(side * 0.47, 2.08, -0.785), Color("8fe0b0") if i == 0 else Color("ff9fb5"))
		_bars.append(bar)


func _begin() -> void:
	for i in 2:
		fighters[i].merge({"x": -0.45 if i == 0 else 0.45, "push": 0.0, "hp": HEALTH[i], "act": "", "age": 0.0, "hit": false, "flash": 0.0, "chain": 0}, true)
	_think = 0.8
	_plan = ""
	say("준비, 시작!")
	sound.emit("fever_end")


func _play(delta: float) -> void:
	var me := fighters[0]
	var foe := fighters[1]
	if clock > 0.7:
		_move(me, float(held(EAST)) - float(held(WEST)), delta)
		if me.act in ["", "guard"]:
			if input_fire:
				_start(me, "punch")
			elif tapped(NORTH):
				_start(me, "kick")
			else:
				me.act = "guard" if held(SOUTH) else ""
		_drive(foe, me, delta)
	for i in 2:
		_advance(fighters[i], fighters[1 - i], delta)
	# 서로 겹치지 않게 벌린다.
	var gap: float = foe.x - me.x
	if gap < 0.4:
		me.x -= (0.4 - gap) / 2.0
		foe.x += (0.4 - gap) / 2.0
	for one in fighters:
		one.x = clampf(one.x, -EDGE, EDGE)
	if foe.hp <= 0.0 or me.hp <= 0.0 or clock >= TIME:
		var won: bool = foe.hp / HEALTH[1] < me.hp / HEALTH[0]
		say("K.O.!" if minf(foe.hp, me.hp) <= 0.0 else "시간 끝!")
		sound.emit("cheer" if won else "bang")
		(foe if won else me).act = "down"
		(foe if won else me).age = 0.0
		finish(0 if not won else 2 if me.hp >= 70.0 else 1)


func _move(one: Dictionary, way: float, delta: float) -> void:
	if one.act.is_empty():
		one.x += way * WALK * delta


func _start(one: Dictionary, act: String) -> void:
	one.act = act
	one.age = 0.0
	one.hit = false
	if one == fighters[0]:
		sound.emit("throw")


## 상대의 생각: 다가와서 주먹이나 발차기를 하고, 내가 때리려 하면 가끔 막는다. 발차기 전에는 몸을 움츠린다.
func _drive(foe: Dictionary, me: Dictionary, delta: float) -> void:
	_think -= delta
	var gap: float = foe.x - me.x
	if _think <= 0.0:
		_think = randf_range(0.2, 0.44)
		var dice := randf()
		if gap > 0.6:
			_plan = "come" if dice < 0.8 else "wait"
		else:
			_plan = "punch" if dice < 0.45 else "kick" if dice < 0.68 else "guard" if dice < 0.86 else "back" if dice < 0.95 else "wait"
		if foe.act == "" and _plan in ["punch", "kick"]:
			_start(foe, _plan)
			foe.age = -0.14 if _plan == "kick" else -0.05
	if foe.act in ["", "guard"]:
		foe.act = "guard" if _plan == "guard" else ""
		if _plan == "come" and gap > 0.5:
			_move(foe, -0.9, delta)
		elif _plan == "back":
			_move(foe, 0.8, delta)


func _advance(one: Dictionary, other: Dictionary, delta: float) -> void:
	one.x += one.push * delta
	one.push = move_toward(one.push, 0.0, delta * 5.0)
	one.flash = move_toward(one.flash, 0.0, delta * 4.0)
	one.age += delta
	if MOVES.has(one.act):
		var info: Array = MOVES[one.act]
		if not one.hit and one.age >= info[0]:
			one.hit = true
			if absf(one.x - other.x) <= info[2]:
				_strike(one, other, info)
		if one.age >= info[1]:
			one.act = ""
			one.chain = 0
	elif one.act == "hurt" and one.age >= 0.26:
		one.act = ""


func _strike(one: Dictionary, other: Dictionary, info: Array) -> void:
	var way := signf(other.x - one.x)
	var guarded: bool = other.act == "guard"
	other.hp = maxf(0.0, other.hp - info[3] * (0.15 if guarded else 1.0))
	other.push = way * info[4] * (0.5 if guarded else 1.0)
	other.flash = 0.0 if guarded else 1.0
	if not guarded:
		other.act = "hurt"
		other.age = 0.0
		other.chain += 1
		if other.chain >= CHAIN:
			other.chain = 0
			other.push = way * 2.6
	sound.emit("bonk" if guarded else "punch")
	impact.emit(Vector3((one.x + other.x) / 2.0, GROUND + SIZE * 0.6, 0.2), 0.25 if guarded else 0.5 + info[3] * 0.03, Color("cfe6ff") if guarded else Color("ffe28a"))


func _show(delta: float) -> void:
	for i in 2:
		var one := fighters[i]
		if not playing:
			one.age += delta
		var way := 1.0 if i == 0 else -1.0
		var root: Node3D = one.root
		var swing := 0.0
		var lift := 0.0
		if MOVES.has(one.act):
			var info: Array = MOVES[one.act]
			swing = sin(clampf(one.age / info[1], 0.0, 1.0) * PI) if one.age > 0.0 else -0.35
		var guard: bool = one.act == "guard"
		var lean: float = {"punch": 0.22 * swing, "kick": -0.45 * swing, "hurt": -0.3, "guard": -0.08}.get(one.act, 0.0)
		if one.act == "kick":
			lift = maxf(0.0, swing) * 0.16
		if one.act == "down":
			lean = -1.45 * minf(1.0, one.age * 3.5)
		root.position = Vector3(one.x + way * maxf(0.0, swing) * 0.12, GROUND + lift + absf(sin(time * 5.0 + i)) * 0.012, 0.0)
		root.rotation = Vector3(0, 0, -lean * way)
		(one.doll as Node3D).rotation.y = way * 1.05
		(one.doll as MeshInstance3D).set_instance_shader_parameter("glow", one.flash * 0.6)
		var gloves: Array = one.gloves
		for k in 2:
			var side := -1.0 if k == 0 else 1.0
			var at := Vector3(way * 0.2, SIZE * 0.44 + sin(time * 5.0 + k * 1.4) * 0.012, 0.16 * -side)
			if guard:
				at = Vector3(way * 0.24, SIZE * 0.62, 0.09 * -side)
			elif one.act == "punch" and k == 1:
				at.x += way * swing * 0.24
			elif one.act == "kick" and k == 0:
				# 발차기는 두 팔로 몸을 던지는 모습으로 보여 준다.
				at = Vector3(way * (0.2 + 0.32 * maxf(0.0, swing)), SIZE * 0.3, 0.1)
			gloves[k].position = at
			gloves[k].rotation.y = way * PI / 2.0
	for i in 2:
		var part := maxf(0.001, fighters[i].hp / HEALTH[i])
		_bars[i].scale.x = part
		_bars[i].position.x = (-0.47 if i == 0 else 0.47) + (1.0 if i == 0 else -1.0) * 0.4 * (1.0 - part)
	_board.text = str(ceili(maxf(0.0, TIME - clock))) if playing else "클릭해서 시작"
