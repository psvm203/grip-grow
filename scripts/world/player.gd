class_name Player
extends CharacterBody3D
## 주인공. 1인칭이라 화면에는 그림자만 보인다.

var frozen := false
var lift := 0.0
## 바라보는 방향. 걷는 방향의 기준이 된다.
var yaw := 0.0

var _avatar: Avatar


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.33
	capsule.height = 1.3
	shape.shape = capsule
	shape.position.y = 0.65
	add_child(shape)
	_avatar = Avatar.create(0, true)
	_avatar.audible = true
	add_child(_avatar)
	Game.bag_changed.connect(_show_bag)
	_show_bag()


func _show_bag() -> void:
	_avatar.show_dolls(Game.bag_top())


func _physics_process(delta: float) -> void:
	var direction := Vector2.ZERO
	if not frozen:
		direction = Input.get_vector("left", "right", "up", "down")
	var speed := Data.WALK_SPEED[Game.level("speed")]
	var target := Basis(Vector3.UP, yaw) * Vector3(direction.x, 0, direction.y) * speed
	velocity = velocity.lerp(target, 1.0 - exp(-delta * 12.0))
	if velocity.length() < 0.05 and target == Vector3.ZERO:
		velocity = Vector3.ZERO
	move_and_slide()
	position.y = 0.0
	_avatar.lift = lift
	_avatar.animate(delta, yaw, velocity.length())
