class_name DollPage
extends PanelContainer
## 도감에서 인형을 고르면 나오는 쪽. 인형을 돌려 보고 콕 찔러 볼 수 있으며, 많이 모을수록 이야기가 더 열린다.

signal closed

const VIEW := Vector2i(470, 470)
const HEIGHT := 1.0
## 앞뒤 인형으로 넘기는 둥근 단추의 크기.
const ARROW := 60.0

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
var _arrows: Control


func _ready() -> void:
	visible = false
	add_theme_stylebox_override("panel", Ui.box(Ui.PAPER, 34, 26, 0, Color.WHITE, 22))
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var row := Ui.row(26)
	add_child(row)
	var frame := PanelContainer.new()
	_glow = Ui.own_box(Color.WHITE, 28, 0)
	frame.add_theme_stylebox_override("panel", _glow)
	row.add_child(frame)
	var view := SubViewportContainer.new()
	view.custom_minimum_size = VIEW
	view.mouse_default_cursor_shape = Control.CURSOR_DRAG
	view.gui_input.connect(_on_view_input)
	frame.add_child(view)
	_viewport = _make_room()
	view.add_child(_viewport)
	_arrows = Control.new()
	_arrows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_arrows)
	for step: int in [-1, 1]:
		_arrows.add_child(_make_arrow(step))
	_words = Ui.column(12)
	_words.custom_minimum_size = Vector2(500, 0)
	row.add_child(_words)


## 인형의 양옆에 놓는 둥근 단추. 화살표는 굵은 선으로 둥글게 그린다.
func _make_arrow(step: int) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(ARROW, ARROW)
	button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT if step < 0 else Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	button.pivot_offset = Vector2.ONE * ARROW / 2.0
	for state: Array in [["normal", 0.85], ["hover", 1.0], ["pressed", 1.0], ["disabled", 0.5]]:
		button.add_theme_stylebox_override(state[0], Ui.box(Color(1, 1, 1, state[1]), int(ARROW / 2.0), 0, 0, Color.WHITE, 8))
	button.draw.connect(func() -> void:
		var middle := button.size / 2.0 + Vector2(step * 2.0, 0)
		var points: PackedVector2Array = [middle + Vector2(-step * 6.0, -11.0), middle + Vector2(step * 6.0, 0), middle + Vector2(-step * 6.0, 11.0)]
		var color := Color("ff86ac") if button.is_hovered() else Color("a58fd0")
		button.draw_polyline(points, color, 7.0, true)
		for point in points:
			button.draw_circle(point, 3.5, color, true, -1.0, true))
	button.pressed.connect(func() -> void:
		Sfx.play("click")
		Ui.pop(button)
		browse(step))
	return button


## 인형 혼자 서 있는 작은 방.
func _make_room() -> SubViewport:
	var room := SubViewport.new()
	room.size = VIEW
	room.transparent_bg = true
	room.own_world_3d = true
	room.msaa_3d = Viewport.MSAA_4X
	room.handle_input_locally = false
	room.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	Toys.light_room(room)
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
	_arrows.visible = _known().size() > 1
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
	var price := Ui.row(6)
	price.add_child(Ui.icon("ui_star", 30))
	price.add_child(Ui.label(Data.short(Game.doll_price(Data.shiny(doll) if _golden else doll)), 26, Color("c98a1e")))
	_words.add_child(price)
	for chapter in DollStories.CHAPTERS.size():
		var goal: int = Data.ALBUM_STEPS[chapter]
		if count >= goal:
			_words.add_child(_story(DollStories.read(doll, chapter), true))
		else:
			_words.add_child(_story("%d개 모으면 %s를 들려줘요 (%d/%d)" % [goal, DollStories.CHAPTERS[chapter], count, goal], false))
			break
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_words.add_child(space)
	var buttons := Ui.row(10)
	_words.add_child(buttons)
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
	var words := Ui.label(Ui.keep_words(text), 21, Ui.INK if open_yet else Ui.SOFT)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = 470
	card.add_child(words)
	return card


func _known() -> Array:
	return range(Data.PLAIN_DOLLS.size()).filter(func(which: int) -> bool: return Game.collected[which] > 0)


## 뽑아 본 인형 가운데 앞뒤 인형으로 넘긴다.
func browse(step: int) -> void:
	var known := _known()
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
