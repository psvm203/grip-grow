class_name Ending
extends GameWindow
## 목표를 이룬 뒤의 연출. 뽑은 인형 수와 플레이 타임을 세어 보여 주고, 제목 Grip & Grow가 GG로 바뀐다.

const TITLE := "Grip & Grow"
const LETTER_SIZE := 150
const TITLE_COLOR := Color("ff8fb3")
const PARADE := 9

var _shade: ColorRect
var _heading: Label
var _dolls: Label
var _time: Label
var _stats: Array[Control] = []
var _letters: Array[Label] = []
var _thanks: Label
var _button: Button
var _parade: Array[TextureRect] = []
var _confetti: CPUParticles2D
var _show: Tween
var _clock := 0.0
var _tick := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Ui.theme()
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_shade = ColorRect.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.color = Color("ffeaf1")
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_confetti = CPUParticles2D.new()
	_confetti.texture = load("res://assets/effects/heart.png")
	_confetti.amount = 70
	_confetti.lifetime = 7.0
	_confetti.preprocess = 4.0
	_confetti.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_confetti.direction = Vector2.DOWN
	_confetti.spread = 25.0
	_confetti.gravity = Vector2(0, 18)
	_confetti.initial_velocity_min = 60.0
	_confetti.initial_velocity_max = 130.0
	_confetti.angular_velocity_min = -90.0
	_confetti.angular_velocity_max = 90.0
	_confetti.scale_amount_min = 0.4
	_confetti.scale_amount_max = 1.0
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	colors.colors = PackedColorArray([Color("ffffff"), Color("fff6e0"), Color("fbe8ff"), Color("fff0f4")])
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	_confetti.color_initial_ramp = colors
	add_child(_confetti)
	_heading = _text("목표 달성!", 84, TITLE_COLOR, 26)
	_dolls = _stat("뽑은 인형", "ui_goal")
	_time = _stat("플레이 타임", "up_claw_wait")
	for letter in TITLE:
		_letters.append(_text(letter, LETTER_SIZE, TITLE_COLOR, 38))
	_thanks = _text("플레이해 주셔서 고마워요!", 34, Ui.INK, 12)
	_button = Ui.button("계속하기", Ui.PINK, 30)
	_button.custom_minimum_size = Vector2(260, 76)
	_button.pressed.connect(close)
	add_child(_button)
	for i in PARADE:
		var toy := Ui.icon("doll_rabbit", 110)
		toy.size = Vector2(110, 110)
		toy.pivot_offset = Vector2(55, 110)
		add_child(toy)
		_parade.append(toy)


func _text(text: String, font_size: int, color: Color, outline: int) -> Label:
	var label := Ui.outlined(Ui.label(text, font_size, color, HORIZONTAL_ALIGNMENT_CENTER), Color.WHITE, outline)
	add_child(label)
	return label


func _stat(title: String, picture: String) -> Label:
	var card := Ui.panel(Ui.PAPER, 30, 20, 14)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = Vector2(680, 112)
	add_child(card)
	_stats.append(card)
	var row := Ui.row(18)
	card.add_child(row)
	row.add_child(Ui.icon(picture, 72))
	var name_label := Ui.label(title, 34, Ui.SOFT)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var value := Ui.label("", 50, Ui.INK, HORIZONTAL_ALIGNMENT_RIGHT)
	row.add_child(value)
	return value


static func time_text(seconds: float) -> String:
	var total := int(seconds)
	var minutes := total / 60 % 60
	if total >= 3600:
		return "%d시간 %d분" % [total / 3600, minutes]
	return "%d분 %d초" % [minutes, total % 60]


func open() -> void:
	visible = true
	_clock = 0.0
	modulate.a = 0.0
	_confetti.position = Vector2(size.x / 2.0, -40)
	_confetti.emission_rect_extents = Vector2(size.x / 2.0, 10)
	_pick_parade()
	var middle := size / 2.0
	_center(_heading, Vector2(middle.x, size.y * 0.2))
	for i in _stats.size():
		_center(_stats[i], Vector2(middle.x, size.y * (0.42 + i * 0.16)))
	_count_dolls(0.0)
	_count_time(0.0)
	_lay_letters()
	_center(_thanks, Vector2(middle.x, size.y * 0.66))
	_center(_button, Vector2(middle.x, size.y * 0.77))
	for node: Control in [_heading, _stats[0], _stats[1], _thanks, _button]:
		node.modulate.a = 0.0
	_button.disabled = true
	if _show:
		_show.kill()
	_show = create_tween()
	_show.tween_property(self, "modulate:a", 1.0, 0.7)
	_appear(_heading)
	_show.tween_callback(Sfx.play.bind("mission"))
	_show.tween_interval(0.5)
	for part: Array in [[_stats[0], _count_dolls, float(Game.total_dolls)], [_stats[1], _count_time, Game.play_seconds]]:
		_appear(part[0])
		_show.tween_method(part[1], 0.0, part[2], 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_show.tween_callback(_done_counting.bind(part[0]))
		_show.tween_interval(0.35)
	_show.tween_interval(1.4)
	# 기록은 위쪽에 나란히 비켜나고 제목이 나타난다.
	_show.tween_property(_heading, "modulate:a", 0.0, 0.3)
	for i in _stats.size():
		var spot := Vector2(middle.x + (i - 0.5) * (_stats[i].size.x + 24.0), size.y * 0.13) - _stats[i].size / 2.0
		_show.parallel().tween_property(_stats[i], "position", spot, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_show.tween_interval(0.2)
	for i in _letters.size():
		_show.tween_callback(_pop_letter.bind(i))
		_show.tween_interval(0.07)
	_show.tween_interval(1.3)
	_show.tween_callback(_gather)
	_show.tween_interval(1.5)
	_appear(_thanks)
	_show.tween_callback(func() -> void: _button.disabled = false)
	_appear(_button)


## 지금까지 모은 인형 가운데 등급이 높은 것부터 행진한다.
func _pick_parade() -> void:
	var owned := range(Data.DOLLS.size()).filter(func(doll: int) -> bool: return Game.collected[doll] > 0)
	if owned.is_empty():
		owned = [0]
	owned.sort_custom(func(a: int, b: int) -> bool: return Data.DOLLS[a].grade > Data.DOLLS[b].grade)
	for i in _parade.size():
		_parade[i].texture = Ui.texture("doll_" + String(Data.DOLLS[owned[i % owned.size()]].id))


func _center(node: Control, at: Vector2) -> void:
	node.reset_size()
	node.pivot_offset = node.size / 2.0
	node.position = at - node.size / 2.0


func _appear(node: Control) -> void:
	node.scale = Vector2.ONE
	_show.tween_property(node, "modulate:a", 1.0, 0.22)
	_show.parallel().tween_property(node, "scale", Vector2.ONE, 0.34).from(Vector2.ONE * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _count_dolls(value: float) -> void:
	_dolls.text = "%s개" % Data.comma(roundi(value))


func _count_time(value: float) -> void:
	_time.text = time_text(value)


func _done_counting(card: Control) -> void:
	Ui.pop(card, 1.08)
	Sfx.play("ching")


## 글자를 하나씩 따로 움직일 수 있게 제목을 낱글자로 늘어놓는다.
func _lay_letters() -> void:
	var font: Font = Ui.theme().default_font
	var wide := font.get_string_size(TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTER_SIZE).x
	for i in _letters.size():
		var before := font.get_string_size(TITLE.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, LETTER_SIZE).x
		var own := font.get_string_size(TITLE[i], HORIZONTAL_ALIGNMENT_LEFT, -1, LETTER_SIZE).x
		_center(_letters[i], Vector2((size.x - wide) / 2.0 + before + own / 2.0, size.y * 0.43))
		_letters[i].modulate.a = 0.0
		_letters[i].scale = Vector2.ONE
		_letters[i].rotation = 0.0


func _pop_letter(index: int) -> void:
	var letter := _letters[index]
	letter.modulate.a = 1.0
	letter.scale = Vector2.ONE * 0.2
	letter.create_tween().tween_property(letter, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if TITLE[index] != " ":
		Sfx.play("star", 3.0, 0.8 + index * 0.07)


## 두 G만 남기고 나머지 글자가 떨어지면, G끼리 가운데로 모인다.
func _gather() -> void:
	var last := TITLE.rfind("G")
	Sfx.play("claw_up")
	for i in _letters.size():
		var letter := _letters[i]
		var tween := letter.create_tween()
		if i == 0 or i == last:
			var side := -1.0 if i == 0 else 1.0
			var goal := Vector2(size.x / 2.0 + side * letter.size.x * 0.82, size.y * 0.43) - letter.size / 2.0
			tween.tween_interval(0.55)
			tween.tween_property(letter, "position", goal, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
			tween.parallel().tween_property(letter, "scale", Vector2.ONE * 1.75, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
			tween.tween_property(letter, "scale", Vector2(2.1, 1.45), 0.08)
			tween.tween_property(letter, "scale", Vector2.ONE * 1.75, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			continue
		tween.tween_interval(i * 0.03)
		tween.tween_property(letter, "position:y", letter.position.y - 40.0, 0.14).set_ease(Tween.EASE_OUT)
		tween.tween_property(letter, "position:y", letter.position.y + 260.0, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(letter, "rotation", randf_range(-1.4, 1.4), 0.36)
		tween.parallel().tween_property(letter, "modulate:a", 0.0, 0.3).set_delay(0.06)
	var sound := create_tween()
	sound.tween_interval(1.05)
	sound.tween_callback(Sfx.play.bind("mission"))


func _gui_input(event: InputEvent) -> void:
	# 누르면 빨리 감는다.
	if event is InputEventMouseButton and event.pressed and _show and _show.is_running():
		_show.set_speed_scale(3.0)


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	# 인형들이 화면 아래를 깡충거리며 지나간다.
	var gap := (size.x + 160.0) / _parade.size()
	for i in _parade.size():
		var along := fposmod(_clock * 70.0 + i * gap, size.x + 160.0)
		var hop := absf(sin(_clock * 5.0 + i * 1.3))
		_parade[i].position = Vector2(along - 130.0, size.y - 128.0 - hop * 34.0)
		_parade[i].scale = Vector2(1.06 - hop * 0.08, 0.94 + hop * 0.1)
	# 숫자가 올라가는 동안 똑딱거린다.
	_tick -= delta
	if _show and _show.is_running() and _tick <= 0.0 and _clock < 5.6 and _clock > 1.6:
		_tick = 0.09
		Sfx.play("tick", -6.0)
