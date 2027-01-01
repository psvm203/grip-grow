class_name Player
extends CharacterBody3D
## 주인공. 1인칭에서는 그림자만, 3인칭에서는 온몸이 보인다.

var frozen := false
## 바라보는 방향. 걷는 방향의 기준이 된다.
var yaw := 0.0
## 몸이 향한 방향. 3인칭에서 가만히 서 있으면 시점만 돌아 yaw와 달라진다.
var facing := 0.0
var avatar: Avatar

## 피버 타임에 빨라져도 걸어 다니기 어렵지 않게 이보다(m/s) 빨라지지는 않는다.
const FASTEST := 13.0

## 제트부츠: 스페이스바를 누르는 동안 떠오르는 힘(m/s²)과 가장 빠르게 오르내리는 빠르기(m/s).
const JET := 5
const THRUST := 26.0
const RISE := 5.0
const SINK := 3.4
const GRAVITY := 15.0
## 사람과 사람 사이의 거리(m)와 키.
const WIDTH := 0.62
const TALL := 1.25
## 이보다(m/s) 빠르게 맞부딪치면 날아간다. 날아가는 빠르기는 부딪친 빠르기에 비례하고, 이보다 빨라지지는 않는다.
const CRASH := 8.5
const FARTHEST_PUSH := 15.0
## 한 번 날아간 뒤 다시 날아갈 수 있을 때까지의 시간(초).
const CRASH_REST := 0.8

## 다른 사람과 세게 부딪쳤다. push는 상대가 날아가는 속도다.
signal crashed(id: int, push: Vector3)

## 킥보드 바퀴와 제트부츠의 소리: 이동속도 단계 → [파일, 크기].
const RIDES := {4: ["ride_roll", 0.11], 5: ["ride_jet", 0.1]}

## 부딪힐 수 있는 사람들의 [번호, 위치]를 알려 주는 함수.
var crowd := Callable()
## 발이 올라갈 수 있는 높이(m). 천장이 있는 가게에서는 머리가 닿지 않게 낮다.
var ceiling := 8.0

## 위로 오르는 빠르기와, 날아가는 중인지, 다시 날아갈 수 있을 때까지 남은 시간.
var _lift := 0.0
var _flung := false
var _crash_rest := 0.0
## 사람마다 바로 앞 순간의 위치.
var _seen := {}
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
	# 손 바로 위는 큰 머리에 가리므로 손 옆에 띄운다. 앞에서 볼 때 얼굴도 가리지 않는다.
	_credit_label.position = Vector3(-0.5, 0.56, 0.3)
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
	var label := Toys.label("", 0.13, Color.WHITE, Color("6b5a78"), avatar)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 6
	label.outline_render_priority = 5
	return label


func _physics_process(delta: float) -> void:
	var direction := Vector2.ZERO
	if not frozen:
		direction = Input.get_vector("left", "right", "up", "down")
	if direction != Vector2.ZERO:
		# 3인칭에서는 가는 쪽으로 몸을 돌린다. 1인칭에서는 늘 바라보는 쪽을 향한다.
		facing = yaw + (atan2(-direction.x, -direction.y) if Game.settings.third else 0.0)
	var walk := Data.WALK_SPEED[Game.level("speed")]
	var speed := clampf(walk * Game.rush(), walk, maxf(walk, FASTEST))
	var target := Basis(Vector3.UP, yaw) * Vector3(direction.x, 0, direction.y) * speed
	var flat := Vector3(velocity.x, 0, velocity.z)
	# 날아가는 동안에는 발이 닿을 때까지 마음대로 방향을 바꾸지 못한다.
	flat = flat.lerp(target, 1.0 - exp(-delta * (0.9 if _flung else 12.0)))
	if flat.length() < 0.05 and target == Vector3.ZERO:
		flat = Vector3.ZERO
	var thrust := _fly(delta)
	velocity = flat + Vector3(0, _lift, 0)
	move_and_slide()
	_land()
	_meet(delta)
	avatar.airborne = position.y > 0.02
	avatar.animate(delta, facing, Vector2(velocity.x, velocity.z).length(), thrust)
	_hum(delta, thrust)


## 제트부츠를 신고 스페이스바를 누르면 떠오르고, 놓으면 사뿐히 내려온다. 떠오르는 힘(0~1)을 돌려준다.
func _fly(delta: float) -> float:
	var rising := not frozen and not _flung and Game.level("speed") == JET and Input.is_action_pressed("action")
	if rising:
		# 천장 가까이에서는 천천히 멈춘다.
		_lift = move_toward(_lift, RISE * clampf((ceiling - position.y) / 0.6, 0.0, 1.0), THRUST * delta)
	elif position.y > 0.0 or _lift > 0.0:
		_lift = maxf(_lift - GRAVITY * delta, -30.0 if _flung else -SINK if Game.level("speed") == JET else -9.0)
	return float(rising)


## 바닥이나 기계 위에 내려앉는다.
func _land() -> void:
	# 기계 지붕에 걸리면 더 떨어지지 않는다.
	if _lift < 0.0 and get_slide_collision_count() > 0 and velocity.y > _lift * 0.5:
		_touch_down()
	if position.y <= 0.0:
		position.y = 0.0
		if _lift <= 0.0:
			_touch_down()
	elif position.y > ceiling:
		position.y = ceiling
		_lift = minf(_lift, 0.0)


func _touch_down() -> void:
	if _flung:
		_flung = false
		Sfx.play("bounce", -4.0, 0.8)
	_lift = 0.0


## 다른 사람과는 겹치지 않게 밀려나고, 제트부츠를 신고 달려와 세게 부딪치면 둘 다 날아간다.
func _meet(delta: float) -> void:
	_crash_rest = maxf(0.0, _crash_rest - delta)
	if not crowd.is_valid():
		return
	var seen := {}
	for person: Array in crowd.call():
		var place: Vector3 = person[1]
		var before: Vector3 = _seen.get(person[0], place)
		seen[person[0]] = place
		var gap := Vector3(position.x - place.x, 0, position.z - place.z)
		if absf(position.y - place.y) > TALL or gap.length() >= WIDTH:
			continue
		var way := gap.normalized() if gap.length() > 0.01 else Basis(Vector3.UP, yaw).z
		var closing := (((place - before) / maxf(delta, 0.001)).limit_length(FASTEST * 1.5) - velocity).dot(way)
		if closing > CRASH and _crash_rest <= 0.0:
			var power := minf(closing * 0.75, FARTHEST_PUSH)
			crashed.emit(person[0], -way * power + Vector3(0, power * 0.5, 0))
			launch(way * power + Vector3(0, power * 0.5, 0))
			break
		# 서로 반씩 비켜선다. 상대가 가만히 있으면 내가 모두 비킨다.
		move_and_collide(way * (WIDTH - gap.length()))
		var into := velocity.dot(way)
		if into < 0.0:
			velocity -= way * into
	_seen = seen


## 부딪쳐 날아간다.
func launch(push: Vector3) -> void:
	if _crash_rest > 0.0 or not visible:
		return
	_crash_rest = CRASH_REST
	_flung = true
	_lift = push.y
	velocity = push
	avatar.tumble()


## 탈것은 빠르게 달릴수록 크고 높은 소리를 낸다.
func _hum(delta: float, thrust := 0.0) -> void:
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
	var rush := maxf(thrust, clampf(Vector2(velocity.x, velocity.z).length() / Data.WALK_SPEED[level], 0.0, 1.0))
	_ride.volume_linear = lerpf(_ride.volume_linear, RIDES[level][1] * rush, 1.0 - exp(-delta * 7.0))
	_ride.pitch_scale = 0.8 + 0.3 * rush
	if rush > 0.05 and not _ride.playing:
		_ride.play()
	elif rush <= 0.05 and _ride.playing and _ride.volume_linear < 0.002:
		_ride.stop()
