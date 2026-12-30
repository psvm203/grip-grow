class_name ContestBell
extends Node3D
## 판매대의 종. 치면 뽑기 대회가 열린다. 열 수 있을 때는 이따금 폴짝 뛰며 반짝인다.

const AT := Vector3(1.2, 0.99, 0.34)
const NUDGE_SECONDS := 2.4

var _look: MeshInstance3D
var _jelly: Jelly
var _wait := 1.0
var _hop := 0.0


func _ready() -> void:
	position = AT
	_look = Toys.make("machines/contest_bell", 0.82)
	add_child(_look)
	_jelly = Jelly.new(_look)


func is_aimed(from: Vector3, way: Vector3) -> bool:
	return visible and Shop.aim_gap(self, AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 0.36, 0.4)), from, way) < Shop.POKE_REACH


func ring() -> void:
	_jelly.kick(3.4)
	_hop = 1.0
	Sfx.play("bell_ding")
	Effects.burst(self, global_position + Vector3(0, 0.3, 0), Color("ffe28a"), 10, "sparkle", 1.6, 0.1)


func _process(delta: float) -> void:
	visible = Game.level("shop") >= Data.CONTEST_SHOP
	if not visible:
		return
	_jelly.step(delta)
	_hop = maxf(0.0, _hop - delta * 2.2)
	_look.position.y = absf(sin(_hop * PI * 2.0)) * 0.1 * _hop
	_look.rotation.z = sin(_hop * PI * 6.0) * 0.16 * _hop
	var ready_now := Game.can_ring()
	# 쉬는 동안에는 조금 어둡게 보여 준다.
	_look.set_instance_shader_parameter("tint", Color.WHITE if ready_now or not Game.contest.is_empty() else Color(0.74, 0.72, 0.82))
	_wait -= delta
	if ready_now and _wait <= 0.0:
		_wait = NUDGE_SECONDS
		_hop = maxf(_hop, 0.6)
		Effects.burst(self, global_position + Vector3(0, 0.28, 0), Color("ffe28a"), 3, "sparkle", 0.9, 0.08)
