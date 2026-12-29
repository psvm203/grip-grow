class_name Data
extends RefCounted
## 인형, 기계, 가게, 업그레이드의 수치를 모아 둔 곳. 밸런스는 이 파일에서 조정한다.

## 이 수만큼 인형을 뽑으면 게임의 목표를 달성한다.
const GOAL := 5000

## 함께 플레이할 수 있는 최대 인원. 인형 뽑기 기계도 이 수만큼 설치할 수 있다.
const MAX_PLAYERS := 4

## 재화는 세 가지다. 지폐(원)를 동전(크레딧)으로 바꿔 기계를 돌리고, 인형을 팔아 스타를 벌어 업그레이드한다.
const WON_PER_CREDIT := 100
const PLAY_COST := 1
const BASE_PRICE := 5.0
const LUCK_STEP := 0.22

const GRADES: Array[String] = ["일반", "고급", "희귀", "영웅", "전설", "신화", "우주"]
const GRADE_COLORS: Array[Color] = [
	Color("b9b2c4"), Color("7fcf9a"), Color("6fb4f2"), Color("b18cf0"), Color("ffa94d"), Color("ff7fa5"), Color("7c78e0"),
]
## 등급별 판매 가격 배수, 등장 가중치, 무게(밀어내기·사격), 난이도(집게·빨래집게).
const GRADE_VALUE: Array[float] = [1.0, 2.0, 4.5, 10.0, 22.0, 50.0, 120.0]
const GRADE_WEIGHT: Array[float] = [100.0, 30.0, 12.0, 5.0, 2.0, 0.8, 0.3]
const GRADE_MASS: Array[float] = [1.0, 1.15, 1.35, 1.6, 1.9, 2.25, 2.7]
const GRADE_HOLD: Array[float] = [1.0, 0.88, 0.76, 0.64, 0.53, 0.43, 0.34]

const KINDS: Array[String] = ["claw", "push", "clip", "gun"]
const MACHINES := {
	"claw": {"name": "인형 뽑기", "shop": 0, "mult": 1.0, "color": Color("ff86ac"), "hint": "WASD·방향키로 움직이고, 클릭·스페이스바로 뽑기"},
	"push": {"name": "밀어내기", "shop": 1, "mult": 1.1, "color": Color("5cc6a0"), "hint": "A/D 좌우, W/S 높이, 클릭·스페이스바로 밀기"},
	"clip": {"name": "빨래집게", "shop": 2, "mult": 0.8, "color": Color("5fa9ef"), "hint": "화살표 아래에 왔을 때 클릭·스페이스바, W/S로 층 고르기"},
	"gun": {"name": "사격", "shop": 3, "mult": 1.1, "color": Color("9c82ea"), "hint": "마우스나 WASD로 조준하고, 클릭·스페이스바로 발사"},
}

const DOLLS: Array[Dictionary] = [
	{"id": "rabbit", "name": "토끼", "kind": "claw", "grade": 0},
	{"id": "bear", "name": "곰돌이", "kind": "claw", "grade": 0},
	{"id": "cat", "name": "고양이", "kind": "claw", "grade": 1},
	{"id": "shiba", "name": "시바견", "kind": "claw", "grade": 2},
	{"id": "panda", "name": "판다", "kind": "claw", "grade": 3},
	{"id": "fox", "name": "여우", "kind": "claw", "grade": 4},
	{"id": "unicorn", "name": "유니콘", "kind": "claw", "grade": 5},
	{"id": "moon_rabbit", "name": "달토끼", "kind": "claw", "grade": 6},
	{"id": "bread", "name": "식빵", "kind": "push", "grade": 0},
	{"id": "strawberry", "name": "딸기", "kind": "push", "grade": 0},
	{"id": "pudding", "name": "푸딩", "kind": "push", "grade": 1},
	{"id": "donut", "name": "도넛", "kind": "push", "grade": 2},
	{"id": "ice_cream", "name": "아이스크림", "kind": "push", "grade": 3},
	{"id": "cake", "name": "조각 케이크", "kind": "push", "grade": 4},
	{"id": "macaron", "name": "왕관 마카롱", "kind": "push", "grade": 5},
	{"id": "star_candy", "name": "은하 별사탕", "kind": "push", "grade": 6},
	{"id": "octopus", "name": "문어", "kind": "clip", "grade": 0},
	{"id": "crab", "name": "꽃게", "kind": "clip", "grade": 0},
	{"id": "penguin", "name": "펭귄", "kind": "clip", "grade": 1},
	{"id": "jellyfish", "name": "해파리", "kind": "clip", "grade": 2},
	{"id": "turtle", "name": "거북이", "kind": "clip", "grade": 3},
	{"id": "whale", "name": "고래", "kind": "clip", "grade": 4},
	{"id": "seahorse", "name": "황금 해마", "kind": "clip", "grade": 5},
	{"id": "star_whale", "name": "별고래", "kind": "clip", "grade": 6},
	{"id": "duck", "name": "오리", "kind": "gun", "grade": 0},
	{"id": "frog", "name": "개구리", "kind": "gun", "grade": 0},
	{"id": "ghost", "name": "꼬마 유령", "kind": "gun", "grade": 1},
	{"id": "cactus", "name": "선인장", "kind": "gun", "grade": 2},
	{"id": "dino", "name": "아기 공룡", "kind": "gun", "grade": 3},
	{"id": "robot", "name": "로봇", "kind": "gun", "grade": 4},
	{"id": "dragon", "name": "꼬마 용", "kind": "gun", "grade": 5},
	{"id": "alien", "name": "외계인", "kind": "gun", "grade": 6},
]

const SHOPS: Array[String] = ["골목", "문방구", "오락실", "쇼핑몰", "놀이공원", "우주"]

const CATEGORIES: Array[Dictionary] = [
	{"id": "move", "name": "이동"},
	{"id": "money", "name": "화폐"},
	{"id": "doll", "name": "인형"},
	{"id": "auto", "name": "자동"},
	{"id": "claw", "name": "인형 뽑기"},
	{"id": "push", "name": "밀어내기"},
	{"id": "clip", "name": "빨래집게"},
	{"id": "gun", "name": "사격"},
	{"id": "shop", "name": "가게 이전"},
]

## names: 단계별 이름(0단계 포함). need: 먼저 모두 구매해야 하는 업그레이드. kind: 해금이 필요한 기계.
const UPGRADES: Array[Dictionary] = [
	{"id": "speed", "cat": "move", "name": "이동속도", "max": 5, "cost": 15.0, "grow": 8.0, "desc": "더 빠르게 걷는다.",
		"names": ["맨발", "슬리퍼", "운동화", "스케이트", "킥보드", "제트부츠"]},
	{"id": "bag", "cat": "move", "name": "인형 가방", "max": 5, "cost": 20.0, "grow": 9.0, "desc": "인형을 한 번에 더 많이 옮긴다.",
		"names": ["맨손", "종이봉투", "에코백", "책가방", "여행 캐리어", "산타 보따리"]},
	{"id": "conveyor", "cat": "move", "name": "판매 컨베이어", "max": 3, "cost": 2.0e5, "grow": 7.0, "desc": "뽑은 인형이 판매대로 저절로 이동한다.", "need": ["bag"]},
	{"id": "atm", "cat": "money", "name": "ATM", "max": 3, "cost": 18.0, "grow": 14.0, "desc": "한 번에 더 큰 돈을 인출한다.",
		"names": ["1천원", "2천원", "5천원", "5만원"]},
	{"id": "exchange", "cat": "money", "name": "동전 교환 속도", "max": 5, "cost": 9.0, "grow": 7.0, "desc": "동전이 더 빠르게 나온다."},
	{"id": "coin", "cat": "money", "name": "동전 종류", "max": 2, "cost": 60.0, "grow": 20.0, "desc": "더 큰 동전으로 바꿔 교환 시간이 줄어든다.",
		"names": ["1크레딧", "2크레딧", "5크레딧"]},
	{"id": "card", "cat": "money", "name": "신용카드", "max": 1, "cost": 4.0e5, "grow": 1.0, "desc": "ATM과 동전 교환기 없이 바로 인형을 뽑는다.", "need": ["atm", "exchange", "coin"]},
	{"id": "count", "cat": "doll", "name": "기계 속 인형 수", "max": 3, "cost": 300.0, "grow": 50.0, "desc": "기계에 인형이 더 많이 들어간다.",
		"names": ["10개", "20개", "50개", "100개"]},
	{"id": "price", "cat": "doll", "name": "판매 가격", "max": 5, "cost": 50.0, "grow": 22.0, "desc": "인형을 더 비싸게 판다.",
		"names": ["기본", "예쁜 가격표", "리본 장식", "선물 상자", "정품 인증서", "한정판"]},
	{"id": "luck", "cat": "doll", "name": "높은 등급 확률", "max": 5, "cost": 90.0, "grow": 16.0, "desc": "등급이 높은 인형이 더 자주 나온다."},
	{"id": "auto_claw", "cat": "auto", "name": "자동 인형 뽑기", "max": 1, "cost": 30000.0, "grow": 1.0, "desc": "로봇이 인형 뽑기를 대신 해 준다.", "kind": "claw"},
	{"id": "auto_push", "cat": "auto", "name": "자동 밀어내기", "max": 1, "cost": 1.2e5, "grow": 1.0, "desc": "로봇이 밀어내기를 대신 해 준다.", "kind": "push"},
	{"id": "auto_clip", "cat": "auto", "name": "자동 빨래집게", "max": 1, "cost": 5.0e5, "grow": 1.0, "desc": "로봇이 빨래집게를 대신 해 준다.", "kind": "clip"},
	{"id": "auto_gun", "cat": "auto", "name": "자동 사격", "max": 1, "cost": 2.0e6, "grow": 1.0, "desc": "로봇이 사격을 대신 해 준다.", "kind": "gun"},
	{"id": "auto_wait", "cat": "auto", "name": "대기시간", "max": 10, "cost": 30000.0, "grow": 2.5, "desc": "모든 자동 기계의 대기시간이 20%씩 줄어든다.", "any_auto": true},
	{"id": "claw_add", "cat": "claw", "name": "인형 뽑기 추가 설치", "max": MAX_PLAYERS - 1, "cost": 10.0, "grow": 1.0, "desc": "인형 뽑기 기계를 1대 더 놓는다. 여러 명이 한 대씩 뽑을 수 있다.", "kind": "claw"},
	{"id": "claw_h", "cat": "claw", "name": "레버 수평 속도", "max": 5, "cost": 7.0, "grow": 9.0, "desc": "레버가 앞뒤좌우로 빠르게 움직인다.", "kind": "claw"},
	{"id": "claw_v", "cat": "claw", "name": "레버 수직 속도", "max": 5, "cost": 7.0, "grow": 9.0, "desc": "집게가 빠르게 오르내린다.", "kind": "claw"},
	{"id": "claw_keep", "cat": "claw", "name": "포기하지 않는 집게", "max": 1, "cost": 600.0, "grow": 1.0, "desc": "인형을 떨어뜨리면 그 자리에서 바로 다시 시작한다.", "kind": "claw"},
	{"id": "claw_legs", "cat": "claw", "name": "집게 다리", "max": 4, "cost": 25.0, "grow": 13.0, "desc": "다리가 많을수록 덜 떨어뜨린다.", "kind": "claw",
		"names": ["2개", "3개", "4개", "5개", "6개"]},
	{"id": "claw_force", "cat": "claw", "name": "집게 힘", "max": 5, "cost": 12.0, "grow": 12.0, "desc": "인형을 더 세게 쥔다.", "kind": "claw"},
	{"id": "claw_size", "cat": "claw", "name": "집게 크기", "max": 5, "cost": 30.0, "grow": 14.0, "desc": "넓게 집고, 여러 인형을 함께 잡는다.", "kind": "claw"},
	{"id": "claw_magnet", "cat": "claw", "name": "자석 집게", "max": 5, "cost": 150.0, "grow": 16.0, "desc": "주변의 인형을 끌어당긴다.", "kind": "claw",
		"names": ["없음", "냉장고 자석", "말굽자석", "네오디뮴 자석", "전자석", "블랙홀"]},
	{"id": "push_speed", "cat": "push", "name": "봉 속도", "max": 5, "cost": 120.0, "grow": 11.5, "desc": "봉이 빠르게 움직이고 뻗는다.", "kind": "push"},
	{"id": "push_force", "cat": "push", "name": "미는 힘", "max": 5, "cost": 150.0, "grow": 11.0, "desc": "한 번에 더 멀리 민다.", "kind": "push"},
	{"id": "push_head", "cat": "push", "name": "봉 머리 크기", "max": 5, "cost": 250.0, "grow": 11.0, "desc": "넓은 머리로 여러 인형을 함께 민다.", "kind": "push"},
	{"id": "push_slick", "cat": "push", "name": "미끄러운 선반", "max": 5, "cost": 180.0, "grow": 11.0, "desc": "인형이 더 멀리 미끄러진다.", "kind": "push"},
	{"id": "clip_arrow", "cat": "clip", "name": "화살표 크기", "max": 5, "cost": 1000.0, "grow": 8.5, "desc": "'정확' 판정 범위가 넓어진다.", "kind": "clip"},
	{"id": "clip_loose", "cat": "clip", "name": "헐거운 빨래집게", "max": 5, "cost": 800.0, "grow": 8.5, "desc": "'아슬아슬' 판정에서 더 많이 벌어진다.", "kind": "clip"},
	{"id": "clip_multi", "cat": "clip", "name": "동시에 벌리기", "max": 4, "cost": 3000.0, "grow": 12.0, "desc": "가까운 빨래집게를 함께 벌린다.", "kind": "clip",
		"names": ["1개", "2개", "3개", "5개", "8개"]},
	{"id": "gun_power", "cat": "gun", "name": "발사 힘", "max": 5, "cost": 5000.0, "grow": 5.0, "desc": "코르크가 빠르고 곧게 날아가 세게 밀친다.", "kind": "gun"},
	{"id": "gun_size", "cat": "gun", "name": "코르크 크기", "max": 5, "cost": 6000.0, "grow": 5.0, "desc": "맞히기 쉽고 여러 인형을 함께 맞힌다.", "kind": "gun"},
	{"id": "gun_count", "cat": "gun", "name": "코르크 개수", "max": 5, "cost": 7000.0, "grow": 5.0, "desc": "1회에 쏘는 코르크가 늘어난다.", "kind": "gun",
		"names": ["3발", "4발", "5발", "6발", "8발", "10발"]},
	{"id": "gun_reload", "cat": "gun", "name": "장전 속도", "max": 5, "cost": 4500.0, "grow": 5.0, "desc": "다음 코르크를 빠르게 장전한다.", "kind": "gun"},
	{"id": "gun_steady", "cat": "gun", "name": "조준 안정", "max": 5, "cost": 3500.0, "grow": 5.0, "desc": "조준점이 덜 흔들린다.", "kind": "gun"},
	{"id": "gun_bounce", "cat": "gun", "name": "튕기는 코르크", "max": 1, "cost": 1.0e6, "grow": 1.0, "desc": "맞힌 코르크가 가까운 인형으로 한 번 더 튕긴다.", "kind": "gun"},
	{"id": "shop", "cat": "shop", "name": "가게 이전", "max": 5, "cost": 220.0, "grow": 9.0, "desc": "판매 금액이 2배가 되고, 더 높은 등급의 인형과 새 기계가 들어온다.",
		"names": ["골목", "문방구", "오락실", "쇼핑몰", "놀이공원", "우주"]},
]

const WALK_SPEED: Array[float] = [3.0, 3.8, 4.8, 6.0, 7.6, 10.0]
const BAG_SIZE: Array[int] = [1, 3, 6, 12, 25, 50]
const BELT_SPEED: Array[float] = [0.0, 2.5, 5.0, 10.0]
const ATM_BILL: Array[int] = [1000, 2000, 5000, 50000]
## ATM 단계마다 나오는 지폐: [한 장의 금액, 장수]
const ATM_NOTES: Array[Array] = [[1000, 1], [1000, 2], [5000, 1], [50000, 1]]
const EXCHANGE_RATE: Array[float] = [1.2, 2.0, 3.4, 5.8, 10.0, 18.0]
## 동전 1개의 크레딧.
const COIN_VALUE: Array[int] = [1, 2, 5]
const DOLL_COUNT: Array[int] = [10, 20, 50, 100]
const PRICE_MULT: Array[float] = [1.0, 1.4, 2.0, 3.0, 4.5, 7.0]
const CORK_COUNT: Array[int] = [3, 4, 5, 6, 8, 10]
const CLIP_MULTI: Array[int] = [1, 2, 3, 5, 8]
const AUTO_WAIT := 30.0
const AUTO_WAIT_CUT := 0.8

## 한 단계마다 곱해지는 비율.
const BOOST := {
	"claw_h": 1.27, "claw_v": 1.33,
	"push_speed": 1.3, "push_force": 1.31, "push_slick": 1.24,
	"clip_arrow": 1.23, "clip_loose": 1.25,
	"gun_power": 1.14, "gun_size": 1.2, "gun_reload": 0.74, "gun_steady": 0.7,
}

## 도감: 같은 인형을 이만큼 모으면 수입이 %p씩 증가한다.
const ALBUM_STEPS: Array[int] = [1, 10, 100]
const ALBUM_BONUS: Array[int] = [2, 4, 8]

const WALLPAPERS: Array[String] = ["민무늬", "줄무늬", "물방울", "체크", "하트", "별"]
const WEARS: Array[Dictionary] = [
	{"id": "", "name": "없음"},
	{"id": "wear_ribbon", "name": "리본", "at": Vector3(0.0, 0.93, 0.12), "scale": 0.9},
	{"id": "wear_scarf", "name": "목도리", "at": Vector3(0.0, 0.4, 0.02), "scale": 1.05},
	{"id": "wear_cape", "name": "망토", "at": Vector3(0.0, 0.42, 0.0), "scale": 1.1},
	{"id": "wear_tutu", "name": "발레 치마", "at": Vector3(0.0, 0.2, 0.0), "scale": 1.15},
	{"id": "wear_crown", "name": "왕관", "at": Vector3(0.0, 0.98, 0.0), "scale": 0.9},
	{"id": "wear_party_hat", "name": "고깔모자", "at": Vector3(0.0, 0.95, 0.0), "scale": 1.0},
	{"id": "wear_glasses", "name": "안경", "at": Vector3(0.0, 0.62, 0.38), "scale": 1.1},
]
const PROPS: Array[Dictionary] = [
	{"id": "", "name": "없음"},
	{"id": "prop_flower", "name": "화분"},
	{"id": "prop_balloon", "name": "풍선"},
	{"id": "prop_books", "name": "책 더미"},
	{"id": "prop_teacup", "name": "찻잔"},
	{"id": "prop_lamp", "name": "스탠드"},
	{"id": "prop_star", "name": "별 장식"},
	{"id": "prop_gift", "name": "선물 상자"},
]
const PALETTE: Array[Color] = [
	Color("ffc2d4"), Color("ffd3b0"), Color("fff0b3"), Color("c5efc4"), Color("b9e6f5"), Color("c3d0ff"), Color("dfc8ff"), Color("fffaf4"),
]

static var _upgrades := {}
static var _dolls_by_kind := {}


static func upgrade(id: String) -> Dictionary:
	if _upgrades.is_empty():
		for item in UPGRADES:
			_upgrades[item.id] = item
	return _upgrades[id]


static func upgrade_cost(id: String, level: int) -> float:
	var item := upgrade(id)
	return nice(item.cost * pow(item.grow, level))


## 가격을 앞 두 자리만 남겨 읽기 쉽게 만든다.
static func nice(value: float) -> float:
	if value < 100.0:
		return ceilf(value)
	var unit := pow(10.0, floorf(log(value) / log(10.0) + 1e-9) - 1.0)
	return roundf(value / unit) * unit


## 업그레이드 카드에 보여 줄 단계별 효과.
static func effect(id: String, level: int) -> String:
	if BOOST.has(id):
		return "×%s" % String.num(pow(BOOST[id], level), 2)
	match id:
		"speed": return "초속 %sm" % String.num(WALK_SPEED[level], 1)
		"bag": return "%d개" % BAG_SIZE[level]
		"conveyor": return "초속 %sm" % String.num(BELT_SPEED[level], 1) if level > 0 else "없음"
		"atm": return won(ATM_BILL[level])
		"exchange": return "초당 %s개" % String.num(EXCHANGE_RATE[level], 1)
		"coin": return credit(COIN_VALUE[level])
		"count": return "%d개" % DOLL_COUNT[level]
		"claw_add": return "%d대" % (1 + level)
		"price": return "×%s" % String.num(PRICE_MULT[level], 1)
		"luck": return "희귀 이상 ×%s" % String.num(pow(1.0 + LUCK_STEP * level, 2.0), 1)
		"auto_wait": return "%s초" % String.num(AUTO_WAIT * pow(AUTO_WAIT_CUT, level), 1)
		"claw_legs": return "%d개" % (2 + level)
		"claw_size": return "폭 %dcm" % (30 + 6 * level)
		"claw_magnet": return "+%dcm" % roundi(6.4 * level)
		"claw_force": return "%d단계" % level
		"push_head": return "폭 %dcm" % (17 + 12 * level)
		"clip_multi": return "%d개" % CLIP_MULTI[level]
		"gun_count": return "%d발" % CORK_COUNT[level]
		"shop": return SHOPS[level]
	return "설치됨" if level > 0 else "없음"


static func dolls_of(kind: String) -> Array:
	if _dolls_by_kind.is_empty():
		for key in KINDS:
			_dolls_by_kind[key] = []
		for i in DOLLS.size():
			_dolls_by_kind[DOLLS[i].kind].append(i)
	return _dolls_by_kind[kind]


static func top_grade(shop: int) -> int:
	return mini(shop + 1, GRADES.size() - 1)


## 등급별 등장 확률. 기계마다 일반 등급은 두 종류라 등급 단위로 나눈다.
static func grade_chances(shop: int, luck: int) -> Array[float]:
	var result: Array[float] = []
	var total := 0.0
	for grade in GRADES.size():
		var weight := GRADE_WEIGHT[grade] * pow(1.0 + LUCK_STEP * luck, grade) if grade <= top_grade(shop) else 0.0
		result.append(weight)
		total += weight
	for grade in result.size():
		result[grade] /= total
	return result


## 받침에 맞춰 '로' 또는 '으로'를 붙인다.
static func with_ro(word: String) -> String:
	var code := word.unicode_at(word.length() - 1)
	var tail := (code - 0xAC00) % 28 if code >= 0xAC00 and code <= 0xD7A3 else 0
	return word + ("로" if tail == 0 or tail == 8 else "으로")


const UNITS: Array[String] = ["", "만", "억", "조", "경", "해"]


static func star(value: float) -> String:
	# 천 스타까지는 소수 첫째 자리도 보여 준다.
	var tenth := floorf(value * 10.0 + 0.001) / 10.0
	if tenth < 1000.0 and tenth != floorf(tenth):
		return "%.1f스타" % tenth
	return short(value) + "스타"


static func won(value: int) -> String:
	return comma(value) + "원"


static func credit(value: int) -> String:
	return comma(value) + "크레딧"


## 큰 수를 만·억 단위로 짧게 표시한다.
static func short(value: float) -> String:
	value = floorf(value + 0.0001)
	var step := 0
	var shown := value
	while shown >= 10000.0 and step < UNITS.size() - 1:
		shown /= 10000.0
		step += 1
	if step == 0:
		return comma(int(shown))
	var text := ""
	if shown >= 1000.0:
		text = comma(int(shown))
	elif shown >= 100.0:
		text = "%.1f" % (floorf(shown * 10.0) / 10.0)
	else:
		text = "%.2f" % (floorf(shown * 100.0) / 100.0)
	if text.contains("."):
		text = text.rstrip("0").trim_suffix(".")
	return text + UNITS[step]


static func comma(value: int) -> String:
	var text := str(absi(value))
	var result := ""
	for i in text.length():
		if i > 0 and (text.length() - i) % 3 == 0:
			result += ","
		result += text[i]
	return ("-" if value < 0 else "") + result
