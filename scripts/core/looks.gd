class_name Looks
extends RefCounted
## 캐릭터 꾸미기에서 고르는 모습. 모습은 {항목: 번호}로 적어 이 컴퓨터(Net.profile)에 저장하고, 함께하는 사람에게도 보낸다.
## 모델은 tools/blender/make_looks.py에서 만들고, 고른 색은 흰 모델에 곱해 칠한다.

## 고를 수 있는 모양: [모델 이름(없으면 빈칸), 보여 줄 이름].
const SHAPES := {
	"hat": [["", "없음"], ["hat_claw", "집게 모자"], ["hat_cap", "야구 모자"], ["hat_beret", "베레모"], ["hat_beanie", "털모자"], ["hat_bunny", "토끼 머리띠"], ["hat_cat", "고양이 머리띠"], ["hat_flower", "꽃 머리띠"]],
	"hair": [["hair_bob", "단발"], ["hair_short", "짧은 머리"], ["hair_long", "긴 머리"], ["hair_pigtails", "양갈래"], ["hair_bun", "똥머리"], ["hair_curly", "곱슬머리"],
		["hair_crop", "스포츠 머리"], ["hair_dandy", "댄디컷"], ["hair_parted", "가르마 머리"], ["hair_spiky", "뾰족 머리"], ["hair_wolf", "울프컷"], ["hair_pompadour", "올백 머리"]],
	"face": [["face_smile", "방긋"], ["face_happy", "활짝"], ["face_sleepy", "꾸벅꾸벅"], ["face_cat", "새침"]],
	"glasses": [["", "없음"], ["glasses_round", "동그란 안경"], ["glasses_sun", "선글라스"], ["glasses_heart", "하트 안경"]],
	"bag": [["", "보이기"], ["hidden", "숨기기"]],
	"clothes": [["overalls", "멜빵바지"], ["hoodie", "후드티"], ["dress", "원피스"], ["stripe", "줄무늬 티"], ["apron", "앞치마"]],
}
const BRIGHT: Array[Color] = [
	Color("ff9fbd"), Color("ff8f86"), Color("ffb77d"), Color("ffd766"), Color("9bdc9f"), Color("7fd6cf"), Color("8fc1f0"), Color("b9a5f5"), Color("fffaf6"), Color("6f6787"),
]
const COLORS := {
	"hat_color": BRIGHT,
	"hair_color": [Color("8a5f56"), Color("4c4150"), Color("c98a5a"), Color("f2cf86"), Color("ff9f8f"), Color("ffb0cb"), Color("c9b3f2"), Color("a5c8f5"), Color("9fdcc0"), Color("f0ebf2")],
	"skin": [Color("ffe8da"), Color("ffdcc6"), Color("f3c5a2"), Color("d9a27c"), Color("a8775a")],
	"clothes_color": BRIGHT,
}
## 옷마다 [소매의 색, 다리의 색]. pick은 고른 색, bare는 맨다리다.
const CREAM := Color("fff6e2")
const DENIM := Color("8f9ccb")
const OUTFITS := {
	"overalls": [CREAM, "pick"], "hoodie": ["pick", DENIM], "dress": ["pick", "bare"], "stripe": [CREAM, DENIM], "apron": [CREAM, DENIM],
}
## 처음 정한 모습: 집게 모자에 멜빵바지.
const FIRST := {"hat": 1, "hat_color": 0, "hair": 0, "hair_color": 0, "face": 0, "skin": 1, "glasses": 0, "clothes": 0, "clothes_color": 6, "bag": 0}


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


## 처음 게임을 켠 사람의 모습. 함께할 때 서로 구분되게 모자와 옷의 색만 아무렇게나 고른다.
static func newcomer() -> Dictionary:
	var style := FIRST.duplicate()
	for field: String in ["hat_color", "clothes_color"]:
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


## 위로 솟은 머리는 모자를 쓰면 눌린 모양으로 바꾸어, 머리카락이 모자를 뚫고 나오지 않게 한다.
const UNDER_HAT := {"hair_spiky": "hair_short", "hair_pompadour": "hair_crop"}


static func shape(style: Dictionary, field: String) -> String:
	var picked: String = SHAPES[field][style[field]][0]
	return UNDER_HAT.get(picked, picked) if field == "hair" and style.get("hat", 0) > 0 else picked


static func color(style: Dictionary, field: String) -> Color:
	return COLORS[field][style[field]]


## 옷의 부분(0은 소매, 1은 다리)에 칠할 색.
static func outfit_color(style: Dictionary, part: int) -> Color:
	var paint: Variant = OUTFITS[shape(style, "clothes")][part]
	if paint is Color:
		return paint
	return color(style, "skin" if paint == "bare" else "clothes_color")


static func model(path: String, paint := Color.WHITE) -> MeshInstance3D:
	var node := Toys.make("look/" + path)
	node.set_instance_shader_parameter("tint", paint)
	return node


## 소매와 손. 1인칭 화면의 손도 같은 모습이다.
static func arm(style: Dictionary) -> Node3D:
	var node := Node3D.new()
	node.add_child(model("sleeve", outfit_color(style, 0)))
	node.add_child(model("skin_hand", color(style, "skin")))
	return node
