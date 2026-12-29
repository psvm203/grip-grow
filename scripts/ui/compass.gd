class_name Compass
extends Control
## 다음 목적지가 있는 방향을 가리키는 화살표. 위쪽이 바라보는 방향이다.

var angle := 0.0:
	set(value):
		angle = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(44, 44)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_circle(size / 2, 22.0, Color("ffe1ea"), true, -1.0, true)
	draw_set_transform(size / 2, angle)
	var shape: PackedVector2Array = [Vector2(0, -15), Vector2(11, 10), Vector2(0, 5), Vector2(-11, 10)]
	draw_colored_polygon(shape, Color("ff6f94"))
	shape.append(shape[0])
	draw_polyline(shape, Color("ff6f94"), 3.0, true)
