class_name SettingsWindow
extends GameWindow
## 소리, 화면, 저장 설정.

signal restart_requested
signal title_requested

var _music: HSlider
var _sound: HSlider
var _look: HSlider
## 켜고 끄는 단추: 설정 이름 → 단추.
var _switches := {}
var _erase: Button
var _title: Button
var _confirming := false


func _ready() -> void:
	setup("설정", "ui_settings", Vector2(700, 560))
	_music = _slider("배경음악", "music")
	_sound = _slider("효과음", "sound")
	_look = _slider("마우스 감도", "look")
	_toggle("전체 화면", "fullscreen")
	_toggle("3인칭 시점 (V)", "third")
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(gap)
	var buttons := Ui.row(12)
	body.add_child(buttons)
	_erase = Ui.button("새로하기", Color("f0a3ad"), 22)
	_erase.pressed.connect(_ask_erase)
	buttons.add_child(_erase)
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(space)
	_title = Ui.button("타이틀로", Ui.MINT, 22)
	_title.pressed.connect(func() -> void: title_requested.emit())
	buttons.add_child(_title)
	var quit := Ui.button("저장하고 끝내기", Ui.SKY, 22)
	quit.pressed.connect(func() -> void: Game.quit())
	buttons.add_child(quit)


func _line(text: String) -> HBoxContainer:
	var line := Ui.row(16)
	line.custom_minimum_size.y = 58
	var name_label := Ui.label(text, 26)
	name_label.custom_minimum_size.x = 220
	line.add_child(name_label)
	body.add_child(line)
	return line


## 화면에 보이는 0~100을 저장하는 값으로 바꾼다. 마우스 감도는 50이 1배이고 0은 1/4배, 100은 4배다.
static func to_setting(key: String, shown: float) -> float:
	return pow(4.0, shown / 50.0 - 1.0) if key == "look" else shown / 100.0


static func to_shown(key: String, value: float) -> float:
	return roundf(clampf((log(value) / log(4.0) + 1.0) * 50.0 if key == "look" else value * 100.0, 0.0, 100.0))


func _slider(text: String, key: String) -> HSlider:
	var slider := HSlider.new()
	slider.max_value = 100.0
	slider.step = 1.0
	slider.focus_mode = Control.FOCUS_NONE
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var number := Ui.label("", 26, Ui.INK, HORIZONTAL_ALIGNMENT_RIGHT)
	number.custom_minimum_size.x = 56
	slider.set_meta("number", number)
	slider.value_changed.connect(func(value: float) -> void:
		number.text = str(int(value))
		Game.settings[key] = to_setting(key, value)
		Sfx.apply_volume()
		if key == "sound" and visible:
			Sfx.play("coin"))
	var line := _line(text)
	line.add_child(slider)
	line.add_child(number)
	return slider


func _toggle(text: String, key: String) -> void:
	var button := Ui.button("", Ui.MINT, 22)
	button.custom_minimum_size.x = 120
	button.pressed.connect(func() -> void:
		Game.settings[key] = not Game.settings[key]
		if key == "fullscreen":
			apply_fullscreen()
		refresh())
	_line(text).add_child(button)
	_switches[key] = button


static func apply_fullscreen() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if Game.settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func refresh() -> void:
	for item: Array in [[_music, "music"], [_sound, "sound"], [_look, "look"]]:
		var slider: HSlider = item[0]
		slider.set_value_no_signal(to_shown(item[1], Game.settings[item[1]]))
		(slider.get_meta("number") as Label).text = str(int(slider.value))
	for key: String in _switches:
		(_switches[key] as Button).text = "켜짐" if Game.settings[key] else "꺼짐"
		Ui.paint_button(_switches[key], Ui.MINT if Game.settings[key] else Color("cfc4d6"))
	_confirming = false
	_erase.text = "새로하기"
	# 함께하는 동안에는 가게를 지울 수 없다. 제목 화면에는 새로하기가 따로 있다.
	_erase.visible = Game.started and not Net.is_online() and not Game.practicing
	_title.visible = Game.started


func close() -> void:
	# 가게를 열기 전에는 저장하지 않으므로, 바꾼 설정만 따로 적어 둔다.
	if visible and not Game.started:
		Game.save_settings()
	super()


func _ask_erase() -> void:
	if not _confirming:
		_confirming = true
		_erase.text = "정말 지울까요? 한 번 더 누르기"
		return
	restart_requested.emit()
	close()
