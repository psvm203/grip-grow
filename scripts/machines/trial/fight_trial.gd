class_name FightTrial
extends TrialMachine
## 철권: 호랑이가 되어 곰돌이와 겨룬다. 가만히 서 있으면 상단과 중단을 막고, 앉으면 하단을 막고 상단을 피한다.
## 크게 휘두른 기술은 막히거나 빗나가면 한동안 움직이지 못한다. 그 틈에 바로 되받아치는 것이 딜레이 캐치다.

const TIME := 45.0
const HEALTH := 150.0
const EDGE := 0.84
const SIZE := 0.62
const GROUND := FLOOR + 0.07
const WALK := 0.8
## 둘 사이에 늘 두는 거리.
const CLOSE := 0.4

enum { HIGH, MID, LOW }

## 기술. hit: 맞는 순간(초), end: 빗나갔을 때 다시 움직일 때까지(초), reach: 닿는 거리, hurt: 아픈 정도, push: 밀어내는 빠르기, level: 상단·중단·하단,
## open: 막혔을 때 상대보다 늦게 움직이는 시간(초), next: 이어서 누르면 나가는 기술, lift: 띄우는 빠르기, down: 쓰러뜨리는지.
const MOVES := {
	"jab": {"hit": 0.1, "end": 0.3, "reach": 0.62, "hurt": 6.0, "push": 0.45, "level": HIGH, "open": -0.03, "next": "cross"},
	"cross": {"hit": 0.1, "end": 0.38, "reach": 0.64, "hurt": 8.0, "push": 0.6, "level": HIGH, "open": 0.05, "next": "hook"},
	"hook": {"hit": 0.2, "end": 0.72, "reach": 0.68, "hurt": 15.0, "push": 2.5, "level": MID, "open": 0.36, "down": true},
	"kick": {"hit": 0.22, "end": 0.66, "reach": 0.74, "hurt": 16.0, "push": 1.9, "level": MID, "open": 0.3},
	"rise": {"hit": 0.24, "end": 0.9, "reach": 0.62, "hurt": 13.0, "push": 0.35, "level": MID, "open": 0.55, "lift": 2.15},
	"sweep": {"hit": 0.3, "end": 0.9, "reach": 0.7, "hurt": 11.0, "push": 0.8, "level": LOW, "open": 0.5, "down": true},
}
## 막은 쪽이 굳는 시간과, 맞은 쪽이 비틀거리는 시간(초).
const BLOCK := 0.2
const STAGGER := 0.32
## 미리 누른 것을 이만큼(초) 기억했다가 움직일 수 있게 되는 순간 내보낸다. 막고 바로 되받아치기 쉽다.
const BUFFER := 0.2
## 상대가 이만큼 넘게 움직이지 못할 때 때리면 딜레이 캐치다.
const PUNISH := 0.1
const PUNISH_HURT := 1.3
const COUNTER_HURT := 1.2
## 이어서 맞을수록 덜 아프다.
const SCALE: Array[float] = [1.0, 0.85, 0.7, 0.55, 0.45, 0.35]
const JUGGLES := 4
const FALL := 5.4
## 체력이 이보다 적게(비율) 남으면 불타올라 더 세진다.
const RAGE := 0.25

## 나와 상대. act: 하고 있는 것(기술 이름, block, open, hurt, air, wall, down, wake, step), left: act가 끝날 때까지 남은 시간.
var fighters: Array[Dictionary] = []
var _freeze := 0.0
var _slow := 0.0
## 승부가 난 뒤 판을 끝낼 때까지 남은 시간. 아직이면 음수다.
var _over := -1.0
var _tap_time: Array[float] = [-9.0, -9.0]
## 상대의 생각: 할 일, 다시 생각할 때까지 남은 시간, 이어서 칠 횟수, 되받아칠지.
var _plan := ""
var _think := 0.0
var _string := 0
var _answer := -1.0
## 내가 시작한 기술을 상대가 막기로 했는지.
var _reads := false
var _bars: Array[MeshInstance3D] = []
var _ghosts: Array[MeshInstance3D] = []
var _notes: Array[Label3D] = []
var _combos: Array[Label3D] = []
var _marks: Array[Label3D] = []


func _set_up() -> void:
	block(Vector3(1.96, 0.06, 0.9), Vector3(0, FLOOR + 0.035, -0.05), Color("ffe3b8"))
	block(Vector3(0.5, 0.004, 0.5), Vector3(0, GROUND - 0.003, -0.05), Color("ffc9a0")).rotation.y = PI / 4.0
	for y in [0.2, 0.34]:
		block(Vector3(1.94, 0.02, 0.02), Vector3(0, FLOOR + y, -0.48), Color("ff9fb5") if y > 0.3 else Color("fffaf6"))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var root := Node3D.new()
		add_child(root)
		var doll := figure("tiger" if i == 0 else "bear", SIZE, Vector3.ZERO, root)
		var gloves: Array[MeshInstance3D] = []
		for k in 2:
			gloves.append(model("tests/glove", Vector3.ZERO, 0.95, root))
		var boot := model("tests/boot", Vector3.ZERO, 0.95, root)
		fighters.append({"index": i, "root": root, "doll": doll, "size": doll.scale, "gloves": gloves, "boot": boot})
		block(Vector3(0.84, 0.09, 0.03), Vector3(side * 0.47, 2.08, -0.8), Color("fffaf6"))
		_ghosts.append(block(Vector3(0.8, 0.055, 0.03), Vector3(side * 0.47, 2.08, -0.79), Color("ffe28a")))
		_bars.append(block(Vector3(0.8, 0.055, 0.03), Vector3(side * 0.47, 2.08, -0.78), Color("8fe0b0") if i == 0 else Color("ff9fb5")))
		_notes.append(_words(0.15, Vector3(side * 0.62, 1.86, -0.3)))
		_combos.append(_words(0.12, Vector3(side * 0.62, 1.7, -0.3)))
		_marks.append(_words(0.2, Vector3.ZERO))
	_stand_ready()


func _words(size: float, at: Vector3) -> Label3D:
	var label := Toys.label("", size, Color.WHITE, Color("6b5a78"))
	label.position = at
	label.no_depth_test = true
	label.set_meta("left", 0.0)
	add_child(label)
	return label


func _stand_ready() -> void:
	for i in 2:
		fighters[i].merge({"x": -0.45 if i == 0 else 0.45, "y": 0.0, "push": 0.0, "rise": 0.0, "hp": HEALTH, "ghost": HEALTH, "act": "", "age": 0.0, "left": 0.0, "done": false, "flash": 0.0,
			"crouch": false, "walk": 0.0, "want": "", "want_left": 0.0, "chain": "", "hits": 0, "sum": 0.0, "juggled": 0, "walled": false}, true)


func _begin() -> void:
	_stand_ready()
	_freeze = 0.0
	_slow = 0.0
	_over = -1.0
	_think = 0.6
	_plan = ""
	_string = 0
	_answer = -1.0
	say("준비!")
	sound.emit("tick")


func _play(delta: float) -> void:
	var me := fighters[0]
	var foe := fighters[1]
	var fighting := clock > 0.9 and _over < 0.0
	if clock > 0.9 and clock - delta <= 0.9:
		say("파이트!")
		sound.emit("fever_end")
	if fighting:
		_listen(me)
	# 세게 맞는 순간에는 잠깐 멈추고, 승부가 나면 느리게 흐른다.
	if _freeze > 0.0:
		_freeze -= delta
		return
	var ending := _over >= 0.0
	if ending:
		_over -= delta
		delta *= 0.35
	if fighting:
		_drive(foe, me, delta)
		for one in fighters:
			_obey(one, delta)
	else:
		me.crouch = false
		me.walk = 0.0
		foe.walk = 0.0
	for i in 2:
		_advance(fighters[i], fighters[1 - i], delta)
	_keep_apart(me, foe)
	if fighting and (foe.hp <= 0.0 or me.hp <= 0.0 or clock >= TIME + 0.9):
		_over = 0.9
		say("K.O.!" if minf(foe.hp, me.hp) <= 0.0 else "시간 끝!")
		sound.emit("heavy")
	elif ending and _over < 0.0:
		_judge()


func _judge() -> void:
	var me := fighters[0]
	var foe := fighters[1]
	var won: bool = me.hp > foe.hp
	_over = -1.0
	if won:
		sound.emit("cheer")
		say("퍼펙트!" if me.hp >= HEALTH else "이겼어요!")
	var loser := foe if won else me
	loser.act = "down"
	loser.left = 99.0
	loser.y = 0.0
	finish(0 if not won else 3 if me.hp >= HEALTH else 2 if me.hp >= HEALTH * 0.6 else 1)


# ------------------------------------------------------------------ 누르는 것
func _listen(me: Dictionary) -> void:
	var down := held(SOUTH)
	me.walk = float(held(EAST)) - float(held(WEST))
	me.crouch = down
	if input_fire:
		_ask(me, "rise" if down else "punch")
	elif tapped(NORTH):
		_ask(me, "sweep" if down else "kick")
	for side in 2:
		if tapped([WEST, EAST][side]):
			# 같은 쪽을 톡톡 두 번 누르면 재빨리 물러서거나 파고든다.
			if time - _tap_time[side] < 0.26:
				_ask(me, ["back", "dash"][side])
			_tap_time[side] = time


func _ask(one: Dictionary, want: String) -> void:
	one.want = want
	one.want_left = BUFFER


## 마음대로 움직일 수 있는지.
static func _free(one: Dictionary) -> bool:
	return one.act.is_empty() or one.act == "step" and one.left < 0.08


## 미리 누른 것을 할 수 있게 되면 한다.
func _obey(one: Dictionary, delta: float) -> void:
	one.want_left -= delta
	if one.want_left <= 0.0:
		one.want = ""
	var want: String = one.want
	if want.is_empty():
		return
	if want == "punch" and not one.chain.is_empty() and (one.act == "open" or MOVES.has(one.act) and one.done and one.age >= MOVES[one.act].hit + 0.07):
		one.want = ""
		_start(one, one.chain)
	elif _free(one):
		one.want = ""
		if want in ["back", "dash"]:
			one.act = "step"
			one.left = 0.22
			one.push = _way(one) * (2.0 if want == "dash" else -2.5)
			sound.emit("hop")
		else:
			_start(one, "jab" if want == "punch" else want)


func _start(one: Dictionary, act: String, lag := 0.0) -> void:
	one.act = act
	one.age = -lag
	one.done = false
	one.chain = MOVES[act].get("next", "")
	if one.index == 0:
		_reads = randf() < (0.62 if foe_wary() else 0.42)
		sound.emit("throw")


## 같은 기술만 되풀이하면 상대가 잘 막는다.
func foe_wary() -> bool:
	return fighters[1].hits > 2 or fighters[1].hp < HEALTH * 0.4


func _way(one: Dictionary) -> float:
	return 1.0 if one.index == 0 else -1.0


# ------------------------------------------------------------------ 상대
## 다가와서 주먹을 이어서 치거나, 큰 기술을 쓰거나, 다리를 건다. 큰 기술 앞에는 몸을 움츠려 알려 준다.
func _drive(foe: Dictionary, me: Dictionary, delta: float) -> void:
	_think -= delta
	var gap: float = foe.x - me.x
	foe.walk = 0.0
	foe.crouch = false
	# 내가 크게 빗나가거나 막히면 가끔 되받아친다.
	var slack := _slack(me)
	if slack > 0.3 and gap < 0.7 and _free(foe):
		if _answer < 0.0:
			_answer = randf()
			_think = maxf(_think, 0.12)
		elif _answer < 0.45 and _think <= 0.06:
			_start(foe, "rise" if slack > 0.34 and _answer < 0.2 else "jab")
			_string = 2
			_answer = 1.0
			return
	elif slack <= 0.0:
		_answer = -1.0
	if _string > 0 and MOVES.has(foe.act) and not foe.chain.is_empty() and foe.want.is_empty():
		_string -= 1
		_ask(foe, "punch")
	if not _free(foe):
		return
	if MOVES.has(me.act) and _reads:
		foe.crouch = MOVES[me.act].level == LOW
		return
	if _think <= 0.0:
		_think = randf_range(0.28, 0.6)
		var dice := randf()
		if gap > 0.68:
			_plan = "come" if dice < 0.72 else "kick" if dice < 0.8 else "wait"
		else:
			_plan = "jab" if dice < 0.26 else "kick" if dice < 0.42 else "sweep" if dice < 0.56 else "rise" if dice < 0.7 else "string" if dice < 0.84 else "back" if dice < 0.92 else "wait"
		if _plan in ["jab", "string"]:
			_string = 2 if _plan == "string" else randi() % 2
			_start(foe, "jab", 0.08)
		elif MOVES.has(_plan):
			_start(foe, _plan, {"kick": 0.14, "sweep": 0.2, "rise": 0.18}[_plan])
			sound.emit("tick")
	if _plan == "come" and gap > 0.56:
		foe.walk = -0.9
	elif _plan == "back":
		foe.walk = 0.8


## 앞으로 이만큼(초) 움직이지 못한다. 공격이 닿기 전이면 0이다.
static func _slack(one: Dictionary) -> float:
	if one.act == "open":
		return one.left
	if MOVES.has(one.act) and one.done:
		return MOVES[one.act].end - one.age
	return 0.0


# ------------------------------------------------------------------ 움직임
func _advance(one: Dictionary, other: Dictionary, delta: float) -> void:
	one.age += delta
	one.left -= delta
	one.x += one.push * delta
	one.push = move_toward(one.push, 0.0, delta * (1.6 if one.act == "air" else 6.0))
	one.flash = move_toward(one.flash, 0.0, delta * 4.0)
	one.ghost = maxf(one.hp, one.ghost - delta * 60.0) if one.hits == 0 else one.ghost
	if one.act.is_empty() and not one.crouch:
		one.x += one.walk * WALK * (1.0 if one.walk * _way(one) > 0.0 else 0.75) * delta
	if MOVES.has(one.act):
		var info: Dictionary = MOVES[one.act]
		if not one.done and one.age >= info.hit:
			one.done = true
			if absf(one.x - other.x) <= info.reach:
				_touch(one, other, info)
		elif one.age >= info.end:
			_recover(one)
	elif one.act == "air":
		one.rise -= FALL * delta
		one.y += one.rise * delta
		if one.y <= 0.0 and one.rise < 0.0:
			one.y = 0.0
			one.act = "down"
			one.left = 0.55
			sound.emit("bonk")
	elif not one.act.is_empty() and one.left <= 0.0:
		if one.act == "down" and one.hp > 0.0:
			one.act = "wake"
			one.left = 0.3
		elif one.act == "wall":
			one.act = "air"
			one.rise = 0.0
			one.y = maxf(one.y, 0.02)
		elif one.act != "down":
			_recover(one)


## 다시 마음대로 움직인다. 맞고 있던 것이 끝나면 이어서 맞은 횟수도 지운다.
func _recover(one: Dictionary) -> void:
	one.act = ""
	one.age = 0.0
	one.chain = ""
	one.hits = 0
	one.sum = 0.0
	one.juggled = 0
	one.walled = false


func _keep_apart(me: Dictionary, foe: Dictionary) -> void:
	for one in fighters:
		if absf(one.x) > EDGE and absf(one.push) > 1.1 and one.act in ["hurt", "air"] and not one.walled and signf(one.push) == signf(one.x):
			one.walled = true
			one.act = "wall"
			one.left = 0.42
			_freeze = 0.07
			_note(1 - int(one.index), "벽꽝!", Color("ffb36b"))
			sound.emit("bang")
			impact.emit(Vector3(signf(one.x) * 0.95, GROUND + one.y + SIZE * 0.5, 0.0), 0.8, Color("ffcf9a"))
		one.x = clampf(one.x, -EDGE, EDGE)
	var gap: float = foe.x - me.x
	if gap < CLOSE and absf(foe.y - me.y) < 0.35:
		var more := (CLOSE - gap) / 2.0
		me.x = clampf(me.x - more, -EDGE, EDGE - CLOSE)
		foe.x = clampf(me.x + CLOSE, -EDGE + CLOSE, EDGE)


## 뻗은 기술이 상대에게 닿았다.
func _touch(one: Dictionary, other: Dictionary, info: Dictionary) -> void:
	if other.act in ["down", "wake"]:
		return
	var ducking: bool = other.crouch and (_free(other) or other.act == "block")
	if ducking and info.level == HIGH or other.y > 0.12 and info.level == LOW:
		return
	var mine := int(one.index)
	var guards: bool = (_free(other) and other.walk * _way(other) <= 0.0 or other.act == "block") and ducking == (info.level == LOW)
	if mine == 0 and other.act != "block":
		guards = guards and _reads
	var way := _way(one)
	var at := Vector3((one.x + other.x) / 2.0, GROUND + other.y + SIZE * [0.72, 0.5, 0.14][info.level], 0.2)
	if guards:
		other.act = "block"
		other.left = BLOCK
		other.push = way * minf(info.push, 1.0) * 0.6
		one.act = "open"
		one.age = 0.0
		one.left = BLOCK + info.open
		sound.emit("guard")
		impact.emit(at, 0.12, Color("cfe6ff"))
		return
	var slack := _slack(other)
	var force: float = info.hurt * SCALE[mini(other.hits, SCALE.size() - 1)]
	if one.hp < HEALTH * RAGE:
		force *= 1.15
	if slack > PUNISH:
		force *= PUNISH_HURT
		_note(mine, "딜레이 캐치!", Color("ffe28a"))
		sound.emit("exact")
	elif MOVES.has(other.act):
		force *= COUNTER_HURT
		_note(mine, "카운터!", Color("ff9fb5"))
	other.hp = maxf(0.0, other.hp - force)
	other.hits += 1
	other.sum += force
	other.flash = 1.0
	other.age = 0.0
	other.chain = ""
	other.push = way * info.push
	var heavy: bool = info.hurt > 10.0
	if other.act in ["air", "wall"] or info.has("lift") or other.hp <= 0.0:
		# 띄운 상대는 떨어지기 전에 이어서 때릴 수 있다. 몇 번 맞으면 멀리 날아간다.
		var last: bool = other.juggled >= JUGGLES or info.get("down", false) or other.hp <= 0.0
		other.rise = info.get("lift", 1.25 - 0.13 * other.juggled) if not last else 1.0
		other.push = way * (2.4 if last else info.push * 0.8 + 0.15)
		other.juggled = 9 if last else other.juggled + 1
		other.act = "air"
	elif info.get("down", false):
		other.act = "air"
		other.rise = 0.9 if info.level == LOW else 1.2
		other.juggled = 9
	else:
		other.act = "hurt"
		other.left = STAGGER + (0.08 if heavy else 0.0)
	if info.has("lift"):
		sound.emit("launch")
	_freeze = 0.1 if heavy else 0.045
	sound.emit("heavy" if heavy else "punch")
	impact.emit(at, 0.35 + force * 0.03, Color("ffe28a") if heavy else Color("fff3c8"))
	if other.hits > 1:
		_combos[mine].text = "%d히트 %d" % [other.hits, roundi(other.sum)]
		_combos[mine].set_meta("left", 1.3)
		_combos[mine].scale = Vector3.ONE * 1.3


func _note(whose: int, text: String, color: Color) -> void:
	_notes[whose].text = text
	_notes[whose].modulate = color
	_notes[whose].set_meta("left", 1.1)
	_notes[whose].scale = Vector3.ONE * 1.6


# ------------------------------------------------------------------ 보여 주기
func _show(delta: float) -> void:
	for i in 2:
		_pose(i, delta)
		var part := maxf(0.001, fighters[i].hp / HEALTH)
		var trail := maxf(0.001, fighters[i].ghost / HEALTH)
		for pair: Array in [[_bars[i], part], [_ghosts[i], trail]]:
			pair[0].scale.x = pair[1]
			pair[0].position.x = (-0.47 if i == 0 else 0.47) + (1.0 if i == 0 else -1.0) * 0.4 * (1.0 - pair[1])
		for label: Label3D in [_notes[i], _combos[i]]:
			var left: float = label.get_meta("left") - delta
			label.set_meta("left", left)
			label.visible = left > 0.0
			label.scale = label.scale.lerp(Vector3.ONE, minf(1.0, delta * 12.0))
	_board.text = str(ceili(clampf(TIME + 0.9 - clock, 0.0, TIME))) if playing else "클릭해서 시작"


func _pose(index: int, delta: float) -> void:
	var one := fighters[index]
	var way := _way(one)
	if not playing:
		one.age += delta
	var act: String = one.act
	var info: Dictionary = MOVES.get(act, {})
	# 기술마다 0에서 1로 뻗었다가 거둔다. 뻗기 전에는 뒤로 당긴다.
	var reach := 0.0
	if not info.is_empty():
		reach = -0.5 * smoothstep(-0.2, 0.0, one.age) if one.age < 0.0 else ease(one.age / info.hit, 2.2) if one.age < info.hit else 1.0 - smoothstep(info.hit + 0.08, minf(info.end, info.hit + 0.34), one.age)
	elif act == "open":
		reach = 0.55
	var lean: float = {"jab": 0.12, "cross": 0.22, "hook": 0.36, "kick": -0.42, "rise": -0.12, "sweep": -0.2}.get(act, 0.0) * reach
	var squash := 1.0
	var lift: float = {"kick": 0.07, "rise": 0.12}.get(act, 0.0) * maxf(0.0, reach)
	var low: bool = act == "sweep" or act == "rise" and one.age < info.hit * 0.6 or one.crouch and act in ["", "block"]
	if low:
		squash = 0.72
	match act:
		"open": lean = 0.24 + 0.05 * sin(time * 22.0)
		"hurt": lean = -0.34
		"block": lean = -0.1
		"wall": lean = -0.2
		"air": lean = -1.25 * smoothstep(0.0, 0.16, one.age)
		"down": lean = -1.5
		"wake": lean = -1.5 * clampf(one.left / 0.3, 0.0, 1.0)
		"step": lean = -0.18 * signf(one.push * way) * -1.0
	var won: bool = not playing and act != "down" and one.hp > 0.0 and clock > 1.0
	if won:
		lift = absf(sin(time * 7.0)) * 0.09
	var root: Node3D = one.root
	root.position = Vector3(one.x + way * maxf(0.0, reach) * (0.1 if act != "sweep" else 0.03), GROUND + one.y + lift + absf(sin(time * 5.0 + index)) * 0.01, 0.0)
	if one.act in ["air", "down"]:
		root.position.y += 0.12 * minf(1.0, -lean)
	root.rotation = Vector3(0, 0, -lean * way)
	var doll: MeshInstance3D = one.doll
	var size: Vector3 = one.size
	doll.scale = doll.scale.lerp(Vector3(size.x * (2.0 - squash) ** 0.5, size.y * squash, size.z * (2.0 - squash) ** 0.5), minf(1.0, delta * 22.0))
	doll.rotation.y = way * (1.05 - 0.5 * float(act == "hook") * maxf(0.0, reach))
	var rage: bool = one.hp < HEALTH * RAGE and one.hp > 0.0 and playing
	doll.set_instance_shader_parameter("glow", maxf(one.flash * 0.6, (0.16 + 0.12 * sin(time * 9.0)) * float(rage)))
	var gloves: Array = one.gloves
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		var at := Vector3(way * 0.2, SIZE * 0.46 * squash + sin(time * 5.0 + k * 1.4) * 0.012, 0.16 * -side)
		if act == "block" or act.is_empty() and playing and one.walk * way <= 0.0:
			at = Vector3(way * 0.23, SIZE * 0.6 * squash, 0.09 * -side)
		elif act == "jab" and k == 1 or act == "cross" and k == 0:
			at += Vector3(way * reach * 0.27, 0.1 * maxf(0.0, reach), 0.06 * side * reach)
		elif act == "hook" and k == 1:
			at += Vector3(way * reach * 0.27, 0.07, -0.18 * (1.0 - absf(reach)))
		elif act == "rise" and k == 1:
			at = Vector3(way * (0.16 + 0.18 * maxf(0.0, reach)), SIZE * lerpf(0.2, 1.0, maxf(0.0, reach)), 0.02)
		elif act == "open" and k == 1:
			at += Vector3(way * 0.16, -0.12, 0)
		elif won:
			at = Vector3(way * 0.06, SIZE * 0.95, 0.24 * -side)
		gloves[k].position = at
		gloves[k].rotation = Vector3(-1.1 * maxf(0.0, reach) if act == "rise" and k == 1 else 0.0, way * PI / 2.0, 0)
	var boot: MeshInstance3D = one.boot
	boot.visible = act in ["kick", "sweep"] and reach > 0.02
	boot.position = Vector3(way * (0.1 + 0.36 * reach), SIZE * 0.42 if act == "kick" else 0.02, 0.1)
	boot.rotation = Vector3(-0.5 if act == "kick" else 0.0, way * PI / 2.0, 0)
	# 되받아칠 수 있는 동안에는 머리 위에 느낌표를 띄운다.
	_marks[index].text = "!"
	_marks[index].visible = playing and act == "open" and one.left > 0.12
	_marks[index].modulate = Color("ffe28a")
	_marks[index].position = root.position + Vector3(0, SIZE * 1.22 + 0.03 * sin(time * 20.0), 0.1)


func view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 1.72, 2.75)).looking_at(Vector3(0, 1.52, 0))
