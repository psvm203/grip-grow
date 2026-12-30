class_name Gossip
extends RefCounted
## 구경꾼을 톡 건드리면 들려주는 이야기. 지금 가게에서 벌어지는 일, 저와 닮은 인형, 건드려 볼 만한 소품을 귀띔한다.

const CHAT: Array[String] = ["구경하러 왔어요!", "저도 뽑고 싶어요!", "여기 재밌네요!", "앗, 간지러워요!", "친구한테도\n알려 줘야지!", "소품 뒤에 가끔\n크레딧이 숨어 있어요!"]
## 가게마다 있는 소품 이야기: [소품, 말]
const TIPS: Array[Array] = [
	[["trash_cans", "쓰레기통에\n누가 사나 봐요!"], ["crates", "상자를 톡 치니까\n들썩거려요!"]],
	[["gumball", "껌볼 기계를 톡 치면\n껌이 굴러 나와요!"], ["notebooks_shelf", "책장을 건드리면\n색종이가 터져요!"]],
	[["dance_machine", "춤 기계를 켜 주면\n저도 같이 출래요!"], ["vending", "자판기를 톡 치면\n캔이 나온대요!"]],
	[["fountain", "분수에 동전을 던지고\n소원을 빌어 봐요!"], ["mannequin", "마네킹이 빙글\n도는 거 보셨어요?"]],
	[["balloon_cart", "풍선 수레를 톡 치면\n풍선이 날아가요!"]],
	[["moon_rock", "달 바위가 둥실\n떠오르는 거 보셨어요?"], ["rocket", "로켓을 톡 치면\n날아간대요!"]],
]


## doll은 말하는 구경꾼의 인형 번호다. last와 같은 말은 고르지 않는다.
static func pick(doll: int, last := "") -> String:
	var topics := [CHAT + tips(Game.level("shop")), [about(doll)], news()]
	topics = topics.map(func(lines: Array) -> Array: return lines.filter(func(line: String) -> bool: return line != last))
	return (topics.filter(func(lines: Array) -> bool: return not lines.is_empty()).pick_random() as Array).pick_random()


static func tips(shop: int) -> Array:
	return TIPS[shop].map(func(tip: Array) -> String: return tip[1])


## 저와 닮은 인형 이야기.
static func about(doll: int) -> String:
	var info := Data.DOLLS[doll]
	var home: int = Data.MACHINES[info.kind].shop
	var count := Game.collected[doll]
	if home > Game.level("shop"):
		return "저는 %s에서 왔어요!\n언젠가 놀러 오세요." % Data.SHOPS[home]
	if Game.collected[Data.shiny(doll)] > 0:
		return "금빛으로 빛나는 저를\n만나셨다면서요?"
	if count == 0:
		return "저랑 닮은 인형도\n뽑아 주세요!" if int(info.grade) <= Data.top_grade(Game.level("shop")) else "저랑 닮은 인형은\n더 큰 가게에 있대요!"
	if count < 10:
		return "저랑 닮은 인형을\n%d개나 뽑으셨네요!" % count
	return "도감에서 제 비밀\n이야기 읽어 보셨어요?"


## 지금 가게에서 벌어지는 일.
static func news() -> Array:
	var lines: Array[String] = []
	if Game.in_fever():
		lines.append("온통 무지개색이에요!\n지금 뽑으세요!")
	if not Game.lucky.is_empty():
		lines.append("%s 기계에\n별이 떴어요!" % Data.MACHINES[Game.lucky].name)
	if not Game.hider.is_empty():
		lines.append("어디서 킥킥 웃는\n소리가 나요!")
	if not Game.contest.is_empty():
		lines.append("대회 중이죠?\n힘내세요!")
	return lines
