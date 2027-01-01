class_name FightTrial
extends TrialMachine
## 격투 기계: 호랑이가 되어 곰돌이와 겨룬다. 가만히 서 있으면 상단과 중단을 막고, 앉으면 하단을 막고 상단을 피한다.
## 기술은 상단, 중단, 하단 세 가지다.
## 막히거나 헛친 쪽은 한동안 굳는다. 그 틈에 들어가는 기술은 막을 수 없고, 이것이 딜레이 캐치다.
## 앞에 앉으면 저절로 판이 시작되고, 끝나면 이어서 다음 판을 한다. 걸린 인형을 미리 보여 주고, 귀한 인형일수록 상대가 강하다.
## 함께할 때 다른 사람이 앞에 앉으면 곰돌이를 맡아 둘이 겨룬다. 판정은 먼저 앉은 사람의 게임이 맡고, 두 선수가 프레임마다
## 무엇을 했는지만 보낸다(take_feed). 나머지 게임은 같은 일을 같은 차례로 되풀이해 똑같은 싸움을 보여 준다.
## 여기서는 판정만 하고, 움직이는 모습은 Fighter가, 불꽃과 번개는 FightEffects가 맡는다.

const TIME := 45.0
## READY를 보여 주는 시간과, 승부가 난 뒤 다음 판까지 쉬는 시간(초).
const INTRO := 1.2
const REMATCH := 2.6
const HEALTH := 150.0
const EDGE := 0.84
const SIZE := 0.7
const GROUND := FLOOR + 0.07
const WALK := 0.8
const GIFT_AT := Vector3(0.79, 1.79, -0.74)
## 떨어져 서는 자리(가운데에서 잰 거리)와, 기술을 쓰며 파고드는 빠르기, 파고들어 붙는 거리, 기술이 닿는 거리.
const HOME := 0.36
const LUNGE := 2.6
const CLOSE := 0.44
const REACH := 0.72

enum { HIGH, MID, LOW }

const FRAME := 1.0 / 60.0
## 소수를 더해 가다 생기는 오차로 한 프레임씩 밀리지 않게 두는 여유.
const HALF := 0.5 * FRAME
## 약경직과 대경직: 막은 쪽보다 늦게 움직이는 시간(초). 약경직에는 상단(11프레임)만, 대경직에는 세 기술이 모두 들어간다.
const LIGHT := 12.0 * FRAME
const HEAVY := 23.0 * FRAME
## 기술의 hit: 맞는 순간(초), end: 다시 움직일 때까지(초), hurt: 아픈 정도, push: 밀어내는 빠르기, open: 막혔을 때의 경직,
## gain: 맞혔을 때 상대보다 먼저 움직이는 시간(초), lift: 그냥 맞혔을 때와 카운터로 맞혔을 때 띄우는 빠르기. 하단은 낮게 띄워 바로 넘어뜨린다.
const MOVES := {
	"high": {"level": HIGH, "key": NORTH, "hit": 11 * FRAME, "end": 40 * FRAME, "hurt": 20.0, "push": 0.35, "open": LIGHT, "gain": 0.0, "lift": [2.15, 2.15]},
	"mid": {"level": MID, "key": EAST, "hit": 14 * FRAME, "end": 46 * FRAME, "hurt": 22.0, "push": 1.4, "open": HEAVY, "gain": 5 * FRAME, "lift": [0.0, 0.0]},
	"low": {"level": LOW, "key": WEST, "hit": 16 * FRAME, "end": 57 * FRAME, "hurt": 15.0, "push": 0.8, "open": HEAVY, "gain": 0.0, "lift": [0.8, 1.3]},
}
## 상단, 중단, 하단의 이름과 색. 안내판과 기술을 쓸 때 튀는 불꽃이 같은 색이다.
const LEVELS: Array[String] = ["상단", "중단", "하단"]
const COLORS: Array[Color] = [Color("7db8ff"), Color("ffa94d"), Color("ff86ac")]
## 주먹과 발이 지나간 자리에 남는 궤적의 색.
const TRAILS: Array[Color] = [Color("4d94ff"), Color(1.0, 0.95, 0.85, 0.35), Color("ff4f7a")]
## 중단을 카운터로 맞으면 배를 움켜쥐고 무너진다. 때린 쪽이 이만큼(초) 먼저 움직여, 가장 느린 하단(16프레임)까지 이어서 들어간다.
const CRUMPLE := 20.0 * FRAME
## 막은 쪽이 굳는 시간(초).
const BLOCK := 24.0 * FRAME
## 상대가 기술을 쓰기 전에 몸을 움츠려 알려 주는 시간(초). 하단은 보고 앉을 수 있게 길다.
const TELL: Array[float] = [14 * FRAME, 18 * FRAME, 24 * FRAME]
## 상대의 8단계. 걸린 인형이 귀할수록 뒤의 것을 쓴다. rest: 다음에 할 일을 고를 때까지 쉬는 시간(초), tell: 움츠리는 시간(TELL)의 배수,
## read: 나를 알아볼 확률(알아보면 내 기술을 제대로 막거나 피하고, 그 절반의 확률로 내 자세가 막지 못하는 기술을 고른다), answer: 내가 굳었을 때 되받아칠 확률, combo: 띄우거나 무너뜨린 뒤 이어서 때리는 기술.
const BRAINS: Array[Dictionary] = [
	{"rest": 1.7, "tell": 1.8, "read": 0.05, "answer": 0.0, "combo": []},
	{"rest": 1.35, "tell": 1.5, "read": 0.2, "answer": 0.15, "combo": []},
	{"rest": 1.05, "tell": 1.25, "read": 0.35, "answer": 0.3, "combo": []},
	{"rest": 0.8, "tell": 1.05, "read": 0.48, "answer": 0.45, "combo": ["high"]},
	{"rest": 0.62, "tell": 0.9, "read": 0.6, "answer": 0.6, "combo": ["high"]},
	{"rest": 0.48, "tell": 0.75, "read": 0.7, "answer": 0.75, "combo": ["mid", "low"]},
	{"rest": 0.36, "tell": 0.62, "read": 0.8, "answer": 0.9, "combo": ["mid", "low"]},
	{"rest": 0.18, "tell": 0.45, "read": 0.95, "answer": 1.0, "combo": ["mid", "low"]},
]
## 미리 누른 것을 이만큼(초) 기억했다가 움직일 수 있게 되는 순간 내보낸다. 막고 바로 되받아치기 쉽다.
const BUFFER := 0.2
const PUNISH_HURT := 1.3
const COUNTER_HURT := 1.2
## 카운터로 띄우면 잠깐(초) 이만큼 느리게 흐른다.
const SLOW_TIME := 0.5
const SLOW := 0.35
## 이어서 맞을수록 덜 아프다.
const SCALE: Array[float] = [1.0, 0.85, 0.7, 0.55, 0.45, 0.35]
const JUGGLES := 3
## 떠 있는 상대를 상단, 중단, 하단으로 다시 띄우는 빠르기. 상단으로 띄우면 중단과 하단까지 이어진다. 하단은 REACH_UP보다 높이 뜬 상대에게는 닿지 않는다.
const KEEP_UP: Array[float] = [1.85, 2.25, 1.0]
const REACH_UP := 0.3
const FALL := 5.4
## 체력이 이보다 적게(비율) 남으면 불타올라 더 세진다. 상대는 처음부터, 나는 레이지를 산 뒤부터다.
const RAGE := 0.25
## 프레임마다 보내는 한 바이트. 선수마다 세 비트씩 앉았는지(1)와 시작한 기술(2, 4)을 적고, 그 뒤에 상대가 움츠렸다 시작했는지를 적는다.
## START이면 새 판이 시작되었다는 뜻이고, 나머지 비트에 이번 판의 규칙(세 비트)과 걸린 인형을 적는다.
const BITS := 3
const TOLD := 64
const START := 128
## 두 사람이 겨룰 때는 누구와 싸우는지 볼 수 있게 이만큼(초) 더 기다렸다가 시작한다.
const GREET := 1.2

## 나와 상대. act: 하고 있는 것(기술 이름, block, open, hurt, crumple, air, wall, down, wake), left: act가 끝날 때까지 남은 시간.
var fighters: Array[Dictionary] = []
var _freeze := 0.0
var _slow := 0.0
## 승부가 난 뒤 판을 끝낼 때까지 남은 시간. 아직이면 음수다.
var _over := -1.0
## 이번 판에 걸린 인형이 집게 인형 가운데 몇 번째인지(0~7). 상대의 단계이기도 하다.
var prize := randi() % BRAINS.size()
## 상대의 생각: 할 일, 다시 생각할 때까지 남은 시간, 이번 틈을 노릴지 이미 정했는지, 띄운 뒤 이어서 때릴 기술들.
var _plan := ""
var _think := 0.0
var _judged := false
var _chain := []
## 내가 시작한 기술에 상대가 앉기로 했는지와, 내가 바로 전에 쓴 기술, 그 기술을 되풀이했는지.
var _ducks := false
var _last := ""
var _same := false
## 카메라가 두 선수에게 다가간 정도(0~1).
var _zoom := 0.0
## 두 사람이 겨루는 판인지. 이때는 두 선수 모두 벽꽝과 레이지를 쓰고, 인형은 걸지 않는다.
var duel := false
## 이번 판에 나도 벽꽝과 레이지를 쓰는지.
var _wall := false
var _rage := false
## 이번 프레임에 두 선수가 한 일과, 받았지만 아직 보여 주지 않은 일.
var _deeds := 0
var _feed: Array[int] = []
## 도전한 사람이 누르고 있는 키와, 내가 도전했을 때 마지막으로 보낸 키.
var _rival_keys := 0
var _told := 0
var _effects: FightEffects
var _bars: Array[MeshInstance3D] = []
var _ghosts: Array[MeshInstance3D] = []
var _combos: Array[Label3D] = []
var _names: Array[Label3D] = []
## 카운터로 맞은 자리에 뜨는 글자와, 판을 시작할 때 가운데에 크게 뜨는 글자.
var _counter: Label3D
var _call: Label3D
## 상품으로 걸 수 있는 인형들과 상대의 단계를 적은 글자. 걸린 인형만 보인다.
var _gifts: Array[MeshInstance3D] = []
var _stage: Label3D


func _set_up() -> void:
	_effects = FightEffects.new()
	add_child(_effects)
	block(Vector3(1.96, 0.06, 0.9), Vector3(0, FLOOR + 0.035, -0.05), Color("7a6c9c"))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var body := Fighter.create("tiger" if i == 0 else "bear", -side, SIZE)
		add_child(body)
		fighters.append({"index": i, "body": body})
		block(Vector3(0.84, 0.09, 0.03), Vector3(side * 0.47, 2.145, -0.8), Color("fffaf6"))
		_ghosts.append(block(Vector3(0.8, 0.055, 0.03), Vector3(side * 0.47, 2.145, -0.79), Color("ffe28a")))
		_bars.append(block(Vector3(0.8, 0.055, 0.03), Vector3(side * 0.47, 2.145, -0.78), Color("8fe0b0") if i == 0 else Color("ff9fb5")))
		_combos.append(_words(0.12, Vector3(side * 0.8, 1.58, -0.3)))
		_names.append(_words(0.09, Vector3(side * 0.47, 2.235, -0.7)))
	_board.position.y = 2.3
	_counter = _words(0.13, Vector3.ZERO)
	_counter.text = "카운터"
	_call = _words(0.34, Vector3(0, 1.48, 0.3))
	# 불꽃에 가리지 않게 맨 위에 그린다.
	for label: Label3D in [_counter, _call]:
		label.render_priority = 8
		label.outline_render_priority = 7
	_put_guide()
	_put_gifts()
	_stand_ready()


## 뒷벽의 안내판: 키보드처럼 W 아래에 A, S, D를 놓고, 키마다 하는 일을 적는다.
func _put_guide() -> void:
	block(Vector3(1.16, 0.31, 0.03), Vector3(0, 1.93, -0.84), Color("fffaf6"))
	for item: Array in [["W", LEVELS[HIGH], COLORS[HIGH], 0, 2.0], ["A", LEVELS[LOW], COLORS[LOW], -1, 1.86], ["S", "앉기", Color("b9a9d6"), 0, 1.86], ["D", LEVELS[MID], COLORS[MID], 1, 1.86]]:
		var at := Vector3(0.38 * item[3] - 0.1, item[4], -0.82)
		block(Vector3(0.115, 0.1, 0.04), at, item[2])
		Toys.label(item[0], 0.095, Color.WHITE, Color("6b5a78"), self, at + Vector3(0, 0, 0.03))
		var words := Toys.label(item[1], 0.1, Color("6b5a78"), Color(0, 0, 0, 0), self, at + Vector3(0.085, 0, 0.01))
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


## 안내판 옆의 받침대에 이번 판에 걸린 인형을 올려 두고, 그 아래에 상대의 단계를 적는다.
func _put_gifts() -> void:
	block(Vector3(0.3, 0.03, 0.2), GIFT_AT - Vector3(0, 0.015, 0), Color("ffe28a"))
	for doll in Data.dolls_of("claw"):
		_gifts.append(figure(Data.DOLLS[doll].id, 0.25, GIFT_AT))
	_stage = Toys.label("", 0.085, Color.WHITE, Color("6b5a78"), self, GIFT_AT + Vector3(0, -0.075, 0.11))


func _words(size: float, at: Vector3) -> Label3D:
	var label := Toys.label("", size, Color.WHITE, Color("6b5a78"), self, at)
	label.no_depth_test = true
	label.set_meta("left", 0.0)
	return label


func _stand_ready() -> void:
	for i in 2:
		fighters[i].merge({"x": -0.45 if i == 0 else 0.45, "y": 0.0, "push": 0.0, "rise": 0.0, "hp": HEALTH, "ghost": HEALTH, "act": "", "age": 0.0, "left": 0.0, "done": false, "flash": 0.0,
			"crouch": false, "want": "", "want_left": 0.0, "lag": 0.0, "move": "high", "blow": HIGH, "moving": false, "hits": 0, "sum": 0.0, "juggled": 0, "walled": false, "prone": false}, true)


# ------------------------------------------------------------------ 둘이 겨루기
func set_played(value: bool) -> void:
	super(value)
	_told = 0


func _step(delta: float) -> void:
	if duel != Net.rivals.has(key):
		_change_foe()
	# 앞에 앉아 있으면 누르지 않아도 판이 시작된다.
	input_fire = played and not playing
	_deeds = 0
	var going := playing and played
	super(delta)
	if going:
		for one in fighters:
			_deeds |= int(one.crouch) << BITS * one.index
		Net.send_feed(key, [_deeds])


## 도전자가 오면 하던 판을 그만두고 바로 겨룬다. 상대가 떠나면 다시 혼자 하는 판을 기다린다.
func _change_foe() -> void:
	duel = not duel
	playing = false
	_wait = 0.0 if duel else REST
	_over = -1.0
	_slow = 0.0
	_rival_keys = 0
	_feed.clear()
	_stand_ready()
	if not duel:
		say("상대가 떠났어요", BAD)


## 기계를 쓰는 사람의 게임에서는 도전한 사람이 누른 키를, 나머지 게임에서는 두 선수가 한 일을 받는다.
func take_feed(news: int) -> void:
	if mirror:
		_feed.append(news)
	elif duel:
		_hear(news)


func _hear(keys: int) -> void:
	var fresh := keys & ~_rival_keys
	_rival_keys = keys
	for id: String in MOVES:
		if fresh & 1 << MOVES[id].key and _fighting():
			_ask(fighters[1], id)


## 도전한 사람은 누른 키를 보내기만 하고, 그 결과는 되돌아온 것을 보여 준다.
## shortcut: 상대의 게임까지 오가는 시간만큼 늦게 움직인다. 먼 곳의 사람과 느리다고 느끼면 먼저 움직여 보고 맞추는 방식으로 바꾼다.
func _tell_keys() -> void:
	_read_keys()
	var keys := 0
	for i in 4:
		keys |= int(_keys[i]) << i
	if keys != _told:
		_told = keys
		Net.send_feed(key, [keys])


func _draw(delta: float) -> void:
	if played:
		_tell_keys()
	if duel and not Net.rivals.has(key):
		_change_foe()
	# 한 프레임에 하나씩 보여 주되, 밀리면 빨리 감아 따라잡는다.
	for i in ceili(_feed.size() / 2.0):
		_replay(_feed.pop_front())
	super(delta)


func take_over(state: Dictionary) -> void:
	# 아직 보여 주지 않은 것까지 겪은 모습에서 이어 간다.
	while not _feed.is_empty():
		_replay(_feed.pop_front())
	super(state)


## 다른 게임에서 있었던 한 프레임을 똑같이 되풀이한다.
## shortcut: 판이 시작된 뒤에 방에 들어온 사람은 다음 판부터 볼 수 있다. 중간부터 보여 주려면 두 선수의 상태를 통째로 보낸다.
func _replay(deeds: int) -> void:
	if deeds & START:
		duel = deeds & 1 != 0
		_wall = deeds & 2 != 0
		_rage = deeds & 4 != 0
		prize = deeds >> BITS & 7
		playing = true
		clock = 0.0
		_begin()
		return
	if not playing:
		return
	for one in fighters:
		var deed: int = deeds >> BITS * one.index
		one.crouch = deed & 1 != 0
		if deed & 6:
			var height: int = (deed >> 1 & 3) - 1
			_start(one, MOVES.keys()[height], _tell_time(height) if one.index == 1 and deeds & TOLD else 0.0)
	clock += FRAME
	_play(FRAME)


## 선수의 이름. 혼자 하는 판에는 쓰지 않는다.
func _name(index: int) -> String:
	return Net.name_of((Net.occupants if index == 0 else Net.rivals).get(key, 0))


func _fighting() -> bool:
	return playing and clock > INTRO and _over < 0.0


func _begin() -> void:
	if not mirror:
		_wall = duel or level("fight_wall") > 0
		_rage = duel or level("fight_rage") > 0
		Net.send_feed(key, [START | int(duel) | int(_wall) << 1 | int(_rage) << 2 | prize << BITS])
	_stand_ready()
	_freeze = 0.0
	_slow = 0.0
	_zoom = 0.0
	_over = -1.0
	_think = 0.6
	_plan = ""
	_judged = false
	_chain.clear()
	_last = ""
	if duel:
		clock = -GREET
		for i in 2:
			_names[i].text = _name(i)
			_names[i].modulate = Net.color_of((Net.occupants if i == 0 else Net.rivals).get(key, 0))
		say("나는 %s! 상대는 %s 님" % [["호랑이", "곰돌이"][int(mirror)], _name(int(not mirror))])


func _shout(text: String, seconds: float) -> void:
	_call.text = text
	_call.scale = Vector3.ONE * 1.7
	_call.set_meta("left", seconds)
	sound.emit(text.to_lower())


func _play(delta: float) -> void:
	var me := fighters[0]
	var foe := fighters[1]
	var fighting := _fighting()
	if clock > 0.0 and clock - delta <= 0.0:
		_shout("READY", INTRO)
	elif clock > INTRO and clock - delta <= INTRO:
		_shout("FIGHT", 0.8)
	if fighting and not mirror:
		_listen(me)
	# 세게 맞는 순간에는 잠깐 멈추고, 승부가 나면 느리게 흐른다.
	if _freeze > 0.0:
		_freeze -= delta
		return
	if _slow > 0.0:
		_slow -= delta
		delta *= SLOW
	var ending := _over >= 0.0
	if ending:
		_over -= delta
		delta *= 0.35
	if mirror:
		pass # 두 선수가 한 일은 _replay가 이미 옮겼다.
	elif fighting:
		if duel:
			foe.crouch = _rival_keys & 1 << SOUTH != 0
		else:
			_drive(foe, me, delta)
		for one in fighters:
			_obey(one, delta)
	else:
		me.crouch = false
	# 둘이 겨룰 때는 같은 순간에 때려도 한쪽만 유리하지 않게 차례를 번갈아 바꾼다.
	var first := int(duel and roundi(clock / FRAME) % 2 != 0)
	for i: int in [first, 1 - first]:
		_advance(fighters[i], fighters[1 - i], delta)
	_keep_apart(me, foe)
	if fighting and (foe.hp <= 0.0 or me.hp <= 0.0 or clock >= TIME + INTRO):
		_over = 0.9
		_slow = 0.0
		say("K.O.!" if minf(foe.hp, me.hp) <= 0.0 else "시간 끝!")
		sound.emit("heavy")
	elif ending and _over < 0.0:
		_judge()


func _judge() -> void:
	var me := fighters[0]
	var foe := fighters[1]
	var win: bool = me.hp > foe.hp
	_over = -1.0
	if duel:
		sound.emit("cheer")
		say("비겼어요!" if me.hp == foe.hp else "%s 님 승리!" % _name(int(not win)))
	elif win:
		sound.emit("cheer")
		say("퍼펙트!" if me.hp >= HEALTH else "이겼어요!")
	if not duel or me.hp != foe.hp:
		var loser := foe if win else me
		loser.act = "down"
		loser.left = 99.0
		loser.y = 0.0
	if duel or mirror:
		playing = false
	else:
		finish(0 if not win else 3 if me.hp >= HEALTH else 2 if me.hp >= HEALTH * 0.6 else 1, GIFT_AT, Data.dolls_of("claw")[prize])
		# 다음 판에는 다른 인형을 건다.
		prize = (prize + randi_range(1, BRAINS.size() - 1)) % BRAINS.size()
	_wait = REMATCH


# ------------------------------------------------------------------ 누르는 것
func _listen(me: Dictionary) -> void:
	me.crouch = held(SOUTH)
	for id: String in MOVES:
		if tapped(MOVES[id].key):
			_ask(me, id)


func _ask(one: Dictionary, want: String) -> void:
	one.want = want
	one.want_left = BUFFER


## 마음대로 움직일 수 있는지.
static func _free(one: Dictionary) -> bool:
	return one.act.is_empty()


## 미리 누른 것을 할 수 있게 되면 한다. 막고 굳은 동안이나 상대가 무너지고 떠 있는 동안 누른 것은 잊지 않고, 풀리는 순간 내보낸다.
func _obey(one: Dictionary, delta: float) -> void:
	if one.act != "block" and fighters[1 - one.index].act not in ["crumple", "air"]:
		one.want_left -= delta
	if one.want_left <= 0.0:
		one.want = ""
	if not one.want.is_empty() and _free(one):
		_start(one, one.want)
		one.want = ""


func _start(one: Dictionary, act: String, lag := 0.0) -> void:
	one.act = act
	one.age = -lag
	one.lag = lag
	one.move = act
	one.done = false
	var height: int = MOVES[act].level
	_deeds |= height + 1 << BITS * one.index + 1 | (TOLD if lag > 0.0 else 0)
	if act != "mid":
		# 낮게 파고드는 기술은 바닥을 박차며 먼지를 일으킨다.
		_effects.spark(FightEffects.DUST, Vector3(one.x - _way(one) * 0.12, GROUND + 0.1, 0.1), 0.34, Color("cdbfe0"), 0.4)
	impact.emit(Vector3(one.x + _way(one) * 0.2, GROUND + SIZE * [0.5, 0.4, 0.1][height], 0.25), 0.05, COLORS[height])
	if one.index == 0:
		# 상대가 굳어 있을 때 늦은 기술을 쓰면 제대로 막는다. 알아본 상단은 앉아서 피하고, 잘못 보면 거꾸로 선다.
		_same = act == _last
		_ducks = (height != MID) == (_slack(fighters[1]) > 0.0 or randf() < _odds(BRAINS[prize].read))
		_last = act
	if one.index == 0 or duel:
		sound.emit("throw")


## 레이지로 불타오르는지.
func _raging(one: Dictionary) -> bool:
	return (one.index == 1 or _rage) and one.hp < HEALTH * RAGE


func _way(one: Dictionary) -> float:
	return 1.0 if one.index == 0 else -1.0


# ------------------------------------------------------------------ 상대
## 같은 기술을 되풀이하면 상대가 더 잘 알아본다.
func _odds(chance: float) -> float:
	return sqrt(chance) if _same else chance


func _tell_time(height: int) -> float:
	return TELL[height] * BRAINS[prize].tell


## 서서 막다가 세 기술 가운데 하나를 쓰거나 잠깐 앉는다. 기술 앞에는 몸을 움츠려 알려 준다. 내가 굳으면 되받아친다.
func _drive(foe: Dictionary, me: Dictionary, delta: float) -> void:
	_think -= delta
	var slack := _slack(me)
	if slack <= 0.0:
		_judged = false
	if not _free(foe):
		return
	foe.crouch = false
	if slack > 0.0 and not _judged:
		_judged = true
		var sure := MOVES.keys().filter(func(id: String) -> bool: return MOVES[id].hit < slack)
		if not sure.is_empty() and randf() < _odds(BRAINS[prize].answer):
			_start(foe, sure.pick_random())
			return
	if me.act in ["crumple", "air", "wall", "down", "wake"]:
		_think = maxf(_think, 0.3)
		if me.act in ["crumple", "air"] and not _chain.is_empty():
			_start(foe, _chain.pop_front())
		return
	if MOVES.has(me.act) and not me.done:
		foe.crouch = _ducks
		return
	if _think <= 0.0:
		_think = BRAINS[prize].rest * randf_range(0.65, 1.35)
		var dice := randf()
		_plan = "high" if dice < 0.24 else "mid" if dice < 0.46 else "low" if dice < 0.7 else "duck" if dice < 0.86 else "wait"
		if randf() < BRAINS[prize].read * 0.5:
			_plan = "mid" if me.crouch else "low"
		if MOVES.has(_plan):
			_start(foe, _plan, _tell_time(MOVES[_plan].level))
			sound.emit("tick")
			return
	foe.crouch = _plan == "duck"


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
	one.moving = _free(one) and not is_equal_approx(one.x, -_way(one) * HOME)
	if one.moving:
		one.x = move_toward(one.x, -_way(one) * HOME, WALK * delta)
	if MOVES.has(one.act):
		var skill: Dictionary = MOVES[one.act]
		if not one.done and one.age > 0.0:
			one.x = move_toward(one.x, other.x - _way(one) * CLOSE, LUNGE * delta)
		if not one.done and one.age > skill.hit - HALF:
			one.done = true
			if absf(one.x - other.x) <= REACH:
				_touch(one, other, skill)
		elif one.age > skill.end - HALF:
			_recover(one)
	elif one.act == "air":
		one.rise -= FALL * delta
		one.y += one.rise * delta
		if one.y <= 0.0 and one.rise < 0.0:
			one.y = 0.0
			one.act = "down"
			one.left = 0.55
			_land(one)
	elif not one.act.is_empty() and one.left < HALF:
		if one.act == "down" and one.hp > 0.0:
			one.act = "wake"
			one.left = 0.3
		elif one.act == "crumple":
			one.act = "down"
			one.left = 0.7
			one.prone = true
			_land(one)
		elif one.act == "wall":
			one.act = "air"
			one.rise = 0.0
			one.y = maxf(one.y, 0.02)
		elif one.act != "down":
			_recover(one)


## 바닥에 쓰러지며 먼지를 일으킨다.
func _land(one: Dictionary) -> void:
	_effects.spark(FightEffects.DUST, Vector3(one.x, GROUND + 0.12, 0.15), 0.6, Color("cdbfe0"), 0.5)
	_effects.shake = maxf(_effects.shake, 0.4)
	sound.emit("bonk")


## 다시 마음대로 움직인다. 맞고 있던 것이 끝나면 이어서 맞은 횟수도 지운다.
func _recover(one: Dictionary) -> void:
	one.act = ""
	one.age = 0.0
	one.hits = 0
	one.sum = 0.0
	one.juggled = 0
	one.walled = false
	one.prone = false


func _keep_apart(me: Dictionary, foe: Dictionary) -> void:
	for one in fighters:
		# 상대는 처음부터 나를 벽에 부딪히게 하고, 나는 벽꽝을 산 뒤부터 할 수 있다.
		if (one.index == 0 or _wall) and absf(one.x) > EDGE and absf(one.push) > 1.1 and one.act in ["hurt", "air"] and not one.walled and signf(one.push) == signf(one.x):
			one.walled = true
			one.act = "wall"
			one.left = 0.42
			_freeze = 0.07
			sound.emit("bang")
			_effects.shake = 1.0
			_effects.spark(FightEffects.GUARD, Vector3(signf(one.x) * 0.95, GROUND + one.y + SIZE * 0.5, 0.0), 0.9, Color("ffb36b"), 0.35)
			impact.emit(Vector3(signf(one.x) * 0.95, GROUND + one.y + SIZE * 0.5, 0.0), 0.8, Color("ffcf9a"))
		one.x = clampf(one.x, -EDGE, EDGE)
	var gap: float = foe.x - me.x
	if gap < CLOSE and absf(foe.y - me.y) < 0.35:
		var more := (CLOSE - gap) / 2.0
		me.x = clampf(me.x - more, -EDGE, EDGE - CLOSE)
		foe.x = clampf(me.x + CLOSE, -EDGE + CLOSE, EDGE)


## 뻗은 기술이 상대에게 닿았다.
func _touch(one: Dictionary, other: Dictionary, skill: Dictionary) -> void:
	if other.act in ["down", "wake"]:
		return
	var ducking: bool = other.crouch and (_free(other) or other.act == "block")
	if ducking and skill.level == HIGH:
		_open(one, HEAVY)
		return
	if other.y > REACH_UP and skill.level == LOW:
		return
	var mine := int(one.index)
	var guards: bool = (_free(other) or other.act == "block") and ducking == (skill.level == LOW)
	var way := _way(one)
	var high: float = other.body.middle().y if other.act in ["air", "wall"] else GROUND + SIZE * [0.72, 0.4, 0.1][skill.level]
	var at := Vector3(lerpf(one.x, other.x, 0.62), high, 0.2)
	if guards:
		other.act = "block"
		other.left = BLOCK
		other.push = way * 0.4
		_open(one, skill.open)
		sound.emit("guard")
		_effects.spark(FightEffects.GUARD, at, 0.42, Color("7fb4ff"), 0.22)
		_effects.shake = maxf(_effects.shake, 0.15)
		impact.emit(at, 0.12, Color("cfe6ff"))
		return
	var slack := _slack(other)
	var force: float = skill.hurt * SCALE[mini(other.hits, SCALE.size() - 1)]
	if _raging(one):
		force *= 1.15
	var counter: bool = MOVES.has(other.act) and slack <= 0.0
	if slack > 0.0:
		force *= PUNISH_HURT
		sound.emit("exact")
	elif counter:
		force *= COUNTER_HURT
	other.hp = maxf(0.0, other.hp - force)
	other.hits += 1
	other.sum += force
	other.flash = 1.0
	other.age = 0.0
	other.blow = skill.level
	other.push = way * skill.push
	var heavy: bool = skill.level != LOW
	var lift: float = skill.lift[int(counter)]
	if mine == 1 and other.juggled == 0 and (lift > 0.0 or counter):
		_chain.assign(BRAINS[prize].combo)
	if other.act in ["crumple", "air", "wall"] or lift > 0.0 or other.hp <= 0.0:
		# 띄우거나 무너뜨린 상대는 떨어지기 전에 이어서 때릴 수 있다. 몇 번 맞으면 멀리 날아간다.
		var last: bool = other.juggled >= JUGGLES or other.hp <= 0.0
		other.rise = 1.0 if last else lift if other.juggled == 0 and lift > 0.0 else KEEP_UP[skill.level]
		other.push = way * (2.4 if last else 0.35)
		other.juggled = 9 if last else other.juggled + 1
		other.act = "air"
	elif counter and skill.level == MID:
		other.act = "crumple"
		other.left = skill.end - skill.hit + CRUMPLE
		other.push = way * 0.6
	else:
		other.act = "hurt"
		other.left = skill.end - skill.hit + skill.gain
	if lift > 1.0:
		sound.emit("launch")
	_burst(other, at, skill, counter)
	_freeze = 0.13 if skill.level == HIGH or counter else 0.1 if heavy else 0.06
	sound.emit("heavy" if heavy else "punch")
	impact.emit(at, 0.35 + force * 0.02, COLORS[skill.level])
	if other.hits > 1:
		_combos[mine].text = "%d히트 %d" % [other.hits, roundi(other.sum)]
		_combos[mine].set_meta("left", 1.3)
		_combos[mine].scale = Vector3.ONE * 1.3


## 맞는 순간의 이펙트. 상단은 번개가 터져 맞은 몸에 흐르고, 중단은 금빛 고리가 소용돌이치며 불씨가 사방으로 튄다.
## 카운터는 붉게 터지고, 띄우거나 무너뜨리면 잠깐 느려진다.
func _burst(other: Dictionary, at: Vector3, skill: Dictionary, counter: bool) -> void:
	var size: float = [0.95, 0.85, 0.7][skill.level]
	if skill.level == HIGH:
		_effects.spark(FightEffects.ELECTRIC, at, size * 1.1, Color("4d94ff"), 0.36)
		_effects.zap(other.index, 0.45)
		_effects.flash(1.0, Color("9ec7ff"))
		sound.emit("zap")
	elif skill.level == MID:
		_effects.spark(FightEffects.SWIRL, at, 0.78 if counter else 0.64, Color("ff8a14") if counter else Color("ffb300"), 0.6)
		_effects.scatter(at, 70 if counter else 48)
		_effects.flash(0.9 if counter else 0.6, Color("c4452e"))
	if skill.level != MID or counter:
		_effects.spark(FightEffects.HIT, at, size, Color("ff3d5c") if counter else COLORS[skill.level].lerp(Color("ff9a2e"), 0.0 if skill.level == HIGH else 0.6), 0.3)
	if skill.level == LOW:
		_effects.spark(FightEffects.DUST, Vector3(at.x, GROUND + 0.1, 0.15), 0.6, Color("cdbfe0"), 0.45)
	if counter:
		_counter.position = at + Vector3(0, 0, 0.1)
		_counter.set_meta("left", 0.6)
		_counter.scale = Vector3.ONE * 0.2
	_effects.shake = maxf(_effects.shake, [0.8, 0.7, 0.45][skill.level])
	if counter and other.act in ["crumple", "air"]:
		_slow = SLOW_TIME


## 막히거나 헛쳐서 굳는다. late는 막은 쪽이 풀린 뒤에도 더 굳어 있는 시간이다.
func _open(one: Dictionary, late: float) -> void:
	one.act = "open"
	one.age = 0.0
	one.left = BLOCK + late


# ------------------------------------------------------------------ 보여 주기
func _show(delta: float) -> void:
	var bodies: Array[Vector3] = []
	var fists: Array[Vector3] = []
	for i in 2:
		_pose(i, delta)
		bodies.append(fighters[i].body.middle())
		fists.append(_charged(fighters[i]))
		var part := maxf(0.001, fighters[i].hp / HEALTH)
		var trail := maxf(0.001, fighters[i].ghost / HEALTH)
		for pair: Array in [[_bars[i], part], [_ghosts[i], trail]]:
			pair[0].scale.x = pair[1]
			pair[0].position.x = (-0.47 if i == 0 else 0.47) + (1.0 if i == 0 else -1.0) * 0.4 * (1.0 - pair[1])
	for label: Label3D in _combos + [_counter, _call]:
		var left: float = label.get_meta("left") - delta
		label.set_meta("left", left)
		label.visible = left > 0.0
		label.scale = label.scale.lerp(Vector3.ONE, minf(1.0, delta * 12.0))
	_effects.step(delta, bodies, fists)
	# 승부가 나거나 카운터로 띄우면 카메라가 다가간다.
	_zoom = lerpf(_zoom, 1.0 if _over >= 0.0 or _slow > 0.0 else 0.0, 1.0 - exp(-delta * 7.0))
	_board.text = str(ceili(clampf(TIME + INTRO - clock, 0.0, TIME)))
	_stage.text = "상품 없음" if duel else "%d단계" % (prize + 1)
	for i in _gifts.size():
		_gifts[i].visible = i == prize and not duel
	for label in _names:
		label.visible = duel


func _pose(index: int, delta: float) -> void:
	var one := fighters[index]
	var body: Fighter = one.body
	if not playing:
		one.age += delta
	var act: String = one.act
	var struck := _freeze > 0.0 and act in ["hurt", "crumple", "air", "wall"]
	body.act_out(one, delta, time, GROUND, not playing and act != "down" and one.hp > 0.0 and clock > 1.0, 0.012 if struck else 0.0)
	var rage: bool = _raging(one) and one.hp > 0.0 and playing
	_effects.rage(index, body.middle(), rage)
	body.glow(snappedf(maxf(one.flash * 0.6, (0.12 + 0.08 * sin(time * 9.0)) * float(rage)), 0.02))
	# 뻗는 동안만 주먹과 발의 궤적을 남긴다.
	var swings: bool = MOVES.has(act) and one.age > MOVES[act].hit * 0.3 and one.age < MOVES[act].hit + 9 * FRAME
	var tip := body.spot("foot_a" if act == "low" else "fist_a")
	_effects.trace(index, tip, TRAILS[MOVES[act].level] if swings else Color.TRANSPARENT)
	if swings and act == "mid" and _freeze <= 0.0:
		_effects.powder(tip)


## 상단을 쓰는 동안에는 주먹에 번개를 두른다. 상대가 번개를 두르고 움츠리면 상단이 온다는 뜻이다.
func _charged(one: Dictionary) -> Vector3:
	return one.body.spot("fist_a") if one.act == "high" and one.age < MOVES.high.hit + 7 * FRAME else Vector3.INF


func view() -> Transform3D:
	var middle: float = (fighters[0].x + fighters[1].x) / 2.0
	var at := Vector3(middle * 0.25, 1.62, 2.15).lerp(Vector3(middle, 1.48, 1.6), _zoom)
	var goal := Vector3(middle * 0.25, 1.5, 0).lerp(Vector3(middle, 1.36, 0), _zoom)
	var jolt := Vector3(sin(time * 83.0), sin(time * 97.0 + 1.0), 0) * 0.022 * _effects.shake
	return Transform3D(Basis.IDENTITY, at + jolt).looking_at(goal + jolt * 0.4)
