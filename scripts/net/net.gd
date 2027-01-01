extends Node
## 함께하기(멀티 플레이)의 연결과, 방 주인과 손님이 주고받는 모든 내용을 맡는 오토로드(Net).
## 진짜 상태는 방 주인의 게임에 있다. 손님은 하고 싶은 일을 방 주인에게 부탁(ask_*)하고, 바뀐 상태를 받아 보여 준다.
## 스타와 업그레이드, 인형 수, 미션, 서랍장은 함께 쓰고, 지폐와 크레딧, 가방은 사람마다 따로 갖는다.

## 함께하는 사람이나 방의 상태가 바뀌었다.
signal room_changed
## 손님으로 들어왔다. data에는 방 주인의 가게가 담겨 있다.
signal entered(data: Dictionary)
## 손님으로 있던 방에서 나왔다. 스스로 나왔으면 reason이 비어 있다.
signal left(reason: String)
## 참가하지 못했다.
signal refused(reason: String)
signal person_came(person_name: String)
signal person_gone(person_name: String)
## 기계를 쓰겠다고 한 결과.
signal claimed(key: String, ok: bool)
## 나나 다른 사람이 업그레이드를 샀다.
signal bought(id: String, by: int)
## 내 캐릭터의 모습이 바뀌었다.
signal style_changed
## 함께하는 동안 뽑은 인형 수가 바뀌었다. crowned는 뽑기왕이 바뀌었는지 나타낸다.
signal score_changed(crowned: bool)
## 숨은 인형을 찾았다.
signal found(id: int, by: int, doll: int, fresh: bool, bagged: bool)

enum Role { ALONE, HOST, GUEST }

const MAX_PEOPLE := 4
const PORT := 24750
## 다른 프로그램이 쓰고 있으면 2씩 건너뛰며 찾아보는 횟수. 바로 다음 번호는 방 찾기에 쓴다.
const PORT_TRIES := 3
const SYNC_SECONDS := 0.05
const PERSONAL_SECONDS := 0.5
const JOIN_SECONDS := 6.0
## 헤어질 때 마지막 소식이 전해지기를 기다리는 시간(1/1000초).
const PART_MSEC := 600
const NAME_LENGTH := 8
const HOST_ID := 1
const LONG := 1000
## 두 사람이 마주 서서 겨룰 수 있는 기계.
const DUEL := "fight"

var role := Role.ALONE
var joining := false
## 함께하는 사람: 번호 → {"name", "color", "style", "won"}. 방 주인은 늘 1번이다.
var people := {}
## 기계를 쓰는 중인 사람: 기계 이름 → 번호.
var occupants := {}
## 그 사람에게 도전해 같은 기계에서 겨루는 사람: 기계 이름 → 번호.
var rivals := {}
var port := PORT
## 방을 열 때 처음 써 보는 번호와, 손님을 받는 네트워크 주소("*"는 전부). 검사할 때만 바꾼다.
var first_port := PORT
var bind_ip := "*"
## 사람과 기계를 화면에 보여 주는 곳.
var stage: Together
var lobby: Lobby
## 내 이름과 모습(Looks), 마지막으로 들어간 주소. id는 다시 왔을 때 나를 알아보게 하는 임의의 글자다.
var profile := {"id": "", "name": "", "address": "", "style": {}}
var profile_path := "user://profile.json"
## 방 주인에게 달라고 했지만 아직 받지 못한 인형 수.
var asked := 0
## 손님이 소품에서 스타를 마지막으로 받은 때: 번호 → 밀리초.
const TIP_MSEC := 400
var _tipped := {}

## 방 주인만 쓰는 값. 손님의 기록 이름과, 문을 두드린 뒤 들어오기를 기다리는 손님.
var _members := {}
var _waiting := {}
var _sent := {}
var _sync_wait := 0.0
var _buyer := HOST_ID
## 방을 닫거나 나가면서 마지막 소식을 주고받는 중인지.
var _parting := false
## 손님만 쓰는 값.
var _personal := 0
var _personal_wait := 0.0
var _join_wait := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_profile()
	people = {HOST_ID: _me()}
	lobby = Lobby.new()
	add_child(lobby)
	var api := multiplayer as SceneMultiplayer
	api.auth_callback = _on_auth
	api.auth_timeout = JOIN_SECONDS
	api.server_relay = false
	api.peer_authenticating.connect(_on_knock)
	api.peer_authentication_failed.connect(func(id: int) -> void:
		_waiting.erase(id)
		if joining:
			_give_up("방에 들어가지 못했어요."))
	multiplayer.peer_connected.connect(_on_arrived)
	multiplayer.peer_disconnected.connect(_on_gone)
	multiplayer.connection_failed.connect(func() -> void: _give_up("방을 찾지 못했어요. 주소를 확인해 주세요."))
	multiplayer.server_disconnected.connect(func() -> void: _leave("방 주인과 연결이 끊겼어요.", false))
	Game.upgraded.connect(func(id: String) -> void:
		# 손님의 화면에는 방 주인이 _bought로 알려 준다.
		if role != Role.GUEST:
			_tell(_bought, [id, _buyer])
			bought.emit(id, _buyer))
	Game.mission_done.connect(func(index: int, reward: float) -> void:
		if role == Role.HOST:
			_tell(_mission, [index, reward]))


func _process(delta: float) -> void:
	if joining:
		_join_wait -= delta
		if _join_wait <= 0.0:
			_give_up("방을 찾지 못했어요. 주소를 확인해 주세요.")
	elif role == Role.HOST:
		_sync_wait -= delta
		if _sync_wait <= 0.0:
			sync()
	elif role == Role.GUEST:
		_personal_wait -= delta
		if _personal_wait <= 0.0:
			send_personal()


func is_guest() -> bool:
	return role == Role.GUEST


func is_online() -> bool:
	return role != Role.ALONE


func my_id() -> int:
	return multiplayer.get_unique_id() if role == Role.GUEST else HOST_ID


func name_of(id: int) -> String:
	return people[id].name if people.has(id) else "친구"


func color_of(id: int) -> Color:
	return Avatar.COLORS[people[id].color if people.has(id) else 0]


func my_color() -> int:
	return people[my_id()].color if people.has(my_id()) else 0


## 함께하는 사람 가운데 가장 많이 뽑은 사람(뽑기왕). 아직 아무도 뽑지 않았거나 혼자면 0.
func champion() -> int:
	if people.size() < 2:
		return 0
	var best := 0
	for id: int in people:
		if people[id].won > (people[best].won if best else 0):
			best = id
	return best


func _set_score(id: int, won: int) -> void:
	if people.has(id):
		var before := champion()
		people[id].won = won
		score_changed.emit(champion() != before)


## 다른 사람이 쓰고 있는 기계인지 알려 준다.
func is_taken(key: String) -> bool:
	return occupants.has(key) and occupants[key] != my_id()


## 다른 사람이 혼자 쓰고 있어 도전할 수 있는 기계인지 알려 준다.
func can_challenge(key: String) -> bool:
	return key == DUEL and is_taken(key) and not rivals.has(key)


## 이 기계를 내 게임에서 직접 움직이는지. 아무도 쓰지 않는 기계는 방 주인이 움직인다.
func runs(key: String) -> bool:
	return occupants.get(key, HOST_ID) == my_id()


# ------------------------------------------------------------------ 이름과 주소
func load_profile() -> void:
	profile = {"id": "", "name": "", "address": "", "style": {}}
	if FileAccess.file_exists(profile_path):
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(profile_path)) == OK and json.data is Dictionary:
			for key: String in ["id", "name", "address"]:
				profile[key] = str(json.data.get(key, "")).left(64)
			if json.data.get("style") is Dictionary:
				profile.style = Looks.clean(json.data.style)
	if profile.style.is_empty():
		profile.style = Looks.newcomer()
	profile.name = clean_name(profile.name)
	if profile.id.is_empty():
		profile.id = Crypto.new().generate_random_bytes(8).hex_encode()
		profile.name = clean_name(Data.PLAIN_DOLLS.pick_random().name)


func save_profile() -> void:
	var file := FileAccess.open(profile_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(profile))


func _me() -> Dictionary:
	return {"name": profile.name, "color": 0, "style": profile.style, "won": 0}


## 내 모습을 바꾼다. 함께하는 중이면 모두에게 알린다.
func set_style(style: Dictionary) -> void:
	profile.style = Looks.clean(style)
	if role == Role.GUEST:
		_restyle.rpc_id(HOST_ID, profile.style)
	else:
		_change_style(HOST_ID, profile.style)
	style_changed.emit()


func _change_style(id: int, style: Dictionary) -> void:
	if people.has(id):
		people[id].style = style
		_people_changed()


## 방에 들어가 있지 않을 때만 바꿀 수 있다.
func set_my_name(text: String) -> void:
	if role == Role.ALONE:
		profile.name = clean_name(text)
		people[HOST_ID].name = profile.name


static func clean_name(text: String) -> String:
	var plain := ""
	for letter in text.strip_edges().left(NAME_LENGTH * 2):
		if letter.unicode_at(0) >= 32:
			plain += letter
	plain = plain.left(NAME_LENGTH).strip_edges()
	return plain if plain else "친구"


static func version() -> String:
	return ProjectSettings.get_setting("application/config/version")


# ------------------------------------------------------------------ 방 열기, 참가하기
## 방을 연다. 실패하면 까닭을, 성공하면 빈 글을 돌려준다.
func open_room() -> String:
	if role != Role.ALONE or joining:
		return "이미 함께하고 있어요."
	for i in PORT_TRIES:
		var peer := ENetMultiplayerPeer.new()
		peer.set_bind_ip(bind_ip)
		# 자리가 다 찼을 때도 까닭을 알려 줄 수 있게 연결은 조금 더 받는다.
		if peer.create_server(first_port + i * 2, MAX_PEOPLE + 1) == OK:
			port = first_port + i * 2
			multiplayer.multiplayer_peer = peer
			role = Role.HOST
			save_profile()
			_sent.clear()
			lobby.answer(port)
			_people_changed()
			return ""
	return "방을 열지 못했어요. 게임을 껐다 켜고 다시 해 보세요."


## 주소는 "192.168.0.5"나 "192.168.0.5:24752"처럼 적는다.
func join(address: String) -> void:
	if role != Role.ALONE or joining:
		return
	var place := address.strip_edges()
	var number := PORT
	# IPv6 주소에는 쌍점이 여러 개 들어간다.
	if place.count(":") == 1 and place.get_slice(":", 1).is_valid_int():
		number = int(place.get_slice(":", 1))
		place = place.get_slice(":", 0)
	var peer := ENetMultiplayerPeer.new()
	if place.is_empty() or number < 1 or number > 65535 or peer.create_client(place, number) != OK:
		refused.emit("주소를 확인해 주세요.")
		return
	profile.address = address.strip_edges()
	save_profile()
	joining = true
	_join_wait = JOIN_SECONDS
	multiplayer.multiplayer_peer = peer
	room_changed.emit()


func cancel_join() -> void:
	if joining:
		_give_up("")


func _give_up(reason: String) -> void:
	if not joining:
		return
	joining = false
	_hang_up()
	room_changed.emit()
	refused.emit(reason)


## 방을 닫거나 방에서 나간다.
func close() -> void:
	cancel_join()
	if role == Role.HOST:
		# 손님이 쓰던 기계와 지갑을 돌려받을 때까지 잠깐 기다린다.
		multiplayer.multiplayer_peer.refuse_new_connections = true
		_tell(_closing, [])
		_parting = true
		_wait_for(func() -> bool: return _members.is_empty())
		for id: int in _members.keys():
			_forget(id)
		lobby.stop()
		_hang_up()
		_parting = false
		role = Role.ALONE
		_people_changed()
	elif role == Role.GUEST:
		_leave("")


func _leave(reason: String, reachable := true) -> void:
	if role != Role.GUEST or _parting:
		return
	if reachable:
		# 바로 끊으면 마지막에 보낸 것이 버려지므로, 방 주인이 다 받고 끊어 줄 때까지 잠깐 기다린다.
		if stage:
			stage.release_all()
		send_personal()
		_bye.rpc_id(HOST_ID)
		_parting = true
		_wait_for(func() -> bool: return multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED)
		_parting = false
	_hang_up()
	role = Role.ALONE
	people = {HOST_ID: _me()}
	occupants.clear()
	rivals.clear()
	asked = 0
	left.emit(reason)
	room_changed.emit()


func _wait_for(done: Callable) -> void:
	var limit := Time.get_ticks_msec() + PART_MSEC
	while not done.call() and Time.get_ticks_msec() < limit:
		(multiplayer as SceneMultiplayer).poll()
		OS.delay_msec(3)


func _hang_up() -> void:
	var peer := multiplayer.multiplayer_peer
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if peer:
		peer.close()


# ------------------------------------------------------------------ 문 두드리기
func _on_knock(id: int) -> void:
	if joining:
		var hello := {"game": "grip-grow", "version": version(), "id": profile.id, "name": profile.name, "style": profile.style}
		(multiplayer as SceneMultiplayer).send_auth(id, JSON.stringify(hello).to_utf8_buffer())


func _on_auth(id: int, data: PackedByteArray) -> void:
	var api := multiplayer as SceneMultiplayer
	var json := JSON.new()
	var ok := data.size() < LONG and json.parse(data.get_string_from_utf8()) == OK and json.data is Dictionary
	if joining:
		var why: String = str(json.data.get("why", "")) if ok else "방에 들어가지 못했어요."
		if why.is_empty():
			api.complete_auth(id)
		else:
			_give_up.call_deferred(why)
		return
	if role != Role.HOST or _waiting.has(id) or people.has(id):
		return
	var reason := _refusal(json.data) if ok else "알 수 없는 손님이에요."
	api.send_auth(id, JSON.stringify({"why": reason}).to_utf8_buffer())
	if reason:
		# 까닭이 전해질 시간을 준 뒤 연결을 끊는다.
		get_tree().create_timer(1.0).timeout.connect(func() -> void:
			if role == Role.HOST and api.get_authenticating_peers().has(id):
				api.disconnect_peer(id))
		return
	_waiting[id] = {"id": _guest_id(str(json.data.get("id", "")).left(32)), "name": clean_name(str(json.data.get("name", ""))), "style": Looks.clean(json.data.get("style"))}
	api.complete_auth(id)


func _refusal(hello: Dictionary) -> String:
	if hello.get("game") != "grip-grow":
		return "알 수 없는 손님이에요."
	if hello.get("version") != version():
		return "게임 버전이 서로 달라요. 방 주인은 %s 버전이에요." % version()
	if people.size() + _waiting.size() >= MAX_PEOPLE:
		return "방이 가득 찼어요. 최대 %d명까지 함께할 수 있어요." % MAX_PEOPLE
	return ""


## 한 컴퓨터에서 게임을 여러 개 켜면 같은 id로 들어오므로 뒤에 번호를 붙여 구분한다.
func _guest_id(id: String) -> String:
	var used := _members.values() + _waiting.values().map(func(guest: Dictionary) -> String: return guest.id)
	var unique := id
	var count := 2
	while used.has(unique):
		unique = "%s-%d" % [id, count]
		count += 1
	return unique


func _on_arrived(id: int) -> void:
	if role != Role.HOST or not _waiting.has(id):
		return
	var info: Dictionary = _waiting[id]
	_waiting.erase(id)
	_members[id] = info.id
	Game.guest(info.id).name = info.name
	var color := 0
	while people.values().any(func(person: Dictionary) -> bool: return person.color == color):
		color += 1
	people[id] = {"name": info.name, "color": color, "style": info.style, "won": 0}
	var line := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id)
	if line:
		line.set_timeout(32, 5000, 12000)
	_people_changed()
	_invite(id)
	person_came.emit(info.name)


## 손님에게 가게를 통째로 보여 준다.
func _invite(id: int) -> void:
	# 기계의 상태는 저장할 때처럼 한곳에 모아 보낸다.
	Game.saving.emit()
	var shop := Game.to_dict()
	for key: String in ["settings", "guests", "learned"]:
		shop.erase(key)
	shop.merge(Game.guest(_members[id]), true)
	if Game.practicing:
		shop.practice = Game.practice_place
	_welcome.rpc_id(id, {"game": shop, "people": people, "occupants": occupants, "rivals": rivals})


## 시험 도구로 한꺼번에 바꾼 곳으로 모두를 다시 부른다. 바뀐 것을 하나씩 알리면 손님의 화면에 소식이 쏟아진다.
func invite_again() -> void:
	for id: int in _members:
		_invite(id)


func _on_gone(id: int) -> void:
	_waiting.erase(id)
	if role != Role.HOST or not _members.has(id):
		return
	var who := name_of(id)
	_forget(id)
	_people_changed()
	person_gone.emit(who)


## 떠난 손님이 쓰던 기계를 방 주인이 이어받는다.
func _forget(id: int) -> void:
	for key: String in rivals.keys():
		if rivals[key] == id:
			rivals.erase(key)
	for key: String in occupants.keys():
		if occupants[key] == id:
			_pass_on(key, {})
	_members.erase(id)
	people.erase(id)
	Game.forget_tries(id)
	_occupants_changed()


## 기계를 쓰던 사람이 떠났다. 겨루던 사람이 있으면 그 사람이, 없으면 방 주인이 이어받는다.
func _pass_on(key: String, state: Dictionary) -> void:
	occupants.erase(key)
	var next: int = rivals.get(key, HOST_ID)
	if rivals.erase(key):
		occupants[key] = next
	if stage and next == HOST_ID:
		stage.take_over(key, state)
	elif stage:
		stage.hand_over(key)
		_promoted.rpc_id(next, key)


func _people_changed() -> void:
	Game.players = people.size()
	if role == Role.HOST:
		_tell(_people, [people])
	room_changed.emit()


func _occupants_changed() -> void:
	if role == Role.HOST:
		_tell(_occupied, [occupants, rivals])


## 들어온 모든 손님에게 보낸다. 바뀐 상태를 먼저 보내서 소식과 숫자가 어긋나지 않게 한다.
func _tell(call: Callable, values: Array) -> void:
	if role != Role.HOST or _members.is_empty() or _parting:
		return
	sync()
	for id: int in _members:
		callv("rpc_id", [id, call.get_method()] + values)


# ------------------------------------------------------------------ 공유하는 상태
## 지난번에 보낸 뒤로 바뀐 것만 보낸다.
func sync() -> void:
	_sync_wait = SYNC_SECONDS
	if role != Role.HOST or _members.is_empty() or _parting:
		return
	var all := Game.shared()
	var news := {}
	for key: String in all:
		var mark := hash(all[key])
		if _sent.get(key) != mark:
			_sent[key] = mark
			news[key] = all[key]
	if news.is_empty():
		return
	for id: int in _members:
		_shared.rpc_id(id, news)


func send_personal() -> void:
	_personal_wait = PERSONAL_SECONDS
	if role != Role.GUEST or not Game.visiting:
		return
	var mine := Game.personal()
	var mark := hash(mine)
	if mark != _personal:
		_personal = mark
		_keep.rpc_id(HOST_ID, mine)


# ------------------------------------------------------------------ 하고 싶은 일
func ask_buy(id: String) -> void:
	_buy.rpc_id(HOST_ID, id, Game.level(id))


func ask_cell(index: int, field: String, value: int) -> void:
	_cell.rpc_id(HOST_ID, index, field, value)


## 기계 앞에 나온 인형을 달라고 한다.
func ask_doll(key: String) -> void:
	asked += 1
	_take.rpc_id(HOST_ID, key)


func ask_sell(doll: int, from: Vector3, hurry: float) -> void:
	_sell.rpc_id(HOST_ID, doll, from, hurry)


## 기계를 쓰겠다고 한다. 결과는 claimed로 알려 준다.
func claim(key: String) -> void:
	if role == Role.GUEST:
		if stage and stage.is_mine(key):
			claimed.emit(key, true)
		else:
			_claim.rpc_id(HOST_ID, key)
		return
	if is_taken(key):
		claimed.emit(key, _challenge(key, HOST_ID))
		_occupants_changed()
		return
	if not occupants.has(key):
		occupants[key] = HOST_ID
		_occupants_changed()
	claimed.emit(key, true)


## 혼자 겨루던 사람의 상대로 세운다. 세울 수 없으면 false.
func _challenge(key: String, id: int) -> bool:
	if key != DUEL or rivals.has(key) or occupants[key] == id:
		return false
	rivals[key] = id
	return true


## 다 쓴 기계를 내놓는다. state는 손님이 방 주인에게 넘기는 기계의 상태다.
func release(key: String, state: Dictionary) -> void:
	if role == Role.GUEST:
		(rivals if rivals.get(key) == my_id() else occupants).erase(key)
		_release.rpc_id(HOST_ID, key, state)
		return
	if rivals.get(key) == HOST_ID:
		rivals.erase(key)
	elif rivals.has(key):
		_pass_on(key, {})
	else:
		occupants.erase(key)
	_occupants_changed()


## 기계에서 인형이 나왔다. 스타와 인형 수는 방 주인이 센다. 점원은 방 주인의 게임에서만 뽑는다.
func win(key: String, doll: int, by_clerk := false) -> void:
	if role == Role.GUEST:
		_win.rpc_id(HOST_ID, key, doll)
	else:
		_count_win(key, doll, 0 if by_clerk else HOST_ID)


## 행운의 기계에서는 여러 개로 센다. 점원(by가 0)이 뽑은 인형은 피버 타임의 불빛을 채우지 않는다.
func _count_win(key: String, doll: int, by: int) -> void:
	var copies := Game.doll_copies(key if by > 0 else "")
	var fresh := Game.collected[doll] == 0
	for i in copies:
		Game.win_doll(doll)
		Game.add_to_tray(key, doll)
	if by > 0 and people.size() > 1:
		_tell(_score, [by, int(people[by].won) + copies])
		_set_score(by, int(people[by].won) + copies)
	_tell(_won, [key, doll, by, fresh])
	if by > 0:
		Game.warm_up()
	if by != HOST_ID and stage:
		stage.show_win(key, doll, by, fresh)


## 사람이 기계로 솜씨를 보였다. value가 0 이상이면 이어서 해낸 횟수, 아니면 한 번 더 해낸 것이다.
func trick(type: String, value := -1) -> void:
	if role == Role.GUEST:
		_trick.rpc_id(HOST_ID, type, value)
	else:
		_count_trick(type, value, HOST_ID)


func _count_trick(type: String, value: int, by: int) -> void:
	if value < 0:
		Game.progress_missions([type], 1.0)
	else:
		Game.reach_mission(type, value, by)


## reward는 팔면서 마친 미션의 보상이다.
func tell_sale(doll: int, from: Vector3, price: float, reward: float, hurry: float, by: int, wanted: bool) -> void:
	_tell(_sold, [doll, from, price, reward, hurry, by, wanted])


## 숨은 인형을 찾았다.
func find(id: int) -> void:
	if role == Role.GUEST:
		_find.rpc_id(HOST_ID, id)
	else:
		_catch_hider(id, HOST_ID)


## 찾은 사람의 가방에 넣고, 가방이 꽉 찼으면 인형 뽑기 앞에 놓는다.
func _catch_hider(id: int, by: int) -> void:
	var fresh := not Game.hider.is_empty() and Game.collected[int(Game.hider.doll)] == 0
	var doll := Game.find_hider(id)
	if doll < 0:
		return
	var bagged := _hand_doll(doll, by)
	_tell(_found, [id, by, doll, fresh, bagged])
	found.emit(id, by, doll, fresh, bagged)


## 인형을 가방에 넣어 준다. 가방이 꽉 찼으면 인형 뽑기 앞에 놓고 false.
func _hand_doll(doll: int, by: int) -> bool:
	if by == HOST_ID and Game.take_to_bag(doll):
		return true
	if by != HOST_ID and _record(by).bag.size() < Game.bag_size():
		_record(by).bag.append(doll)
		return true
	Game.add_to_tray("claw", doll)
	return false


## 거북이 직원의 위치를 손님들에게 알린다.
func send_turtle(place: Vector2, yaw: float) -> void:
	if role == Role.HOST:
		for id: int in _members:
			_turtle.rpc_id(id, place, yaw)


## 크레딧을 던졌다. 날아가는 모습은 저마다의 화면에서 그린다.
func throw_credit(from: Vector3, speed: Vector3) -> void:
	if role == Role.GUEST:
		_throw.rpc_id(HOST_ID, from, speed)
	elif role == Role.HOST:
		_tell(_thrown, [HOST_ID, from, speed])


## 내가 던진 크레딧에 누가 맞았다. what은 맞은 것의 이름(사람은 번호), line은 맞은 쪽이 할 말의 번호다.
func hit(what: String, line: int) -> void:
	if role == Role.GUEST:
		_hit.rpc_id(HOST_ID, what, line)
	else:
		_pass_hit(what, line, HOST_ID)


func _pass_hit(what: String, line: int, by: int) -> void:
	if what == "water" and stage:
		line = stage.count_drop()
	_tell(_struck, [what, line, by])
	if stage:
		stage.show_hit(what, line, by)


func send_pose(place: Vector3, yaw: float, working: bool) -> void:
	if role == Role.GUEST:
		_pose.rpc_id(HOST_ID, place, yaw, working)
	elif role == Role.HOST:
		for id: int in _members:
			_friend_pose.rpc_id(id, HOST_ID, place, yaw, working)


func send_look(look: Dictionary) -> void:
	if role == Role.GUEST:
		_look.rpc_id(HOST_ID, look)
	elif role == Role.HOST:
		_tell(_friend_look, [HOST_ID, look])


## 기계를 맡은 점원을 응원한다. 기계는 방 주인의 게임에서 움직인다.
func cheer(key: String) -> void:
	if role == Role.GUEST:
		_cheer.rpc_id(HOST_ID, key)
	else:
		_pass_cheer(key)


func _pass_cheer(key: String) -> void:
	_tell(_cheered, [key])
	if stage:
		stage.show_cheer(key)


## 함께하는 사람을 톡 건드려 인사한다.
func wave(to: int) -> void:
	if role == Role.GUEST:
		_wave.rpc_id(HOST_ID, to)
	elif role == Role.HOST:
		_pass_wave(HOST_ID, to)


func _pass_wave(from: int, to: int) -> void:
	_tell(_waved, [from, to])
	if stage:
		stage.show_wave(from, to)


## 세게 달려가 다른 사람과 부딪쳤다. push는 상대가 날아가는 속도다.
func bump(to: int, push: Vector3) -> void:
	if role == Role.GUEST:
		_bump.rpc_id(HOST_ID, to, push)
	elif role == Role.HOST:
		_pass_bump(HOST_ID, to, push)


func _pass_bump(from: int, to: int, push: Vector3) -> void:
	_tell(_bumped, [from, to, push])
	if stage:
		stage.show_bump(from, to, push)


## 소품에서 나온 스타를 받는다. 금액은 방 주인이 정한다.
func tip() -> void:
	if role == Role.GUEST:
		_tip.rpc_id(HOST_ID)
	else:
		Game.take_tip()


func send_machine(key: String, data: PackedByteArray) -> void:
	if role == Role.GUEST:
		_machine.rpc_id(HOST_ID, key, data)
	else:
		_pass_machine(key, data, HOST_ID)


func _pass_machine(key: String, data: PackedByteArray, from: int) -> void:
	for id: int in _members:
		if id != from:
			_friend_machine.rpc_id(id, key, data)


## 겨루는 기계에서 프레임마다 있었던 일이나 도전한 사람이 누른 키를, 빠짐없이 차례대로 보낸다.
func send_feed(key: String, data: PackedByteArray) -> void:
	if role == Role.GUEST:
		_feed.rpc_id(HOST_ID, key, data)
	else:
		_pass_feed(key, data, HOST_ID)


## 기계를 쓰는 사람의 소식은 모두에게, 도전한 사람의 소식은 기계를 쓰는 사람에게만 전한다.
func _pass_feed(key: String, data: PackedByteArray, from: int) -> void:
	var to := people.keys() if occupants.get(key) == from else [occupants[key]] if rivals.get(key) == from else []
	for id: int in to:
		if id == from:
			continue
		if id != HOST_ID:
			_friend_feed.rpc_id(id, key, data)
		elif stage:
			stage.show_feed(key, data)


## 가게를 새로 만들면 기계도 모두 새것이 되므로 아무도 쓰지 않는 상태로 되돌린다.
## 손님은 내가 쓰던 기계만 내놓는다. 나머지는 방 주인이 알려 준다.
func forget_machines() -> void:
	asked = 0
	if role == Role.GUEST:
		for key: String in occupants.keys() + rivals.keys():
			if my_id() in [occupants.get(key), rivals.get(key)]:
				release(key, {})
		return
	occupants.clear()
	rivals.clear()
	_occupants_changed()


## 가게를 새로 만든 뒤 모든 기계의 모습을 다시 달라고 한다.
func ask_machines() -> void:
	if role == Role.GUEST:
		_want_machines.rpc_id(HOST_ID)


# ------------------------------------------------------------------ 손님이 방 주인에게
func _asker() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if role == Role.HOST and _members.has(id) else 0


func _record(id: int) -> Dictionary:
	return Game.guest(_members[id])


static func _is_doll(doll: int) -> bool:
	return doll >= 0 and doll < Data.GIFT


## 가게 안의 위치로 바꾼다.
static func _inside(at: Vector3) -> Vector3:
	var room := Shop.bounds(Game.level("shop"))
	return at.clamp(Vector3(room.position.x, 0, room.position.y), Vector3(room.end.x, Shop.SKY, room.end.y)) if at.is_finite() else Vector3.ZERO


@rpc("any_peer", "call_remote", "reliable")
func _keep(news: Dictionary) -> void:
	var id := _asker()
	if id:
		Game.update_guest(_record(id), news)


## 손님이 나가겠다고 했다. 앞서 보낸 것은 이미 다 받았으므로 연결을 끊어도 된다.
@rpc("any_peer", "call_remote", "reliable")
func _bye() -> void:
	var id := _asker()
	if id:
		_on_gone(id)
		(multiplayer as SceneMultiplayer).disconnect_peer(id)


@rpc("any_peer", "call_remote", "reliable")
func _buy(upgrade: String, level: int) -> void:
	var id := _asker()
	# 두 사람이 동시에 사도 한 단계만 사지게 본 단계가 그대로일 때만 산다.
	if id == 0 or not Game.levels.has(upgrade) or Game.level(upgrade) != level:
		return
	_buyer = id
	Game.buy(upgrade)
	_buyer = HOST_ID


@rpc("any_peer", "call_remote", "reliable")
func _cell(index: int, field: String, value: int) -> void:
	if _asker() == 0:
		return
	if field.is_empty() and index >= 0 and index < Game.DRAWER_CELLS:
		Game.clear_cell(index)
	elif Game.is_cell_value(index, field, value):
		Game.set_cell(index, field, value)


@rpc("any_peer", "call_remote", "reliable")
func _take(key: String) -> void:
	var id := _asker()
	if id == 0:
		return
	var bag: Array = _record(id).bag
	var doll := -1
	if bag.size() < Game.bag_size() and Game.trays.has(key) and key != Turtle.TRAY:
		doll = Game.take_from_tray(key)
	if doll >= 0:
		bag.append(doll)
		sync()
	_given.rpc_id(id, key, doll)


@rpc("any_peer", "call_remote", "reliable")
func _sell(doll: int, from: Vector3, hurry: float) -> void:
	var id := _asker()
	if id == 0:
		return
	var bag: Array = _record(id).bag
	var place := bag.rfind(doll)
	if place < 0:
		return
	bag.remove_at(place)
	from = _inside(from)
	hurry = clampf(hurry, 0.0, 1.0) if is_finite(hurry) else 0.0
	var wanted := Game.is_wanted(doll)
	var price := Game.sell(doll)
	if stage:
		stage.show_sale(doll, from, price, Game.sale_reward, hurry, id, wanted)
	tell_sale(doll, from, price, Game.sale_reward, hurry, id, wanted)


@rpc("any_peer", "call_remote", "reliable")
func _find(hider: int) -> void:
	var id := _asker()
	if id:
		_catch_hider(hider, id)


@rpc("any_peer", "call_remote", "reliable")
func _win(key: String, doll: int) -> void:
	var id := _asker()
	if id and _is_doll(doll) and stage and stage.has_machine(key):
		_count_win(key, doll, id)


@rpc("any_peer", "call_remote", "reliable")
func _trick(type: String, value: int) -> void:
	var id := _asker()
	if id and (type == "gift" or Game.TRICKS.values().any(func(tricks: Array) -> bool: return tricks.any(func(trick: Array) -> bool: return trick[0] == type))):
		_count_trick(type, mini(value, 100), id)


@rpc("any_peer", "call_remote", "reliable")
func _claim(key: String) -> void:
	var id := _asker()
	if id == 0:
		return
	if occupants.has(key) and _challenge(key, id):
		# 누가 겨루는지 모두에게 알리기 전에 먼저 알려야, 그 소식을 들었을 때 이미 기계 앞에 있다.
		_faced.rpc_id(id, key)
		_occupants_changed()
		return
	if occupants.has(key) or stage == null or not stage.has_machine(key):
		_claimed.rpc_id(id, key, false, {})
		return
	occupants[key] = id
	_claimed.rpc_id(id, key, true, stage.hand_over(key))
	_occupants_changed()


@rpc("any_peer", "call_remote", "reliable")
func _release(key: String, state: Dictionary) -> void:
	var id := _asker()
	if id == 0 or not id in [occupants.get(key), rivals.get(key)]:
		return
	if rivals.get(key) == id:
		rivals.erase(key)
	else:
		_pass_on(key, state if _is_plain(state, 0) else {})
	_occupants_changed()


## 숫자와 글자, 그것을 담은 목록으로만 이루어졌는지 확인한다.
static func _is_plain(value: Variant, depth: int) -> bool:
	if value is int or value is bool or (value is String and value.length() < 20):
		return true
	if value is float:
		return is_finite(value)
	if depth > 2:
		return false
	if value is Array:
		return value.size() <= Machine.SLOTS and value.all(func(item: Variant) -> bool: return _is_plain(item, depth + 1))
	if value is Dictionary:
		return value.size() <= 16 and value.keys().all(func(key: Variant) -> bool: return key is String and _is_plain(value[key], depth + 1))
	return false


@rpc("any_peer", "call_remote", "reliable")
func _want_machines() -> void:
	if _asker() and stage:
		stage.send_everything()


@rpc("any_peer", "call_remote", "reliable")
func _look(look: Dictionary) -> void:
	var id := _asker()
	if id == 0 or not _is_plain(look, 0):
		return
	if stage:
		stage.show_look(id, look)
	for other: int in _members:
		if other != id:
			_friend_look.rpc_id(other, id, look)


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _pose(place: Vector3, yaw: float, working: bool) -> void:
	var id := _asker()
	if id == 0 or not place.is_finite() or not is_finite(yaw):
		return
	place = _inside(place)
	if stage:
		stage.show_pose(id, place, yaw, working)
	for other: int in _members:
		if other != id:
			_friend_pose.rpc_id(other, id, place, yaw, working)


@rpc("any_peer", "call_remote", "unreliable_ordered", 2)
func _machine(key: String, data: PackedByteArray) -> void:
	var id := _asker()
	if id == 0 or occupants.get(key) != id or data.size() > 4096:
		return
	if stage:
		stage.show_machine(key, data)
	_pass_machine(key, data, id)


@rpc("any_peer", "call_remote", "reliable")
func _feed(key: String, data: PackedByteArray) -> void:
	var id := _asker()
	if id and data.size() == 1:
		_pass_feed(key, data, id)


# ------------------------------------------------------------------ 방 주인이 손님에게
@rpc("authority", "call_remote", "reliable")
func _welcome(data: Dictionary) -> void:
	if not joining and role != Role.GUEST:
		return
	joining = false
	role = Role.GUEST
	people = data.people
	occupants = data.occupants
	rivals = data.rivals
	asked = 0
	_personal = 0
	var line := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(HOST_ID)
	if line:
		line.set_timeout(32, 5000, 12000)
	entered.emit(data)
	room_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _closing() -> void:
	_leave.call_deferred("방 주인이 방을 닫았어요.")


@rpc("authority", "call_remote", "reliable")
func _people(list: Dictionary) -> void:
	if role != Role.GUEST:
		return
	var before := people
	people = list
	Game.players = people.size()
	for id: int in people:
		if not before.has(id):
			person_came.emit(people[id].name)
	for id: int in before:
		if not people.has(id):
			person_gone.emit(before[id].name)
	room_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _occupied(list: Dictionary, others: Dictionary) -> void:
	if role == Role.GUEST:
		occupants = list
		rivals = others


@rpc("authority", "call_remote", "reliable")
func _shared(news: Dictionary) -> void:
	if role == Role.GUEST and Game.visiting:
		Game.apply_shared(news)


@rpc("authority", "call_remote", "reliable")
func _bought(id: String, by: int) -> void:
	if role == Role.GUEST:
		bought.emit(id, by)


@rpc("authority", "call_remote", "reliable")
func _mission(index: int, reward: float) -> void:
	if role == Role.GUEST:
		Game.mission_done.emit(index, reward)


@rpc("authority", "call_remote", "reliable")
func _given(key: String, doll: int) -> void:
	asked = maxi(0, asked - 1)
	if role != Role.GUEST or doll < 0:
		return
	Game.bag.append(doll)
	Game.bag_changed.emit()
	if stage:
		stage.show_given(key, doll)


@rpc("authority", "call_remote", "reliable")
func _claimed(key: String, ok: bool, state: Dictionary) -> void:
	if role != Role.GUEST:
		return
	if ok:
		occupants[key] = my_id()
		if stage:
			stage.take_over(key, state)
	claimed.emit(key, ok)


## 기계를 쓰던 사람의 상대가 되었다.
@rpc("authority", "call_remote", "reliable")
func _faced(key: String) -> void:
	if role == Role.GUEST:
		rivals[key] = my_id()
		claimed.emit(key, true)


## 겨루던 상대가 떠나 내가 기계를 이어받는다. 나도 막 떠났으면 방 주인이 곧 돌려받는다.
@rpc("authority", "call_remote", "reliable")
func _promoted(key: String) -> void:
	if role == Role.GUEST and rivals.get(key) == my_id():
		rivals.erase(key)
		occupants[key] = my_id()
		if stage:
			stage.take_over(key, {})


@rpc("authority", "call_remote", "reliable")
func _score(id: int, won: int) -> void:
	if role == Role.GUEST:
		_set_score(id, won)


@rpc("authority", "call_remote", "reliable")
func _won(key: String, doll: int, by: int, fresh: bool) -> void:
	if role == Role.GUEST and by != my_id() and stage:
		stage.show_win(key, doll, by, fresh)


@rpc("authority", "call_remote", "reliable")
func _sold(doll: int, from: Vector3, price: float, reward: float, hurry: float, by: int, wanted: bool) -> void:
	if role == Role.GUEST and stage:
		stage.show_sale(doll, from, price, reward, hurry, by, wanted)


@rpc("authority", "call_remote", "reliable")
func _found(id: int, by: int, doll: int, fresh: bool, bagged: bool) -> void:
	if role != Role.GUEST:
		return
	if bagged and by == my_id():
		Game.bag.append(doll)
		Game.bag_changed.emit()
	found.emit(id, by, doll, fresh, bagged)


@rpc("authority", "call_remote", "unreliable_ordered", 3)
func _turtle(place: Vector2, yaw: float) -> void:
	if role == Role.GUEST and stage:
		stage.show_turtle(place, yaw)


@rpc("any_peer", "call_remote", "reliable")
func _restyle(style: Dictionary) -> void:
	var id := _asker()
	if id:
		_change_style(id, Looks.clean(style))


@rpc("any_peer", "call_remote", "reliable")
func _throw(from: Vector3, speed: Vector3) -> void:
	var id := _asker()
	if id == 0 or not from.is_finite() or not speed.is_finite():
		return
	from = _inside(from)
	speed = speed.limit_length(ThrownCredit.SPEED * 2.0)
	if stage:
		stage.show_throw(from, speed)
	_tell(_thrown, [id, from, speed])


@rpc("authority", "call_remote", "reliable")
func _thrown(by: int, from: Vector3, speed: Vector3) -> void:
	if role == Role.GUEST and by != my_id() and stage:
		stage.show_throw(from, speed)


@rpc("any_peer", "call_remote", "reliable")
func _hit(what: String, line: int) -> void:
	var id := _asker()
	if id and what.length() < 20:
		_pass_hit(what, absi(line) % 1000, id)


@rpc("authority", "call_remote", "reliable")
func _struck(what: String, line: int, by: int) -> void:
	if role == Role.GUEST and stage:
		stage.show_hit(what, line, by)


@rpc("any_peer", "call_remote", "reliable")
func _cheer(key: String) -> void:
	if _asker() and stage and stage.has_clerk(key):
		_pass_cheer(key)


@rpc("authority", "call_remote", "reliable")
func _cheered(key: String) -> void:
	if role == Role.GUEST and stage:
		stage.show_cheer(key)


@rpc("any_peer", "call_remote", "reliable")
func _wave(to: int) -> void:
	var id := _asker()
	if id and people.has(to) and to != id:
		_pass_wave(id, to)


@rpc("authority", "call_remote", "reliable")
func _waved(from: int, to: int) -> void:
	if role == Role.GUEST and stage:
		stage.show_wave(from, to)


@rpc("any_peer", "call_remote", "reliable")
func _bump(to: int, push: Vector3) -> void:
	var id := _asker()
	if id and people.has(to) and to != id and push.is_finite():
		_pass_bump(id, to, push.limit_length(Player.FARTHEST_PUSH))


@rpc("authority", "call_remote", "reliable")
func _bumped(from: int, to: int, push: Vector3) -> void:
	if role == Role.GUEST and stage:
		stage.show_bump(from, to, push)


@rpc("any_peer", "call_remote", "reliable")
func _tip() -> void:
	var id := _asker()
	# 소품은 한참 쉬어야 다시 스타를 내므로, 이보다 자주 오는 부탁은 받지 않는다.
	if id and Time.get_ticks_msec() - _tipped.get(id, -TIP_MSEC) >= TIP_MSEC:
		_tipped[id] = Time.get_ticks_msec()
		Game.take_tip()


@rpc("authority", "call_remote", "reliable")
func _friend_look(id: int, look: Dictionary) -> void:
	if role == Role.GUEST and stage:
		stage.show_look(id, look)


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _friend_pose(id: int, place: Vector3, yaw: float, working: bool) -> void:
	if role == Role.GUEST and stage:
		stage.show_pose(id, place, yaw, working)


@rpc("authority", "call_remote", "unreliable_ordered", 2)
func _friend_machine(key: String, data: PackedByteArray) -> void:
	if role == Role.GUEST and stage:
		stage.show_machine(key, data)


@rpc("authority", "call_remote", "reliable")
func _friend_feed(key: String, data: PackedByteArray) -> void:
	if role == Role.GUEST and stage:
		stage.show_feed(key, data)
