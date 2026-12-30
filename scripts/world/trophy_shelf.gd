class_name TrophyShelf
extends Node3D
## 서랍장 위에 줄지어 놓는 트로피. 뽑은 인형 수가 이정표에 닿을 때마다 하나씩 늘어난다.

const GAP := 0.225
const SIZE := 0.21
const GOLD := Color("f7c64a")

var _count := 0


func _ready() -> void:
	for i in Game.trophies():
		_place(i)


## 받침대에 올린 황금 인형. size는 인형의 크기다.
static func make(index: int, size: float) -> Node3D:
	var trophy: Array = Data.TROPHIES[index]
	var root := Node3D.new()
	var high := size * 0.34
	for step: Array in [[0.5, 0.0, 0.45, Color("a86b4c")], [0.4, 0.45, 0.4, Color("c98a5e")], [0.46, 0.85, 0.15, GOLD]]:
		var part := MeshInstance3D.new()
		var shape := CylinderMesh.new()
		shape.bottom_radius = size * step[0]
		shape.top_radius = size * step[0] * 0.94
		shape.height = high * step[2]
		shape.radial_segments = 20
		shape.rings = 0
		part.mesh = shape
		part.material_override = Toys.paint(step[3], 0.35 if step[3] == GOLD else 0.7)
		part.position.y = high * (step[1] + step[2] * 0.5)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(part)
	var toy := Toys.make("dolls/" + String(trophy[1]), size)
	toy.set_instance_shader_parameter("shiny", 1.0)
	toy.position.y = high
	toy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(toy)
	var plate := Toys.label(Data.comma(trophy[0]), size * 0.34, Color("fff6d6"), Color("7d4b33"))
	plate.position = Vector3(0, high * 0.42, size * 0.52)
	root.add_child(plate)
	return root


func _place(index: int) -> Node3D:
	var trophy := make(index, SIZE)
	trophy.position.x = (index - (Data.TROPHIES.size() - 1) * 0.5) * GAP
	add_child(trophy)
	_count = maxi(_count, index + 1)
	return trophy


## 새 트로피가 하늘에서 내려와 통 튄다.
func receive(index: int) -> void:
	if index < _count:
		return
	var trophy := _place(index)
	var tween := trophy.create_tween()
	tween.tween_property(trophy, "position:y", 0.0, 0.9).from(1.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	Effects.burst(self, trophy.position + Vector3(0, 0.3, 0.1), GOLD, 26)
