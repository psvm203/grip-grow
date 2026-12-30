"""인형 48종과 선물 상자를 만든다.

blender --background --factory-startup --python tools/blender/make_dolls.py [-- 이름 ... 확인용.png]
이름을 주면 그것만 만든다.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *  # noqa: F403

HEAD = (0, -0.02, 0.66)
HEAD_R = (0.37, 0.33, 0.32)


def sitting(color, belly=None, paws=None, head=None, arms=True, head_radii=HEAD_R):
    """앉은 자세의 기본 봉제 인형."""
    paws = paws or color
    ball((0, 0.02, 0.27), (0.27, 0.24, 0.29), color, seg=20)
    if belly:
        ball((0, -0.07, 0.26), (0.19, 0.17, 0.2), belly, seg=16)
    for side in (-1, 1):
        ball((side * 0.2, -0.2, 0.1), (0.115, 0.16, 0.1), paws, rot=(0, 0, side * 18))
        if arms:
            ball((side * 0.27, -0.09, 0.32), (0.08, 0.09, 0.16), paws, rot=(-25, side * -28, 0), seg=14)
    ball(HEAD, head_radii, head or color, seg=24)


def ears_round(color, inner, x=0.26, z=0.92, r=0.12):
    for side in (-1, 1):
        ball((side * x, 0, z), (r, r * 0.6, r), color, seg=14)
        ball((side * x, -r * 0.4, z), (r * 0.62, r * 0.35, r * 0.62), inner, seg=12)


def ears_pointed(color, inner, x=0.23, z=0.9, w=0.13, h=0.2, lean=14):
    for side in (-1, 1):
        cyl((side * x, 0.0, z), w, h, color, rot=(0, side * lean, 0), top=0.03, bevel=0.025, seg=14)
        cyl((side * x, -0.05, z - 0.01), w * 0.62, h * 0.78, inner, rot=(4, side * lean, 0), top=0.02, bevel=0.015, seg=12)


def snout(color, z=-0.09, r=(0.14, 0.09, 0.095)):
    x, y, zz = surface(HEAD, HEAD_R, 0, z)
    ball((0, y + 0.02, zz), r, color, seg=14)
    return (0, y + 0.02, zz), r


# ---------------------------------------------------------------- 집게: 동물 친구들
def rabbit(color="#ffe3ea", inner="#ffb3c7"):
    sitting(color, "#fff7f5")
    for side in (-1, 1):
        ball((side * 0.14, 0.02, 1.1), (0.085, 0.06, 0.25), color, rot=(0, side * 10, 0))
        ball((side * 0.142, -0.03, 1.1), (0.05, 0.035, 0.19), inner, rot=(0, side * 10, 0), seg=12)
    face(HEAD, HEAD_R, nose="#ff8fab")
    ball((0, 0.27, 0.2), (0.1, 0.1, 0.1), "#ffffff")


def bear():
    color = "#d8a878"
    sitting(color, "#f6e2c4")
    ears_round(color, "#f6e2c4")
    snout("#f6e2c4")
    face(HEAD, HEAD_R, mouth=None)
    ball((0, -0.44, 0.61), (0.045, 0.03, 0.032), INK, gloss=True, seg=10)
    for side in (-1, 1):
        arc((side * 0.028, -0.44, 0.565), 0.028, 0.007, INK, 190, 350)


def cat():
    color = "#c9c4dc"
    sitting(color, "#f5f2fb", "#f5f2fb")
    ears_pointed(color, "#ffb3c7")
    face(HEAD, HEAD_R, nose="#ff8fab")
    for x in (-0.09, 0, 0.09):
        a = surface(HEAD, HEAD_R, x, 0.2, 0.0)
        b = surface(HEAD, HEAD_R, x * 0.9, 0.29, -0.01)
        tube([a, b], 0.018, "#8f88b0", sides=6)
    for side in (-1, 1):
        for dz in (-0.05, -0.1):
            tube([(side * 0.3, -0.2, 0.66 + dz), (side * 0.45, -0.24, 0.67 + dz * 1.5)], 0.007, "#ffffff", sides=5)
    tube([(0.1, 0.22, 0.12), (0.3, 0.28, 0.14), (0.4, 0.2, 0.28), (0.37, 0.14, 0.42)], 0.05, color)


def shiba():
    color = "#f0b06a"
    cream = "#fff3dc"
    sitting(color, cream, cream)
    ears_pointed(color, cream, z=0.91, h=0.18)
    for side in (-1, 1):
        x, y, z = surface(HEAD, HEAD_R, side * 0.17, -0.1)
        ball((x, y + 0.05, z), (0.15, 0.09, 0.14), cream, seg=14)
        x, y, z = surface(HEAD, HEAD_R, side * 0.13, 0.13)
        ball((x, y, z), (0.04, 0.02, 0.026), cream, seg=8)
    snout(cream, -0.1, (0.12, 0.11, 0.085))
    face(HEAD, HEAD_R, mouth=None)
    ball((0, -0.45, 0.61), (0.042, 0.03, 0.03), INK, gloss=True, seg=10)
    for side in (-1, 1):
        arc((side * 0.026, -0.445, 0.565), 0.026, 0.007, INK, 190, 350)
    ring((0, 0.0, 0.42), 0.2, 0.035, "#e8637a")
    tube([(0, 0.24, 0.3), (0.05, 0.34, 0.42), (0.02, 0.3, 0.54), (-0.05, 0.22, 0.5)], 0.075, color)


def panda():
    white, black = "#fbf8f4", "#4b4656"
    sitting(white, None, black, white)
    ball((0, 0.02, 0.41), (0.265, 0.235, 0.12), black, seg=18)
    ears_round(black, "#6a6478")
    for side in (-1, 1):
        x, y, z = surface(HEAD, HEAD_R, side * 0.155, -0.01)
        ball((x, y + 0.02, z), (0.085, 0.04, 0.1), black, rot=(0, side * 25, 0), seg=14)
        ball((side * 0.15, -0.352, 0.665), (0.034, 0.02, 0.04), "#fdfdff", gloss=True, seg=10)
        ball((side * 0.147, -0.366, 0.665), (0.023, 0.016, 0.03), INK, gloss=True, seg=8)
        x, y, z = surface(HEAD, HEAD_R, side * 0.25, -0.12)
        ball((x, y, z), (0.05, 0.02, 0.032), BLUSH, rot=(0, 0, side * 45), seg=8)
    face((0, -0.03, 0.66), HEAD_R, eye=0.0001, blush=False, mouth=None)
    ball((0, -0.36, 0.6), (0.036, 0.025, 0.026), INK, gloss=True, seg=10)
    for side in (-1, 1):
        arc((side * 0.026, -0.355, 0.565), 0.026, 0.007, INK, 190, 350)
    tube([(0.16, -0.36, 0.2), (0.3, -0.3, 0.52)], 0.022, "#8fcf7e", sides=7)
    for z, turn in ((0.42, 40), (0.52, -20)):
        ball((0.3, -0.31, z), (0.075, 0.012, 0.03), "#a6df90", rot=(0, turn, 0), seg=8)


def fox():
    color, white = "#ff9e6d", "#fff6ec"
    sitting(color, white, "#6b4a4a")
    ears_pointed(color, "#6b4a4a", x=0.24, z=0.94, w=0.14, h=0.27)
    for side in (-1, 1):
        x, y, z = surface(HEAD, HEAD_R, side * 0.18, -0.12)
        ball((x, y + 0.07, z), (0.17, 0.12, 0.13), white, seg=14)
    snout(white, -0.1, (0.1, 0.13, 0.075))
    face(HEAD, HEAD_R, mouth=None)
    ball((0, -0.465, 0.59), (0.04, 0.032, 0.03), INK, gloss=True, seg=10)
    tube([(0.1, 0.2, 0.1), (0.36, 0.3, 0.14), (0.5, 0.2, 0.36)], 0.12, color, taper=lambda t: 0.6 + 0.6 * math.sin(t * 2.6))
    ball((0.52, 0.17, 0.44), (0.11, 0.11, 0.13), white)


def unicorn():
    white = "#fdf6ff"
    sitting(white, None, "#e4d3ff")
    ears_pointed(white, "#ffc2dc", x=0.22, z=0.93, w=0.08, h=0.17, lean=20)
    snout("#ffe1ee", -0.11, (0.17, 0.12, 0.115))
    face(HEAD, HEAD_R, height=0.04, mouth=None)
    for side in (-1, 1):
        ball((side * 0.055, -0.475, 0.565), (0.014, 0.008, 0.02), "#d98fb0", gloss=True, seg=8)
    arc((0, -0.46, 0.52), 0.045, 0.007, INK, 205, 335)
    cyl((0, -0.13, 1.07), 0.06, 0.3, "#ffd76e", rot=(14, 0, 0), top=0.008, bevel=0.01, gloss=True)
    for i in range(3):
        ring((0, -0.115 - i * 0.022, 1.0 + i * 0.075), 0.055 - i * 0.014, 0.009, "#fff0b8", rot=(14, 12, 0), gloss=True, seg=14, sides=5)
    colors = ("#ff9fc4", "#ffc98a", "#fff09a", "#a9ecc0", "#9fd3ff", "#cdb2ff")
    for i, c in enumerate(colors):
        angle = math.radians(20 + i * 26)
        ball((0.03 * (-1) ** i, 0.02 + math.sin(angle) * 0.3, 0.66 + math.cos(angle) * 0.33), (0.09, 0.09, 0.09), c, seg=12)
    for i, c in enumerate(colors[::2]):
        tube([(0.04 * (i - 1), 0.22, 0.22), (0.14 + 0.05 * i, 0.36, 0.26 - i * 0.03), (0.2 + 0.07 * i, 0.38, 0.08)], 0.04, c)


def moon_rabbit():
    rabbit("#d9d4ff", "#ffe48c")
    ring((0, 0.0, 0.43), 0.235, 0.045, "#ffffff", gloss=True)
    ball((0, -0.24, 0.28), (0.09, 0.03, 0.07), "#7f8cff", gloss=True)
    prism(star_outline(0.09, 0.045), 0.03, "#ffe066", pos=(0, -0.3, 0.84), rot=(-22, 0, 0), bevel=0.008, gloss=True)
    points = [(math.cos(a) * 0.52, math.sin(a) * 0.46, 0.44 + math.cos(a) * 0.12) for a in (i / 28 * math.tau for i in range(28))]
    tube(points, 0.022, "#ffe066", closed=True, gloss=True, sides=6)
    ball((0.52, 0, 0.56), (0.06, 0.06, 0.06), "#ffb3d1", gloss=True)
    ball((-0.44, -0.24, 0.34), (0.045, 0.045, 0.045), "#9fe8ff", gloss=True)


# ---------------------------------------------------------------- 밀어내기: 간식 친구들
def little_limbs(color, y=-0.12, x=0.3, arm_z=0.34, foot_x=0.15):
    for side in (-1, 1):
        ball((side * x, y, arm_z), (0.06, 0.06, 0.1), color, rot=(0, side * -35, 0), seg=12)
        ball((side * foot_x, y - 0.06, 0.05), (0.085, 0.11, 0.06), color, seg=12)


def bread():
    crust, inside = "#e0a062", "#fff0cf"
    box((0, 0, 0.42), (0.7, 0.34, 0.66), crust, 0.12, seg=4)
    for side in (-1, 1):
        ball((side * 0.2, 0, 0.72), (0.2, 0.175, 0.17), crust)
    box((0, -0.13, 0.41), (0.58, 0.14, 0.54), inside, 0.07, seg=4)
    for side in (-1, 1):
        ball((side * 0.165, -0.13, 0.67), (0.145, 0.071, 0.12), inside)
    face((0, 0.2, 0.44), (5, 0.42, 5), spread=0.14, mouth="w", mouth_drop=0.08)
    little_limbs(crust, x=0.37, arm_z=0.34)
    box((0.14, -0.2, 0.75), (0.13, 0.06, 0.1), "#ffe27a", 0.03, rot=(0, 15, 0), gloss=True)


def strawberry():
    red = "#ff7d90"
    ball((0, 0, 0.44), (0.4, 0.36, 0.34), red, seg=24)
    ball((0, 0, 0.3), (0.27, 0.25, 0.28), red, seg=20)
    face((0, 0, 0.44), (0.4, 0.36, 0.34), spread=0.14, height=-0.02, mouth="smile")
    for x, z in ((-0.26, 0.14), (0, 0.18), (0.26, 0.14), (-0.13, 0.25), (0.13, 0.25), (-0.12, -0.25), (0.12, -0.25)):
        point = surface((0, 0, 0.44), (0.4, 0.36, 0.34), x, z)
        ball(point, (0.013, 0.012, 0.022), "#fff1b0", gloss=True, seg=6)
    for i in range(6):
        ball((math.sin(i * math.tau / 6) * 0.13, math.cos(i * math.tau / 6) * 0.13, 0.77), (0.07, 0.15, 0.03), "#8ed694",
             rot=(-18, 0, -i * 60), seg=10)
    tube([(0, 0, 0.78), (0.02, 0, 0.9)], 0.028, "#6fbf7c")
    little_limbs("#ff96a5", x=0.35, arm_z=0.3, foot_x=0.13)


def pudding():
    cream, caramel = "#ffe39a", "#b8743c"
    cyl((0, 0, 0.36), 0.4, 0.56, cream, top=0.3, bevel=0.08, seg=28)
    cyl((0, 0, 0.67), 0.33, 0.12, caramel, top=0.29, bevel=0.045, seg=28, gloss=True)
    for i, drop in enumerate((0.12, 0.05, 0.1, 0.04, 0.13, 0.06, 0.1, 0.05)):
        a = i / 8 * math.tau + 0.4
        ball((math.sin(a) * 0.31, -math.cos(a) * 0.31, 0.62 - drop / 2), (0.075, 0.05, 0.07 + drop * 0.6), caramel, rot=(0, 0, math.degrees(a)), gloss=True, seg=10)
    face((0, 0, 0.36), (0.38, 0.365, 3), spread=0.13, height=0.0, mouth="open", mouth_drop=0.07)
    ball((0, 0, 0.78), (0.15, 0.15, 0.09), "#fffaf0")
    ball((0, 0, 0.88), (0.08, 0.08, 0.08), "#ff6f7f", gloss=True)
    tube([(0, 0, 0.94), (0.05, 0, 1.03)], 0.012, "#7cbf72", sides=6)
    little_limbs("#ffe9b4", x=0.38, arm_z=0.28, foot_x=0.15)


def donut():
    dough, icing = "#eeb878", "#ffaccb"
    points = [(math.cos(i / 28 * math.tau) * 0.29, 0, 0.47 + math.sin(i / 28 * math.tau) * 0.29) for i in range(28)]
    tube(points, 0.17, dough, closed=True, sides=14)
    points = [(x, y - 0.045, z) for x, y, z in points]
    tube(points, 0.152, icing, closed=True, sides=14, gloss=True)
    sprinkles = ("#fff3a8", "#9fe3ff", "#b7f0b4", "#ffffff", "#c9adff")
    for i in range(16):
        a = i / 16 * math.tau + 0.2
        r = 0.29 + (0.07 if i % 2 else -0.05)
        if math.sin(a) < 0.2 and abs(math.cos(a)) < 0.9 and math.sin(a) < -0.2:
            continue
        ball((math.cos(a) * r, -0.185, 0.47 + math.sin(a) * r), (0.034, 0.013, 0.013), sprinkles[i % 5], rot=(0, i * 47, 0), gloss=True, seg=6)
    for side in (-1, 1):
        ball((side * 0.14, -0.2, 0.23), (0.034, 0.02, 0.04), INK, gloss=True, seg=10)
        ball((side * 0.13, -0.215, 0.243), (0.011,) * 3, "#ffffff", gloss=True, seg=6)
        ball((side * 0.215, -0.185, 0.2), (0.036, 0.016, 0.024), "#ff7f9f", seg=8)
        arc((side * 0.022, -0.2, 0.205), 0.022, 0.006, INK, 190, 350)
    little_limbs(dough, x=0.43, arm_z=0.42, foot_x=0.15)


def ice_cream():
    cone = "#eebc7c"
    cyl((0, 0, 0.26), 0.05, 0.46, cone, top=0.27, bevel=0.03, seg=22)
    for z, r in ((0.16, 0.13), (0.28, 0.19), (0.4, 0.245)):
        ring((0, 0, z), r, 0.013, "#d59a56", sides=5)
    center, radii = (0, 0, 0.66), (0.34, 0.31, 0.28)
    ball(center, radii, "#bdeedd", seg=24)
    for i in range(10):
        a = i / 10 * math.tau
        ball((math.cos(a) * 0.27, math.sin(a) * 0.25, 0.51), (0.09, 0.085, 0.07), "#bdeedd", seg=10)
    face(center, radii, spread=0.13, height=0.0, mouth="smile", mouth_drop=0.1)
    for i, (x, z) in enumerate(((-0.2, 0.15), (0.05, 0.2), (0.22, 0.13), (-0.07, 0.17))):
        ball(surface(center, radii, x, z), (0.03, 0.02, 0.025), "#7b5344", rot=(0, i * 50, 0), gloss=True, seg=7)
    ball((0, 0, 0.98), (0.19, 0.18, 0.15), "#ffd1e0")
    ball((0, 0, 1.13), (0.085, 0.085, 0.085), "#ff7486", gloss=True)
    for side in (-1, 1):
        ball((side * 0.28, -0.1, 0.38), (0.055, 0.055, 0.09), "#bdeedd", rot=(0, side * -40, 0), seg=10)


def cake():
    outline = [(-0.36, -0.3), (0.36, -0.3), (0.0, 0.42)]

    def slab(z, height, color, grow=1.0, bevel=0.03, gloss=False):
        prism([(x * grow, y * grow) for x, y in outline], height, color, pos=(0, 0, z), rot=(-90, 0, 0), bevel=bevel, gloss=gloss, all_edges=True)

    slab(0.17, 0.22, "#ffe6a8")
    slab(0.31, 0.07, "#ff9fb4", 1.01)
    slab(0.45, 0.22, "#ffe6a8")
    slab(0.61, 0.13, "#fffaf4", 1.08, 0.05)
    for x in (-0.3, -0.1, 0.1, 0.3):
        ball((x, -0.3, 0.56 - (0.03 if x > 0 else 0)), (0.085, 0.045, 0.08), "#fffaf4", seg=10)
    face((0, -0.02, 0.36), (4, 0.3, 4), spread=0.13, height=0.02, mouth="w", mouth_drop=0.08)
    ball((0, -0.08, 0.7), (0.19, 0.18, 0.09), "#fffaf4")
    ball((0, -0.08, 0.85), (0.125, 0.12, 0.14), "#ff6d80", gloss=True)
    for i in range(5):
        ball((math.sin(i * 1.256) * 0.06, -0.08 + math.cos(i * 1.256) * 0.06, 0.965), (0.04, 0.06, 0.015), "#8ed694", rot=(-15, 0, -i * 72), seg=8)
    little_limbs("#ffe9b8", y=-0.2, x=0.4, arm_z=0.3, foot_x=0.16)


def macaron():
    layers = (("#ffb3c9", 0.17), ("#ffe7a3", 0.43), ("#b6e8ff", 0.69))
    for color, z in layers:
        for flip in (-1, 1):
            ball((0, 0, z + flip * 0.055), (0.36, 0.35, 0.095), color, seg=24)
        cyl((0, 0, z), 0.335, 0.075, "#fffaf0", bevel=0.03, seg=26)
        for flip in (-1, 1):
            ring((0, 0, z + flip * 0.045), 0.335, 0.026, color, sides=6, seg=26)
    face((0, 0, 0.45), (0.38, 0.37, 3), spread=0.13, height=0.02, mouth="w", mouth_drop=0.075)
    cyl((0, 0, 0.88), 0.12, 0.09, "#ffd35c", top=0.14, bevel=0.015, gloss=True)
    for i in range(5):
        a = i / 5 * math.tau
        cyl((math.cos(a) * 0.12, math.sin(a) * 0.12, 0.96), 0.04, 0.1, "#ffd35c", top=0.004, gloss=True, seg=8)
        ball((math.cos(a) * 0.12, math.sin(a) * 0.12, 1.02), (0.022,) * 3, ("#ff7fa8", "#7fd0ff")[i % 2], gloss=True, seg=8)
    little_limbs("#ffe7a3", x=0.38, arm_z=0.38)


def star_candy():
    prism(star_outline(0.5, 0.3), 0.32, "#ffe57a", pos=(0, 0, 0.47), bevel=0.11)
    ball((0, 0, 0.47), (0.33, 0.24, 0.33), "#ffe57a", seg=22)
    face((0, 0, 0.47), (0.33, 0.24, 0.33), spread=0.12, mouth="open", mouth_drop=0.1)
    for i, c in enumerate(("#ffb0d0", "#aee6ff", "#c9b3ff", "#b9f3c4", "#ffd09a")):
        a = i / 5 * math.tau
        ball((math.sin(a) * 0.45, 0, 0.47 + math.cos(a) * 0.45), (0.09, 0.12, 0.09), c, gloss=True, seg=12)
    points = [(math.cos(a) * 0.55, math.sin(a) * 0.42, 0.47 + math.sin(a) * 0.2) for a in (i / 30 * math.tau for i in range(30))]
    tube(points, 0.018, "#ffffff", closed=True, gloss=True, sides=6)
    for i, c in enumerate(("#ff9ac0", "#8fd8ff", "#fff3a8")):
        a = i * 2.1 + 3.7
        ball((math.cos(a) * 0.55, math.sin(a) * 0.42, 0.47 + math.sin(a) * 0.2), (0.05,) * 3, c, gloss=True, seg=10)


# ---------------------------------------------------------------- 빨래집게: 바다 친구들
def octopus():
    color = "#ff9d8f"
    center, radii = (0, 0, 0.62), (0.38, 0.35, 0.35)
    ball(center, radii, color, seg=24)
    face(center, radii, spread=0.15, height=-0.1, mouth=None)
    x, y, z = surface(center, radii, 0, -0.18)
    ring((0, y, z), 0.035, 0.02, "#ffc4ba", rot=(90, 0, 0), seg=12, sides=6)
    for i in range(8):
        a = (i + 0.5) / 8 * math.tau
        dx, dy = math.cos(a), math.sin(a)
        tube([(dx * 0.16, dy * 0.15, 0.38), (dx * 0.29, dy * 0.27, 0.17), (dx * 0.4, dy * 0.37, 0.07), (dx * 0.47, dy * 0.44, 0.15)],
             0.085, color, taper=lambda t: 1.0 - t * 0.45)
    for x, z in ((-0.16, 0.2), (0.06, 0.26), (0.2, 0.16)):
        ball(surface(center, radii, x, z), (0.045, 0.02, 0.035), "#ffc4ba", seg=8)


def crab():
    color, pale = "#ff8a80", "#ffd2c6"
    center, radii = (0, 0, 0.36), (0.42, 0.32, 0.27)
    ball(center, radii, color, seg=24)
    ball((0, -0.06, 0.27), (0.33, 0.25, 0.18), pale, seg=16)
    for side in (-1, 1):
        tube([(side * 0.14, -0.1, 0.55), (side * 0.15, -0.12, 0.74)], 0.03, color)
        ball((side * 0.15, -0.13, 0.78), (0.075, 0.07, 0.08), "#ffffff", gloss=True, seg=12)
        ball((side * 0.145, -0.185, 0.78), (0.042, 0.028, 0.05), INK, gloss=True, seg=10)
        ball((side * 0.135, -0.21, 0.8), (0.013,) * 3, "#ffffff", gloss=True, seg=6)
        tube([(side * 0.36, -0.08, 0.38), (side * 0.5, -0.14, 0.46), (side * 0.5, -0.17, 0.58)], 0.05, color)
        ball((side * 0.5, -0.19, 0.7), (0.13, 0.085, 0.12), color, seg=14)
        ball((side * 0.45, -0.19, 0.82), (0.045, 0.05, 0.09), color, rot=(0, side * -20, 0), seg=10)
        ball((side * 0.57, -0.19, 0.81), (0.045, 0.05, 0.08), color, rot=(0, side * 25, 0), seg=10)
        ball((side * 0.24, -0.26, 0.38), (0.05, 0.02, 0.03), BLUSH, seg=8)
        for i in range(3):
            tube([(side * 0.3, 0.02 + i * 0.1 - 0.08, 0.22), (side * 0.47, 0.05 + i * 0.12 - 0.1, 0.16), (side * 0.5, 0.05 + i * 0.13 - 0.1, 0.04)], 0.036, color, sides=6)
    arc((0, -0.31, 0.38), 0.06, 0.008, INK, 205, 335)


def penguin():
    navy, white = "#7f9ed8", "#ffffff"
    ball((0, 0, 0.42), (0.36, 0.33, 0.42), navy, seg=24)
    ball((0, -0.09, 0.34), (0.28, 0.27, 0.31), white, seg=20)
    for side in (-1, 1):
        ball((side * 0.12, -0.13, 0.6), (0.155, 0.19, 0.15), white, seg=16)
        ball((side * 0.36, 0.0, 0.36), (0.055, 0.12, 0.2), navy, rot=(0, side * -20, 0), seg=14)
        ball((side * 0.14, -0.17, 0.04), (0.1, 0.15, 0.05), "#ffb648", rot=(0, 0, side * 14), seg=12)
        ball((side * 0.13, -0.305, 0.62), (0.042, 0.025, 0.05), INK, gloss=True, seg=10)
        ball((side * 0.12, -0.328, 0.64), (0.014,) * 3, "#ffffff", gloss=True, seg=6)
        ball((side * 0.21, -0.265, 0.54), (0.045, 0.02, 0.03), BLUSH, rot=(0, 0, side * 40), seg=8)
    ball((0, -0.335, 0.55), (0.06, 0.055, 0.032), "#ffb648", seg=10)
    ring((0, -0.02, 0.34), 0.32, 0.055, "#ff8fa3", scale=(1.03, 0.98, 1))
    box((0.17, -0.34, 0.24), (0.11, 0.05, 0.2), "#ff8fa3", 0.025, rot=(8, -8, 0))


def jellyfish():
    color = "#d6bdff"
    center, radii = (0, 0, 0.7), (0.4, 0.38, 0.32)
    ball(center, radii, color, seg=24)
    for i in range(12):
        a = i / 12 * math.tau
        ball((math.cos(a) * 0.34, math.sin(a) * 0.32, 0.54), (0.1, 0.1, 0.075), "#ead9ff", seg=10)
    face(center, radii, spread=0.15, height=-0.03, mouth="smile", blush_color="#ff9fd0")
    for i in range(7):
        a = i / 7 * math.tau + 0.3
        x, y = math.cos(a) * 0.2, math.sin(a) * 0.19
        points = [(x + math.sin(k * 1.5 + i) * 0.045, y, 0.5 - k * 0.085) for k in range(6)]
        tube(points, 0.042, ("#ffc6e6", "#bfe3ff", "#ead9ff")[i % 3], sides=7, taper=lambda t: 1 - t * 0.4)
    for x, z in ((-0.18, 0.2), (0.02, 0.24), (0.19, 0.18)):
        ball(surface(center, radii, x, z), (0.04, 0.02, 0.03), "#ffffff", gloss=True, seg=8)


def turtle():
    skin, shell = "#a9e0a0", "#6fbf95"
    ball((0, 0.08, 0.34), (0.4, 0.36, 0.3), shell, seg=22)
    ring((0, 0.06, 0.26), 0.37, 0.05, "#ffe9b0", scale=(1.06, 0.98, 1))
    for x, y, z in ((0, 0.12, 0.63), (-0.22, 0.1, 0.55), (0.22, 0.1, 0.55), (-0.13, 0.33, 0.48), (0.13, 0.33, 0.48)):
        ball((x, y, z), (0.1, 0.09, 0.045), "#8fd6ad", rot=(0, x * 160, 0), seg=8)
    center, radii = (0, -0.26, 0.5), (0.25, 0.23, 0.22)
    ball(center, radii, skin, seg=20)
    face(center, radii, spread=0.11, height=0.02, eye=0.038, mouth="smile", mouth_drop=0.075)
    for side in (-1, 1):
        ball((side * 0.36, -0.16, 0.14), (0.16, 0.1, 0.07), skin, rot=(0, side * 20, side * -35), seg=12)
        ball((side * 0.27, 0.34, 0.1), (0.1, 0.12, 0.06), skin, seg=10)
    ball((0.14, -0.27, 0.71), (0.05, 0.03, 0.05), "#ff9fc4", seg=8)
    for i in range(5):
        a = i / 5 * math.tau
        ball((0.14 + math.cos(a) * 0.06, -0.28, 0.72 + math.sin(a) * 0.06), (0.035, 0.02, 0.035), "#ffd3e3", seg=8)


def whale():
    blue, belly = "#8cc8f5", "#f4fbff"
    center, radii = (0, 0, 0.36), (0.42, 0.44, 0.34)
    ball(center, radii, blue, seg=24)
    ball((0, -0.07, 0.25), (0.37, 0.4, 0.25), belly, seg=20)
    face(center, radii, spread=0.24, height=0.03, eye=0.04, mouth=None)
    arc((0, -0.45, 0.3), 0.1, 0.009, INK, 210, 330)
    for side in (-1, 1):
        ball((side * 0.42, 0.0, 0.2), (0.16, 0.1, 0.05), blue, rot=(0, side * 30, side * -15), seg=12)
        ball((side * 0.13, 0.57, 0.7), (0.17, 0.09, 0.06), blue, rot=(0, side * -25, side * 25), seg=12)
    tube([(0, 0.32, 0.36), (0, 0.48, 0.48), (0, 0.56, 0.68)], 0.13, blue, taper=lambda t: 1.2 - t * 0.7)
    for side in (-1, 1):
        tube([(0, -0.02, 0.68), (side * 0.03, -0.02, 0.84), (side * 0.13, -0.02, 0.92), (side * 0.2, -0.02, 0.84)], 0.035, "#d5f1ff", gloss=True)
    ball((0, -0.02, 0.87), (0.05, 0.05, 0.06), "#d5f1ff", gloss=True, seg=10)


def seahorse():
    gold, belly = "#ffc96b", "#fff2c2"
    points = [(0, 0.06, 0.78), (0, 0.1, 0.6), (0, 0.0, 0.42), (0, 0.02, 0.24), (0, 0.16, 0.1), (0, 0.32, 0.1), (0, 0.36, 0.24), (0, 0.26, 0.28), (0, 0.24, 0.2)]
    tube(points, 0.17, gold, sides=14, taper=lambda t: 1.0 + 0.35 * math.sin(min(t, 0.45) / 0.45 * math.pi) - max(0, t - 0.35) * 1.15)
    ball((0, -0.1, 0.43), (0.15, 0.13, 0.2), belly, seg=14)
    center, radii = (0, -0.06, 0.84), (0.26, 0.26, 0.24)
    ball(center, radii, gold, seg=20)
    tube([(0, -0.26, 0.78), (0, -0.42, 0.75)], 0.07, gold)
    ring((0, -0.45, 0.745), 0.045, 0.026, belly, rot=(82, 0, 0), seg=12, sides=6)
    face(center, radii, spread=0.15, height=0.03, eye=0.042, mouth=None)
    for i in range(5):
        ball((0, 0.02 + i * 0.065, 1.09 - i * 0.075 - (i * 0.14) ** 2 * 0.4), (0.035, 0.07, 0.075), "#ff9e9e", rot=(-20 - i * 25, 0, 0), seg=10)
    for side in (-1, 1):
        prism(heart_outline(0.13), 0.035, "#ffe39e", pos=(side * 0.2, 0.12, 0.5), rot=(0, side * 60, side * 40), bevel=0.012)
    cyl((0, -0.08, 1.08), 0.09, 0.07, "#fff0a0", top=0.105, bevel=0.01, gloss=True)
    for i in range(5):
        a = i / 5 * math.tau
        ball((math.cos(a) * 0.09, -0.08 + math.sin(a) * 0.09, 1.14), (0.028, 0.028, 0.045), "#fff0a0", gloss=True, seg=8)


def star_whale():
    night, belly = "#6f6bc7", "#cfc4ff"
    center, radii = (0, 0, 0.4), (0.42, 0.44, 0.34)
    ball(center, radii, night, seg=24)
    ball((0, -0.07, 0.29), (0.37, 0.4, 0.25), belly, seg=20)
    face(center, radii, spread=0.24, height=0.03, eye=0.042, mouth=None, blush_color="#ff9fe0")
    arc((0, -0.45, 0.34), 0.1, 0.009, INK, 210, 330)
    for side in (-1, 1):
        ball((side * 0.43, 0.0, 0.26), (0.18, 0.11, 0.05), "#8f8ae6", rot=(0, side * 25, side * -15), seg=12)
        ball((side * 0.13, 0.57, 0.76), (0.18, 0.09, 0.06), "#8f8ae6", rot=(0, side * -25, side * 25), seg=12)
    tube([(0, 0.32, 0.4), (0, 0.48, 0.52), (0, 0.56, 0.74)], 0.13, night, taper=lambda t: 1.2 - t * 0.7)
    for i, (x, z, r) in enumerate(((-0.2, 0.22, 0.05), (0.08, 0.26, 0.06), (0.26, 0.16, 0.04), (-0.05, 0.16, 0.03), (-0.33, 0.1, 0.035))):
        px, py, pz = surface(center, radii, x, z)
        prism(star_outline(r, r * 0.5), 0.02, ("#fff2a0", "#ffd0f0", "#b0f0ff")[i % 3], pos=(px, py, pz), rot=(-math.degrees(math.asin(min(1, z / 0.34))) , 0, math.degrees(x)), bevel=0.005, gloss=True)
    points = [(math.cos(a) * 0.36, math.sin(a) * 0.32 + 0.02, 0.86 + math.cos(a) * 0.05) for a in (i / 26 * math.tau for i in range(26))]
    tube(points, 0.022, "#ffe98a", closed=True, gloss=True, sides=6)
    ball((0, 0.02, 0.88), (0.1, 0.1, 0.1), "#ffc4e4", gloss=True, seg=14)


# ---------------------------------------------------------------- 사격: 신비한 친구들
def duck():
    yellow = "#ffe27d"
    ball((0, 0.04, 0.26), (0.33, 0.36, 0.26), yellow, seg=22)
    center, radii = (0, -0.06, 0.66), (0.3, 0.28, 0.27)
    ball(center, radii, yellow, seg=22)
    face(center, radii, spread=0.13, height=0.03, eye=0.042, mouth=None)
    ball((0, -0.36, 0.62), (0.11, 0.1, 0.035), "#ffab52", seg=12)
    ball((0, -0.34, 0.59), (0.085, 0.08, 0.03), "#ff9440", seg=12)
    for side in (-1, 1):
        ball((side * 0.32, 0.04, 0.3), (0.07, 0.2, 0.14), "#ffd55a", rot=(15, side * -10, 0), seg=14)
        ball((side * 0.15, -0.26, 0.03), (0.09, 0.13, 0.035), "#ffab52", rot=(0, 0, side * 15), seg=10)
    ball((0, 0.4, 0.36), (0.1, 0.13, 0.08), yellow, rot=(-40, 0, 0), seg=10)
    tube([(0, -0.04, 0.9), (0.02, -0.04, 1.0), (0.08, -0.05, 1.03)], 0.03, yellow, taper=lambda t: 1 - t * 0.5)


def frog():
    green, pale = "#a4dd8c", "#eefbd9"
    sitting(green, pale, head_radii=(0.4, 0.32, 0.27))
    radii = (0.4, 0.32, 0.27)
    for side in (-1, 1):
        ball((side * 0.2, -0.1, 0.92), (0.115, 0.105, 0.115), green, seg=14)
        ball((side * 0.2, -0.17, 0.94), (0.075, 0.055, 0.08), "#ffffff", gloss=True, seg=12)
        ball((side * 0.195, -0.21, 0.94), (0.042, 0.026, 0.05), INK, gloss=True, seg=10)
        ball((side * 0.185, -0.234, 0.96), (0.014,) * 3, "#ffffff", gloss=True, seg=6)
        x, y, z = surface(HEAD, radii, side * 0.25, -0.05)
        ball((x, y, z), (0.055, 0.02, 0.035), BLUSH, rot=(0, 0, side * 40), seg=8)
    arc((0, -0.35, 0.68), 0.13, 0.01, INK, 205, 335)
    prism([(-0.13, 0.08), (0, 0.015), (0.13, 0.08), (0.13, -0.08), (0, -0.015), (-0.13, -0.08)], 0.06, "#ff8f9f", pos=(0, -0.27, 0.41), bevel=0.02)


def ghost():
    white = "#f7f4ff"
    center, radii = (0, 0, 0.62), (0.36, 0.33, 0.36)
    ball(center, radii, white, seg=24)
    cyl((0, 0, 0.36), 0.38, 0.5, white, top=0.35, bevel=0.06, seg=24)
    for i in range(9):
        a = i / 9 * math.tau
        ball((math.cos(a) * 0.29, math.sin(a) * 0.27, 0.13), (0.12, 0.12, 0.11), white, seg=10)
    face(center, radii, spread=0.13, height=-0.05, eye=0.05, mouth="open", mouth_drop=0.13, blush_color="#cdb4ff")
    for side in (-1, 1):
        ball((side * 0.38, -0.12, 0.45), (0.11, 0.07, 0.065), white, rot=(0, side * -25, 0), seg=12)
    cyl((0.1, 0, 0.98), 0.21, 0.035, "#8f7bd6", rot=(0, 12, 0), bevel=0.015)
    cyl((0.13, 0, 1.12), 0.12, 0.26, "#8f7bd6", rot=(0, 12, 0), top=0.03, bevel=0.02)
    ring((0.108, 0, 1.03), 0.112, 0.022, "#ffcf6b", rot=(0, 12, 0), seg=16, sides=6)


def cactus():
    green, light = "#8fd3a0", "#b9ebc0"
    cyl((0, 0, 0.14), 0.22, 0.26, "#f3a27e", top=0.27, bevel=0.03, seg=24)
    ring((0, 0, 0.26), 0.265, 0.04, "#f7b796")
    center, radii = (0, 0, 0.62), (0.28, 0.26, 0.38)
    ball(center, radii, green, seg=22)
    for i in range(8):
        a = i / 8 * math.tau + 0.39
        points = [(math.cos(a) * 0.285 * math.cos(t), math.sin(a) * 0.265 * math.cos(t), 0.62 + 0.385 * math.sin(t)) for t in (-0.8, -0.4, 0, 0.4, 0.8, 1.1)]
        tube(points, 0.016, light, sides=5)
    face(center, radii, spread=0.115, height=0.02, eye=0.04, mouth="w", mouth_drop=0.08)
    for side, z in ((-1, 0.55), (1, 0.65)):
        tube([(side * 0.24, 0, z), (side * 0.4, 0, z + 0.02), (side * 0.43, 0, z + 0.18)], 0.075, green, sides=10)
    ball((0.02, -0.02, 1.0), (0.05, 0.05, 0.04), "#ffe98a", seg=8)
    for i in range(6):
        a = i / 6 * math.tau
        ball((0.02 + math.cos(a) * 0.08, -0.02 + math.sin(a) * 0.08, 1.0), (0.055, 0.055, 0.03), "#ff9fc4", seg=8)


def dino():
    mint, belly, spike = "#9fe0cf", "#fff6d5", "#ffa98f"
    sitting(mint, belly)
    snout(mint, -0.08, (0.2, 0.15, 0.13))
    face(HEAD, HEAD_R, spread=0.19, height=0.07, mouth=None)
    arc((0, -0.45, 0.6), 0.09, 0.009, INK, 200, 340)
    for side in (-1, 1):
        ball((side * 0.05, -0.475, 0.64), (0.012, 0.008, 0.012), "#5fa594", gloss=True, seg=6)
    for i in range(6):
        a = math.radians(8 + i * 27)
        y, z = (0.02 + math.sin(a) * 0.33, 0.66 + math.cos(a) * 0.33) if i < 4 else (0.26, 0.42 - (i - 4) * 0.15)
        cyl((0, y, z), 0.075, 0.15, spike, rot=(-math.degrees(a) if i < 4 else -95, 0, 0), top=0.015, bevel=0.012, seg=12)
    tube([(0, 0.15, 0.16), (0.08, 0.38, 0.1), (0.24, 0.5, 0.12)], 0.14, mint, taper=lambda t: 1 - t * 0.65)


def robot():
    body, trim = "#b9d3ee", "#ffb1a3"
    box((0, 0, 0.3), (0.46, 0.36, 0.36), body, 0.09)
    box((0, -0.17, 0.31), (0.28, 0.06, 0.2), "#f6fbff", 0.03, gloss=True)
    for x, c in ((-0.07, "#ff8fa3"), (0, "#ffe07a"), (0.07, "#9be6a8")):
        ball((x, -0.205, 0.34), (0.022, 0.015, 0.022), c, gloss=True, seg=8)
    prism(heart_outline(0.045), 0.02, "#ff8fa3", pos=(0, -0.2, 0.27), bevel=0.005, gloss=True)
    box((0, -0.01, 0.7), (0.64, 0.5, 0.42), body, 0.13, seg=4)
    box((0, -0.24, 0.7), (0.5, 0.08, 0.28), "#55607f", 0.06, gloss=True)
    for side in (-1, 1):
        ball((side * 0.12, -0.285, 0.72), (0.045, 0.015, 0.055), "#a8fff0", gloss=True, seg=10)
        ball((side * 0.19, -0.283, 0.64), (0.035, 0.012, 0.02), "#ff9fb8", gloss=True, seg=8)
        cyl((side * 0.34, 0, 0.7), 0.09, 0.08, trim, rot=(0, 90, 0), bevel=0.02)
        tube([(side * 0.24, 0, 0.38), (side * 0.36, -0.06, 0.28)], 0.05, trim)
        ball((side * 0.38, -0.08, 0.23), (0.07, 0.07, 0.07), body, seg=12)
        box((side * 0.13, -0.05, 0.06), (0.17, 0.27, 0.12), trim, 0.05)
    arc((0, -0.285, 0.665), 0.04, 0.008, "#a8fff0", 205, 335)
    tube([(0, 0, 0.9), (0, 0, 1.03)], 0.018, "#8a94b0", sides=6)
    ball((0, 0, 1.07), (0.055,) * 3, "#ffd35c", gloss=True, seg=12)


def dragon():
    pink, belly, gold = "#ff9fb8", "#fff0d0", "#ffd05e"
    sitting(pink, belly)
    snout("#ffb9cb", -0.09, (0.17, 0.13, 0.11))
    face(HEAD, HEAD_R, spread=0.18, height=0.05, mouth=None)
    arc((0, -0.46, 0.58), 0.07, 0.009, INK, 200, 340)
    for side in (-1, 1):
        ball((side * 0.045, -0.47, 0.62), (0.013, 0.008, 0.016), "#c95f80", gloss=True, seg=6)
        tube([(side * 0.17, 0.02, 0.92), (side * 0.24, 0.05, 1.06), (side * 0.22, 0.03, 1.17)], 0.05, gold, gloss=True, taper=lambda t: 1 - t * 0.7)
        ball((side * 0.36, 0.0, 0.76), (0.1, 0.04, 0.07), "#ffb9cb", rot=(0, side * -25, 0), seg=10)
        prism([(0, 0), (0.12, 0.27), (0.42, 0.34), (0.36, 0.17), (0.43, 0.02), (0.26, 0.0), (0.2, -0.1)], 0.045, gold, pos=(side * 0.15, 0.24, 0.38), rot=(0, 0, side * 14), scale=(side * 1.0, 1, 1), bevel=0.015)
    for i in range(4):
        a = math.radians(20 + i * 32)
        cyl((0, 0.02 + math.sin(a) * 0.33, 0.66 + math.cos(a) * 0.33), 0.055, 0.12, gold, rot=(-math.degrees(a), 0, 0), top=0.01, bevel=0.01, gloss=True, seg=10)
    tube([(0, 0.15, 0.16), (-0.12, 0.38, 0.1), (-0.34, 0.42, 0.14), (-0.44, 0.3, 0.24)], 0.12, pink, taper=lambda t: 1 - t * 0.65)
    prism(heart_outline(0.09), 0.05, gold, pos=(-0.46, 0.26, 0.31), bevel=0.015, gloss=True)


def alien():
    green = "#b4f0a8"
    cyl((0, 0, 0.13), 0.5, 0.1, "#c5cdf5", top=0.36, bevel=0.03, seg=30, gloss=True)
    cyl((0, 0, 0.06), 0.3, 0.09, "#8f9ae0", top=0.48, bevel=0.03, seg=30, gloss=True)
    for i in range(9):
        a = i / 9 * math.tau
        ball((math.cos(a) * 0.44, math.sin(a) * 0.44, 0.145), (0.04, 0.04, 0.03), ("#ffe27a", "#ff9fc4", "#9fe8ff")[i % 3], gloss=True, seg=8)
    ball((0, 0, 0.3), (0.2, 0.18, 0.18), "#f5f7ff", seg=16)
    center, radii = (0, 0, 0.64), (0.36, 0.31, 0.3)
    ball(center, radii, green, seg=24)
    for side in (-1, 1):
        x, y, z = surface(center, radii, side * 0.15, -0.03)
        ball((x, y, z), (0.095, 0.035, 0.12), "#40384f", rot=(0, side * -22, side * 14), gloss=True, seg=14)
        ball((x - 0.025, y - 0.034, z + 0.05), (0.027, 0.014, 0.032), "#ffffff", gloss=True, seg=8)
        x, y, z = surface(center, radii, side * 0.24, -0.14)
        ball((x, y, z), (0.045, 0.02, 0.028), "#ff9fc4", rot=(0, 0, side * 45), seg=8)
        tube([(side * 0.12, 0, 0.9), (side * 0.2, 0, 1.04)], 0.02, green, sides=6)
        ball((side * 0.21, 0, 1.08), (0.055,) * 3, "#ffe27a", gloss=True, seg=10)
        ball((side * 0.22, -0.08, 0.34), (0.055, 0.055, 0.11), green, rot=(0, side * -50, 0), seg=10)
    arc((0, -0.3, 0.53), 0.04, 0.008, INK, 205, 335)
    prism(star_outline(0.06, 0.03), 0.03, "#ffd35c", pos=(0, -0.185, 0.3), bevel=0.006, gloss=True)


# ---------------------------------------------------------------- 윷놀이: 윷판과 옛이야기 친구들
def pig():
    """도"""
    pink, pale = "#ffc0cd", "#ffdfe5"
    sitting(pink, pale, "#ffaebf")
    for side in (-1, 1):
        cyl((side * 0.22, -0.05, 0.93), 0.12, 0.17, pink, rot=(28, side * 24, 0), top=0.02, bevel=0.025, seg=14)
        ball((side * 0.225, -0.115, 0.92), (0.055, 0.02, 0.06), "#ff9fb4", rot=(28, side * 24, 0), seg=10)
    face(HEAD, HEAD_R, spread=0.17, height=0.03, mouth=None)
    ball((0, -0.34, 0.6), (0.125, 0.09, 0.09), "#ffa3b6", seg=18)
    for side in (-1, 1):
        ball((side * 0.043, -0.425, 0.605), (0.02, 0.012, 0.03), "#c96a80", gloss=True, seg=8)
        arc((side * 0.024, -0.34, 0.495), 0.024, 0.007, INK, 190, 350)
    points = [(math.sin(i * 0.9) * 0.05, 0.26 + i * 0.02, 0.24 + math.cos(i * 0.9) * 0.05) for i in range(10)]
    tube(points, 0.022, "#ffa3b6")


def sapsal():
    """개. 눈을 덮을 만큼 털이 긴 삽살개."""
    fur, light = "#ddc8a6", "#f3e6cd"
    sitting(fur, light, light)
    for side in (-1, 1):
        for i, (x, z, size) in enumerate(((0.33, 0.78, 0.11), (0.37, 0.65, 0.12), (0.35, 0.51, 0.11))):
            ball((side * x, 0.0, z), (size, size * 0.8, size * 1.3), fur if i < 2 else light, rot=(0, side * -12, 0), seg=12)
    snout(light, -0.1, (0.15, 0.12, 0.1))
    face(HEAD, HEAD_R, spread=0.15, height=-0.01, eye=0.05, mouth=None)
    for x, z, lean in ((-0.21, 0.13, 22), (-0.11, 0.17, 10), (0.0, 0.19, 0), (0.11, 0.17, -10), (0.21, 0.13, -22)):
        px, py, pz = surface(HEAD, HEAD_R, x, z)
        ball((px, py, pz), (0.075, 0.05, 0.15), light, rot=(12, lean, 0), seg=12)
    for i in range(5):
        a = math.radians(-60 + i * 30)
        ball((math.sin(a) * 0.17, 0.02, 0.9 + math.cos(a) * 0.05), (0.1, 0.12, 0.09), fur, seg=12)
    ball((0, -0.45, 0.62), (0.05, 0.035, 0.036), INK, gloss=True, seg=10)
    for side in (-1, 1):
        arc((side * 0.028, -0.445, 0.565), 0.028, 0.007, INK, 190, 350)
    ball((0, -0.44, 0.53), (0.03, 0.015, 0.035), "#ff8fa3", gloss=True, seg=8)
    tube([(0.05, 0.24, 0.2), (0.16, 0.36, 0.34), (0.1, 0.32, 0.5)], 0.1, light, taper=lambda t: 0.8 + 0.5 * math.sin(t * 2.8))


def sheep():
    """걸"""
    wool, skin = "#fffaf0", "#ffe0c8"
    ball((0, 0.02, 0.28), (0.27, 0.24, 0.27), wool, seg=18)
    for i in range(14):
        a = i / 14 * math.tau
        ball((math.cos(a) * 0.26, 0.02 + math.sin(a) * 0.23, 0.26 + 0.1 * (-1) ** i), (0.1, 0.1, 0.1), wool, seg=10)
    for side in (-1, 1):
        ball((side * 0.16, -0.2, 0.06), (0.08, 0.13, 0.06), "#e9b898", seg=12)
        ball((side * 0.24, -0.16, 0.3), (0.06, 0.07, 0.11), skin, rot=(-25, side * -28, 0), seg=12)
        ball((side * 0.37, -0.02, 0.7), (0.13, 0.05, 0.065), skin, rot=(0, side * 24, 0), seg=12)
    center, radii = (0, -0.04, 0.65), (0.31, 0.29, 0.28)
    ball(center, radii, skin, seg=22)
    face(center, radii, spread=0.13, height=-0.01, nose="#ff9fae")
    for i in range(9):
        a = i / 9 * math.tau
        ball((math.cos(a) * 0.2, math.sin(a) * 0.17, 0.89), (0.12, 0.11, 0.1), wool, seg=10)
    ball((0, -0.02, 0.96), (0.17, 0.16, 0.12), wool, seg=14)
    for i in range(7):
        a = math.radians(-20 + i / 6 * 220)
        ball((math.cos(a) * 0.3, 0.1, 0.65 + math.sin(a) * 0.26), (0.11, 0.12, 0.11), wool, seg=10)


def calf():
    """윷. 방울을 단 누렁송아지."""
    gold, cream = "#eab676", "#fff1d8"
    sitting(gold, cream, "#8a6a58")
    snout(cream, -0.11, (0.2, 0.12, 0.12))
    face(HEAD, HEAD_R, spread=0.18, height=0.05, mouth=None)
    for side in (-1, 1):
        ball((side * 0.07, -0.465, 0.58), (0.018, 0.01, 0.024), "#b98a72", gloss=True, seg=8)
        ball((side * 0.38, 0.02, 0.8), (0.14, 0.05, 0.075), gold, rot=(0, side * 18, 0), seg=12)
        ball((side * 0.385, -0.02, 0.8), (0.09, 0.03, 0.045), "#ffc2b4", rot=(0, side * 18, 0), seg=10)
        tube([(side * 0.14, 0, 0.93), (side * 0.2, 0, 1.03), (side * 0.17, 0, 1.11)], 0.04, "#fff0cf", gloss=True, taper=lambda t: 1 - t * 0.6)
    arc((0, -0.455, 0.53), 0.05, 0.008, INK, 205, 335)
    for x, z in ((-0.05, 0.28), (0.05, 0.3), (0.0, 0.25)):
        ball(surface(HEAD, HEAD_R, x, z), (0.06, 0.06, 0.08), "#d69c58", seg=10)
    ring((0, 0.0, 0.42), 0.21, 0.03, "#e8637a")
    ball((0, -0.25, 0.36), (0.06, 0.055, 0.06), "#ffd35c", gloss=True, seg=12)
    ball((0, -0.3, 0.34), (0.014, 0.01, 0.02), "#a67a20", gloss=True, seg=6)
    tube([(0, 0.24, 0.2), (0.1, 0.36, 0.26), (0.14, 0.4, 0.12)], 0.028, gold)
    ball((0.145, 0.41, 0.09), (0.045, 0.045, 0.06), "#8a6a58", seg=10)


def pony():
    """모. 갈기를 땋은 조랑말."""
    coat, mane, cream = "#c69a7c", "#7a5a52", "#fbe9d6"
    sitting(coat, cream, mane)
    ears_pointed(coat, "#ffc2b4", x=0.17, z=0.98, w=0.07, h=0.18, lean=8)
    ball((0, -0.24, 0.57), (0.2, 0.2, 0.16), cream, seg=18)
    face(HEAD, HEAD_R, spread=0.18, height=0.07, mouth=None)
    for side in (-1, 1):
        ball((side * 0.065, -0.425, 0.6), (0.018, 0.012, 0.024), "#b98a72", gloss=True, seg=8)
    arc((0, -0.435, 0.53), 0.05, 0.008, INK, 205, 335)
    prism([(0, 0.16), (0.05, 0.02), (0, -0.09), (-0.05, 0.02)], 0.03, cream, pos=(0, -0.325, 0.84), rot=(-28, 0, 0), bevel=0.012)
    for i in range(7):
        a = math.radians(-8 + i * 25)
        ball((0.03 * (-1) ** i, 0.02 + math.sin(a) * 0.31, 0.68 + math.cos(a) * 0.33), (0.085, 0.09, 0.09), mane, seg=12)
    ball((0.05, -0.17, 0.98), (0.09, 0.1, 0.07), mane, rot=(20, 25, 0), seg=12)
    for i in range(3):
        ball((0.02 * i, 0.27 + i * 0.07, 0.3 - i * 0.07), (0.07, 0.08, 0.08), mane, seg=10)
    ring((0, 0.0, 0.42), 0.215, 0.032, "#7fc4a8")
    prism(heart_outline(0.07), 0.04, "#ff8fa3", pos=(0, -0.24, 0.37), bevel=0.012, gloss=True)


def tiger():
    """갓을 쓴 민화 속 호랑이."""
    orange, white, dark = "#ffb766", "#fff8ea", "#4d4558"
    sitting(orange, white, white)
    ears_round(orange, white, x=0.27, z=0.86, r=0.1)
    for side in (-1, 1):
        x, y, z = surface(HEAD, HEAD_R, side * 0.2, -0.13)
        ball((x, y + 0.06, z), (0.15, 0.1, 0.12), white, seg=14)
        for dz, turn in ((0.0, 0), (-0.09, 14)):
            px, py, pz = surface(HEAD, HEAD_R, side * 0.32, dz)
            ball((px, py, pz), (0.055, 0.03, 0.017), dark, rot=(0, side * turn, side * 60), seg=8)
        for dz in (0.24, 0.34):
            ball((side * 0.255, -0.03, dz), (0.03, 0.09, 0.018), dark, seg=8)
    snout(white, -0.09, (0.14, 0.11, 0.09))
    face(HEAD, HEAD_R, spread=0.16, height=0.04, mouth=None)
    ball((0, -0.45, 0.615), (0.045, 0.03, 0.032), "#ff8f9f", gloss=True, seg=10)
    for side in (-1, 1):
        arc((side * 0.028, -0.445, 0.565), 0.028, 0.007, INK, 190, 350)
        tube([(side * 0.1, -0.42, 0.58), (side * 0.27, -0.44, 0.6)], 0.006, dark, sides=5)
    for z, width in ((0.17, 0.055), (0.22, 0.035)):
        px, py, pz = surface(HEAD, HEAD_R, 0, z)
        ball((px, py, pz), (width, 0.02, 0.014), dark, seg=8)
    # 갓
    cyl((0, 0, 0.955), 0.4, 0.025, dark, bevel=0.01, gloss=True, seg=36)
    cyl((0, 0, 1.06), 0.17, 0.2, dark, top=0.145, bevel=0.02, gloss=True, seg=28)
    ring((0, 0, 0.99), 0.172, 0.014, "#8a7fa0", gloss=True)
    for side in (-1, 1):
        for i in range(4):
            ball((side * (0.33 - i * 0.012), -0.17 - i * 0.012, 0.88 - i * 0.075), (0.022,) * 3, ("#e8637a", "#ffd35c")[i % 2], gloss=True, seg=8)
    tube([(0.1, 0.22, 0.12), (0.32, 0.3, 0.14), (0.42, 0.22, 0.3), (0.38, 0.16, 0.46)], 0.05, orange)
    ball((0.375, 0.15, 0.5), (0.055, 0.055, 0.07), dark, seg=10)


def phoenix():
    """봉황"""
    red, gold = "#ff8f7f", "#ffd35c"
    ball((0, 0.02, 0.32), (0.29, 0.28, 0.3), red, seg=22)
    ball((0, -0.09, 0.3), (0.21, 0.2, 0.23), "#fff0c0", seg=16)
    center, radii = (0, -0.05, 0.72), (0.28, 0.26, 0.26)
    ball(center, radii, red, seg=22)
    face(center, radii, spread=0.13, height=0.01, eye=0.042, mouth=None)
    cyl((0, -0.34, 0.68), 0.05, 0.12, gold, rot=(98, 0, 0), top=0.008, bevel=0.012, gloss=True, seg=12)
    for i, (x, lean, c) in enumerate(((-0.08, -22, "#8fd8ff"), (0, 0, gold), (0.08, 22, "#a9ecc0"))):
        tube([(x, -0.03, 0.95), (x * 1.8, -0.02, 1.07), (x * 2.6, 0.02, 1.13)], 0.03, c, gloss=True, taper=lambda t: 0.7 + t * 0.6)
        ball((x * 2.7, 0.02, 1.15), (0.05, 0.04, 0.05), c, gloss=True, seg=10)
    colors = ("#cdb2ff", "#ff9fc4", "#ffb35c", gold, "#a9ecc0", "#8fd8ff", "#9fb4ff")
    for i, c in enumerate(colors):
        a = math.radians(-78 + i * 26)
        tip = (math.sin(a) * 0.62, 0.34, 0.55 + math.cos(a) * 0.5)
        tube([(math.sin(a) * 0.08, 0.2, 0.32), (math.sin(a) * 0.36, 0.33, 0.45 + math.cos(a) * 0.24), tip], 0.075, c, taper=lambda t: 0.6 + t * 0.5)
        ball(tip, (0.12, 0.06, 0.14), c, rot=(0, math.degrees(a), 0), seg=12)
        ball((tip[0], tip[1] - 0.05, tip[2]), (0.055, 0.03, 0.065), "#fffaf0", rot=(0, math.degrees(a), 0), gloss=True, seg=10)
    for side in (-1, 1):
        for i, c in enumerate((red, "#ffb35c", gold)):
            ball((side * (0.3 + i * 0.03), 0.02, 0.4 - i * 0.09), (0.055, 0.12, 0.13 - i * 0.02), c, rot=(12, side * -24, 0), seg=12)
        ball((side * 0.11, -0.18, 0.04), (0.08, 0.12, 0.045), gold, rot=(0, 0, side * 14), gloss=True, seg=12)


def haetae():
    """별빛을 두른 해태"""
    night, light, gold = "#8f8be6", "#e4deff", "#ffe07a"
    sitting(night, light, "#b9b3ff")
    snout(light, -0.09, (0.19, 0.12, 0.11))
    face(HEAD, HEAD_R, spread=0.17, height=0.05, mouth=None, blush_color="#ff9fe0")
    ball((0, -0.455, 0.635), (0.06, 0.035, 0.038), "#5a5490", gloss=True, seg=10)
    for side in (-1, 1):
        arc((side * 0.035, -0.445, 0.575), 0.035, 0.008, INK, 190, 350)
        ball((side * 0.05, -0.44, 0.528), (0.014, 0.012, 0.024), "#ffffff", gloss=True, seg=6)
    # 돌돌 말린 갈기
    for i in range(9):
        a = math.radians(-40 + i / 8 * 260)
        x, z = math.cos(a) * 0.36, 0.68 + math.sin(a) * 0.33
        ball((x, 0.06, z), (0.105, 0.1, 0.105), gold if i % 2 else "#ffc4e4", seg=12)
        ring((x, -0.04, z), 0.045, 0.016, "#fff6d0", rot=(90, 0, 0), gloss=True, seg=12, sides=6)
    cyl((0, -0.1, 1.05), 0.06, 0.2, gold, rot=(10, 0, 0), top=0.02, bevel=0.012, gloss=True, seg=12)
    ring((0, 0, 0.42), 0.225, 0.035, "#ff8fb4", gloss=True)
    ball((0, -0.26, 0.36), (0.065,) * 3, gold, gloss=True, seg=12)
    for x, z, r in ((-0.17, 0.3, 0.035), (0.18, 0.24, 0.045), (0.12, 0.36, 0.025)):
        px, py, pz = surface((0, 0.02, 0.27), (0.27, 0.24, 0.29), x, z - 0.27)
        prism(star_outline(r, r * 0.5), 0.02, "#fff2a0", pos=(px, py, pz), rot=(0, 0, math.degrees(x * 3)), bevel=0.004, gloss=True)
    tube([(0, 0.24, 0.2), (0.12, 0.38, 0.32), (0.04, 0.36, 0.5)], 0.07, night)
    ball((0.03, 0.35, 0.55), (0.1, 0.09, 0.12), gold, seg=12)
    points = [(math.cos(a) * 0.55, math.sin(a) * 0.46, 0.4 + math.cos(a) * 0.1) for a in (i / 28 * math.tau for i in range(28))]
    tube(points, 0.016, "#ffffff", closed=True, gloss=True, sides=6)
    for i, c in enumerate(("#ffe07a", "#9fe8ff", "#ffb3d1")):
        a = i * 2.1 + 3.8
        ball((math.cos(a) * 0.55, math.sin(a) * 0.46, 0.4 + math.cos(a) * 0.1), (0.045,) * 3, c, gloss=True, seg=10)


# ---------------------------------------------------------------- 농구: 운동장 친구들
BALL_AT, BALL_R = (0, 0, 0.5), (0.4, 0.4, 0.4)


def _seam(points, color, thick=0.016, out=1.005):
    """공의 겉면을 따라 도는 줄. points는 공 가운데에서 본 방향이다."""
    result = []
    for x, y, z in points:
        size = math.sqrt(x * x + y * y + z * z)
        result.append((x / size * 0.4 * out, y / size * 0.4 * out, 0.5 + z / size * 0.4 * out))
    return tube(result, thick, color, closed=True, sides=6)


def _wave(turn=0.0, count=48):
    """테니스공과 야구공의 구불구불한 이음선."""
    points = []
    for i in range(count):
        t = i / count * math.tau
        x, y, z = math.cos(t) + 0.33 * math.cos(3 * t), math.sin(t) - 0.33 * math.sin(3 * t), 0.94 * math.sin(2 * t)
        c, s = math.cos(turn), math.sin(turn)
        points.append((x * c - y * s, x * s + y * c, z))
    return points


def tennis():
    ball(BALL_AT, BALL_R, "#dcef84", seg=28)
    _seam(_wave(math.radians(45)), "#ffffff", 0.02)
    face(BALL_AT, BALL_R, spread=0.14, height=0.0, mouth="smile")
    ring((0, 0.0, 0.76), 0.3, 0.035, "#ff9fb5", rot=(8, 0, 0), scale=(1.02, 1.02, 1))
    little_limbs("#c9e06a", x=0.4, arm_z=0.4)


def baseball():
    ball(BALL_AT, BALL_R, "#fffaf2", seg=28)
    for side in (-1, 1):
        # 양옆의 빨간 실밥
        points = [(side * 0.31, -math.cos(a) * 0.255, 0.5 + math.sin(a) * 0.255) for a in (i / 26 * math.tau for i in range(26))]
        tube(points, 0.01, "#ff8f94", closed=True, sides=5)
        for i in range(14):
            a = i / 14 * math.tau
            ball((side * 0.312, -math.cos(a) * 0.255, 0.5 + math.sin(a) * 0.255), (0.035, 0.012, 0.012), "#ff7f86", rot=(0, side * 40, 0), seg=6)
    face(BALL_AT, BALL_R, spread=0.13, height=-0.03, mouth="w", mouth_drop=0.09)
    # 야구 모자
    ball((0, 0.03, 0.76), (0.31, 0.31, 0.2), "#7fb4f0", seg=22)
    ball((0, -0.29, 0.76), (0.22, 0.2, 0.03), "#5f98e0", rot=(-8, 0, 0), seg=18)
    ball((0, 0.03, 0.96), (0.035, 0.035, 0.025), "#ffffff", seg=8)
    prism(star_outline(0.075, 0.037), 0.03, "#ffe28a", pos=(0, -0.265, 0.86), rot=(-38, 0, 0), bevel=0.008, gloss=True)
    little_limbs("#f3e8dc", x=0.4, arm_z=0.38)


def soccer():
    ball(BALL_AT, BALL_R, "#ffffff", seg=28)
    navy = "#6d6a94"
    golden = (1 + math.sqrt(5)) / 2
    tilt = Matrix.Rotation(math.radians(31.7), 3, "X")
    for a in (-1, 1):
        for b in (-golden, golden):
            for point in ((0, a, b), (a, b, 0), (b, 0, a)):
                way = (tilt @ Vector(point)).normalized()
                # 얼굴 자리는 비운다.
                if way.y < -0.75 and abs(way.x) < 0.5 and way.z < 0.6:
                    continue
                spot = Vector(BALL_AT) + way * 0.388
                turn = way.to_track_quat("Z", "Y").to_euler()
                cyl(tuple(spot), 0.135, 0.035, navy, rot=tuple(math.degrees(v) for v in turn), top=0.125, bevel=0.01, seg=5)
    face(BALL_AT, BALL_R, spread=0.14, height=0.0, mouth="open")
    little_limbs(navy, x=0.4, arm_z=0.38)


def rugby():
    brown, cream = "#cf8d63", "#fff4e2"
    ball((0, 0, 0.5), (0.35, 0.34, 0.47), brown, seg=28)
    for z in (-0.3, 0.3):
        r = 0.35 * math.sqrt(1 - (z / 0.47) ** 2)
        ring((0, 0, 0.5 + z), r, 0.024, cream, scale=(1, 0.97, 1), seg=28)
    face((0, 0, 0.5), (0.35, 0.34, 0.47), spread=0.13, height=-0.02, mouth="smile")
    tube([(0, -0.29, 0.75), (0, -0.215, 0.87)], 0.012, cream, sides=6)
    for i in range(4):
        z = 0.76 + i * 0.035
        x, y, zz = surface((0, 0, 0.5), (0.35, 0.34, 0.47), 0, z - 0.5)
        tube([(-0.05, y - 0.004, zz), (0.05, y - 0.004, zz)], 0.011, cream, sides=6)
    # 머리띠
    ring((0, 0.0, 0.68), 0.325, 0.03, "#7fcfb0", scale=(1, 0.97, 1), seg=28)
    little_limbs("#b97a52", x=0.36, arm_z=0.38)


def bowling():
    white, red = "#fffaf4", "#ff7f8f"
    ball((0, 0, 0.33), (0.3, 0.29, 0.34), white, seg=26)
    cyl((0, 0, 0.72), 0.2, 0.32, white, top=0.13, bevel=0.03, seg=26)
    ball((0, 0, 0.95), (0.19, 0.185, 0.2), white, seg=22)
    for z, r in ((0.72, 0.172), (0.79, 0.158)):
        ring((0, 0, z), r, 0.02, red, seg=26, gloss=True)
    face((0, 0, 0.42), (0.295, 0.285, 0.4), spread=0.12, height=0.02, mouth="w", mouth_drop=0.08)
    cyl((0, -0.02, 1.14), 0.12, 0.06, "#ffd35c", top=0.135, bevel=0.01, gloss=True)
    for i in range(5):
        a = i / 5 * math.tau
        cyl((math.cos(a) * 0.115, -0.02 + math.sin(a) * 0.115, 1.2), 0.036, 0.09, "#ffd35c", top=0.004, gloss=True, seg=8)
    little_limbs("#ffe9e2", x=0.3, arm_z=0.42, foot_x=0.13)


def trophy():
    gold, deep = "#ffd45e", "#e9ac3a"
    cyl((0, 0, 0.09), 0.26, 0.16, "#b88a6a", top=0.22, bevel=0.03, seg=28)
    box((0, -0.24, 0.09), (0.2, 0.03, 0.08), "#fff3c4", 0.012, gloss=True)
    cyl((0, 0, 0.24), 0.13, 0.16, deep, top=0.06, bevel=0.015, gloss=True)
    ball((0, 0, 0.62), (0.34, 0.32, 0.33), gold, gloss=True, seg=28)
    cyl((0, 0, 0.82), 0.33, 0.26, gold, top=0.37, bevel=0.03, gloss=True, seg=30)
    ring((0, 0, 0.94), 0.36, 0.035, "#ffe9a0", gloss=True, seg=30)
    ball((0, 0, 0.93), (0.33, 0.33, 0.05), "#d99a35", seg=22)
    face((0, 0, 0.66), (0.345, 0.33, 0.6), spread=0.13, height=0.02, mouth="smile", mouth_drop=0.09)
    for side in (-1, 1):
        ring((side * 0.4, 0, 0.7), 0.15, 0.04, gold, rot=(90, 0, 0), scale=(0.9, 1.1, 1), gloss=True)
    prism(star_outline(0.17, 0.09), 0.09, "#fff0b0", pos=(0, 0, 1.08), bevel=0.03, gloss=True, all_edges=True)
    for side in (-1, 1):
        ball((side * 0.12, -0.24, 0.03), (0.09, 0.12, 0.05), "#ffe9a0", seg=12)


def wing_shoe():
    """날개 달린 운동화"""
    red, white = "#ff8fa8", "#fffaf6"
    box((0, -0.06, 0.09), (0.46, 0.92, 0.16), white, 0.08, seg=4)
    box((0, -0.06, 0.06), (0.48, 0.94, 0.05), "#8fd8ff", 0.024)
    ball((0, -0.27, 0.27), (0.24, 0.29, 0.22), red, seg=22)
    ball((0, 0.12, 0.38), (0.23, 0.28, 0.32), red, seg=22)
    cyl((0, 0.17, 0.62), 0.2, 0.2, white, top=0.215, bevel=0.05, seg=24)
    ball((0, 0.17, 0.7), (0.16, 0.16, 0.03), "#d9728c", seg=16)
    ball((0, -0.44, 0.2), (0.21, 0.15, 0.14), white, seg=18)
    face((0, -0.27, 0.3), (0.25, 0.3, 0.24), spread=0.1, height=0.0, eye=0.04, mouth="w", mouth_drop=0.07)
    for i in range(3):
        y, z = -0.16 + i * 0.05, 0.47 + i * 0.065
        tube([(-0.12, y, z), (0, y - 0.03, z + 0.02), (0.12, y, z)], 0.02, white, sides=7)
    for side in (-1, 1):
        for i, (dy, dz, length) in enumerate(((0.0, 0.16, 0.24), (0.05, 0.04, 0.2), (0.07, -0.07, 0.15))):
            ball((side * (0.27 + i * 0.008), 0.24 + dy, 0.45 + dz), (0.045, length, 0.075), "#ffe9a0" if i == 0 else white, rot=(38 - i * 12, 0, side * -22), seg=12)
        prism(star_outline(0.08, 0.04), 0.03, "#ffd35c", pos=(side * 0.225, 0.02, 0.33), rot=(0, 0, 90), bevel=0.008, gloss=True)


def saturn():
    """고리를 두른 토성"""
    body, band = "#ffcf9f", "#ffb98a"
    ball(BALL_AT, BALL_R, body, seg=28)
    for z, r in ((0.2, 0.05), (-0.22, 0.045)):
        ring((0, 0, 0.5 + z), math.sqrt(0.16 - z * z) - 0.012, r * 0.55, band, seg=28)
    face(BALL_AT, BALL_R, spread=0.14, height=0.04, mouth="w", mouth_drop=0.1, blush_color="#ff9fc4")
    for radius, thick, c in ((0.6, 0.04, "#c9b3ff"), (0.52, 0.03, "#ffe9a0")):
        points = [(math.cos(a) * radius, math.sin(a) * radius * 0.92, 0.44 + math.sin(a) * 0.2 + math.cos(a) * 0.06) for a in (i / 40 * math.tau for i in range(40))]
        tube(points, thick, c, closed=True, gloss=True, sides=8)
    for x, z, r in ((0.3, 0.96, 0.085), (-0.42, 0.9, 0.06)):
        prism(star_outline(r, r * 0.52), 0.04, "#ffe07a", pos=(x, -0.05, z), rot=(0, x * 60, 0), bevel=0.01, gloss=True)
    ball((0.52, -0.28, 0.45), (0.065,) * 3, "#9fe8ff", gloss=True, seg=12)
    ball((-0.12, 0.0, 0.95), (0.12, 0.12, 0.07), "#fff0d8", seg=12)
    little_limbs("#ffb98a", x=0.36, y=-0.2, arm_z=0.24)


def gift():
    """무엇이 들었는지 모르는 선물 상자. 뽑으면 열려서 인형이 나온다."""
    body, lid, ribbon = "#d9c4ff", "#c3a4fb", "#ffe07a"
    box((0, 0, 0.36), (0.66, 0.6, 0.56), body, 0.1, seg=4)
    box((0, 0, 0.68), (0.76, 0.7, 0.18), lid, 0.07, seg=4)
    box((0, 0.02, 0.695), (0.15, 0.73, 0.19), ribbon, 0.035, gloss=True)
    box((0, 0, 0.695), (0.79, 0.15, 0.19), ribbon, 0.035, gloss=True)
    for side in (-1, 1):
        prism(heart_outline(0.2), 0.12, ribbon, pos=(side * 0.17, 0, 0.9), rot=(0, side * 62, 0), bevel=0.045, gloss=True)
        ball((side * 0.33, 0, 0.36), (0.02, 0.075, 0.27), ribbon, gloss=True, seg=12)
    ball((0, 0, 0.82), (0.085, 0.085, 0.075), "#ffd04f", gloss=True, seg=14)
    face((0, 0, 0.36), (0.4, 0.315, 3), spread=0.13, height=0.03, eye=0.05, mouth="open", mouth_drop=0.09)
    little_limbs(lid, x=0.38, arm_z=0.3, foot_x=0.17)


DOLLS = [
    rabbit, bear, cat, shiba, panda, fox, unicorn, moon_rabbit,
    bread, strawberry, pudding, donut, ice_cream, cake, macaron, star_candy,
    octopus, crab, penguin, jellyfish, turtle, whale, seahorse, star_whale,
    duck, frog, ghost, cactus, dino, robot, dragon, alien,
    pig, sapsal, sheep, calf, pony, tiger, phoenix, haetae,
    tennis, baseball, soccer, rugby, bowling, trophy, wing_shoe, saturn,
    gift,
]

if __name__ == "__main__":
    reset()
    results = []
    names, sheet = chosen()
    for maker in DOLLS:
        if names and maker.__name__ not in names:
            continue
        maker()
        results.append(finish(maker.__name__, "dolls", normalize=1.0))
    if sheet:
        contact_sheet(results, sheet)
