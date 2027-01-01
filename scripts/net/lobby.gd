class_name Lobby
extends Node
## 같은 공유기를 쓰는 방을 찾고, 방 주인이 원하면 인터넷에서도 들어올 수 있게 공유기의 문(UPnP)을 연다.

signal rooms_changed
signal internet_changed

enum Internet { OFF, OPENING, ON, FAILED }

const QUESTION := "GRIP-GROW?"
const ASK_SECONDS := 1.0
const FORGET_SECONDS := 3.5
const LEASE_SECONDS := 86400

## 찾은 방: 방의 번호 → {"address", "name", "shop", "dolls", "people", "version", "seen"}
var rooms := {}
var internet := Internet.OFF
## 인터넷에서 들어올 때 쓰는 주소.
var outside := ""

var _ear: PacketPeerUDP
var _eye: PacketPeerUDP
var _ask_wait := 0.0
var _room := ""
var _thread: Thread
var _mapped := 0


func _exit_tree() -> void:
	close_internet()
	if _thread:
		_thread.wait_to_finish()


# ------------------------------------------------------------------ 방 찾기
## 방을 찾는 사람에게 대답하기 시작한다.
func answer(port: int) -> void:
	_room = "%08x" % randi()
	_ear = PacketPeerUDP.new()
	# 방송은 IPv4에만 있다. 다른 프로그램이 이 번호를 쓰고 있으면 주소로만 들어올 수 있다.
	if _ear.bind(port + 1, "0.0.0.0" if Net.bind_ip == "*" else Net.bind_ip) != OK:
		_ear = null


func stop() -> void:
	if _ear:
		_ear.close()
		_ear = null
	close_internet()


## 함께하기 창이 열려 있는 동안 방을 찾는다.
func look(on: bool) -> void:
	if on == (_eye != null):
		return
	if not on:
		_eye.close()
		_eye = null
		return
	rooms.clear()
	_eye = PacketPeerUDP.new()
	_eye.set_broadcast_enabled(true)
	_ask_wait = 0.0


func _process(delta: float) -> void:
	if _ear:
		_reply()
	if _eye:
		_ask_wait -= delta
		if _ask_wait <= 0.0:
			_ask_wait = ASK_SECONDS
			_ask()
		_listen()


func _reply() -> void:
	while _ear.get_available_packet_count() > 0:
		if _ear.get_packet().get_string_from_utf8() != QUESTION:
			continue
		_ear.set_dest_address(_ear.get_packet_ip(), _ear.get_packet_port())
		_ear.put_packet(JSON.stringify({
			"room": _room, "name": Net.name_of(Net.HOST_ID), "shop": Game.practice_place if Game.practicing else Game.level("shop"), "dolls": Game.total_dolls,
			"people": Net.people.size(), "version": Net.version(), "port": Net.port,
		}).to_utf8_buffer())


func _ask() -> void:
	var places := ["127.0.0.1", "255.255.255.255"]
	# 네트워크 장치가 여러 개면 전체 방송이 한쪽으로만 나가므로 장치마다 따로 묻는다.
	for address in IP.get_local_addresses():
		if address.count(".") == 3 and not address.begins_with("127."):
			places.append(address.substr(0, address.rfind(".")) + ".255")
	for place: String in places:
		for i in Net.PORT_TRIES:
			if _eye.set_dest_address(place, Net.first_port + i * 2 + 1) == OK:
				_eye.put_packet(QUESTION.to_utf8_buffer())
	var now := Time.get_ticks_msec() / 1000.0
	for room: String in rooms.keys():
		if now - rooms[room].seen > FORGET_SECONDS:
			rooms.erase(room)
			rooms_changed.emit()


func _listen() -> void:
	while _eye.get_available_packet_count() > 0:
		var data := _eye.get_packet()
		var json := JSON.new()
		if data.size() > 1000 or json.parse(data.get_string_from_utf8()) != OK or not json.data is Dictionary:
			continue
		var info: Dictionary = json.data
		var room := str(info.get("room", "")).left(16)
		var shop := clampi(int(info.get("shop", 0)), Game.TRIAL_ROOM, Data.SHOPS.size() - 1)
		var news := {
			"address": rooms[room].address if rooms.has(room) else "%s:%d" % [_eye.get_packet_ip(), int(info.get("port", 0))],
			"name": Net.clean_name(str(info.get("name", ""))), "shop": shop, "dolls": maxi(0, int(info.get("dolls", 0))),
			"people": clampi(int(info.get("people", 1)), 1, Net.MAX_PEOPLE), "version": str(info.get("version", "")).left(12), "seen": 0.0,
		}
		var old: Dictionary = rooms.get(room, {}).duplicate()
		old.seen = 0.0
		rooms[room] = news
		if old != news:
			rooms_changed.emit()
		news.seen = Time.get_ticks_msec() / 1000.0


## 같은 공유기에서 들어올 때 쓰는 내 주소. 집에서 흔히 쓰는 192.168로 시작하는 주소를 먼저 보여 준다.
static func home_addresses() -> Array[String]:
	var list: Array[String] = []
	for address in IP.get_local_addresses():
		if address.count(".") == 3 and not address.begins_with("127.") and not address.begins_with("169.254."):
			list.append(address)
	list.sort_custom(func(a: String, b: String) -> bool: return a.begins_with("192.168.") and not b.begins_with("192.168."))
	return list


## 기본 번호로 열었으면 번호를 빼고 짧게 보여 준다.
static func with_port(address: String) -> String:
	return address if Net.port == Net.PORT else "%s:%d" % [address, Net.port]


# ------------------------------------------------------------------ 인터넷
## 공유기에 부탁해 게임이 쓰는 번호를 연다. 몇 초 걸리므로 따로 처리한다.
func open_internet() -> void:
	if internet == Internet.OPENING or internet == Internet.ON:
		return
	_set_internet(Internet.OPENING)
	_run(_open_door.bind(Net.port))


func close_internet() -> void:
	if _mapped > 0:
		_run(_close_door.bind(_mapped))
		_mapped = 0
	_set_internet(Internet.OFF)


func _set_internet(value: Internet, address := "") -> void:
	if internet == value and outside == address:
		return
	internet = value
	outside = address
	internet_changed.emit()


func _run(work: Callable) -> void:
	if _thread:
		_thread.wait_to_finish()
	_thread = Thread.new()
	_thread.start(work)


func _open_door(port: int) -> void:
	var upnp := UPNP.new()
	var address := ""
	if upnp.discover(2500, 2, "InternetGatewayDevice") == UPNP.UPNP_RESULT_SUCCESS and upnp.get_gateway() and upnp.get_gateway().is_valid_gateway():
		# 게임이 갑자기 꺼져도 하루 뒤에는 저절로 닫히게 한다. 기한을 받지 않는 공유기에는 기한 없이 부탁한다.
		if upnp.add_port_mapping(port, port, "Grip & Grow", "UDP", LEASE_SECONDS) == UPNP.UPNP_RESULT_SUCCESS \
				or upnp.add_port_mapping(port, port, "Grip & Grow", "UDP", 0) == UPNP.UPNP_RESULT_SUCCESS:
			address = upnp.query_external_address()
	_door_opened.call_deferred(port, address)


func _door_opened(port: int, address: String) -> void:
	var good := address.count(".") == 3 or address.count(":") > 1
	if good:
		_mapped = port
	if internet != Internet.OPENING:
		# 기다리는 동안 방을 닫았다.
		close_internet()
		return
	_set_internet(Internet.ON if good else Internet.FAILED, with_port(address) if good else "")


static func _close_door(port: int) -> void:
	var upnp := UPNP.new()
	if upnp.discover(2000, 2, "InternetGatewayDevice") == UPNP.UPNP_RESULT_SUCCESS:
		upnp.delete_port_mapping(port, "UDP")
