class_name WishMarks
extends Node3D
## 손님이 찾는 인형 위에 띄우는 하트. 어느 기계에서 뽑으면 되는지 멀리서도 보인다.

const LOOK_SECONDS := 0.4
const FAR := 15.0
const MOST := 14

## 가게의 기계들.
var machines := {}
var eye := Vector3.ZERO

var _marks: Array[Sprite3D] = []
var _targets: Array[Node3D] = []
var _wait := 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK_SECONDS
		_look()
	var time := Time.get_ticks_msec() / 1000.0
	for i in _marks.size():
		var mark := _marks[i]
		mark.visible = i < _targets.size() and is_instance_valid(_targets[i]) and _targets[i].is_visible_in_tree()
		if mark.visible:
			var doll := _targets[i] as MeshInstance3D
			# 인형이 넘어져 있어도 늘 머리 위쪽에 띄운다.
			var middle := doll.global_transform * doll.mesh.get_aabb().get_center()
			mark.global_position = middle + Vector3(0, 0.62 * doll.scale.y + 0.05 + sin(time * 4.0 + i) * 0.02, 0)
			mark.scale = Vector3.ONE * (1.0 + 0.16 * absf(sin(time * 3.4)))


func _look() -> void:
	_targets.clear()
	if Game.order.is_empty():
		return
	for key: String in machines:
		var machine: Machine = machines[key]
		if machine.global_position.distance_to(eye) > FAR:
			continue
		for pair: Array in machine.dolls_inside():
			if Game.is_wanted(pair[0]) and _targets.size() < MOST:
				_targets.append(pair[1])
	while _marks.size() < _targets.size():
		var mark := Sprite3D.new()
		mark.texture = load(Effects.SPRITES.heart)
		mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mark.pixel_size = 0.15 / mark.texture.get_width()
		mark.no_depth_test = true
		mark.render_priority = 4
		add_child(mark)
		_marks.append(mark)
