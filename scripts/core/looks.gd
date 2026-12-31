class_name Looks
extends RefCounted
## 캐릭터 꾸미기에서 고르는 모습. 모습은 {항목: 번호}로 적어 이 컴퓨터(Net.profile)에 저장하고, 함께하는 사람에게도 보낸다.
## 모델은 tools/blender/make_looks.py에서 만들고, 고른 색은 흰 모델에 곱해 칠한다.

## 고를 수 있는 모양: [모델 이름(없으면 빈칸), 보여 줄 이름].
const SHAPES := {
	"hat": [["", "없음"], ["hat_claw", "집게 모자"], ["hat_cap", "야구 모자"], ["hat_beret", "베레모"], ["hat_beanie", "털모자"], ["hat_bunny", "토끼 머리띠"], ["hat_cat", "고양이 머리띠"], ["hat_flower", "꽃 머리띠"]],
	"hair": [["hair_bob", "단발"], ["hair_short", "짧은 머리"], ["hair_long", "긴 머리"], ["hair_pigtails", "양갈래"], ["hair_bun", "똥머리"], ["hair_curly", "곱슬머리"],
		["hair_crop", "스포츠 머리"], ["hair_dandy", "댄디컷"], ["hair_parted", "가르마 머리"], ["hair_spiky", "뾰족 머리"], ["hair_wolf", "울프컷"], ["hair_pompadour", "올백 머리"], ["hair_ponytail", "포니테일"]],
	"face": [["face_smile", "방긋"], ["face_happy", "활짝"], ["face_sleepy", "꾸벅꾸벅"], ["face_cat", "새침"], ["face_bean", "콩알 눈"], ["face_wink", "윙크"]],
	"glasses": [["", "없음"], ["glasses_round", "동그란 안경"], ["glasses_sun", "선글라스"], ["glasses_heart", "하트 안경"]],
	"bag": [["", "보이기"], ["hidden", "숨기기"]],
	"clothes": [["overalls", "멜빵바지"], ["hoodie", "후드티"], ["dress", "원피스"], ["stripe", "줄무늬 티"], ["apron", "앞치마"], ["vest", "조끼"], ["jacket", "재킷"]],
}
const BRIGHT: Array[Color] = [
	Color("ff9fbd"), Color("ff8f86"), Color("ffb77d"), Color("ffd766"), Color("9bdc9f"), Color("7fd6cf"), Color("8fc1f0"), Color("b9a5f5"), Color("fffaf6"), Color("6f6787"),
]
const COLORS := {
	"hat_color": BRIGHT,
	"hair_color": [Color("8a5f56"), Color("4c4150"), Color("c98a5a"), Color("f2cf86"), Color("ff9f8f"), Color("ffb0cb"), Color("c9b3f2"), Color("a5c8f5"), Color("62d2cb"), Color("f0ebf2")],
	"skin": [Color("ffe8da"), Color("ffdcc6"), Color("f3c5a2"), Color("d9a27c"), Color("a8775a")],
	"clothes_color": BRIGHT,
}
## 옷마다 [소매의 모양, 소매의 색, 바지의 모양, 바지의 색]. 색이 PICK이면 고른 색이고, 바지의 모양이 비어 있으면 맨다리다.
const PICK := Color.TRANSPARENT
const CREAM := Color("fff9ee")
const WHITE := Color("fffdf8")
const NAVY := Color("5a6596")
const CHARCOAL := Color("565263")
const OUTFITS := {
	"overalls": ["sleeve_short", CREAM, "leg_short", PICK], "hoodie": ["sleeve_long", PICK, "leg_short", CHARCOAL], "dress": ["sleeve_short", CREAM, "", PICK],
	"stripe": ["sleeve_short", CREAM, "leg_short", PICK], "apron": ["sleeve_long", CREAM, "leg_long", NAVY], "vest": ["sleeve_band", WHITE, "leg_short", NAVY],
	"jacket": ["sleeve_long", PICK, "leg_long", PICK],
}
## 머리끈처럼 색이 정해진 장식이 따로 있는 머리.
const TIED: Array[String] = ["hair_pigtails", "hair_bun", "hair_ponytail"]
## 등까지 내려와 가방을 뒤로 밀어내는 머리와 밀어내는 거리(m).
const LONG := {"hair_long": 0.27, "hair_wolf": 0.17}
## 처음 정한 모습: 민트색 포니테일에 동그란 안경, 조끼.
const FIRST := {"hat": 0, "hat_color": 0, "hair": 12, "hair_color": 8, "face": 3, "skin": 1, "glasses": 1, "clothes": 5, "clothes_color": 5, "bag": 0}


static func count(field: String) -> int:
	return (SHAPES[field] if SHAPES.has(field) else COLORS[field]).size()


## 빠지거나 잘못된 항목을 처음 모습으로 채운다. 저장 파일과 다른 사람에게서 받은 값에 쓴다.
static func clean(style: Variant) -> Dictionary:
	var result := FIRST.duplicate()
	if style is Dictionary:
		for field: String in result:
			var value: Variant = style.get(field)
			if (value is int or value is float) and is_finite(value) and int(value) >= 0 and int(value) < count(field):
				result[field] = int(value)
	return result


## 처음 게임을 켠 사람의 모습. 함께할 때 서로 구분되게 머리카락과 옷의 색만 아무렇게나 고른다.
static func newcomer() -> Dictionary:
	var style := FIRST.duplicate()
	for field: String in ["hair_color", "clothes_color"]:
		style[field] = randi() % count(field)
	return style


static func random() -> Dictionary:
	var style := {}
	for field: String in FIRST:
		style[field] = randi() % count(field)
	# 가방을 숨길지는 옷차림이 아니므로 그대로 둔다.
	style.bag = Net.profile.style.get("bag", 0)
	return style


## 등에 멘 가방(종이봉투부터 산타 보따리까지)을 숨겼는지.
static func hides_bag(style: Dictionary) -> bool:
	return style.get("bag", 0) == 1


static func shape(style: Dictionary, field: String) -> String:
	return SHAPES[field][style[field]][0]


static func color(style: Dictionary, field: String) -> Color:
	return COLORS[field][style[field]]


## 옷의 소매(0)나 바지(2). 없으면 null이다.
static func cloth(style: Dictionary, part: int) -> MeshInstance3D:
	var outfit: Array = OUTFITS[shape(style, "clothes")]
	if outfit[part].is_empty():
		return null
	return model(outfit[part], color(style, "clothes_color") if outfit[part + 1] == PICK else outfit[part + 1])


static func model(path: String, paint := Color.WHITE) -> MeshInstance3D:
	var node := Toys.make("look/" + path)
	node.set_instance_shader_parameter("tint", paint)
	return node


## 소매와 팔. 1인칭 화면의 손도 같은 모습이다.
static func arm(style: Dictionary) -> Node3D:
	return _limb(style, 0, "skin_arm")


static func leg(style: Dictionary) -> Node3D:
	return _limb(style, 2, "skin_leg")


static func _limb(style: Dictionary, part: int, bare: String) -> Node3D:
	var node := Node3D.new()
	node.add_child(model(bare, color(style, "skin")))
	var over := cloth(style, part)
	if over:
		node.add_child(over)
	return node


## 머리와 얼굴, 머리카락, 모자, 안경. 모자를 쓰면 머리카락은 모자 속에 눌린 모양(_hat)이 된다.
static func head(style: Dictionary) -> Array[MeshInstance3D]:
	var parts: Array[MeshInstance3D] = [model("skin_head", color(style, "skin")), model(shape(style, "face"))]
	var under := "_hat" if style.hat > 0 else ""
	var hair := shape(style, "hair")
	parts.append(model(hair + under, color(style, "hair_color")))
	if TIED.has(hair):
		parts.append(model(hair.replace("hair_", "tie_") + under))
	if style.hat > 0:
		parts.append(model(shape(style, "hat"), color(style, "hat_color")))
	if style.glasses > 0:
		parts.append(model(shape(style, "glasses")))
	return parts


## 목과 옷의 몸통
static func body(style: Dictionary) -> Array[MeshInstance3D]:
	var clothes := shape(style, "clothes")
	return [model("skin_neck", color(style, "skin")), model("plain_" + clothes), model("clothes_" + clothes, color(style, "clothes_color"))]
