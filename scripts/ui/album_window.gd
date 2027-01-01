class_name AlbumWindow
extends GameWindow
## 도감: 인형마다 1개, 10개, 100개를 모으면 수입이 증가한다. 한 줄이 한 기계의 인형이다.

var _list: VBoxContainer
var _headings := {}
var _cards := {}
var _bonus: Label
var _done: Label
var _done_bar: ProgressBar
var _page: DollPage
var _shade: ColorRect


func _ready() -> void:
	setup("도감", "ui_album", Vector2(1340, 800))
	var chip := Ui.panel(Color("e6f7ec"), 18, 10, 0)
	_bonus = Ui.label("", 25, Color("3f9a6b"))
	chip.add_child(_bonus)
	add_to_title(chip)
	var top := Ui.row(18)
	body.add_child(top)
	var guide := Ui.label("같은 인형을 %d개, %d개, %d개 모으면 수입이 +%d%%, +%d%%, +%d%% 늘어나요." % (Data.ALBUM_STEPS + Data.ALBUM_BONUS), 21, Ui.SOFT)
	guide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(guide)
	# 모든 인형을 100개씩 모으면 100%가 된다.
	_done_bar = Ui.bar(Ui.GOLD, 18)
	_done_bar.custom_minimum_size.x = 260
	_done_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_done_bar)
	_done = Ui.label("", 24, Color("c98a1e"), HORIZONTAL_ALIGNMENT_RIGHT)
	_done.custom_minimum_size.x = 84
	top.add_child(_done)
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
	while not prepare():
		pass
	_bonus.text = "수입 +%d%%" % Game.album_percent()
	var done := Game.album_progress()
	_done_bar.value = done
	# 다 모으기 전에는 100%로 보이지 않게 내림한다.
	_done.text = "%.1f%%" % (floorf(done * 1000.0) / 10.0)
	for kind: String in _headings:
		var known := Game.has_machine(kind)
		var color: Color = Data.MACHINES[kind].color
		var heading: Dictionary = _headings[kind]
		(heading.name as Label).text = Data.MACHINES[kind].name if known else "???"
		(heading.name as Label).add_theme_color_override("font_color", color.darkened(0.12) if known else Ui.SOFT)
		(heading.count as Label).text = "%d/%d" % [Game.set_count(kind), Data.dolls_of(kind).size()]
	for doll: int in _cards:
		_paint_card(doll)


## 창이 닫혀 있는 동안 아직 없는 카드를 한 줄씩 만들어 둔다. 한번 만든 카드는 바뀐 값만 고친다. 다 만들면 true이다.
func prepare() -> bool:
	for kind in Data.KINDS:
		if _headings.has(kind):
			continue
		var heading := Ui.row(12)
		_headings[kind] = {"name": Ui.label("", 25), "count": Ui.label("", 20, Ui.SOFT)}
		heading.add_child(_headings[kind].name)
		heading.add_child(_headings[kind].count)
		_list.add_child(heading)
		var row := Ui.row(10)
		for doll in Data.dolls_of(kind):
			row.add_child(_make_card(doll))
			_paint_card(doll)
		_list.add_child(row)
		return false
	return true


func _make_card(doll: int) -> Control:
	var info := Data.DOLLS[doll]
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 158
	card.gui_input.connect(func(event: InputEvent) -> void:
		if Game.collected[doll] > 0 and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			Sfx.play("click")
			read(doll))
	card.mouse_entered.connect(func() -> void:
		if Game.collected[doll] > 0:
			Ui.pop(card, 1.04))
	var rows := Ui.column(1)
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(rows)
	var pictures := Ui.row(-14)
	pictures.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_child(pictures)
	var picture := Ui.icon("doll_" + info.id, 78)
	pictures.add_child(picture)
	var golden := Ui.icon("doll_" + Data.DOLLS[Data.shiny(doll)].id, 78)
	pictures.add_child(golden)
	var title := Ui.label("", 19, Ui.INK, HORIZONTAL_ALIGNMENT_CENTER)
	rows.add_child(title)
	var status := Ui.label("", 16, Ui.SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	rows.add_child(status)
	var steps := Ui.row(4)
	steps.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_child(steps)
	for goal in Data.ALBUM_STEPS:
		steps.add_child(_pip(Ui.label(str(goal), 13, Ui.SOFT, HORIZONTAL_ALIGNMENT_CENTER)))
	# 카드의 어디를 눌러도 되게 한다.
	for part: Control in card.find_children("*", "Control", true, false):
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards[doll] = {"card": card, "picture": picture, "golden": golden, "title": title, "status": status, "steps": steps, "now": []}
	return card


func _paint_card(doll: int) -> void:
	var info := Data.DOLLS[doll]
	var parts: Dictionary = _cards[doll]
	var count := Game.collected[doll]
	var open_yet := Game.level("shop") >= _opens_at(info)
	var now := [count, Game.collected[Data.shiny(doll)] > 0, open_yet]
	if parts.now == now:
		return
	parts.now = now
	var found := count > 0
	var color := Data.GRADE_COLORS[info.grade]
	var card: PanelContainer = parts.card
	card.add_theme_stylebox_override("panel", Ui.box(Color.WHITE if found else Color("f4eef6"), 18, 8, 3, color.lerp(Color.WHITE, 0.35 if found else 0.75)))
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if found else Control.CURSOR_ARROW
	(parts.picture as CanvasItem).modulate = Color.WHITE if found else Color(0.35, 0.28, 0.42, 0.28)
	(parts.golden as CanvasItem).visible = now[1]
	(parts.title as Label).text = info.name if found else "???"
	var status: Label = parts.status
	status.text = "%d개" % count if found else "아직 못 뽑았어요" if open_yet else "%s에서 등장" % Data.SHOPS[_opens_at(info)]
	status.add_theme_color_override("font_color", color.darkened(0.15) if found else Ui.SOFT)
	for i in Data.ALBUM_STEPS.size():
		var reached: bool = count >= Data.ALBUM_STEPS[i]
		var pip: PanelContainer = parts.steps.get_child(i)
		pip.add_theme_stylebox_override("panel", Ui.box(Ui.GOLD if reached else Color("e9dfec"), 8, 0))
		(pip.get_child(0) as Label).add_theme_color_override("font_color", Color.WHITE if reached else Ui.SOFT)


## 인형이 나오기 시작하는 지역.
static func _opens_at(info: Dictionary) -> int:
	return maxi(Data.MACHINES[info.kind].shop, Data.first_shop(info.grade))


static func _pip(inside: Control) -> Control:
	var pip := PanelContainer.new()
	pip.custom_minimum_size = Vector2(32, 18)
	pip.add_child(inside)
	return pip
