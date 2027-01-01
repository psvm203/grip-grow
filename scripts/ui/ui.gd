class_name Ui
extends RefCounted
## 파스텔 UI의 색, 글꼴 크기, 공용 부품.

const INK := Color("5c4a68")
const SOFT := Color("9a8aa6")
const PAPER := Color("fffaf6")
const PINK := Color("ff9fbd")
const MINT := Color("8ed9b5")
const SKY := Color("9ccbf7")
const GOLD := Color("ffcf66")
const GRAY := Color("ddd4e2")
const LILAC := Color("c9b7f5")
const PICTURE := "res://assets/icons/%s.png"

static var _theme: Theme
## 한번 만든 모양과 불러온 그림. 창을 열 때마다 새로 만들면 화면이 멈칫한다.
static var _boxes := {}
static var _pictures := {}
static var _waiting: Array[String] = []


static func theme() -> Theme:
	if _theme:
		return _theme
	_theme = Theme.new()
	_theme.default_font = load("res://assets/fonts/Jua-Regular.ttf")
	_theme.default_font_size = 24
	_theme.set_color("font_color", "Label", INK)
	_theme.set_stylebox("panel", "PanelContainer", box(PAPER, 24, 16))
	for state in ["normal", "hover", "pressed", "disabled"]:
		_theme.set_stylebox(state, "Button", button_box(PINK, state))
	_theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		_theme.set_color(state, "Button", Color.WHITE)
	_theme.set_color("font_disabled_color", "Button", Color("fbf7fd"))
	_theme.set_stylebox("background", "ProgressBar", box(Color("eee4f0"), 10, 0))
	_theme.set_stylebox("fill", "ProgressBar", box(PINK, 10, 0))
	_theme.set_stylebox("slider", "HSlider", box(Color("eee4f0"), 8, 5))
	_theme.set_stylebox("grabber_area", "HSlider", box(PINK, 8, 5))
	_theme.set_stylebox("grabber_area_highlight", "HSlider", box(PINK, 8, 5))
	var knob := _circle(Color("ff86ac"), 26)
	for state in ["grabber", "grabber_highlight", "grabber_disabled"]:
		_theme.set_icon(state, "HSlider", knob)
	_theme.set_stylebox("scroll", "VScrollBar", box(Color("f3eaf4"), 6, 4))
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		_theme.set_stylebox(state, "VScrollBar", box(Color("d9c8e2"), 6, 4))
	return _theme


static func _circle(color: Color, pixels: int) -> ImageTexture:
	var image := Image.create_empty(pixels, pixels, false, Image.FORMAT_RGBA8)
	var center := Vector2.ONE * (pixels - 1) / 2.0
	for y in pixels:
		for x in pixels:
			var alpha := clampf(pixels / 2.0 - Vector2(x, y).distance_to(center), 0.0, 1.0)
			image.set_pixel(x, y, Color(color, alpha))
	return ImageTexture.create_from_image(image)


## 같은 모양은 하나만 만들어 나누어 쓴다. 나중에 고칠 모양은 own_box로 만든다.
static func box(color: Color, radius := 20, margin := 14, border := 0, border_color := Color.WHITE, shadow := 0) -> StyleBoxFlat:
	var key := [color, radius, margin, border, border_color, shadow]
	if not _boxes.has(key):
		_boxes[key] = own_box(color, radius, margin, border, border_color, shadow)
	return _boxes[key]


static func own_box(color: Color, radius := 20, margin := 14, border := 0, border_color := Color.WHITE, shadow := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	style.set_border_width_all(border)
	style.border_color = border_color
	style.corner_detail = 10
	if shadow > 0:
		style.shadow_size = shadow
		style.shadow_color = Color(0.36, 0.26, 0.42, 0.16)
		style.shadow_offset = Vector2(0, shadow * 0.4)
	return style


## 아래쪽이 도톰한 버튼 모양.
static func button_box(color: Color, state: String) -> StyleBoxFlat:
	var key := [color, state]
	if not _boxes.has(key):
		_boxes[key] = _make_button_box(color, state)
	return _boxes[key]


static func _make_button_box(color: Color, state: String) -> StyleBoxFlat:
	var style := own_box(color, 18, 10)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.border_width_bottom = 6
	style.border_color = color.darkened(0.16)
	match state:
		"hover":
			style.bg_color = color.lightened(0.18)
		"pressed":
			style.border_width_bottom = 2
			style.content_margin_top = 14
			style.content_margin_bottom = 6
		"disabled":
			style.bg_color = GRAY
			style.border_color = GRAY.darkened(0.08)
	return style


## action은 눌렀을 때 하는 일이다.
static func button(text: String, color := PINK, size := 24, parent: Node = null, action := Callable()) -> Button:
	var node := Button.new()
	node.text = text
	node.focus_mode = Control.FOCUS_NONE
	node.add_theme_font_size_override("font_size", size)
	paint_button(node, color)
	node.pressed.connect(func() -> void: Sfx.play("click"))
	if action:
		node.pressed.connect(action)
	_put(node, parent)
	return node


static func paint_button(node: Button, color: Color) -> void:
	if node.has_theme_stylebox_override("normal") and node.get_theme_stylebox("normal") == button_box(color, "normal"):
		return
	for state in ["normal", "hover", "pressed", "disabled"]:
		node.add_theme_stylebox_override(state, button_box(color, state))


## 글을 적는 칸.
static func field(hint: String, limit: int, size := 24) -> LineEdit:
	var node := LineEdit.new()
	node.placeholder_text = hint
	node.max_length = limit
	node.context_menu_enabled = false
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", INK)
	node.add_theme_color_override("font_placeholder_color", Color("c9bcd2"))
	node.add_theme_color_override("caret_color", Color("ff86ac"))
	node.add_theme_color_override("selection_color", Color("ffd3e2"))
	for state in ["normal", "focus"]:
		var style := own_box(Color.WHITE, 16, 8, 3, PINK if state == "focus" else Color("eee4f0"))
		style.content_margin_left = 16
		node.add_theme_stylebox_override(state, style)
	return node


## 사람을 구분하는 색의 동그라미.
static func dot(color: Color, size := 22.0) -> Panel:
	var node := Panel.new()
	node.custom_minimum_size = Vector2(size, size)
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_stylebox_override("panel", box(color, int(size / 2), 0))
	return node


## 만든 것은 parent가 있으면 그 아래에 붙인다. 아래의 icon, row, column, bar도 같다.
static func label(text: String, size := 24, color := INK, parent: Node = null, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var node := Label.new()
	node.text = text
	node.horizontal_alignment = align
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(node, parent)
	return node


## 한글 낱말이 줄 끝에서 갈라지지 않도록 글자 사이에 보이지 않는 연결 문자를 넣는다.
static func keep_words(text: String) -> String:
	if text.contains("\n"):
		return "\n".join(Array(text.split("\n")).map(keep_words))
	var words := text.split(" ")
	for i in words.size():
		words[i] = "\u2060".join(words[i].split(""))
	return " ".join(words)


## 글이 폭 width, lines줄 안에 들어갈 때까지 글자를 조금씩 줄인다. 두 줄까지 쓸 수 있으면 먼저 줄을 바꾼다.
static func fit_text(node: Label, text: String, width: float, lines: int, biggest: int, smallest := 13) -> void:
	var shown := keep_words(text) if lines > 1 else text
	if node.text == shown and node.get_meta("fitted", 0.0) == width:
		return
	node.set_meta("fitted", width)
	node.text = shown
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if lines > 1 else TextServer.AUTOWRAP_OFF
	var font := theme().default_font
	var size := biggest
	while size > smallest and not _fits(font, node.text, width, lines, size):
		size -= 1
	if node.get_theme_font_size("font_size") != size:
		node.add_theme_font_size_override("font_size", size)


static func _fits(font: Font, text: String, width: float, lines: int, size: int) -> bool:
	if lines == 1:
		return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= width
	for word in text.replace("\n", " ").split(" "):
		if font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			return false
	return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, size).y < font.get_height(size) * (lines + 0.7)


static func outlined(node: Label, color := Color("5c4a68"), width := 10) -> Label:
	node.add_theme_color_override("font_outline_color", color)
	node.add_theme_constant_override("outline_size", width)
	return node


static func icon(name: String, size: float, parent: Node = null) -> TextureRect:
	var node := TextureRect.new()
	node.texture = texture(name)
	node.custom_minimum_size = Vector2(size, size)
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(node, parent)
	return node


static func texture(name: String) -> Texture2D:
	if not _pictures.has(name):
		_pictures[name] = load(PICTURE % name)
	return _pictures[name]


## 그림을 모두 뒤에서 미리 불러 둔다. 처음 여는 창이 멈칫하지 않는다.
static func preload_pictures() -> void:
	for file in ResourceLoader.list_directory(PICTURE.get_base_dir()):
		if file.ends_with(".png"):
			ResourceLoader.load_threaded_request(PICTURE.get_base_dir().path_join(file))
			_waiting.append(file.get_basename())


## 뒤에서 불러온 그림을 몇 장씩 받아 둔다. 다 받으면 true이다.
static func collect_pictures() -> bool:
	for i in range(_waiting.size() - 1, -1, -1):
		var path := PICTURE % _waiting[i]
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_pictures[_waiting[i]] = ResourceLoader.load_threaded_get(path)
		_waiting.remove_at(i)
	return _waiting.is_empty()


static func panel(color := PAPER, radius := 24, margin := 16, shadow := 10) -> PanelContainer:
	var node := PanelContainer.new()
	node.add_theme_stylebox_override("panel", box(color, radius, margin, 0, Color.WHITE, shadow))
	return node


## 화면을 모두 덮는다.
static func cover(node: Control, parent: Node, filter := Control.MOUSE_FILTER_IGNORE) -> void:
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.mouse_filter = filter
	parent.add_child(node)


## 화면의 가장자리(preset)에서 gap만큼 떨어뜨려 붙인다(오른쪽과 아래는 음수). 내용이 길어지면 화면 안쪽으로 늘어난다.
static func pin(node: Control, preset: Control.LayoutPreset, gap: Vector2, parent: Node) -> void:
	node.set_anchors_preset(preset)
	var grow := [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN]
	node.grow_horizontal = grow[int(node.anchor_left * 2.0)]
	node.grow_vertical = grow[int(node.anchor_top * 2.0)]
	node.set_offset(SIDE_RIGHT if node.anchor_left == 1.0 else SIDE_LEFT, gap.x)
	node.set_offset(SIDE_BOTTOM if node.anchor_top == 1.0 else SIDE_TOP, gap.y)
	parent.add_child(node)


static func row(gap := 10, parent: Node = null) -> HBoxContainer:
	var node := HBoxContainer.new()
	node.add_theme_constant_override("separation", gap)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(node, parent)
	return node


static func column(gap := 8, parent: Node = null) -> VBoxContainer:
	var node := VBoxContainer.new()
	node.add_theme_constant_override("separation", gap)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(node, parent)
	return node


static func grid(columns: int, gap: Vector2i, parent: Node) -> GridContainer:
	var node := GridContainer.new()
	node.columns = columns
	node.add_theme_constant_override("h_separation", gap.x)
	node.add_theme_constant_override("v_separation", gap.y)
	_put(node, parent)
	return node


## 남는 자리를 차지해 뒤의 것을 끝으로 민다.
static func space(parent: Node) -> void:
	var node := Control.new()
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(node, parent)


static func bar(color: Color, height := 14.0, parent: Node = null) -> ProgressBar:
	var node := ProgressBar.new()
	node.show_percentage = false
	node.max_value = 1.0
	node.step = 0.0001
	node.custom_minimum_size.y = height
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_stylebox_override("background", box(Color("eee4f0"), int(height / 2), 0))
	# 아주 조금 찼을 때도 둥근 테두리 밖으로 삐져나오지 않게, 채운 부분의 폭을 높이보다 좁히지 않는다.
	var fill := own_box(color, int(height / 2), 0)
	fill.content_margin_left = height / 2
	fill.content_margin_right = height / 2
	node.add_theme_stylebox_override("fill", fill)
	_put(node, parent)
	return node


static func _put(node: Control, parent: Node) -> void:
	if parent:
		parent.add_child(node)


static func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


static func pop(node: Control, strength := 1.12) -> void:
	node.pivot_offset = node.size / 2
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector2.ONE * strength, 0.07)
	tween.tween_property(node, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
