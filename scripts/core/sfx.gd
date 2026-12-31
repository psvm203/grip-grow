extends Node
## 효과음과 배경음악(오토로드 Sfx).

const A := "res://assets/audio/"
const K := "res://assets/kenney/sounds/"
## 음악 묶음 Urban Dreams에서 고른 곡(tools/make_bgm.py). 저장소에는 올리지 않으므로 없을 수 있다.
const BGM := "res://assets/urban_dreams/%s.ogg"
## 이름: [파일, 음높이, 음높이 흔들림, 음량(dB)]
const SOUNDS := {
	"coin": [K + "coin.ogg", 1.0, 0.06, -8.0],
	"sell": [K + "coin.ogg", 1.25, 0.1, -9.0],
	"cash": [K + "placement-b.ogg", 1.2, 0.04, -5.0],
	"step": [K + "land.ogg", 1.5, 0.15, -24.0],
	"step_slipper": [A + "step_slipper.ogg", 1.0, 0.1, -21.0],
	"step_sneaker": [A + "step_sneaker.ogg", 1.0, 0.1, -20.0],
	"step_skate": [A + "step_skate.ogg", 1.0, 0.12, -21.0],
	"pickup": [K + "jump.ogg", 1.3, 0.1, -14.0],
	"claw_down": [K + "rotate.ogg", 0.8, 0.03, -8.0],
	"claw_up": [K + "rotate.ogg", 1.1, 0.03, -10.0],
	"claw_empty": [K + "toggle.ogg", 0.8, 0.03, -8.0],
	"grab": [K + "tile-land.ogg", 0.9, 0.05, -4.0],
	"drop": [K + "fall.ogg", 1.3, 0.05, -10.0],
	"slip": [K + "tile-swap.ogg", 1.8, 0.12, -19.0],
	"win": [K + "tile-match.ogg", 1.0, 0.03, -3.0],
	"rod": [K + "tile-swap.ogg", 0.8, 0.05, -8.0],
	"bonk": [K + "placement-a.ogg", 1.1, 0.08, -4.0],
	"clunk": [K + "toggle.ogg", 0.7, 0.05, -6.0],
	"tip": [K + "tile-swap.ogg", 1.4, 0.08, -10.0],
	"shoot": [K + "blaster.ogg", 1.7, 0.08, -13.0],
	"hit": [K + "placement-c.ogg", 1.3, 0.1, -5.0],
	"yut_throw": [K + "tile-swap.ogg", 0.7, 0.05, -6.0],
	"yut_land": [K + "placement-c.ogg", 1.7, 0.08, -4.0],
	"hop": [K + "tile-land.ogg", 1.7, 0.06, -9.0],
	"bang": [K + "fall.ogg", 0.8, 0.02, -4.0],
	"shield": [K + "placement-d.ogg", 1.8, 0.03, -4.0],
	"stop": [K + "tile-match.ogg", 1.5, 0.02, -5.0],
	"cheer": [K + "tile-match.ogg", 1.15, 0.03, -5.0],
	"spring": [K + "rotate.ogg", 1.9, 0.05, -13.0],
	"throw": [K + "jump.ogg", 0.9, 0.05, -10.0],
	"bounce": [K + "land.ogg", 1.1, 0.08, -13.0],
	"rim": [K + "coin.ogg", 0.6, 0.06, -12.0],
	"board": [K + "placement-a.ogg", 1.4, 0.06, -10.0],
	"swish": [K + "tile-swap.ogg", 1.9, 0.05, -4.0],
	"fire": [K + "blaster.ogg", 0.9, 0.05, -16.0],
	"exact": [K + "tile-match.ogg", 1.3, 0.02, -5.0],
	"near": [K + "tile-land.ogg", 1.2, 0.05, -7.0],
	"tick": [K + "toggle.ogg", 1.4, 0.03, -12.0],
	"deny": [K + "enemy_hurt.ogg", 0.8, 0.02, -14.0],
	"click": [K + "toggle.ogg", 1.2, 0.03, -9.0],
	"buy": [K + "placement-d.ogg", 1.1, 0.03, -3.0],
	"mission": [K + "tile-match.ogg", 0.85, 0.02, -2.0],
	"beep": [K + "toggle.ogg", 1.7, 0.0, -10.0],
	"motor": [K + "rotate.ogg", 1.5, 0.04, -9.0],
	"bill": [K + "tile-swap.ogg", 1.7, 0.05, -9.0],
	"dispense": [K + "toggle.ogg", 0.9, 0.06, -12.0],
	"clink": [K + "coin.ogg", 1.6, 0.05, -13.0],
	"plop": [K + "tile-land.ogg", 1.3, 0.05, -9.0],
	"ching": [K + "placement-d.ogg", 1.5, 0.04, -9.0],
	"talk": [K + "toggle.ogg", 2.0, 0.0, -13.0],
	"star": [K + "coin.ogg", 1.0, 0.0, -13.0],
	"move_shop": [K + "removal-a.ogg", 0.9, 0.0, -2.0],
}
## tools/make_sounds.py로 만든 소리: 이름 → 음량(dB). 음높이는 바꾸지 않는다.
const MADE := {
	"fanfare_new": -7.0, "fanfare_rare": -6.0, "fanfare_shiny": -4.0, "fever_start": -4.0, "fever_end": -8.0,
	"order_come": -7.0, "order_done": -6.0, "balloon_come": -9.0, "balloon_pop": -5.0, "squeeze": -6.0, "trophy": -5.0, "giggle": -8.0, "hello": -6.0, "clap": -9.0, "rattle": -7.0, "bell_ding": -5.0, "whistle": -9.0, "wheel_tick": -9.0,
}
## 배경음악의 크기(dB)와 곡이 바뀌는 데 걸리는 시간(초).
const MUSIC_VOLUME := -8.5
const MUSIC_FADE := 1.4
const VOICES := 14
## 같은 소리가 겹쳐 커지지 않도록 두는 최소 간격(초).
const MIN_GAP := 0.045

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _streams := {}
var _last := {}
## 지금 흐르는 곡과, 곡마다 하나씩 두는 재생기.
var _tune := ""
var _tunes := {}
var _speed := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = &"Sound"
		add_child(player)
		_players.append(player)


## pitch는 원래 음높이에 곱한다. 연달아 모이는 동전 소리를 점점 높일 때 쓴다.
func play(sound: String, gain := 0.0, pitch := 1.0) -> void:
	if not SOUNDS.has(sound) and not MADE.has(sound):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(sound, -1.0)) < MIN_GAP:
		return
	_last[sound] = now
	var info: Array = SOUNDS[sound] if SOUNDS.has(sound) else ["res://assets/audio/%s.ogg" % sound, 1.0, 0.0, MADE[sound]]
	if not _streams.has(sound):
		_streams[sound] = load(info[0])
	var player := _players[_next]
	_next = (_next + 1) % VOICES
	player.stream = _streams[sound]
	player.pitch_scale = maxf(0.1, (info[1] + randf_range(-info[2], info[2])) * pitch)
	player.volume_db = info[3] + gain
	player.play()


## 곡의 파일. Urban Dreams의 곡이 없으면 tools/make_music.py로 만든 음악을 튼다.
static func tune_path(tune: String) -> String:
	return BGM % tune if ResourceLoader.exists(BGM % tune) else A + "music_%s.ogg" % tune


## 곡을 부드럽게 바꾼다. 가게 음악은 멈춘 데서 이어 가고, 피버 타임의 음악은 늘 처음부터 튼다.
func play_music(tune: String) -> void:
	if tune == _tune:
		return
	if _tunes.has(_tune):
		_fade(_tunes[_tune], false)
	_tune = tune
	if not _tunes.has(tune):
		var made := AudioStreamPlayer.new()
		made.bus = &"Music"
		made.stream = load(tune_path(tune))
		(made.stream as AudioStreamOggVorbis).loop = true
		made.volume_linear = 0.0
		made.pitch_scale = _speed
		add_child(made)
		_tunes[tune] = made
	var player: AudioStreamPlayer = _tunes[tune]
	player.stream_paused = false
	if tune == "fever" or not player.playing:
		player.play()
	_fade(player, true)


## 뽑기 대회 동안 음악을 조금 빠르게 튼다.
func hurry(on: bool) -> void:
	_speed = 1.1 if on else 1.0
	for player: AudioStreamPlayer in _tunes.values():
		player.pitch_scale = _speed


func _fade(player: AudioStreamPlayer, heard: bool) -> void:
	if player.has_meta("fade"):
		(player.get_meta("fade") as Tween).kill()
	var tween := create_tween()
	player.set_meta("fade", tween)
	var quick: bool = _tune == "fever" or player == _tunes.get("fever")
	tween.tween_property(player, "volume_linear", db_to_linear(MUSIC_VOLUME) if heard else 0.0, MUSIC_FADE * (0.3 if quick else 1.0))
	if not heard:
		tween.tween_property(player, "stream_paused", true, 0.0)


func apply_volume() -> void:
	for item: Array in [["Music", Game.settings.music], ["Sound", Game.settings.sound]]:
		var bus := AudioServer.get_bus_index(item[0])
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(0.0001, item[1])))
		AudioServer.set_bus_mute(bus, item[1] <= 0.001)
