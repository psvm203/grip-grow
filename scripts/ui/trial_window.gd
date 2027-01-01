class_name TrialWindow
extends GameWindow
## 기계 시험장의 도구: 업그레이드와 도감을 한꺼번에 채우거나 비우고, 다른 지역의 가게를 둘러본다. 저장된 가게는 건드리지 않는다.

signal upgrades_asked(on: bool)
signal dolls_asked
signal place_asked(place: int)
signal together_asked

var _places: Array[Button] = []


func _ready() -> void:
	setup("시험 도구", "ui_mission", Vector2(760, 535))
	var row := _section("업그레이드")
	_add(row, "모든 업그레이드", Ui.PINK, func() -> void: upgrades_asked.emit(true))
	_add(row, "모든 업그레이드 해제", Color("c3b7d0"), func() -> void: upgrades_asked.emit(false))
	_add(_section("인형"), "모든 인형 수집", Ui.LILAC, func() -> void: dolls_asked.emit())
	_add(_section("친구"), "함께하기", Ui.MINT, func() -> void: together_asked.emit())
	var spots := _section("장소")
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spots.add_child(grid)
	for place in range(Game.TRIAL_ROOM, Data.SHOPS.size()):
		_places.append(_add(grid, "시험장" if place == Game.TRIAL_ROOM else Data.SHOPS[place], Ui.SKY, func() -> void: place_asked.emit(place)))


func _section(text: String) -> HBoxContainer:
	var line := Ui.row(12)
	line.custom_minimum_size.y = 76
	var name_label := Ui.label(text, 26)
	name_label.custom_minimum_size.x = 140
	line.add_child(name_label)
	body.add_child(line)
	return line


func _add(parent: Control, text: String, color: Color, action: Callable) -> Button:
	var button := Ui.button(text, color, 22)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size.y = 58
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func refresh() -> void:
	for i in _places.size():
		Ui.paint_button(_places[i], Ui.GOLD if i + Game.TRIAL_ROOM == Game.practice_place else Ui.SKY)
