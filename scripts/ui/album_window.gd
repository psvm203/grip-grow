class_name AlbumWindow
extends GameWindow
## 도감: 인형마다 1개, 10개, 100개를 모으거나 반짝이 인형을 뽑으면 수입이 증가한다. 한 줄이 한 기계의 인형이다.
## 스티커 쪽에서는 지금까지의 기록과 받은 동, 은, 금 스티커를 보여 준다.

const TABS: Array[String] = ["인형", "스티커"]

var _list: VBoxContainer
var _bonus: Label
var _note: Label
var _tabs: Array[Button] = []
var _tab := 0
var _page: DollPage
var _shade: ColorRect


func _ready() -> void:
	setup("도감", "ui_album", Vector2(1340, 800))
	for i in TABS.size():
		var button := Ui.button(TABS[i], Ui.LILAC, 22)
		button.pressed.connect(func() -> void:
			Sfx.play("click")
			show_tab(i))
		title_row.add_child(button)
		title_row.move_child(button, 2 + i)
		_tabs.append(button)
	var chip := Ui.panel(Color("e6f7ec"), 18, 10, 0)
	_bonus = Ui.label("", 25, Color("3f9a6b"))
	chip.add_child(_bonus)
	add_to_title(chip)
	_note = Ui.label("", 21, Ui.SOFT)
	body.add_child(_note)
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


func show_tab(index: int) -> void:
	_tab = index
	refresh()


func refresh() -> void:
	for i in _tabs.size():
		Ui.paint_button(_tabs[i], Ui.PINK if i == _tab else Color("d9cde6"))
	Ui.clear(_list)
	if _tab == 1:
		_show_stickers()
		return
	_bonus.text = "수입 +%d%%p" % Game.album_percent()
	_note.text = "같은 인형을 1개, 10개, 100개 모으면 수입이 +%d, +%d, +%d%%p, 반짝이 인형을 뽑으면 +%d%%p 늘어나요. 인형을 눌러 이야기를 읽어 보세요." % (Data.ALBUM_BONUS + [Data.ALBUM_SHINY])
	for kind in Data.KINDS:
		_list.add_child(_make_heading(kind))
		var row := Ui.row(10)
		for doll in Data.dolls_of(kind):
			row.add_child(_make_card(doll))
		_list.add_child(row)


func _show_stickers() -> void:
	_bonus.text = "스티커 %d/%d" % [Game.sticker_count(), Data.STICKERS.size() * Data.STICKER_NAMES.size()]
	_note.text = "가게에서 해낸 일마다 동, 은, 금 스티커를 붙이고 스타를 받아요."
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_list.add_child(grid)
	for type: String in Data.STICKERS:
		if Game.is_sticker_open(type):
			grid.add_child(_make_sticker(type))


## 스티커 한 종류: 그림, 다음 목표와 지금까지의 기록, 받은 스티커 세 칸.
func _make_sticker(type: String) -> Control:
	var info: Array = Data.STICKERS[type]
	var steps := Game.sticker_steps(type)
	var goals: Array = info[2]
	var goal: int = goals[mini(steps, goals.size() - 1)]
	var now := int(Game.records.get(type, 0))
	var card := PanelContainer.new()
	var edge := Data.STICKER_COLORS[steps - 1] if steps > 0 else Color("e6dcec")
	card.add_theme_stylebox_override("panel", Ui.box(Color.WHITE if steps > 0 else Color("f7f2f9"), 20, 12, 4, edge))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 98
	var line := Ui.row(12)
	card.add_child(line)
	line.add_child(Ui.icon(info[0], 62))
	var rows := Ui.column(6)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(rows)
	rows.add_child(Ui.label(info[1] % goal, 20))
	var tail := Ui.row(8)
	rows.add_child(tail)
	var bar := Ui.bar(Data.STICKER_COLORS[mini(steps, goals.size() - 1)], 14)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	bar.value = minf(1.0, float(now) / goal)
	tail.add_child(bar)
	tail.add_child(Ui.label("%s/%s" % [Data.comma(now), Data.comma(goal)], 17, Ui.SOFT))
	var marks := Ui.row(4)
	line.add_child(marks)
	for step in goals.size():
		var mark := Ui.dot(Data.STICKER_COLORS[step] if step < steps else Color("e6dcec"), 24)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		marks.add_child(mark)
	return card


## 기계의 이름과 모은 종류 수, 받은 왕관.
func _make_heading(kind: String) -> Control:
	var row := Ui.row(12)
	var color: Color = Data.MACHINES[kind].color
	var count := Game.set_count(kind)
	row.add_child(Ui.label(Data.MACHINES[kind].name if Game.has_machine(kind) else "???", 25, color.darkened(0.12) if Game.has_machine(kind) else Ui.SOFT))
	row.add_child(Ui.label("%d/%d종" % [count, Data.dolls_of(kind).size()], 20, Ui.SOFT))
	for step in Data.SET_STEPS.size():
		var done := count >= Data.SET_STEPS[step]
		var chip := Ui.panel(Color("fff3cf") if done else Color("efe8f3"), 14, 4, 0)
		var inside := Ui.row(4)
		var crown := Ui.icon("ui_crown_%d" % (step + 1), 28)
		crown.modulate = Color.WHITE if done else Color(0.6, 0.55, 0.65, 0.35)
		inside.add_child(crown)
		inside.add_child(Ui.label("%d종 +%d%%p " % [Data.SET_STEPS[step], Data.SET_BONUS[step]], 17, Color("b07a14") if done else Ui.SOFT))
		chip.add_child(inside)
		row.add_child(chip)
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
	var star := Ui.icon("ui_star", 15)
	star.modulate = Color.WHITE if Game.collected[shiny] > 0 else Color(0.6, 0.55, 0.65, 0.45)
	steps.add_child(_pip(star, Game.collected[shiny] > 0))
	# 카드의 어디를 눌러도 되게 한다.
	for part: Control in card.find_children("*", "Control", true, false):
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card


static func _pip(inside: Control, done: bool) -> Control:
	var pip := Ui.panel(Ui.GOLD if done else Color("e9dfec"), 8, 0, 0)
	pip.custom_minimum_size = Vector2(32, 18)
	pip.add_child(inside)
	return pip
