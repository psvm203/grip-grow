"""기계, 가게 설비, 움직이는 부품을 만든다.

blender --background --factory-startup --python tools/blender/make_machines.py [-- 이름 ... 확인용.png]
이름을 주면 그것만 만든다.
내부 공간은 모든 기계가 X ±1.0, Y(깊이) -0.8 ~ 0.9, Z 0.9 ~ 2.5 이다.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib
from clay import Clay, shade
from lib import *  # noqa: F403
from faces import *  # noqa: F403

WHITE = "#fffaf6"
METAL = "#dfe4f2"
OUT = "machines"


def cabinet(main, light, accent, floor, back=True):
    """기계 공통 몸통. 앞은 -Y."""
    box((0, 0.05, 0.42), (2.3, 1.96, 0.84), main, 0.12, seg=4)
    box((0, 0.05, 0.06), (2.38, 2.04, 0.12), light, 0.05)
    # 바닥(윗면 0.92)이 이 판보다 조금 높아야 한다. 높이가 같으면 두 색이 자글자글 깜박인다(dev/overlap.gd).
    box((0, 0.05, 0.86), (2.36, 2.02, 0.1), light, 0.045)
    box((0, 0.05, 0.905), (2.04, 1.72, 0.03), floor, 0.01)
    for x in (-1, 1):
        for y in (-0.87, 0.97):
            box((x * 1.09, y, 1.7), (0.13, 0.13, 1.62), light, 0.055)
    box((0, 0.05, 2.62), (2.4, 2.06, 0.26), main, 0.12, seg=4)
    box((0, 0.05, 2.48), (2.3, 1.96, 0.06), light, 0.025)
    if back:
        box((0, 0.97, 1.7), (2.1, 0.05, 1.6), floor, 0.01)
    # 간판 자리와 전구
    box((0, -0.93, 2.8), (1.7, 0.16, 0.5), light, 0.1, seg=4)
    box((0, -1.0, 2.8), (1.52, 0.06, 0.35), accent, 0.06)
    for i in range(9):
        ball(((i - 4) * 0.27, -1.0, 2.5), (0.035,) * 3, ("#fff2a8", "#ffffff")[i % 2], gloss=True, seg=8)


def outlet(x, accent):
    """인형이 나오는 곳."""
    box((x, -0.95, 0.42), (0.72, 0.1, 0.56), accent, 0.05)
    box((x, -0.99, 0.42), (0.58, 0.08, 0.42), "#5d5468", 0.04)
    box((x, -1.13, 0.17), (0.72, 0.36, 0.09), accent, 0.04)
    for side in (-1, 1):
        box((x + side * 0.34, -1.13, 0.24), (0.05, 0.36, 0.16), accent, 0.02)
    box((x, -1.29, 0.24), (0.72, 0.05, 0.16), accent, 0.02)


def coin_slot(x, z=0.62):
    box((x, -0.95, z), (0.2, 0.08, 0.26), METAL, 0.03, gloss=True)
    box((x, -0.995, z + 0.03), (0.025, 0.02, 0.11), "#6b6478", 0.004)


def panel(accent, light):
    box((0.1, -1.06, 0.88), (1.5, 0.36, 0.12), light, 0.05, rot=(14, 0, 0))
    ball((0.55, -1.1, 0.95), (0.1, 0.1, 0.05), accent, gloss=True, seg=16)
    ring((0.55, -1.1, 0.94), 0.11, 0.018, "#ffffff", rot=(14, 0, 0), gloss=True, sides=6)


def claw_cabinet():
    cabinet("#ffb3cb", WHITE, "#ff86ac", "#ffeef4")
    outlet(-0.66, "#ff86ac")
    coin_slot(0.86)
    panel("#ff6f9c", WHITE)
    for y in (-0.7, 0.8):
        cyl((0, y, 2.42), 0.03, 2.06, METAL, rot=(0, 90, 0), gloss=True, seg=10)
    # 출구 구멍과 칸막이 받침
    box((-0.74, -0.55, 0.925), (0.5, 0.48, 0.02), "#6f6480", 0.004)
    prism(heart_outline(0.13), 0.06, WHITE, pos=(0.2, -0.95, 0.42), bevel=0.02)
    prism(heart_outline(0.08), 0.06, WHITE, pos=(0.45, -0.95, 0.34), bevel=0.015)


def pusher_cabinet():
    cabinet("#a5e3cb", WHITE, "#5cc6a0", "#eefaf4")
    outlet(-0.66, "#5cc6a0")
    coin_slot(0.86)
    panel("#ff9a76", WHITE)
    for x in (-0.05, 0.2, 0.45):
        box((x, -0.95, 0.42), (0.14, 0.05, 0.36), WHITE, 0.05, rot=(0, 25, 0))


def clip_cabinet():
    cabinet("#a8d3fb", WHITE, "#5fa9ef", "#eef6ff")
    outlet(-0.66, "#5fa9ef")
    coin_slot(0.86)
    panel("#ffcf5c", WHITE)
    cyl((0, 0.05, 1.7), 0.1, 1.56, WHITE, bevel=0.02)
    cyl((0, 0.05, 0.98), 0.3, 0.14, "#c9e4ff", top=0.18, bevel=0.03)
    for i in range(4):
        ball((-0.1 + i * 0.19, -0.95, 0.42 + (i % 2) * 0.09), (0.075, 0.03, 0.075), WHITE, seg=12)


def gun_cabinet():
    cabinet("#cbb9f7", WHITE, "#9c82ea", "#f5f0ff")
    outlet(-0.66, "#9c82ea")
    coin_slot(0.86)
    box((0.1, -1.06, 0.87), (1.5, 0.4, 0.1), "#ffe0a3", 0.04)
    for i in range(8):
        color = ("#ff9fb5", WHITE)[i % 2]
        box((-1.05 + i * 0.3, -1.12, 2.53), (0.3, 0.42, 0.05), color, 0.02, rot=(28, 0, 0))
        ball((-1.05 + i * 0.3, -1.3, 2.42), (0.15, 0.03, 0.09), color, seg=10)
    prism(star_outline(0.17, 0.085), 0.06, "#ffe28a", pos=(0.2, -0.95, 0.42), bevel=0.02)
    prism(star_outline(0.09, 0.045), 0.06, "#ffe28a", pos=(0.47, -0.95, 0.34), bevel=0.012)


def dart_cabinet():
    cabinet("#ffb1b4", WHITE, "#ef6f7c", "#e6f5fd")
    outlet(-0.66, "#ef6f7c")
    coin_slot(0.86)
    panel("#5fa9ef", WHITE)
    # 뒷벽의 구름과 바닥의 풀밭
    _clouds(((-0.7, 2.2, 1.5), (0.55, 2.28, 1.2), (0.1, 1.62, 1.3), (-0.82, 1.5, 1.0), (0.85, 1.62, 1.1)), "#ffffff", 0.94)
    for i in range(9):
        ball((-0.92 + i * 0.23, 0.8 - (i % 2) * 0.05, 0.93), (0.17, 0.12, 0.1 + 0.05 * (i % 3)), ("#a9dfae", "#97d3a0")[i % 2], seg=14)
    for r, c in ((0.19, "#ef6f7c"), (0.135, WHITE), (0.08, "#5fa9ef")):
        cyl((0.24, -0.95 - (0.19 - r) * 0.12, 0.42), r, 0.05, c, rot=(90, 0, 0), bevel=0.012, seg=32)
    ball((0.24, -0.99, 0.42), (0.035, 0.02, 0.035), "#ffd35c", gloss=True, seg=12)


# 볼링 핀이 서는 자리. 게임의 BowlMachine.PIN_GAP, HEAD_Z와 같다(깊이는 부호가 반대).
def bowl_cabinet():
    cabinet("#eebdee", WHITE, "#d987d6", "#fff0f8")
    outlet(-0.66, "#d987d6")
    coin_slot(0.86)
    panel("#ffd35c", WHITE)
    # 과자로 만든 레인과 사탕 난간
    for i in range(6):
        box((-0.75 + i * 0.3, 0.06, 0.9215), (0.292, 1.66, 0.009), ("#ffe2b8", "#ffd7a3")[i % 2], 0.003)
    for i in range(3):
        for side in (-1, 1):
            prism([(0, 0.06), (0.035, -0.03), (0, -0.01), (-0.035, -0.03)], 0.004, "#ff9fbd", pos=(side * i * 0.3, -0.24 + i * 0.07, 0.9285), rot=(-90, 0, 0), bevel=0.0)
    for side in (-1, 1):
        tube([(side * 0.985, -0.78, 0.95), (side * 0.985, 0.9, 0.95)], 0.042, WHITE, gloss=True, sides=12)
        for i in range(12):
            ring((side * 0.985, -0.7 + i * 0.14, 0.95), 0.032, 0.0125, "#ff8fa8", rot=(68, 0, 0), sides=6, seg=16, gloss=True)
    # 뒤쪽 구덩이를 가리는 커튼
    for i in range(8):
        ball((-0.91 + i * 0.26, 0.93, 2.32), (0.15, 0.05, 0.16), ("#ffc2dc", "#d9c4ff")[i % 2], seg=16)
    cyl((0.2, -0.95, 0.42), 0.15, 0.06, "#8fb4f0", rot=(90, 0, 0), bevel=0.028, gloss=True, seg=28)
    for x, z in ((0.17, 0.48), (0.23, 0.48), (0.2, 0.43)):
        cyl((x, -0.982, z), 0.017, 0.012, "#4f5f9a", rot=(90, 0, 0), seg=12)
    ball((0.47, -0.95, 0.36), (0.055, 0.03, 0.09), WHITE, seg=14)
    ball((0.47, -0.95, 0.48), (0.034, 0.028, 0.045), WHITE, seg=14)
    box((0.47, -0.973, 0.442), (0.05, 0.016, 0.014), "#ff7f8f", 0.005)


def balloon():
    """풍선. 원점은 가운데이고 반지름은 1이다. 희게 두고 게임에서 물들인다."""
    Skin((0, 0, 0.02), (1.0, 1.0, 1.14), lambda z: math.sqrt(max(0.0, 1 - z * z)) * (1 + 0.1 * z)).build(WHITE, seg=22, gloss=True)
    cyl((0, 0, -1.16), 0.17, 0.16, "#f3ecf0", top=0.05, seg=12)


def dart():
    """끝에 고무 빨판이 달린 다트. 앞(-Z 방향으로 날아가는 쪽)이 Blender의 +Y다."""
    cyl((0, 0.115, 0), 0.05, 0.03, "#ff7f8f", rot=(-90, 0, 0), top=0.022, bevel=0.004, seg=20)
    cyl((0, 0.05, 0), 0.016, 0.12, "#ffd35c", rot=(90, 0, 0), gloss=True, seg=14)
    cyl((0, -0.04, 0), 0.026, 0.09, "#5fa9ef", rot=(90, 0, 0), bevel=0.008, gloss=True, seg=16)
    for i in range(4):
        prism([(0.012, -0.04), (0.07, -0.075), (0.07, -0.03), (0.012, 0.035)], 0.008, ("#ff9fbd", WHITE)[i % 2], pos=(0, -0.1, 0), rot=(-90, i * 90, 0), bevel=0.002)


def bowling_ball():
    """볼링공. 반지름은 1이다."""
    ball((0, 0, 0), (1, 1, 1), "#7fa8ef", gloss=True, seg=40)
    for i in range(3):
        ring((0, 0, 0), 0.985, 0.05, "#a9c6f7", rot=(i * 60 + 20, i * 35, 0), seg=48, sides=6, gloss=True)
    for x, z in ((-0.17, 0.2), (0.17, 0.2), (0, -0.14)):
        y = -math.sqrt(1 - x * x - z * z)
        cyl((x, y * 0.985, z), 0.1, 0.05, "#46508a", rot=(90, 0, 0), seg=18)


def bowl_arrow():
    """바닥에서 겨누는 쪽을 알려 주는 화살촉. 앞은 게임의 -Z(Blender의 +Y)다."""
    prism([(0, 0.55), (0.5, -0.3), (0.2, -0.3), (0, 0.05), (-0.2, -0.3), (-0.5, -0.3)], 0.12, "#ff7fa8", rot=(-90, 0, 0), bevel=0.04, gloss=True)


def _clouds(spots, color, y=0.935):
    for x, z, size in spots:
        for dx, dz, r in ((0, 0, 0.09), (-0.1, -0.02, 0.065), (0.1, -0.02, 0.07)):
            ball((x + dx * size, y, z + dz * size), (r * size, 0.02, r * size * 0.8), color, seg=12)


# 윷판 계단의 높이와 깊이. 게임의 YutMachine.ROW_Y, ROW_Z와 같다(깊이는 부호가 반대).
YUT_ROWS = ((0.99, -0.2), (1.27, 0.1), (1.57, 0.4), (1.91, 0.68))


def yut_cabinet():
    cabinet("#ffdf9c", WHITE, "#f0a94a", "#fff6e2")
    outlet(-0.66, "#f0a94a")
    coin_slot(0.86)
    box((0.1, -1.06, 0.88), (1.5, 0.36, 0.12), WHITE, 0.05, rot=(14, 0, 0))
    # 윷을 던지는 멍석
    box((0, -0.56, 0.925), (1.7, 0.48, 0.012), "#f3dcae", 0.005)
    for i in range(3):
        box((0, -0.41 - i * 0.15, 0.9285), (1.7, 0.012, 0.01), "#e6c78d", 0.003)
    # 한 줄로 이어진 55칸을 접어 올린 계단. 칸은 앞쪽 비탈에 붙는다.
    for i, (top, depth) in enumerate(YUT_ROWS):
        # 뒤 계단일수록 아주 조금씩 줄여, 겹친 옆면과 바닥이 깜박이지 않게 한다.
        back, low = 0.93 - i * 0.003, 0.9 + i * 0.004
        face_low = depth - 0.055
        outline = [(face_low, low), (face_low, top - 0.09), (depth + 0.012, top), (back, top), (back, low)]
        prism(outline, 2.034 - i * 0.006, ("#ffeac0", "#ffe3ae")[i % 2], rot=(0, 0, 90), bevel=0.008)
    # 보름달과 구름, 청사초롱
    cyl((-0.62, 0.935, 2.2), 0.17, 0.02, "#fff2b0", rot=(90, 0, 0), bevel=0.006, seg=32)
    _clouds(((-0.42, 2.1, 1.0), (-0.84, 2.28, 0.8)), "#ffffff", 0.915)
    for x in (-0.9, -0.34):
        tube([(x, 0.7, 2.46), (x, 0.7, 2.4)], 0.006, "#8a6a58", sides=5)
        cyl((x, 0.7, 2.335), 0.05, 0.075, "#ff8f94", bevel=0.012, gloss=True, seg=18)
        cyl((x, 0.7, 2.26), 0.05, 0.075, "#8fb4f0", bevel=0.012, gloss=True, seg=18)
        cyl((x, 0.7, 2.385), 0.032, 0.025, "#ffd35c", bevel=0.005, gloss=True, seg=14)
        cyl((x, 0.7, 2.212), 0.032, 0.02, "#ffd35c", bevel=0.005, gloss=True, seg=14)
    for x, turn in ((0.05, -14), (0.2, 4), (0.36, 20)):
        box((x, -0.95, 0.42), (0.085, 0.05, 0.42), WHITE, 0.024, rot=(0, turn, 0))
        for z in (-0.1, 0, 0.1):
            box((x + math.sin(math.radians(turn)) * z, -0.978, 0.42 + z), (0.04, 0.01, 0.014), "#e8a14a", 0.003, rot=(0, turn + 45, 0))


# 농구 관중석의 높이와 깊이. 게임의 HoopMachine.STAND와 같다.
STANDS = ((1.04, 0.5), (1.22, 0.7))


def hoop_cabinet():
    cabinet("#ffbf9f", WHITE, "#f5835a", "#fff1e6")
    outlet(-0.66, "#f5835a")
    coin_slot(0.86)
    box((0.1, -1.06, 0.87), (1.5, 0.4, 0.1), "#ffe0a3", 0.04)
    # 코트 바닥과 흰 선
    box((0, -0.18, 0.925), (2.02, 1.24, 0.014), "#f6c994", 0.005)
    for i in range(7):
        box((-0.87 + i * 0.29, -0.18, 0.9285), (0.008, 1.24, 0.01), "#e9b67c", 0.002)
    points = [(math.cos(a) * 0.55, 0.42 - math.sin(a) * 0.78, 0.934) for a in (i / 24 * math.pi for i in range(25))]
    tube(points, 0.011, WHITE, sides=6)
    ring((0, -0.5, 0.934), 0.2, 0.011, WHITE, sides=6)
    # 관중석
    for i, (top, depth) in enumerate(STANDS):
        back, low = 0.94 - i * 0.004, 0.9 + i * 0.006
        box((0, (depth - 0.09 + back) / 2, (top + low) / 2), (2.04 - i * 0.008, back - depth + 0.09, top - low), ("#c9e4ff", "#b3d6fb")[i], 0.02)
        box((0, depth - 0.085, top - 0.012), (2.04, 0.02, 0.03), WHITE, 0.008)
    # 골대가 미끄러지는 가로대
    for z in (1.72, 1.92):
        cyl((0, 0.88, z), 0.022, 2.06, METAL, rot=(0, 90, 0), gloss=True, seg=12)
    ball((0.16, -0.95, 0.42), (0.17, 0.05, 0.17), "#ff9a5c", seg=22)
    # 농구공의 줄
    for side in (-1, 0, 1):
        points = [(0.16 + side * 0.06 + side * 0.055 * k * k, -0.95 - 0.052 * math.sqrt(max(0.0, 1 - 0.55 * k * k)), 0.42 + 0.145 * k) for k in (i / 6 - 1 for i in range(13))]
        tube(points, 0.007, "#8a4f3a", sides=6)
    tube([(0.16 + 0.165 * k, -0.95 - 0.052 * math.sqrt(1 - 0.75 * k * k), 0.42) for k in (i / 6 - 1 for i in range(13))], 0.007, "#8a4f3a", sides=6)
    for x, z, r in ((0.45, 0.32, 0.075), (0.5, 0.52, 0.05)):
        prism(star_outline(r, r * 0.5), 0.05, WHITE, pos=(x, -0.95, z), bevel=0.01)


# ---------------------------------------------------------------- 움직이는 부품
# 집게 머리는 인형처럼 크게 빚은 뒤 이만큼 줄인다.
HUB = 0.27


def claw_hub(mood=""):
    """집게의 머리. 둥근 귀가 달린 분홍 솜인형이고, 다리가 달린 받침(claw_collar) 위에 앉는다. 원점은 받침의 바닥이다."""
    first = len(lib._parts)
    fur, cream = "#ff9fbd", "#ffe3ea"
    head = Clay(fur, 0.06, cell=0.026)
    head.egg((0, 0, 0.66), (0.5, 0.46, 0.41), taper=-0.1)
    for side in (-1, 1):
        # 볼은 통통하고 두 귀는 높이가 조금 다르다.
        head.egg((side * 0.25, -0.2, 0.52), (0.22, 0.2, 0.17))
        head.limb([(side * 0.33, 0.04, 0.95), (side * 0.375, 0.03, 1.045 + side * 0.012)], [0.12, 0.135], blend=0.07, flat=(1, 0.6, 1))
        head.egg((side * 0.375, -0.055, 1.045 + side * 0.012), (0.075, 0.03, 0.075), cream, blend=0.01)
    head.egg((0, -0.37, 0.535), (0.17, 0.11, 0.115), cream, blend=0.02)
    head.build()
    face = head.face((0, 0, 0.62))
    if mood == "sad":
        _sad_face(face)
    elif mood == "glad":
        _glad_face(face)
    else:
        beads(face, 0.2, 0.05, 0.043)
        blush(face, 0.3, -0.055, 0.062, "#ff7fa3")
        nose(face, -0.045, 0.036, "#c9506f", "heart")
        lips(face, -0.125, 0.062, "w", line=0.2)
    # 턱 밑에 두른 솜 목걸이
    ring((0, 0, 0.3), 0.4, 0.085, WHITE, scale=(1, 0.96, 0.85), seg=40, sides=14)
    parts = lib._parts[first:]
    shade(parts)
    for item in parts:
        item.data.transform(lib.Matrix.Scale(HUB, 4))
    # 줄을 매는 고리
    cyl((0, 0, 0.292), 0.03, 0.036, METAL, bevel=0.01, gloss=True, seg=24)


def _drops(face, spots):
    """볼을 타고 흐르는 눈물. spots는 [x, z, 크기]들이다."""
    for x, z, size in spots:
        patch(face, x, z, size, size * 1.3, "#7cc8ff", lift=size * 0.55, gloss=True, seg=20, rings=4,
              outline=lambda a: (math.cos(a) * (1 - 0.55 * max(0.0, math.sin(a))), math.sin(a)))


def _sad_face(face):
    """눈썹을 늘어뜨리고 으앙 우는 얼굴"""
    brow(face, 0.2, 0.17, 0.066, -24, 0.017, "#b8476a")
    shut(face, 0.2, 0.045, 0.078, "down", line=0.24, turn=-16)
    blush(face, 0.31, -0.075, 0.06, "#ff7fa3")
    nose(face, -0.03, 0.034, "#c9506f", "heart")
    # 아래로 처진 입
    patch(face, 0, -0.17, 0.085, 0.085, "#93405a", lift=0.004, gloss=True, seg=30, rings=4, base=0.002,
          outline=lambda a: (math.cos(a), math.sin(a) * (0.8 if math.sin(a) > 0 else 0.22)))
    patch(face, 0, -0.17, 0.046, 0.026, "#ff8fa3", lift=0.006, seg=18, rings=3, at=(0, 0.004), base=0.004)
    _drops(face, ((-0.235, -0.06, 0.045), (0.24, -0.045, 0.045), (-0.262, -0.185, 0.034)))


def claw_hub_sad():
    claw_hub("sad")


def _glad_face(face):
    """눈웃음을 짓고 활짝 웃는 얼굴"""
    shut(face, 0.2, 0.05, 0.075, "up", line=0.24)
    blush(face, 0.31, -0.05, 0.075, "#ff6f98")
    nose(face, -0.03, 0.036, "#c9506f", "heart")
    lips(face, -0.115, 0.09, "laugh")


def claw_hub_glad():
    claw_hub("glad")


def claw_collar():
    """다리가 달리는 받침"""
    cyl((0, 0, 0.045), 0.098, 0.075, METAL, bevel=0.03, gloss=True, seg=36)


def claw_top():
    """아이콘에 쓰는, 받침까지 있는 집게 머리"""
    claw_hub()
    claw_collar()


# 집게 다리의 가운데 선(앞뒤, 높이). 게임의 ClawMachine.FINGER와 같다(앞뒤는 부호가 반대).
CLAW_LINE = ((0, 0), (-0.062, -0.014), (-0.106, -0.062), (-0.121, -0.14), (-0.112, -0.222), (-0.08, -0.3), (-0.03, -0.358))


def claw_finger():
    """둥글게 휜 다리 하나. 원점은 머리에 연결되는 관절이고, -Y로 벌어졌다가 아래로 오므려진다."""
    line = smooth([(0, y, z) for y, z in CLAW_LINE], 8)
    tube(line, 0.021, METAL, gloss=True, sides=18, taper=lambda t: 1.0 - 0.1 * t)
    ball((0, 0, 0), (0.033,) * 3, "#ff9fbd", gloss=True, seg=24)
    # 인형을 받치는 끝에는 도톰한 고무 장갑을 끼운다.
    tube(line[-16:], 0.03, "#ff8fb1", gloss=True, sides=18, taper=lambda t: 0.86 + 0.42 * t ** 1.5)


def claw_trolley():
    box((0, 0, 0), (0.24, 0.24, 0.06), "#ff9fbd", 0.028)
    cyl((0, 0, -0.035), 0.05, 0.03, METAL, bevel=0.01, gloss=True)


def magnet():
    """자석 집게 아이콘에만 쓴다."""
    points = [(math.cos(a) * 0.11, 0, math.sin(a) * 0.11) for a in (math.radians(180 + i * 18) for i in range(11))]
    points = [(x, y, -z) for x, y, z in points]
    tube([(-0.11, 0, -0.1), *points, (0.11, 0, -0.1)], 0.036, "#ff6f7f", gloss=True, sides=10)
    for side in (-1, 1):
        cyl((side * 0.11, 0, -0.12), 0.039, 0.05, METAL, bevel=0.01, gloss=True, seg=12)


def rod():
    """처음부터 끝까지 굵기가 같은 원기둥. 원점은 봉 끝의 앞면이고, 몸통은 -Y로 이어진다.
    반지름 0.1로 만들고 게임에서 굵기에 맞춰 줄인다."""
    cyl((0, -0.7, 0), 0.1, 1.4, "#ff9a76", rot=(90, 0, 0), bevel=0.006, seg=40)


def rod_carriage():
    box((0, 0, 0), (0.22, 0.1, 0.22), "#5cc6a0", 0.05)
    ring((0, -0.05, 0), 0.06, 0.018, WHITE, rot=(90, 0, 0), sides=6)


def pin_half():
    """빨래집게 한쪽. 원점은 용수철 축, 아래가 집는 쪽."""
    prism([(0.004, -0.13), (0.03, -0.125), (0.036, -0.03), (0.03, 0.02), (0.055, 0.12), (0.03, 0.125), (0.006, 0.03)],
          0.06, "#ffd27a", bevel=0.007, all_edges=True)


def pin_spring():
    cyl((0, 0, 0), 0.018, 0.075, METAL, rot=(90, 0, 0), gloss=True, seg=10)


def pin_arrow():
    prism([(0, -0.13), (0.11, 0.0), (0.045, 0.0), (0.045, 0.13), (-0.045, 0.13), (-0.045, 0.0), (-0.11, 0.0)],
          0.06, "#ff7f8f", bevel=0.014, gloss=True, all_edges=True)


def gun():
    """원점은 총구, 총구는 +Y를 향한다."""
    cyl((0, -0.2, 0), 0.04, 0.42, "#ffcf7a", rot=(90, 0, 0), top=0.04, bevel=0.01, gloss=True)
    cyl((0, -0.02, 0), 0.056, 0.05, "#ff8fa3", rot=(90, 0, 0), bevel=0.015, gloss=True)
    box((0, -0.47, -0.02), (0.1, 0.3, 0.14), "#ff8fa3", 0.045)
    box((0, -0.72, -0.08), (0.08, 0.34, 0.15), "#c98d5b", 0.04, rot=(14, 0, 0))
    box((0, -0.5, -0.14), (0.06, 0.08, 0.15), "#c98d5b", 0.025, rot=(-15, 0, 0))
    ring((0, -0.4, -0.11), 0.045, 0.01, METAL, rot=(0, 90, 0), gloss=True, sides=5, seg=14)
    box((0, -0.34, 0.075), (0.02, 0.03, 0.04), WHITE, 0.006)
    prism(star_outline(0.045, 0.022), 0.112, "#fff2a8", pos=(0, -0.47, 0.0), rot=(0, 0, 90), bevel=0.004)


def cork():
    cyl((0, 0, 0), 0.026, 0.06, "#e0ac74", rot=(90, 0, 0), top=0.034, bevel=0.008, seg=14)


def joystick():
    cyl((0, 0, 0.1), 0.02, 0.2, METAL, gloss=True, seg=10)
    ball((0, 0, 0.23), (0.065,) * 3, "#ff6f9c", gloss=True, seg=14)
    cyl((0, 0, 0.01), 0.075, 0.03, "#6b6478", bevel=0.01)


def clerk_stool():
    """기계를 맡은 인형 점원이 딛고 서는 푹신한 발판. 높이 0.46. 방석은 게임에서 물들인다."""
    for i in range(4):
        a = math.radians(45 + i * 90)
        x, y = math.cos(a), math.sin(a)
        tube([(x * 0.2, y * 0.2, 0.38), (x * 0.27, y * 0.27, 0.03)], 0.032, "#f3dcc0", sides=8)
        ball((x * 0.27, y * 0.27, 0.03), (0.045, 0.045, 0.03), "#f3dcc0", seg=10)
    ring((0, 0, 0.17), 0.245, 0.018, "#f3dcc0", sides=6)
    cyl((0, 0, 0.35), 0.29, 0.06, "#fff3e4", bevel=0.02, seg=28)
    ball((0, 0, 0.4), (0.31, 0.31, 0.075), WHITE, seg=26)
    ball((0, 0, 0.468), (0.035, 0.035, 0.012), "#f6e4d4", seg=10)


def clerk_cap(color=WHITE, star=False):
    """점원의 동그란 모자. 앞은 -Y. 게임에서 물들이고 별도 따로 붙인다."""
    ball((0, 0.01, 0.05), (0.2, 0.2, 0.15), color, seg=22)
    ring((0, 0.01, 0.045), 0.198, 0.022, "#fff3e4", seg=28)
    ball((0, -0.2, 0.035), (0.145, 0.12, 0.02), color, rot=(12, 0, 0), seg=18)
    ball((0, 0.01, 0.205), (0.035, 0.035, 0.025), "#fff3e4", seg=10)
    if star:
        prism(star_outline(0.06, 0.031), 0.025, "#ffe28a", pos=(0, -0.197, 0.105), rot=(-22, 0, 0), bevel=0.008, gloss=True)


# ---------------------------------------------------------------- 윷놀이 부품
def yut_stick():
    """윷가락. X축으로 눕고, 등(둥근 쪽)이 아래, 배(평평한 쪽)가 위다. 길이 0.3."""
    count = 14
    outline = [(-math.cos(i / count * math.pi) * 0.036, 0.008 - math.sin(i / count * math.pi) * 0.036) for i in range(count + 1)]
    prism(outline, 0.3, "#c98f5e", rot=(0, 0, 90), bevel=0.006)
    box((0, 0, 0.0095), (0.286, 0.06, 0.006), "#fff0cc", 0.002)
    for x in (-0.09, 0, 0.09):
        for turn in (45, -45):
            box((x, 0, 0.0125), (0.044, 0.009, 0.004), "#b9703f", 0.001, rot=(0, 0, turn))


def _horse(sad):
    """윷판의 말. 발밑이 원점이고 키가 1이다."""
    body, mane, base = "#8fc4f7", "#5f8fd8", "#ffd35c"
    cyl((0, 0, 0.07), 0.3, 0.14, base, top=0.27, bevel=0.04, gloss=True, seg=26)
    ball((0, 0, 0.3), (0.23, 0.21, 0.22), body, seg=20)
    skin = Skin((0, -0.03, 0.62), (0.32, 0.285, 0.275), egg(0.08)).build(body, 26)
    x, y, z = skin.on(0, -0.1)
    snout = Skin((0, y + 0.03, z), (0.145, 0.08, 0.085)).build("#d9ecff", 20)
    for side in (-1, 1):
        Skin((side * 0.15, 0, 0.89), (0.06, 0.04, 0.1), drop(0.6), (0, side * 12, 0)).build(body, 14)
        patch(snout, side * 0.045, 0.03, 0.012, 0.017, "#7f9ec4", lift=0.003, gloss=True, seg=10, rings=2)
    for i in range(5):
        a = math.radians(-5 + i * 30)
        ball((0, 0.02 + math.sin(a) * 0.27, 0.64 + math.cos(a) * 0.27), (0.07, 0.08, 0.08), mane, seg=10)
    if not sad:
        beads(skin, 0.14, 0.02, 0.031)
        blush(skin, 0.2, -0.045, 0.034)
        lips(snout, -0.03, 0.04, "smile", line=0.17)
        return
    for side in (-1, 1):
        stroke(skin, [(side * 0.2, 0.065), (side * 0.115, 0.015), (side * 0.2, -0.035)], 0.013, out=0.006)
        patch(skin, side * 0.205, -0.085, 0.032, 0.046, "#7cc8ff", lift=0.018, gloss=True, seg=14, rings=3)
    patch(snout, 0, -0.03, 0.04, 0.03, "#b5405e", lift=0.004, gloss=True, seg=16)


def yut_horse():
    _horse(False)


def yut_horse_sad():
    _horse(True)


def yut_tile():
    """보통 칸. XZ 평면에 서고 앞(-Y)을 본다. 게임에서 색을 입힌다."""
    box((0, 0, 0), (0.114, 0.018, 0.082), "#ffffff", 0.008, gloss=True)


def yut_tile_bang():
    """꽝 칸"""
    box((0, 0, 0), (0.118, 0.024, 0.086), "#ff7f8f", 0.01, gloss=True)
    box((0, -0.011, 0), (0.1, 0.006, 0.068), "#ff9aa6", 0.002, gloss=True)


def yut_tile_flower():
    """꽝을 지운 칸"""
    box((0, 0, 0), (0.118, 0.02, 0.086), "#bfeac4", 0.009, gloss=True)
    for i in range(5):
        a = i / 5 * math.tau
        ball((math.sin(a) * 0.019, -0.012, math.cos(a) * 0.019), (0.014, 0.006, 0.014), "#ffffff", seg=10)
    ball((0, -0.016, 0), (0.011, 0.006, 0.011), "#ffd35c", gloss=True, seg=10)


def stop_button():
    """누르면 내려가는 단추. 원점은 받침 바닥."""
    cyl((0, 0, 0.035), 0.12, 0.06, "#ff6f7f", top=0.112, bevel=0.022, gloss=True, seg=32)


def stop_base():
    cyl((0, 0, 0.012), 0.15, 0.034, "#ffd35c", top=0.142, bevel=0.01, gloss=True, seg=32)
    cyl((0, 0, 0.03), 0.128, 0.006, "#c98a2e", bevel=0.002, seg=32)


# ---------------------------------------------------------------- 농구 부품
def hoop_board():
    """백보드. 원점은 앞면에서 림 높이인 곳."""
    box((0, 0.018, 0.17), (0.56, 0.036, 0.42), WHITE, 0.016, gloss=True)
    for x, z, w, h in ((0, 0.37, 0.56, 0.022), (0, -0.03, 0.56, 0.022), (-0.27, 0.17, 0.022, 0.42), (0.27, 0.17, 0.022, 0.42)):
        box((x, 0.012, z), (w, 0.04, h), "#f5835a", 0.008, gloss=True)
    for x, z, w, h in ((0, 0.19, 0.2, 0.014), (0, 0.05, 0.2, 0.014), (-0.095, 0.12, 0.014, 0.15), (0.095, 0.12, 0.014, 0.15)):
        box((x, -0.002, z), (w, 0.01, h), "#ff9a7a", 0.003)
    box((0, 0.13, 0.17), (0.16, 0.2, 0.1), "#f5835a", 0.03)
    for z in (0.1, 0.3):
        box((0, 0.27, z), (0.22, 0.09, 0.08), METAL, 0.025, gloss=True)
    box((0, 0.27, 0.2), (0.14, 0.06, 0.2), METAL, 0.02, gloss=True)
    # 인형이 앉는 자리
    box((0, 0.03, 0.4), (0.3, 0.15, 0.03), "#ffd35c", 0.013, gloss=True)


def hoop_rim():
    """림과 그물. 원점은 림 가운데, 반지름 0.15. 게임에서 크기를 바꾼다."""
    ring((0, 0, 0), 0.15, 0.012, "#ff6f52", gloss=True, seg=36, sides=10)
    count = 12
    levels = [(0, 0.15), (-0.06, 0.128), (-0.12, 0.108), (-0.18, 0.1)]
    for way in (-1, 1):
        for i in range(count):
            points = []
            for k, (z, r) in enumerate(levels):
                a = (i + way * k * 0.5) / count * math.tau
                points.append((math.cos(a) * r, math.sin(a) * r, z))
            tube(points, 0.0045, "#ffffff", sides=5)
    ring((0, 0, -0.18), 0.1, 0.005, "#ffffff", seg=24, sides=5)


def basketball():
    """농구공. 반지름 0.075."""
    ball((0, 0, 0), (0.075,) * 3, "#ff9a55", seg=26)
    for rot in ((0, 0, 0), (90, 0, 0), (0, 90, 0)):
        ring((0, 0, 0), 0.0745, 0.0028, "#8a4f3a", rot=rot, seg=30, sides=5)


def hoop_spring():
    """공을 튕겨 올리는 용수철 받침. 원점은 바닥, 높이 0.1."""
    points = [(math.cos(i * 0.6) * 0.045, math.sin(i * 0.6) * 0.045, 0.012 + i * 0.0021) for i in range(34)]
    tube(points, 0.008, METAL, gloss=True, sides=6)
    cyl((0, 0, 0.09), 0.07, 0.02, "#ffd35c", bevel=0.007, gloss=True, seg=24)
    cyl((0, 0, 0.008), 0.08, 0.016, "#f5835a", bevel=0.005, gloss=True, seg=24)


# ---------------------------------------------------------------- 가게 설비
def _atm(body, trim, dark, badge="#ff9fbd", wide=1.0):
    """ATM의 공통 몸통. 지폐는 얼굴 아래 출구(0, -0.5, 1.13)로 나온다."""
    box((0, 0, 0.95), (1.3, 0.9, 1.9), body, 0.16, seg=4)
    box((0, 0, 0.06), (1.42 * wide, 1.0 * wide, 0.12), WHITE, 0.05)
    box((0, 0.02, 2.06), (1.5, 0.96, 0.34), trim, 0.13, seg=4)
    box((0, -0.43, 1.57), (0.92, 0.1, 0.5), WHITE, 0.05)
    box((0, -0.475, 1.57), (0.78, 0.05, 0.37), dark, 0.03, gloss=True)
    for side in (-1, 1):
        ball((side * 0.25, -0.503, 1.52), (0.04, 0.01, 0.022), "#ff9fb8", gloss=True, seg=14)
    # 지폐 출구. 입술처럼 위아래가 도톰하다.
    box((0, -0.44, 1.14), (0.74, 0.12, 0.26), trim, 0.06, seg=4)
    box((0, -0.497, 1.13), (0.56, 0.03, 0.06), "#4d4a66", 0.014)
    box((0, -0.51, 1.185), (0.62, 0.05, 0.045), WHITE, 0.02, gloss=True)
    box((0, -0.51, 1.075), (0.62, 0.05, 0.045), WHITE, 0.02, gloss=True)
    box((0, -0.5, 0.86), (1.0, 0.3, 0.1), WHITE, 0.04, rot=(12, 0, 0))
    for i in range(9):
        box((-0.28 + (i % 3) * 0.11, -0.55 + (i // 3) * 0.075, 0.925 + (i // 3) * 0.012), (0.085, 0.055, 0.04), "#ffe08a", 0.015)
    box((0.27, -0.5, 0.92), (0.3, 0.06, 0.03), "#5a5674", 0.01)
    if badge:
        prism(heart_outline(0.13), 0.05, badge, pos=(0, -0.45, 0.5), bevel=0.018)


def _screen_eyes(happy=False):
    """화면 속의 얼굴"""
    for side in (-1, 1):
        if happy:
            arc((side * 0.15, -0.505, 1.585), 0.045, 0.011, "#ffffff", 20, 160, count=12)
        else:
            ball((side * 0.15, -0.505, 1.61), (0.036, 0.012, 0.05), "#ffffff", gloss=True, seg=16)
    arc((0, -0.505, 1.56), 0.05, 0.008, "#ffffff", 205, 335, count=14)


def atm():
    _atm("#a9d4ff", "#6fb0f5", "#5a7fb8")
    _screen_eyes()


def atm_1():
    """2천원: 천원 속의 토끼를 닮아 긴 귀가 달렸다."""
    _atm("#ffc6d9", "#ff9fbd", "#a86a90", "#ffffff")
    _screen_eyes()
    for side in (-1, 1):
        ball((side * 0.36, 0.02, 2.55), (0.17, 0.12, 0.42), "#ff9fbd", rot=(0, side * 9, 0), seg=22)
        ball((side * 0.365, -0.075, 2.57), (0.095, 0.05, 0.3), "#ffe3ec", rot=(0, side * 9, 0), seg=18)
    # 옆구리의 동글동글한 불빛
    for side in (-1, 1):
        for i in range(3):
            ball((side * 0.65, -0.2, 0.55 + i * 0.3), (0.035, 0.07, 0.07), "#fff3b8", gloss=True, seg=14)


def atm_2():
    """5천원: 오천원 속의 곰을 닮았다. 둥근 귀와 나비넥타이를 달고, 옆에 지폐 통을 두 개 붙였다."""
    _atm("#f0bd8a", "#d9945c", "#8a5f4c", None, 1.04)
    _screen_eyes()
    for side in (-1, 1):
        ball((side * 0.53, 0.02, 2.3), (0.23, 0.13, 0.23), "#d9945c", seg=22)
        ball((side * 0.53, -0.09, 2.3), (0.13, 0.05, 0.13), "#ffe2c4", seg=18)
        cyl((side * 0.69, 0.04, 0.72), 0.15, 0.95, "#ffe08a", bevel=0.05, gloss=True, seg=26)
        for z in (0.42, 1.02):
            cyl((side * 0.69, 0.04, z), 0.162, 0.07, WHITE, bevel=0.02, seg=26)
        prism([(0, 0), (side * 0.2, 0.12), (side * 0.2, -0.12)], 0.09, "#ff7f8f", pos=(0, -0.47, 0.53), bevel=0.03, all_edges=True, gloss=True)
    ball((0, -0.5, 0.53), (0.055, 0.05, 0.055), "#ff9fa9", gloss=True, seg=16)


def atm_3():
    """5만원: 오만원 속의 고양이를 닮은 금빛 ATM. 왕관을 쓰고 보석을 박았다."""
    _atm("#ffd873", "#9c82ea", "#5d4c98", None, 1.08)
    _screen_eyes(True)
    for side in (-1, 1):
        prism([(-0.25, 0), (0.25, 0), (side * 0.12, 0.42)], 0.2, "#9c82ea", pos=(side * 0.48, 0.02, 2.17), bevel=0.07, all_edges=True)
        prism([(-0.14, 0), (0.14, 0), (side * 0.07, 0.25)], 0.06, "#ffc2d6", pos=(side * 0.48, -0.1, 2.21), bevel=0.025, all_edges=True)
        cyl((side * 0.69, 0.04, 0.75), 0.15, 1.1, "#9c82ea", bevel=0.05, gloss=True, seg=26)
        for z in (0.36, 0.75, 1.14):
            cyl((side * 0.69, 0.04, z), 0.164, 0.07, "#ffcf4f", bevel=0.02, gloss=True, seg=26)
        ball((side * 0.69, 0.04, 1.36), (0.11, 0.11, 0.11), "#ffcf4f", gloss=True, seg=20)
        # 고양이 수염
        for tilt in (-7, 7):
            box((side * 0.34, -0.51, 1.55 + tilt * 0.004), (0.11, 0.012, 0.012), "#ffffff", 0.005, rot=(0, tilt * side, 0))
    # 왕관
    crown = [(-0.24, 0), (0.24, 0), (0.29, 0.26), (0.13, 0.12), (0, 0.31), (-0.13, 0.12), (-0.29, 0.26)]
    prism(crown, 0.26, "#ffcf4f", pos=(0, 0, 2.23), bevel=0.04, all_edges=True, gloss=True)
    for x, z, color in ((-0.29, 2.51, "#ff8fae"), (0, 2.57, "#7fd0ff"), (0.29, 2.51, "#8fe0b4")):
        ball((x, 0, z), (0.05, 0.05, 0.05), color, gloss=True, seg=16)
    star_at((0, -0.49, 0.5), 0.42, smile=False)


def _exchanger(body, trim, tray, window="#7a6f8e", badge="#ff9fbd", crown=True):
    """크레딧 교환기의 공통 몸통. 지폐는 (0, -0.47, 1.52)로 들어가고, 동전은 (0, -0.5, 1.33)에서 받침 접시(바닥 0.99)로 떨어진다."""
    box((0, 0, 0.85), (1.2, 0.86, 1.7), body, 0.16, seg=4)
    box((0, 0, 0.06), (1.32, 0.96, 0.12), WHITE, 0.05)
    if crown:
        cyl((0, -0.12, 2.0), 0.42, 0.2, trim, rot=(90, 0, 0), bevel=0.06, seg=40)
        cyl((0, -0.22, 2.0), 0.33, 0.06, "#fff0b8", rot=(90, 0, 0), bevel=0.02, seg=40)
        if badge:
            prism(heart_outline(0.17), 0.06, badge, pos=(0, -0.26, 2.0), bevel=0.02, gloss=True)
    box((0, -0.42, 1.52), (0.76, 0.08, 0.17), WHITE, 0.04)
    box((0, -0.455, 1.52), (0.56, 0.03, 0.035), "#5a5674", 0.01)
    # 동전 배출구
    box((0, -0.45, 1.33), (0.46, 0.14, 0.16), trim, 0.05, seg=4)
    box((0, -0.515, 1.32), (0.32, 0.03, 0.09), "#5d5468", 0.015)
    # 받침 접시. 앞턱은 안이 들여다보이게 낮다.
    box((0, -0.66, 0.955), (0.78, 0.5, 0.07), trim, 0.03, seg=4)
    box((0, -0.655, 0.982), (0.66, 0.4, 0.03), tray, 0.01)
    box((0, -0.89, 1.0), (0.78, 0.05, 0.07), trim, 0.024)
    for side in (-1, 1):
        box((side * 0.365, -0.66, 1.03), (0.05, 0.5, 0.13), trim, 0.024)
    # 저금통처럼 동전이 들여다보이는 창
    box((0, -0.42, 0.5), (0.8, 0.08, 0.56), WHITE, 0.05)
    box((0, -0.45, 0.5), (0.68, 0.05, 0.44), window, 0.03)


def _coins_inside(rows, color=METAL):
    """창 안에 쌓인 동전"""
    for row in range(rows):
        for i in range(5 - row % 2):
            x = -0.26 + i * 0.13 + (row % 2) * 0.065
            cyl((x, -0.475, 0.33 + row * 0.085), 0.062, 0.03, color, rot=(84, 0, 9 * (i % 3 - 1)), bevel=0.008, gloss=True, seg=20)


def _gear(x, y, z, r, color, turn=0, depth=0.1):
    """둥글둥글한 톱니바퀴. 앞을 본다."""
    outline = []
    for i in range(32):
        a = math.radians(i * 11.25 + turn)
        size = r if i % 4 in (0, 1) else r * 0.78
        outline.append((math.sin(a) * size, math.cos(a) * size))
    prism(outline, depth, color, pos=(x, y, z), bevel=r * 0.08, all_edges=True, gloss=True)
    cyl((x, y - depth * 0.5, z), r * 0.36, 0.05, WHITE, rot=(90, 0, 0), bevel=0.012, seg=20)


def exchanger():
    _exchanger("#ffd98a", "#ffbf4f", "#9486b8")
    _coins_inside(3)


def exchanger_1():
    """옆에 손잡이를 달아 드르륵 돌린다."""
    _exchanger("#ffc79a", "#ff9f66", "#a87f92", badge="#ff7f9f")
    _coins_inside(3)
    cyl((0.62, -0.05, 1.12), 0.15, 0.1, WHITE, rot=(0, 90, 0), bevel=0.03, seg=28)
    tube([(0.66, -0.05, 1.12), (0.74, -0.05, 1.12), (0.74, -0.05, 1.36)], 0.035, METAL, gloss=True)
    ball((0.74, -0.05, 1.42), (0.075, 0.075, 0.085), "#ff6f8f", gloss=True, seg=20)


def exchanger_2():
    """맞물려 도는 톱니바퀴와 동전이 내려오는 관을 달았다."""
    _exchanger("#ffb9cf", "#ff8fb0", "#a26f9a", badge=None)
    _coins_inside(4)
    _gear(0, -0.27, 2.0, 0.22, "#ffcf4f")
    _gear(0.4, -0.16, 1.84, 0.17, "#8fd0ff", 12)
    _gear(-0.4, -0.16, 1.84, 0.17, "#8fe0b4", 5)
    for side in (-1, 1):
        tube([(side * 0.3, 0.1, 1.95), (side * 0.52, 0.1, 1.98), (side * 0.68, 0.05, 1.8), (side * 0.68, 0.0, 1.3), (side * 0.56, 0.0, 1.05)], 0.07, WHITE, gloss=True)


def exchanger_3():
    """동전 통을 양옆에 세우고 꼬마전구를 둘렀다."""
    _exchanger("#a6e6d3", "#57c2a2", "#5f8f9a", badge="#ff8fae")
    _coins_inside(4, "#ffd35c")
    for side in (-1, 1):
        cyl((side * 0.6, 0.02, 1.2), 0.13, 1.15, "#e8fbff", bevel=0.04, gloss=True, seg=28)
        for i in range(6):
            cyl((side * 0.6, 0.02, 0.78 + i * 0.16), 0.142, 0.07, ("#ffd35c", METAL)[i % 2], bevel=0.02, gloss=True, seg=28)
        ball((side * 0.6, 0.02, 1.84), (0.15, 0.15, 0.11), "#ff9fbd", gloss=True, seg=22)
    for i in range(12):
        a = math.radians(i * 30)
        ball((math.sin(a) * 0.375, -0.24, 2.0 + math.cos(a) * 0.375), (0.032, 0.03, 0.032), ("#fff7c9", "#ff9fbd")[i % 2], gloss=True, seg=12)


def exchanger_4():
    """바람을 일으키는 커다란 날개와 굴뚝 두 개를 단 고속 교환기."""
    _exchanger("#a9ccff", "#5f94ee", "#5a6fb0", badge=None)
    _coins_inside(5, "#ffd35c")
    for i in range(5):
        a = math.radians(i * 72)
        ball((math.sin(a) * 0.17, -0.275, 2.0 + math.cos(a) * 0.17), (0.07, 0.03, 0.14), "#5f94ee", rot=(0, i * 72 + 18, 0), gloss=True, seg=16)
    ball((0, -0.29, 2.0), (0.075, 0.05, 0.075), "#ff8fae", gloss=True, seg=18)
    for side in (-1, 1):
        tube([(side * 0.5, 0.2, 1.4), (side * 0.67, 0.2, 1.5), (side * 0.67, 0.2, 2.1)], 0.085, METAL, gloss=True)
        cyl((side * 0.67, 0.2, 2.2), 0.13, 0.16, "#ff9f66", top=0.17, bevel=0.03, gloss=True, seg=24)
        for i, (dy, dz, r) in enumerate(((0, 0.18, 0.12), (0.06, 0.32, 0.09))):
            ball((side * (0.67 + dy), 0.2, 2.2 + dz), (r, r, r), "#ffffff", seg=16)
        box((side * 0.62, -0.05, 0.72), (0.08, 0.5, 0.62), "#5f94ee", 0.035)
        for i in range(3):
            box((side * 0.665, -0.05, 0.54 + i * 0.18), (0.03, 0.38, 0.07), WHITE, 0.014)


def exchanger_5():
    """로켓처럼 불을 뿜으며 동전을 쏟아 내는 교환기."""
    _exchanger("#b9a4f7", "#ffcf4f", "#6a5aa8", window="#4f4488", crown=False)
    _coins_inside(5, "#ffd35c")
    # 앞이 둥근 로켓 머리
    Skin((0, 0.0, 2.02), (0.46, 0.36, 0.62), lambda z: math.sqrt(max(0.0, 1 - z * z)) * (1 if z < 0 else 1 - 0.28 * z)).build("#fffaf6", 36, gloss=True)
    Skin((0, 0.0, 2.32), (0.335, 0.265, 0.37), lambda z: math.sqrt(max(0.0, 1 - z * z)) * (1 if z < 0 else 1 - 0.3 * z)).build("#ff7f9f", 32, gloss=True)
    cyl((0, -0.33, 1.95), 0.2, 0.08, "#ffcf4f", rot=(90, 0, 0), bevel=0.03, gloss=True, seg=32)
    cyl((0, -0.375, 1.95), 0.14, 0.03, "#7fd0ff", rot=(90, 0, 0), bevel=0.01, gloss=True, seg=28)
    ball((-0.045, -0.395, 2.0), (0.04, 0.012, 0.03), "#ffffff", gloss=True, seg=12)
    for side in (-1, 1):
        prism([(0, 0.34), (side * 0.2, -0.08), (side * 0.22, -0.34), (0, -0.2)], 0.12, "#ff7f9f", pos=(side * 0.56, 0.05, 1.28), bevel=0.04, all_edges=True, gloss=True)
        cyl((side * 0.66, 0.05, 0.62), 0.13, 0.5, "#fffaf6", bevel=0.05, gloss=True, seg=26)
        cyl((side * 0.66, 0.05, 0.86), 0.135, 0.1, "#ffcf4f", bevel=0.03, gloss=True, seg=26)
        cyl((side * 0.66, 0.05, 0.27), 0.12, 0.22, "#ff9f4f", top=0.03, rot=(180, 0, 0), bevel=0.02, gloss=True, seg=22)
        cyl((side * 0.66, 0.05, 0.31), 0.07, 0.16, "#ffe58a", top=0.02, rot=(180, 0, 0), bevel=0.015, gloss=True, seg=18)


def star():
    """판매대에서 튀어나오는 스타."""
    star_at((0, 0, 0))


def counter():
    box((0, 0, 0.45), (2.6, 1.0, 0.9), "#ffc7a8", 0.14, seg=4)
    box((0, 0, 0.93), (2.8, 1.2, 0.12), WHITE, 0.05)
    box((0, 0, 0.06), (2.7, 1.1, 0.12), WHITE, 0.05)
    for i in range(5):
        box((-1.0 + i * 0.5, -0.5, 0.48), (0.25, 0.05, 0.6), "#ffe0cf", 0.02)
    for x in (-1.25, 1.25):
        cyl((x, 0.35, 1.7), 0.05, 1.5, WHITE, bevel=0.01)
    for i in range(9):
        color = ("#ff9f8a", WHITE)[i % 2]
        box((-1.28 + i * 0.32, 0.0, 2.48), (0.32, 1.2, 0.06), color, 0.02, rot=(16, 0, 0))
        ball((-1.28 + i * 0.32, -0.58, 2.3), (0.16, 0.035, 0.11), color, seg=10)
    box((-0.82, 0.1, 1.13), (0.5, 0.42, 0.28), "#b9e3d0", 0.07)
    box((-0.82, 0.22, 1.38), (0.42, 0.06, 0.26), "#5a5674", 0.03, rot=(-14, 0, 0), gloss=True)
    for i in range(6):
        box((-0.94 + (i % 3) * 0.11, -0.05 + (i // 3) * 0.1, 1.28), (0.08, 0.07, 0.03), WHITE, 0.01)


def drawer():
    """서랍장. 4열 3행 칸이 앞으로 열려 있다. 칸 안쪽은 0.62 x 0.62."""
    wood, light = "#e8bd8f", "#f7ddb9"
    box((0, 0.265, 1.32), (2.98, 0.06, 2.29), light, 0.02)
    for i in range(5):
        box((-1.42 + i * 0.71, 0, 1.32), (0.07, 0.6, 2.3), wood, 0.025)
    for i in range(4):
        box((0, 0, 0.22 + i * 0.73), (3.0, 0.62, 0.07), wood, 0.025)
    box((0, 0, 2.5), (3.16, 0.74, 0.12), "#d9a672", 0.05)
    box((0, 0, 0.12), (3.12, 0.7, 0.16), "#d9a672", 0.05)
    for x in (-1.4, 1.4):
        for y in (-0.25, 0.25):
            ball((x, y, 0.05), (0.08, 0.08, 0.06), "#d9a672", seg=10)


JOBS = [
    claw_cabinet, pusher_cabinet, dart_cabinet, gun_cabinet, clip_cabinet, yut_cabinet, bowl_cabinet, hoop_cabinet,
    atm, atm_1, atm_2, atm_3, exchanger, exchanger_1, exchanger_2, exchanger_3, exchanger_4, exchanger_5, counter, drawer, star,
    claw_hub, claw_hub_sad, claw_hub_glad, claw_collar, claw_finger, claw_trolley, rod, rod_carriage, pin_half, pin_spring,
    pin_arrow, gun, cork, balloon, dart, bowling_ball, bowl_arrow, joystick, clerk_stool, clerk_cap,
    yut_stick, yut_horse, yut_horse_sad, yut_tile, yut_tile_bang, yut_tile_flower, stop_button, stop_base,
    hoop_board, hoop_rim, basketball, hoop_spring,
]

if __name__ == "__main__":
    reset()
    results = []
    names, sheet = chosen()
    for maker in JOBS:
        if names and maker.__name__ not in names:
            continue
        maker()
        results.append(finish(maker.__name__, OUT))
    if sheet:
        for item in results[8:]:
            item.scale = (3, 3, 3)
        contact_sheet(results, sheet, columns=8, spacing=3.6, size=(1800, 860))
