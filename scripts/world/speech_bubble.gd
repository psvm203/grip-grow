class_name SpeechBubble
extends Node3D
## 점원과 손님의 말풍선. 말을 걸면 톡 튀어나왔다가 잠시 뒤 사라진다.

const TEXT_SIZE := 0.13
const PADDING := Vector2(0.24, 0.17)
const TAIL := 0.12
## 그림을 보여 줄 때의 그림 크기(m).
const PICTURE := 0.5

var _label: Label3D
var _picture: Sprite3D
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
	_label = Toys.label("", TEXT_SIZE, Color("5c4a68"))
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.render_priority = 8
	add_child(_label)
	_picture = Sprite3D.new()
	_picture.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_picture.no_depth_test = true
	_picture.render_priority = 8
	add_child(_picture)
	visible = false


func say(text: String) -> void:
	_picture.visible = false
	_label.text = text
	_label.offset = Vector2.ZERO
	_label.pixel_size = TEXT_SIZE / _label.font_size
	_fit(_label.font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, _label.font_size) * _label.pixel_size)
	_tween.tween_interval(time_for(text))
	_close()


## 그림과 짧은 글을 hush를 부를 때까지 계속 보여 준다.
func ask(picture: String, text: String) -> void:
	_picture.texture = Ui.texture(picture)
	_picture.visible = true
	_picture.pixel_size = PICTURE / _picture.texture.get_height()
	_label.text = text
	_label.pixel_size = TEXT_SIZE * 1.6 / _label.font_size
	var wide := _label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _label.font_size).x * _label.pixel_size
	_picture.offset.x = -wide / 2.0 / _picture.pixel_size
	_label.offset.x = PICTURE / 2.0 / _label.pixel_size
	_fit(Vector2(wide + PICTURE, PICTURE - 0.06))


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
