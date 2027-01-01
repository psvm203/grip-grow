class_name TogetherWindow
extends GameWindow
## 함께하기: 내 가게에 친구를 부르거나, 가까운 방이나 주소로 친구의 가게에 들어간다.

signal room_opened

var _content: VBoxContainer
var _rooms: VBoxContainer
var _status: Label
var _address: LineEdit


func _ready() -> void:
	setup("함께하기", "ui_friends", Vector2(860, 660))
	_content = Ui.column(14)
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_content)
	Net.room_changed.connect(_refresh_if_open)
	Net.lobby.internet_changed.connect(_refresh_if_open)
	Net.lobby.rooms_changed.connect(_show_rooms)
	Net.refused.connect(func(reason: String) -> void: _say(reason))


func _exit_tree() -> void:
	Net.lobby.look(false)


func close() -> void:
	if visible:
		Net.cancel_join()
		Net.lobby.look(false)
		Net.save_profile()
	super()


func _refresh_if_open() -> void:
	if visible:
		refresh()


func refresh() -> void:
	Net.lobby.look(not Net.is_online() and not Net.joining)
	Ui.clear(_content)
	_rooms = null
	_status = null
	_address = null
	if Net.joining:
		_show_joining()
	elif Net.is_online():
		_show_room()
	else:
		_show_lobby()


func _say(text: String) -> void:
	if is_instance_valid(_status):
		_status.text = text


func _space() -> void:
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(space)


func _note(text: String, color := Ui.SOFT) -> Label:
	var label := Ui.label(Ui.keep_words(text), 20, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 780
	_content.add_child(label)
	return label


# ------------------------------------------------------------------ 혼자일 때
func _show_lobby() -> void:
	var me := Ui.row(14)
	_content.add_child(me)
	me.add_child(Ui.label("내 이름", 26))
	var my_name := Ui.field("이름", Net.NAME_LENGTH)
	my_name.text = Net.profile.name
	my_name.text_changed.connect(func(text: String) -> void: Net.set_my_name(text))
	me.add_child(my_name)
	var open := Ui.button("시험장에 친구 부르기" if Game.practicing else "내 가게에 친구 부르기", Ui.PINK, 28)
	open.custom_minimum_size.y = 72
	open.pressed.connect(_open_room)
	_content.add_child(open)
	_note("최대 %d명이 함께해요. 스타와 업그레이드는 함께 쓰고, 크레딧은 각자 가져요." % Net.MAX_PEOPLE)
	_content.add_child(Ui.label("가까운 방", 26))
	_rooms = Ui.column(8)
	_content.add_child(_rooms)
	_show_rooms()
	_space()
	var line := Ui.row(12)
	_content.add_child(line)
	line.add_child(Ui.label("주소", 26))
	_address = Ui.field("예: 192.168.0.5", 60)
	_address.text = Net.profile.address
	_address.text_submitted.connect(func(text: String) -> void: Net.join(text))
	line.add_child(_address)
	var enter := Ui.button("참가하기", Ui.MINT, 24)
	enter.pressed.connect(func() -> void: Net.join(_address.text))
	line.add_child(enter)
	_status = _note("", Color("e0637f"))


func _open_room() -> void:
	var problem := Net.open_room()
	if problem:
		_say(problem)
	else:
		room_opened.emit()


## 방 목록만 바꿔 적던 이름이나 주소가 지워지지 않게 한다.
func _show_rooms() -> void:
	if not is_instance_valid(_rooms):
		return
	Ui.clear(_rooms)
	for room: Dictionary in Net.lobby.rooms.values().slice(0, 3):
		var card := Ui.panel(Color.WHITE, 20, 10, 4)
		_rooms.add_child(card)
		var line := Ui.row(12)
		card.add_child(line)
		var text := Ui.label("%s 님의 %s · 인형 %s개 · %d/%d명" % [room.name, "기계 시험장" if room.shop == Game.TRIAL_ROOM else Data.SHOPS[room.shop], Data.comma(room.dolls), room.people, Net.MAX_PEOPLE], 22)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(text)
		var enter := Ui.button("참가하기", Ui.MINT, 22)
		if room.version != Net.version():
			enter.text = "버전이 달라요"
			enter.disabled = true
		elif room.people >= Net.MAX_PEOPLE:
			enter.text = "가득 찼어요"
			enter.disabled = true
		enter.pressed.connect(func() -> void: Net.join(room.address))
		line.add_child(enter)
	if Net.lobby.rooms.is_empty():
		_rooms.add_child(Ui.label("같은 공유기를 쓰는 방을 찾고 있어요…", 21, Ui.SOFT))


func _show_joining() -> void:
	_space()
	_content.add_child(Ui.label("친구의 가게를 찾아가는 중이에요…", 32, Ui.INK, HORIZONTAL_ALIGNMENT_CENTER))
	_space()
	var stop := Ui.button("그만두기", Ui.LILAC, 24)
	stop.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stop.pressed.connect(Net.cancel_join)
	_content.add_child(stop)


# ------------------------------------------------------------------ 함께할 때
func _show_room() -> void:
	var hosting := not Net.is_guest()
	var title := "방이 열려 있어요" if hosting and Game.practicing else "내 가게가 열려 있어요" if hosting else "%s 님의 가게" % Net.name_of(Net.HOST_ID)
	_content.add_child(Ui.label("%s (%d/%d명)" % [title, Net.people.size(), Net.MAX_PEOPLE], 28))
	var people := Ui.row(10)
	_content.add_child(people)
	for id: int in Net.people:
		var chip := Ui.panel(Color.WHITE, 20, 10, 4)
		people.add_child(chip)
		var line := Ui.row(8)
		chip.add_child(line)
		line.add_child(Ui.dot(Net.color_of(id), 26))
		line.add_child(Ui.label(Net.name_of(id) + ("(나)" if id == Net.my_id() else ""), 22))
	if hosting:
		_show_addresses()
	else:
		_note("나가도 크레딧과 가방 속 인형은 이 가게에 그대로 남아 있어요. 내 가게는 따로 저장되어 있어요.")
	_space()
	var leave := Ui.button("방 닫기" if hosting else "방에서 나가기", Color("f0a3ad"), 24)
	leave.size_flags_horizontal = Control.SIZE_SHRINK_END
	leave.pressed.connect(func() -> void: Net.close())
	_content.add_child(leave)


func _show_addresses() -> void:
	_note("같은 공유기를 쓰는 친구의 화면에는 이 방이 저절로 나와요. 나오지 않으면 주소를 알려 주세요. Windows 방화벽 창이 뜨면 '허용'을 눌러야 해요.")
	for address: String in Lobby.home_addresses().slice(0, 2):
		_address_line(Lobby.with_port(address))
	var line := Ui.row(14)
	_content.add_child(line)
	var text := Ui.label("인터넷에서도 참가 받기", 26)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(text)
	var state := Net.lobby.internet
	var toggle := Ui.button("켜짐" if state == Lobby.Internet.ON else "여는 중…" if state == Lobby.Internet.OPENING else "꺼짐",
		Ui.MINT if state == Lobby.Internet.ON else Color("cfc4d6"), 22)
	toggle.custom_minimum_size.x = 130
	toggle.disabled = state == Lobby.Internet.OPENING
	toggle.pressed.connect(func() -> void:
		if state == Lobby.Internet.ON:
			Net.lobby.close_internet()
		else:
			Net.lobby.open_internet())
	line.add_child(toggle)
	match state:
		Lobby.Internet.ON:
			_address_line(Net.lobby.outside)
			_note("이 주소를 아는 사람은 누구나 들어올 수 있으니 친구에게만 알려 주세요.")
		Lobby.Internet.FAILED:
			_note("공유기가 문을 열어 주지 않았어요. 공유기 설정(포트 포워딩)에서 UDP %d번을 이 컴퓨터로 연결해 주세요." % Net.port, Color("e0637f"))
		_:
			_note("켜면 공유기에 부탁해 게임이 쓰는 문을 열고, 방을 닫으면 다시 닫아요.")


func _address_line(address: String) -> void:
	var line := Ui.row(12)
	_content.add_child(line)
	var card := Ui.panel(Color.WHITE, 16, 8, 0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(Ui.label("  " + address, 26, Color("7a68a8")))
	line.add_child(card)
	var copy := Ui.button("복사", Ui.SKY, 22)
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(address)
		copy.text = "복사했어요")
	line.add_child(copy)
