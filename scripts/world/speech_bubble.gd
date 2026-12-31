class_name SpeechBubble
extends Node3D
## 점원과 손님의 말풍선. 말을 걸면 톡 튀어나왔다가 잠시 뒤 사라진다.
## 화면에서 다른 말풍선과 겹치면 서로 옆이나 위로 비켜난다. 꼬리는 늘 말하는 이를 가리킨다.

const TEXT_SIZE := 0.13
const PADDING := Vector2(0.24, 0.17)
const TAIL := 0.12
## 그림을 보여 줄 때의 그림 크기와 그림 사이의 틈(m).
const PICTURE := 0.46
const GAP := 0.1
## 꼬리 끝의 가로 자리(m).
const TAIL_AT := -0.12
## 말풍선 사이에 두는 틈(m)과, 위로 비켜날 때보다 옆으로 비켜나는 것을 이만큼 좋아한다.
const APART := 0.08
const SIDEWAYS := 1.7

## 지금 있는 말풍선들과, 마지막으로 자리를 정한 프레임.
static var _all: Array[SpeechBubble] = []
static var _settled := -1

var _label: Label3D
## 그림과 그 아래의 글.
var _pictures: Array[GeometryInstance3D] = []
var _board: MeshInstance3D
var _quad: QuadMesh
var _material: ShaderMaterial
var _tween: Tween
## 그림과 글을 담아 비켜난 만큼 함께 옮기는 곳.
var _holder: Node3D
var _body := Vector2.ZERO
## 화면의 오른쪽과 위로 비켜난 거리(m)와, 비켜날 거리.
var _shift := Vector2.ZERO
var _goal := Vector2.ZERO
## 막 나타나서 아직 자리를 정하지 않았는지.
var _fresh := true


func _ready() -> void:
	_holder = Node3D.new()
	add_child(_holder)
	_material = ShaderMaterial.new()
	_material.shader = load("res://shaders/bubble.gdshader")
	_material.render_priority = 6
	_quad = QuadMesh.new()
	_board = MeshInstance3D.new()
	_board.mesh = _quad
	_board.material_override = _material
	_board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_board.extra_cull_margin = 1.0
	_holder.add_child(_board)
	_label = _make_label("")
	_holder.add_child(_label)
	visible = false


func _enter_tree() -> void:
	_all.append(self)


func _exit_tree() -> void:
	_all.erase(self)


func _process(delta: float) -> void:
	if not visible:
		_fresh = true
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	if _settled != Engine.get_process_frames():
		_settled = Engine.get_process_frames()
		_settle(camera)
	_shift = _goal if _fresh else _shift.lerp(_goal, 1.0 - exp(-delta * 11.0))
	_fresh = false
	_place(camera)


## 비켜난 만큼 옮기고, 꼬리는 원래 자리를 가리키게 한다.
func _place(camera: Camera3D) -> void:
	_holder.global_position = global_position + camera.global_basis.x * _shift.x * scale.x + camera.global_basis.y * _shift.y * scale.x
	var tip := Vector2(TAIL_AT - _shift.x, -_body.y * 0.5 - TAIL + 0.02 - maxf(0.0, _shift.y))
	var room := maxf(0.0, _body.x * 0.5 - 0.17)
	var root := clampf(tip.x, -room, room)
	# 멀리 비켜나면 꼬리를 끝까지 늘이지 않고 그쪽을 향하게만 한다.
	tip = Vector2(clampf(tip.x, root - 0.3, root + 0.3), maxf(tip.y, -_body.y * 0.5 - 0.34))
	_quad.size = Vector2(maxf(_body.x, absf(tip.x) * 2.0) + 0.04, -tip.y * 2.0 + 0.04)
	_material.set_shader_parameter("board", _quad.size)
	_material.set_shader_parameter("tail_root", root)
	_material.set_shader_parameter("tail_tip", tip)


## 화면에서 차지하는 자리. 거리 1m 앞의 판에 비춘 크기이고, shift(m)만큼 비켜난 것으로 센다. 카메라 뒤에 있으면 비어 있다.
func area(camera: Camera3D, shift := _shift) -> Rect2:
	var spot := camera.global_transform.affine_inverse() * global_position
	if not is_visible_in_tree() or spot.z > -0.2:
		return Rect2()
	var size := _body + Vector2(0, TAIL)
	return Rect2((Vector2(spot.x, spot.y) + shift - Vector2(size.x * 0.5, _body.y * 0.5 + TAIL)) / -spot.z, size / -spot.z)


## 보이는 말풍선이 서로 겹치지 않게 비켜날 거리를 정한다.
static func _settle(camera: Camera3D) -> void:
	var shown := _all.filter(func(bubble: SpeechBubble) -> bool: return bubble.area(camera, Vector2.ZERO).has_area())
	var spots: Array[Rect2] = []
	var starts: Array[Vector2] = []
	var far: Array[float] = []
	for bubble: SpeechBubble in shown:
		var spot := bubble.area(camera, Vector2.ZERO)
		far.append(bubble._body.x / spot.size.x)
		spots.append(spot.grow(APART * 0.5 / far[-1]))
		starts.append(spots[-1].position)
	for turn in 6:
		var moved := false
		for i in shown.size():
			for j in range(i + 1, shown.size()):
				var both := spots[i].intersection(spots[j])
				if both.size.x < 0.0005 or both.size.y < 0.0005:
					continue
				moved = true
				var way := spots[i].get_center() - spots[j].get_center()
				var side := (spots[i].size.x + spots[j].size.x) * 0.5 - absf(way.x)
				var up := (spots[i].size.y + spots[j].size.y) * 0.5 - absf(way.y)
				if side <= up * SIDEWAYS:
					var step := side * 0.5 * (1.0 if way.x >= 0.0 else -1.0)
					spots[i].position.x += step
					spots[j].position.x -= step
				elif way.y >= 0.0:
					spots[i].position.y += up
				else:
					spots[j].position.y += up
		if not moved:
			break
	for i in shown.size():
		shown[i]._goal = (spots[i].position - starts[i]) * far[i]


func _make_label(text: String) -> Label3D:
	var label := Toys.label(text, TEXT_SIZE, Color("5c4a68"))
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 8
	return label


func _clear() -> void:
	for node in _pictures:
		node.queue_free()
	_pictures.clear()


func say(text: String) -> void:
	_clear()
	_label.text = text
	_fit(_label.font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, _label.font_size) * _label.pixel_size)
	_tween.tween_interval(time_for(text))
	_close()


## 그림들을 나란히 놓고 그 아래에 짧은 글을 적어, hush를 부를 때까지 계속 보여 준다. items는 [[그림, 글], ...]이다.
func ask(items: Array) -> void:
	_clear()
	_label.text = ""
	var scale_of := TEXT_SIZE / _label.font_size
	var widths := items.map(func(item: Array) -> float:
		return maxf(PICTURE, _label.font.get_string_size(item[1], HORIZONTAL_ALIGNMENT_LEFT, -1, _label.font_size).x * scale_of))
	var wide: float = widths.reduce(func(sum: float, width: float) -> float: return sum + width, GAP * (items.size() - 1))
	var left := -wide / 2.0
	for i in items.size():
		var middle: float = left + widths[i] / 2.0
		left += widths[i] + GAP
		var picture := Sprite3D.new()
		picture.texture = Ui.texture(items[i][0])
		picture.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		picture.no_depth_test = true
		picture.render_priority = 8
		picture.pixel_size = PICTURE / picture.texture.get_height()
		picture.offset = Vector2(middle, TEXT_SIZE * 0.55) / picture.pixel_size
		var words := _make_label(items[i][1])
		words.offset = Vector2(middle, -PICTURE * 0.5 - TEXT_SIZE * 0.05) / words.pixel_size
		for node: GeometryInstance3D in [picture, words]:
			_holder.add_child(node)
			_pictures.append(node)
	_fit(Vector2(wide, PICTURE + TEXT_SIZE * 1.1))


func hush() -> void:
	if visible:
		_tween.kill()
		_tween = create_tween()
		_close()


## 말풍선을 내용에 맞추고 톡 튀어나오게 한다.
func _fit(inside: Vector2) -> void:
	_body = inside + PADDING
	_material.set_shader_parameter("body", _body)
	visible = true
	scale = Vector3.ONE * 0.3
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _close() -> void:
	_tween.tween_property(self, "scale", Vector3.ONE * 0.05, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func() -> void: visible = false)


## 글이 길수록 오래 보여 준다(초).
static func time_for(text: String) -> float:
	return 1.3 + text.length() * 0.06
