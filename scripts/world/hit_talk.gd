class_name HitTalk
extends RefCounted
## 던진 크레딧에 맞은 손님과 점원, 거북이가 하는 말. 판매대의 점원이 하는 말은 KeeperTalk에 있다.
## 함께하는 모두가 같은 말을 보게, 던진 사람이 고른 번호(line)로 말을 정한다.

const CUSTOMER: Array[String] = ["앗, 용돈이에요?", "아야! 주문한 건\n인형인데요…", "저요? 저는\n기계가 아니에요!", "크레딧이 날아왔어요!", "간지러워요!", "이거 넣으면\n제가 춤이라도 출까요?"]
const TURTLE: Array[String] = ["아야… 거북.", "등딱지로\n막았다거북!", "팁이냐거북?\n고맙다거북…", "느려도\n다 보인다거북.", "수레에\n넣어 달라거북!"]
const TURTLE_POKED: Array[String] = ["천천히 가도\n다 나른다거북.", "길 좀\n비켜 달라거북~", "등딱지는\n간지럽지 않다거북.", "오늘도\n영차거북!", "토끼보단\n내가 성실하다거북."]
## 기계마다 다른 점원의 말투.
const CLERKS := {
	"claw": ["깡총! 놀랐토끼!", "집게로\n받을 뻔했토끼!", "귀에 맞았토끼…\n한쪽이 또 접혔토끼.", "일하는 중이토끼!"],
	"push": ["말랑~ 튕겨 냈푸딩!", "출렁출렁!\n쏟아지겠푸딩!", "캐러멜에\n박힐 뻔했푸딩!", "밀지 말라푸딩~"],
	"dart": ["찍! 다트인 줄\n알았찍!", "태엽이\n더 감겼찍!", "풍선이\n아니라 나찍!", "치즈면\n더 좋았찍…"],
	"clip": ["펭! 차가운 줄\n알았펭!", "배로\n받았펭!", "생선이면\n더 좋았펭…", "빨래집게로\n집어 버릴 거펭!"],
	"gun": ["개굴! 혀로\n받을 뻔했개굴!", "명중이개굴!\n솜씨 좋개굴.", "총은 내가\n쏘는 거개굴!", "앗, 파리인 줄\n알았개굴."],
	"yut": ["멍! 앞이 안 보여서\n못 피했다멍!", "모 나왔냐멍?", "꽝이다멍!\n다시 던져라멍!", "털이 많아\n안 아프다멍~"],
	"bowl": ["말랑! 젤리라\n안 아프곰!", "스트라이크곰!", "나는 볼링핀이\n아니곰!", "튕겨 냈곰~\n젤리의 힘이곰!"],
	"hoop": ["통! 통!\n튕겨 냈공!", "그건 내 공보다\n작공…", "3점이공!", "헤딩이공!"],
}


static func customer(line: int) -> String:
	return CUSTOMER[line % CUSTOMER.size()]


static func turtle(line: int) -> String:
	return TURTLE[line % TURTLE.size()]


static func turtle_poked(last: String) -> String:
	return TURTLE_POKED.filter(func(text: String) -> bool: return text != last).pick_random()


static func clerk(kind: String, line: int) -> String:
	var lines: Array = CLERKS[kind]
	return lines[line % lines.size()]
