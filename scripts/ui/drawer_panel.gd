class_name DrawerPanel
extends PanelContainer
## 서랍장 꾸미기. 화면 오른쪽에 열리고, 왼쪽에는 확대된 서랍장이 보인다.

signal closed
signal cell_changed(index: int)

const TABS := [["doll", "인형"], ["wear", "옷"], ["prop", "소품"], ["paper", "벽지"], ["color", "색"]]

var cell := 0
var tab := "doll"
var _tabs := {}
var _content: GridContainer
var _title: Label


func _ready() -> void:
	theme = Ui.theme()
	add_theme_stylebox_override("panel", Ui.box(Ui.PAPER, 34, 24, 0, Color.WHITE, 24))
	set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	offset_left = -600
	offset_right = -24
	offset_top = 24
	offset_bottom = -24
	visible = false
	var rows := Ui.column(14)
	add_child(rows)
	var head := Ui.row(12)
	rows.add_child(head)
	head.add_child(Ui.icon("ui_drawer", 56))
	_title = Ui.label("서랍장", 34)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	var exit := Ui.button("닫기", Ui.LILAC, 22)
	exit.pressed.connect(func() -> void: closed.emit())
	head.add_child(exit)
	rows.add_child(Ui.label("왼쪽 서랍장에서 칸을 클릭해 고르고 마음껏 꾸며 보세요.", 20, Ui.SOFT))
	var tabs := Ui.row(8)
	rows.add_child(tabs)
	for item: Array in TABS:
		var button := Ui.button(item[1], Ui.LILAC, 21)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void:
			tab = item[0]
			refresh())
		tabs.add_child(button)
		_tabs[item[0]] = button
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows.add_child(scroll)
	_content = GridContainer.new()
	_content.columns = 4
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("h_separation", 10)
	_content.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_content)
	var foot := Ui.row(10)
	rows.add_child(foot)
	var empty := Ui.button("이 칸 비우기", Color("f0a3ad"), 21)
	empty.pressed.connect(func() -> void:
		Game.clear_cell(cell)
		refresh())
	foot.add_child(empty)
	# 함께하는 친구가 바꾼 것도 바로 보여 준다.
	Game.drawer_changed.connect(func(index: int) -> void:
		if visible and index == cell:
			refresh.call_deferred())


func open(index := 0) -> void:
	visible = true
	select(index)


func select(index: int) -> void:
	cell = index
	cell_changed.emit(index)
	refresh()


func refresh() -> void:
	_title.text = "서랍장 %d번 칸" % (cell + 1)
	for key: String in _tabs:
		Ui.paint_button(_tabs[key], Ui.PINK if key == tab else Ui.LILAC)
	Ui.clear(_content)
	var data := Game.drawer[cell]
	match tab:
		"doll":
			_option("비우기", null, data.doll < 0, func() -> void: _apply("doll", -1))
			for doll in Data.DOLLS.size():
				if Game.collected[doll] > 0:
					_option(Data.DOLLS[doll].name, Ui.texture("doll_" + Data.DOLLS[doll].id), data.doll == doll, func() -> void: _apply("doll", doll))
			if _content.get_child_count() == 1:
				_content.add_child(Ui.label("인형을 뽑으면\n여기에 나와요", 20, Ui.SOFT))
		"wear":
			for i in Data.WEARS.size():
				_option(Data.WEARS[i].name, Ui.texture(Data.WEARS[i].id) if i > 0 else null, data.wear == i, func() -> void: _apply("wear", i))
		"prop":
			for i in Data.PROPS.size():
				_option(Data.PROPS[i].name, Ui.texture(Data.PROPS[i].id) if i > 0 else null, data.prop == i, func() -> void: _apply("prop", i))
		"paper":
			for i in Data.WALLPAPERS.size():
				_option(Data.WALLPAPERS[i], null, data.paper == i, func() -> void: _apply("paper", i))
		"color":
			_color_group("벽지 색", "paper_color", data.paper_color)
			_color_group("옷 색", "wear_color", data.wear_color)


func _apply(field: String, value: int) -> void:
	Game.set_cell(cell, field, value)


func _option(text: String, picture: Texture2D, chosen: bool, action: Callable) -> void:
	var button := Ui.button(text, Color("f3e8f6"), 17)
	button.custom_minimum_size = Vector2(122, 122 if picture else 64)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if picture:
		button.icon = picture
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Ui.INK)
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, Ui.box(Color("fff0f6") if chosen else Color.WHITE, 16, 6, 4 if chosen else 2, Ui.PINK if chosen or state == "hover" else Color("eee4f0")))
	button.pressed.connect(action)
	_content.add_child(button)


func _color_group(text: String, field: String, current: int) -> void:
	var title := Ui.label(text, 22)
	title.custom_minimum_size.y = 44
	_content.add_child(title)
	for i in 3:
		_content.add_child(Control.new())
	for i in Data.PALETTE.size():
		var button := Ui.button("", Data.PALETTE[i], 20)
		button.custom_minimum_size = Vector2(122, 62)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for state in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, Ui.box(Data.PALETTE[i], 16, 6, 5 if i == current else 2, Color("ff7fa8") if i == current else Color("e6d9ea")))
		button.pressed.connect(_apply.bind(field, i))
		_content.add_child(button)
