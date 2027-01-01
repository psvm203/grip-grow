"""신발과 가방, 서랍장 꾸미기 소품, 가게별 장식, 거북이 직원과 수레를 만든다.

blender --background --factory-startup --python tools/blender/make_props.py [-- 확인용.png]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib
from lib import *  # noqa: F403
from faces import *  # noqa: F403
import make_dolls as D
from clay import Clay, shade

WHITE = "#fffaf6"
METAL = "#dfe4f2"


# ---------------------------------------------------------------- 신발과 가방 (몸은 make_looks.py에서 만든다)
# 신발은 다리(skin_leg)와 같은 원점을 쓴다. 발바닥은 z = -0.28이고 밑창은 -0.3까지 내려온다.
def _shoe(color, sole=WHITE, toe=None, collar=-0.155, sole_high=0.034):
    """앞코가 둥글고 도톰한 신발. collar는 발목을 감싼 높이다."""
    shoe = Clay(color, 0.012, 0.0115)
    shoe.egg((0, -0.026, -0.222), (0.103, 0.138, 0.07), power=2.4, trim=lambda p: -0.285 - p[:, 2], edge=0.012)
    shoe.limb([(0, 0.022, -0.21), (0, 0.016, collar + 0.03)], [0.098, 0.093], trim=lambda p: p[:, 2] - collar, edge=0.022, blend=0.02)
    shoe.egg((0, -0.034, -0.302 + sole_high), (0.117, 0.158, sole_high), sole, blend=0.003, power=3.4)
    # 발을 넣는 곳
    shoe.egg((0, 0.018, collar + 0.002), (0.074, 0.078, 0.012), "#8a7f98", blend=0.002)
    if toe:
        shoe.egg((0, -0.118, -0.24), (0.092, 0.077, 0.052), toe, blend=0.003, power=2.3)
    return shoe


def _laces(shoe, color, count=2):
    # 신발의 혀와 그 위를 가로지르는 끈
    for i in range(count):
        y, z = -0.112 + i * 0.034, -0.158 + i * 0.012
        shoe.limb([(-0.066, y + 0.02, z - 0.016), (0, y - 0.004, z), (0.066, y + 0.02, z - 0.016)], 0.0145, color, blend=0.002)


def _sneaker(color, tongue, lace, collar=-0.15):
    shoe = _shoe(color, toe="#fffdf8", collar=collar)
    shoe.limb([(0, -0.088, -0.19), (0, -0.064, collar - 0.006)], [0.056, 0.052], tongue, flat=(1, 0.5, 1), blend=0.003)
    _laces(shoe, lace)
    for side in (-1, 1):
        shoe.egg((side * 0.099, 0.018, -0.205), (0.012, 0.03, 0.03), tongue, blend=0.002)
    shoe.build()
    shade(lib._parts, reach=0.07, power=0.7, floor=False)


def shoe_1():
    """발등만 덮는 슬리퍼"""
    shoe = Clay("#ffc27a", 0.006, 0.0115)
    shoe.egg((0, -0.034, -0.286), (0.112, 0.152, 0.018), power=3.0)
    shoe.egg((0, -0.082, -0.236), (0.104, 0.078, 0.062), "#ff9f6b", power=2.4, trim=lambda p: -0.292 - p[:, 2], edge=0.01)
    shoe.egg((0, -0.112, -0.182), (0.03, 0.022, 0.02), "#fff3dc", blend=0.002)
    shoe.build()
    shade(lib._parts, reach=0.07, power=0.7, floor=False)


def shoe_2():
    """청록색 하이톱 운동화"""
    _sneaker("#55cdbd", "#7fe0d2", "#ff8fa6")


def shoe_3():
    """바퀴가 네 개 달린 스케이트"""
    shoe = _shoe("#9fd0ff", "#5a7fb8", "#fffdf8", sole_high=0.022)
    _laces(shoe, "#ffd35c")
    shoe.build()
    for y in (-0.125, 0.06):
        for x in (-0.07, 0.07):
            cyl((x, y, -0.312), 0.036, 0.046, "#ffd35c", rot=(0, 90, 0), bevel=0.012, gloss=True, seg=18)
    shade(lib._parts, reach=0.07, power=0.7, floor=False)


def shoe_4():
    _sneaker("#7fb4f0", "#a9d0ff", "#ffd35c")


def shoe_5():
    """밑창에 분사구가 달린 제트부츠"""
    shoe = _shoe("#fbf8ff", "#b7a2f5", "#b7a2f5", collar=-0.142)
    shoe.limb([(-0.09, -0.02, -0.158), (0, -0.085, -0.158), (0.09, -0.02, -0.158), (0.07, 0.08, -0.158), (-0.07, 0.08, -0.158), (-0.09, -0.02, -0.158)], 0.017, "#ff9fbd", blend=0.002)
    shoe.build()
    cyl((0, 0.0, -0.305), 0.06, 0.05, "#6b6478", top=0.045, bevel=0.01, seg=18)
    for side in (-1, 1):
        prism([(0, 0), (0.13, 0.09), (0.105, 0.015), (0.045, -0.05)], 0.024, "#ff9fbd", pos=(side * 0.098, 0.05, -0.2), rot=(0, 0, 40 * side), scale=(side, 1, 1), bevel=0.008)
    shade(lib._parts, reach=0.07, power=0.7, floor=False)


def kickboard():
    box((0, 0.02, 0.1), (0.22, 0.78, 0.05), "#8fe0b8", 0.022)
    for y in (-0.36, 0.38):
        cyl((0, y, 0.07), 0.07, 0.05, "#5a5674", rot=(0, 90, 0), bevel=0.015, seg=16)
    tube([(0, -0.34, 0.12), (0, -0.27, 0.56)], 0.022, METAL, gloss=True)
    tube([(-0.25, -0.265, 0.57), (0.25, -0.265, 0.57)], 0.026, "#ff9f8a")


# 가방은 등 가운데(몸통 뒤쪽 +Y)를 원점으로 한다
def bag_1():
    box((0, 0.1, 0.0), (0.28, 0.17, 0.32), "#e3bb8a", 0.03)
    for y in (0.05, 0.15):
        arc((0, y, 0.16), 0.07, 0.01, "#b98a58", 0, 180)
    prism(heart_outline(0.06), 0.01, "#ff9fbd", pos=(0, 0.19, 0.0), bevel=0.003)


def bag_2():
    box((0, 0.1, 0.0), (0.36, 0.13, 0.36), "#fdf3dd", 0.05)
    for y in (0.06, 0.14):
        arc((0, y, 0.17), 0.11, 0.015, "#cfe8b8", 0, 180)
    ball((0, 0.17, 0.0), (0.09, 0.01, 0.09), "#a5dc92", seg=12)


def bag_3():
    box((0, 0.13, 0.02), (0.42, 0.24, 0.44), "#ff9f9f", 0.1, seg=4)
    box((0, 0.26, -0.05), (0.3, 0.1, 0.2), "#ffc2b8", 0.05)
    box((0, 0.25, 0.14), (0.4, 0.06, 0.05), WHITE, 0.02)
    ball((0, 0.31, 0.0), (0.03, 0.02, 0.03), "#ffd35c", gloss=True, seg=8)


def bag_4():
    box((0, 0.2, -0.02), (0.5, 0.32, 0.66), "#9fc6f7", 0.09, seg=4)
    for x in (-0.13, 0, 0.13):
        box((x, 0.36, -0.02), (0.03, 0.03, 0.5), "#c7defb", 0.012)
    tube([(-0.12, 0.12, 0.3), (-0.12, 0.12, 0.5), (0.12, 0.12, 0.5), (0.12, 0.12, 0.3)], 0.018, METAL, gloss=True)
    for x in (-0.18, 0.18):
        ball((x, 0.2, -0.37), (0.05, 0.05, 0.05), "#5a5674", seg=10)
    prism(star_outline(0.07, 0.035), 0.02, "#ffe28a", pos=(0.08, 0.375, 0.1), bevel=0.005)


def bag_5():
    ball((0, 0.33, 0.02), (0.46, 0.42, 0.44), "#ff7f8f", seg=24)
    ball((0, 0.18, 0.44), (0.17, 0.16, 0.13), "#ff7f8f", rot=(20, 0, 0), seg=14)
    ring((0, 0.2, 0.41), 0.13, 0.04, "#ffe28a", rot=(20, 0, 0))
    ball((0, 0.12, 0.56), (0.2, 0.18, 0.05), WHITE, rot=(20, 0, 0), seg=14)
    for x, z in ((-0.2, 0.1), (0.15, -0.08), (0.02, 0.2), (-0.1, -0.2)):
        prism(star_outline(0.06, 0.03), 0.03, "#ffe9a8", pos=(x, 0.7 - abs(x) * 0.35 - abs(z) * 0.2, z), bevel=0.006)


# ---------------------------------------------------------------- 서랍장: 옷 (인형 높이 1 기준)
def wear_ribbon():
    for side in (-1, 1):
        ball((side * 0.13, 0, 0), (0.13, 0.05, 0.095), WHITE, rot=(0, side * 15, 0), seg=14)
    ball((0, -0.03, 0), (0.05, 0.05, 0.055), WHITE, seg=10)


def wear_scarf():
    ring((0, 0, 0), 0.27, 0.07, WHITE, scale=(1, 0.95, 0.9))
    box((0.13, -0.27, -0.14), (0.14, 0.06, 0.26), WHITE, 0.03, rot=(6, -8, 0))


def wear_cape():
    outline = [(-0.17, 0.2), (0.17, 0.2), (0.4, -0.38), (0.2, -0.43), (0, -0.4), (-0.2, -0.43), (-0.4, -0.38)]
    prism(outline, 0.05, WHITE, pos=(0, 0.3, -0.02), rot=(-12, 0, 0), bevel=0.02, all_edges=True)
    ring((0, 0.02, 0.17), 0.25, 0.035, WHITE)


def wear_tutu():
    for i in range(14):
        a = i / 14 * math.tau
        ball((math.cos(a) * 0.32, math.sin(a) * 0.3, 0), (0.12, 0.12, 0.05), WHITE, rot=(0, 0, math.degrees(a)), seg=10)
    ring((0, 0, 0.03), 0.26, 0.04, WHITE)


def wear_crown():
    cyl((0, 0, 0), 0.15, 0.09, "#ffd35c", top=0.17, bevel=0.012, gloss=True)
    for i in range(6):
        a = i / 6 * math.tau
        cyl((math.cos(a) * 0.15, math.sin(a) * 0.15, 0.09), 0.045, 0.12, "#ffd35c", top=0.005, gloss=True, seg=8)
        ball((math.cos(a) * 0.155, math.sin(a) * 0.155, 0.155), (0.022,) * 3, WHITE, gloss=True, seg=8)


def wear_party_hat():
    cyl((0, 0, 0.14), 0.16, 0.32, WHITE, top=0.015, bevel=0.008)
    ball((0, 0, 0.32), (0.055,) * 3, "#ffe28a", seg=10)
    for i in range(5):
        a = i * 1.9
        r = 0.13 - i * 0.024
        ball((math.cos(a) * r, math.sin(a) * r, 0.04 + i * 0.052), (0.022,) * 3, ("#ff9fbd", "#9fd3ff", "#ffe28a")[i % 3], seg=8)


def wear_glasses():
    for side in (-1, 1):
        ring((side * 0.14, 0, 0), 0.1, 0.018, WHITE, rot=(90, 0, 0), gloss=True, sides=6)
    tube([(-0.045, -0.01, 0.02), (0.045, -0.01, 0.02)], 0.014, WHITE, gloss=True, sides=6)


# ---------------------------------------------------------------- 서랍장: 소품
def prop_flower():
    cyl((0, 0, 0.12), 0.1, 0.22, "#ffb59a", top=0.13, bevel=0.02)
    tube([(0, 0, 0.2), (0.01, 0, 0.42)], 0.016, "#8ed694", sides=6)
    for i in range(6):
        a = i / 6 * math.tau
        ball((0.01 + math.cos(a) * 0.075, -0.02, 0.47 + math.sin(a) * 0.075), (0.055, 0.025, 0.055), "#ff9fc4", seg=8)
    ball((0.01, -0.035, 0.47), (0.045, 0.03, 0.045), "#ffe28a", seg=10)
    ball((0.08, 0, 0.3), (0.07, 0.02, 0.035), "#8ed694", rot=(0, -30, 0), seg=8)


def prop_balloon():
    ball((0, 0, 0.72), (0.17, 0.17, 0.2), "#ff9fbd", gloss=True, seg=18)
    cyl((0, 0, 0.51), 0.025, 0.035, "#ff9fbd", top=0.008, seg=8)
    tube([(0, 0, 0.5), (0.03, 0, 0.35), (-0.02, 0, 0.2), (0, 0, 0.03)], 0.007, WHITE, sides=5)
    box((0, 0, 0.03), (0.12, 0.12, 0.06), "#9fd3ff", 0.02)


def prop_books():
    for i, c in enumerate(("#ff9f9f", "#9fd3ff", "#ffe28a", "#b7e8b0")):
        box((0.01 * (-1) ** i, 0, 0.04 + i * 0.075), (0.3, 0.22, 0.07), c, 0.015, rot=(0, 0, i * 9 - 12))
        box((0.01 * (-1) ** i, -0.008, 0.04 + i * 0.075), (0.285, 0.215, 0.045), WHITE, 0.005, rot=(0, 0, i * 9 - 12))


def prop_teacup():
    cyl((0, 0, 0.02), 0.17, 0.03, WHITE, top=0.19, bevel=0.01)
    cyl((0, 0, 0.11), 0.08, 0.15, "#bfe3ff", top=0.13, bevel=0.02)
    cyl((0, 0, 0.18), 0.11, 0.015, "#c98d5b", gloss=True)
    ring((0.14, 0, 0.11), 0.045, 0.014, "#bfe3ff", rot=(90, 0, 0), sides=6, seg=14)
    for x in (-0.03, 0.04):
        tube([(x, 0, 0.23), (x + 0.02, 0, 0.29), (x - 0.01, 0, 0.35)], 0.009, WHITE, sides=5)


def prop_lamp():
    cyl((0, 0, 0.03), 0.11, 0.05, "#e8bd8f", bevel=0.015)
    tube([(0, 0, 0.05), (0, 0, 0.35)], 0.018, "#e8bd8f", sides=8)
    cyl((0, 0, 0.44), 0.17, 0.22, "#ffe9a8", top=0.09, bevel=0.015)


def prop_star():
    tube([(0, 0, 0.0), (0, 0, 0.3)], 0.013, METAL, gloss=True, sides=6)
    cyl((0, 0, 0.02), 0.08, 0.04, "#b7a2f5", bevel=0.012)
    prism(star_outline(0.17, 0.09), 0.08, "#ffe066", pos=(0, 0, 0.42), bevel=0.03, gloss=True)


def prop_gift():
    box((0, 0, 0.13), (0.27, 0.27, 0.25), "#9fd3ff", 0.03)
    box((0, 0, 0.13), (0.06, 0.28, 0.26), "#ff9fbd", 0.012)
    box((0, 0, 0.13), (0.28, 0.06, 0.26), "#ff9fbd", 0.012)
    for side in (-1, 1):
        ball((side * 0.06, 0, 0.29), (0.07, 0.035, 0.045), "#ff9fbd", rot=(0, side * -25, 0), seg=10)


# ---------------------------------------------------------------- 가게 장식
def lamp_post():
    cyl((0, 0, 0.08), 0.16, 0.16, "#8f88a8", top=0.11, bevel=0.03)
    cyl((0, 0, 1.4), 0.05, 2.6, "#8f88a8", bevel=0.01, seg=12)
    tube([(0, 0, 2.65), (0, -0.1, 2.85), (0, -0.4, 2.9)], 0.045, "#8f88a8")
    cyl((0, -0.45, 2.8), 0.2, 0.16, "#8f88a8", top=0.07, bevel=0.02)
    ball((0, -0.45, 2.71), (0.13, 0.13, 0.09), "#fff2b8", gloss=True, seg=14)


def trash_cans():
    for x, c in ((-0.32, "#a5cfc0"), (0.36, "#c5b9dd")):
        cyl((x, 0, 0.38), 0.24, 0.74, c, top=0.28, bevel=0.03)
        cyl((x, 0, 0.78), 0.31, 0.07, c, bevel=0.025)
        ring((x, 0, 0.84), 0.06, 0.017, "#8f88a8", rot=(90, 0, 0), sides=6, seg=14)
    ball((0.0, -0.32, 0.17), (0.24, 0.2, 0.18), "#8a85a5", seg=14)
    cyl((0.0, -0.32, 0.37), 0.03, 0.08, "#8a85a5", top=0.07, seg=8)


def crates():
    for x, y, z, r, c in ((-0.4, 0, 0.3, 6, "#e8bd8f"), (0.35, 0.05, 0.3, -8, "#dcae7e"), (0.0, 0, 0.87, 14, "#f0cba0")):
        box((x, y, z), (0.6, 0.55, 0.56), c, 0.04, rot=(0, 0, r))
        box((x, y - 0.02, z), (0.64, 0.56, 0.1), "#c99a6a", 0.02, rot=(0, 0, r))


def vending():
    box((0, 0, 1.0), (1.05, 0.8, 2.0), "#ff9f9f", 0.12, seg=4)
    box((-0.12, -0.38, 1.25), (0.68, 0.08, 1.1), "#fdf8ff", 0.04)
    for r in range(3):
        for c in range(4):
            cyl((-0.37 + c * 0.165, -0.42, 0.93 + r * 0.36), 0.055, 0.2, ("#9fd3ff", "#ffe28a", "#b7e8b0", "#ffb3d1")[(r + c) % 4], bevel=0.015, gloss=True, seg=12)
    box((0.38, -0.39, 1.3), (0.16, 0.06, 0.5), "#5a5674", 0.02)
    box((0, -0.39, 0.35), (0.7, 0.06, 0.24), "#5a5674", 0.03)


def gumball():
    cyl((0, 0, 0.35), 0.26, 0.7, "#ff8f9f", top=0.2, bevel=0.05)
    ball((0, 0, 1.02), (0.38, 0.38, 0.38), "#e9f6ff", gloss=True, seg=22)
    colors = ("#ff9f9f", "#ffe28a", "#9fd3ff", "#b7e8b0", "#c9b3ff")
    rng = random.Random(3)
    for i in range(40):
        a, z = rng.random() * math.tau, rng.uniform(-0.7, 0.35)
        r = math.sqrt(1 - z * z) * 0.36
        ball((math.cos(a) * r, math.sin(a) * r, 1.02 + z * 0.36), (0.075,) * 3, colors[i % 5], gloss=True, seg=8)
    cyl((0, 0, 1.42), 0.2, 0.14, "#ff8f9f", top=0.1, bevel=0.03)
    box((0, -0.24, 0.42), (0.18, 0.08, 0.18), METAL, 0.03, gloss=True)


def arcade():
    outline = [(-0.45, 0), (0.45, 0), (0.45, 1.9), (0.1, 2.0), (-0.35, 1.85), (-0.3, 1.65), (-0.12, 1.15), (-0.45, 0.95)]
    for x in (-0.42, 0.42):
        prism(outline, 0.08, "#8f7bd6", pos=(x, 0, 0), rot=(0, 0, 90), bevel=0.03)
    box((0, 0.1, 0.5), (0.8, 0.66, 1.0), "#b7a2f5", 0.05)
    box((0, 0.2, 1.4), (0.8, 0.45, 1.0), "#b7a2f5", 0.05)
    box((0, -0.06, 1.42), (0.68, 0.06, 0.5), "#43405f", 0.03, rot=(-18, 0, 0), gloss=True)
    for x, z, c in ((-0.15, 1.5, "#ffe28a"), (0.1, 1.4, "#ff9fbd"), (0.0, 1.32, "#a8fff0"), (0.2, 1.53, "#ffffff")):
        box((x, -0.115 + (z - 1.42) * 0.32, z), (0.07, 0.03, 0.07), c, 0.01, rot=(-18, 0, 0), gloss=True)
    box((0, -0.28, 0.98), (0.8, 0.34, 0.08), "#ffd6e6", 0.03, rot=(10, 0, 0))
    ball((-0.2, -0.3, 1.13), (0.05,) * 3, "#ff7f8f", gloss=True, seg=10)
    tube([(-0.2, -0.3, 1.0), (-0.2, -0.3, 1.1)], 0.014, METAL, sides=6)
    for i in range(3):
        ball((0.05 + i * 0.11, -0.3, 1.03), (0.038, 0.038, 0.025), ("#ffe28a", "#9fd3ff", "#b7e8b0")[i], gloss=True, seg=8)
    box((0, -0.25, 1.86), (0.76, 0.1, 0.22), "#ffe28a", 0.04, rot=(12, 0, 0), gloss=True)


def dance_machine():
    box((0, -0.3, 0.1), (1.9, 1.3, 0.2), "#6f68a8", 0.05)
    for i, (x, y) in enumerate(((-0.75, -0.3), (-0.45, -0.6), (-0.45, 0.0), (-0.15, -0.3), (0.15, -0.3), (0.45, -0.6), (0.45, 0.0), (0.75, -0.3))):
        box((x, y, 0.2), (0.26, 0.26, 0.05), ("#ff9fbd", "#9fe8ff", "#ffe28a", "#b7f0b4")[i % 4], 0.03, gloss=True)
    box((0, 0.55, 1.1), (1.9, 0.4, 2.2), "#8f7bd6", 0.12, seg=4)
    box((0, 0.34, 1.45), (1.2, 0.06, 0.75), "#43405f", 0.04, gloss=True)
    for x in (-0.78, 0.78):
        cyl((x, 0.34, 1.0), 0.17, 0.06, "#5a5674", rot=(90, 0, 0), bevel=0.02)
        cyl((x, 0.32, 1.0), 0.08, 0.06, "#ffd6e6", rot=(90, 0, 0), bevel=0.02)
        cyl((x, 0.34, 1.7), 0.12, 0.06, "#ffe28a", rot=(90, 0, 0), bevel=0.02, gloss=True)
    for i, h in enumerate((0.2, 0.4, 0.3, 0.5, 0.25, 0.42)):
        box((-0.42 + i * 0.17, 0.3, 1.15 + h / 2), (0.11, 0.03, h), ("#ff9fbd", "#9fe8ff", "#ffe28a")[i % 3], 0.012, gloss=True)


def mannequin():
    cyl((0, 0, 0.04), 0.3, 0.07, "#e8e2f5", bevel=0.02)
    cyl((0, 0, 0.45), 0.03, 0.8, METAL, gloss=True, seg=10)
    cyl((0, 0, 0.85), 0.34, 0.5, "#ffb3cb", top=0.16, bevel=0.03)
    ball((0, 0, 1.18), (0.2, 0.15, 0.24), "#ffd1e0", seg=18)
    ball((0, 0, 1.45), (0.06, 0.06, 0.1), "#fff0e4", seg=10)
    ball((0, 0, 1.66), (0.15, 0.15, 0.18), "#fff0e4", seg=16)
    ball((0, 0, 1.78), (0.26, 0.26, 0.05), "#ffe28a", rot=(-10, 0, 0), seg=16)
    ball((0, 0.01, 1.84), (0.16, 0.16, 0.1), "#ffe28a", seg=14)


def planter():
    box((0, 0, 0.22), (1.5, 0.55, 0.44), WHITE, 0.1, seg=4)
    for i in range(7):
        ball((-0.55 + i * 0.185, 0.03 * (-1) ** i, 0.55 + 0.06 * (i % 2)), (0.2, 0.22, 0.2), ("#a5dc92", "#8fd09a")[i % 2], seg=12)
    for i in range(6):
        ball((-0.5 + i * 0.2, -0.16, 0.66 + 0.05 * (i % 2)), (0.05,) * 3, ("#ff9fc4", "#fff2a8")[i % 2], seg=8)


def fountain():
    cyl((0, 0, 0.22), 1.5, 0.44, "#e8e2f5", bevel=0.09, seg=36)
    cyl((0, 0, 0.42), 1.3, 0.08, "#a8e0ff", bevel=0.02, seg=36, gloss=True)
    cyl((0, 0, 0.8), 0.2, 0.9, "#e8e2f5", top=0.13, bevel=0.03)
    cyl((0, 0, 1.25), 0.3, 0.16, "#e8e2f5", top=0.7, bevel=0.04, seg=28)
    cyl((0, 0, 1.31), 0.62, 0.06, "#a8e0ff", bevel=0.01, seg=28, gloss=True)
    ball((0, 0, 1.55), (0.16, 0.16, 0.24), "#d5f1ff", gloss=True, seg=14)
    for i in range(8):
        a = i / 8 * math.tau
        tube([(math.cos(a) * r, math.sin(a) * r, z) for r, z in ((0.62, 1.34), (0.8, 1.28), (0.92, 1.0), (0.97, 0.5))], 0.04, "#d5f1ff", gloss=True)


def lake():
    """놀이공원의 호수. 크레딧을 자꾸 던지면 괴물이 나온다(lake_monster)."""
    rx, ry = 2.0, 1.62
    cyl((0, 0, 0.05), 1.0, 0.1, "#8fd08a", bevel=0.04, seg=44)
    for i in range(22):
        a = i / 22 * math.tau
        wide = 0.25 + 0.05 * math.sin(i * 2.7)
        ball((math.cos(a) * rx, math.sin(a) * ry, 0.09), (wide, wide * 0.82, 0.15 + 0.03 * math.sin(i * 4.1)), ("#e8e2f5", "#d9d0ec", "#f3eefa")[i % 3], rot=(0, 0, math.degrees(a)), seg=16)
    disc = [(math.cos(i / 48 * math.tau) * (rx - 0.05), math.sin(i / 48 * math.tau) * (ry - 0.05)) for i in range(48)]
    prism(disc, 0.12, "#8fd8f7", pos=(0, 0, 0.07), rot=(-90, 0, 0), bevel=0.0, gloss=True)
    inner = [(x * 0.72 + 0.08, y * 0.66 - 0.05) for x, y in disc]
    prism(inner, 0.12, "#79c9f2", pos=(0, 0, 0.074), rot=(-90, 0, 0), bevel=0.0, gloss=True)
    # 연잎과 연꽃
    for x, y, size, turn in ((-1.25, 0.55, 0.27, 20), (-1.42, 0.02, 0.18, 150), (1.2, -0.6, 0.25, 230), (1.42, 0.35, 0.2, 60)):
        leaf = [(0, 0)] + [(math.cos(math.radians(turn + 18 + i * 13.5)) * size, math.sin(math.radians(turn + 18 + i * 13.5)) * size) for i in range(25)]
        prism(leaf, 0.03, "#74c77e", pos=(x, y, 0.145), rot=(-90, 0, 0), bevel=0.008)
    for i in range(6):
        a = i / 6 * math.tau
        ball((-1.25 + math.cos(a) * 0.075, 0.55 + math.sin(a) * 0.075, 0.2), (0.07, 0.045, 0.045), "#ffb3cf", rot=(0, -35, math.degrees(a)), seg=12)
    ball((-1.25, 0.55, 0.215), (0.045, 0.045, 0.04), "#ffe08a", seg=12)
    # 부들
    for x, y, tall in ((1.75, 0.95, 0.72), (1.6, 1.08, 0.56), (1.9, 0.78, 0.5), (-1.72, 0.98, 0.62), (-1.88, 0.8, 0.46)):
        tube([(x, y, 0.05), (x + 0.02, y, tall)], 0.018, "#7cc184", sides=6)
        ball((x + 0.02, y, tall), (0.045, 0.045, 0.11), "#c88f63", seg=12)


def lake_monster():
    """호수에 사는 괴물. 무서운 척하지만 볼이 발그레하다. 물의 겉면이 z = 0이다."""
    lilac, belly, fin = "#a68ae8", "#fff0cf", "#ffb45e"
    body = D.dough(lilac)
    body.limb([(0, 0.2, -0.22), (0, 0.17, 0.1), (0, 0.05, 0.42), (0, 0.02, 0.72)], [0.33, 0.26, 0.19, 0.19])
    body.egg((0, 0.62, -0.06), (0.24, 0.26, 0.26))
    body.limb([(0, 0.98, -0.2), (0, 1.1, 0.12), (0, 1.02, 0.3)], [0.13, 0.1, 0.06], blend=0.03)
    for side in (-1, 1):
        body.limb([(side * 0.24, 0.02, -0.02), (side * 0.44, -0.12, 0.02)], [0.09, 0.11], blend=0.015, flat=(1, 1, 0.55))
        body.limb([(side * 0.17, 0.02, 1.16), (side * 0.2, 0.03, 1.3)], [0.05, 0.062], fin, blend=0.006)
        body.egg((side * 0.44, 0.06, 0.92), (0.13, 0.04, 0.1), fin, rot=(0, side * 24, side * 20), blend=0.006)
    body.egg((0, 0, 0.92), (0.4, 0.34, 0.3), taper=-0.06, power=2.4, blend=0.012)
    body.egg((0, -0.25, 0.83), (0.25, 0.17, 0.15), blend=0.03, power=2.3)
    for y, z, size in ((0.33, 0.98, 0.09), (0.27, 0.68, 0.085), (0.28, 0.46, 0.09), (0.42, 0.26, 0.095), (0.62, 0.21, 0.1)):
        body.egg((0, y, z), (0.04, size, size), fin, blend=0.006)
    body.build()
    front = body.face((0, 0, 0))
    for i, (z, wide) in enumerate(((0.52, 0.125), (0.38, 0.145), (0.23, 0.17), (0.07, 0.19))):
        plate(front, 0, z, wide, 0.058, belly, power=3, seg=34, rings=4)
    head = body.face((0, 0, 0.92))
    D.dots(head, 0.235, 0.075, 0.056)
    for side in (-1, 1):
        patch(head, side * 0.055, -0.03, 0.014, 0.018, "#6d53b5", lift=0.004, seg=16, rings=2)
    lips(head, -0.13, 0.085, "smile")
    fang(head, -0.045, -0.15, 0.03)
    fang(head, 0.045, -0.15, 0.03)
    blush(head, 0.31, -0.03, 0.06, "#ff8fb4")


def ferris_wheel():
    for y in (-0.5, 0.5):
        for side in (-1, 1):
            tube([(side * 1.7, y, 0), (0, y, 3.7)], 0.1, "#ffd6e6")
    for y in (-0.28, 0.28):
        ring((0, y, 3.7), 2.9, 0.07, "#9fd3ff", rot=(90, 0, 0), seg=48)
        ring((0, y, 3.7), 1.6, 0.045, WHITE, rot=(90, 0, 0), seg=36, sides=6)
    cyl((0, 0, 3.7), 0.3, 1.3, "#ffe28a", rot=(90, 0, 0), bevel=0.06)
    colors = ("#ff9f9f", "#ffcf9a", "#ffe99a", "#b7e8b0", "#9fd3ff", "#c9b3ff", "#ffb3d9", "#a8fff0")
    for i in range(8):
        a = i / 8 * math.tau + 0.2
        x, z = math.cos(a) * 2.9, 3.7 + math.sin(a) * 2.9
        for y in (-0.28, 0.28):
            tube([(0, y, 3.7), (x, y, z)], 0.035, WHITE, sides=6)
        ball((x, 0, z - 0.5), (0.4, 0.36, 0.3), colors[i], seg=16)
        cyl((x, 0, z - 0.18), 0.42, 0.18, WHITE, top=0.12, bevel=0.03)


def carousel():
    cyl((0, 0, 0.15), 2.0, 0.3, "#ffb3cb", bevel=0.08, seg=36)
    cyl((0, 0, 1.5), 0.32, 2.5, WHITE, bevel=0.03)
    for i in range(12):
        a = (i + 0.5) / 12 * math.tau
        color = ("#ff9fbd", WHITE)[i % 2]
        prism([(-0.55, 0), (0.55, 0), (0, 2.12)], 0.05, color, pos=(math.cos(a) * 2.02, math.sin(a) * 2.02, 2.7),
              rot=(-62, 0, math.degrees(a) + 90), bevel=0.012)
        ball((math.cos(a) * 2.03, math.sin(a) * 2.03, 2.66), (0.28, 0.28, 0.16), color, seg=10)
    ball((0, 0, 3.72), (0.17,) * 3, "#ffd35c", gloss=True, seg=12)
    for i in range(6):
        a = i / 6 * math.tau
        x, y, z = math.cos(a) * 1.45, math.sin(a) * 1.45, 1.05 + 0.2 * (i % 2)
        cyl((x, y, 1.5), 0.035, 2.4, "#ffe28a", gloss=True, seg=8)
        color = ("#fdf6ff", "#cfe6ff", "#ffe3ea")[i % 3]
        turn = math.degrees(a)
        dx, dy = -math.sin(a), math.cos(a)
        ball((x, y, z), (0.18, 0.34, 0.2), color, rot=(0, 0, turn), seg=14)
        tube([(x + dx * 0.24, y + dy * 0.24, z + 0.08), (x + dx * 0.36, y + dy * 0.36, z + 0.36)], 0.09, color)
        ball((x + dx * 0.43, y + dy * 0.43, z + 0.42), (0.09, 0.17, 0.1), color, rot=(-20, 0, turn), seg=10)
        for sx, sy in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
            px, py = x + dx * 0.2 * sx + math.cos(a) * 0.1 * sy, y + dy * 0.2 * sx + math.sin(a) * 0.1 * sy
            tube([(px, py, z - 0.1), (px + dx * 0.05, py + dy * 0.05, z - 0.35)], 0.045, color, sides=6)
        ball((x, y, z + 0.17), (0.13, 0.15, 0.06), "#ff9f8a", rot=(0, 0, turn), seg=10)


def balloon_cart():
    box((0, 0, 0.55), (1.0, 0.6, 0.5), "#ffe28a", 0.08)
    for x in (-0.32, 0.32):
        cyl((x, -0.33, 0.26), 0.25, 0.07, "#ff9f8a", rot=(90, 0, 0), bevel=0.02)
        cyl((x, 0.33, 0.26), 0.25, 0.07, "#ff9f8a", rot=(90, 0, 0), bevel=0.02)
    colors = ("#ff9fbd", "#9fd3ff", "#ffe99a", "#b7e8b0", "#c9b3ff", "#ffcf9a")
    for i in range(9):
        a = i / 9 * math.tau
        r = 0.42 if i % 2 else 0.2
        x, y, z = math.cos(a) * r, math.sin(a) * r * 0.8, 2.0 + 0.3 * (i % 3)
        ball((x, y, z), (0.19, 0.19, 0.23), colors[i % 6], gloss=True, seg=14)
        tube([(x, y, z - 0.23), (0, 0, 0.8)], 0.006, WHITE, sides=4)


def rocket():
    cyl((0, 0, 1.5), 0.55, 2.0, "#fdf8ff", top=0.62, bevel=0.05, seg=28)
    ball((0, 0, 2.5), (0.62, 0.62, 1.1), "#fdf8ff", seg=24)
    ball((0, 0, 3.08), (0.44, 0.44, 0.62), "#ff9f9f", seg=20)
    ring((0, 0, 1.75), 0.6, 0.05, "#ffe28a")
    cyl((0, -0.58, 2.25), 0.26, 0.12, "#ffe28a", rot=(90, 0, 0), bevel=0.03)
    cyl((0, -0.63, 2.25), 0.19, 0.08, "#9fe0ff", rot=(90, 0, 0), bevel=0.02, gloss=True)
    cyl((0, 0, 0.42), 0.42, 0.3, "#8f88a8", top=0.32, bevel=0.03)
    for i in range(4):
        prism([(0.45, 0.9), (0.45, 0.1), (1.05, -0.35), (1.0, 0.15)], 0.1, "#ff9f9f", pos=(0, 0, 0.55), rot=(0, 0, 45 + i * 90), bevel=0.035)


def planet_ring():
    ball((0, 0, 0), (1, 1, 1), "#ffcfa8", seg=32)
    for z, r in ((0.35, 0.94), (-0.1, 1.0), (-0.5, 0.87)):
        ring((0, 0, z), r * 0.985, 0.06, "#ffb59a", scale=(1, 1, 1), seg=36, sides=6)
    ring((0, 0, 0), 1.6, 0.16, "#d8c4ff", rot=(18, 12, 0), scale=(1, 1, 0.12), seg=48)
    ring((0, 0, 0), 1.95, 0.08, "#fff0b8", rot=(18, 12, 0), scale=(1, 1, 0.12), seg=48)


def planet_moon():
    ball((0, 0, 0), (1, 1, 1), "#cfe0ff", seg=30)
    rng = random.Random(7)
    for i in range(12):
        a, z = rng.random() * math.tau, rng.uniform(-0.8, 0.8)
        r = math.sqrt(1 - z * z)
        ball((math.cos(a) * r, math.sin(a) * r, z), (0.05 + rng.random() * 0.16,) * 3, "#b3c8f2", seg=10)


def moon_rock():
    for x, y, r, c in ((0, 0, 0.5, "#c9c2ea"), (0.55, 0.1, 0.32, "#b9b0e0"), (-0.42, 0.2, 0.27, "#d8d2f5")):
        ball((x, y, r * 0.55), (r, r * 0.9, r * 0.75), c, seg=12)
    for x, h, c in ((0.15, 0.9, "#a8fff0"), (0.32, 0.6, "#ffb3e6"), (-0.05, 0.55, "#c9b3ff")):
        cyl((x, -0.25, h / 2 + 0.1), 0.09, h * 0.7, c, rot=(8, x * 40, 0), seg=6, gloss=True)
        cyl((x + x * 0.25, -0.25 - h * 0.05, h * 0.98), 0.09, h * 0.28, c, rot=(8, x * 40, 0), top=0.005, seg=6, gloss=True)


def bench():
    for i in range(3):
        box((0, -0.12 + i * 0.16, 0.48), (1.6, 0.13, 0.06), "#f0cba0", 0.025)
    for i in range(2):
        box((0, 0.3, 0.72 + i * 0.18), (1.6, 0.05, 0.13), "#f0cba0", 0.022, rot=(-8, 0, 0))
    for x in (-0.62, 0.62):
        box((x, 0.04, 0.22), (0.08, 0.5, 0.44), "#a99fc4", 0.03)
        box((x, 0.32, 0.65), (0.08, 0.07, 0.6), "#a99fc4", 0.03, rot=(-8, 0, 0))


# ---------------------------------------------------------------- 수족관
def _fish(x, y, z, size, color, turn=0.0, fin="#fff2b8"):
    """옆을 보고 헤엄치는 작은 물고기. turn은 바라보는 쪽(도)이다."""
    a = math.radians(turn)
    dx, dy = math.cos(a), math.sin(a)
    ball((x, y, z), (0.16 * size, 0.07 * size, 0.12 * size), color, rot=(0, 0, turn), seg=14)
    prism([(0.02, 0), (-0.14, 0.12), (-0.1, 0), (-0.14, -0.12)], 0.035 * size, fin, pos=(x - dx * 0.13 * size, y - dy * 0.13 * size, z),
          rot=(0, 0, turn), scale=size, bevel=0.01 * size)
    for side in (-1, 1):
        ball((x + dx * 0.085 * size - dy * side * 0.058 * size, y + dy * 0.085 * size + dx * side * 0.058 * size, z + 0.025 * size), (0.02 * size,) * 3, INK, gloss=True, seg=8)


def fish():
    """벽의 수조를 헤엄치는 물고기. 몸은 희게 두고 게임에서 물들인다."""
    _fish(0, 0, 0, 1.0, "#ffffff", 0.0, "#ffffff")


def fish_tank():
    """둥근 기둥 수조. 겉면을 따라 물고기가 헤엄친다."""
    cyl((0, 0, 0.2), 0.78, 0.4, "#ffd9a8", bevel=0.08, seg=40)
    cyl((0, 0, 1.35), 0.64, 2.0, "#7fd0f2", bevel=0.02, seg=40, gloss=True)
    cyl((0, 0, 2.42), 0.76, 0.26, "#ffd9a8", bevel=0.08, seg=40)
    ring((0, 0, 0.44), 0.66, 0.05, WHITE, seg=40)
    ring((0, 0, 2.28), 0.66, 0.05, WHITE, seg=40)
    colors = ("#ff9f7a", "#ffd45c", "#ff8fb5", "#fff6e8", "#a58ff0")
    for i in range(9):
        a = i * 2.4
        _fish(math.cos(a) * 0.64, math.sin(a) * 0.64, 0.85 + (i * 7 % 9) * 0.14, 1.25, colors[i % 5], math.degrees(a) + 90)
    for i in range(10):
        a = i * 1.9 + 0.5
        r = 0.05 + (i % 3) * 0.015
        ball((math.cos(a) * 0.63, math.sin(a) * 0.63, 0.75 + (i * 5 % 11) * 0.13), (r,) * 3, "#e6f9ff", gloss=True, seg=10)
    for i in range(7):
        a = i / 7 * math.tau
        h = 0.3 + (i % 3) * 0.16
        tube(smooth([(math.cos(a) * 0.64, math.sin(a) * 0.64, 0.45), (math.cos(a + 0.08) * 0.67, math.sin(a + 0.08) * 0.67, 0.45 + h * 0.5), (math.cos(a) * 0.65, math.sin(a) * 0.65, 0.45 + h)]),
             0.05, ("#8edcb0", "#ffab9c", "#b7e88f")[i % 3], taper=lambda t: 1.0 - t * 0.5)


def coral():
    """산호 동산: 나뭇가지 산호, 부채 산호, 불가사리."""
    ball((0, 0, 0.1), (0.85, 0.5, 0.24), "#f6e2c0", seg=20)
    for x, h, c, lean in ((-0.42, 0.95, "#ff9fae", -14), (0.1, 1.2, "#ffb98a", 4), (0.5, 0.8, "#c9aef7", 16)):
        s = math.sin(math.radians(lean))
        tip = (x + s * h, 0, 0.2 + h)
        tube([(x, 0, 0.1), (x + s * h * 0.5, 0.02, 0.2 + h * 0.5), tip], 0.085, c)
        ball(tip, (0.1,) * 3, c, seg=12)
        for k, (side, at) in enumerate(((-1, 0.42), (1, 0.58), (-1, 0.74))):
            z = 0.2 + h * at
            bx = x + s * h * at
            end = (bx + side * 0.24, -0.05 * (-1) ** k, z + 0.24)
            tube(smooth([(bx, 0, z), (bx + side * 0.18, -0.03 * (-1) ** k, z + 0.06), end]), 0.06, c)
            ball(end, (0.075,) * 3, c, seg=10)
    prism(star_outline(0.17, 0.09), 0.09, "#ffd45c", pos=(0.02, -0.44, 0.24), rot=(-50, 0, 10), bevel=0.035)
    for x, y in ((-0.55, -0.3), (0.42, -0.36), (0.62, -0.18)):
        ball((x, y, 0.2), (0.09, 0.08, 0.06), WHITE, seg=10)


def clam():
    """진주를 품은 큰 조개."""
    for top in (False, True):
        for i in range(9):
            a = math.radians(-64 + i * 16)
            wide = 0.62 * (1.0 - 0.12 * abs(i - 4) / 4)
            x, y = math.sin(a) * wide * 0.62, -math.cos(a) * wide * 0.5 + 0.28
            z = 0.24 + (0.36 if top else 0.0)
            ball((x, y, z), (0.13, 0.36, 0.13 if top else 0.15), ("#c9aef7", "#b89af2")[i % 2], rot=(-34 if top else 6, 0, math.degrees(a)), seg=14)
    ball((0, 0.0, 0.33), (0.44, 0.34, 0.08), "#ffdbe8", seg=20)
    ball((0, -0.1, 0.46), (0.15,) * 3, "#fffaf2", gloss=True, seg=18)
    ball((0, 0.42, 0.42), (0.2, 0.12, 0.2), "#b89af2", seg=14)


def submarine():
    """동전을 넣고 타는 노란 잠수함."""
    box((0, 0, 0.12), (1.0, 0.7, 0.24), "#9fc6f7", 0.08)
    cyl((0, 0, 0.36), 0.12, 0.3, METAL, gloss=True, seg=16)
    ball((0, 0, 0.98), (0.92, 0.5, 0.52), "#ffd45c", seg=28)
    ball((0.12, 0, 1.52), (0.32, 0.26, 0.26), "#ffd45c", seg=18)
    tube(smooth([(0.14, 0, 1.6), (0.14, 0, 2.0), (0.3, 0, 2.06)]), 0.055, "#ff9f8a")
    cyl((0.34, 0, 2.06), 0.085, 0.07, "#bfe9ff", rot=(0, 90, 0), bevel=0.02, gloss=True, seg=16)
    for x in (-0.36, 0.06, 0.48):
        cyl((x, -0.44 + abs(x) * 0.1, 1.02), 0.16, 0.12, "#ff9f8a", rot=(90, 0, 0), bevel=0.035)
        cyl((x, -0.5 + abs(x) * 0.1, 1.02), 0.11, 0.05, "#bfe9ff", rot=(90, 0, 0), bevel=0.015, gloss=True)
    for i in range(3):
        ball((-0.98, 0, 0.98), (0.05, 0.09, 0.28), "#ff9f8a", rot=(i * 60, 0, 0), seg=12)
    ball((-1.0, 0, 0.98), (0.09,) * 3, WHITE, gloss=True, seg=12)


def jelly_lamp():
    """천장에서 내려와 떠다니는 해파리 등. 원점은 갓의 가운데다."""
    Skin((0, 0, 0.02), (0.42, 0.42, 0.34), lambda z: math.sqrt(max(0.0, 1 - z * z)) if z > -0.25 else math.sqrt(max(0.0, 1 - z * z)) * (1 + (z + 0.25) * 0.5)).build("#ffc9e6", seg=28)
    for i in range(10):
        a = i / 10 * math.tau
        ball((math.cos(a) * 0.36, math.sin(a) * 0.36, -0.14), (0.12, 0.12, 0.09), "#ffb0d8", seg=12)
    for i in range(6):
        a = i / 6 * math.tau + 0.3
        x, y = math.cos(a) * 0.2, math.sin(a) * 0.2
        tube(smooth([(x, y, -0.15), (x * 1.3, y * 1.3, -0.5), (x * 0.8, y * 0.8, -0.8), (x * 1.3, y * 1.3, -1.1 - 0.12 * (i % 2))]), 0.035, ("#ffe0f1", "#d9c4ff")[i % 2], taper=lambda t: 1.0 - t * 0.6)
    for side in (-1, 1):
        ball((side * 0.12, -0.385, 0.03), (0.026, 0.02, 0.036), INK, gloss=True, seg=10)


# ---------------------------------------------------------------- 과자나라
def lollipop_tree():
    """막대사탕 나무."""
    cyl((0, 0, 1.0), 0.06, 2.0, WHITE, bevel=0.01, seg=14)
    ball((0, 0, 0.04), (0.42, 0.42, 0.12), "#ffd9ea", seg=18)
    cyl((0, 0, 2.3), 0.66, 0.26, "#ff9fc4", rot=(90, 0, 0), bevel=0.11, seg=40, gloss=True)
    spiral = [(math.cos(t * 0.42) * (0.04 + t * 0.0165), 0, math.sin(t * 0.42) * (0.04 + t * 0.0165)) for t in range(34)]
    for side in (-1, 1):
        tube([(x, side * 0.125, 2.3 + z) for x, _, z in spiral], 0.05, WHITE, gloss=True)
    for side in (-1, 1):
        ball((side * 0.13, -0.05, 1.5), (0.14, 0.05, 0.09), "#ffe28a", rot=(0, side * 18, 0), seg=12)
    ball((0, -0.07, 1.5), (0.05,) * 3, "#ffcf5c", seg=10)


def candy_cane():
    """지팡이 사탕 기둥."""
    points = [(0, 0, z * 0.2) for z in range(11)] + [(0, -0.36 + math.cos(math.radians(a)) * 0.36, 2.0 + math.sin(math.radians(a)) * 0.36) for a in range(20, 200, 20)]
    tube(points, 0.13, WHITE, gloss=True, sides=14)
    for i in range(0, len(points) - 1):
        a, b = Vector(points[i]), Vector(points[i + 1])
        way = (b - a).normalized()
        tilt = math.degrees(math.atan2(-way.y, way.z))
        ring(tuple((a + b) / 2), 0.118, 0.034, "#ff8fa8", rot=(tilt + 24, 0, 0), sides=6, seg=20, gloss=True)
    ball((0, 0, 0.05), (0.4, 0.4, 0.13), "#fff1f7", seg=18)


def cupcake():
    """사람 키만 한 컵케이크."""
    cyl((0, 0, 0.38), 0.52, 0.76, "#ffc58f", top=0.72, bevel=0.05, seg=32)
    for i in range(18):
        a = i / 18 * math.tau
        tube([(math.cos(a) * 0.53, math.sin(a) * 0.53, 0.05), (math.cos(a) * 0.71, math.sin(a) * 0.71, 0.72)], 0.045, "#ffb07a", sides=6)
    for z, r, c in ((0.86, 0.74, "#ffd3e6"), (1.1, 0.56, "#ffc2dc"), (1.32, 0.36, "#ffd3e6")):
        ball((0, 0, z), (r, r, 0.2), c, seg=28)
    ball((0, 0, 1.6), (0.17, 0.17, 0.16), "#ff6f86", gloss=True, seg=18)
    tube(smooth([(0, 0, 1.72), (0.03, 0, 1.86), (0.12, 0, 1.94)]), 0.018, "#8fc98a", sides=6)
    rng = random.Random(4)
    for i in range(22):
        a, k = rng.random() * math.tau, i % 3
        r, z = ((0.6, 0.98), (0.42, 1.22), (0.26, 1.44))[k]
        tube([(math.cos(a) * r - 0.03, math.sin(a) * r, z), (math.cos(a) * r + 0.03, math.sin(a) * r, z + 0.02)], 0.022, ("#ffe28a", "#9fd8ff", "#b7e8b0", "#c9b3ff")[i % 4], sides=6)


def donut():
    """땅에 비스듬히 박힌 커다란 도넛."""
    points = [(math.cos(i / 40 * math.tau) * 0.8, 0, 0.72 + math.sin(i / 40 * math.tau) * 0.8) for i in range(40)]
    tube(points, 0.33, "#f3c08a", closed=True, sides=16)
    tube([(x, y - 0.075, z) for x, y, z in points], 0.31, "#ff9fc4", closed=True, sides=16, gloss=True)
    rng = random.Random(9)
    for i in range(26):
        a = rng.uniform(-0.6, math.pi + 0.6)
        r = 0.8 + rng.uniform(-0.17, 0.17)
        x, z = math.cos(a) * r, 0.72 + math.sin(a) * r
        t = rng.random() * math.tau
        y = -0.075 - math.sqrt(max(0.0, 0.31 ** 2 - (r - 0.8) ** 2))
        tube([(x - math.cos(t) * 0.05, y, z - math.sin(t) * 0.05), (x + math.cos(t) * 0.05, y, z + math.sin(t) * 0.05)], 0.026, ("#fff2a8", "#9fd8ff", "#fffaf6", "#b7e8b0")[i % 4], sides=6)


def macarons():
    """쌓아 올린 마카롱."""
    for i, (c, cream, x, y) in enumerate((("#b7e8c4", "#fffaf0", 0.0, 0.0), ("#ffb3cb", "#fff3d0", 0.06, -0.02), ("#c9b7f5", "#fffaf0", -0.05, 0.03))):
        z, r = 0.2 + i * 0.37, 0.56 - i * 0.05
        for side in (-1, 1):
            ball((x, y, z + side * 0.085), (r, r, 0.125), c, seg=28)
            ring((x, y, z + side * 0.05), r * 0.95, 0.035, c, seg=32, sides=6)
        cyl((x, y, z), r * 0.9, 0.1, cream, bevel=0.03, seg=28)


def ice_cream():
    """거꾸로 떨어져 언덕이 된 아이스크림."""
    ball((0, 0, 0.34), (1.0, 0.95, 0.5), "#fff0d6", seg=26)
    for i in range(9):
        a = i / 9 * math.tau
        ball((math.cos(a) * 0.92, math.sin(a) * 0.88, 0.1), (0.24, 0.24, 0.13), "#fff0d6", seg=12)
    ball((0.02, 0, 0.88), (0.72, 0.7, 0.46), "#ffc2dc", seg=24)
    cyl((0.12, 0, 1.75), 0.52, 1.5, "#f3c08a", rot=(0, 9, 0), top=0.04, bevel=0.02, seg=24)
    for k in range(3):
        ring((0.05 + k * 0.05, 0, 1.3 + k * 0.32), 0.44 - k * 0.11, 0.022, "#e0a468", rot=(0, 9, 0), sides=6)


def cookie_house():
    """생강 쿠키로 지은 집. 멀리 세워 둔다."""
    box((0, 0, 0.8), (2.2, 1.8, 1.6), "#dba06a", 0.1)
    for side in (-1, 1):
        box((side * 0.72, 0, 2.02), (1.75, 2.2, 0.2), "#c98a55", 0.09, rot=(0, side * 42, 0))
        box((side * 0.72, 0, 2.13), (1.6, 2.24, 0.12), WHITE, 0.055, rot=(0, side * 42, 0))
    prism([(-1.05, 0), (1.05, 0), (0, 0.98)], 1.7, "#dba06a", pos=(0, 0, 1.55), bevel=0.04)
    box((0, -0.92, 0.5), (0.52, 0.1, 0.95), "#ff9fae", 0.05)
    ball((0.16, -0.99, 0.5), (0.04,) * 3, "#ffe28a", gloss=True, seg=8)
    for side in (-1, 1):
        box((side * 0.7, -0.92, 0.95), (0.42, 0.08, 0.42), "#fff2b8", 0.05, gloss=True)
        arc((side * 0.7, -0.95, 0.93), 0.24, 0.035, WHITE, 0, 180)
    ball((0, -0.9, 1.85), (0.17, 0.08, 0.17), "#ff8fa8", gloss=True, seg=16)
    colors = ("#ff9fc4", "#9fd8ff", "#ffe28a", "#b7e8b0", "#c9b3ff")
    for i in range(9):
        t = -1 + i / 4
        ball((t * 1.12, -1.13, 2.72 - abs(t) * 1.06), (0.1, 0.08, 0.1), colors[i % 5], gloss=True, seg=12)
    cyl((0.62, 0.35, 2.75), 0.17, 0.8, "#ffb3cb", bevel=0.03)
    ball((0.62, 0.35, 3.18), (0.22, 0.22, 0.09), WHITE, seg=14)


# ---------------------------------------------------------------- 거북이 직원
def turtle_clerk():
    """앞을 똑바로 보고 걷는 거북이. 인형 거북이는 몸을 비스듬히 튼 자세라 걷기에 어울리지 않는다."""
    D.made(lambda: D.turtle(0))


def turtle_cart():
    """거북이가 끄는 수레. 원점은 바퀴 축 아래의 바닥이고, 끌채는 앞(-Y)으로 뻗는다."""
    wood, pale, rim = "#eec08f", "#f8d9b4", "#ff9fbd"
    box((0, 0, 0.27), (0.62, 0.78, 0.07), wood, 0.03)
    for side in (-1, 1):
        box((side * 0.31, 0, 0.4), (0.06, 0.8, 0.24), pale, 0.028)
        box((side * 0.31, 0, 0.53), (0.085, 0.84, 0.055), rim, 0.026)
        tube(smooth([(side * 0.26, -0.36, 0.27), (side * 0.27, -0.62, 0.26), (side * 0.25, -0.98, 0.3)]), 0.027, wood)
    for y in (-0.38, 0.38):
        box((0, y, 0.4), (0.62, 0.06, 0.24), pale, 0.028)
        box((0, y, 0.53), (0.7, 0.085, 0.055), rim, 0.026)
    cyl((0, 0, 0.19), 0.03, 0.74, "#a99fc4", rot=(0, 90, 0), seg=12)
    prism(star_outline(0.085, 0.05), 0.03, "#ffd35c", pos=(0, 0.415, 0.4), bevel=0.012, gloss=True)


def cart_wheel():
    """수레바퀴. X축으로 돈다."""
    ring((0, 0, 0), 0.155, 0.036, "#b98ff0", rot=(0, 90, 0), seg=28, sides=10)
    cyl((0, 0, 0), 0.045, 0.075, "#ffd35c", rot=(0, 90, 0), bevel=0.016, gloss=True, seg=16)
    for i in range(3):
        box((0, 0, 0), (0.035, 0.045, 0.3), "#fffaf6", 0.014, rot=(i * 60, 0, 0))


PLAYER = [shoe_1, shoe_2, shoe_3, shoe_4, shoe_5, kickboard,
          bag_1, bag_2, bag_3, bag_4, bag_5]
DECOR = [wear_ribbon, wear_scarf, wear_cape, wear_tutu, wear_crown, wear_party_hat, wear_glasses,
         prop_flower, prop_balloon, prop_books, prop_teacup, prop_lamp, prop_star, prop_gift]
PROPS = [lake, lake_monster, lamp_post, trash_cans, crates, vending, gumball, arcade, dance_machine, mannequin,
         planter, fountain, ferris_wheel, carousel, balloon_cart, rocket, planet_ring, planet_moon, moon_rock, bench,
         fish, fish_tank, coral, clam, submarine, jelly_lamp,
         lollipop_tree, candy_cane, cupcake, donut, macarons, ice_cream, cookie_house,
         turtle_clerk, turtle_cart, cart_wheel]

if __name__ == "__main__":
    reset()
    results = []
    names, sheet = chosen()
    for makers, folder in ((PLAYER, "player"), (DECOR, "decor"), (PROPS, "props")):
        for maker in makers:
            if names and maker.__name__ not in names:
                continue
            maker()
            obj = finish(maker.__name__, folder)
            size = max(obj.dimensions)
            obj.scale = (1.15 / size,) * 3
            results.append(obj)
    if sheet:
        contact_sheet(results, sheet, columns=11, size=(1900, 900))
