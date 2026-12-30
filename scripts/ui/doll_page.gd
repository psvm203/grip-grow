class_name DollPage
extends PanelContainer
## 도감에서 인형을 고르면 나오는 쪽. 인형을 돌려 보고 콕 찔러 볼 수 있으며, 많이 모으면 비밀 이야기가 열린다.

signal closed

const VIEW := Vector2i(470, 470)
const HEIGHT := 1.0

var doll := 0
var _glow := StyleBoxFlat.new()
var _viewport: SubViewport
var _stand: Node3D
var _toy: MeshInstance3D
var _jelly: Jelly
var _turn := 0.0
var _spin := 0.0
## 누르고 있는 동안 끈 거리. 조금만 움직였으면 찌른 것으로 본다.
var _dragged := -1.0
var _golden := false
var _words: VBoxContainer


func _ready() -> void:
	visible = false
	add_theme_stylebox_override("panel", Ui.box(Ui.PAPER, 34, 26, 0, Color.WHITE, 22))
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var row := Ui.row(26)
	add_child(row)
	var frame := PanelContainer.new()
	_glow = Ui.box(Color.WHITE, 28, 0)
	frame.add_theme_stylebox_override("panel", _glow)
	row.add_child(frame)
	var view := SubViewportContainer.new()
	view.custom_minimum_size = VIEW
	view.mouse_default_cursor_shape = Control.CURSOR_DRAG
	view.gui_input.connect(_on_view_input)
	frame.add_child(view)
	_viewport = _make_room()
	view.add_child(_viewport)
	_words = Ui.column(12)
	_words.custom_minimum_size = Vector2(470, 0)
	row.add_child(_words)


## 인형 혼자 서 있는 작은 방.
func _make_room() -> SubViewport:
	var room := SubViewport.new()
	room.size = VIEW
	room.transparent_bg = true
	room.own_world_3d = true
	room.msaa_3d = Viewport.MSAA_4X
	room.handle_input_locally = false
	room.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0, 0, 0, 0)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("fff2f6")
	world.environment.ambient_light_energy = 0.55
	room.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	sun.light_energy = 0.75
	room.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 28.0
	camera.position = Vector3(0, HEIGHT * 0.72, 3.0)
	camera.rotation.x = -0.075
	room.add_child(camera)
	_stand = Node3D.new()
	room.add_child(_stand)
	return room


func show_doll(which: int) -> void:
	doll = which
	_golden = _golden and Game.collected[Data.shiny(doll)] > 0
	_turn = -2.4
	_spin = 5.0
	_dress()
	_write()
	visible = true
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)


func _dress() -> void:
	if is_instance_valid(_toy):
		_toy.queue_free()
	_toy = Toys.doll(Data.shiny(doll) if _golden else doll, HEIGHT)
	Toys.no_halo(_toy)
	_stand.add_child(_toy)
	_jelly = Jelly.new(_toy)
	_glow.bg_color = Color("ffe9a8") if _golden else Data.GRADE_COLORS[Data.DOLLS[doll].grade].lerp(Color.WHITE, 0.62)


func _write() -> void:
	Ui.clear(_words)
	var info := Data.DOLLS[doll]
	var count := Game.collected[doll]
	var color: Color = Data.GRADE_COLORS[info.grade]
	var head := Ui.row(12)
	_words.add_child(head)
	head.add_child(Ui.label(info.name, 38))
	var grade := Ui.panel(color, 14, 10, 0)
	grade.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grade.add_child(Ui.label(Data.GRADES[info.grade], 20, Color.WHITE))
	head.add_child(grade)
	_words.add_child(Ui.label("%s · %s개" % [Data.MACHINES[info.kind].name, Data.comma(count)], 21, Ui.SOFT))
	var price := Ui.row(6)
	price.add_child(Ui.icon("ui_star", 30))
	price.add_child(Ui.label(Data.short(Game.doll_price(Data.shiny(doll) if _golden else doll)), 26, Color("c98a1e")))
	_words.add_child(price)
	_words.add_child(_story(DollStories.read(doll, false), true))
	var secret := count >= DollStories.SECRET_AT
	_words.add_child(_story(DollStories.read(doll, true) if secret else "%d개 모으면 비밀 이야기를 들려줘요. (%d/%d)" % [DollStories.SECRET_AT, count, DollStories.SECRET_AT], secret))
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_words.add_child(space)
	var buttons := Ui.row(10)
	_words.add_child(buttons)
	for step: Array in [["◀", -1], ["▶", 1]]:
		var move := Ui.button(step[0], Ui.LILAC, 22)
		move.pressed.connect(browse.bind(step[1]))
		buttons.add_child(move)
	if Game.collected[Data.shiny(doll)] > 0:
		var swap := Ui.button("원래 색" if _golden else "반짝이", Ui.GOLD, 22)
		swap.pressed.connect(func() -> void:
			_golden = not _golden
			_spin = 9.0
			_dress()
			_jelly.kick(2.0)
			_write())
		buttons.add_child(swap)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(gap)
	var back := Ui.button("돌아가기", Ui.PINK, 22)
	back.pressed.connect(close)
	buttons.add_child(back)


func _story(text: String, open_yet: bool) -> Control:
	var card := Ui.panel(Color("fff3f7") if open_yet else Color("f1ebf4"), 18, 14, 0)
	var words := Ui.label(Ui.keep_words(text), 23, Ui.INK if open_yet else Ui.SOFT)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = 440
	card.add_child(words)
	return card


## 뽑아 본 인형 가운데 앞뒤 인형으로 넘긴다.
func browse(step: int) -> void:
	var known := range(Data.PLAIN_DOLLS.size()).filter(func(which: int) -> bool: return Game.collected[which] > 0)
	show_doll(known[posmod(known.find(doll) + step, known.size())])


func close() -> void:
	if visible:
		visible = false
		closed.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	for step: Array in [["ui_left", -1], ["ui_right", 1]]:
		if event.is_action_pressed(step[0]):
			browse(step[1])
			get_viewport().set_input_as_handled()


func _on_view_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragged = 0.0
			return
		if _dragged >= 0.0 and _dragged < 6.0:
			poke()
		_dragged = -1.0
	elif event is InputEventMouseMotion and _dragged >= 0.0:
		_dragged += absf(event.relative.x)
		_turn += event.relative.x * 0.012
		_spin = event.relative.x * 0.35


func poke() -> void:
	_jelly.kick(2.6)
	_spin += 1.2
	Sfx.play("talk", 2.0, randf_range(1.0, 1.35))
	Effects.burst(_stand, _stand.to_global(Vector3(0, HEIGHT * 0.95, 0.3)), Color.WHITE, 6, "heart", 1.3, 0.13)


func _process(delta: float) -> void:
	if not visible or not is_instance_valid(_toy):
		return
	# 놓으면 관성으로 돌다가 천천히 도는 빠르기로 돌아온다.
	_spin = lerpf(_spin, 0.5, 1.0 - exp(-delta * 2.2))
	if _dragged < 0.0:
		_turn += _spin * delta
	_toy.rotation.y = _turn
	_jelly.step(delta)
