class_name Together
extends Node
## 함께하는 사람들을 가게에 보여 주고, 누가 기계를 움직이는지에 맞춰 기계의 모습을 주고받는다. 게임 진행(main)의 자식으로 쓴다.

const POSE_SECONDS := 0.05
## 가만히 있거나 멈춰 있어도 이 간격(초)마다 한 번은 보내, 중간에 사라진 소식을 메운다.
const POSE_REPEAT := 1.0
const FULL_SECONDS := 3.0
## 이 등급부터는 친구가 처음 뽑았을 때 알려 준다.
const RARE := 3

## 게임 진행을 맡은 main.
var game: Node3D
var friends := {}

var _pose_wait := 0.0
var _pose_age := 0.0
var _pose: Array = []
var _look := {}
var _machine_wait := 0.0
var _full_wait := {}
var _last := {}
var _turtle_pose: Array = []
var _turtle_age := 0.0


func _init(owner_game: Node3D) -> void:
	game = owner_game
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	Net.stage = self
	Net.room_changed.connect(_match_people)
	Net.score_changed.connect(func(_crowned: bool) -> void: _crown_champion())


func _exit_tree() -> void:
	if Net.stage == self:
		Net.stage = null


func _match_people() -> void:
	for id: int in friends.keys():
		if not Net.people.has(id) or not Net.is_online():
			(friends[id] as Friend).queue_free()
			friends.erase(id)
		else:
			(friends[id] as Friend).rename(Net.people[id])
	_crown_champion()
	# 새로 온 사람에게도 내 모습이 보이게 다시 보낸다.
	_look = {}
	_pose = []


func _crown_champion() -> void:
	var champion := Net.champion()
	for id: int in friends:
		(friends[id] as Friend).crown(id == champion)


func _friend(id: int) -> Friend:
	if not friends.has(id) and Net.people.has(id) and id != Net.my_id():
		friends[id] = Friend.create(Net.people[id])
		add_child(friends[id])
		_crown_champion()
	return friends.get(id)


func _physics_process(delta: float) -> void:
	_let_go()
	if Net.people.size() < 2:
		return
	_pose_wait -= delta
	_pose_age += delta
	if _pose_wait <= 0.0:
		_pose_wait = POSE_SECONDS
		_send_me()
	_machine_wait -= delta
	if _machine_wait <= 0.0:
		_machine_wait += 1.0 / Machine.NET_RATE
		_send_machines()
		_send_turtle()


func _process(_delta: float) -> void:
	for id: int in friends:
		var friend: Friend = friends[id]
		friend.show_from(game.camera.global_position, not in_the_way(friend.position))


## 기계를 확대해서 보는 동안 앞을 가리거나, 나와 겹쳐 선 친구는 잠깐 숨긴다.
func in_the_way(at: Vector3) -> bool:
	if game.current:
		var place: Vector3 = game.current.to_local(at)
		return absf(place.x) < 1.3 and place.z > 0.0 and place.z < 3.8
	return at.distance_to(game.player.global_position) < 0.45


## 부딪힐 수 있는 사람들의 [번호, 위치]. 기계를 조작하는 사람은 그 자리에 가려져 있으므로 뺀다.
func crowd() -> Array[Array]:
	var list: Array[Array] = []
	for id: int in friends:
		var friend: Friend = friends[id]
		if friend.visible and not friend.avatar.working:
			list.append([id, friend.global_position])
	return list


func _send_me() -> void:
	var pose: Array = game.pose()
	if pose != _pose or _pose_age > POSE_REPEAT:
		_pose = pose
		_pose_age = 0.0
		Net.send_pose(pose[0], pose[1], pose[2])
	var look: Dictionary = game.look()
	if look != _look:
		_look = look
		Net.send_look(look)


# ------------------------------------------------------------------ 기계
func has_machine(key: String) -> bool:
	return game.machines.has(key)


## 점원이 지금 이 기계에서 일하는지.
func has_clerk(key: String) -> bool:
	return has_machine(key) and game.machines[key].on_shift


## 이 기계를 지금 내 게임에서 움직이는 중인지.
func is_mine(key: String) -> bool:
	return has_machine(key) and not game.machines[key].mirror


## 자리를 뜬 기계는 움직임이 모두 끝난 뒤에 내놓는다.
func _let_go() -> void:
	for key: String in Net.rivals.keys():
		if Net.rivals[key] == Net.my_id() and (game.current == null or game.current.key != key):
			Net.release(key, {})
	for key: String in Net.occupants.keys():
		if Net.occupants[key] != Net.my_id():
			continue
		var machine: Machine = game.machines.get(key)
		if machine == null:
			Net.release(key, {})
		elif not machine.mirror and machine != game.current and machine.settled():
			_release(key)


func _release(key: String) -> void:
	var machine: Machine = game.machines[key]
	Net.release(key, machine.hand_over() if Net.is_guest() else {})


## 방에서 나갈 때 쓰던 기계를 바로 돌려준다.
func release_all() -> void:
	for key: String in Net.occupants.keys():
		if Net.occupants[key] == Net.my_id() and is_mine(key):
			(game.machines[key] as Machine).hand_in()
			_release(key)


## 기계를 손님에게 넘기고 지금 상태를 돌려준다.
func hand_over(key: String) -> Dictionary:
	(game.machines[key] as Machine).make_way()
	return (game.machines[key] as Machine).hand_over()


func take_over(key: String, state: Dictionary) -> void:
	if has_machine(key):
		(game.machines[key] as Machine).take_over(state)
		_full_wait.erase(key)


func _send_machines() -> void:
	for key: String in game.machines:
		var machine: Machine = game.machines[key]
		if machine.mirror:
			continue
		var wait: float = _full_wait.get(key, 0.0) - 1.0 / Machine.NET_RATE
		var full := wait <= 0.0
		_full_wait[key] = FULL_SECONDS if full else wait
		var data := machine.net_view(full)
		if full or data != _last.get(key):
			_last[key] = data
			Net.send_machine(key, data)


## 거북이 직원은 방 주인의 게임에서 움직인다. 쉬는 동안에는 가끔만 알린다.
func _send_turtle() -> void:
	_turtle_age += 1.0 / Machine.NET_RATE
	if game.turtle == null or Net.is_guest():
		return
	var pose: Array = game.turtle.pose()
	if pose != _turtle_pose or _turtle_age > POSE_REPEAT:
		_turtle_pose = pose
		_turtle_age = 0.0
		Net.send_turtle(pose[0], pose[1])


func send_everything() -> void:
	_full_wait.clear()
	_turtle_pose = []


func show_machine(key: String, data: PackedByteArray) -> void:
	if has_machine(key) and game.machines[key].mirror:
		(game.machines[key] as Machine).show_net_view(data)


func show_feed(key: String, data: PackedByteArray) -> void:
	if has_machine(key) and game.machines[key] is FightTrial:
		(game.machines[key] as FightTrial).take_feed(data[0])


# ------------------------------------------------------------------ 받은 소식 보여 주기
func show_pose(id: int, place: Vector3, yaw: float, working: bool) -> void:
	var friend := _friend(id)
	if friend:
		friend.move_to(place, yaw, working)


func show_look(id: int, look: Dictionary) -> void:
	var friend := _friend(id)
	if friend:
		friend.dress(look)


## by가 0이면 점원이 뽑은 것이다. fresh는 이 가게에서 처음 뽑은 인형인지 나타낸다.
func show_win(key: String, doll: int, by: int, fresh: bool) -> void:
	if by == Net.my_id() or not has_machine(key):
		return
	game.celebrate(game.machines[key])
	Sfx.play("win", -14.0)
	var info := Data.DOLLS[doll]
	if fresh and by > 0 and (int(info.grade) >= RARE or Data.is_shiny(doll)):
		game.hud.toast("%s 님이 %s %s 뽑았어요!" % [Net.name_of(by), Data.GRADES[info.grade], Data.with_eul(info.name)], Data.GRADE_COLORS[info.grade], "doll_" + info.id)


func show_sale(doll: int, from: Vector3, price: float, reward: float, hurry: float, by: int, wanted: bool) -> void:
	game.show_sale(doll, from, price, reward, hurry, by == Net.my_id(), wanted)


func show_cheer(key: String) -> void:
	if not has_clerk(key):
		return
	var machine: Machine = game.machines[key]
	machine.cheer()
	if machine.global_position.distance_to(game.player.global_position) < 8.0:
		Sfx.play("talk", 0.0, randf_range(1.25, 1.5))
		Sfx.play("squeeze", -4.0)


## from이 to를 톡 건드렸다. 건드린 쪽도 함께 튀어 서로 인사하는 것처럼 보인다.
func show_wave(from: int, to: int) -> void:
	for id: int in [from, to]:
		if friends.has(id):
			(friends[id] as Friend).bounce()
	if to == Net.my_id():
		Sfx.play("squeeze")
		game.hud.toast("%s 님이 톡!" % Net.name_of(from), Net.color_of(from))
	elif from == Net.my_id():
		Sfx.play("squeeze", -4.0)


## from이 달려와 to와 부딪쳤다. 부딪친 두 사람은 저마다의 게임에서 날아가고, 나머지 화면에서는 빙글 도는 모습을 보여 준다.
func show_bump(from: int, to: int, push: Vector3) -> void:
	if to == Net.my_id():
		game.player.launch(push)
	for id: int in [from, to]:
		if friends.has(id):
			(friends[id] as Friend).tumble()
	var someone: Node3D = friends.get(to, friends.get(from))
	if someone:
		var at := someone.global_position + Vector3(0, 0.9, 0)
		Effects.burst(game.world, at, Color("ffe28a"), 26, "sparkle", 4.0, 0.3)
		Sfx.play("bonk", -clampf(at.distance_to(game.player.global_position) - 3.0, 0.0, 16.0), 0.7)
		Sfx.play("bounce", -clampf(at.distance_to(game.player.global_position) - 3.0, 0.0, 16.0), 1.2)


## 바라보고 있는 사람의 번호. 없으면 0.
func aimed_friend(from: Vector3, way: Vector3, reach := Shop.POKE_REACH) -> int:
	for id: int in friends:
		if (friends[id] as Friend).is_aimed(from, way, reach):
			return id
	return 0


func show_given(key: String, doll: int) -> void:
	if has_machine(key):
		game.show_pickup(game.machines[key], doll)


func show_turtle(place: Vector2, yaw: float) -> void:
	if game.turtle:
		game.turtle.follow(place, yaw)


# ------------------------------------------------------------------ 크레딧 던지기
## 친구가 던진 크레딧. 누가 맞았는지는 던진 사람이 알려 준다(show_hit).
func show_throw(by: int, from: Vector3, speed: Vector3) -> void:
	if by == Net.my_id():
		return
	var thrown := ThrownCredit.create(from, speed)
	thrown.water = game.shop.water
	thrown.sunk = func(at: Vector3) -> void: game.lake.drop(1, at)
	game.world.add_child(thrown)
	if from.distance_to(game.player.global_position) < 12.0:
		Sfx.play("throw", -6.0, 1.5)


## what은 맞은 것의 이름이다: 손님, 판매대 점원, 거북이, 기계의 점원(기계 이름), 함께하는 사람(번호).
func show_hit(what: String, line: int, by: int) -> void:
	if what.is_valid_int():
		_strike_person(int(what), by)
		return
	if what == "water":
		game.feed_lake(line, by)
		return
	var target: Node3D = game.hit_targets().get(what)
	if target:
		target.hit(line)
		if target.global_position.distance_to(game.player.global_position) < 12.0:
			Sfx.play("bonk", -4.0, 1.5)


## 물에 빠진 크레딧의 수. 방 주인의 게임에서만 센다.
func count_drop() -> int:
	return game.count_drop()


func place_of(id: int) -> Vector3:
	return (friends[id] as Friend).position if friends.has(id) else game.player.global_position


## 사람이 맞으면 모두에게 소리가 들린다. 맞은 사람에게는 누가 던졌는지 알려 준다.
func _strike_person(id: int, by: int) -> void:
	if friends.has(id):
		(friends[id] as Friend).hit()
		var gap: float = (friends[id] as Friend).position.distance_to(game.player.global_position)
		Sfx.play("coin_hit", -clampf(gap - 3.0, 0.0, 16.0))
	elif id == Net.my_id():
		Sfx.play("coin_hit")
		game.flinch()
		game.hud.toast("%s 님이 던진 크레딧에 맞았어요!" % Net.name_of(by), Net.color_of(by), "ui_credit")
