class_name Player
extends CharacterBody3D
## 주인공. 1인칭이라 화면에는 그림자만 보인다.

var frozen := false
var lift := 0.0
## 바라보는 방향. 걷는 방향의 기준이 된다.
var yaw := 0.0

## 피버 타임에 빨라져도 걸어 다니기 어렵지 않게 이보다(m/s) 빨라지지는 않는다.
const FASTEST := 13.0

## 킥보드 바퀴와 제트부츠의 소리: 이동속도 단계 → [파일, 크기].
const RIDES := {4: ["ride_roll", 0.11], 5: ["ride_jet", 0.1]}

var _avatar: Avatar
var _ride: AudioStreamPlayer
var _ride_level := 0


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
	_ride = AudioStreamPlayer.new()
	_ride.bus = &"Sound"
	add_child(_ride)
	Game.bag_changed.connect(_show_bag)
	_show_bag()


func _show_bag() -> void:
	_avatar.show_dolls(Game.bag_top())


func _physics_process(delta: float) -> void:
	var direction := Vector2.ZERO
	if not frozen:
		direction = Input.get_vector("left", "right", "up", "down")
	var walk := Data.WALK_SPEED[Game.level("speed")]
	var speed := clampf(walk * Game.rush(), walk, maxf(walk, FASTEST))
	var target := Basis(Vector3.UP, yaw) * Vector3(direction.x, 0, direction.y) * speed
	velocity = velocity.lerp(target, 1.0 - exp(-delta * 12.0))
	if velocity.length() < 0.05 and target == Vector3.ZERO:
		velocity = Vector3.ZERO
	move_and_slide()
	position.y = 0.0
	_avatar.lift = lift
	_avatar.animate(delta, yaw, velocity.length())
	_hum(delta)


## 탈것은 빠르게 달릴수록 크고 높은 소리를 낸다.
func _hum(delta: float) -> void:
	var level := Game.level("speed")
	if level != _ride_level:
		_ride_level = level
		_ride.stop()
		if RIDES.has(level):
			_ride.stream = load("res://assets/audio/%s.ogg" % RIDES[level][0])
			(_ride.stream as AudioStreamOggVorbis).loop = true
			_ride.volume_linear = 0.0
	if not RIDES.has(level):
		return
	var rush := clampf(velocity.length() / Data.WALK_SPEED[level], 0.0, 1.0)
	_ride.volume_linear = lerpf(_ride.volume_linear, RIDES[level][1] * rush, 1.0 - exp(-delta * 7.0))
	_ride.pitch_scale = 0.8 + 0.3 * rush
	if rush > 0.05 and not _ride.playing:
		_ride.play()
	elif rush <= 0.05 and _ride.playing and _ride.volume_linear < 0.002:
		_ride.stop()
