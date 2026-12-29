class_name Hud
extends CanvasLayer
## 화면에 항상 보이는 정보와 창 관리.

signal start_pressed
signal leave_pressed
signal window_changed

var upgrades: UpgradeWindow
var album: AlbumWindow
var settings: SettingsWindow
var drawer: DrawerPanel

## 아직 날아오는 중이라 화면의 숫자에 더하지 않은 스타와 크레딧.
var stars_on_the_way := 0.0
var credits_on_the_way := 0:
	set(value):
		if credits_on_the_way != value:
			credits_on_the_way = value
			refresh_wallet()

var _root: Control
var _money_card: PanelContainer
var _play: Control
var _money: Label
var _shown_money := 0.0
var _bill: Label
var _coins: Label
var _bag: Label
var _bag_chip: PanelContainer
var _bill_chip: PanelContainer
var _coin_chip: PanelContainer
var _goal: Label
var _goal_bar: ProgressBar
var _missions: VBoxContainer
var _mission_cards: Array[Dictionary] = []
var _menu: HBoxContainer
var _dot: Panel
var _hint: Label
var _hint_card: PanelContainer
var _compass: Compass
var _work_card: PanelContainer
var _work: Label
var _work_bar: ProgressBar
var _crosshair: Panel
var _machine_card: PanelContainer
var _machine_title: Label
var _machine_status: Label
var _machine_hint: Label
var _pop: Label
var _toasts: VBoxContainer
var _title: Control
var _fade: ColorRect
var _fade_label: Label
var _goal_window: GameWindow
var _dot_wait := 0.0
var _pop_tween: Tween


func _ready() -> void:
	_root = Control.new()
	_root.theme = Ui.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_play = Control.new()
	_play.set_anchors_preset(Control.PRESET_FULL_RECT)
	_play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_play)
	_build_wallet()
	_build_goal()
	_build_menu()
	_build_hint()
	_build_crosshair()
	_build_machine()
	drawer = DrawerPanel.new()
	_root.add_child(drawer)
	upgrades = UpgradeWindow.new()
	album = AlbumWindow.new()
	settings = SettingsWindow.new()
	for window: GameWindow in [upgrades, album, settings]:
		_root.add_child(window)
		window.closed.connect(func() -> void: window_changed.emit())
	_build_goal_window()
	_build_toasts()
	_build_title()
	_build_fade()
	Game.wallet_changed.connect(refresh_wallet)
	Game.bag_changed.connect(refresh_wallet)
	Game.upgraded.connect(func(_id: String) -> void: refresh_wallet())
	Game.doll_won.connect(func(_doll: int, _kind: String) -> void: refresh_goal())
	Game.missions_changed.connect(refresh_missions)
	Game.mission_done.connect(_on_mission_done)
	Game.album_reached.connect(_on_album)
	Game.goal_reached.connect(_on_goal)
	refresh_all()


func refresh_all() -> void:
	_shown_money = Game.money
	_money.text = Data.star(Game.money)
	refresh_wallet()
	refresh_goal()
	refresh_missions()


func _process(delta: float) -> void:
	var money := maxf(0.0, Game.money - stars_on_the_way)
	if _shown_money != money:
		_shown_money = lerpf(_shown_money, money, 1.0 - exp(-delta * 14.0))
		if absf(_shown_money - money) < maxf(0.05, money * 0.0005):
			_shown_money = money
		_money.text = Data.star(_shown_money)
	_dot_wait -= delta
	if _dot_wait <= 0.0:
		_dot_wait = 0.3
		_dot.visible = UpgradeWindow.any_affordable()


# ------------------------------------------------------------------ 만들기
func _build_wallet() -> void:
	var column := Ui.column(10)
	column.position = Vector2(24, 22)
	_play.add_child(column)
	var card := Ui.panel(Ui.PAPER, 28, 12, 12)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	card.custom_minimum_size = Vector2(290, 0)
	column.add_child(card)
	_money_card = card
	var row := Ui.row(12)
	card.add_child(row)
	row.add_child(Ui.icon("ui_star", 58))
	_money = Ui.label("", 42)
	row.add_child(_money)
	var chips := Ui.row(8)
	column.add_child(chips)
	_bill_chip = Ui.panel(Color("f0fbf4"), 20, 8, 6)
	_coin_chip = Ui.panel(Color("f1f3fd"), 20, 8, 6)
	_bag_chip = Ui.panel(Color("fff0f5"), 20, 8, 6)
	_bill = _chip(chips, _bill_chip, "ui_bill")
	_coins = _chip(chips, _coin_chip, "ui_credit")
	_bag = _chip(chips, _bag_chip, "up_bag")


func _chip(parent: Control, card: PanelContainer, icon_name: String) -> Label:
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(card)
	var row := Ui.row(6)
	card.add_child(row)
	row.add_child(Ui.icon(icon_name, 38))
	var text := Ui.label("", 24)
	row.add_child(text)
	return text


func _build_goal() -> void:
	var column := Ui.column(10)
	column.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	column.offset_left = -384
	column.offset_right = -24
	column.offset_top = 22
	column.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_play.add_child(column)
	var card := Ui.panel(Ui.PAPER, 26, 14, 12)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(card)
	var row := Ui.row(12)
	card.add_child(row)
	row.add_child(Ui.icon("ui_goal", 54))
	var texts := Ui.column(6)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	_goal = Ui.label("", 24)
	texts.add_child(_goal)
	_goal_bar = Ui.bar(Ui.GOLD, 16)
	texts.add_child(_goal_bar)
	_missions = Ui.column(8)
	column.add_child(_missions)
	for i in Game.MISSION_SLOTS:
		_mission_cards.append(_make_mission())


func _make_mission() -> Dictionary:
	var card := Ui.panel(Color(1, 0.98, 0.965, 0.97), 20, 14, 6)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = Vector2(360, 74)
	_missions.add_child(card)
	var rows := Ui.column(4)
	card.add_child(rows)
	var line := Ui.row(8)
	rows.add_child(line)
	var text := Ui.label("", 19)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.clip_text = true
	line.add_child(text)
	var reward := Ui.label("", 19, Color("c98a1e"))
	line.add_child(reward)
	var bar := Ui.bar(Ui.MINT, 12)
	bar.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	rows.add_child(bar)
	return {"card": card, "text": text, "reward": reward, "bar": bar}


func _build_menu() -> void:
	_menu = Ui.row(12)
	_menu.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_menu.offset_right = -24
	_menu.offset_bottom = -22
	_menu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_play.add_child(_menu)
	for item: Array in [["업그레이드", "up_shop", "1", Ui.PINK, open_upgrades], ["도감", "ui_album", "2", Ui.LILAC, open_album], ["설정", "ui_settings", "3", Ui.SKY, open_settings]]:
		var button := Ui.button("%s" % item[0], item[3], 20)
		button.icon = Ui.texture(item[1])
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.custom_minimum_size = Vector2(122, 116)
		button.pressed.connect(item[4])
		_menu.add_child(button)
		var key := Ui.label(item[2], 16, Color.WHITE)
		key.position = Vector2(12, 5)
		button.add_child(key)
		if item[2] == "1":
			_dot = Panel.new()
			_dot.add_theme_stylebox_override("panel", Ui.box(Color("ff6f8f"), 13, 0, 4))
			_dot.size = Vector2(28, 28)
			_dot.position = Vector2(102, -8)
			_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(_dot)


func _build_hint() -> void:
	var rows := Ui.column(10)
	rows.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	rows.offset_bottom = -34
	rows.grow_horizontal = Control.GROW_DIRECTION_BOTH
	rows.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_play.add_child(rows)
	_work_card = Ui.panel(Color(1, 0.98, 0.965, 0.95), 22, 14, 8)
	_work_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_work_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rows.add_child(_work_card)
	var work := Ui.column(8)
	_work_card.add_child(work)
	_work = Ui.label("", 24, Ui.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_work.custom_minimum_size.x = 300
	work.add_child(_work)
	_work_bar = Ui.bar(Ui.GOLD, 16)
	work.add_child(_work_bar)
	_hint_card = Ui.panel(Color(1, 0.98, 0.965, 0.95), 26, 14, 10)
	_hint_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rows.add_child(_hint_card)
	var line := Ui.row(12)
	_hint_card.add_child(line)
	_compass = Compass.new()
	line.add_child(_compass)
	_hint = Ui.label("", 26, Ui.INK, HORIZONTAL_ALIGNMENT_CENTER)
	line.add_child(_hint)


## 별이나 동전이 지갑에 닿을 때 칸이 통통 튄다.
func bump(chip: String) -> void:
	var card := _money_card if chip == "star" else _coin_chip
	card.pivot_offset = card.size / 2.0
	card.scale = Vector2.ONE * 1.1
	var tween := card.create_tween()
	tween.tween_property(card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_crosshair() -> void:
	_crosshair = Panel.new()
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_crosshair.size = Vector2(12, 12)
	_crosshair.position -= Vector2(6, 6)
	_crosshair.pivot_offset = Vector2(6, 6)
	_play.add_child(_crosshair)
	set_aimed(false)


func set_crosshair(shown: bool) -> void:
	_crosshair.visible = shown


## 클릭할 수 있는 것을 바라보면 가운데 점이 커진다.
func set_aimed(aimed: bool) -> void:
	if _crosshair.has_meta("aimed") and _crosshair.get_meta("aimed") == aimed:
		return
	_crosshair.set_meta("aimed", aimed)
	_crosshair.add_theme_stylebox_override("panel", Ui.box(Ui.PINK if aimed else Color(1, 1, 1, 0.9), 6, 0, 2, Color(0.36, 0.29, 0.41, 0.55)))
	_crosshair.scale = Vector2.ONE * (1.7 if aimed else 1.0)


## 가까이 있는 설비가 하는 일을 보여 준다. 글이 비어 있으면 숨긴다.
func set_work(text: String, progress: float) -> void:
	_work_card.visible = not text.is_empty()
	_work.text = text
	_work_bar.visible = progress >= 0.0
	_work_bar.value = progress


func _build_machine() -> void:
	_machine_card = Ui.panel(Color(1, 0.98, 0.965, 0.95), 28, 14, 12)
	_machine_card.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_machine_card.offset_bottom = -28
	_machine_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_machine_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_machine_card.visible = false
	_play.add_child(_machine_card)
	var row := Ui.row(20)
	_machine_card.add_child(row)
	var texts := Ui.column(2)
	row.add_child(texts)
	var top := Ui.row(14)
	texts.add_child(top)
	_machine_title = Ui.label("", 28)
	top.add_child(_machine_title)
	_machine_status = Ui.label("", 21, Color("a68bd0"))
	top.add_child(_machine_status)
	_machine_hint = Ui.label("", 20, Ui.SOFT)
	texts.add_child(_machine_hint)
	var leave := Ui.button("나가기 Esc", Ui.LILAC, 21)
	leave.pressed.connect(func() -> void: leave_pressed.emit())
	row.add_child(leave)
	_pop = Ui.outlined(Ui.label("", 56, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER), Color("5c4a68"), 16)
	_pop.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_pop.offset_bottom = -136
	_pop.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pop.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_pop.modulate.a = 0.0
	_play.add_child(_pop)


func _build_toasts() -> void:
	_toasts = Ui.column(8)
	_toasts.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toasts.offset_top = 24
	_toasts.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.add_child(_toasts)


func _build_title() -> void:
	_title = Control.new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.mouse_filter = Control.MOUSE_FILTER_STOP
	_title.visible = false
	_root.add_child(_title)
	var rows := Ui.column(18)
	rows.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	rows.offset_bottom = -44
	rows.grow_horizontal = Control.GROW_DIRECTION_BOTH
	rows.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_title.add_child(rows)
	var name_rows := Ui.column(12)
	name_rows.set_anchors_preset(Control.PRESET_CENTER_TOP)
	name_rows.offset_top = 26
	name_rows.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_title.add_child(name_rows)
	name_rows.add_child(Ui.outlined(Ui.label("Grip & Grow", 128, Color("ff8fb3"), HORIZONTAL_ALIGNMENT_CENTER), Color.WHITE, 36))
	name_rows.add_child(Ui.outlined(Ui.label("인형을 뽑아 가게를 키워요", 34, Ui.INK, HORIZONTAL_ALIGNMENT_CENTER), Color.WHITE, 14))


func show_title(has_save: bool) -> void:
	_play.visible = false
	_toasts.visible = false
	_title.visible = true
	var rows := _title.get_child(0)
	for child in rows.get_children():
		child.queue_free()
	var start := Ui.button("이어서 하기" if has_save else "시작하기", Ui.PINK, 36)
	start.custom_minimum_size = Vector2(340, 88)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start.pressed.connect(func() -> void: start_pressed.emit())
	rows.add_child(start)
	if has_save:
		var info := Ui.outlined(Ui.label("%s · 인형 %s개 · %s" % [Data.SHOPS[Game.level("shop")], Data.comma(Game.total_dolls), Data.star(Game.money)], 24, Ui.INK, HORIZONTAL_ALIGNMENT_CENTER), Color.WHITE, 10)
		rows.add_child(info)


func hide_title() -> void:
	_title.visible = false
	_toasts.visible = true
	_play.visible = true


func set_play_visible(value: bool) -> void:
	_play.visible = value


func title_open() -> bool:
	return _title.visible


func _build_fade() -> void:
	_fade = ColorRect.new()
	_fade.color = Color("ffe6ee")
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	_root.add_child(_fade)
	_fade_label = Ui.label("", 64, Ui.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_fade_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.add_child(_fade_label)


## 화면을 덮은 동안 action을 실행하고 다시 보여 준다.
func transition(text: String, action: Callable) -> void:
	_fade_label.text = text
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, 0.35)
	tween.tween_callback(action)
	tween.tween_interval(1.1)
	tween.tween_property(_fade, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func() -> void: _fade.mouse_filter = Control.MOUSE_FILTER_IGNORE)


func _build_goal_window() -> void:
	_goal_window = GameWindow.new()
	_root.add_child(_goal_window)
	_goal_window.setup("목표 달성!", "ui_goal", Vector2(760, 480))
	_goal_window.closed.connect(func() -> void: window_changed.emit())


func _on_goal() -> void:
	var body := _goal_window.body
	while body.get_child_count() > 1:
		var child := body.get_child(1)
		body.remove_child(child)
		child.queue_free()
	var hours := int(Game.play_seconds / 3600.0)
	var minutes := int(Game.play_seconds / 60.0) % 60
	var kinds := Game.collected.filter(func(count: int) -> bool: return count > 0).size()
	body.add_child(Ui.label("인형 %s개를 모두 뽑았어요!" % Data.comma(Data.GOAL), 40, Color("ff7fa5"), HORIZONTAL_ALIGNMENT_CENTER))
	for line in ["걸린 시간  %d시간 %d분" % [hours, minutes], "번 스타  %s" % Data.star(Game.total_earned), "모은 인형  %d / %d종" % [kinds, Data.DOLLS.size()], "마친 미션  %d개" % Game.missions_done]:
		body.add_child(Ui.label(line, 28, Ui.INK, HORIZONTAL_ALIGNMENT_CENTER))
	body.add_child(Ui.label("가게는 계속 운영할 수 있어요.", 22, Ui.SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	close_windows()
	_goal_window.open()
	Sfx.play("mission")
	window_changed.emit()


# ------------------------------------------------------------------ 갱신
func refresh_wallet() -> void:
	var card := Game.level("card") > 0
	_bill_chip.visible = not card
	_bill.text = Data.won(Game.bill)
	_bill_chip.modulate.a = 1.0 if Game.bill > 0 else 0.6
	_coins.text = "신용카드" if card else Data.credit(maxi(0, Game.coins - credits_on_the_way))
	_coin_chip.modulate.a = 1.0 if card or Game.coins >= Data.PLAY_COST else 0.6
	_bag.text = "%d / %d" % [Game.bag.size(), Game.bag_size()]
	_bag.add_theme_color_override("font_color", Color("ff6f8f") if Game.bag.size() >= Game.bag_size() else Ui.INK)


func refresh_goal() -> void:
	_goal.text = "인형 %s / %s개" % [Data.comma(Game.total_dolls), Data.comma(Data.GOAL)]
	_goal_bar.value = float(Game.total_dolls) / Data.GOAL


func refresh_missions() -> void:
	for i in _mission_cards.size():
		var parts: Dictionary = _mission_cards[i]
		if i >= Game.missions.size():
			continue
		var mission := Game.missions[i]
		(parts.text as Label).text = Game.mission_text(mission)
		(parts.reward as Label).text = "+" + Data.star(mission.reward)
		(parts.bar as ProgressBar).value = mission.now / mission.goal


func _on_mission_done(index: int, reward: float) -> void:
	Sfx.play("mission")
	toast("미션 완료! +%s" % Data.star(reward), Color("ffb84d"), "ui_mission")
	Ui.pop(_mission_cards[index].card, 1.06)


## angle은 목적지 방향(라디안, 0이 정면). NAN이면 화살표를 숨긴다.
func set_hint(text: String, angle := NAN) -> void:
	_hint_card.visible = not text.is_empty()
	_hint.text = text
	_compass.visible = not is_nan(angle)
	if _compass.visible:
		_compass.angle = angle


func show_machine(machine: Machine) -> void:
	_machine_card.visible = machine != null
	_menu.visible = machine == null
	if machine:
		var info: Dictionary = Data.MACHINES[machine.kind]
		_machine_title.text = info.name
		_machine_title.add_theme_color_override("font_color", info.color)
		_machine_status.text = machine.status()
		_machine_hint.text = info.hint
	else:
		_pop.modulate.a = 0.0


func update_machine(machine: Machine) -> void:
	var text := machine.status()
	if _machine_status.text != text:
		_machine_status.text = text


func pop_message(text: String, color: Color) -> void:
	_pop.text = text
	_pop.add_theme_color_override("font_color", color.lightened(0.35))
	_pop.add_theme_color_override("font_outline_color", color.darkened(0.45))
	if _pop_tween:
		_pop_tween.kill()
	_pop.modulate.a = 1.0
	_pop.reset_size()
	_pop.pivot_offset = _pop.size / 2
	_pop.scale = Vector2.ONE * 0.6
	_pop_tween = create_tween()
	_pop_tween.tween_property(_pop, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pop_tween.tween_interval(0.6)
	_pop_tween.tween_property(_pop, "modulate:a", 0.0, 0.3)


func toast(text: String, color: Color, picture := "") -> void:
	if _toasts.get_child_count() > 3:
		_toasts.get_child(0).queue_free()
	var card := Ui.panel(Color(1, 0.985, 0.97, 0.97), 24, 12, 12)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := Ui.row(10)
	card.add_child(row)
	if picture:
		row.add_child(Ui.icon(picture, 52))
	row.add_child(Ui.label(text, 25, color.darkened(0.22)))
	_toasts.add_child(card)
	card.modulate.a = 0.0
	var tween := card.create_tween()
	tween.tween_property(card, "modulate:a", 1.0, 0.15)
	tween.tween_interval(2.4)
	tween.tween_property(card, "modulate:a", 0.0, 0.35)
	tween.tween_callback(card.queue_free)


func _on_album(doll: int, step: int) -> void:
	var info := Data.DOLLS[doll]
	var text := "새 인형 %s! 수입 +%d%%p" % [info.name, Data.ALBUM_BONUS[step]] if step == 0 else "%s %d개 달성! 수입 +%d%%p" % [info.name, Data.ALBUM_STEPS[step], Data.ALBUM_BONUS[step]]
	toast(text, Data.GRADE_COLORS[info.grade], "doll_" + info.id)


# ------------------------------------------------------------------ 창
func open_window() -> GameWindow:
	for window: GameWindow in [upgrades, album, settings, _goal_window]:
		if window.visible:
			return window
	return null


func close_windows() -> void:
	for window: GameWindow in [upgrades, album, settings, _goal_window]:
		window.close()


func _toggle(window: GameWindow) -> void:
	var was_open := window.visible
	close_windows()
	if not was_open:
		window.open()
	window_changed.emit()


func open_upgrades() -> void:
	_toggle(upgrades)


func open_album() -> void:
	_toggle(album)


func open_settings() -> void:
	_toggle(settings)
