"""기계, 가게 설비, 움직이는 부품을 만든다.

blender --background --factory-startup --python tools/blender/make_machines.py [-- 이름 ... 확인용.png]
이름을 주면 그것만 만든다.
내부 공간은 여섯 기계 모두 X ±1.0, Y(깊이) -0.8 ~ 0.9, Z 0.9 ~ 2.5 이다.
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
    box((0, 0.05, 0.87), (2.36, 2.02, 0.1), light, 0.045)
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
        back = 0.93
        face_low = depth - 0.055
        outline = [(face_low, 0.9), (face_low, top - 0.09), (depth + 0.012, top), (back, top), (back, 0.9)]
        prism(outline, 2.04, ("#ffeac0", "#ffe3ae")[i % 2], rot=(0, 0, 90), bevel=0.008)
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
        box((0, (depth - 0.09 + 0.94) / 2, (top + 0.9) / 2), (2.04, 0.94 - depth + 0.09, top - 0.9), ("#c9e4ff", "#b3d6fb")[i], 0.02)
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
        head.limb([(side * 0.33, 0.04, 0.95), (side * 0.375, 0.03, 1.045 + side * 0.012)], [0.12, 0.135], blend=0.05, flat=(1, 0.6, 1), sew=0.0)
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
def atm():
    """지폐는 얼굴 아래 출구(0, -0.5, 1.13)로 나온다."""
    box((0, 0, 0.95), (1.3, 0.9, 1.9), "#a9d4ff", 0.16, seg=4)
    box((0, 0, 0.06), (1.42, 1.0, 0.12), WHITE, 0.05)
    box((0, 0.02, 2.06), (1.5, 0.96, 0.34), "#6fb0f5", 0.13, seg=4)
    box((0, -0.43, 1.57), (0.92, 0.1, 0.5), WHITE, 0.05)
    box((0, -0.475, 1.57), (0.78, 0.05, 0.37), "#5a7fb8", 0.03, gloss=True)
    for side in (-1, 1):
        ball((side * 0.15, -0.505, 1.61), (0.036, 0.012, 0.05), "#ffffff", gloss=True, seg=16)
        ball((side * 0.25, -0.503, 1.52), (0.04, 0.01, 0.022), "#ff9fb8", gloss=True, seg=14)
    arc((0, -0.505, 1.56), 0.05, 0.008, "#ffffff", 205, 335, count=14)
    # 지폐 출구. 입술처럼 위아래가 도톰하다.
    box((0, -0.44, 1.14), (0.74, 0.12, 0.26), "#6fb0f5", 0.06, seg=4)
    box((0, -0.497, 1.13), (0.56, 0.03, 0.06), "#4d4a66", 0.014)
    box((0, -0.51, 1.185), (0.62, 0.05, 0.045), WHITE, 0.02, gloss=True)
    box((0, -0.51, 1.075), (0.62, 0.05, 0.045), WHITE, 0.02, gloss=True)
    box((0, -0.5, 0.86), (1.0, 0.3, 0.1), WHITE, 0.04, rot=(12, 0, 0))
    for i in range(9):
        box((-0.28 + (i % 3) * 0.11, -0.55 + (i // 3) * 0.075, 0.925 + (i // 3) * 0.012), (0.085, 0.055, 0.04), "#ffe08a", 0.015)
    box((0.27, -0.5, 0.92), (0.3, 0.06, 0.03), "#5a5674", 0.01)
    prism(heart_outline(0.13), 0.05, "#ff9fbd", pos=(0, -0.45, 0.5), bevel=0.018)


def exchanger():
    """지폐는 (0, -0.47, 1.52)로 들어가고, 동전은 (0, -0.5, 1.33)에서 받침 접시(바닥 0.99)로 떨어진다."""
    box((0, 0, 0.85), (1.2, 0.86, 1.7), "#ffd98a", 0.16, seg=4)
    box((0, 0, 0.06), (1.32, 0.96, 0.12), WHITE, 0.05)
    cyl((0, -0.12, 2.0), 0.42, 0.2, "#ffbf4f", rot=(90, 0, 0), bevel=0.06, seg=40)
    cyl((0, -0.22, 2.0), 0.33, 0.06, "#fff0b8", rot=(90, 0, 0), bevel=0.02, seg=40)
    prism(heart_outline(0.17), 0.06, "#ff9fbd", pos=(0, -0.26, 2.0), bevel=0.02, gloss=True)
    box((0, -0.42, 1.52), (0.76, 0.08, 0.17), WHITE, 0.04)
    box((0, -0.455, 1.52), (0.56, 0.03, 0.035), "#5a5674", 0.01)
    # 동전 배출구
    box((0, -0.45, 1.33), (0.46, 0.14, 0.16), "#ffbf4f", 0.05, seg=4)
    box((0, -0.515, 1.32), (0.32, 0.03, 0.09), "#5d5468", 0.015)
    # 받침 접시. 앞턱은 안이 들여다보이게 낮다.
    box((0, -0.66, 0.955), (0.78, 0.5, 0.07), "#ffbf4f", 0.03, seg=4)
    box((0, -0.655, 0.982), (0.66, 0.4, 0.03), "#9486b8", 0.01)
    box((0, -0.89, 1.0), (0.78, 0.05, 0.07), "#ffbf4f", 0.024)
    for side in (-1, 1):
        box((side * 0.365, -0.66, 1.03), (0.05, 0.5, 0.13), "#ffbf4f", 0.024)
    # 저금통처럼 동전이 들여다보이는 창
    box((0, -0.42, 0.5), (0.8, 0.08, 0.56), WHITE, 0.05)
    box((0, -0.45, 0.5), (0.68, 0.05, 0.44), "#7a6f8e", 0.03)
    for row in range(3):
        for i in range(5 - row % 2):
            x = -0.26 + i * 0.13 + (row % 2) * 0.065
            cyl((x, -0.475, 0.33 + row * 0.085), 0.062, 0.03, METAL, rot=(84, 0, 9 * (i % 3 - 1)), bevel=0.008, gloss=True, seg=20)


def star():
    """판매대에서 튀어나오는 스타."""
    star_at((0, 0, 0))


def crown(metal, shade, gem):
    """인형을 여러 종류 모은 기계가 쓰는 왕관."""
    cyl((0, 0, 0.07), 0.3, 0.14, metal, top=0.31, bevel=0.03, gloss=True, seg=28)
    ring((0, 0, 0.02), 0.3, 0.028, shade, gloss=True)
    ring((0, 0, 0.145), 0.31, 0.022, shade, gloss=True)
    for i in range(6):
        a = i / 6 * math.tau + math.tau / 12
        x, y = math.sin(a), -math.cos(a)
        cyl((x * 0.3, y * 0.3, 0.25), 0.115, 0.26, metal, rot=(math.degrees(0.16) * -y, math.degrees(0.16) * x, 0), top=0.02, bevel=0.01, gloss=True, seg=14)
        ball((x * 0.33, y * 0.33, 0.4), (0.045,) * 3, WHITE, gloss=True, seg=12)
    ball((0, 0, 0.16), (0.27, 0.27, 0.13), gem, seg=20)
    prism(heart_outline(0.1), 0.05, gem, pos=(0, -0.31, 0.075), bevel=0.018, gloss=True)


def crown_silver():
    crown("#c9d5f2", "#a3b1d8", "#8fc2f5")


def crown_gold():
    crown("#ffd04f", "#f2ae3c", "#ff8fa8")


def contest_bell():
    """뽑기 대회를 여는 판매대의 종."""
    cyl((0, 0, 0.035), 0.2, 0.07, "#ff8fae", top=0.185, bevel=0.02, seg=28)
    ring((0, 0, 0.08), 0.165, 0.02, WHITE)
    ball((0, 0, 0.13), (0.158, 0.158, 0.13), "#ffd04f", gloss=True, seg=26)
    cyl((0, 0, 0.27), 0.022, 0.05, "#f2ae3c", gloss=True, seg=12)
    ball((0, 0, 0.305), (0.045, 0.045, 0.032), "#ff8fae", gloss=True, seg=14)
    face((0, 0, 0.13), (0.158, 0.158, 0.13), spread=0.055, height=0.034, eye=0.015, mouth="laugh", mouth_drop=0.026)


# 돌림판의 칸: [폭(못 사이의 칸 수), 색]. scripts/core/data.gd의 WHEEL과 순서와 폭이 같아야 한다.
WHEEL = [(4, "#ffe59c"), (3, "#ffb3cb"), (2, "#fffaf3"), (3, "#ffa58f"), (4, "#ffe59c"), (3, "#aee8c8"), (3, "#ffc545"), (2, "#c6b2ff")]
WHEEL_RADIUS = 0.86


def wheel_disc():
    """행운의 돌림판에서 도는 판. 가운데가 원점이고, 첫 칸은 맨 위에서 시계 방향으로 놓인다."""
    pegs = sum(width for width, _ in WHEEL)
    start = 0
    for width, color in WHEEL:
        outline = [(0, 0)]
        for i in range(width * 3 + 1):
            a = (start + i / 3) / pegs * math.tau
            outline.append((math.sin(a) * WHEEL_RADIUS, math.cos(a) * WHEEL_RADIUS))
        prism(outline, 0.08, color, bevel=0.0)
        a = start / pegs * math.tau
        box((math.sin(a) * WHEEL_RADIUS / 2, -0.045, math.cos(a) * WHEEL_RADIUS / 2), (0.022, 0.02, WHEEL_RADIUS), WHITE, 0.008, rot=(0, math.degrees(a), 0))
        start += width
    ring((0, 0, 0), WHEEL_RADIUS, 0.062, "#ff8fae", rot=(90, 0, 0), seg=48, gloss=True)
    for i in range(pegs):
        a = i / pegs * math.tau
        ball((math.sin(a) * WHEEL_RADIUS, -0.075, math.cos(a) * WHEEL_RADIUS), (0.026, 0.035, 0.026), "#fff4c9", gloss=True, seg=10)


def wheel_stand():
    """돌림판을 받치는 틀. 판의 가운데는 높이 1.42, 앞으로 0.08이다. 위쪽 간판에 전구 세 개를 끼운다."""
    box((0, 0.12, 0.12), (1.5, 0.72, 0.24), "#ff9db8", 0.08, seg=4)
    box((0, 0.12, 0.26), (1.36, 0.6, 0.08), WHITE, 0.035)
    for x in (-1, 1):
        tube([(x * 0.62, 0.2, 0.2), (x * 0.36, 0.2, 1.3), (x * 0.42, 0.2, 2.5)], 0.06, "#c6b2ff")
    cyl((0, 0.12, 1.42), 0.07, 0.3, WHITE, rot=(90, 0, 0))
    box((0, 0.12, 2.6), (1.26, 0.24, 0.36), "#ff8fae", 0.11, seg=4)
    box((0, 0.0, 2.6), (1.1, 0.05, 0.24), WHITE, 0.024)
    for x in (-1, 0, 1):
        ring((x * 0.34, -0.035, 2.6), 0.098, 0.02, "#ffd04f", rot=(90, 0, 0), gloss=True)
    prism(heart_outline(0.13), 0.09, "#ffd04f", pos=(0, 0.1, 2.86), bevel=0.03, gloss=True)
    ball((0, -0.2, 1.42), (0.19, 0.1, 0.19), "#ffd04f", gloss=True, seg=26)
    face((0, -0.2, 1.42), (0.19, 0.1, 0.19), spread=0.07, height=0.02, eye=0.02, mouth="smile", mouth_drop=0.045)


def wheel_pointer():
    """칸을 가리키는 바늘. 원점에 매달려 못에 부딪힐 때마다 까딱인다."""
    prism([(-0.085, 0.03), (0.085, 0.03), (0.0, -0.27)], 0.07, "#ff5f86", bevel=0.022, gloss=True)
    ball((0, -0.03, 0), (0.05, 0.04, 0.05), WHITE, gloss=True, seg=12)


def prize_wheel():
    """아이콘에 쓰는 돌림판 전체."""
    wheel_disc()
    ball((0, -0.08, 0), (0.19, 0.1, 0.19), "#ffd04f", gloss=True, seg=26)
    face((0, -0.08, 0), (0.19, 0.1, 0.19), spread=0.07, height=0.02, eye=0.02, mouth="smile", mouth_drop=0.045)
    prism([(-0.17, 1.12), (0.17, 1.12), (0.0, 0.7)], 0.12, "#ff5f86", pos=(0, -0.12, 0), bevel=0.03, gloss=True)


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
    box((0.82, 0.1, 1.13), (0.5, 0.42, 0.28), "#b9e3d0", 0.07)
    box((0.82, 0.22, 1.38), (0.42, 0.06, 0.26), "#5a5674", 0.03, rot=(-14, 0, 0), gloss=True)
    for i in range(6):
        box((0.7 + (i % 3) * 0.11, -0.05 + (i // 3) * 0.1, 1.28), (0.08, 0.07, 0.03), WHITE, 0.01)


def drawer():
    """서랍장. 4열 3행 칸이 앞으로 열려 있다. 칸 안쪽은 0.62 x 0.62."""
    wood, light = "#e8bd8f", "#f7ddb9"
    box((0, 0.27, 1.32), (3.0, 0.06, 2.3), light, 0.02)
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
    claw_cabinet, pusher_cabinet, clip_cabinet, gun_cabinet, yut_cabinet, hoop_cabinet, atm, exchanger, counter, drawer, star, crown_silver, crown_gold, contest_bell,
    wheel_disc, wheel_stand, wheel_pointer,
    claw_hub, claw_hub_sad, claw_hub_glad, claw_collar, claw_finger, claw_trolley, rod, rod_carriage, pin_half, pin_spring,
    pin_arrow, gun, cork, joystick, clerk_stool, clerk_cap,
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
