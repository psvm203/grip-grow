"""주인공, 신발과 가방, 서랍장 꾸미기 소품, 가게별 장식을 만든다.

blender --background --factory-startup --python tools/blender/make_props.py [-- 확인용.png]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *  # noqa: F403
from faces import *  # noqa: F403

WHITE = "#fffaf6"
METAL = "#dfe4f2"
SKIN = "#ffdcc6"
HAIR = "#8a5f56"


# ---------------------------------------------------------------- 주인공 (부위별로 따로 저장)
def player_head():
    skin = Skin((0, 0, 0.3), (0.34, 0.31, 0.3), egg(0.06)).build(SKIN, 28)
    ball((0, 0.05, 0.36), (0.365, 0.325, 0.3), HAIR, seg=24)
    for x, r, z in ((-0.2, 0.13, 0.5), (0.0, 0.14, 0.54), (0.19, 0.13, 0.5)):
        ball((x, -0.21, z), (r, 0.11, 0.09), HAIR, rot=(0, x * 80, 0), seg=12)
    for side in (-1, 1):
        ball((side * 0.33, 0.02, 0.27), (0.07, 0.12, 0.17), HAIR, seg=12)
    face(skin, spread=0.13, height=-0.055, eye=0.03, mouth="smile", mouth_drop=0.075)
    # 집게 모양 모자
    ball((0, 0.03, 0.55), (0.3, 0.29, 0.14), "#ff9fbd", seg=20)
    ball((0, -0.2, 0.52), (0.24, 0.2, 0.035), "#ff86ac", rot=(8, 0, 0), seg=16)
    ball((0, 0.03, 0.7), (0.05,) * 3, WHITE, seg=10)


def player_body():
    ball((0, 0, 0.24), (0.225, 0.19, 0.27), "#fff3c9", seg=20)
    ball((0, 0, 0.14), (0.24, 0.205, 0.19), "#8fc1f0", seg=20)
    box((0, -0.16, 0.26), (0.24, 0.07, 0.2), "#8fc1f0", 0.05)
    for side in (-1, 1):
        tube([(side * 0.1, -0.17, 0.34), (side * 0.13, -0.09, 0.47), (side * 0.12, 0.08, 0.46), (side * 0.09, 0.17, 0.3)], 0.03, "#8fc1f0")
        ball((side * 0.1, -0.2, 0.33), (0.026, 0.014, 0.026), "#ffd35c", gloss=True, seg=8)
    prism(heart_outline(0.05), 0.02, "#ff9fbd", pos=(0, -0.2, 0.25), bevel=0.006)


def player_arm():
    tube([(0, 0, 0), (0, -0.02, -0.14)], 0.075, "#fff3c9", sides=12)
    ball((0, -0.03, -0.24), (0.07, 0.07, 0.075), SKIN, seg=12)


def player_leg():
    tube([(0, 0, 0), (0, 0, -0.13)], 0.092, "#8fc1f0", sides=12)
    ball((0, -0.04, -0.22), (0.082, 0.12, 0.06), SKIN, seg=14)


# 신발은 player_leg와 같은 원점을 쓴다
def shoe_1():
    ball((0, -0.045, -0.265), (0.105, 0.155, 0.025), "#ffb35c", seg=14)
    tube([(-0.09, -0.08, -0.25), (0, -0.09, -0.15), (0.09, -0.08, -0.25)], 0.022, "#ff8f5c")


def shoe_2():
    ball((0, -0.045, -0.215), (0.1, 0.15, 0.08), "#ff8f9f", seg=16)
    box((0, -0.04, -0.27), (0.2, 0.3, 0.05), WHITE, 0.024)
    for i in range(2):
        tube([(-0.05, -0.08 - i * 0.04, -0.145 - i * 0.012), (0.05, -0.08 - i * 0.04, -0.145 - i * 0.012)], 0.01, WHITE, sides=5)


def shoe_3():
    ball((0, -0.03, -0.18), (0.1, 0.14, 0.09), "#a8d8ff", seg=16)
    box((0, -0.03, -0.24), (0.15, 0.27, 0.03), "#5a7fb8", 0.012)
    for y in (-0.12, 0.06):
        for x in (-0.055, 0.055):
            cyl((x, y, -0.27), 0.04, 0.035, "#ffd35c", rot=(0, 90, 0), bevel=0.01, gloss=True, seg=14)


def shoe_4():
    ball((0, -0.045, -0.215), (0.1, 0.15, 0.08), "#8fe0b8", seg=16)
    box((0, -0.04, -0.27), (0.2, 0.3, 0.05), "#5a5674", 0.024)


def shoe_5():
    ball((0, -0.03, -0.17), (0.115, 0.15, 0.11), "#f4f0ff", seg=16)
    box((0, -0.03, -0.25), (0.2, 0.28, 0.06), "#b7a2f5", 0.028)
    cyl((0, 0.0, -0.3), 0.06, 0.06, "#6b6478", top=0.045, bevel=0.01, seg=14)
    for side in (-1, 1):
        prism([(0, 0), (0.12, 0.08), (0.1, 0.01), (0.04, -0.05)], 0.02, "#ff9fbd", pos=(side * 0.1, 0.05, -0.15), rot=(0, 0, 40 * side), scale=(side, 1, 1), bevel=0.006)


def kickboard():
    box((0, 0.02, 0.1), (0.22, 0.78, 0.05), "#8fe0b8", 0.022)
    for y in (-0.36, 0.38):
        cyl((0, y, 0.07), 0.07, 0.05, "#5a5674", rot=(0, 90, 0), bevel=0.015, seg=16)
    tube([(0, -0.34, 0.12), (0, -0.28, 0.78)], 0.022, METAL, gloss=True)
    tube([(-0.2, -0.28, 0.79), (0.2, -0.28, 0.79)], 0.024, "#ff9f8a")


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


def notebooks_shelf():
    box((0, 0.2, 0.95), (2.0, 0.06, 1.9), "#f7ddb9", 0.02)
    for x in (-1.0, 1.0):
        box((x, 0, 0.95), (0.07, 0.46, 1.9), "#e8bd8f", 0.025)
    colors = ("#ff9f9f", "#ffcf9a", "#ffe99a", "#b7e8b0", "#9fd3ff", "#c9b3ff", "#ffb3d9")
    for r in range(4):
        box((0, 0, 0.06 + r * 0.6), (2.0, 0.46, 0.06), "#e8bd8f", 0.02)
        if r == 3:
            break
        x, i = -0.88, r * 3
        while x < 0.85:
            w = 0.07 + (i * 37 % 5) * 0.018
            h = 0.3 + (i * 53 % 7) * 0.025
            box((x + w / 2, -0.02, 0.1 + r * 0.6 + h / 2), (w, 0.3, h), colors[i % 7], 0.012)
            x += w + 0.012
            i += 1


def pencils():
    for x, h, c, tilt in ((-0.3, 1.9, "#ffe28a", -6), (0.05, 2.3, "#ff9f9f", 3), (0.38, 1.7, "#9fd3ff", 9)):
        matrix_rot = (0, tilt, 0)
        off = math.sin(math.radians(tilt))
        cyl((x + off * h / 2, 0.02, 0.3 + h / 2), 0.13, h, c, rot=matrix_rot, seg=6, bevel=0.01)
        cyl((x + off * (h + 0.15), 0.02, 0.3 + h + 0.13), 0.13, 0.27, "#ffe4c4", rot=matrix_rot, top=0.035, seg=6)
        cyl((x + off * (h + 0.32), 0.02, 0.3 + h + 0.29), 0.037, 0.08, INK, rot=matrix_rot, top=0.004, seg=6)
    cyl((0.03, 0, 0.4), 0.55, 0.8, "#b7a2f5", top=0.6, bevel=0.06, seg=28)
    ring((0.03, 0, 0.62), 0.58, 0.05, WHITE)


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


def gift_balloon():
    """가게를 떠다니는 선물 풍선. 원점은 풍선 바로 아래다."""
    ball((0, 0, 0.42), (0.36, 0.36, 0.41), "#ff9fbd", gloss=True, seg=28)
    for i in range(3):
        # 세로 줄무늬
        angle = i / 3 * math.pi
        points = []
        for j in range(25):
            t = j / 24 * math.tau
            points.append((math.cos(angle) * math.sin(t) * 0.362, math.sin(angle) * math.sin(t) * 0.362, 0.42 + math.cos(t) * 0.412))
        tube(points[:-1], 0.012, WHITE, closed=True, sides=6, gloss=True)
    cyl((0, 0, 0.0), 0.05, 0.07, "#ff86ac", top=0.015, seg=12, gloss=True)
    face((0, 0, 0.42), (0.36, 0.36, 0.41), spread=0.13, eye=0.032, mouth="laugh", mouth_drop=0.065, base=0.004)
    for x, y in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        tube([(x * 0.03, y * 0.03, 0.0), (x * 0.13, y * 0.12, -0.26)], 0.008, WHITE, sides=5)
    box((0, 0, -0.4), (0.34, 0.32, 0.27), "#ffe28a", 0.04)
    box((0, 0, -0.285), (0.38, 0.36, 0.075), "#ffd45c", 0.03)
    box((0, 0, -0.4), (0.075, 0.332, 0.282), "#ff86ac", 0.012)
    box((0, 0, -0.283), (0.08, 0.372, 0.082), "#ff86ac", 0.012)
    for side in (-1, 1):
        ball((side * 0.085, -0.03, -0.215), (0.085, 0.045, 0.05), "#ff86ac", rot=(0, side * -24, 0), gloss=True)
    ball((0, -0.035, -0.22), (0.036, 0.04, 0.036), "#ff6f9c", gloss=True)


PLAYER = [player_head, player_body, player_arm, player_leg, shoe_1, shoe_2, shoe_3, shoe_4, shoe_5, kickboard,
          bag_1, bag_2, bag_3, bag_4, bag_5]
DECOR = [wear_ribbon, wear_scarf, wear_cape, wear_tutu, wear_crown, wear_party_hat, wear_glasses,
         prop_flower, prop_balloon, prop_books, prop_teacup, prop_lamp, prop_star, prop_gift]
PROPS = [lamp_post, trash_cans, crates, vending, notebooks_shelf, pencils, gumball, arcade, dance_machine, mannequin,
         planter, fountain, ferris_wheel, carousel, balloon_cart, rocket, planet_ring, planet_moon, moon_rock, bench,
         gift_balloon]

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
