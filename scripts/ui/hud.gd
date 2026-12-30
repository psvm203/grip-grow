class_name Hud
extends CanvasLayer
## 화면에 항상 보이는 정보와 창 관리.

signal start_pressed
signal restart_pressed
signal leave_pressed
signal window_changed

var upgrades: UpgradeWindow
var album: AlbumWindow
var settings: SettingsWindow
var together: TogetherWindow
var drawer: DrawerPanel
var ending: Ending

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
var _coins: Label
var _coin_chip: PanelContainer
var _people: VBoxContainer
var _goal: Label
var _percent: Label
var _goal_bar: ProgressBar
var _trophy_row: Control
var _trophy_bar: ProgressBar
var _trophy_goal: Label
var _missions: VBoxContainer
var _mission_cards: Array[Dictionary] = []
var _menu: HBoxContainer
var _dot: Panel
## 도감에 새로 생긴 것이 있으면 켜는 점과, 새로 생긴 쪽(AlbumWindow.TABS의 번호).
var _album_dot: Panel
var _album_news := 0
var _hint: Label
var _hint_card: PanelContainer
var _compass: Compass
var _work_card: PanelContainer
var _work: Label
var _work_icon: TextureRect
var _work_bar: ProgressBar
var _crosshair: Panel
var _machine_card: PanelContainer
var _machine_title: Label
var _corks: Array[TextureRect] = []
var _machine_hint: Label
var _pop: Label
var _toasts: VBoxContainer
var _fever: Control
var _fever_bar: ProgressBar
var _fever_label: Label
var _fever_edge: ColorRect
var _lucky: PanelContainer
var _lucky_label: Label
var _contest: PanelContainer
var _contest_time: Label
var _contest_score: Label
var _order: PanelContainer
var _order_icon: TextureRect
var _order_label: Label
var _title: Control
var _fade: ColorRect
var _fade_label: Label
var _dot_wait := 0.0
var _pop_tween: Tween
var _fade_tween: Tween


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
	_build_fever()
	drawer = DrawerPanel.new()
	_root.add_child(drawer)
	upgrades = UpgradeWindow.new()
	album = AlbumWindow.new()
	settings = SettingsWindow.new()
	for window: GameWindow in [upgrades, album, settings]:
		_root.add_child(window)
		window.closed.connect(func() -> void: window_changed.emit())
	_build_toasts()
	_build_title()
	# 제목 화면에서도 열 수 있게 제목보다 위에 둔다.
	together = TogetherWindow.new()
	_root.add_child(together)
	together.closed.connect(func() -> void: window_changed.emit())
	together.room_opened.connect(func() -> void:
		if title_open():
			start_pressed.emit())
	ending = Ending.new()
	_root.add_child(ending)
	ending.closed.connect(func() -> void: window_changed.emit())
	_build_fade()
	Game.wallet_changed.connect(refresh_wallet)
	Game.upgraded.connect(func(id: String) -> void:
		refresh_wallet()
		if id == "order":
			refresh_order())
	Game.doll_won.connect(func(_doll: int, _kind: String) -> void: refresh_goal())
	Game.missions_changed.connect(refresh_missions)
	Game.mission_done.connect(_on_mission_done)
	Game.sticker_won.connect(_on_sticker_won)
	Game.album_reached.connect(_on_album)
	Game.goal_reached.connect(_on_goal)
	Game.order_changed.connect(func(_happy: bool) -> void: refresh_order())
	Net.room_changed.connect(_on_room)
	Net.score_changed.connect(_on_score)
	Net.person_came.connect(func(who: String) -> void: toast("%s 님이 들어왔어요!" % who, Color("5fb98e"), "ui_friends"))
	Net.person_gone.connect(func(who: String) -> void: toast("%s 님이 나갔어요" % who, Ui.SOFT, "ui_friends"))
	Net.bought.connect(_on_friend_bought)
	refresh_all()


func refresh_all() -> void:
	_shown_money = Game.money
	_money.text = Data.short(Game.money)
	refresh_wallet()
	refresh_goal()
	refresh_missions()
	refresh_order()
	if Game.total_dolls == 0:
		_album_dot.visible = false


func _process(delta: float) -> void:
	var money := maxf(0.0, Game.money - stars_on_the_way)
	if _shown_money != money:
		_shown_money = lerpf(_shown_money, money, 1.0 - exp(-delta * 14.0))
		if absf(_shown_money - money) < maxf(0.5, money * 0.0005):
			_shown_money = money
		_money.text = Data.short(roundf(_shown_money))
	_dot_wait -= delta
	if _dot_wait <= 0.0:
		_dot_wait = 0.3
		_dot.visible = UpgradeWindow.any_affordable()
	_update_fever(delta)
	_update_lucky()
	_update_contest()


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
	_coin_chip = Ui.panel(Color("f1f3fd"), 20, 8, 6)
	_coin_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips.add_child(_coin_chip)
	var line := Ui.row(6)
	_coin_chip.add_child(line)
	line.add_child(Ui.icon("ui_credit", 38))
	_coins = Ui.label("", 24)
	line.add_child(_coins)
	_lucky = Ui.panel(Color(1, 0.98, 0.93, 0.95), 22, 8, 4)
	_lucky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lucky.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_lucky)
	var luck := Ui.row(6)
	_lucky.add_child(luck)
	luck.add_child(Ui.icon("ui_star", 38))
	_lucky_label = Ui.label("", 22, Color("c98a1e"))
	luck.add_child(_lucky_label)
	luck.add_child(Ui.label(" ", 4))
	_contest = Ui.panel(Color(1, 0.96, 0.975, 0.95), 22, 8, 4)
	_contest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contest.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_contest)
	var match_line := Ui.row(6)
	_contest.add_child(match_line)
	match_line.add_child(Ui.icon("ui_bell", 40))
	_contest_time = Ui.label("", 26, Color("e0668a"))
	match_line.add_child(_contest_time)
	_contest_score = Ui.label("", 22)
	match_line.add_child(_contest_score)
	match_line.add_child(Ui.label(" ", 4))
	_order = Ui.panel(Color(1, 0.98, 0.965, 0.95), 22, 8, 8)
	_order.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_order.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_order)
	var order := Ui.row(6)
	_order.add_child(order)
	_order_icon = Ui.icon("prop_gift", 60)
	order.add_child(_order_icon)
	_order_label = Ui.label("", 26, Color("e0668a"))
	order.add_child(_order_label)
	order.add_child(Ui.label(" ", 4))
	_people = Ui.column(6)
	column.add_child(_people)


## 함께하는 사람을 색과 이름으로 보여 준다. 혼자일 때는 숨긴다.
func _on_room() -> void:
	_list_people()
	# 여럿일 때만 살 수 있는 업그레이드가 나타나거나 사라진다.
	if upgrades.visible:
		upgrades.refresh()


## 함께하는 사람의 이름과 뽑은 인형 수. 가장 많이 뽑은 사람은 왕관을 쓴다.
func _list_people() -> void:
	Ui.clear(_people)
	if Net.people.size() > 1:
		var champion := Net.champion()
		for id: int in Net.people:
			var chip := Ui.panel(Color(1, 0.98, 0.965, 0.92), 18, 6, 4)
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			var line := Ui.row(8)
			chip.add_child(line)
			line.add_child(Ui.dot(Net.color_of(id)))
			line.add_child(Ui.label(Net.name_of(id) + ("(나)" if id == Net.my_id() else "") + " ", 20))
			if Net.people[id].won > 0:
				line.add_child(Ui.label("%d " % Net.people[id].won, 20, Color("c98a1e")))
			if id == champion:
				line.add_child(Ui.icon("wear_crown", 28))
			_people.add_child(chip)


## 이만큼 뽑은 뒤부터 뽑기왕이 바뀌면 알려 준다.
const CROWN_NEWS := 5
## 피버 타임이 이만큼(초) 남으면 숫자로 센다.
const FEVER_LAST := 5
## 한 번에 보여 주는 알림 수. 기계를 조작하는 동안에는 가리지 않게 조금만 보여 준다.
const TOASTS := 4
const TOASTS_PLAYING := 2


func _on_score(crowned: bool) -> void:
	_list_people()
	var champion := Net.champion()
	if crowned and champion and Net.people[champion].won >= CROWN_NEWS:
		toast("%s 뽑기왕이 되었어요!" % ("내가" if champion == Net.my_id() else Net.name_of(champion) + " 님이"), Net.color_of(champion), "wear_crown")


func _on_friend_bought(id: String, by: int) -> void:
	if id != "shop":
		toast("%s 님이 %s 샀어요" % [Net.name_of(by), Data.with_eul(Data.title(id, Game.level(id) - 1))], Color("b07ad0"), Data.picture(id, Game.level(id) - 1))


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
	var line := Ui.row(8)
	texts.add_child(line)
	_goal = Ui.label("", 22)
	_goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_goal)
	_percent = Ui.label("", 22, Color("c98a1e"))
	line.add_child(_percent)
	_goal_bar = Ui.bar(Ui.GOLD, 16)
	texts.add_child(_goal_bar)
	# 다음 트로피까지 얼마나 남았는지는 작은 막대로 보여 준다.
	_trophy_row = Ui.row(6)
	texts.add_child(_trophy_row)
	_trophy_bar = Ui.bar(Color("ff9dbd"), 8)
	_trophy_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trophy_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_trophy_row.add_child(_trophy_bar)
	_trophy_goal = Ui.label("", 17, Color("d9658f"))
	_trophy_row.add_child(_trophy_goal)
	_trophy_row.add_child(Ui.icon("ui_goal", 22))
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
	# 스타를 모으는 미션은 숫자 앞에 별을 붙인다.
	var star := Ui.icon("ui_star", 24)
	line.add_child(star)
	var text := Ui.label("", 19)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.clip_text = true
	line.add_child(text)
	var tail := Ui.row(8)
	rows.add_child(tail)
	var bar := Ui.bar(Ui.MINT, 12)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	tail.add_child(bar)
	var reward := Ui.label("", 19, Color("c98a1e"))
	tail.add_child(reward)
	tail.add_child(Ui.icon("ui_star", 24))
	return {"card": card, "star": star, "text": text, "reward": reward, "bar": bar, "type": ""}


func _build_menu() -> void:
	_menu = Ui.row(12)
	_menu.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_menu.offset_right = -24
	_menu.offset_bottom = -22
	_menu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_play.add_child(_menu)
	for item: Array in [["업그레이드", "up_shop", "1", Ui.PINK, open_upgrades], ["도감", "ui_album", "2", Ui.LILAC, open_album], ["설정", "ui_settings", "3", Ui.SKY, open_settings], ["함께하기", "ui_friends", "4", Ui.MINT, open_together]]:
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
			_dot = _add_dot(button)
		elif item[2] == "2":
			_album_dot = _add_dot(button)


## 단추 모서리에 볼 것이 있다고 알리는 점을 붙인다.
func _add_dot(button: Button) -> Panel:
	var dot := Panel.new()
	dot.add_theme_stylebox_override("panel", Ui.box(Color("ff6f8f"), 13, 0, 4))
	dot.size = Vector2(28, 28)
	dot.position = Vector2(102, -8)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.visible = false
	button.add_child(dot)
	return dot


func _tell_album(tab: int) -> void:
	_album_dot.visible = true
	_album_news = tab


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
	var top := Ui.row(8)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.custom_minimum_size.x = 300
	work.add_child(top)
	_work_icon = Ui.icon("ui_credit", 34)
	top.add_child(_work_icon)
	_work = Ui.label("", 24, Ui.INK, HORIZONTAL_ALIGNMENT_CENTER)
	top.add_child(_work)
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


## 업그레이드 단추를 통통 튀게 해서 눌러 보라고 알려 준다.
func point_upgrades(shown: bool) -> void:
	var button := _menu.get_child(0) as Button
	button.pivot_offset = button.size / 2.0
	button.scale = Vector2.ONE * (1.0 + 0.09 * absf(sin(Time.get_ticks_msec() / 260.0)) if shown else 1.0)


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
func set_work(text: String, progress: float, picture := "") -> void:
	_work_card.visible = not text.is_empty()
	_work.text = text
	_work_icon.visible = not picture.is_empty()
	if picture:
		_work_icon.texture = Ui.texture(picture)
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
	# 사격과 농구에서 남은 코르크와 공은 글 대신 그림으로 보여 준다.
	var corks := Ui.row(2)
	top.add_child(corks)
	for i in Data.CORK_COUNT[-1]:
		var cork := Ui.icon("ui_cork", 30)
		corks.add_child(cork)
		_corks.append(cork)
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


## 피버 타임: 화면 가장자리의 무지갯빛과, 위쪽의 남은 시간.
func _build_fever() -> void:
	_fever_edge = ColorRect.new()
	_fever_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fever_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fever_edge.material = ShaderMaterial.new()
	(_fever_edge.material as ShaderMaterial).shader = load("res://shaders/fever_edge.gdshader")
	_play.add_child(_fever_edge)
	_play.move_child(_fever_edge, 0)
	_fever = Ui.column(2)
	_fever.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_fever.offset_top = 14
	_fever.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_play.add_child(_fever)
	_fever_label = Ui.outlined(Ui.label("피버 타임!", 58, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER), Color.WHITE, 16)
	_fever.add_child(_fever_label)
	_fever_bar = Ui.bar(Ui.PINK, 18)
	_fever_bar.custom_minimum_size.x = 380
	_fever.add_child(_fever_bar)
	var perks := Ui.outlined(Ui.label("인형이 두 개씩, 크레딧은 공짜!", 24, Ui.INK, HORIZONTAL_ALIGNMENT_CENTER), Color.WHITE, 10)
	_fever.add_child(perks)
	_fever.visible = false
	_fever_edge.visible = false


func _update_lucky() -> void:
	_lucky.visible = not Game.lucky.is_empty()
	if _lucky.visible:
		var left := ceili(Game.lucky_left)
		_lucky_label.text = "%s ×%d  %d:%02d" % [Data.MACHINES[Game.lucky].name, Data.LUCKY_COPIES, left / 60, left % 60]


## 뽑기 대회의 남은 시간과 내가 뽑은 인형 수. 여럿이면 가장 많이 뽑은 사람을, 혼자면 기록을 함께 보여 준다.
func _update_contest() -> void:
	_contest.visible = not Game.contest.is_empty()
	if not _contest.visible:
		return
	var left := ceili(Game.contest_left)
	_contest_time.text = "%d:%02d" % [left / 60, left % 60]
	_contest_time.pivot_offset = _contest_time.size / 2.0
	_contest_time.scale = Vector2.ONE * (1.0 + (0.12 * absf(sin(Game.contest_left * PI)) if left <= 10 else 0.0))
	var scores: Dictionary = Game.contest.scores
	var text := " %d개" % int(scores.get(Net.my_id(), 0))
	if Net.people.size() > 1:
		var first := top_of(scores)
		if first:
			text += "  1등 %s %d개" % [Net.name_of(first), scores[first]]
	elif Game.contest_best > 0:
		text += "  기록 %d개" % Game.contest_best
	_contest_score.text = text


## 가장 많이 뽑은 사람. 아무도 뽑지 못했으면 0.
static func top_of(scores: Dictionary) -> int:
	var first := 0
	for id: int in scores:
		if first == 0 or scores[id] > scores[first]:
			first = id
	return first


func _update_fever(delta: float) -> void:
	var on := Game.in_fever()
	var edge := _fever_edge.material as ShaderMaterial
	var power := move_toward(float(edge.get_shader_parameter("power") if edge.get_shader_parameter("power") else 0.0), float(on), delta * 2.0)
	edge.set_shader_parameter("power", power)
	_fever_edge.visible = power > 0.0
	_fever.visible = on
	# 알림이 남은 시간과 겹치지 않게 비켜 준다.
	_toasts.offset_top = 150.0 if on and _play.visible else 24.0
	if not on:
		return
	var time := Time.get_ticks_msec() / 1000.0
	var color := Color.from_hsv(fposmod(time * 0.4, 1.0), 0.55, 1.0)
	_fever_bar.value = Game.glow()
	(_fever_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = color
	_fever_label.add_theme_color_override("font_color", color.darkened(0.12))
	_fever_label.pivot_offset = _fever_label.size / 2.0
	_fever_label.scale = Vector2.ONE * (1.0 + 0.05 * absf(sin(time * 6.5)))
	# 끝나기 직전에는 남은 시간을 크게 센다.
	var last := Game.fever_left <= FEVER_LAST
	_fever_label.text = str(ceili(Game.fever_left)) if last else "피버 타임!"
	if last:
		_fever_label.scale = Vector2.ONE * (1.0 + 0.5 * pow(fposmod(Game.fever_left, 1.0), 3.0))


## 손님이 기다리는 인형과 값의 배수.
func refresh_order() -> void:
	_order.visible = not Game.order.is_empty()
	if _order.visible:
		_order_icon.texture = Ui.texture("doll_" + String(Data.DOLLS[int(Game.order.doll)].id))
		_order_label.text = "값 ×%d" % Game.order_price()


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


## notice는 친구의 방에서 나온 까닭처럼 제목 화면에서 알려 줄 말이다.
func show_title(has_save: bool, notice := "") -> void:
	_play.visible = false
	_toasts.visible = false
	_title.visible = true
	var rows := _title.get_child(0)
	for child in rows.get_children():
		child.queue_free()
	if notice:
		var note := Ui.panel(Color(1, 0.985, 0.97, 0.97), 24, 14, 10)
		note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		note.add_child(Ui.label(notice, 26))
		rows.add_child(note)
	var start := Ui.button("이어서 하기" if has_save else "시작하기", Ui.PINK, 36)
	start.custom_minimum_size = Vector2(340, 88)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start.pressed.connect(func() -> void: start_pressed.emit())
	rows.add_child(start)
	if has_save:
		var info := Ui.row(6)
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		rows.add_child(info)
		info.add_child(Ui.outlined(Ui.label("%s · 인형 %s개 ·" % [Data.SHOPS[Game.level("shop")], Data.comma(Game.total_dolls)], 24), Color.WHITE, 10))
		info.add_child(Ui.icon("ui_star", 30))
		info.add_child(Ui.outlined(Ui.label(Data.short(Game.money), 24), Color.WHITE, 10))
	var friends := Ui.button("함께하기", Ui.MINT, 26)
	friends.custom_minimum_size = Vector2(340, 62)
	friends.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	friends.pressed.connect(open_together)
	rows.add_child(friends)
	if has_save:
		var fresh := Ui.button("새로하기", Ui.LILAC, 26)
		fresh.custom_minimum_size = Vector2(340, 62)
		fresh.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		rows.add_child(fresh)
		# 기록이 사라지므로 한 번 더 확인한다.
		var sure := [false]
		fresh.pressed.connect(func() -> void:
			if sure[0]:
				fresh.disabled = true
				restart_pressed.emit()
				return
			sure[0] = true
			fresh.text = "기록을 지우고 새로 할까요?"
			Ui.paint_button(fresh, Color("f0a3ad")))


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


## 화면을 덮은 동안 action을 실행하고 다시 보여 준다. at_once가 참이면 곧바로 덮는다.
func transition(text: String, action: Callable, at_once := false) -> void:
	_fade_label.text = text
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	if _fade_tween and _fade_tween.is_valid():
		# 앞의 전환이 하려던 일은 마저 한다.
		_fade_tween.custom_step(10.0)
		_fade_tween.kill()
	var tween := create_tween()
	_fade_tween = tween
	if at_once:
		_fade.modulate.a = 1.0
	else:
		tween.tween_property(_fade, "modulate:a", 1.0, 0.35)
	if action.is_valid():
		tween.tween_callback(action)
	tween.tween_interval(1.1)
	tween.tween_property(_fade, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func() -> void: _fade.mouse_filter = Control.MOUSE_FILTER_IGNORE)


func _on_goal() -> void:
	close_windows()
	ending.open()
	window_changed.emit()


# ------------------------------------------------------------------ 갱신
func refresh_wallet() -> void:
	_coin_chip.visible = Game.level("card") == 0
	_coins.text = Data.comma(maxi(0, Game.coins - credits_on_the_way))
	_coin_chip.modulate.a = 1.0 if Game.can_play() else 0.6


func refresh_goal() -> void:
	_goal.text = "인형 %s / %s" % [Data.comma(Game.total_dolls), Data.comma(Data.GOAL)]
	var done := minf(1.0, float(Game.total_dolls) / Data.GOAL)
	_percent.text = "%.1f%%" % (floorf(done * 1000.0) / 10.0)
	_goal_bar.value = done
	var next := Game.trophies()
	_trophy_row.visible = next < Data.TROPHIES.size()
	if _trophy_row.visible:
		var from: int = Data.TROPHIES[next - 1][0] if next > 0 else 0
		_trophy_bar.value = float(Game.total_dolls - from) / (Data.TROPHIES[next][0] - from)
		_trophy_goal.text = Data.comma(Data.TROPHIES[next][0])


func refresh_missions() -> void:
	for i in _mission_cards.size():
		var parts: Dictionary = _mission_cards[i]
		if i >= Game.missions.size():
			continue
		var mission := Game.missions[i]
		if parts.type != mission.type:
			# 새 미션이 오면 톡 튄다.
			if parts.type:
				Ui.pop(parts.card, 1.06)
			parts.type = mission.type
		(parts.star as Control).visible = mission.type == "earn"
		(parts.text as Label).text = Game.mission_text(mission)
		(parts.reward as Label).text = "+" + Data.short(mission.reward)
		(parts.bar as ProgressBar).value = mission.now / mission.goal


func _on_mission_done(_index: int, reward: float) -> void:
	Sfx.play("mission")
	toast("미션 완료! +%s" % Data.short(reward), Color("ffb84d"), "ui_mission", "ui_star")


func _on_sticker_won(type: String, step: int, stars: float) -> void:
	Sfx.play("fanfare_new", -3.0)
	_tell_album(1)
	var info: Array = Data.STICKERS[type]
	toast("%s 스티커! %s +%s" % [Data.STICKER_NAMES[step], info[1] % info[2][step], Data.short(stars)], Data.STICKER_COLORS[step].darkened(0.22), info[0], "ui_star")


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
		for cork in _corks:
			cork.texture = Ui.texture("ui_ball" if machine.kind == "hoop" else "ui_cork")
			cork.visible = false
		update_machine(machine)
		_machine_hint.text = info.hint
	else:
		_pop.modulate.a = 0.0


func update_machine(machine: Machine) -> void:
	var shots := machine.shots()
	if shots.is_empty():
		return
	for i in _corks.size():
		_corks[i].visible = i < shots[1]
		_corks[i].modulate.a = 1.0 if i < shots[0] else 0.2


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


## picture는 글 앞에, tail은 글 뒤에 붙일 아이콘이다.
func toast(text: String, color: Color, picture := "", tail := "") -> void:
	while _toasts.get_child_count() >= (TOASTS_PLAYING if _machine_card.visible else TOASTS):
		var oldest := _toasts.get_child(0)
		_toasts.remove_child(oldest)
		oldest.queue_free()
	var card := Ui.panel(Color(1, 0.985, 0.97, 0.97), 24, 12, 12)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := Ui.row(10)
	card.add_child(row)
	if picture:
		row.add_child(Ui.icon(picture, 52))
	row.add_child(Ui.label(text, 25, color.darkened(0.22)))
	if tail:
		row.add_child(Ui.icon(tail, 34))
	_toasts.add_child(card)
	card.modulate.a = 0.0
	var tween := card.create_tween()
	tween.tween_property(card, "modulate:a", 1.0, 0.15)
	tween.tween_interval(2.4)
	tween.tween_property(card, "modulate:a", 0.0, 0.35)
	tween.tween_callback(card.queue_free)


func _on_album(doll: int, step: int) -> void:
	_tell_album(0)
	var info := Data.DOLLS[doll]
	var bonus := Game.album_bonus(doll, step)
	var text := "새 인형 %s! 수입 +%d%%p" % [info.name, bonus] if step == 0 else "%s %d개 달성! 수입 +%d%%p" % [info.name, Data.ALBUM_STEPS[step], bonus]
	if not Data.is_shiny(doll) and Data.ALBUM_STEPS[step] == DollStories.SECRET_AT:
		text += " 비밀 이야기도 열렸어요"
	toast(text, Data.GRADE_COLORS[info.grade], "doll_" + info.id)


# ------------------------------------------------------------------ 창
func open_window() -> GameWindow:
	for window: GameWindow in [upgrades, album, settings, together, ending]:
		if window.visible:
			return window
	return null


func close_windows() -> void:
	for window: GameWindow in [upgrades, album, settings, together, ending]:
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
	if _album_dot.visible:
		album.show_tab(_album_news)
	_album_dot.visible = false
	_toggle(album)


func open_settings() -> void:
	_toggle(settings)


func open_together() -> void:
	_toggle(together)
