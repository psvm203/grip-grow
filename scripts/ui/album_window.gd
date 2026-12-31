class_name AlbumWindow
extends GameWindow
## 도감: 인형마다 1개, 10개, 100개를 모으면 수입이 증가한다. 한 줄이 한 기계의 인형이다.

var _list: VBoxContainer
var _bonus: Label
var _page: DollPage
var _shade: ColorRect


func _ready() -> void:
	setup("도감", "ui_album", Vector2(1340, 800))
	var chip := Ui.panel(Color("e6f7ec"), 18, 10, 0)
	_bonus = Ui.label("", 25, Color("3f9a6b"))
	chip.add_child(_bonus)
	add_to_title(chip)
	body.add_child(Ui.label("같은 인형을 %d개, %d개, %d개 모으면 수입이 +%d, +%d, +%d%%p 늘어나요." % (Data.ALBUM_STEPS + Data.ALBUM_BONUS), 21, Ui.SOFT))
	_list = Ui.column(8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(_list)
	body.add_child(scroll)
	# 인형을 고르면 도감 위에 겹쳐 보여 준다.
	_shade = ColorRect.new()
	_shade.color = Color(0.36, 0.27, 0.42, 0.35)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	_shade.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			_page.close())
	add_child(_shade)
	_page = DollPage.new()
	_page.closed.connect(func() -> void: _shade.visible = false)
	add_child(_page)


func close() -> void:
	_page.close()
	super()


func step_back() -> bool:
	var was_open := _page.visible
	_page.close()
	return was_open


func read(doll: int) -> void:
	_shade.visible = true
	_page.show_doll(doll)


func refresh() -> void:
	Ui.clear(_list)
	_bonus.text = "수입 +%d%%p" % Game.album_percent()
	for kind in Data.KINDS:
		_list.add_child(_make_heading(kind))
		var row := Ui.row(10)
		for doll in Data.dolls_of(kind):
			row.add_child(_make_card(doll))
		_list.add_child(row)


## 기계의 이름과 모은 종류 수.
func _make_heading(kind: String) -> Control:
	var row := Ui.row(12)
	var color: Color = Data.MACHINES[kind].color
	row.add_child(Ui.label(Data.MACHINES[kind].name if Game.has_machine(kind) else "???", 25, color.darkened(0.12) if Game.has_machine(kind) else Ui.SOFT))
	row.add_child(Ui.label("%d/%d" % [Game.set_count(kind), Data.dolls_of(kind).size()], 20, Ui.SOFT))
	return row


func _make_card(doll: int) -> Control:
	var info := Data.DOLLS[doll]
	var count := Game.collected[doll]
	var open_yet := Game.has_machine(info.kind) and int(info.grade) <= Data.top_grade(Game.level("shop"))
	var color := Data.GRADE_COLORS[info.grade]
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.box(Color.WHITE if count > 0 else Color("f4eef6"), 18, 8, 3, color.lerp(Color.WHITE, 0.35 if count > 0 else 0.75)))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 158
	if count > 0:
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				Sfx.play("click")
				read(doll))
		card.mouse_entered.connect(func() -> void: Ui.pop(card, 1.04))
	var rows := Ui.column(1)
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(rows)
	var shiny := Data.shiny(doll)
	var pictures := Ui.row(-14)
	pictures.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_child(pictures)
	var picture := Ui.icon("doll_" + info.id, 78)
	if count == 0:
		picture.modulate = Color(0.35, 0.28, 0.42, 0.28)
	pictures.add_child(picture)
	if Game.collected[shiny] > 0:
		pictures.add_child(Ui.icon("doll_" + Data.DOLLS[shiny].id, 78))
	rows.add_child(Ui.label(info.name if count > 0 else "???", 19, Ui.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var status := "%d개" % count
	if count == 0:
		status = "아직 못 뽑았어요" if open_yet else "%s에서 등장" % Data.SHOPS[maxi(Data.MACHINES[info.kind].shop, int(info.grade) - 1)]
	rows.add_child(Ui.label(status, 16, color.darkened(0.15) if count > 0 else Ui.SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	var steps := Ui.row(4)
	steps.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_child(steps)
	for goal in Data.ALBUM_STEPS:
		steps.add_child(_pip(Ui.label(str(goal), 13, Color.WHITE if count >= goal else Ui.SOFT, HORIZONTAL_ALIGNMENT_CENTER), count >= goal))
	# 카드의 어디를 눌러도 되게 한다.
	for part: Control in card.find_children("*", "Control", true, false):
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card


static func _pip(inside: Control, done: bool) -> Control:
	var pip := Ui.panel(Ui.GOLD if done else Color("e9dfec"), 8, 0, 0)
	pip.custom_minimum_size = Vector2(32, 18)
	pip.add_child(inside)
	return pip
