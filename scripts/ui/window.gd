class_name GameWindow
extends Control
## 화면 가운데에 열리는 창의 공통 틀.

signal closed

var body: VBoxContainer
var title_row: HBoxContainer
var _card: PanelContainer
## 창이 놓이는 자리. 비어 있으면 화면 한가운데에 놓는다.
var place := Vector2.INF


func setup(title: String, icon_name: String, size_px: Vector2) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Ui.theme()
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.36, 0.27, 0.42, 0.35)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			close())
	add_child(shade)
	_card = Ui.panel(Ui.PAPER, 34, 24, 24)
	_card.custom_minimum_size = size_px
	if place == Vector2.INF:
		_card.set_anchors_preset(Control.PRESET_CENTER)
		_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	else:
		_card.position = place
	add_child(_card)
	body = Ui.column(14)
	_card.add_child(body)
	title_row = Ui.row(12)
	body.add_child(title_row)
	title_row.add_child(Ui.icon(icon_name, 56))
	title_row.add_child(Ui.label(title, 38))
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(space)
	var exit := Ui.button("닫기", Ui.LILAC, 22)
	exit.pressed.connect(close)
	title_row.add_child(exit)


## 제목 줄의 닫기 버튼 왼쪽에 넣는다.
func add_to_title(node: Control) -> void:
	title_row.add_child(node)
	title_row.move_child(node, title_row.get_child_count() - 2)


func open() -> void:
	visible = true
	refresh()
	_card.pivot_offset = _card.size / 2
	_card.scale = Vector2.ONE * 0.92
	modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(_card, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.12)


func close() -> void:
	if visible:
		visible = false
		closed.emit()


## 창 안에서 한 걸음 물러난다. 물러날 곳이 없으면 false이고, 그때는 창을 닫는다.
func step_back() -> bool:
	return false


func refresh() -> void:
	pass
