extends "res://dev/tests.gd"
## 함께하기 검사. 방 주인과 친구의 게임을 따로 켜서 이 컴퓨터 안에서 연결한다. 실제 저장 파일은 건드리지 않는다.
##   sh dev/tests.sh room       들어오기, 스타와 크레딧, 판매, 나가기(친구 4명)
##   sh dev/tests.sh relay      기계와 사람의 움직임(친구 2명), 방 주인의 게임이 갑자기 꺼질 때(친구 2명)
##   sh dev/tests.sh move       가게 이전과 나머지 기계(친구 2명)
##   sh dev/tests.sh duel       기계 시험장에 함께 가서 격투 기계로 겨루기(친구 2명)
## 방 주인이 검사를 이끌고, 친구에게는 Net과 따로 연결한 통로(Wire)로 할 일을 시킨다.

## 묶음: [방의 포트, 친구 수]
const PARTS := {"room": [24850, 4], "relay": [24870, 4], "move": [24890, 2], "duel": [24910, 2]}

var me := 0
var part := ""
## 방의 포트와 주소. 검사용 통로는 포트에 10을 더해 쓴다.
var room_port := 0
var room_address := ""
var friends := 0
var wire: Node
var _peers := {}
var _answers := {}
var _ticket := 0


class Wire extends Node:
	var owner_test: Node

	@rpc("any_peer", "reliable")
	func hello(number: int) -> void:
		owner_test._peers[number] = multiplayer.get_remote_sender_id()

	@rpc("authority", "reliable")
	func work(ticket: int, method: String, args: Array) -> void:
		var result: Variant = await owner_test.callv(method, args)
		done.rpc_id(1, ticket, result)

	@rpc("any_peer", "reliable")
	func done(ticket: int, result: Variant) -> void:
		owner_test._answers[ticket] = result


func _ready() -> void:
	part = OS.get_cmdline_user_args()[0]
	me = int(OS.get_cmdline_user_args()[1])
	room_port = PARTS[part][0]
	friends = PARTS[part][1]
	room_address = "127.0.0.1:%d" % room_port
	_group = part if me == 0 else "%s_friend%d" % [part, me]
	Engine.max_fps = 60
	Game.events_enabled = false
	seed(100 + me)
	Game.save_path = SAVE % _group
	Game.erase_save()
	Net.profile_path = "user://test_profile_%s.json" % _group
	DirAccess.remove_absolute(Net.profile_path)
	Net.load_profile()
	Net.set_my_name(["주인", "하나", "둘", "셋", "넷"][me])
	Net.first_port = room_port
	Net.bind_ip = "127.0.0.1"
	wire = Wire.new()
	wire.name = "Wire"
	wire.owner_test = self
	add_child(wire)
	var api := SceneMultiplayer.new()
	api.server_relay = false
	get_tree().set_multiplayer(api, wire.get_path())
	var peer := ENetMultiplayerPeer.new()
	if me == 0:
		peer.set_bind_ip("127.0.0.1")
		check(peer.create_server(room_port + 10, friends) == OK, "검사용 통로 열기")
		api.multiplayer_peer = peer
		await _lead()
		for number: int in _peers:
			tell(number, "stop")
		await wait(0.3)
		if main:
			main.queue_free()
			await get_tree().process_frame
		clean_up()
		print("%s %s: %d개 중 %d개 실패" % ["FAIL" if _failed else "PASS", _group, _checked, _failed])
		get_tree().quit(1 if _failed else 0)
		return
	api.connected_to_server.connect(func() -> void: wire.hello.rpc_id(1, me))
	api.server_disconnected.connect(stop)
	# 방 주인의 게임이 늦게 켜질 수 있으므로 될 때까지 다시 걸어 본다.
	for i in 20:
		peer = ENetMultiplayerPeer.new()
		peer.create_client("127.0.0.1", room_port + 10)
		api.multiplayer_peer = peer
		await get_tree().create_timer(1.0).timeout
		if peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			return
		peer.close()
	stop()


func clean_up() -> void:
	Net.close()
	Game.started = false
	Game.saving_enabled = false
	Game.erase_save()
	DirAccess.remove_absolute(Net.profile_path)


# ------------------------------------------------------------------ 친구에게 시키는 일
func stop() -> void:
	clean_up()
	get_tree().quit()


func crash() -> void:
	DirAccess.remove_absolute(Net.profile_path)
	OS.kill(OS.get_process_id())


## 식 하나를 계산해 돌려준다.
func value(text: String) -> Variant:
	var expression := Expression.new()
	if expression.parse(text, ["Game", "Net", "main"]) != OK:
		return "식을 읽을 수 없음: " + text
	return expression.execute([Game, Net, main], self)


func set_game(field: String, to: Variant) -> void:
	Game.set(field, to)


func own_shop(money: float) -> void:
	await open_game()
	main.start_game()
	Game.money = money
	Game.coins = 33
	Game.save_game()


func only_open() -> void:
	await open_game()


func enter(address: String) -> String:
	var why := [""]
	var note := func(reason: String) -> void: why[0] = reason
	Net.refused.connect(note)
	Net.join(address)
	await until(func() -> bool: return Net.is_guest() or not Net.joining, 8.0)
	Net.refused.disconnect(note)
	await wait(0.4)
	return why[0]


func go(station: String) -> void:
	await stand_at(station)


## 기계 앞에 가서 클릭하고, 조작을 시작했는지 돌려준다.
func use_machine(key: String) -> bool:
	await stand_at(key)
	await click()
	await wait(0.25)
	return main.current != null and main.current.key == key


## 골대가 올 자리에 알맞은 힘으로 공을 던진다.
func shoot_hoop() -> void:
	var hoop: HoopMachine = main.current
	main._mouse_aim = false
	main.set_physics_process(false)
	hoop.input_fire = true
	hoop.input_hold = true
	await until(func() -> bool:
		hoop.aim = hoop.hoop_x(HoopMachine.flight_time())
		return hoop.charge >= HoopMachine.sweet(), 3.0)
	hoop.input_hold = false
	await wait(0.1)
	main.set_physics_process(true)


func push_lever(way: Vector2, seconds: float) -> void:
	steer(way)
	await wait(seconds)
	steer(Vector2.ZERO)


func quit_machine() -> void:
	await press("back")
	await wait(0.1)


## 기계에서 인형이 나온 것으로 친다.
func pop_out(key: String, doll: int) -> void:
	main.machines[key].release(doll)
	await wait(0.2)


## 기계 속 인형: 번호 → [종류, x, y, z]
func toys_in(key: String) -> Dictionary:
	var result := {}
	var machine: Machine = main.machines[key]
	if machine is ClawMachine:
		for body: RigidBody3D in machine.bodies:
			result[body.get_meta("slot")] = [body.get_meta("doll"), body.position.x, body.position.y, body.position.z]
	elif machine is ShelfMachine:
		for toy: ShelfMachine.Toy in machine.toys:
			result[toy.slot] = [toy.doll, toy.x, float(toy.tier), toy.z]
	return result


func pins_in(key: String) -> Array:
	return main.machines[key].pins.map(func(pin: ClipMachine.Pin) -> int: return pin.doll)


func leave_room() -> void:
	Net.close()
	await wait(0.3)


func quit_game(music: float) -> void:
	Game.settings.music = music
	Game.quit()


func saved_money() -> float:
	return JSON.parse_string(FileAccess.get_file_as_string(Game.save_path)).money


func fake_version(text: String) -> void:
	ProjectSettings.set_setting("application/config/version", text)


func host_room(port: int) -> String:
	main.start_game()
	Net.first_port = port
	return Net.open_room()


func borrow_id(id: String) -> void:
	Net.profile.id = id


func search() -> Array:
	main.hud.open_together()
	await wait(1.5)
	var found := Net.lobby.rooms.values().map(func(room: Dictionary) -> Array: return [room.name, room.people, room.address])
	main.hud.close_windows()
	return found


# ------------------------------------------------------------------ 방 주인의 검사
func tell(number: int, method: String, args := []) -> int:
	_ticket += 1
	wire.work.rpc_id(_peers[number], _ticket, method, args)
	return _ticket


func answer(ticket: int, seconds := 12.0) -> Variant:
	if not await until(func() -> bool: return _answers.has(ticket), seconds):
		check(false, "친구의 대답이 오지 않음(%d번째 부탁)" % ticket)
		return null
	return _answers[ticket]


func ask(number: int, method: String, args := []) -> Variant:
	return await answer(tell(number, method, args))


func see(number: int, text: String) -> Variant:
	return await ask(number, "value", [text])


## 두 게임의 기계 속 인형이 같은 종류로 같은 자리에 있는지 확인한다.
func same_toys(number: int, key: String, what: String) -> void:
	var there: Dictionary = await ask(number, "toys_in", [key])
	var here := toys_in(key)
	var far := 0.0
	var wrong := 0
	for slot: int in here:
		if not there.has(slot) or there[slot][0] != here[slot][0]:
			wrong += 1
			continue
		far = maxf(far, Vector3(here[slot][1], here[slot][2], here[slot][3]).distance_to(Vector3(there[slot][1], there[slot][2], there[slot][3])))
	check(here.size() == there.size() and wrong == 0 and not here.is_empty(), "%s: 인형 종류가 같다(%d개와 %d개, 다른 것 %d개)" % [what, here.size(), there.size(), wrong])
	check(far < 0.05, "%s: 인형 위치가 같다(가장 큰 차이 %.3fm)" % [what, far])


func _lead() -> void:
	await until(func() -> bool: return _peers.size() == friends, 15.0)
	same(_peers.size(), friends, "친구의 게임이 켜졌다")
	if _peers.size() < friends:
		return
	await open_game()
	if part == "duel":
		await _check_duel()
		return
	# 제목 화면의 함께하기 창에서 이름을 적고 방을 연다.
	main.hud.open_together()
	await wait(0.1)
	var field: LineEdit = main.hud.together._content.find_children("*", "LineEdit", true, false)[0]
	field.text_changed.emit("  방장  ")
	check(is_instance_valid(field) and not field.is_queued_for_deletion(), "이름을 적는 동안 칸이 그대로 있다")
	same(Net.profile.name, "방장", "이름의 앞뒤 빈칸은 뺀다")
	Net.set_my_name("주인")
	main.hud.together._open_room()
	same(main.mode, main.Mode.WALK, "방을 열면 게임이 시작된다")
	same(Net.role, Net.Role.HOST, "방 열기")
	same(main.hud.together.visible, true, "주소를 알려 줄 수 있게 창은 그대로 둔다")
	main.hud.close_windows()
	Game.money = 1000.0
	Game.coins = 5
	same(Game.players, 1, "처음에는 혼자")
	if part == "room":
		await _check_joining()
		await _check_sharing()
		await _check_selling()
		await _check_fun()
		await _check_turtle()
		await _check_looks_together()
		await _check_leaving()
		return
	for number in friends:
		await ask(number + 1, "only_open")
	if part == "move":
		await _bring(1)
		await _bring(2)
		await _check_moving()
		return
	# 셋이 연 방에 넷이 들어간 뒤 셋의 게임이 꺼진다. 알아채는 데 시간이 걸리므로 마지막에 확인한다.
	same(await ask(3, "host_room", [room_port + 4]), "", "친구가 방을 연다")
	same(await ask(4, "enter", ["127.0.0.1:%d" % (room_port + 4)]), "", "친구의 방에 참가")
	same(await see(4, "Game.visiting"), true, "친구의 가게")
	tell(3, "crash")
	_peers.erase(3)
	await _bring(1)
	await _bring(2)
	await _check_machines()
	await _check_smooth()
	check(await _is_home(4, 12.0), "방 주인의 게임이 꺼진 것을 알아챈다")
	same(await see(4, "main.hud.title_open()"), true, "방 주인의 게임이 꺼지면 제목 화면으로 돌아온다")
	same(await see(4, "Net.is_online() or Game.visiting"), false, "방에서도 나온다")


func _bring(number: int) -> void:
	same(await ask(number, "enter", [room_address]), "", "참가")


func _is_home(number: int, seconds: float) -> bool:
	for i in ceili(seconds):
		if not await see(number, "Game.visiting"):
			return true
		await wait(1.0)
	return false


func _check_joining() -> void:
	var opened := [tell(1, "own_shop", [77.0]), tell(2, "only_open"), tell(3, "only_open"), tell(4, "only_open")]
	for ticket: int in opened:
		await answer(ticket)
	var searching := tell(1, "search")
	await ask(4, "fake_version", ["0.0.1"])
	var why: String = await ask(4, "enter", [room_address])
	check(why.contains(Net.version()), "버전이 다르면 까닭을 알려 준다: " + why)
	same(await see(4, "Net.is_online()"), false, "버전이 다르면 들어오지 못한다")
	await ask(4, "fake_version", [Net.version()])
	same(await answer(searching), [["주인", 1, room_address]], "가까운 방 찾기")
	same(await ask(1, "enter", [room_address]), "", "참가")
	same(await see(1, "Net.is_guest()"), true, "손님이 되었다")
	same(Game.players, 2, "인원이 늘었다")
	same(await see(1, "Game.players"), 2, "손님도 인원을 안다")
	same(await see(1, "Game.money"), 1000.0, "방 주인의 스타를 함께 쓴다")
	same(await see(1, "Game.coins"), 0, "크레딧은 따로 시작한다")
	same(Game.coins, 5, "방 주인의 크레딧은 그대로다")
	same(await ask(1, "saved_money"), 77.0, "손님의 저장은 바뀌지 않는다")
	same(await see(1, "main.together.friends.size()"), 1, "친구가 보인다")
	same(main.together.friends.size(), 1, "방 주인에게도 친구가 보인다")
	# 한 컴퓨터에서 게임을 두 개 켜면 id가 같다. 그래도 지갑은 따로 갖는다.
	await ask(2, "borrow_id", [await see(1, "Net.profile.id")])
	var rest := [tell(2, "enter", [room_address]), tell(3, "enter", [room_address])]
	for ticket: int in rest:
		same(await answer(ticket), "", "함께 참가")
	same(Net.people.size(), 4, "네 명이 모였다")
	same(Game.guests.size(), 3, "손님마다 지갑이 따로 있다")
	why = await ask(4, "enter", [room_address])
	check(why.contains("가득"), "다섯 번째는 들어오지 못한다: " + why)
	same(Net.people.values().map(func(person: Dictionary) -> int: return person.color).size(), 4, "사람마다 색이 있다")
	same(await see(2, "main.together.friends.size()"), 3, "손님끼리도 보인다")
	same(await see(4, "main.hud.title_open()"), true, "들어오지 못하면 제목 화면에 남는다")


func _check_sharing() -> void:
	Game.add_money(500.0)
	await wait(0.2)
	same(await see(3, "Game.money"), Game.money, "번 스타가 모두에게 보인다")
	var before := Game.money
	await see(1, "Game.buy('claw_aim')")
	await wait(0.2)
	same(Game.level("claw_aim"), 1, "손님이 업그레이드를 산다")
	check(Game.money == before - Data.upgrade_cost("claw_aim", 0), "값은 함께 쓰는 스타로 치른다")
	same(await see(2, "Game.level('claw_aim')"), 1, "모두에게 적용된다")
	# 두 사람이 같은 단계를 동시에 사도 한 번만 사진다.
	var both := [tell(1, "value", ["Net.rpc_id(1, '_buy', 'claw_h', 0)"]), tell(2, "value", ["Net.rpc_id(1, '_buy', 'claw_h', 0)"])]
	for ticket: int in both:
		await answer(ticket)
	await wait(0.2)
	same(Game.level("claw_h"), 1, "동시에 사도 한 단계만 오른다")
	# 크레딧은 각자
	await ask(1, "go", ["atm"])
	await wait(1.4)
	same(await see(1, "Game.bill"), 1000, "손님이 ATM에서 인출한다")
	same(Game.bill, 0, "방 주인의 지폐는 그대로다")
	await wait(0.2)
	check(main.together.friends.values().any(func(friend: Friend) -> bool: return friend.avatar._bill.visible), "손님이 든 지폐가 보인다")
	await ask(1, "go", ["exchange"])
	await wait(8.0)
	var coins: int = await see(1, "Game.coins")
	check(coins >= 10, "손님이 바꾼 크레딧은 손님이 갖는다(%d)" % coins)
	check(main.together.friends.values().any(func(friend: Friend) -> bool: return friend.avatar._credit.visible and not friend.avatar._bill.visible), "손님이 든 크레딧이 보인다")
	same(Game.coins, 5, "방 주인의 크레딧은 늘지 않는다")
	# 추가 설치
	same(Game.is_locked("claw_add"), false, "여럿이면 추가 설치를 살 수 있다")
	await see(2, "Game.buy('claw_add')")
	await wait(0.3)
	check(main.machines.has("claw_2"), "추가한 기계가 방 주인에게 놓인다")
	same(await see(3, "main.machines.has('claw_2')"), true, "손님에게도 놓인다")
	# 서랍장
	Game.collected[3] = 1
	await wait(0.2)
	await see(1, "Game.set_cell(2, 'doll', 3)")
	await see(1, "Game.set_cell(2, 'doll', 9999)")
	await wait(0.2)
	same(Game.drawer[2].doll, 3, "손님이 서랍장을 꾸민다(엉뚱한 값은 받지 않는다)")
	same((await see(2, "Game.drawer"))[2].doll, 3, "서랍장이 모두에게 같다")
	# 미션
	Game.missions[0] = {"type": "sell", "goal": 1.0, "now": 0.0, "reward": 9.0}
	var done: int = await see(1, "Game.missions_done")
	Game.progress_missions(["sell"], 1.0)
	await wait(0.2)
	same(await see(1, "Game.missions_done"), done + 1, "미션을 함께 채운다")
	var stars := Game.money
	Game.missions[1] = {"type": "top_push", "goal": 1.0, "now": 0.0, "reward": 9.0}
	await see(2, "Net.trick('top_push')")
	await wait(0.2)
	same([Game.money, await see(1, "Game.missions_done")], [stars + 9.0, done + 2], "손님이 채워도 모두의 미션이 끝나고 스타를 함께 받는다")
	same((await see(1, "Game.missions")).map(func(mission: Dictionary) -> String: return mission.type), Game.missions.map(func(mission: Dictionary) -> String: return mission.type), "모두가 같은 미션을 본다")
	same((await see(1, "Game.missions")).size(), 3, "미션 칸")
	# 연결이 갑자기 끊긴 사람의 기계. 끊긴 것을 알아채는 데 시간이 걸리므로 마지막에 확인한다.
	await ask(3, "set_game", ["coins", 7])
	same(await ask(3, "use_machine", ["claw_2"]), true, "추가한 기계를 쓴다")
	await wait(0.7)
	tell(3, "crash")
	_peers.erase(3)


func _check_machines() -> void:
	await stand_at("counter")
	await same_toys(1, "claw", "가만히 있는 집게 기계")
	await ask(1, "set_game", ["coins", 50])
	same(await ask(1, "use_machine", ["claw"]), true, "손님이 기계를 쓴다")
	await wait(0.2)
	check(main.machines.claw.mirror, "방 주인은 따라 보여 준다")
	same(await see(2, "main.machines['claw'].mirror"), true, "다른 손님도 따라 보여 준다")
	same(await use_machine("claw"), false, "쓰는 중인 기계는 방 주인도 쓸 수 없다")
	same(await ask(2, "use_machine", ["claw"]), false, "다른 손님도 쓸 수 없다")
	check(main._taken_text("claw").contains("하나"), "누가 쓰는지 알려 준다")
	var friend: Friend = main.together.friends.values().filter(func(one: Friend) -> bool: return one._label.text == "하나")[0]
	check(friend.avatar.working, "조작하는 모습이 보인다")
	var start: Vector2 = main.machines.claw.pos
	await ask(1, "push_lever", [Vector2(1, 0), 1.0])
	await wait(1.6)
	var there: Vector2 = await see(1, "main.machines['claw'].pos")
	check(there.x > start.x + 0.1, "손님이 레버를 움직인다")
	check(main.machines.claw.pos.distance_to(there) < 0.03, "집게 위치가 같다(%s, %s)" % [main.machines.claw.pos, there])
	# 한 번 집어 본다. 어느 게임에서나 인형 수가 맞아야 한다.
	var firing := tell(1, "press", ["action"])
	await answer(firing)
	await wait(0.8)
	check(main.machines.claw.state != ClawMachine.State.MOVE, "내려가는 집게가 보인다")
	check(await until(func() -> bool: return main.machines.claw.state == ClawMachine.State.MOVE and main.machines.claw.height > 2.0, 14.0), "집게가 돌아온다")
	await wait(2.6)
	await same_toys(1, "claw", "집게를 쓴 뒤")
	# 쓰는 동안 기계 속 인형 수를 늘린다. 늘어난 인형은 쓰는 사람의 게임에서 나온다.
	await see(2, "Game.buy('claw_count')")
	await wait(3.4)
	same(main.machines.claw.bodies.size(), 20, "쓰는 동안 인형 수를 늘린다")
	await same_toys(1, "claw", "인형 수를 늘린 뒤")
	await same_toys(2, "claw", "다른 손님에게도")
	# 손님이 자리를 뜨면 방 주인이 이어받는다.
	await ask(1, "quit_machine")
	check(await until(func() -> bool: return not Net.occupants.has("claw"), 6.0), "기계를 내놓는다")
	check(not main.machines.claw.mirror, "방 주인이 이어받는다")
	same(await see(1, "main.machines['claw'].mirror"), true, "손님은 다시 따라 보여 준다")
	await wait(0.5)
	await same_toys(2, "claw", "기계를 넘긴 뒤")
	same(await use_machine("claw"), true, "방 주인이 기계를 쓴다")
	await wait(0.2)
	same(await ask(1, "use_machine", ["claw"]), false, "방 주인이 쓰는 기계는 손님이 쓸 수 없다")
	await quit_machine()
	await until(func() -> bool: return not Net.occupants.has("claw"), 3.0)


## 받은 소식은 띄엄띄엄 오지만 화면에서는 매끄럽게 움직여야 한다.
func _check_smooth() -> void:
	# 같은 자리에 겹쳐 서면 서로 밀려나므로 비켜서 있는다.
	await stand_at("counter")
	same(await ask(1, "use_machine", ["claw"]), true, "움직임을 재려고 기계를 쓴다")
	await ask(1, "push_lever", [Vector2(-1, 0), 1.5])
	await wait(1.0)
	var moving := tell(1, "push_lever", [Vector2(1, 0), 1.6])
	var claw: ClawMachine = main.machines.claw
	var last := claw.pos
	var steps: Array[float] = []
	while not _answers.has(moving):
		await get_tree().physics_frame
		steps.append(claw.pos.distance_to(last) * 60.0)
		last = claw.pos
	check(steps.max() < claw.max_speed() * 1.8, "집게가 튀지 않는다(최고 %.2f, 원래 %.2fm/s)" % [steps.max(), claw.max_speed()])
	check(steps.count(0.0) < steps.size() * 0.4, "집게가 멈칫하지 않는다(%d번 중 %d번 멈춤)" % [steps.size(), steps.count(0.0)])
	await ask(1, "quit_machine")
	var walking := tell(1, "walk", ["counter", 12.0])
	var friend: Friend = main.together.friends[_net_id("하나")]
	var before := friend.position
	steps.clear()
	await wait(0.5)
	while not _answers.has(walking) and steps.size() < 240:
		await get_tree().process_frame
		steps.append(friend.position.distance_to(before) / get_process_delta_time())
		before = friend.position
	steps.sort()
	var usual := steps[steps.size() / 2]
	check(absf(usual - Data.WALK_SPEED[0]) < 0.4, "친구가 제 빠르기로 걷는다(%.2fm/s)" % usual)
	# 아주 가끔 늦게 온 소식이 있어도 거의 모든 순간에 고르게 움직여야 한다.
	check(steps[steps.size() * 95 / 100] < usual * 1.7, "친구가 튀지 않는다(%.2fm/s)" % steps[steps.size() * 95 / 100])


func _check_selling() -> void:
	# 앞에 서 있으면 저절로 챙기므로 모두 기계에서 떨어져 선다.
	await stand_at("drawer")
	await ask(1, "go", ["drawer"])
	await ask(2, "go", ["drawer"])
	var total := Game.total_dolls
	await ask(1, "pop_out", ["claw", 4])
	same(Game.total_dolls, total + 1, "손님이 뽑은 인형도 함께 센다")
	same(await see(2, "Game.total_dolls"), total + 1, "모두에게 같은 수")
	same(Game.tray("claw"), [4], "뽑은 인형이 앞에 나온다")
	same(await see(2, "Game.tray('claw')"), [4], "다른 손님에게도 보인다")
	await ask(1, "go", ["claw"])
	await wait(0.5)
	same(await see(1, "Game.bag"), [4] as Array[int], "손님이 인형을 챙긴다")
	same(Game.tray("claw"), [], "챙긴 인형은 사라진다")
	check(main.together.friends.values().any(func(one: Friend) -> bool: return one.avatar.dolls == [4]), "손에 든 인형이 보인다")
	var money := Game.money
	var sold := Game.total_sold
	await ask(1, "go", ["counter"])
	await wait(0.6)
	same(Game.total_sold, sold + 1, "손님이 인형을 판다")
	check(Game.money > money, "번 스타는 함께 쓴다")
	same(await see(1, "Game.money"), Game.money, "손님의 스타도 같다")
	same(await see(1, "Game.bag.size()"), 0, "판 인형은 가방에서 사라진다")
	# 가지고 있지 않은 인형은 팔 수 없다.
	money = Game.money
	await see(1, "Net.sell(5, Vector3(0, 0, 0), 0.0)")
	await wait(0.2)
	same(Game.money, money, "없는 인형은 팔리지 않는다")


## 거북이 직원은 방 주인의 게임에서 움직이고, 손님은 같은 자리에서 본다.
func _check_turtle() -> void:
	Game.levels["turtle"] = 5
	Game.upgraded.emit("turtle")
	await wait(0.3)
	same(await see(1, "main.turtle != null and main.turtle.follows"), true, "손님에게도 거북이가 온다")
	var sold := Game.total_sold
	await ask(2, "pop_out", ["claw", 2])
	check(await until(func() -> bool: return Game.tray(Turtle.TRAY) == [2], 9.0), "거북이가 손님이 뽑은 인형을 싣는다")
	await wait(0.15)
	same(await see(1, "Game.tray('turtle')"), [2], "수레의 인형이 손님에게도 보인다")
	var here: Vector3 = main.turtle.global_position
	var there: Vector3 = await see(2, "main.turtle.global_position")
	check(here.distance_to(there) < 1.2, "거북이가 같은 길을 걷는다(%.2fm)" % here.distance_to(there))
	check(await until(func() -> bool: return Game.total_sold > sold, 9.0), "거북이가 판다")
	await wait(0.6)
	same(Game.total_sold, sold + 1, "한 번만 팔린다")
	same(await see(2, "Game.tray('turtle')"), [], "손님의 수레도 비었다")


## 꾸민 모습과 던진 크레딧이 모두에게 보인다.
func _check_looks_together() -> void:
	var style := {"hat": 3, "hat_color": 4, "face": 2, "glasses": 1, "clothes": 2, "clothes_color": 5, "hair": 99}
	var clean := Looks.clean(style)
	await see(1, "Net.set_style(%s)" % JSON.stringify(style))
	await wait(0.3)
	var one := _net_id("하나")
	same([Net.people[one].style, (await see(2, "Net.people"))[one].style], [clean, clean], "손님이 꾸민 모습이 모두에게 전해진다")
	same(main.together.friends[one].avatar.style, clean, "친구의 모습이 바뀐다")
	Net.set_style(style)
	await wait(0.3)
	same((await see(1, "Net.people"))[1].style, clean, "방 주인의 모습도 전해진다")

	# 손님이 던진 크레딧은 모두에게 보이고, 맞은 사람은 움찔한다.
	await stand_at("drawer")
	await ask(1, "set_game", ["coins", 2])
	await see(1, "Net.throw_credit(Vector3(0, 1.4, 2), Vector3(0, 3, 0))")
	await wait(0.15)
	var flying: int = main.world.get_children().filter(func(node: Node) -> bool: return node is ThrownCredit).size()
	same(flying, 1, "친구가 던진 크레딧이 날아간다")
	main._punch = 0.0
	await see(1, "Net.hit('1', 0)")
	await wait(0.02)
	check(await until(func() -> bool: return main._punch > 0.5, 1.0), "크레딧에 맞으면 화면이 움찔한다")
	await see(1, "Net.hit('keeper', 1)")
	await wait(0.2)
	var said: String = main.counter_show._said
	check((KeeperTalk.LINES[0][6] as Array).has(said), "점원이 맞으면 방 주인에게도 대사가 보인다")
	same(await see(2, "main.counter_show._said"), said, "모두에게 같은 대사가 보인다")
	await see(1, "Net.hit('nothing', 0)")
	await see(1, "Net.hit('999', 0)")


## 피버 타임, 손님의 주문, 숨은 인형, 솜씨 미션을 함께 나눈다.
func _check_fun() -> void:
	Game.levels["bag"] = 5
	Game.upgraded.emit("bag")
	Game.missions.assign([{"type": "top_push", "goal": 9.0, "now": 0.0, "reward": 9.0}, {"type": "sell", "goal": 99.0, "now": 0.0, "reward": 9.0}, {"type": "earn", "goal": 1e9, "now": 0.0, "reward": 9.0}])
	await see(1, "Net.trick('top_push')")
	await see(1, "Net.trick('order')")
	await wait(0.2)
	same(Game.missions[0].now, 1.0, "손님의 솜씨도 미션에 센다(엉뚱한 종류는 받지 않는다)")

	Game.events_enabled = true
	Game.order_wait = 1e9
	Game.shiny_wait = 0
	Game.heat = Game.heat_goal() - 1
	var total := Game.total_dolls
	await ask(1, "pop_out", ["claw", 4])
	check(Game.in_fever(), "손님이 뽑은 인형으로도 불빛이 찬다")
	await wait(0.2)
	same([await see(1, "Game.in_fever()"), await see(2, "Game.in_fever()")], [true, true], "피버 타임을 함께 즐긴다")
	same(await see(2, "main.hud._fever.visible"), true, "손님의 화면에도 표시한다")
	await ask(2, "pop_out", ["claw", 3])
	same([Game.total_dolls, await see(2, "Game.rush()")], [total + 2, Data.FEVER_SPEED], "손님의 기계도 빨라지고, 인형은 하나씩 나온다")
	await ask(2, "set_game", ["coins", 2])
	await see(2, "Game.pay_play()")
	same(await see(2, "Game.coins"), 2, "손님도 크레딧을 쓰지 않는다")
	Game.fever_left = 0.05
	await wait(0.5)
	same([Game.in_fever(), await see(1, "Game.in_fever()"), await see(2, "Game.in_fever()")], [false, false, false], "모두 함께 끝난다")
	Game.events_enabled = false

	Game.lucky = "claw"
	Game.lucky_left = 9.0
	Game.lucky_changed.emit()
	await wait(0.3)
	same(await see(1, "[Game.lucky, main.stations['claw'].has_node('Lucky')]"), ["claw", true], "행운의 기계가 손님에게도 보인다")
	total = Game.total_dolls
	await ask(2, "pop_out", ["claw", 3])
	same(Game.total_dolls, total + 2, "손님도 행운의 기계에서 두 개씩 뽑는다")
	Game.lucky = ""
	Game.lucky_changed.emit()

	Game.call_customer()
	Game.order.wants = [[1, 1], [2, 1]]
	Game.order_changed.emit(false)
	await wait(0.3)
	same(await see(1, "[Game.order.wants, main.customer.mood > 0]"), [[[1, 1], [2, 1]], true], "손님에게도 주문이 보인다")
	await ask(1, "pop_out", ["claw", 1])
	await ask(1, "go", ["claw"])
	await wait(1.2)
	check((await see(1, "Game.bag")).has(1), "손님이 주문한 인형을 챙긴다")
	var price := Game.doll_price(1)
	var money := Game.money
	await ask(1, "go", ["counter"])
	await wait(0.6)
	check(Game.money - money >= floorf(price * Data.ORDER_PRICE[0]), "함께하는 사람이 가져다주어도 값을 더 받는다(%s, 제값 %s)" % [Game.money - money, price])
	same([Game.order.wants, await see(2, "Game.order.wants")], [[[2, 1]], [[2, 1]]], "남은 주문을 함께 본다")
	check(int(await see(2, "main.customer._due + main.customer._toys.size()")) == 1, "다른 사람의 화면에서도 손님이 인형을 받는다")
	Net.win("claw", 2)
	Game.tray("claw").clear()
	Game.sell(2)
	await wait(0.3)
	same([Game.order.is_empty(), await see(1, "Game.order.is_empty()"), await see(2, "Game.order.is_empty()")], [true, true, true], "주문이 끝난다")
	await ask(1, "go", ["drawer"])

	Game.collected.fill(1)
	Game.send_hider()
	await wait(0.3)
	var hiding: Dictionary = Game.hider
	same(await see(1, "[Game.hider.doll, main.hidden._spot]"), [hiding.doll, main.hidden._spot], "손님에게도 같은 소품 뒤에 숨은 인형이 보인다")
	total = Game.total_dolls
	var bags := [(await see(1, "Game.bag.size()")), (await see(2, "Game.bag.size()"))]
	var both := [tell(1, "value", ["Net.find(%d)" % hiding.id]), tell(2, "value", ["Net.find(%d)" % hiding.id])]
	for ticket: int in both:
		await answer(ticket)
	await wait(0.5)
	same([Game.total_dolls - total, (await see(1, "Game.bag.size()")) - bags[0] + (await see(2, "Game.bag.size()")) - bags[1], Game.tray("claw").size()], [1, 1, 0], "함께 찾아도 한 사람의 가방에만 들어간다")
	same([Game.hider.is_empty(), await see(2, "Game.hider.is_empty()")], [true, true], "숨은 인형이 모두에게서 사라진다")

	# 두 번째 손님이 많이 뽑아 뽑기왕이 된다.
	var ids: Array = Net.people.keys()
	for person: Dictionary in Net.people.values():
		person.won = 0
	await ask(1, "pop_out", ["claw", 0])
	await ask(2, "pop_out", ["claw", 0])
	await ask(2, "pop_out", ["claw", 0])
	await wait(0.3)
	var king := Net.champion()
	same([Net.people[king].won, king in ids and king != Net.my_id()], [2, true], "많이 뽑은 사람이 뽑기왕이 된다")
	same(await see(1, "Net.champion()"), king, "모두에게 같은 사람이 뽑기왕이다")
	same([await see(2, "Net.champion() == Net.my_id()"), main.together.friends[king].avatar._crown.visible], [true, true], "뽑기왕은 왕관을 쓴다")
	Game.tray("claw").clear()
	Game.tray_changed.emit("claw")

	await ask(1, "go", ["drawer"])
	await wait(0.3)
	await see(2, "Net.wave(%d)" % Net.my_id())
	await wait(0.15)
	check(main.together.friends.values().any(func(friend: Friend) -> bool: return friend.avatar.scale != Vector3.ONE), "친구가 톡 건드리면 말랑하게 튄다")
	await see(1, "Net.wave(1)")
	await see(1, "Net.cheer('claw')")
	await see(1, "Net.cheer('nothing')")
	Net.wave(Net.my_id())
	await wait(1.6)
	check(main.together.friends.values().all(func(friend: Friend) -> bool: return friend.avatar.scale.is_equal_approx(Vector3.ONE)), "곧 원래 모습으로 돌아온다")


## 모두의 화면에서 다음 지역으로 가는 장면을 건너뛴다.
func skip_map() -> void:
	await wait(1.2)
	main.hud.map.skip()
	for number in range(1, friends + 1):
		await see(number, "main.hud.map.skip()")
	await wait(1.4)


func _check_moving() -> void:
	Game.money = 1e6
	same(await ask(2, "use_machine", ["claw"]), true, "이전하기 전에 기계를 쓴다")
	await see(1, "Game.buy('shop')")
	await wait(1.0)
	same([main.hud.map.playing(), await see(1, "main.hud.map.playing()"), await see(2, "main.hud.map.playing()")], [true, true, true], "모두 함께 지도를 본다")
	await skip_map()
	same(Game.level("shop"), 1, "손님이 가게를 옮긴다")
	check(main.machines.has("push"), "방 주인의 가게에 새 기계")
	same(await see(2, "main.machines.has('push')"), true, "손님의 가게에도 새 기계")
	same(await see(2, "main.current == null"), true, "기계에서 물러난다")
	same(Net.occupants, {}, "아무도 기계를 쓰지 않는다")
	await wait(0.6)
	await same_toys(1, "push", "이전한 가게의 밀어내기")
	await same_toys(2, "claw", "이전한 가게의 인형 뽑기")
	await ask(2, "set_game", ["coins", 9])
	same(await ask(2, "use_machine", ["push"]), true, "새 기계를 쓴다")
	await ask(2, "press", ["action"])
	await wait(0.8)
	check(main.machines.push.state != PushMachine.State.MOVE, "뻗는 봉이 보인다")
	await until(func() -> bool: return main.machines.push.state == PushMachine.State.MOVE, 10.0)
	await wait(2.0)
	await same_toys(2, "push", "밀고 난 뒤")
	await ask(2, "quit_machine")
	check(await until(func() -> bool: return not Net.occupants.has("push"), 4.0), "밀어내기를 내놓는다")
	# 나머지 두 기계
	Game.levels["shop"] = 3
	Game.levels["clip_clerk"] = 1
	Game.levels["gun_clerk"] = 1
	Game.upgraded.emit("shop")
	await skip_map()
	await wait(1.0)
	await ask(1, "set_game", ["coins", 9])
	same(await ask(1, "use_machine", ["gun"]), true, "사격을 쓴다")
	await ask(1, "press", ["action"])
	await wait(0.25)
	check(main.machines.gun.corks.size() == 1, "날아가는 코르크가 보인다")
	await wait(1.0)
	same(main.machines.gun.ammo, 2, "남은 코르크")
	await ask(1, "quit_machine")
	check(await until(func() -> bool: return not Net.occupants.has("gun"), 5.0), "코르크가 남아도 자리를 뜨면 내놓는다")
	check(await until(func() -> bool: return main.machines.gun.on_shift, 3.0), "점원이 이어받는다")
	same(main.machines.gun._player_round().ammo, 2, "남은 코르크는 다음 사람의 몫으로 남는다")
	await wait(0.3)
	await same_toys(2, "gun", "사격")
	same(await ask(2, "use_machine", ["clip"]), true, "빨래집게를 쓴다")
	await ask(2, "press", ["action"])
	await wait(0.6)
	var here: float = main.machines.clip.angle
	var there: float = await see(2, "main.machines['clip'].angle")
	check(absf(wrapf(here - there, -PI, PI)) < 0.12, "고리가 함께 돈다(%.2f, %.2f)" % [here, there])
	same(pins_in("clip"), await ask(2, "pins_in", ["clip"]), "매달린 인형")
	# 점원은 방 주인의 게임에서 일하고, 손님이 기계를 쓰는 동안 모두의 화면에서 비켜 있는다.
	same([main.machines.clip.on_shift, await see(1, "main.machines['clip'].on_shift"), await see(2, "main.machines['clip'].on_shift")], [false, false, false], "손님이 쓰는 동안 점원이 비켜 준다")
	same([main.machines.gun.on_shift, await see(1, "main.machines['gun'].on_shift"), await see(1, "main.machines['gun'].mirror")], [true, true, true], "점원은 방 주인이 움직인다")
	await ask(2, "quit_machine")
	check(await until(func() -> bool: return main.machines.clip.on_shift, 4.0), "손님이 자리를 뜨면 점원이 돌아온다")
	await see(1, "Net.cheer('clip')")
	await wait(0.3)
	check(main.machines.clip.clerk._joy > 0.0 and await see(2, "main.machines['clip'].clerk._joy") > 0.0, "손님이 응원하면 모두의 화면에서 기뻐한다")
	# 한 대 더 놓으면 점원은 옆 기계로 옮겨 가고, 모두의 화면에서 같은 자리에 선다.
	Game.money = 1e9
	check(Game.buy("clip_add"), "빨래집게를 한 대 더 놓는다")
	var posts := func(id: int) -> Array: return [await see(id, "main.machines['clip'].on_shift"), await see(id, "main.machines['clip_2'].on_shift")]
	await wait(0.6)
	same([await posts.call(1), await posts.call(2)], [[true, false], [true, false]], "점원은 원래 기계에 그대로 있다")
	await ask(2, "set_game", ["coins", 9])
	same(await ask(2, "use_machine", ["clip"]), true, "손님이 원래 기계를 쓴다")
	check(await until(func() -> bool: return main.machines.clip_2.on_shift, 4.0), "점원이 옆 기계로 옮겨 간다")
	await wait(0.5)
	same([await posts.call(1), await posts.call(2)], [[false, true], [false, true]], "옮겨 간 점원이 모두에게 보인다")
	await ask(2, "quit_machine")
	check(await until(func() -> bool: return not Net.occupants.has("clip"), 5.0), "손님이 물러난다")
	await wait(0.6)
	same([main.machines.clip.on_shift, main.machines.clip_2.on_shift, await posts.call(1)], [false, true, [false, true]], "점원은 옮겨 간 자리에서 계속 일한다")
	await _check_new_games()


## 윷놀이, 농구, 다트, 볼링을 손님이 하는 동안 나머지 화면에도 같은 모습이 보인다.
func _check_new_games() -> void:
	Game.levels["shop"] = 6
	Game.levels["hoop_fire"] = 2
	Game.levels["yut_clear"] = 2
	Game.levels["yut_shield"] = 1
	Game.upgraded.emit("shop")
	await skip_map()
	await wait(1.0)
	var yut: YutMachine = main.machines.yut
	var board := "[main.machines['yut'].at, main.machines['yut'].prizes, main.machines['yut'].counts, main.machines['yut'].cleared, main.machines['yut'].shield, main.machines['yut'].playing]"
	same(await see(1, board), [yut.at, yut.prizes, yut.counts, yut.cleared, yut.shield, yut.playing], "윷판이 같다")
	await ask(1, "set_game", ["coins", 9])
	same(await ask(1, "use_machine", ["yut"]), true, "윷놀이를 쓴다")
	await ask(1, "press", ["action"])
	await wait(0.3)
	check(yut.state == YutMachine.State.THROW and yut.mirror, "던지는 윷이 보인다")
	check(await until(func() -> bool: return yut.state == YutMachine.State.READY and yut.at > 0, 5.0), "말이 나아간다")
	await wait(0.2)
	same(yut._faces, await see(1, "main.machines['yut']._faces"), "윷가락이 같은 모양으로 떨어진다")
	same(await see(2, board), await see(1, board), "다른 손님의 윷판도 같다")
	var at := yut.at
	await ask(1, "quit_machine")
	check(await until(func() -> bool: return not Net.occupants.has("yut") and not yut.mirror, 5.0), "하던 판을 두고 자리를 뜰 수 있다")
	same([yut.at, yut.playing], [at, true], "하던 판이 그대로 남는다")
	await ask(2, "set_game", ["coins", 0])
	same(await ask(2, "use_machine", ["yut"]), true, "다른 손님이 이어서 한다")
	await ask(2, "press", ["action"])
	await wait(0.4)
	check(yut.state != YutMachine.State.READY or yut.at != at, "이어서 던질 때는 크레딧이 없어도 된다")
	await ask(2, "quit_machine")

	var hoop: HoopMachine = main.machines.hoop
	await until(func() -> bool: return hoop.rider >= 0, 3.0)
	var court := "[main.machines['hoop'].rider, main.machines['hoop'].crowd, main.machines['hoop'].goals, main.machines['hoop'].ammo]"
	same(await see(1, court), [hoop.rider, hoop.crowd, hoop.goals, hoop.ammo], "골대와 관중석의 인형이 같다")
	same(await ask(1, "use_machine", ["hoop"]), true, "농구를 쓴다")
	var throwing := tell(1, "shoot_hoop")
	check(await until(func() -> bool: return hoop._balls.size() == 1, 4.0), "날아가는 공이 보인다")
	await answer(throwing)
	await wait(1.4)
	same(await see(2, court), await see(1, court), "던진 뒤에도 같다")
	same(hoop.goals, 1, "손님이 넣은 골이 보인다")
	var here := hoop.hoop_x()
	var there: float = await see(1, "main.machines['hoop'].hoop_x()")
	check(absf(here - there) < 0.06, "골대가 함께 움직인다(%.2f, %.2f)" % [here, there])
	await ask(1, "quit_machine")
	check(await until(func() -> bool: return not Net.occupants.has("hoop"), 5.0), "공이 남아도 자리를 뜨면 내놓는다")
	same([hoop.goals, hoop.ammo], [1, 2], "골과 남은 공이 기계에 남는다")

	var dart: DartMachine = main.machines.dart
	same(await ask(1, "hung"), hung(), "매달린 인형과 풍선이 같다")
	await ask(1, "set_game", ["coins", 9])
	same(await ask(1, "use_machine", ["dart"]), true, "다트를 쓴다")
	await ask(1, "press", ["action"])
	check(await until(func() -> bool: return dart.state == DartMachine.State.HEIGHT, 2.0), "멈춘 세로줄이 보인다")
	await ask(1, "press", ["action"])
	await wait(1.0)
	same([hung(), await ask(2, "hung")], [await ask(1, "hung"), await ask(1, "hung")], "던진 뒤에도 풍선이 같다")
	same(dart.ammo, await see(1, "main.machines['dart'].ammo"), "남은 다트가 같다")
	await ask(1, "quit_machine")
	check(await until(func() -> bool: return not Net.occupants.has("dart"), 5.0), "다트를 내놓는다")

	var bowl: BowlMachine = main.machines.bowl
	await same_toys(1, "bowl", "볼링 인형")
	same(await ask(1, "use_machine", ["bowl"]), true, "볼링을 쓴다")
	await wait(0.4)
	await ask(1, "press", ["action"])
	check(await until(func() -> bool: return bowl.state == BowlMachine.State.ROLL and bowl._ball_node.visible, 2.0), "구르는 공이 보인다")
	await wait(4.0)
	await same_toys(1, "bowl", "공을 굴린 뒤")
	await ask(1, "quit_machine")
	check(await until(func() -> bool: return not Net.occupants.has("bowl"), 6.0), "볼링을 내놓는다")
	await _check_crash()


## 매달린 인형과 남은 풍선.
func hung() -> Array:
	return (main.machines.dart as DartMachine).prizes.map(func(prize: DartMachine.Prize) -> Array: return [prize.doll, prize.left])


## 제트부츠를 신은 두 사람이 마주 달려와 부딪치면 둘 다 날아간다.
func _check_crash() -> void:
	Game.levels["speed"] = Player.JET
	Game.upgraded.emit("speed")
	await wait(0.6)
	await see(1, "Game.level('speed')")
	main.player.global_position = Vector3(0, 0, 5.0)
	await ask(1, "place_at", [Vector3(0, 0, -5.0), PI])
	await wait(1.0)
	main.turn_view(0.0, 0.0)
	var running := tell(1, "run_ahead", [2.0])
	steer(Vector2(0, -1))
	var flew := [false]
	await until(func() -> bool:
		flew[0] = flew[0] or main.player._flung
		return flew[0], 2.5)
	steer(Vector2.ZERO)
	check(flew[0], "마주 달려와 부딪치면 날아간다")
	same(await answer(running), true, "상대도 함께 날아간다")


func place_at(place: Vector3, yaw: float) -> void:
	main.player.global_position = place
	main.player.reset_physics_interpolation()
	main.turn_view(yaw, 0.0)


## 앞으로 달린다. 그동안 부딪쳐 날아갔는지 돌려준다.
func run_ahead(seconds: float) -> bool:
	steer(Vector2(0, -1))
	var flew := [false]
	await until(func() -> bool:
		flew[0] = flew[0] or main.player._flung
		return false, seconds)
	steer(Vector2.ZERO)
	return flew[0]


## 격투 기계의 지금 모습: 겨루는 판인지, 하는 중인지, 체력과 하는 일.
func bout() -> Array:
	var fight: FightTrial = main.machines.fight
	return [fight.duel, fight.playing, fight.fighters.map(func(one: Dictionary) -> Array: return [snappedf(one.hp, 0.01), one.act, snappedf(one.x, 0.001)])]


## 파이트 소리가 난 뒤 두 선수가 모두 움직일 수 있을 때까지 기다린다.
func wait_free() -> bool:
	var fight: FightTrial = main.machines.fight
	return await until(func() -> bool: return fight._fighting() and fight.fighters.all(func(one: Dictionary) -> bool: return FightTrial._free(one)), 8.0)


## 방향키를 톡 누르고, 맞은 상대가 일어날 때까지 되풀이한다. 판이 끝나면 그만둔다.
func keep_hitting(action: String) -> void:
	var fight: FightTrial = main.machines.fight
	while fight.playing and fight._over < 0.0:
		await tap(action)
		await wait(0.1)
		await until(func() -> bool: return fight._over >= 0.0 or not fight.playing or FightTrial._free(fight.fighters[0]) and FightTrial._free(fight.fighters[1]), 8.0)


func same_bouts(what: String) -> void:
	await wait(0.3)
	var here := bout()
	same([await ask(1, "bout"), await ask(2, "bout")], [here, here], "%s: 세 화면이 같다" % what)


func _check_duel() -> void:
	main._open_trials()
	await until(func() -> bool: return Game.practicing and main.mode == main.Mode.WALK, 4.0)
	await wait(0.6)
	main.hud.open_together()
	same(main.hud.trials.visible, true, "시험장에서는 시험 도구가 열린다")
	main.hud.trials.together_asked.emit()
	same([main.hud.trials.visible, main.hud.together.visible], [false, true], "시험 도구에서 함께하기를 연다")
	main.hud.together._open_room()
	same(Net.role, Net.Role.HOST, "시험장에서 방을 연다")
	main.hud.close_windows()
	await ask(1, "own_shop", [77.0])
	await ask(2, "only_open")
	same(await ask(1, "search"), [["주인", 1, room_address]], "시험장의 방도 저절로 찾는다")
	same((await see(1, "Net.lobby.rooms.values()"))[0].shop, Game.TRIAL_ROOM, "시험장인지 알 수 있다")
	await _bring(1)
	await _bring(2)
	same([await see(1, "Game.in_trial_room()"), await see(2, "main.machines.keys()")], [true, main.machines.keys()], "친구도 시험장으로 온다")
	await see(1, "main.hud.open_together()")
	same(await see(1, "[main.hud.trials.visible, main.hud.together.visible]"), [false, true], "시험 도구는 방 주인만 쓴다")
	await see(1, "main.hud.close_windows()")

	# 친구가 혼자 하는 판이 모두에게 똑같이 보인다.
	var fight: FightTrial = main.machines.fight
	same(await ask(1, "use_machine", ["fight"]), true, "친구가 격투 기계를 한다")
	check(await until(func() -> bool: return fight.playing and fight.clock > 2.0, 5.0), "누르지 않아도 시작되는 혼자 하는 판이 보인다")
	same([fight.mirror, fight.duel], [true, false], "아직 혼자 한다")
	same(fight.prize, await see(1, "main.machines['fight'].prize"), "걸린 인형도 똑같이 보인다")
	await ask(1, "keep_busy", [4.0])
	await ask(1, "quit_machine")
	await ask(1, "go", ["counter"])
	await same_bouts("혼자 하다 만 판")
	same([Net.occupants.has("fight"), fight.mirror], [false, false], "판을 두고 떠나도 기계를 내놓는다")

	# 다른 친구가 도전하면 하던 판을 그만두고 바로 겨룬다.
	await ask(1, "use_machine", ["fight"])
	await stand_at("fight")
	check(Net.can_challenge("fight"), "혼자 하는 사람에게는 도전할 수 있다")
	await wait(0.1)
	check(main.hud._hint.text.contains("하나 님에게 도전"), "도전하라고 안내한다: " + main.hud._hint.text)
	await stand_at("drawer")
	var total := Game.total_dolls
	same(await ask(2, "use_machine", ["fight"]), true, "다른 친구가 도전한다")
	same([Net.occupants.fight, Net.rivals.fight], [_net_id("하나"), _net_id("둘")], "누가 겨루는지 안다")
	same(await use_machine("fight"), false, "세 번째 사람은 끼어들 수 없다")
	same(main._taken_text("fight"), "하나 님과 둘 님이 겨루는 중이에요", "누가 겨루는지 알려 준다")
	check(await wait_free(), "겨루기가 시작된다")
	same([fight._names[0].text, fight._names[1].text, fight._names[0].visible], ["하나", "둘", true], "두 사람의 이름이 보인다")
	await same_bouts("시작")
	await ask(2, "tap", ["left"])
	check(await until(func() -> bool: return fight.fighters[0].act == "down", 2.0), "도전한 사람의 하단에 넘어진다")
	await wait_free()
	await same_bouts("하단을 맞힌 뒤")
	same(fight.fighters[0].hp, FightTrial.HEALTH - 15.0, "도전한 사람이 때렸다")
	await ask(1, "tap", ["up"])
	await wait(0.4)
	same([fight.fighters[1].hp, fight.fighters[0].act], [FightTrial.HEALTH, "open"], "도전한 사람도 가만히 서 있으면 상단을 막는다")
	await ask(2, "hold", ["down", 2.5])
	await wait(0.3)
	await ask(1, "tap", ["left"])
	await wait(0.4)
	same(fight.fighters[1].hp, FightTrial.HEALTH, "도전한 사람이 앉으면 하단을 막는다")
	await wait(2.5)
	# 끝까지 때린다. 이겨도 인형은 나오지 않는다.
	var beating := tell(2, "keep_hitting", ["left"])
	check(await until(func() -> bool: return not fight.playing, 40.0), "승부가 난다")
	await answer(beating)
	await same_bouts("승부가 난 뒤")
	same([fight.fighters[0].hp, Game.total_dolls, Game.tray("fight")], [0.0, total, []], "이겨도 인형은 나오지 않는다")
	check(await until(func() -> bool: return fight.playing and fight.duel, 5.0), "누르지 않아도 다시 겨룬다")
	await wait_free()
	await same_bouts("다시 겨루기")

	# 먼저 하던 사람이 떠나면 도전한 사람이 이어받고, 방 주인이 다시 도전한다.
	await ask(1, "quit_machine")
	await ask(1, "go", ["counter"])
	await wait(0.3)
	same([Net.occupants.get("fight"), Net.rivals, fight.mirror, fight.duel], [_net_id("둘"), {}, true, false], "남은 사람이 기계를 이어받는다")
	same(await see(2, "[main.machines['fight'].mirror, main.machines['fight'].duel, main.current != null]"), [false, false, true], "남은 사람은 그대로 기계 앞에 있다")
	same(await use_machine("fight"), true, "방 주인이 도전한다")
	check(await wait_free(), "방 주인과 겨룬다")
	same([fight.mirror, Net.rivals.fight], [true, Net.HOST_ID], "판정은 먼저 앉은 친구의 게임이 맡는다")
	var pressed := Engine.get_physics_frames()
	tap("left")
	await until(func() -> bool: return fight.fighters[1].act == "low", 1.0)
	check(Engine.get_physics_frames() - pressed <= 9, "도전한 사람의 기술도 바로 나간다(%d프레임)" % (Engine.get_physics_frames() - pressed))
	check(await until(func() -> bool: return fight.fighters[0].hp < FightTrial.HEALTH, 1.0), "방 주인이 때린다")
	await wait_free()
	await same_bouts("방 주인이 도전한 판")
	await quit_machine()
	await wait(0.3)
	same([Net.rivals, await see(2, "[main.machines['fight'].duel, main.machines['fight'].playing]")], [{}, [false, false]], "도전한 사람이 떠나면 혼자 하는 판을 기다린다")
	await ask(2, "quit_machine")
	await wait(0.3)
	check(main.player.position.y < 0.05 and not main.player._flung, "곁에서 기계를 떠나는 사람에게 부딪혀 날아가지 않는다(%s)" % main.player.position)
	await ask(2, "go", ["drawer"])

	# 방 주인이 하는 중에 친구가 도전했다가 연결이 끊긴다.
	same(await use_machine("fight"), true, "방 주인이 먼저 한다")
	same(await ask(1, "use_machine", ["fight"]), true, "친구가 방 주인에게 도전한다")
	check(await wait_free(), "친구와 겨룬다")
	await tap("left")
	await wait_free()
	await same_bouts("방 주인이 먼저 앉은 판")
	same(fight.fighters[1].hp, FightTrial.HEALTH - 15.0, "방 주인이 때렸다")
	await ask(1, "leave_room")
	await wait(0.5)
	same([Net.rivals, fight.duel, fight.playing, main.current == fight], [{}, false, false, true], "상대가 방에서 나가도 기계는 그대로다")
	same([await see(1, "Game.practicing"), await see(1, "Game.money")], [false, 77.0], "나간 친구는 자기 가게로 돌아간다")
	await _bring(1)
	# 이번에는 방 주인이 겨루다가 떠난다.
	await ask(1, "use_machine", ["fight"])
	await quit_machine()
	await wait(0.3)
	same([Net.occupants.get("fight"), fight.mirror, await see(1, "main.machines['fight'].mirror")], [_net_id("하나"), true, false], "방 주인이 떠나면 도전한 친구가 이어받는다")

	# 시험 도구로 옮겨 다니면 모두 함께 간다.
	main.hud.trials.place_asked.emit(6)
	check(await until(func() -> bool: return Game.level("shop") == 6 and main.machines.has("hoop"), 4.0), "방 주인이 우주로 옮긴다")
	await wait(1.0)
	same(Net.occupants, {}, "아무도 기계를 쓰지 않는다")
	for number in [1, 2]:
		same(await see(number, "[Game.practice_place, main.machines.has('hoop'), main.machines.has('fight')]"), [6, true, false], "친구도 함께 우주로 간다")
	main.hud.trials.dolls_asked.emit()
	await wait(1.0)
	same([await see(1, "Game.album_progress()"), await see(2, "Game.album_progress()")], [1.0, 1.0], "모은 인형도 함께 본다")
	main.hud.settings.title_requested.emit()
	check(await until(func() -> bool: return not Game.practicing and main.hud.title_open(), 4.0), "제목 화면으로 돌아간다")
	await wait(0.8)
	same([Net.role, await see(1, "main.hud.title_open()"), await see(2, "Game.practicing")], [Net.Role.ALONE, true, false], "방이 닫히고 친구도 돌아간다")


## 아무 키나 눌러 기술을 섞어 쓴다.
func keep_busy(seconds: float) -> void:
	for i in int(seconds / 0.25):
		await tap(["left", "right", "up"].pick_random())
		await wait(0.2)


## 사람이 누르는 만큼 짧게 누른다.
func tap(action: String) -> void:
	hold(action, 0.05)
	await wait(0.1)


func hold(action: String, seconds: float) -> void:
	Input.action_press(action)
	get_tree().create_timer(seconds).timeout.connect(func() -> void: Input.action_release(action))


func _check_leaving() -> void:
	check(await until(func() -> bool: return Net.people.size() == 3, 14.0), "갑자기 끊긴 친구가 사라진다")
	check(not Net.occupants.has("claw_2") and not main.machines.claw_2.mirror, "끊긴 친구의 기계를 이어받는다")
	same(Game.guests.values().filter(func(guest: Dictionary) -> bool: return guest.name == "셋")[0].coins, 7, "끊긴 친구의 크레딧이 남아 있다")
	# 나갔다가 다시 오면 크레딧과 가방이 그대로다.
	Game.levels["turtle"] = 0
	await ask(1, "set_game", ["coins", 21])
	Game.guests[Net._members[_net_id("하나")]].bag = [6, 2]
	await wait(0.7)
	await ask(1, "leave_room")
	await wait(0.3)
	same(Net.people.size(), 2, "나간 친구가 사라진다")
	same(await see(1, "Game.money"), 77.0, "내 가게로 돌아간다")
	same(await see(1, "Game.coins"), 33, "내 크레딧도 돌아온다")
	same(await see(1, "main.hud.title_open()"), true, "제목 화면으로 돌아간다")
	var record: Dictionary = JSON.parse_string(JSON.stringify(Game.to_dict()))
	Game._load_guests(record.guests)
	same(await ask(1, "enter", [room_address]), "", "다시 참가")
	same(await see(1, "Game.coins"), 21, "크레딧이 남아 있다")
	same(await see(1, "Game.bag"), [6, 2] as Array[int], "가방 속 인형도 남아 있다")
	# 목표
	Game.total_dolls = Data.GOAL - 1
	await ask(1, "pop_out", ["claw", 1])
	check(main.hud.ending.visible, "방 주인에게 엔딩이 나온다")
	same(await see(2, "main.hud.ending.visible"), true, "손님에게도 엔딩이 나온다")
	main.hud.close_windows()
	# 방 닫기
	await ask(2, "set_game", ["coins", 64])
	Net.close()
	same(Net.role, Net.Role.ALONE, "방을 닫는다")
	same(Game.players, 1, "다시 혼자")
	same(Game.guests.values().filter(func(guest: Dictionary) -> bool: return guest.name == "둘")[0].coins, 64, "닫기 직전의 크레딧도 받아 둔다")
	await wait(0.5)
	same(await see(2, "Net.is_online()"), false, "손님도 방에서 나온다")
	same(await see(1, "main.hud.title_open()"), true, "손님은 제목 화면으로 돌아간다")
	same(await ask(1, "saved_money"), 77.0, "손님의 저장은 끝까지 그대로다")
	same(Net.open_room(), "", "방을 다시 열 수 있다")
	# 손님으로 있다가 게임을 바로 끈다. 바꾼 설정만 내 저장에 남는다.
	Net.claim("claw")
	main.current = main.machines.claw
	same(await ask(1, "enter", [room_address]), "", "다시 연 방에 참가")
	same(await see(1, "Net.is_taken('claw')"), true, "들어오자마자 누가 기계를 쓰는지 안다")
	main.current = null
	tell(1, "quit_game", [0.25])
	_peers.erase(1)
	check(await until(func() -> bool: return Net.people.size() == 1, 5.0), "게임을 끄면 방에서 나간다")
	await wait(0.5)
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE % "room_friend1"))
	same(kept.money, 77.0, "게임을 꺼도 손님의 저장은 그대로다")
	same(kept.settings.music, 0.25, "바꾼 설정은 남는다")
	for suffix: String in ["", ".bak"]:
		DirAccess.remove_absolute(SAVE % "room_friend1" + suffix)
	DirAccess.remove_absolute("user://test_profile_room_friend1.json")


func _net_id(who: String) -> int:
	for id: int in Net.people:
		if Net.people[id].name == who:
			return id
	return 0
