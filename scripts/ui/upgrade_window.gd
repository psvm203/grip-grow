class_name UpgradeWindow
extends GameWindow
## 카테고리별 업그레이드 목록. 아직 살 수 없게 잠긴 업그레이드는 보여 주지 않는다.

const TAB_ICONS := {
	"move": "up_speed", "money": "up_coin", "doll": "up_price", "claw": "up_claw_legs",
	"push": "up_push_force", "clip": "up_clip_loose", "gun": "up_gun_power", "shop": "up_shop",
}

var category := "move"
var _tabs := {}
var _dots := {}
var _grid: GridContainer
var _money: Label
var _cards := {}
var _dirty := false


func _ready() -> void:
	setup("업그레이드", "up_shop", Vector2(1240, 760))
	var chip := Ui.panel(Color("fff1cf"), 18, 10, 0)
	var chip_row := Ui.row(8)
	chip.add_child(chip_row)
	chip_row.add_child(Ui.icon("ui_star", 36))
	_money = Ui.label("", 28, Color("b07a1e"))
	chip_row.add_child(_money)
	add_to_title(chip)
	var split := Ui.row(18)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(split)
	var tabs := Ui.column(7)
	tabs.custom_minimum_size.x = 210
	split.add_child(tabs)
	for item in Data.CATEGORIES:
		var tab := Ui.button(item.name, Ui.GRAY, 23)
		tab.icon = Ui.texture(TAB_ICONS[item.id])
		tab.expand_icon = true
		tab.add_theme_constant_override("icon_max_width", 42)
		tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tab.custom_minimum_size.y = 62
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
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(_grid)
	Game.money_changed.connect(func() -> void: _dirty = true)
	Game.upgraded.connect(func(_id: String) -> void: _dirty = true)


func _process(_delta: float) -> void:
	if _dirty and visible:
		_dirty = false
		update_cards()


func refresh() -> void:
	show_category(category)


func show_category(id: String) -> void:
	category = id if not open_items(id).is_empty() else String(Data.CATEGORIES[0].id)
	Ui.clear(_grid)
	_cards.clear()
	for item in open_items(category):
		_grid.add_child(_make_card(item))
	update_cards()


## 잠기지 않은 업그레이드만 고른다.
static func open_items(cat: String) -> Array[Dictionary]:
	return Data.UPGRADES.filter(func(item: Dictionary) -> bool: return item.cat == cat and not Game.is_locked(item.id))


func _make_card(item: Dictionary) -> Control:
	var card := Ui.panel(Color.WHITE, 22, 14, 4)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(470, 196)
	var rows := Ui.column(6)
	card.add_child(rows)
	var head := Ui.row(12)
	rows.add_child(head)
	var picture := Ui.panel(Color("fbeff5"), 18, 6, 0)
	picture.add_child(Ui.icon("up_" + item.id, 78))
	picture.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(picture)
	var texts := Ui.column(3)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(texts)
	texts.add_child(Ui.label(item.name, 27))
	var pips := Ui.row(4)
	texts.add_child(pips)
	for i in int(item.max):
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(22 if item.max <= 5 else 16, 9)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.add_child(pip)
	var desc := Ui.label(Ui.keep_words(item.desc), 19, Ui.SOFT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_child(desc)
	var foot := Ui.row(10)
	foot.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	rows.add_child(foot)
	if item.id == "coin":
		foot.add_child(Ui.icon("ui_credit", 34))
	var change := Ui.label("", 19, Color("7a68a8"))
	change.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	change.clip_text = true
	foot.add_child(change)
	var buy := Ui.button("", Ui.MINT, 24)
	buy.custom_minimum_size = Vector2(190, 56)
	buy.expand_icon = true
	buy.add_theme_constant_override("icon_max_width", 30)
	buy.pressed.connect(func() -> void:
		if Game.buy(item.id):
			Sfx.play("buy")
			Ui.pop(picture, 1.2))
	foot.add_child(buy)
	_cards[item.id] = {"pips": pips, "change": change, "buy": buy, "card": card}
	return card


func update_cards() -> void:
	_money.text = Data.short(Game.money)
	if open_items(category).size() != _cards.size():
		# 방금 산 업그레이드로 새 항목이 열렸다.
		show_category(category)
		return
	for item in Data.CATEGORIES:
		_tabs[item.id].visible = not open_items(item.id).is_empty()
		Ui.paint_button(_tabs[item.id], Ui.PINK if item.id == category else Ui.LILAC)
		_dots[item.id].visible = has_affordable(item.id)
	for id: String in _cards:
		var parts: Dictionary = _cards[id]
		var item := Data.upgrade(id)
		var level := Game.level(id)
		for i in parts.pips.get_child_count():
			(parts.pips.get_child(i) as Panel).add_theme_stylebox_override("panel", Ui.box(Ui.PINK if i < level else Color("eee4f0"), 4, 0))
		var buy: Button = parts.buy
		var done := Game.is_max(id)
		(parts.change as Label).text = change_text(item, level, level if done else level + 1)
		buy.text = "완료" if done else Data.short(Game.cost(id))
		buy.icon = null if done else Ui.texture("ui_star")
		buy.disabled = not Game.can_buy(id)


## 이름이 있는 업그레이드는 윗줄에 이름, 아랫줄에 효과를 보여 준다. 한 번에 끝나는 업그레이드는 비워 둔다.
static func change_text(item: Dictionary, from: int, to: int) -> String:
	if item.max == 1:
		return ""
	var lines: Array[String] = []
	if item.has("names"):
		lines.append(_arrow(item.names[from], item.names[to]))
	var effect := _arrow(Data.effect(item.id, from), Data.effect(item.id, to))
	if not effect.is_empty() and not lines.has(effect) and item.id != "atm":
		lines.append(effect)
	return "\n".join(lines)


static func _arrow(from: String, to: String) -> String:
	return from if from == to else "%s → %s" % [from, to]


static func has_affordable(cat: String) -> bool:
	return Data.UPGRADES.any(func(item: Dictionary) -> bool: return item.cat == cat and Game.can_buy(item.id))


static func any_affordable() -> bool:
	return Data.UPGRADES.any(func(item: Dictionary) -> bool: return Game.can_buy(item.id))
