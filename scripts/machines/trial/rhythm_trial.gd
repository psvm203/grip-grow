class_name RhythmTrial
extends TrialMachine
## 리듬게임: 피버 타임의 음악에 맞추어 내려오는 화살표를 판에 닿는 순간 누른다.

const BEAT := 60.0 / 140.0
const BEATS := 60
const LEAD := 4
const LANES: Array[float] = [-0.5, -0.17, 0.17, 0.5]
const TINTS: Array[Color] = [Color("ff9fb5"), Color("9fd3ff"), Color("ffe28a"), Color("b7e8b0")]
## 화살표 판이 위를 보고 있으므로 왼쪽, 아래, 위, 오른쪽으로 돌린다.
const TURNS: Array[float] = [PI / 2.0, PI, 0.0, -PI / 2.0]
const LINE := 1.12
const FALL := 1.25
const DEPTH := 0.3
const PERFECT := 0.055
const FAIR := 0.115

## 아직 남은 화살표: {time, lane, node}
var notes: Array[Dictionary] = []
var combo := 0
var score := 0.0
var total := 0
var _pads: Array[MeshInstance3D] = []
var _lights: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _dancers: Array[MeshInstance3D] = []
var _tune := ""


func _set_up() -> void:
	block(Vector3(1.5, 1.5, 0.03), Vector3(0, 1.69, DEPTH - 0.1), Color("6b5f94"))
	for i in 5:
		block(Vector3(0.012, 1.5, 0.01), Vector3(-0.67 + i * 0.335, 1.69, DEPTH - 0.08), Color("9488c0"))
	for i in 4:
		var pad := model("tests/pad", Vector3(LANES[i], LINE, DEPTH), 1.0)
		pad.rotation.z = TURNS[i]
		_pads.append(pad)
	for i in 2:
		_dancers.append(figure("rabbit" if i == 0 else "duck", 0.4, Vector3(-0.86 if i == 0 else 0.86, FLOOR + 0.02, 0.45)))
	_board.position = Vector3(0, 2.3, DEPTH + 0.05)


func _begin() -> void:
	combo = 0
	score = 0.0
	total = 0
	_clear()
	var before := -1
	for beat in range(LEAD, BEATS):
		for half in 2:
			# 네 박자마다 첫 박은 꼭 넣고, 갈수록 엇박을 늘린다.
			var chance := 1.0 if half == 0 and beat % 4 == 0 else 0.72 if half == 0 else 0.12 + 0.3 * beat / BEATS
			if randf() > chance:
				continue
			var lane := randi() % 4
			if lane == before and randf() < 0.6:
				lane = (lane + 1 + randi() % 3) % 4
			before = lane
			var node := model("tests/pad", Vector3(LANES[lane], 9, DEPTH + 0.03), 0.92)
			node.rotation.z = TURNS[lane]
			node.set_instance_shader_parameter("tint", TINTS[lane])
			node.visible = false
			notes.append({"time": (beat + half * 0.5) * BEAT, "lane": lane, "node": node})
			total += 1
	_tune = Sfx.tune()
	Sfx.play_music("fever")


func _clear() -> void:
	for note in notes:
		(note.node as Node).queue_free()
	notes.clear()


## 판을 마치거나 자리를 떠나면 가게의 음악으로 돌아간다.
func set_played(value: bool) -> void:
	super(value)
	if not value and playing:
		playing = false
		_clear()
		_restore()


func _restore() -> void:
	if _tune:
		Sfx.play_music(_tune)
		_tune = ""


func _play(_delta: float) -> void:
	for lane in 4:
		if tapped(lane):
			_press(lane)
	while not notes.is_empty() and clock > notes[0].time + FAIR:
		_remove(notes[0])
		_miss()
	if clock >= (BEATS + 1) * BEAT:
		var rate := score / maxi(1, total)
		_restore()
		say("%d점" % roundi(rate * 100.0))
		finish(3 if rate >= 0.95 else 2 if rate >= 0.8 else 1 if rate >= 0.55 else 0)


func _press(lane: int) -> void:
	_lights[lane] = 1.0
	for note in notes:
		if note.lane != lane or absf(note.time - clock) > FAIR + 0.05:
			continue
		var off := absf(note.time - clock)
		_remove(note)
		if off > FAIR:
			_miss()
			return
		combo += 1
		score += 1.0 if off <= PERFECT else 0.6
		say("완벽!" if off <= PERFECT else "좋아요", GOOD if off <= PERFECT else Color("8fc4f7"))
		impact.emit(Vector3(LANES[lane], LINE, DEPTH + 0.1), 0.35 if off <= PERFECT else 0.15, TINTS[lane])
		sound.emit("tick")
		return


func _remove(note: Dictionary) -> void:
	(note.node as Node).queue_free()
	notes.erase(note)


func _miss() -> void:
	combo = 0
	say("놓쳤어요", BAD)


func _show(delta: float) -> void:
	for note in notes:
		var left: float = note.time - clock
		var node: MeshInstance3D = note.node
		node.position.y = LINE + left * FALL
		node.visible = node.position.y < 2.4
	for i in 4:
		_lights[i] = move_toward(_lights[i], 0.0, delta * 5.0)
		_pads[i].scale = Vector3.ONE * (1.0 - 0.12 * _lights[i])
		_pads[i].set_instance_shader_parameter("tint", Color("e3dcf2").lerp(TINTS[i], _lights[i]))
		_pads[i].set_instance_shader_parameter("glow", 0.5 * _lights[i])
	var beat := clock / BEAT * PI if playing else time * 3.0
	for i in 2:
		_dancers[i].position.y = FLOOR + 0.02 + absf(sin(beat)) * (0.09 if playing else 0.015)
		_dancers[i].rotation.z = sin(beat * 0.5 + i * PI) * (0.18 if playing else 0.03)
	_board.text = ("%d 콤보" % combo if combo > 1 else "") if playing else "클릭해서 시작"
