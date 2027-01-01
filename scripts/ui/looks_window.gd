class_name LooksWindow
extends GameWindow
## 캐릭터 꾸미기. 왼쪽의 캐릭터를 돌려 보며 모자, 머리, 얼굴, 안경, 옷과 색을 고른다. 고르면 바로 갈아입는다.

const VIEW := Vector2i(380, 540)
const TABS: Array[Array] = [["모자", "hat", "hat_color"], ["머리", "hair", "hair_color"], ["얼굴", "face", "skin"], ["안경", "glasses", ""], ["옷", "clothes", "clothes_color"], ["가방", "bag", ""]]
const COLUMNS := 5
const CARD := Vector2(112, 122)
const SWATCH := 54.0
const PICKED := Color("ff86ac")
## 도화지처럼 흰 칸. 고른 칸은 옅은 분홍으로 칠하고 테두리를 두른다.
const PLAIN := Color("f8f1f8")

var _avatar: Avatar
var _tab := 0
var _tabs: Array[Button] = []
var _options: VBoxContainer
var _turn := 0.35
var _spin := 0.0
var _dragging := false
var _hop := 0.0


func _ready() -> void:
	setup("꾸미기", "ui_looks", Vector2(1096, 700))
	var dice := Ui.button("아무렇게나", Ui.MINT, 22)
	dice.pressed.connect(func() -> void: _wear(Looks.random()))
	add_to_title(dice)
	var row := Ui.row(24)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(row)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Ui.box(Color("ffe9f0"), 28, 0))
	row.add_child(frame)
	var view := SubViewportContainer.new()
	view.custom_minimum_size = VIEW
	view.stretch = true
	view.mouse_default_cursor_shape = Control.CURSOR_DRAG
	view.gui_input.connect(_on_view_input)
	frame.add_child(view)
	view.add_child(_make_room())
	var side := Ui.column(16)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(side)
	var tabs := Ui.row(8)
	side.add_child(tabs)
	for i in TABS.size():
		var button := Ui.button(TABS[i][0], Ui.LILAC, 23)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void: _show_tab(i))
		tabs.add_child(button)
		_tabs.append(button)
	_options = Ui.column(16)
	side.add_child(_options)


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
	camera.fov = 26.0
	camera.position = Vector3(0, 0.95, 4.7)
	camera.rotation.x = -0.035
	room.add_child(camera)
	_avatar = Avatar.create(Net.profile.style)
	_avatar.geared = false
	room.add_child(_avatar)
	return room


func close() -> void:
	if visible:
		Net.save_profile()
	super()


func refresh() -> void:
	_avatar.wear(Net.profile.style)
	_show_tab(_tab)


func _show_tab(which: int) -> void:
	_tab = which
	_avatar.show_bag = TABS[which][1] == "bag"
	for i in _tabs.size():
		Ui.paint_button(_tabs[i], Ui.PINK if i == which else Ui.LILAC)
	Ui.clear(_options)
	var field: String = TABS[which][1]
	var color_field: String = TABS[which][2]
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_options.add_child(grid)
	for i in Looks.count(field):
		grid.add_child(_card_of(field, i))
	if color_field.is_empty():
		return
	_options.add_child(Ui.label("피부" if color_field == "skin" else "색", 24))
	var colors := GridContainer.new()
	colors.columns = 10
	colors.add_theme_constant_override("h_separation", 8)
	colors.add_theme_constant_override("v_separation", 10)
	_options.add_child(colors)
	for i in Looks.count(color_field):
		colors.add_child(_swatch(color_field, i))


## 모양 하나를 고르는 칸.
func _card_of(field: String, which: int) -> Button:
	var shape: Array = Looks.SHAPES[field][which]
	var picked: bool = Net.profile.style[field] == which
	var button := _choice(field, which, picked, 22)
	button.custom_minimum_size = CARD
	button.text = shape[1]
	button.add_theme_font_size_override("font_size", 16)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, PICKED.darkened(0.12) if picked else Ui.INK)
	var picture := "look_" + str(shape[0]) if shape[0] else ""
	if field == "bag":
		picture = "up_bag_%d" % maxi(1, Game.level("bag")) if which == 0 else ""
	if picture:
		button.icon = Ui.texture(picture)
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	return button


func _swatch(field: String, which: int) -> Button:
	var button := _choice(field, which, Net.profile.style[field] == which, int(SWATCH / 2.0))
	button.custom_minimum_size = Vector2(SWATCH, SWATCH)
	button.draw.connect(func() -> void:
		button.draw_circle(button.size / 2.0, SWATCH / 2.0 - 8.0, Looks.COLORS[field][which], true, -1.0, true)
		# 흰색도 바탕과 구분되게 옅은 테두리를 두른다.
		button.draw_circle(button.size / 2.0, SWATCH / 2.0 - 8.0, Color("d8cade"), false, 2.0, true))
	return button


func _choice(field: String, which: int, picked: bool, radius: int) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed"]:
		var fill := Color("ffeaf1") if picked else Color("f0e4f2") if state == "hover" else PLAIN
		button.add_theme_stylebox_override(state, Ui.box(fill, radius, 6, 4 if picked else 0, PICKED))
	button.pressed.connect(func() -> void:
		Sfx.play("click")
		var style: Dictionary = Net.profile.style.duplicate()
		style[field] = which
		_wear(style))
	return button


func _wear(style: Dictionary) -> void:
	Net.set_style(style)
	_avatar.wear(Net.profile.style)
	_hop = 1.0
	_show_tab(_tab)


func _on_view_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		_turn += event.relative.x * 0.012
		_spin = event.relative.x * 0.35


func _process(delta: float) -> void:
	if not visible:
		return
	# 놓으면 관성으로 조금 더 돌다가 멈춘다.
	_spin = lerpf(_spin, 0.0, 1.0 - exp(-delta * 3.0))
	if not _dragging:
		_turn += _spin * delta
	_avatar.rotation.y = _turn
	_hop = maxf(_hop - delta * 3.2, 0.0)
	_avatar.position.y = sin(_hop * PI) * 0.09
