class_name Player
extends CharacterBody3D
## 주인공. 1인칭에서는 그림자만, 3인칭에서는 온몸이 보인다.

var frozen := false
## 바라보는 방향. 걷는 방향의 기준이 된다.
var yaw := 0.0
var avatar: Avatar

## 피버 타임에 빨라져도 걸어 다니기 어렵지 않게 이보다(m/s) 빨라지지는 않는다.
const FASTEST := 13.0

## 킥보드 바퀴와 제트부츠의 소리: 이동속도 단계 → [파일, 크기].
const RIDES := {4: ["ride_roll", 0.11], 5: ["ride_jet", 0.1]}

var _doll_label: Label3D
var _credit_label: Label3D
var _wallet := [0, 0]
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
	avatar = Avatar.create(Net.profile.style, true)
	avatar.audible = true
	add_child(avatar)
	_doll_label = _make_label()
	_credit_label = _make_label()
	_credit_label.position = Vector3(-0.27, 0.82, 0.36)
	Net.style_changed.connect(func() -> void: avatar.wear(Net.profile.style))
	_ride = AudioStreamPlayer.new()
	_ride.bus = &"Sound"
	add_child(_ride)
	Game.bag_changed.connect(_show_bag)
	_show_bag()


func _show_bag() -> void:
	avatar.show_dolls(Game.bag_top())
	_count()


## 손에 든 지폐와 크레딧을 캐릭터에게도 들려 준다. 3인칭에서는 손 위에 크레딧 수를 보여 준다.
func show_wallet(note: int, credits: int) -> void:
	if _wallet == [note, credits]:
		return
	_wallet = [note, credits]
	avatar.show_money(note, Game.next_credit(credits))
	_count()


## 온몸을 보여 줄지, 그림자만 보여 줄지 정한다.
func show_self(seen: bool) -> void:
	if avatar.only_shadow == seen:
		avatar.only_shadow = not seen
		_count()


## 3인칭에서만 보이는 숫자: 가방 위의 인형 수와 손 위의 크레딧 수.
func _count() -> void:
	var seen := not avatar.only_shadow
	var held := Game.bag.size()
	_doll_label.visible = seen and held > 0
	_doll_label.text = "%d개" % held
	_doll_label.position = avatar.load_spot() + Vector3(0, 0.42 if Game.level("bag") == 0 else 0.34, 0)
	_credit_label.visible = seen and _wallet[1] > 0
	_credit_label.text = Data.comma(_wallet[1])


func _make_label() -> Label3D:
	var label := Toys.label("", 0.13, Color.WHITE, Color("6b5a78"))
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 6
	label.outline_render_priority = 5
	avatar.add_child(label)
	return label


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
	avatar.animate(delta, yaw, velocity.length())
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
