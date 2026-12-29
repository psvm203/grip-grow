class_name Jelly
extends RefCounted
## 물건이 젤리처럼 눌렸다 튀어 오르게 한다.

var _node: Node3D
var _size: Vector3
var _press := 0.0
var _speed := 0.0


func _init(node: Node3D) -> void:
	_node = node
	_size = node.scale


func kick(power: float) -> void:
	_speed = clampf(_speed + power, -4.0, 4.0)


func step(delta: float) -> void:
	if _press == 0.0 and _speed == 0.0:
		return
	# 프레임이 길어져도 튀지 않게 잘게 나누어 계산한다.
	var parts := ceili(delta / 0.01)
	for i in parts:
		_speed += (-_press * 420.0 - _speed * 13.0) * delta / parts
		_press += _speed * delta / parts
	if absf(_press) < 0.0004 and absf(_speed) < 0.004:
		_press = 0.0
		_speed = 0.0
	_node.scale = _size * Vector3(1.0 + _press * 0.6, 1.0 - _press, 1.0 + _press * 0.6)
