class_name Data
extends RefCounted
## 인형, 기계, 가게, 업그레이드의 수치를 모아 둔 곳. 밸런스는 이 파일에서 조정한다.

## 이 수만큼 인형을 뽑으면 게임의 목표를 달성한다.
const GOAL := 5000

## 재화는 세 가지다. 지폐(원)를 크레딧으로 바꿔 기계를 돌리고, 인형을 팔아 스타를 벌어 업그레이드한다.
const WON_PER_CREDIT := 100
const BASE_PRICE := 5.0
const LUCK_STEP := 0.22

const GRADES: Array[String] = ["일반", "고급", "희귀", "영웅", "전설", "신화", "우주"]
const GRADE_COLORS: Array[Color] = [
	Color("b9b2c4"), Color("7fcf9a"), Color("6fb4f2"), Color("b18cf0"), Color("ffa94d"), Color("ff7fa5"), Color("7c78e0"),
]
## 등급별 판매 가격 배수, 등장 가중치, 무게(밀어내기·사격), 난이도(집게·빨래집게).
const GRADE_VALUE: Array[float] = [1.0, 2.0, 4.4, 10.0, 22.0, 50.0, 120.0]
const GRADE_WEIGHT: Array[float] = [100.0, 30.0, 12.0, 5.0, 2.0, 0.8, 0.3]
const GRADE_MASS: Array[float] = [1.0, 1.15, 1.35, 1.6, 1.9, 2.25, 2.7]
const GRADE_HOLD: Array[float] = [1.0, 0.88, 0.76, 0.64, 0.53, 0.43, 0.34]

## 기계의 종류. 앞에서부터 차례로 해금되고, 뒤로 갈수록 귀한 기계라 같은 등급의 인형도 비싸게 팔린다(mult).
const KINDS: Array[String] = ["claw", "push", "dart", "gun", "clip", "yut", "bowl", "hoop"]
const MACHINES := {
	"claw": {"name": "인형 뽑기", "shop": 0, "mult": 1.0, "color": Color("ff86ac"), "hint": "WASD·방향키로 움직이고, 클릭·스페이스바로 뽑기"},
	"push": {"name": "밀어내기", "shop": 1, "mult": 1.3, "color": Color("5cc6a0"), "hint": "A/D 좌우, W/S 높이, 클릭·스페이스바로 밀기"},
	"dart": {"name": "다트", "shop": 1, "mult": 1.45, "color": Color("ef6f7c"), "hint": "클릭·스페이스바로 세로줄, 가로줄을 차례로 멈춰 풍선 맞히기"},
	"gun": {"name": "사격", "shop": 2, "mult": 1.5, "color": Color("9c82ea"), "hint": "마우스나 WASD로 조준하고, 클릭·스페이스바로 발사"},
	"clip": {"name": "빨래집게", "shop": 3, "mult": 1.7, "color": Color("5fa9ef"), "hint": "화살표 아래에 왔을 때 클릭·스페이스바"},
	"yut": {"name": "윷놀이", "shop": 4, "mult": 1.95, "color": Color("f0a94a"), "hint": "클릭·스페이스바로 윷 던지기, STOP 단추나 S로 멈추고 상품 받기"},
	"bowl": {"name": "볼링", "shop": 5, "mult": 2.1, "color": Color("d987d6"), "hint": "마우스나 A/D로 자리를 잡고, 화살표가 겨눌 때 클릭·스페이스바로 굴리기"},
	"hoop": {"name": "농구", "shop": 6, "mult": 2.4, "color": Color("f5835a"), "hint": "마우스나 A/D로 겨누고, 클릭·스페이스바를 눌렀다 놓아 던지기"},
}

## 원래 인형. 게임에서 쓰는 목록은 반짝이 인형까지 이은 DOLLS다. 저장 파일에 번호로 적히므로 새 인형은 맨 뒤에 더한다.
const PLAIN_DOLLS: Array[Dictionary] = [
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
	{"id": "pig", "name": "아기 돼지", "kind": "yut", "grade": 0},
	{"id": "sapsal", "name": "삽살개", "kind": "yut", "grade": 0},
	{"id": "sheep", "name": "양", "kind": "yut", "grade": 1},
	{"id": "calf", "name": "송아지", "kind": "yut", "grade": 2},
	{"id": "pony", "name": "조랑말", "kind": "yut", "grade": 3},
	{"id": "tiger", "name": "갓 쓴 호랑이", "kind": "yut", "grade": 4},
	{"id": "phoenix", "name": "봉황", "kind": "yut", "grade": 5},
	{"id": "haetae", "name": "별 해태", "kind": "yut", "grade": 6},
	{"id": "tennis", "name": "테니스공", "kind": "hoop", "grade": 0},
	{"id": "baseball", "name": "야구공", "kind": "hoop", "grade": 0},
	{"id": "soccer", "name": "축구공", "kind": "hoop", "grade": 1},
	{"id": "rugby", "name": "럭비공", "kind": "hoop", "grade": 2},
	{"id": "bowling", "name": "볼링핀", "kind": "hoop", "grade": 3},
	{"id": "trophy", "name": "황금 트로피", "kind": "hoop", "grade": 4},
	{"id": "wing_shoe", "name": "날개 운동화", "kind": "hoop", "grade": 5},
	{"id": "saturn", "name": "토성", "kind": "hoop", "grade": 6},
	{"id": "dice", "name": "주사위", "kind": "dart", "grade": 0},
	{"id": "yoyo", "name": "요요", "kind": "dart", "grade": 0},
	{"id": "spin_top", "name": "팽이", "kind": "dart", "grade": 1},
	{"id": "windup", "name": "태엽 생쥐", "kind": "dart", "grade": 2},
	{"id": "jack_box", "name": "깜짝 상자", "kind": "dart", "grade": 3},
	{"id": "nutcracker", "name": "호두까기 병정", "kind": "dart", "grade": 4},
	{"id": "genie", "name": "요술 램프", "kind": "dart", "grade": 5},
	{"id": "ufo", "name": "꼬마 UFO", "kind": "dart", "grade": 6},
	{"id": "gummy", "name": "젤리곰", "kind": "bowl", "grade": 0},
	{"id": "lollipop", "name": "막대사탕", "kind": "bowl", "grade": 0},
	{"id": "marshmallow", "name": "마시멜로", "kind": "bowl", "grade": 1},
	{"id": "ginger", "name": "생강 쿠키", "kind": "bowl", "grade": 2},
	{"id": "cotton", "name": "솜사탕", "kind": "bowl", "grade": 3},
	{"id": "choco", "name": "초콜릿", "kind": "bowl", "grade": 4},
	{"id": "candy_house", "name": "과자집", "kind": "bowl", "grade": 5},
	{"id": "slime", "name": "은하 젤리", "kind": "bowl", "grade": 6},
]
## 원래 인형 뒤에 같은 순서로 반짝이 인형을 이은 목록. 반짝이 인형의 번호는 원래 번호에 PLAIN_DOLLS.size()를 더한 값이다.
static var DOLLS: Array[Dictionary] = _all_dolls()

## 반짝이 인형의 가치 배수와 나올 확률. 이만큼 연달아 나오지 않으면 다음 인형은 꼭 반짝인다.
const SHINY_VALUE := 10.0
const SHINY_CHANCE := 0.02
const SHINY_LATEST := 75

## 선물 상자: 기계 속 인형들 사이에 섞여 있다가, 뽑으면 열리면서 그 기계의 인형이 나온다. 번호는 목록의 맨 끝이다.
static var GIFT := PLAIN_DOLLS.size() * 2
const GIFT_CHANCE := 0.08
## 이만큼(개)마다 한 상자까지 함께 들어 있다.
const GIFT_ROOM := 30
## 이 횟수만큼 뽑아 가장 귀한 인형을 담고, 이 확률로 반짝이 인형을 담는다.
const GIFT_ROLLS := 4
const GIFT_SHINY := 0.1

## 피버 타임: 직접 뽑은 인형 수만큼 불빛이 차오르고, 다 차면 정해진 시간(초) 동안 크레딧 없이 이만큼 빠르게 뽑고 걷는다.
const FEVER_SPEED := 2.0
const FEVER_FIRST := 8
const FEVER_MORE := 4
const FEVER_MOST := 80
const FEVER_TIME: Array[int] = [30, 36, 43, 52, 62, 75]

## 손님이 주문한 인형에 쳐 주는 값의 배수와, 기다리는 시간(초). 일부만 받으면 적어도 ORDER_MORE초는 더 기다린다.
const ORDER_PRICE: Array[int] = [4, 6, 9, 13, 20, 30]
const ORDER_PATIENCE := 300.0
const ORDER_MORE := 180.0
const ORDER_REST := Vector2(20.0, 45.0)
## 이보다 드물게 나오는 등급은 주문하지 않는다.
const ORDER_CHANCE := 0.04
## 한 번에 주문하는 인형의 종류와 수의 한도. 이보다 드물게 나오는 등급은 하나씩만 주문한다.
const ORDER_KINDS := 3
const ORDER_MOST := 5
const ORDER_COMMON := 0.12

## 게임을 꺼 둔 동안에도 인형 점원은 일한다. 이보다 짧게(초) 비운 것은 세지 않고, 길어도 이만큼까지만 센다.
const AWAY_LEAST := 300.0
const AWAY_MOST := 3600.0
## 점원이 한 번 뽑는 데 걸린다고 여기는 시간(초)과 성공률.
const AWAY_TRY := 10.0
const AWAY_LUCK := 0.35

## 크레딧 교환기가 가끔 크레딧을 한 번 더 쏟아 낼 확률.
const EXCHANGE_BONUS := 0.12

## 숨바꼭질: 인형 하나가 소품 뒤에 숨어 있는 시간과, 다음에 숨을 때까지 쉬는 시간(초).
const HIDE_TIME := 90.0
const HIDE_REST := Vector2(140.0, 240.0)
## 숨은 인형이 반짝이 인형일 확률.
const HIDE_SHINY := 0.12

## 행운의 기계: 기계 종류가 둘 이상이면 요즘 가장 덜 쓴 기계를 골라, 직접 뽑은 인형을 몇 개씩 준다. 머무는 시간과 쉬는 시간(초)이 번갈아 온다.
const LUCKY_COPIES := 2
const LUCKY_TIME := 120.0
const LUCKY_REST := 120.0
## 기계를 쓴 시간은 이만큼(초) 지날 때마다 절반으로 줄여, 요즘 쓴 것일수록 크게 센다.
const USED_HALF := 300.0

## 가게마다 차례로 나오는 미션: [종류, 목표, 인형 몇 개만큼의 일인지(비우면 목표와 같다)]. 보상은 그 인형들의 값에 비례한다.
const MISSIONS: Array[Array] = [
	[["win", 1, 3], ["sell", 3], ["earn", 30, 5], ["win", 5], ["streak_claw", 2, 8], ["grade_1", 1, 8], ["order", 1, 8], ["sell", 8], ["win", 10],
		["grade_1", 2, 10], ["earn", 200, 12], ["gift", 1, 8], ["win", 15], ["fever", 1, 10]],
	[["win_push", 3, 5], ["win_dart", 3, 6], ["top_push", 1, 10], ["sell", 15], ["streak_dart", 2, 12], ["win", 20], ["grade_1", 5, 14], ["hider", 1, 12], ["win_push", 12],
		["earn", 1200, 15], ["win_dart", 12], ["streak_claw", 3, 16], ["order", 2, 14], ["win_claw", 12], ["gift", 2, 14], ["sell", 25], ["streak_dart", 3, 18], ["grade_2", 1, 16], ["win", 30]],
	[["win_gun", 5, 8], ["head_gun", 3, 16], ["sell", 25], ["win", 30], ["grade_2", 2, 20], ["shiny", 1, 40], ["win_gun", 18], ["top_push", 3, 18], ["earn", 9000, 25],
		["order", 2, 18], ["streak_dart", 3, 20], ["win_claw", 18], ["head_gun", 6, 20], ["win_push", 20], ["hider", 1, 16], ["win_dart", 20], ["fever", 1, 20], ["gift", 3, 20], ["sell", 45], ["grade_3", 1, 25]],
	[["win_clip", 8, 12], ["exact_clip", 2, 22], ["sell", 40], ["win", 45], ["grade_3", 2, 30], ["head_gun", 8, 25], ["win_clip", 30], ["streak_claw", 4, 28], ["earn", 90000, 45],
		["order", 3, 28], ["exact_clip", 5, 28], ["win_gun", 30], ["win_dart", 25], ["top_push", 5, 25], ["gift", 3, 25], ["win_push", 35], ["shiny", 1, 60], ["streak_dart", 4, 30], ["sell", 70], ["win", 80]],
	[["win_yut", 2, 12], ["far_yut", 3, 28], ["sell", 60], ["win", 70], ["exact_clip", 7, 32], ["grade_3", 4, 40], ["win_yut", 8, 40], ["earn", 700000, 60], ["order", 3, 32],
		["win_clip", 45], ["win_claw", 40], ["far_yut", 4, 36], ["head_gun", 12, 34], ["shiny", 2, 80], ["win_gun", 50], ["hider", 2, 32], ["top_push", 8, 34], ["sell", 110],
		["fever", 1, 32], ["gift", 3, 34], ["grade_4", 1, 50], ["win", 130]],
	[["win_bowl", 6, 14], ["multi_bowl", 2, 30], ["sell", 80], ["win", 90], ["far_yut", 4, 40], ["grade_4", 2, 55], ["win_bowl", 30], ["exact_clip", 8, 40], ["earn", 3000000, 80],
		["order", 3, 40], ["multi_bowl", 3, 44], ["win_yut", 12, 60], ["streak_dart", 5, 42], ["win_dart", 50], ["head_gun", 13, 42], ["hider", 2, 40], ["shiny", 2, 90], ["win_clip", 60], ["gift", 3, 42],
		["sell", 150], ["fever", 1, 42], ["win", 180]],
	[["win_hoop", 10, 15], ["streak_hoop", 2, 32], ["sell", 90], ["win", 110], ["far_yut", 5, 44], ["grade_4", 2, 60], ["win_hoop", 40], ["streak_hoop", 4, 48], ["earn", 10000000, 90],
		["order", 4, 45], ["multi_bowl", 4, 50], ["head_gun", 14, 45], ["win_yut", 14, 70], ["exact_clip", 9, 45], ["win_bowl", 60], ["win_gun", 80], ["shiny", 2, 100], ["top_push", 8, 45], ["win_claw", 70],
		["streak_hoop", 5, 55], ["far_yut", 6, 55], ["win_clip", 80], ["gift", 3, 50], ["sell", 200], ["win_push", 80], ["grade_5", 1, 110], ["fever", 1, 50], ["win", 250]],
]

const SHOPS: Array[String] = ["골목", "오락실", "쇼핑몰", "수족관", "놀이공원", "과자나라", "우주"]
## 가게마다 흐르는 배경음악(assets/audio/music_이름.ogg).
const SHOP_MUSIC: Array[String] = ["alley", "arcade", "mall", "aqua", "park", "candy", "space"]
## 지금 지역의 기계에서 아직 뽑지 못한 인형은 등급이 높아도 적어도 이 확률로 들어온다. 다음 지역으로 가는 길이 운에 막히지 않게 한다.
const LOCAL_CHANCE := 0.05

## 가게마다 나오는 가장 높은 등급.
const TOP_GRADE: Array[int] = [1, 2, 3, 4, 5, 5, 6]
## 가게를 옮길 때마다 늘어나는 수입(%). 도감의 보너스와 더한다.
const SHOP_BONUS := 50

const CATEGORIES: Array[Dictionary] = [
	{"id": "move", "name": "이동"},
	{"id": "money", "name": "화폐"},
	{"id": "doll", "name": "인형"},
	{"id": "claw", "name": "인형 뽑기"},
	{"id": "push", "name": "밀어내기"},
	{"id": "dart", "name": "다트"},
	{"id": "gun", "name": "사격"},
	{"id": "clip", "name": "빨래집게"},
	{"id": "yut", "name": "윷놀이"},
	{"id": "bowl", "name": "볼링"},
	{"id": "hoop", "name": "농구"},
	{"id": "fight", "name": "격투 기계"},
	{"id": "shop", "name": "가게 이전"},
]

## names: 단계별 이름(0단계 포함). need: 먼저 모두 구매해야 하는 업그레이드. kind: 해금이 필요한 기계.
## titled: 카드 제목에 업그레이드 이름 대신 살 단계의 이름을 쓴다. alone: 혼자일 때만 먼저 사야 하는 업그레이드(잠긴 채로 보여 준다).
## max가 1이면 단계별 효과를 보여 주지 않는다.
const UPGRADES: Array[Dictionary] = [
	{"id": "speed", "cat": "move", "name": "이동속도", "max": 5, "cost": 20.0, "grow": 3.2, "desc": "더 빠르게 걷는다",
		"titled": true, "names": ["맨발", "슬리퍼", "운동화", "스케이트", "킥보드", "제트부츠"]},
	{"id": "bag", "cat": "move", "name": "인형 가방", "max": 5, "cost": 25.0, "grow": 3.5, "desc": "나와 거북이 직원이 인형을 한 번에 더 많이 옮긴다",
		"titled": true, "names": ["맨손", "종이봉투", "에코백", "책가방", "여행 캐리어", "산타 보따리"]},
	{"id": "turtle", "cat": "move", "name": "거북이 직원", "max": 5, "cost": 30000.0, "grow": 5.0, "desc": "기계 앞에 나온 인형을 수레에 실어 판매대로 나른다"},
	{"id": "atm", "cat": "money", "name": "ATM", "max": 3, "cost": 15.0, "grow": 3.6, "desc": "한 번에 더 큰 돈을 인출한다",
		"names": ["1천원", "2천원", "5천원", "5만원"]},
	{"id": "exchange", "cat": "money", "name": "크레딧 교환 속도", "max": 5, "cost": 12.0, "grow": 3.5, "desc": "크레딧이 더 빠르게 나온다"},
	{"id": "coin", "cat": "money", "name": "크레딧 가치", "max": 2, "cost": 40.0, "grow": 4.0, "desc": "교환기에서 더 비싼 크레딧이 나온다"},
	{"id": "bet", "cat": "money", "name": "더블로 가", "max": 4, "cost": 12000.0, "grow": 5.2, "desc": "인형의 가치와 크레딧 소모량이 늘어난다"},
	{"id": "card", "cat": "money", "name": "신용카드", "max": 1, "cost": 5.0e7, "grow": 1.0, "desc": "ATM과 크레딧 교환기 없이 바로 인형을 뽑는다", "need": ["atm", "exchange", "coin"]},
	{"id": "price", "cat": "doll", "name": "판매 가격", "max": 10, "cost": 130.0, "grow": 5.7, "desc": "인형을 더 비싸게 판다",
		"titled": true, "names": ["기본", "예쁜 가격표", "반짝 스티커", "이름표", "리본 장식", "선물 상자", "향기 카드", "정품 인증서", "장인의 바느질", "한정판", "세상에 하나뿐"]},
	{"id": "luck", "cat": "doll", "name": "높은 등급 확률", "max": 5, "cost": 1400.0, "grow": 5.2, "desc": "등급이 높은 인형이 더 자주 나온다"},
	{"id": "shiny", "cat": "doll", "name": "반짝이 확률", "max": 5, "cost": 2000.0, "grow": 4.5, "desc": "10배로 비싼 반짝이 인형이 더 자주 나온다"},
	{"id": "order", "cat": "doll", "name": "단골 손님", "max": 5, "cost": 90.0, "grow": 3.9, "desc": "손님이 주문한 인형의 보상이 커진다"},
	{"id": "fever", "cat": "doll", "name": "피버 타임", "max": 5, "cost": 600.0, "grow": 4.9, "desc": "피버 타임이 늘어난다"},
	{"id": "claw_aim", "cat": "claw", "name": "집게 예상 위치", "max": 1, "cost": 5.0, "grow": 1.0, "desc": "집게가 내려갈 자리를 바닥에 보여 준다", "kind": "claw"},
	{"id": "claw_keep", "cat": "claw", "name": "포기하지 않는 집게", "max": 1, "cost": 50.0, "grow": 1.0, "desc": "인형을 놓치면 그 자리에 집게가 멈춘다", "kind": "claw"},
	{"id": "claw_h", "cat": "claw", "name": "레버 수평 속도", "max": 5, "cost": 15.0, "grow": 3.5, "desc": "레버가 수평으로 빠르게 움직인다", "kind": "claw"},
	{"id": "claw_v", "cat": "claw", "name": "레버 수직 속도", "max": 5, "cost": 15.0, "grow": 3.5, "desc": "레버가 수직으로 빠르게 움직인다", "kind": "claw"},
	{"id": "claw_steady", "cat": "claw", "name": "흔들림 감소", "max": 5, "cost": 18.0, "grow": 3.5, "desc": "집게가 덜 흔들리고 빨리 멈춘다", "kind": "claw"},
	{"id": "claw_force", "cat": "claw", "name": "집게 힘", "max": 5, "cost": 25.0, "grow": 3.9, "desc": "인형을 더 세게 쥔다", "kind": "claw"},
	{"id": "claw_legs", "cat": "claw", "name": "집게 다리", "max": 4, "cost": 50.0, "grow": 3.8, "desc": "다리가 많을수록 덜 떨어뜨린다", "kind": "claw",
		"names": ["2개", "3개", "4개", "5개", "6개"]},
	{"id": "claw_size", "cat": "claw", "name": "집게 크기", "max": 5, "cost": 60.0, "grow": 3.6, "desc": "집게가 커지고 여러 인형을 잡을 수 있다", "kind": "claw"},
	{"id": "claw_magnet", "cat": "claw", "name": "자석 집게", "max": 5, "cost": 450.0, "grow": 4.2, "desc": "주변의 인형을 끌어당긴다", "kind": "claw",
		"names": ["없음", "냉장고 자석", "말굽자석", "네오디뮴 자석", "전자석", "블랙홀"]},
	{"id": "claw_count", "cat": "claw", "name": "기계 속 인형 수", "max": 3, "cost": 50.0, "grow": 3.2, "desc": "기계에 인형이 더 많이 들어간다", "kind": "claw",
		"names": ["10개", "20개", "50개", "100개"]},
	{"id": "claw_clerk", "cat": "claw", "name": "인형 뽑기 점원", "max": 1, "cost": 1500.0, "grow": 1.0, "desc": "아무도 쓰지 않을 때 대신 뽑아 준다", "kind": "claw"},
	{"id": "claw_add", "cat": "claw", "name": "인형 뽑기 추가 설치", "max": 1, "cost": 10.0, "grow": 1.0, "desc": "인형 뽑기 기계를 1대 추가로 설치한다", "kind": "claw", "alone": "claw_clerk"},
	{"id": "claw_wait", "cat": "claw", "name": "점원 쉬는 시간", "max": 10, "cost": 4000.0, "grow": 3.6, "desc": "점원이 한 번 뽑고 쉬는 시간이 20%씩 줄어든다", "kind": "claw", "need": ["claw_clerk"]},
	{"id": "push_speed", "cat": "push", "name": "봉 속도", "max": 5, "cost": 360.0, "grow": 4.6, "desc": "봉이 빠르게 움직이고 뻗는다", "kind": "push"},
	{"id": "push_force", "cat": "push", "name": "미는 힘", "max": 5, "cost": 480.0, "grow": 4.6, "desc": "한 번에 더 멀리 민다", "kind": "push"},
	{"id": "push_head", "cat": "push", "name": "봉 굵기", "max": 5, "cost": 1100.0, "grow": 4.6, "desc": "봉이 굵어져 맞히기 쉽고 여러 인형을 함께 민다", "kind": "push"},
	{"id": "push_slick", "cat": "push", "name": "미끄러운 선반", "max": 5, "cost": 720.0, "grow": 4.6, "desc": "인형이 더 멀리 미끄러진다", "kind": "push"},
	{"id": "push_lines", "cat": "push", "name": "인형 줄 수", "max": 3, "cost": 3600.0, "grow": 4.6, "desc": "선반에 인형이 더 많이 늘어선다", "kind": "push",
		"names": ["1줄", "2줄", "3줄", "4줄"]},
	{"id": "push_stock", "cat": "push", "name": "재입고 시간 감소", "max": 5, "cost": 600.0, "grow": 4.6, "desc": "빈자리에 새 인형이 더 빨리 들어온다", "kind": "push"},
	{"id": "push_clerk", "cat": "push", "name": "밀어내기 점원", "max": 1, "cost": 36000.0, "grow": 1.0, "desc": "아무도 쓰지 않을 때 대신 뽑아 준다", "kind": "push"},
	{"id": "push_add", "cat": "push", "name": "밀어내기 추가 설치", "max": 1, "cost": 10.0, "grow": 1.0, "desc": "밀어내기 기계를 1대 추가로 설치한다", "kind": "push", "alone": "push_clerk"},
	{"id": "push_wait", "cat": "push", "name": "점원 쉬는 시간", "max": 10, "cost": 53000.0, "grow": 2.85, "desc": "점원이 한 번 뽑고 쉬는 시간이 20%씩 줄어든다", "kind": "push", "need": ["push_clerk"]},
	{"id": "dart_slow", "cat": "dart", "name": "느긋한 조준선", "max": 5, "cost": 810.0, "grow": 4.5, "desc": "조준선이 천천히 움직인다", "kind": "dart"},
	{"id": "dart_size", "cat": "dart", "name": "다트 크기", "max": 5, "cost": 1100.0, "grow": 4.5, "desc": "다트가 커져 풍선을 맞히기 쉽다", "kind": "dart"},
	{"id": "dart_count", "cat": "dart", "name": "다트 개수", "max": 5, "cost": 1400.0, "grow": 4.5, "desc": "1회에 던지는 다트가 늘어난다", "kind": "dart",
		"names": ["3개", "4개", "5개", "6개", "8개", "10개"]},
	{"id": "dart_reload", "cat": "dart", "name": "다트 꺼내는 속도", "max": 5, "cost": 680.0, "grow": 4.5, "desc": "다음 다트를 빠르게 꺼낸다", "kind": "dart"},
	{"id": "dart_pop", "cat": "dart", "name": "펑펑 풍선", "max": 3, "cost": 11000.0, "grow": 5.0, "desc": "풍선이 터질 때 가까운 풍선도 함께 터진다", "kind": "dart",
		"names": ["없음", "1개", "2개", "4개"]},
	{"id": "dart_clerk", "cat": "dart", "name": "다트 점원", "max": 1, "cost": 1.1e5, "grow": 1.0, "desc": "아무도 쓰지 않을 때 대신 뽑아 준다", "kind": "dart"},
	{"id": "dart_add", "cat": "dart", "name": "다트 추가 설치", "max": 1, "cost": 10.0, "grow": 1.0, "desc": "다트 기계를 1대 추가로 설치한다", "kind": "dart", "alone": "dart_clerk"},
	{"id": "dart_wait", "cat": "dart", "name": "점원 쉬는 시간", "max": 10, "cost": 1.5e5, "grow": 2.6, "desc": "점원이 한 번 뽑고 쉬는 시간이 20%씩 줄어든다", "kind": "dart", "need": ["dart_clerk"]},
	{"id": "gun_power", "cat": "gun", "name": "발사 힘", "max": 5, "cost": 3600.0, "grow": 6.8, "desc": "코르크가 빠르고 곧게 날아가 세게 밀친다", "kind": "gun"},
	{"id": "gun_size", "cat": "gun", "name": "코르크 크기", "max": 5, "cost": 4000.0, "grow": 6.8, "desc": "맞히기 쉽고 여러 인형을 함께 맞힌다", "kind": "gun"},
	{"id": "gun_count", "cat": "gun", "name": "코르크 개수", "max": 5, "cost": 4500.0, "grow": 6.8, "desc": "한 번에 장전하는 코르크가 늘어난다", "kind": "gun",
		"names": ["3발", "4발", "5발", "6발", "8발", "10발"]},
	{"id": "gun_reload", "cat": "gun", "name": "장전 속도", "max": 5, "cost": 3000.0, "grow": 6.8, "desc": "다 쏜 코르크를 빠르게 다시 장전한다", "kind": "gun"},
	{"id": "gun_steady", "cat": "gun", "name": "조준 안정", "max": 5, "cost": 2500.0, "grow": 6.8, "desc": "조준점이 덜 흔들린다", "kind": "gun"},
	{"id": "gun_lines", "cat": "gun", "name": "인형 줄 수", "max": 3, "cost": 30000.0, "grow": 7.0, "desc": "선반에 인형이 더 많이 늘어선다", "kind": "gun",
		"names": ["1줄", "2줄", "3줄", "4줄"]},
	{"id": "gun_bounce", "cat": "gun", "name": "튕기는 코르크", "max": 1, "cost": 8.0e6, "grow": 1.0, "desc": "맞힌 코르크가 가까운 인형으로 한 번 더 튕긴다", "kind": "gun"},
	{"id": "gun_clerk", "cat": "gun", "name": "사격 점원", "max": 1, "cost": 9.0e5, "grow": 1.0, "desc": "아무도 쓰지 않을 때 대신 뽑아 준다", "kind": "gun"},
	{"id": "gun_add", "cat": "gun", "name": "사격 추가 설치", "max": 1, "cost": 10.0, "grow": 1.0, "desc": "사격 기계를 1대 추가로 설치한다", "kind": "gun", "alone": "gun_clerk"},
	{"id": "gun_wait", "cat": "gun", "name": "점원 쉬는 시간", "max": 10, "cost": 1.4e6, "grow": 2.15, "desc": "점원이 한 번 뽑고 쉬는 시간이 20%씩 줄어든다", "kind": "gun", "need": ["gun_clerk"]},
	{"id": "clip_arrow", "cat": "clip", "name": "화살표 크기", "max": 5, "cost": 3.0e5, "grow": 4.4, "desc": "인형이 바로 떨어지는 폭이 넓어진다", "kind": "clip"},
	{"id": "clip_loose", "cat": "clip", "name": "헐거운 빨래집게", "max": 5, "cost": 2.4e5, "grow": 4.4, "desc": "빗맞혔을 때 빨래집게가 더 많이 벌어진다", "kind": "clip"},
	{"id": "clip_multi", "cat": "clip", "name": "동시에 벌리기", "max": 4, "cost": 8.0e5, "grow": 4.2, "desc": "가까운 빨래집게를 함께 벌린다", "kind": "clip",
		"names": ["1개", "2개", "3개", "5개", "8개"]},
	{"id": "clip_stock", "cat": "clip", "name": "재입고 시간 감소", "max": 5, "cost": 3.6e5, "grow": 4.3, "desc": "빈 빨래집게에 새 인형이 더 빨리 걸린다", "kind": "clip"},
	{"id": "clip_clerk", "cat": "clip", "name": "빨래집게 점원", "max": 1, "cost": 6.0e6, "grow": 1.0, "desc": "아무도 쓰지 않을 때 대신 뽑아 준다", "kind": "clip"},
	{"id": "clip_add", "cat": "clip", "name": "빨래집게 추가 설치", "max": 1, "cost": 10.0, "grow": 1.0, "desc": "빨래집게 기계를 1대 추가로 설치한다", "kind": "clip", "alone": "clip_clerk"},
	{"id": "clip_wait", "cat": "clip", "name": "점원 쉬는 시간", "max": 10, "cost": 9.0e6, "grow": 1.75, "desc": "점원이 한 번 뽑고 쉬는 시간이 20%씩 줄어든다", "kind": "clip", "need": ["clip_clerk"]},
	{"id": "yut_speed", "cat": "yut", "name": "윷놀이 속도", "max": 5, "cost": 1.4e6, "grow": 4.8, "desc": "윷이 빨리 떨어지고 말이 빠르게 달린다", "kind": "yut"},
	{"id": "yut_clear", "cat": "yut", "name": "꽝 지우기", "max": 5, "cost": 2.1e6, "grow": 4.8, "desc": "판마다 꽝 칸 몇 개가 꽃 칸으로 바뀌어 안전해진다", "kind": "yut"},
	{"id": "yut_shield", "cat": "yut", "name": "방패", "max": 2, "cost": 7.0e7, "grow": 4.5, "desc": "꽝 칸을 밟으면 방패가 대신 깨지고 말이 살아남는다", "kind": "yut"},
	{"id": "yut_clerk", "cat": "yut", "name": "윷놀이 점원", "max": 1, "cost": 4.2e7, "grow": 1.0, "desc": "아무도 쓰지 않을 때 대신 뽑아 준다", "kind": "yut"},
	{"id": "yut_add", "cat": "yut", "name": "윷놀이 추가 설치", "max": 1, "cost": 10.0, "grow": 1.0, "desc": "윷놀이 기계를 1대 추가로 설치한다", "kind": "yut", "alone": "yut_clerk"},
	{"id": "yut_wait", "cat": "yut", "name": "점원 쉬는 시간", "max": 10, "cost": 6.0e7, "grow": 1.52, "desc": "점원이 한 번 뽑고 쉬는 시간이 20%씩 줄어든다", "kind": "yut", "need": ["yut_clerk"]},
	{"id": "bowl_power", "cat": "bowl", "name": "공 무게", "max": 5, "cost": 6.0e6, "grow": 3.6, "desc": "공이 무거워져 인형을 더 세게 쓰러뜨린다", "kind": "bowl"},
	{"id": "bowl_size", "cat": "bowl", "name": "공 크기", "max": 5, "cost": 7.5e6, "grow": 3.6, "desc": "공이 커져 여러 인형을 함께 맞힌다", "kind": "bowl"},
	{"id": "bowl_count", "cat": "bowl", "name": "공 개수", "max": 4, "cost": 1.2e7, "grow": 4.0, "desc": "1회에 굴리는 공이 늘어난다", "kind": "bowl",
		"names": ["1개", "2개", "3개", "4개", "5개"]},
	{"id": "bowl_slow", "cat": "bowl", "name": "느긋한 화살표", "max": 5, "cost": 4.5e6, "grow": 3.6, "desc": "방향을 겨누는 화살표가 천천히 움직인다", "kind": "bowl"},
	{"id": "bowl_reload", "cat": "bowl", "name": "공 돌아오는 속도", "max": 5, "cost": 4.5e6, "grow": 3.6, "desc": "굴린 공이 빠르게 돌아온다", "kind": "bowl"},
	{"id": "bowl_domino", "cat": "bowl", "name": "도미노", "max": 3, "cost": 3.0e7, "grow": 3.6, "desc": "쓰러지는 인형이 옆 인형을 더 세게 민다", "kind": "bowl"},
	{"id": "bowl_clerk", "cat": "bowl", "name": "볼링 점원", "max": 1, "cost": 9.0e7, "grow": 1.0, "desc": "아무도 쓰지 않을 때 대신 뽑아 준다", "kind": "bowl"},
	{"id": "bowl_add", "cat": "bowl", "name": "볼링 추가 설치", "max": 1, "cost": 10.0, "grow": 1.0, "desc": "볼링 기계를 1대 추가로 설치한다", "kind": "bowl", "alone": "bowl_clerk"},
	{"id": "bowl_wait", "cat": "bowl", "name": "점원 쉬는 시간", "max": 10, "cost": 1.2e8, "grow": 1.42, "desc": "점원이 한 번 뽑고 쉬는 시간이 20%씩 줄어든다", "kind": "bowl", "need": ["bowl_clerk"]},
	{"id": "hoop_size", "cat": "hoop", "name": "골대 크기", "max": 5, "cost": 2.5e7, "grow": 3.1, "desc": "골대가 넓어져 공이 잘 들어간다", "kind": "hoop"},
	{"id": "hoop_slow", "cat": "hoop", "name": "느긋한 골대", "max": 5, "cost": 2.0e7, "grow": 3.1, "desc": "골대가 좌우로 천천히 움직인다", "kind": "hoop"},
	{"id": "hoop_count", "cat": "hoop", "name": "공 개수", "max": 5, "cost": 3.0e7, "grow": 3.1, "desc": "1회에 던지는 공이 늘어난다", "kind": "hoop"},
	{"id": "hoop_reload", "cat": "hoop", "name": "공 나오는 속도", "max": 5, "cost": 1.8e7, "grow": 3.1, "desc": "다음 공이 빠르게 나온다", "kind": "hoop"},
	{"id": "hoop_magnet", "cat": "hoop", "name": "자석 골대", "max": 5, "cost": 3.8e7, "grow": 3.1, "desc": "떨어지는 공을 골대가 끌어당긴다", "kind": "hoop"},
	{"id": "hoop_fire", "cat": "hoop", "name": "불꽃 슛", "max": 4, "cost": 8.8e7, "grow": 3.0, "desc": "연달아 넣으면 공이 불타올라 한 번에 여러 골로 친다", "kind": "hoop"},
	{"id": "hoop_clerk", "cat": "hoop", "name": "농구 점원", "max": 1, "cost": 1.5e8, "grow": 1.0, "desc": "아무도 쓰지 않을 때 대신 뽑아 준다", "kind": "hoop"},
	{"id": "hoop_add", "cat": "hoop", "name": "농구 추가 설치", "max": 1, "cost": 10.0, "grow": 1.0, "desc": "농구 기계를 1대 추가로 설치한다", "kind": "hoop", "alone": "hoop_clerk"},
	{"id": "hoop_wait", "cat": "hoop", "name": "점원 쉬는 시간", "max": 10, "cost": 1.9e8, "grow": 1.38, "desc": "점원이 한 번 뽑고 쉬는 시간이 20%씩 줄어든다", "kind": "hoop", "need": ["hoop_clerk"]},
	{"id": "fight_wall", "cat": "fight", "name": "벽꽝", "max": 1, "cost": 100.0, "grow": 1.0, "desc": "벽까지 날아간 상대가 쿵 부딪혀 잠깐 굳는다", "kind": "fight"},
	{"id": "fight_rage", "cat": "fight", "name": "레이지", "max": 1, "cost": 250.0, "grow": 1.0, "desc": "체력이 25%보다 적게 남으면 불타올라 15% 더 아프게 때린다", "kind": "fight"},
	{"id": "shop", "cat": "shop", "name": "가게 이전", "max": 6, "cost": 400.0, "grow": 7.0, "desc": "새 기계와 더 귀한 인형이 들어오고 수익이 50% 늘어난다",
		"titled": true, "names": ["골목", "오락실", "쇼핑몰", "수족관", "놀이공원", "과자나라", "우주"]},
]

## 소품을 건드리면 나오는 스타: 인형 몇 개를 판 만큼인지.
const TIP_WORTH := 0.8

const WALK_SPEED: Array[float] = [3.0, 3.8, 4.8, 6.0, 7.6, 10.0]
const BAG_SIZE: Array[int] = [1, 3, 6, 12, 25, 50]
## 거북이 직원의 빠르기(m/s). 수레에는 내 가방의 CART_BAGS배만큼 싣는다.
const TURTLE_SPEED: Array[float] = [0.0, 1.1, 1.6, 2.4, 3.6, 5.4]
const CART_BAGS := 10
const ATM_BILL: Array[int] = [1000, 2000, 5000, 50000]
## ATM 단계마다 나오는 지폐: [한 장의 금액, 장수]
const ATM_NOTES: Array[Array] = [[1000, 1], [1000, 2], [5000, 1], [50000, 1]]
const EXCHANGE_RATE: Array[float] = [1.6, 2.8, 5.0, 9.0, 16.0, 28.0]
## 교환기에서 나오는 동전 1개의 크레딧.
const COIN_VALUE: Array[int] = [1, 2, 5]
## '더블로 가' 단계마다 1회에 쓰는 크레딧. 인형의 가치도 이만큼 곱한다.
const BET: Array[int] = [1, 2, 4, 8, 16]
const DOLL_COUNT: Array[int] = [10, 20, 50, 100]
const PRICE_MULT: Array[float] = [1.0, 1.2, 1.4, 1.7, 2.0, 2.4, 3.0, 3.6, 4.4, 5.6, 7.0]
const CORK_COUNT: Array[int] = [3, 4, 5, 6, 8, 10]
const BALL_COUNT: Array[int] = [3, 4, 5, 6, 8, 10]
const DART_COUNT: Array[int] = [3, 4, 5, 6, 8, 10]
## 풍선이 터질 때 함께 터지는 가까운 풍선의 수.
const DART_POP: Array[int] = [0, 1, 2, 4]
## 윷놀이에서 판마다 지워지는 꽝 칸의 수.
const CLEAR_COUNT: Array[int] = [0, 1, 2, 3, 4, 5]
const CLIP_MULTI: Array[int] = [1, 2, 3, 5, 8]
## 밀어내기와 빨래집게에 새 인형이 하나 들어오는 간격(초).
const STOCK_TIME := 60.0
const CLERK_REST := 30.0
const CLERK_REST_CUT := 0.8

## 한 단계마다 곱해지는 비율.
const BOOST := {
	"shiny": 1.35,
	"claw_h": 1.27, "claw_v": 1.27, "claw_steady": 0.7,
	"push_speed": 1.3, "push_force": 1.42, "push_slick": 1.36, "push_stock": 0.7,
	"clip_arrow": 1.33, "clip_loose": 1.55, "clip_stock": 0.7,
	"gun_power": 1.08, "gun_size": 1.17, "gun_reload": 0.78, "gun_steady": 0.76,
	"dart_slow": 0.86, "dart_size": 1.2, "dart_reload": 0.74,
	"yut_speed": 1.3,
	"bowl_power": 1.33, "bowl_size": 1.16, "bowl_slow": 0.86, "bowl_reload": 0.74, "bowl_domino": 1.6,
	"hoop_size": 1.1, "hoop_slow": 0.86, "hoop_reload": 0.74,
}

## 도감: 같은 인형을 이만큼 모으면 수입이 %씩 증가한다.
const ALBUM_STEPS: Array[int] = [1, 10, 100]
const ALBUM_BONUS: Array[int] = [4, 8, 16]

const WALLPAPERS: Array[String] = ["민무늬", "줄무늬", "물방울", "체크", "하트", "별"]
const WEARS: Array[Dictionary] = [
	{"id": "", "name": "없음"},
	{"id": "wear_ribbon", "name": "리본"},
	{"id": "wear_scarf", "name": "목도리"},
	{"id": "wear_cape", "name": "망토"},
	{"id": "wear_tutu", "name": "발레 치마"},
	{"id": "wear_crown", "name": "왕관"},
	{"id": "wear_party_hat", "name": "고깔모자"},
	{"id": "wear_glasses", "name": "안경"},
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


static func _all_dolls() -> Array[Dictionary]:
	var list := PLAIN_DOLLS.duplicate()
	for info in PLAIN_DOLLS:
		list.append({"id": info.id + "_shiny", "name": "반짝이 " + info.name, "kind": info.kind, "grade": info.grade, "plain": info.id})
	list.append({"id": "gift", "name": "선물 상자", "kind": "", "grade": 1})
	return list


static func is_shiny(doll: int) -> bool:
	return doll >= PLAIN_DOLLS.size() and doll < GIFT


## 반짝이 인형이면 원래 인형의 번호.
static func plain(doll: int) -> int:
	return doll if doll == GIFT else doll % PLAIN_DOLLS.size()


static func shiny(doll: int) -> int:
	return plain(doll) + PLAIN_DOLLS.size()


## 일반 등급을 1로 본 인형의 가치.
static func worth(doll: int) -> float:
	return GRADE_VALUE[DOLLS[doll].grade] * (SHINY_VALUE if is_shiny(doll) else 1.0)


## 모델의 이름. 반짝이 인형은 원래 인형의 모델에 색만 다르게 입힌다.
static func shape(doll: int) -> String:
	return DOLLS[plain(doll)].id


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


## 업그레이드 카드에 보여 줄 단계별 효과. 한 번에 끝나는 업그레이드는 보여 줄 단계가 없다.
static func effect(id: String, level: int) -> String:
	if id.ends_with("_stock"):
		return "%d초에 1개" % roundi(STOCK_TIME * pow(BOOST[id], level))
	if id.ends_with("_add"):
		return "%d대" % (1 + level)
	if BOOST.has(id):
		return "×%s" % String.num(pow(BOOST[id], level), 2)
	if id.ends_with("_wait"):
		return "%s초" % String.num(clerk_rest(level), 1)
	match id:
		"speed": return "초속 %sm" % String.num(WALK_SPEED[level], 1)
		"bag": return "%d개" % BAG_SIZE[level]
		"turtle": return "초속 %sm" % String.num(TURTLE_SPEED[level], 1) if level > 0 else "없음"
		"atm": return won(ATM_BILL[level])
		"exchange": return "초당 %s개" % String.num(EXCHANGE_RATE[level], 1)
		"coin": return str(COIN_VALUE[level])
		"bet": return "×%d" % BET[level]
		"claw_count": return "%d개" % DOLL_COUNT[level]
		"price": return "×%s" % String.num(PRICE_MULT[level], 1)
		"order": return "보상 %d배" % ORDER_PRICE[level]
		"fever": return "%d초" % FEVER_TIME[level]
		"luck": return "희귀 이상 ×%s" % String.num(pow(1.0 + LUCK_STEP * level, 2.0), 1)
		"claw_legs": return "%d개" % (2 + level)
		"claw_size": return "폭 %dcm" % (30 + 6 * level)
		"claw_magnet": return "+%dcm" % roundi(6.4 * level)
		"claw_force": return "%d단계" % level
		"push_head": return "지름 %scm" % String.num(rod_radius(level) * 200.0, 1)
		"push_lines", "gun_lines": return "%d줄" % (1 + level)
		"clip_multi": return "%d개" % CLIP_MULTI[level]
		"gun_count": return "%d발" % CORK_COUNT[level]
		"dart_count": return "%d개" % DART_COUNT[level]
		"dart_pop": return "%d개" % DART_POP[level] if level > 0 else "없음"
		"bowl_count": return "%d개" % (1 + level)
		"yut_clear": return "%d칸" % CLEAR_COUNT[level] if level > 0 else "없음"
		"hoop_count": return "%d개" % BALL_COUNT[level]
		"yut_shield": return "%d개" % level if level > 0 else "없음"
		"hoop_magnet": return "%d단계" % level
		"hoop_fire": return "최대 %d골" % (1 + level)
	return ""


## 업그레이드 카드의 제목. level은 지금 단계다.
static func title(id: String, level: int) -> String:
	var item := upgrade(id)
	return item.names[mini(level + 1, item.max)] if item.has("titled") else item.name


## 업그레이드를 샀다고 알리는 말. level은 산 뒤의 단계다.
static func bought_text(id: String, level: int) -> String:
	var item := upgrade(id)
	if id.ends_with("_clerk"):
		return "%s 왔어요!" % with_i(item.name)
	if id.ends_with("_add"):
		return "%s 추가 설치했어요!" % with_eul(MACHINES[item.kind].name)
	if id == "turtle" and level == 1:
		return "거북이 직원이 왔어요!"
	if item.max == 1 or item.has("titled"):
		return "%s 샀어요!" % with_eul(title(id, level - 1))
	return "%s %d단계가 되었어요!" % [with_i(item.name), level]


## 업그레이드 카드의 그림. 탈것과 가방은 살 물건을 보여 준다.
static func picture(id: String, level: int) -> String:
	return "up_%s_%d" % [id, mini(level + 1, upgrade(id).max)] if id in ["speed", "bag"] else "up_" + id


## 거북이 수레에 싣는 인형 수. 가방이 커지면 함께 커진다.
static func cart_size(bag: int) -> int:
	return BAG_SIZE[bag] * CART_BAGS


## 점원이 한 번 뽑고 쉬는 시간(초).
static func clerk_rest(level: int) -> float:
	return CLERK_REST * pow(CLERK_REST_CUT, level)


## 밀어내기 봉의 반지름(m).
static func rod_radius(level: int) -> float:
	return 0.03 + 0.033 * level


## 기계에서 나오는 원래 인형의 번호.
static func dolls_of(kind: String) -> Array:
	if _dolls_by_kind.is_empty():
		for key in KINDS:
			_dolls_by_kind[key] = []
		for i in PLAIN_DOLLS.size():
			_dolls_by_kind[PLAIN_DOLLS[i].kind].append(i)
	return _dolls_by_kind[kind]


static func top_grade(shop: int) -> int:
	return TOP_GRADE[shop]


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


## 그 등급의 인형이 처음 나오는 가게.
static func first_shop(grade: int) -> int:
	return TOP_GRADE.find_custom(func(top: int) -> bool: return top >= grade)


## 받침에 맞춰 '로' 또는 '으로'를 붙인다.
static func with_ro(word: String) -> String:
	var code := word.unicode_at(word.length() - 1)
	var tail := (code - 0xAC00) % 28 if code >= 0xAC00 and code <= 0xD7A3 else 0
	return word + ("로" if tail == 0 or tail == 8 else "으로")


## 받침에 맞춰 '를' 또는 '을'을 붙인다.
static func with_eul(word: String) -> String:
	var code := word.unicode_at(word.length() - 1)
	return word + ("을" if code >= 0xAC00 and code <= 0xD7A3 and (code - 0xAC00) % 28 > 0 else "를")


static func with_i(word: String) -> String:
	return word + ("이" if with_eul(word).ends_with("을") else "가")


static func with_eun(word: String) -> String:
	return word + ("은" if with_eul(word).ends_with("을") else "는")


const UNITS: Array[String] = ["", "만", "억", "조", "경", "해"]


static func won(value: int) -> String:
	return comma(value) + "원"


## 큰 수를 만·억 단위로 짧게 표시한다. 스타와 크레딧은 아이콘과 함께 보여 주므로 단위를 붙이지 않는다.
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
