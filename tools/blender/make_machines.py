"""기계, 가게 설비, 움직이는 부품을 만든다.

blender --background --factory-startup --python tools/blender/make_machines.py [-- 확인용.png]
내부 공간은 네 기계 모두 X ±1.0, Y(깊이) -0.8 ~ 0.9, Z 0.9 ~ 2.5 이다.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib
from lib import *  # noqa: F403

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
        box((-1.05 + i * 0.3, -1.12, 2.62), (0.3, 0.42, 0.05), color, 0.02, rot=(-28, 0, 0))
        ball((-1.05 + i * 0.3, -1.3, 2.52), (0.15, 0.03, 0.09), color, seg=10)
    prism(star_outline(0.17, 0.085), 0.06, "#ffe28a", pos=(0.2, -0.95, 0.42), bevel=0.02)
    prism(star_outline(0.09, 0.045), 0.06, "#ffe28a", pos=(0.47, -0.95, 0.34), bevel=0.012)


# ---------------------------------------------------------------- 움직이는 부품
def claw_hub(sad=False):
    cyl((0, 0, 0.17), 0.13, 0.2, "#ff9fbd", bevel=0.05)
    cyl((0, 0, 0.05), 0.105, 0.08, METAL, bevel=0.03, gloss=True)
    cyl((0, 0, 0.31), 0.045, 0.1, METAL, bevel=0.015, gloss=True)
    ring((0, 0, 0.17), 0.13, 0.014, WHITE, sides=6)
    if sad:
        _sad_face()
        return
    for side in (-1, 1):
        ball((side * 0.045, -0.125, 0.19), (0.015, 0.01, 0.02), INK, gloss=True, seg=8)
        ball((side * 0.08, -0.108, 0.155), (0.02, 0.01, 0.012), "#ff6f94", seg=8)
    arc((0, -0.13, 0.17), 0.02, 0.004, INK, 205, 335)


def _sad_face():
    """눈을 질끈 감고(> <) 눈물을 흘리는 얼굴."""
    for side in (-1, 1):
        inner, outer = side * 0.03, side * 0.066
        tube([(outer, -0.122, 0.232), (inner, -0.137, 0.214), (outer, -0.122, 0.196)], 0.0055, INK, gloss=True, sides=6)
        ball((side * 0.074, -0.118, 0.158), (0.013, 0.009, 0.019), "#7cc8ff", gloss=True, seg=10)
        ball((side * 0.074, -0.117, 0.177), (0.006, 0.005, 0.011), "#7cc8ff", gloss=True, seg=8)
    ball((0, -0.128, 0.138), (0.024, 0.01, 0.017), "#b8405e", gloss=True, seg=12)


def claw_hub_sad():
    claw_hub(sad=True)


def claw_finger():
    """원점은 허브에 연결되는 관절, -Y로 벌어지고 아래로 오므려진다."""
    points = [(0, 0, 0), (0, -0.12, -0.04), (0, -0.19, -0.13), (0, -0.19, -0.24), (0, -0.12, -0.33), (0, -0.05, -0.37)]
    tube(points, 0.022, METAL, gloss=True, sides=10)
    ball((0, 0, 0), (0.034,) * 3, "#ff9fbd", gloss=True, seg=10)
    ball((0, -0.06, -0.36), (0.05, 0.05, 0.022), "#ff9fbd", rot=(-32, 0, 0), seg=12)


def claw_trolley():
    box((0, 0, 0), (0.34, 0.3, 0.1), "#ff9fbd", 0.04)
    cyl((0, 0, -0.07), 0.07, 0.06, METAL, bevel=0.015, gloss=True)


def magnet():
    points = [(math.cos(a) * 0.11, 0, math.sin(a) * 0.11) for a in (math.radians(180 + i * 18) for i in range(11))]
    points = [(x, y, -z) for x, y, z in points]
    tube([(-0.11, 0, -0.1), *points, (0.11, 0, -0.1)], 0.036, "#ff6f7f", gloss=True, sides=10)
    for side in (-1, 1):
        cyl((side * 0.11, 0, -0.12), 0.039, 0.05, METAL, bevel=0.01, gloss=True, seg=12)


def rod():
    """원점은 봉 머리 앞면. 봉은 +Y(인형 쪽)를 향해 뻗으므로 몸통은 -Y로 이어진다."""
    ball((0, -0.045, 0), (0.09, 0.05, 0.09), "#ff9a76", seg=18)
    cyl((0, -0.08, 0), 0.075, 0.05, WHITE, rot=(90, 0, 0), bevel=0.015)
    cyl((0, -0.75, 0), 0.028, 1.32, METAL, rot=(90, 0, 0), gloss=True, seg=12)
    for i in range(5):
        ring((0, -0.2 - i * 0.22, 0), 0.03, 0.01, "#ff9a76", rot=(90, 0, 0), sides=5, seg=12)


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


def auto_robot():
    """자동 기계 위에서 조종하는 로봇."""
    box((0, 0, 0.16), (0.36, 0.28, 0.26), "#fff4d6", 0.08)
    box((0, 0, 0.47), (0.5, 0.38, 0.34), "#ffe08a", 0.11, seg=4)
    box((0, -0.18, 0.47), (0.38, 0.05, 0.2), "#5a5674", 0.045, gloss=True)
    for side in (-1, 1):
        ball((side * 0.09, -0.21, 0.485), (0.03, 0.01, 0.04), "#a8fff0", gloss=True, seg=10)
        cyl((side * 0.27, 0, 0.47), 0.07, 0.06, "#ff9f8a", rot=(0, 90, 0), bevel=0.015)
        ball((side * 0.24, -0.1, 0.17), (0.06, 0.06, 0.1), "#ffe08a", rot=(-40, side * -20, 0), seg=10)
    arc((0, -0.212, 0.435), 0.03, 0.006, "#a8fff0", 205, 335)
    tube([(0, 0, 0.62), (0, 0, 0.74)], 0.014, METAL, sides=6)
    ball((0, 0, 0.77), (0.045,) * 3, "#ff7f8f", gloss=True, seg=10)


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


def credit():
    """교환기에서 떨어지는 동전. 눕힌 상태가 기준이고 양면에 하트가 있다."""
    cyl((0, 0, 0), 0.07, 0.02, METAL, bevel=0.005, gloss=True, seg=24)
    for side in (-1, 1):
        cyl((0, 0, side * 0.0095), 0.054, 0.004, "#f4f6fd", bevel=0.001, gloss=True, seg=24)
        prism(heart_outline(0.03), 0.005, "#ff9fbd", pos=(0, 0, side * 0.012), rot=(-90 * side, 0, 0), bevel=0.001, gloss=True)
    # 납작한 면이 햇빛을 정면으로 반사해 하얗게 번지지 않도록 광택을 줄인다.
    for part in lib._parts:
        for item in part.data.color_attributes["Col"].data:
            item.color[3] = 0.45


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
    box((0.82, 0.1, 1.13), (0.5, 0.42, 0.28), "#b9e3d0", 0.07)
    box((0.82, 0.22, 1.38), (0.42, 0.06, 0.26), "#5a5674", 0.03, rot=(-14, 0, 0), gloss=True)
    for i in range(6):
        box((0.7 + (i % 3) * 0.11, -0.05 + (i // 3) * 0.1, 1.28), (0.08, 0.07, 0.03), WHITE, 0.01)
    ball((0.3, -0.25, 1.03), (0.09, 0.09, 0.07), "#ffd35c", gloss=True, seg=14)
    ball((0.3, -0.25, 1.11), (0.02,) * 3, "#ffd35c", gloss=True, seg=8)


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
    claw_cabinet, pusher_cabinet, clip_cabinet, gun_cabinet, atm, exchanger, counter, drawer, credit, star,
    claw_hub, claw_hub_sad, claw_finger, claw_trolley, magnet, rod, rod_carriage, pin_half, pin_spring,
    pin_arrow, gun, cork, joystick, auto_robot,
]

if __name__ == "__main__":
    reset()
    results = []
    for maker in JOBS:
        maker()
        results.append(finish(maker.__name__, OUT))
    extra = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if extra:
        for item in results[8:]:
            item.scale = (3, 3, 3)
        contact_sheet(results, extra[0], columns=8, spacing=3.6, size=(1800, 860))
