class_name TrialMachine
extends Machine
## 시험 삼아 만들어 본 기계의 공통 부분. 기계 시험장에만 놓고, 본 게임의 가게와 저장에는 나오지 않는다.
## 클릭하거나 스페이스바를 누르면 판이 시작되어 _begin과 _play가 불리고, finish로 끝난다.

const KINDS: Array[String] = ["fight", "bat", "rhythm", "mash", "rps", "cham", "cups", "mole", "race", "wheel", "tetris", "soccer", "volley"]
const INFO := {
	"fight": {"name": "격투 기계", "hint": "가만히 상단·중단 막기, S 앉아 하단 막기, W 상단, D 중단, A 하단 공격", "color": Color("ff7f8f"), "hue": 0.42},
	"bat": {"name": "야구", "hint": "공이 올 때 클릭으로 방망이 휘두르기", "color": Color("5fae7a"), "hue": -0.22},
	"rhythm": {"name": "리듬게임", "hint": "내려오는 화살표에 맞추어 WASD나 방향키 누르기", "color": Color("9c82ea"), "hue": 0.12},
	"mash": {"name": "연타", "hint": "클릭이나 스페이스바를 마구 눌러 풍선 터뜨리기", "color": Color("ff86ac"), "hue": 0.34},
	"rps": {"name": "가위바위보", "hint": "보를 외치기 전에 A 가위, S 바위, D 보 고르기", "color": Color("5fa9ef"), "hue": 0.0},
	"cham": {"name": "참참참", "hint": "세 번째 참에 맞추어 A/D로 가리키기", "color": Color("ffa94d"), "hue": -0.5},
	"cups": {"name": "야바위", "hint": "인형이 든 컵을 눈으로 좇아 클릭하거나 A/S/D로 고르기", "color": Color("5cc6a0"), "hue": -0.12},
	"mole": {"name": "두더지 잡기", "hint": "두더지를 클릭해서 잡기, 안전모를 쓴 두더지는 그냥 두기", "color": Color("b08a5c"), "hue": -0.46},
	"race": {"name": "레이싱", "hint": "A/D로 피하며 앞차를 앞지르기", "color": Color("ff8f5c"), "hue": 0.48},
	"tetris": {"name": "테트리스", "hint": "A/D로 옮기고 W로 돌리기, S로 빨리 내리고 클릭·스페이스바로 떨어뜨리기", "color": Color("7d8cf0"), "hue": 0.06},
	"soccer": {"name": "축구", "hint": "마우스나 WASD로 겨누고, 클릭·스페이스바를 눌렀다 놓아 차기", "color": Color("4fb07a"), "hue": -0.28},
	"volley": {"name": "배구", "hint": "A/D로 움직이고 W로 뛰기, 뛰어올라 클릭하면 내리꽂기", "color": Color("f0a94a"), "hue": -0.42},
	"wheel": {"name": "룰렛", "hint": "클릭해서 돌리고 한 번 더 클릭해서 멈추기", "color": Color("d99a1e"), "hue": -0.36},
}
## 방향키의 순서. 리듬게임의 줄도 이 순서로 늘어선다.
enum { WEST, SOUTH, NORTH, EAST }
const ACTIONS: Array[StringName] = [&"left", &"down", &"up", &"right"]
## 판이 끝난 뒤 다시 시작할 수 있을 때까지의 시간(초).
const REST := 0.9
const GOOD := Color("ffd45c")
const BAD := Color("9a8aa6")

var playing := false
## 이번 판을 시작한 뒤 지난 시간과, 기계를 만든 뒤 지난 시간(초).
var clock := 0.0
var time := 0.0
var _wait := 0.0
var _keys: Array[bool] = [false, false, false, false]
var _before: Array[bool] = [false, false, false, false]
var _board: Label3D
## 공을 하나씩 던지는 기계에서 이번 판에 거둔 결과들.
var results := []
var _lamps: Array[MeshInstance3D] = []
var _lamp_colors: Array[Color] = []


static func make(kind_name: String) -> Machine:
	match kind_name:
		"fight": return FightTrial.new()
		"bat": return BatTrial.new()
		"rhythm": return RhythmTrial.new()
		"mash": return MashTrial.new()
		"rps": return RpsTrial.new()
		"cham": return ChamTrial.new()
		"cups": return CupsTrial.new()
		"mole": return MoleTrial.new()
		"race": return RaceTrial.new()
		"tetris": return TetrisTrial.new()
		"soccer": return SoccerTrial.new()
		"volley": return VolleyTrial.new()
	return WheelTrial.new()


## 시험 기계에는 점원이 없다.
func _hire() -> void:
	pass


func _build() -> void:
	_board = Toys.label("", 0.17, Color.WHITE, Color("6b5a78"), self, Vector3(0, 2.26, -0.8))
	_set_up()


func _step(delta: float) -> void:
	time += delta
	_wait -= delta
	_read_keys()
	if playing:
		# 하다가 자리를 떠나면 그대로 멈추어 두었다가 이어서 한다.
		if played:
			clock += delta
			_play(delta)
	elif input_fire and _wait <= 0.0 and pay():
		playing = true
		clock = 0.0
		_begin()
	_show(delta)


func _read_keys() -> void:
	_before = _keys.duplicate()
	for i in 4:
		var pushed: bool = [input_move.x < -0.4, input_move.y > 0.4, input_move.y < -0.4, input_move.x > 0.4][i]
		_keys[i] = pushed or played and Input.is_action_pressed(ACTIONS[i])


## 다른 사람이 하는 판은 격투 기계만 보여 준다. 나머지 기계는 쉬는 모습으로 서 있다.
func _draw(delta: float) -> void:
	time += delta
	_show(delta)


func write_net(_full: bool) -> PackedByteArray:
	return []


## 시험 기계에는 크레딧을 받지 않는다.
func pay() -> bool:
	free_play = true
	return super()


func held(key_index: int) -> bool:
	return _keys[key_index]


func tapped(key_index: int) -> bool:
	return _keys[key_index] and not _before[key_index]


func busy() -> bool:
	return playing


## 하던 판은 자리를 떠나는 순간 멈추므로 언제든 다른 사람에게 넘길 수 있다.
func settled() -> bool:
	return true


## 판을 끝내고 인형 dolls개를 준다. from은 인형이 튀어나오는 자리다.
func finish(dolls: int, from := Vector3(0, 1.5, 0.2)) -> void:
	playing = false
	_wait = REST
	for i in dolls:
		var doll := Game.roll_doll("claw")
		Effects.fly_doll(self, doll, to_global(from), to_global(TRAY_AT), 0.55 + i * 0.12, 0.3)
		release(doll)
	if dolls > 0:
		impact.emit(from, 1.0, GOOD)
	else:
		sound.emit("bang")
		message.emit("아쉬워요!", BAD)
	finish_attempt()


func say(text: String, color := GOOD) -> void:
	message.emit(text, color)


static func index_of(id: String) -> int:
	for i in Data.DOLLS.size():
		if Data.DOLLS[i].id == id:
			return i
	return 0


## 기계 안에 세우는 인형. 후광은 떼어 낸다.
func figure(id: String, size: float, at := Vector3.ZERO, parent: Node = self) -> MeshInstance3D:
	var doll := Toys.doll(index_of(id), size, parent, at)
	Toys.no_halo(doll)
	return doll


func model(path: String, at := Vector3.ZERO, size := 1.0, parent: Node = self) -> MeshInstance3D:
	return Toys.make(path, size, parent, at)


func block(size: Vector3, at: Vector3, color: Color, parent: Node = self) -> MeshInstance3D:
	return Toys.box(size, color, parent, at)


## 공을 하나씩 던지는 기계의 뒤쪽에 늘어놓아 결과를 보여 주는 전구. colors는 결과마다의 색이다.
func put_lamps(count: int, colors: Array[Color]) -> void:
	_lamp_colors = colors
	for i in count:
		_lamps.append(Toys.shape(Toys.ball(0.035), null, self, Vector3((i - (count - 1) / 2.0) * 0.12, 2.06, -0.8)))
	show_results([])


func show_results(now: Array) -> void:
	results = now
	for i in _lamps.size():
		_lamps[i].material_override = Toys.paint(_lamp_colors[now[i]] if i < now.size() else Color("fffaf6"), 0.5, 0.3)


# 아래는 기계마다 다르게 만든다.
func _set_up() -> void: pass
func _begin() -> void: pass
func _play(_delta: float) -> void: pass
func _show(_delta: float) -> void: pass
