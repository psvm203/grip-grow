class_name GiftBalloon
extends Node3D
## 가게를 가로질러 떠다니는 선물 풍선. 바라보고 클릭하면 터지면서 선물이 나온다.

## 풍선이 지나가는 통로의 양쪽 끝(x)과 높이.
const LEFT := -13.0
const RIGHT := 12.0
const HEIGHT := 1.65
const REACH := 13.0
## 화면 가운데에서 이만큼(m) 벗어나도 맞힌 것으로 친다.
const EASY := 0.62

var id := 0
## 터졌거나 다 지나가서 곧 사라진다.
var leaving := false

var _way := 0.0
var _age := 0.0
var _width := 0.0
var _body: MeshInstance3D
var _phase := 0.0


static func create(info: Dictionary, width: float) -> GiftBalloon:
	var balloon := GiftBalloon.new()
	balloon.id = int(info.id)
	balloon._way = float(info.way)
	balloon._width = width
	balloon._age = clampf(Data.BALLOON_TIME - Game.balloon_wait, 0.0, Data.BALLOON_TIME)
	balloon._phase = balloon._way * 40.0
	return balloon


func _ready() -> void:
	_body = Toys.make("props/gift_balloon", 0.95)
	_body.set_instance_shader_parameter("hue", fposmod(_way * 7.0, 1.0))
	add_child(_body)
	_place()


## 시간에 따라 정해진 길. way의 크기로 방향과 앞뒤 위치를 정해 모두의 화면에서 같은 곳을 지난다.
func _place() -> void:
	var t := _age / Data.BALLOON_TIME
	var forward := _way < 0.5
	var x := lerpf(LEFT, RIGHT + _width, t if forward else 1.0 - t)
	var lane := lerpf(-1.6, 1.4, fposmod(_way * 2.0, 1.0))
	position = Vector3(x, HEIGHT + sin(_phase + _age * 0.9) * 0.22, lane + sin(_phase + _age * 0.55) * 0.8)
	scale = Vector3.ONE * maxf(0.001, minf(smoothstep(0.0, 0.04, t), smoothstep(1.0, 0.97, t)))


## 다 지나간 풍선은 조용히 사라진다. 터진 풍선이면 곧바로 burst가 불린다.
func leave() -> void:
	leaving = true
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())


func _process(delta: float) -> void:
	_age = minf(Data.BALLOON_TIME, _age + delta)
	_place()
	_body.rotation = Vector3(sin(_age * 1.3) * 0.08, sin(_age * 0.5) * 0.6, cos(_age * 1.1) * 0.09)


## from에서 way 쪽을 볼 때 풍선이 화면 가운데에 있는지.
func is_aimed(from: Vector3, way: Vector3) -> bool:
	var gap := global_position + Vector3(0, 0.1, 0) - from
	var along := gap.dot(way)
	return along > 0.5 and along < REACH and (gap - way * along).length() < EASY


## 풍선 조각을 뿌리고 사라진다.
func burst() -> void:
	var at := global_position + Vector3(0, 0.3, 0)
	Effects.confetti(get_parent(), at, 46)
	Effects.burst(get_parent(), at, Color("ffd9e8"), 20, "sparkle", 3.6, 0.3)
	queue_free()
