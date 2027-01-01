class_name UpgradeWindow
extends GameWindow
## 카테고리별 업그레이드 목록. 아직 살 수 없게 잠긴 업그레이드는 보여 주지 않는다. 먼저 살 것이 정해진 업그레이드는 그 조건과 함께 보여 준다.

const TAB_ICONS := {
	"move": "up_speed_3", "money": "up_coin", "doll": "up_price", "claw": "up_claw_legs",
	"push": "up_push_force", "dart": "up_dart_count", "gun": "up_gun_power", "clip": "up_clip_loose", "yut": "up_yut_speed",
	"bowl": "up_bowl_size", "hoop": "up_hoop_size", "fight": "up_fight_rage", "shop": "up_shop",
}
## 스타를 보여 주는 칸 바로 아래에, 왼쪽 끝을 맞추어 놓는다.
const PLACE := Vector2(24, 118)
## 카드 안에서 제목과 설명, 단계 변화를 적는 자리의 폭. 글이 길면 줄을 바꾸거나 작게 적어 카드 밖으로 나가지 않게 한다.
const TEXT_WIDTH := 292.0
const CHANGE_WIDTH := 200.0
const LOCK_WIDTH := 42.0

var category := "move"
var _tabs := {}
var _dots := {}
## 카테고리마다 카드를 한 번만 만들어 두고 바뀐 값만 고친다.
var _pages := {}
var _shelf: MarginContainer
var _scroll: ScrollContainer
var _grid: GridContainer
var _cards := {}
## 지금 보여 주는 카드의 수.
var _shown := 0
var _dirty := false
## 처음 사 볼 업그레이드를 알려 주는 중인지.
var _teaching := false


func _ready() -> void:
	place = PLACE
	setup("업그레이드", "up_shop", Vector2(1180, 760))
	var split := Ui.row(18)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(split)
	var tabs := Ui.column(5)
	tabs.custom_minimum_size.x = 210
	split.add_child(tabs)
	for item in Data.CATEGORIES:
		var tab := Ui.button(item.name, Ui.GRAY, 22)
		tab.icon = Ui.texture(TAB_ICONS[item.id])
		tab.expand_icon = true
		tab.add_theme_constant_override("icon_max_width", 34)
		tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tab.custom_minimum_size.y = 47
		tab.pressed.connect(show_category.bind(item.id))
		tabs.add_child(tab)
		_tabs[item.id] = tab
		var dot := Panel.new()
		dot.add_theme_stylebox_override("panel", Ui.box(Color("ff6f8f"), 9, 0, 3))
		dot.size = Vector2(20, 20)
		dot.position = Vector2(196, -4)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tab.add_child(dot)
		_dots[item.id] = dot
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(scroll)
	# 막대가 카드에 닿지 않고, 끝까지 내렸을 때 맨 아래 카드가 잘리지 않게 여백을 둔다.
	_scroll = scroll
	var margin := MarginContainer.new()
	_shelf = margin
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 4)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 14)
	scroll.add_child(margin)
	Game.money_changed.connect(func() -> void: _dirty = true)
	Game.upgraded.connect(func(_id: String) -> void: _dirty = true)


func _process(_delta: float) -> void:
	if visible and _dirty:
		_dirty = false
		update_cards()


## 창이 닫혀 있는 동안 아직 없는 카드를 조금씩 만들어 둔다. 다 만들면 true이다.
func prepare() -> bool:
	for item in Data.CATEGORIES:
		if not _pages.has(item.id):
			_make_page(item.id)
			return false
	return true


func _make_page(id: String) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.visible = false
	_shelf.add_child(grid)
	var cards := {}
	for item in Data.UPGRADES:
		if item.cat == id:
			cards[item.id] = _make_card(item)
			grid.add_child(cards[item.id].card)
	_pages[id] = {"grid": grid, "cards": cards}


## 살 수 있게 열린 업그레이드만 보여 주고, 다 산 업그레이드를 뒤로 보낸다.
func _line_up() -> void:
	for card: Dictionary in _cards.values():
		card.card.visible = false
	var items := open_items(category)
	for i in items.size():
		var card: Control = _cards[items[i].id].card
		card.visible = true
		if card.get_index() != i:
			_grid.move_child(card, i)
	_shown = items.size()


## 첫 판매를 마치면 '집게 예상 위치'를 사 보라고 한 번만 알려 준다.
static func teaching() -> bool:
	return Game.knows("counter") and not Game.knows("upgrade") and Game.can_buy("claw_aim")


func refresh() -> void:
	_teaching = teaching()
	if _teaching:
		category = "claw"
	show_category(category)


func close() -> void:
	if visible and _teaching:
		Game.learn("upgrade")
	super()


func show_category(id: String) -> void:
	category = id if not open_items(id).is_empty() else String(Data.CATEGORIES[0].id)
	if not _pages.has(category):
		_make_page(category)
	for page: String in _pages:
		_pages[page].grid.visible = page == category
	_grid = _pages[category].grid
	_cards = _pages[category].cards
	_scroll.scroll_vertical = 0
	_line_up()
	for card_id: String in _cards:
		_cards[card_id].done = Game.is_max(card_id)
	if _cards.has("claw_aim"):
		_point_at(_cards.claw_aim, _teaching)
	update_cards()


## 잠기지 않은 업그레이드만 고른다. 다 산 업그레이드는 뒤에 놓는다.
static func open_items(cat: String) -> Array[Dictionary]:
	var items: Array[Dictionary] = Data.UPGRADES.filter(func(item: Dictionary) -> bool: return item.cat == cat and not Game.is_locked(item.id))
	var left := items.filter(func(item: Dictionary) -> bool: return not Game.is_max(item.id))
	left.append_array(items.filter(func(item: Dictionary) -> bool: return Game.is_max(item.id)))
	return left


func _make_card(item: Dictionary) -> Dictionary:
	var card := Ui.panel(Color.WHITE, 22, 14, 4)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(430, 196)
	var rows := Ui.column(6)
	card.add_child(rows)
	var head := Ui.row(12)
	rows.add_child(head)
	var picture := Ui.panel(Color("fbeff5"), 18, 6, 0)
	var drawing := Ui.icon(Data.picture(item.id, Game.level(item.id)), 78)
	picture.add_child(drawing)
	picture.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(picture)
	var texts := Ui.column(3)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(texts)
	var title := Ui.label("", 27)
	title.custom_minimum_size.y = 34
	texts.add_child(title)
	var pips := Ui.row(4)
	texts.add_child(pips)
	for i in int(item.max):
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(22 if item.max <= 5 else 16, 9)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.add_child(pip)
	var desc := Ui.label("", 19, Ui.SOFT)
	Ui.fit_text(desc, item.desc, TEXT_WIDTH, 3, 19)
	desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_child(desc)
	var foot := Ui.row(10)
	foot.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	rows.add_child(foot)
	if item.id == "coin":
		# 크레딧 가치는 숫자만 보여 주므로 앞에 크레딧 그림을 붙인다.
		foot.add_child(Ui.icon("ui_credit", 34))
	var lock := Ui.icon("ui_lock", 32)
	foot.add_child(lock)
	var change := Ui.label("", 19, Color("7a68a8"))
	change.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(change)
	var buy := Ui.button("", Ui.MINT, 24)
	buy.custom_minimum_size = Vector2(176, 56)
	buy.expand_icon = true
	buy.add_theme_constant_override("icon_max_width", 30)
	buy.pressed.connect(func() -> void:
		if Game.buy(item.id):
			Sfx.play("buy")
			Ui.pop(picture, 1.2))
	foot.add_child(buy)
	# 지역을 옮기려면 뽑아야 하는 인형. 아직 뽑지 못한 인형은 그림자로 보여 준다.
	var wants := Ui.row(6)
	if item.id == "shop":
		rows.add_child(wants)
		rows.move_child(wants, 1)
	return {"title": title, "drawing": drawing, "pips": pips, "change": change, "lock": lock, "buy": buy, "card": card, "wants": wants, "done": false}


## 처음 사 볼 카드에 테두리를 두르고 사기 버튼을 통통 튀게 한다.
func _point_at(parts: Dictionary, on: bool) -> void:
	var card: PanelContainer = parts.card
	if parts.has("tween"):
		(parts.tween as Tween).kill()
		parts.erase("tween")
	card.add_theme_stylebox_override("panel", Ui.box(Color("fff6fa"), 22, 14, 5, Color("ff86ac"), 8) if on else Ui.box(Color.WHITE, 22, 14, 0, Color.WHITE, 4))
	if not on:
		return
	var buy: Button = parts.buy
	var tween := buy.create_tween().set_loops(12)
	tween.tween_interval(0.5)
	tween.tween_callback(Ui.pop.bind(buy, 1.12))
	tween.tween_interval(0.4)
	parts.tween = tween


func update_cards() -> void:
	var open_ids: Array = open_items(category).map(func(item: Dictionary) -> String: return item.id)
	if open_ids.size() != _shown or open_ids.any(func(id: String) -> bool: return _cards[id].done != Game.is_max(id)):
		# 새 항목이 열리거나, 방금 다 산 업그레이드가 뒤로 간다.
		_line_up()
	for item in Data.CATEGORIES:
		_tabs[item.id].visible = not open_items(item.id).is_empty()
		Ui.paint_button(_tabs[item.id], Ui.PINK if item.id == category else Ui.LILAC)
		_dots[item.id].visible = has_affordable(item.id)
	for id: String in open_ids:
		var parts: Dictionary = _cards[id]
		var item := Data.upgrade(id)
		var level := Game.level(id)
		for i in parts.pips.get_child_count():
			var pip: Panel = parts.pips.get_child(i)
			var look := Ui.box(Ui.PINK if i < level else Color("eee4f0"), 4, 0)
			if pip.get_theme_stylebox("panel") != look:
				pip.add_theme_stylebox_override("panel", look)
		var buy: Button = parts.buy
		var done := Game.is_max(id)
		parts.done = done
		Ui.fit_text(parts.title, Data.title(id, level), TEXT_WIDTH, 1, 27)
		(parts.drawing as TextureRect).texture = Ui.texture(Data.picture(id, level))
		var missing := Game.missing(id)
		(parts.lock as Control).visible = not missing.is_empty()
		(parts.drawing as CanvasItem).modulate.a = 1.0 if missing.is_empty() else 0.45
		if missing.is_empty():
			Ui.fit_text(parts.change, change_text(item, level, level if done else level + 1), CHANGE_WIDTH - (44.0 if id == "coin" else 0.0), 2, 19)
		else:
			Ui.fit_text(parts.change, missing, CHANGE_WIDTH - LOCK_WIDTH, 2, 19)
		if id == "shop":
			_show_wants(parts.wants)
		buy.text = "완료" if done else Data.short(Game.cost(id))
		buy.icon = null if done else Ui.texture("ui_star")
		buy.disabled = not Game.can_buy(id)


## 지금 지역에서 뽑아야 하는 인형을 나란히 보여 준다.
func _show_wants(row: Control) -> void:
	var dolls: Array[int] = []
	if not Game.is_max("shop"):
		dolls = Game.local_dolls()
	row.visible = not dolls.is_empty()
	while row.get_child_count() < dolls.size():
		row.add_child(Ui.icon("doll_rabbit", 42))
	for i in row.get_child_count():
		var picture: TextureRect = row.get_child(i)
		picture.visible = i < dolls.size()
		if picture.visible:
			picture.texture = Ui.texture("doll_" + String(Data.DOLLS[dolls[i]].id))
			picture.modulate = Color.WHITE if Game.collected[dolls[i]] > 0 else Color(0.45, 0.38, 0.52, 0.45)


## 단계마다 이름이 있으면 윗줄에 이름, 아랫줄에 효과를 보여 준다. 이름이 이미 카드 제목이거나 한 번에 끝나는 업그레이드는 이름을 뺀다.
static func change_text(item: Dictionary, from: int, to: int) -> String:
	if item.max == 1:
		return ""
	var lines: Array[String] = []
	if item.has("names") and not item.has("titled"):
		lines.append(_arrow(item.names[from], item.names[to]))
	var effect := _arrow(Data.effect(item.id, from), Data.effect(item.id, to))
	if not effect.is_empty() and not lines.has(effect) and item.id != "atm":
		lines.append(effect)
	return "\n".join(lines)


## 앞뒤가 같은 낱말로 시작하면 뒤에서는 뺀다(보상 4배 → 6배).
static func _arrow(from: String, to: String) -> String:
	if from == to:
		return from
	var before := from.split(" ")
	var after := to.split(" ")
	while after.size() > 1 and before.size() > 1 and before[0] == after[0]:
		before.remove_at(0)
		after.remove_at(0)
	return "%s → %s" % [from, " ".join(after)]


static func has_affordable(cat: String) -> bool:
	return Data.UPGRADES.any(func(item: Dictionary) -> bool: return item.cat == cat and Game.can_buy(item.id))


static func any_affordable() -> bool:
	return Data.UPGRADES.any(func(item: Dictionary) -> bool: return Game.can_buy(item.id))
