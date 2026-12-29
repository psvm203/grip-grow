class_name AtmShow
extends Node3D
## ATM이 지폐를 내미는 연출. 돈은 main이 계산하고 여기서는 보여 주기만 한다.

const SLOT := Vector3(0, 1.13, 0.505)
const REACH := 0.2
const BEND := 5.5

var _model: Node3D
var _jelly: Jelly
var _lamp: StandardMaterial3D
var _bills: Array[Bill] = []
var _progress := -1.0
var _out := 0.0
var _beeps := 0
var _steps := 0


static func create(model: Node3D) -> AtmShow:
	var show := AtmShow.new()
	show._model = model
	show._jelly = Jelly.new(model)
	return show


func _ready() -> void:
	_lamp = Toys.paint(Color("ffe08a"), 0.4, 0.2)
	for side in [-1.0, 1.0]:
		var bulb := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.028
		ball.height = 0.056
		bulb.mesh = ball
		bulb.material_override = _lamp
		bulb.position = SLOT + Vector3(side * 0.335, 0, -0.005)
		add_child(bulb)


## 인출하는 동안 매 프레임 부른다. progress가 음수면 쉰다.
func work(progress: float, note := 0, count := 0) -> void:
	_progress = progress
	if progress < 0.0:
		return
	if _bills.is_empty():
		_beeps = 0
		_steps = 0
		_out = 0.0
		for i in count:
			var bill := Bill.create(note)
			bill.position = SLOT + Vector3(i * 0.025, -0.006 * i, 0)
			add_child(bill)
			_bills.append(bill)
		_pose()
	# 단추를 세 번 누른 뒤 지폐가 드르륵 끊기며 나온다.
	if _beeps < 3 and progress > 0.04 + _beeps * 0.09:
		_beeps += 1
		Sfx.play("beep", 0.0, 1.0 + _beeps * 0.12)
	var amount := clampf((progress - 0.32) / 0.58, 0.0, 1.0) * 4.0
	if amount > _steps and _steps < 4:
		_steps += 1
		Sfx.play("motor")
	_out = (floorf(amount) + smoothstep(0.0, 0.7, fposmod(amount, 1.0))) / 4.0
	_pose()


func _pose() -> void:
	for i in _bills.size():
		_bills[i].pose(maxf(0.0, _out * REACH - i * 0.02), BEND, 0.04 * _out)


## 다 나온 지폐를 넘겨준다.
func release() -> Array[Bill]:
	var bills := _bills.duplicate()
	_bills.clear()
	_jelly.kick(2.4)
	Effects.burst(self, to_global(SLOT + Vector3(0, 0, 0.1)), Color("fff0a8"), 14, "sparkle", 1.7, 0.09)
	return bills


func _process(delta: float) -> void:
	_jelly.step(delta)
	var time := Time.get_ticks_msec() / 1000.0
	_model.position.x = sin(time * 75.0) * 0.004 if _progress > 0.32 else 0.0
	_lamp.emission_energy_multiplier = (1.6 if sin(time * 22.0) > 0.0 else 0.2) if _progress >= 0.0 else 0.2
	if _progress < 0.0 and not _bills.is_empty():
		# 다 뽑기 전에 자리를 떠나면 지폐가 다시 들어간다.
		_out = move_toward(_out, 0.0, delta * 5.0)
		_pose()
		if _out == 0.0:
			for bill in _bills:
				bill.queue_free()
			_bills.clear()
