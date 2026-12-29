class_name SettingsWindow
extends GameWindow
## 소리, 화면, 저장 설정.

signal restart_requested

var _music: HSlider
var _sound: HSlider
var _look: HSlider
var _guide: Button
var _screen: Button
var _erase: Button
var _confirming := false


func _ready() -> void:
	setup("설정", "ui_settings", Vector2(640, 630))
	_music = _slider("배경음악", "music")
	_sound = _slider("효과음", "sound")
	_look = _slider("마우스 감도", "look", 0.2, 3.0)
	_guide = _toggle("길 안내 화살표", "guide")
	_screen = _toggle("전체 화면", "fullscreen")
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(gap)
	var buttons := Ui.row(12)
	body.add_child(buttons)
	_erase = Ui.button("처음부터 다시", Color("f0a3ad"), 22)
	_erase.pressed.connect(_ask_erase)
	buttons.add_child(_erase)
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(space)
	var quit := Ui.button("저장하고 끝내기", Ui.SKY, 22)
	quit.pressed.connect(func() -> void:
		Game.save_game()
		get_tree().quit())
	buttons.add_child(quit)


func _line(text: String) -> HBoxContainer:
	var line := Ui.row(16)
	line.custom_minimum_size.y = 58
	var name_label := Ui.label(text, 26)
	name_label.custom_minimum_size.x = 220
	line.add_child(name_label)
	body.add_child(line)
	return line


func _slider(text: String, key: String, low := 0.0, high := 1.0) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.focus_mode = Control.FOCUS_NONE
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(value: float) -> void:
		Game.settings[key] = value
		Sfx.apply_volume()
		if key == "sound" and visible:
			Sfx.play("coin"))
	_line(text).add_child(slider)
	return slider


func _toggle(text: String, key: String) -> Button:
	var button := Ui.button("", Ui.MINT, 22)
	button.custom_minimum_size.x = 120
	button.pressed.connect(func() -> void:
		Game.settings[key] = not Game.settings[key]
		if key == "fullscreen":
			apply_fullscreen()
		refresh())
	_line(text).add_child(button)
	return button


static func apply_fullscreen() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if Game.settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func refresh() -> void:
	_music.set_value_no_signal(Game.settings.music)
	_sound.set_value_no_signal(Game.settings.sound)
	_look.set_value_no_signal(Game.settings.look)
	for item: Array in [[_guide, "guide"], [_screen, "fullscreen"]]:
		(item[0] as Button).text = "켜짐" if Game.settings[item[1]] else "꺼짐"
		Ui.paint_button(item[0], Ui.MINT if Game.settings[item[1]] else Color("cfc4d6"))
	_confirming = false
	_erase.text = "처음부터 다시"


func _ask_erase() -> void:
	if not _confirming:
		_confirming = true
		_erase.text = "정말 지울까요? 한 번 더 누르기"
		return
	restart_requested.emit()
	close()
