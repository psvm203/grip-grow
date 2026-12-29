class_name SpeechBubble
extends Node3D
## 점원의 말풍선. 말을 걸면 톡 튀어나왔다가 잠시 뒤 사라진다.

const TEXT_SIZE := 0.13
const PADDING := Vector2(0.24, 0.17)
const TAIL := 0.12

var _label: Label3D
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
	visible = false


func say(text: String) -> void:
	_label.text = text
	var wide := _label.font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, _label.font_size) * _label.pixel_size
	var body := wide + PADDING
	_quad.size = body + Vector2(0.04, TAIL * 2.0 + 0.04)
	_material.set_shader_parameter("board", _quad.size)
	_material.set_shader_parameter("body", body)
	visible = true
	scale = Vector3.ONE * 0.3
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(time_for(text))
	_tween.tween_property(self, "scale", Vector3.ONE * 0.05, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func() -> void: visible = false)


## 글이 길수록 오래 보여 준다(초).
static func time_for(text: String) -> float:
	return 1.3 + text.length() * 0.06
