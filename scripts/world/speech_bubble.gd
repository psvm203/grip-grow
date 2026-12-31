class_name SpeechBubble
extends Node3D
## 점원과 손님의 말풍선. 말을 걸면 톡 튀어나왔다가 잠시 뒤 사라진다.

const TEXT_SIZE := 0.13
const PADDING := Vector2(0.24, 0.17)
const TAIL := 0.12
## 그림을 보여 줄 때의 그림 크기와 그림 사이의 틈(m).
const PICTURE := 0.46
const GAP := 0.1

var _label: Label3D
## 그림과 그 아래의 글.
var _pictures: Array[GeometryInstance3D] = []
var _board: MeshInstance3D
var _quad: QuadMesh
var _material: ShaderMaterial
var _tween: Tween


func _ready() -> void:
	_material = ShaderMaterial.new()
	_material.shader = load("res://shaders/bubble.gdshader")
	_material.render_priority = 6
	_quad = QuadMesh.new()
	_board = MeshInstance3D.new()
	_board.mesh = _quad
	_board.material_override = _material
	_board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_board.extra_cull_margin = 1.0
	add_child(_board)
	_label = _make_label("")
	add_child(_label)
	visible = false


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
			add_child(node)
			_pictures.append(node)
	_fit(Vector2(wide, PICTURE + TEXT_SIZE * 1.1))


func hush() -> void:
	if visible:
		_tween.kill()
		_tween = create_tween()
		_close()


## 말풍선을 내용에 맞추고 톡 튀어나오게 한다.
func _fit(inside: Vector2) -> void:
	var body := inside + PADDING
	_quad.size = body + Vector2(0.04, TAIL * 2.0 + 0.04)
	_material.set_shader_parameter("board", _quad.size)
	_material.set_shader_parameter("body", body)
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
