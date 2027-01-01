class_name LuckySign
extends Node3D
## 행운의 기계 위에 떠 있는 커다란 별.

const HEIGHT := 3.98

var _star: MeshInstance3D
var _age := 0.0
var _leaving := false


func _ready() -> void:
	position.y = HEIGHT
	Toys.shape(Toys.quad(Vector2.ONE * 2.3), Toys.shader("rays", {"color": Color("ffd45c"), "rainbow": 0.0, "power": 0.8}), self, Vector3(0, 0, -0.2), false)
	_star = Toys.make("machines/star", 0.84, self, Vector3(0, -0.36, 0))
	_star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scale = Vector3.ONE * 0.01
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func leave() -> void:
	if _leaving:
		return
	_leaving = true
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE * 0.01, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	_age += delta
	_star.rotation.y = sin(_age * 1.7) * 0.5
	position.y = HEIGHT + sin(_age * 2.1) * 0.05
