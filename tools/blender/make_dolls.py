"""인형 48종과 선물 상자를 만든다.

blender --background --factory-startup --python tools/blender/make_dolls.py [-- 이름 ... 확인용.png]
이름을 주면 그것만 만든다.

얼굴은 겉면(Skin)을 따라 붙인다. 눈은 크고 낮게, 볼은 눈 바깥쪽 아래에, 입은 두 눈 사이에 둔다.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib
from lib import *  # noqa: F403

HEAD = (0, -0.02, 0.66)
HEAD_R = (0.41, 0.36, 0.34)
HEAD_SKIN = Skin(HEAD, HEAD_R, egg(0.08))
WHITE = "#fffaf6"
# 옷을 입힌 인물을 만들 때는 옷 밖으로 나오지 않게 팔다리를 뺀다(make_money.py).
LIMBS = True


def sitting(color, belly=None, paws=None, head=None, arms=True, skin=HEAD_SKIN, pads=None):
    """앉은 자세의 기본 봉제 인형. pads를 주면 발바닥에 젤리를 붙인다."""
    paws = paws or color
    body = Skin((0, 0.03, 0.25), (0.255, 0.23, 0.26), egg(0.1)).build(color, 26)
    if belly:
        patch(body, 0, -0.04, 0.165, 0.155, belly, lift=0.016, seg=26, rings=4)
    for side in (-1, 1) if LIMBS else ():
        foot = Skin((side * 0.185, -0.2, 0.1), (0.108, 0.135, 0.105), rot=(0, 0, side * 14)).build(paws, 20)
        if pads:
            patch(foot, 0, -0.018, 0.05, 0.042, pads, lift=0.008, seg=16, rings=2)
            for x, z in ((-0.047, 0.042), (0, 0.06), (0.047, 0.042)):
                patch(foot, x, z, 0.019, 0.022, pads, lift=0.006, seg=10, rings=2)
        if arms:
            ball((side * 0.235, -0.13, 0.27), (0.072, 0.082, 0.135), paws, rot=(-38, side * -30, 0), seg=18)
    neck_at(0.355, 0.225, 0.21, 0.01)
    return skin.build(head or color, 32)


def ears_round(color, inner, x=0.285, z=0.93, r=0.125):
    for side in (-1, 1):
        ear = Skin((side * x, 0, z), (r, r * 0.6, r), rot=(0, side * 20, 0)).build(color, 20)
        patch(ear, 0, 0.012, r * 0.62, r * 0.62, inner, lift=0.012, seg=18)


def ears_pointed(color, inner, x=0.25, z=0.93, w=0.135, h=0.17, lean=20, tip=0.6):
    for side in (-1, 1):
        ear = Skin((side * x, 0.0, z), (w, w * 0.55, h), drop(tip), (0, side * lean, 0)).build(color, 20)
        patch(ear, 0, h * 0.05, w * 0.5, h * 0.6, inner, lift=0.012, seg=18,
              outline=lambda a: (math.cos(a) * (1 - 0.35 * math.sin(a)), math.sin(a)))


def muzzle(color, z=-0.125, r=(0.145, 0.08, 0.1), nose=INK, mouth="w", size=0.046, skin=HEAD_SKIN, push=0.45, nose_at=0.5):
    """살짝 나온 주둥이. 코와 입까지 그린다."""
    x, y, zz = skin.on(0, z)
    snout = Skin((x, y + r[1] * (1 - push), zz), r).build(color, 24)
    if nose:
        patch(snout, 0, r[2] * nose_at, size, size * 0.72, nose, lift=size * 0.45, gloss=True, seg=18, rings=4,
              outline=lambda a: (math.cos(a) * (1 + 0.16 * math.sin(a)), math.sin(a)))
        patch(snout, 0, r[2] * nose_at, size * 0.26, size * 0.14, "#ffffff", lift=0.002, gloss=True, seg=10, rings=2, at=(-size * 0.3, size * 0.3), base=size * 0.45, floating=True)
    if mouth:
        mouth_on(snout, -r[2] * 0.22, r[0] * 0.21, mouth, line=0.26)
    return snout


def nostrils(snout, color, x=0.05, z=0.02, size=0.018):
    for side in (-1, 1):
        patch(snout, side * x, z, size * 0.8, size * 1.15, color, lift=0.003, gloss=True, seg=12, rings=2)


def look(skin=HEAD_SKIN, spread=0.185, height=-0.035, eye=0.05, mouth=None, drop_by=0.085, **more):
    """앉은 인형의 얼굴."""
    face(skin, spread=spread, height=height, eye=eye, mouth=mouth, mouth_drop=drop_by, **more)


def crown_back(radius=0.36, top=0.345, x=0.0):
    """머리 뒤로 넘어가는 줄에서 각도에 해당하는 [자리]."""
    return lambda degrees: (x, HEAD[1] + math.sin(math.radians(degrees)) * radius, HEAD[2] + math.cos(math.radians(degrees)) * top)


def tail(points, thickness, color, taper=None, sides=14):
    tube(smooth(points), thickness, color, sides=sides, taper=taper)


# ---------------------------------------------------------------- 집게: 동물 친구들
def rabbit(color="#ffe3ea", inner="#ffb3c7"):
    sitting(color, "#fffaf8", pads=inner)
    for side in (-1, 1):
        ear = Skin((side * 0.15, 0.02, 1.13), (0.095, 0.06, 0.25), egg(0.12, 0.3, 0.6), (0, side * 9, 0)).build(color, 20)
        patch(ear, 0, 0.0, 0.052, 0.18, inner, lift=0.012, seg=20)
    look(mouth="w", nose="#ff8fab")
    ball((0, 0.27, 0.2), (0.11, 0.11, 0.11), "#ffffff", seg=18)


def bear():
    color, cream = "#dcab7a", "#fbe9cf"
    sitting(color, cream, pads=cream)
    ears_round(color, cream)
    muzzle(cream)
    look()


def cat():
    color, white = "#cbc5e0", "#fbf9ff"
    head = sitting(color, white, white, pads="#ffb3c7")
    ears_pointed(color, "#ffb3c7")
    for x, w, h in ((-0.085, 0.018, 0.05), (0, 0.02, 0.066), (0.085, 0.018, 0.05)):
        patch(head, x, 0.235 - abs(x) * 0.25, w, h, "#9d94c4", lift=0.006, turn=x * -160, seg=12, rings=2)
    look(mouth="w", nose="#ff8fab")
    for side in (-1, 1):
        for dz, rise in ((-0.075, 0.012), (-0.12, -0.012)):
            tube([head.on(side * 0.35, dz, 0.0), (side * 0.52, -0.2, HEAD[2] + dz + rise * 2)], 0.007, "#ffffff", sides=6)
    tail([(0.1, 0.22, 0.1), (0.3, 0.28, 0.12), (0.42, 0.2, 0.26), (0.36, 0.14, 0.42)], 0.058, color)


def shiba():
    color, cream = "#f4b672", "#fff4e0"
    head = sitting(color, cream, cream, pads="#ffb9a8")
    ears_pointed(color, cream, z=0.92, h=0.155)
    for side in (-1, 1):
        patch(head, side * 0.15, -0.135, 0.17, 0.125, cream, lift=0.012, seg=28, rings=4)
        patch(head, side * 0.15, 0.115, 0.038, 0.026, cream, lift=0.008, turn=side * -14, seg=14, rings=2)
    muzzle(cream, r=(0.13, 0.075, 0.09))
    look(base=0.012)
    ring((0, 0.01, 0.38), 0.215, 0.034, "#ee7488", sides=10)
    ball((0, -0.225, 0.335), (0.045,) * 3, "#ffd35c", gloss=True, seg=14)
    tail([(0, 0.22, 0.24), (0.06, 0.36, 0.36), (0.03, 0.34, 0.5), (-0.07, 0.25, 0.5)], 0.08, color, lambda t: 1.0 - t * 0.25)


def panda():
    white, black = "#fdfaf6", "#6a6379"
    head = sitting(white, None, black)
    belt(Skin((0, 0.03, 0.25), (0.255, 0.23, 0.26), egg(0.1)), 0.125, 0.075, black, lift=0.018)
    ears_round(black, "#8a829b")
    for side in (-1, 1):
        patch(head, side * 0.185, -0.045, 0.098, 0.118, black, lift=0.012, turn=side * 24, seg=24, rings=4)
    muzzle(white, r=(0.11, 0.055, 0.075), size=0.04)
    look(spread=0.178, height=-0.03, eye=0.044, base=0.012, glow="#6f6488")
    tube([(0.19, -0.36, 0.1), (0.42, -0.32, 0.4)], 0.024, "#8fcf7e", sides=10)
    for x, z, turn in ((0.44, 0.31, 80), (0.4, 0.46, 0), (0.49, 0.43, 50)):
        Skin((x, -0.32, z), (0.034, 0.014, 0.075), drop(0.5), (0, turn, 0)).build("#a9e394", 12)


def fox():
    color, white, dark = "#ffa374", "#fff8f0", "#7a5757"
    head = sitting(color, white, dark)
    for side in (-1, 1):
        ear = Skin((side * 0.255, 0.0, 0.97), (0.14, 0.075, 0.215), drop(0.62), (0, side * 17, 0)).build(color, 20)
        patch(ear, 0, 0.0, 0.07, 0.13, dark, lift=0.012, seg=18, outline=lambda a: (math.cos(a) * (1 - 0.35 * math.sin(a)), math.sin(a)))
        patch(head, side * 0.215, -0.135, 0.185, 0.115, white, lift=0.012, turn=side * 20, seg=28, rings=4)
    muzzle(white, r=(0.105, 0.09, 0.075), size=0.042)
    look(base=0.012)
    tail([(0.1, 0.18, 0.1), (0.32, 0.27, 0.12), (0.46, 0.2, 0.3), (0.47, 0.16, 0.42)], 0.12, color, lambda t: 0.6 + 0.55 * math.sin(t * 2.4), sides=18)
    Skin((0.475, 0.15, 0.49), (0.118, 0.118, 0.14), drop(0.55), (0, 4, 0)).build(white, 20)


def unicorn():
    white = "#fdf7ff"
    head = sitting(white, None, "#e4d3ff", pads="#ffc2dc")
    ears_pointed(white, "#ffc2dc", x=0.25, z=0.92, w=0.085, h=0.135, lean=26)
    snout = muzzle("#ffe3ef", r=(0.165, 0.085, 0.1), nose=None, mouth="smile")
    nostrils(snout, "#e6a0bf", 0.055, 0.035)
    look(lash=True)
    horn = Skin((0, -0.12, 1.1), (0.066, 0.066, 0.17), cone(1.0, 0.18, 10), (14, 0, 0)).build("#ffd76e", 18, True)
    for i in range(3):
        z = -0.1 + i * 0.08
        spot = horn.at(0, z / 0.17) * 0.5 + horn.at(math.pi, z / 0.17) * 0.5
        ring(tuple(spot), 0.068 * (0.86 - i * 0.2), 0.011, "#fff3c4", rot=(14, 14, 0), gloss=True, seg=18, sides=6)
    colors = ("#ff9fc4", "#ffc98a", "#fff09a", "#a9ecc0", "#9fd3ff", "#cdb2ff")
    place = crown_back(0.33, 0.32)
    for i, c in enumerate(colors):
        x, y, z = place(14 + i * 25)
        ball((0.035 * (-1) ** i, y, z), (0.1, 0.1, 0.1), c, seg=18)
    # 한쪽으로 흘러내린 앞머리
    for (x, z, size), c in zip(((0.1, 0.27, 1.0), (0.21, 0.225, 0.95), (0.31, 0.14, 0.9), (0.375, 0.03, 0.85), (0.395, -0.08, 0.75)), colors):
        ball(head.on(x, z, -0.005), (0.085 * size, 0.07 * size, 0.08 * size), c, seg=18)
    for i, c in enumerate(colors[::2]):
        tail([(0.05, 0.2, 0.2), (0.2, 0.3, 0.33 - i * 0.055), (0.38 - i * 0.03, 0.27, 0.33 - i * 0.08), (0.46 - i * 0.05, 0.22, 0.2 - i * 0.05), (0.52 - i * 0.05, 0.2, 0.1 - i * 0.02)], 0.062, c, lambda t: 1.0 - 0.5 * t ** 2)


def moon_rabbit():
    rabbit("#d9d4ff", "#ffe48c")
    ring((0, 0.01, 0.38), 0.225, 0.042, "#ffffff", gloss=True, sides=10)
    ball((0, -0.24, 0.35), (0.06, 0.045, 0.06), "#8f9bff", gloss=True, seg=16)
    spot = HEAD_SKIN.on(0, 0.2, 0.01)
    prism(star_outline(0.088, 0.046), 0.035, "#ffe066", pos=spot, rot=(-32, 0, 0), bevel=0.012, gloss=True)
    points = [(math.cos(a) * 0.55, math.sin(a) * 0.48, 0.36 + math.cos(a) * 0.12) for a in (i / 40 * math.tau for i in range(40))]
    tube(points, 0.022, "#ffe066", closed=True, gloss=True, sides=8)
    ball((0.55, 0, 0.48), (0.065,) * 3, "#ffb3d1", gloss=True, seg=16)
    ball((-0.46, -0.26, 0.26), (0.05,) * 3, "#9fe8ff", gloss=True, seg=14)


# ---------------------------------------------------------------- 밀어내기: 간식 친구들
def little_limbs(color, y=-0.12, x=0.3, arm_z=0.34, foot_x=0.15, foot_z=0.055):
    for side in (-1, 1):
        ball((side * x, y, arm_z), (0.062, 0.062, 0.098), color, rot=(0, side * -38, 0), seg=16)
        ball((side * foot_x, y - 0.06, foot_z), (0.09, 0.115, 0.065), color, seg=16)


def bread():
    crust, inside = "#e5a86c", "#fff2d6"
    # 위가 두 갈래로 부푼 식빵 모양
    neck_at(0.235, 0.36, 0.2, -0.01)
    half = [(0, 0.27), (0.06, 0.305), (0.13, 0.335), (0.21, 0.34), (0.29, 0.315), (0.345, 0.255), (0.35, 0.185), (0.315, 0.12), (0.31, 0.0),
            (0.315, -0.2), (0.305, -0.265), (0.27, -0.305), (0.2, -0.32), (0.1, -0.325)]
    half = [(p.x, p.z) for p in smooth([(x, 0, z) for x, z in half], 2)]
    outline = half + [(0, -0.325)] + [(-x, z) for x, z in reversed(half[1:])]
    prism([(x * 1.12, z * 1.1) for x, z in outline], 0.36, crust, pos=(0, 0, 0.44), bevel=0.085)
    prism([(x * 0.92, z * 0.9) for x, z in outline], 0.14, inside, pos=(0, -0.14, 0.44), bevel=0.03)
    face(Skin((0, 0.2, 0.42), (5, 0.413, 5)), spread=0.15, eye=0.049, mouth="open", mouth_drop=0.07)
    little_limbs(crust, x=0.39, arm_z=0.34)
    box((0.13, -0.215, 0.645), (0.14, 0.06, 0.11), "#ffe27a", 0.028, rot=(0, 15, 0), gloss=True)


def strawberry():
    red = "#ff8395"
    berry = Skin((0, 0, 0.43), (0.42, 0.38, 0.39), lambda z: math.sqrt(max(0, 1 - z * z)) * (0.98 - 0.13 * z * z + 0.12 * math.exp(-((z - 0.35) / 0.5) ** 2))).build(red, 32)
    for x, z in ((-0.27, 0.13), (0, 0.17), (0.27, 0.13), (-0.14, 0.235), (0.14, 0.235), (-0.15, -0.235), (0.15, -0.235), (0, -0.28), (-0.36, 0.0), (0.36, 0.0)):
        patch(berry, x, z, 0.014, 0.022, "#fff1b0", lift=0.007, gloss=True, seg=10, rings=2)
    face(berry, spread=0.165, height=-0.02, eye=0.049, mouth="smile", mouth_drop=0.075, blush_color="#ffb7bf")
    for i in range(6):
        a = i * 60
        Skin((math.sin(math.radians(a)) * 0.14, math.cos(math.radians(a)) * 0.14, 0.795), (0.085, 0.16, 0.028), rot=(-14, 0, -a)).build("#93d99a", 16)
    tail([(0, 0, 0.79), (0.0, 0, 0.87), (0.05, 0, 0.93)], 0.03, "#7cc987", sides=10)
    little_limbs("#ff9dab", x=0.38, arm_z=0.3, foot_x=0.14)


def pudding():
    cream, caramel = "#ffe7a6", "#c07f48"
    body = Skin((0, 0, 0.36), (0.42, 0.4, 0.3), cone(1.0, 0.74, 7)).build(cream, 34)
    Skin((0, 0, 0.665), (0.325, 0.31, 0.055), puffy(4)).build(caramel, 32, True)
    for x, z, size in ((-0.24, 0.215, 1.0), (-0.1, 0.235, 0.8), (0.06, 0.205, 1.1), (0.2, 0.235, 0.8)):
        patch(body, x, z, 0.062, 0.085 * size, caramel, lift=0.032, gloss=True, seg=18, rings=4)
    for i in range(5):
        a = math.radians(20 + i * 35)
        ball((math.cos(a) * 0.315, math.sin(a) * 0.3, 0.6), (0.06, 0.05, 0.085), caramel, rot=(0, 0, math.degrees(a) + 90), gloss=True, seg=14)
    face(body, spread=0.155, height=-0.03, eye=0.049, mouth="open", mouth_drop=0.07)
    Skin((0, 0, 0.76), (0.16, 0.16, 0.075), puffy(2.4)).build(WHITE, 22)
    ball((0, 0, 0.86), (0.082,) * 3, "#ff7a8a", gloss=True, seg=18)
    tail([(0, 0, 0.92), (0.015, 0, 0.98), (0.06, 0, 1.03)], 0.013, "#7cbf72", sides=8)
    little_limbs("#ffecba", x=0.4, arm_z=0.29, foot_x=0.16)


def donut():
    dough, icing = "#f0be82", "#ffb5d0"
    neck_at(0.16, 0.32, 0.2, -0.01)
    points = [(math.cos(i / 40 * math.tau) * 0.275, 0, 0.47 + math.sin(i / 40 * math.tau) * 0.275) for i in range(40)]
    tube(points, 0.185, dough, closed=True, sides=18)
    points = [(x * (1 + 0.02 * math.sin(i * 0.95)), y - 0.045, 0.47 + (z - 0.47) * (1 + 0.02 * math.sin(i * 0.95))) for i, (x, y, z) in enumerate(points)]
    tube(points, 0.168, icing, closed=True, sides=18, gloss=True)
    sprinkles = ("#fff3a8", "#9fe3ff", "#b7f0b4", "#ffffff", "#c9adff")
    for i in range(11):
        a = math.radians(8 + i * 16.4)
        r = 0.275 + (0.075 if i % 2 else -0.045)
        ball((math.cos(a) * r, -0.2, 0.47 + math.sin(a) * r), (0.034, 0.014, 0.014), sprinkles[i % 5], rot=(0, i * 47, 0), gloss=True, seg=10)
    icing_skin = Relief((0, -0.045, 0.47), lambda x, z: math.sqrt(max(0.0, 0.17 ** 2 - (math.hypot(x, z) - 0.275) ** 2)))
    face(icing_skin, spread=0.205, height=-0.105, eye=0.047, mouth="w", mouth_drop=0.125, blush_color="#ff86ac")
    little_limbs(dough, x=0.43, arm_z=0.42, foot_x=0.15)


def ice_cream():
    waffle, mint = "#f0c288", "#bfefdf"
    neck_at(0.42, 0.27, 0.27)
    Skin((0, 0, 0.25), (0.265, 0.265, 0.25), cone(0.22, 1.0, 12)).build(waffle, 28)
    for z, r in ((0.13, 0.135), (0.24, 0.183), (0.35, 0.228)):
        ring((0, 0, z), r, 0.012, "#d9a263", sides=6, seg=28)
    scoop = Skin((0, 0, 0.67), (0.37, 0.335, 0.3), egg(0.06)).build(mint, 32)
    for i in range(11):
        a = i / 11 * math.tau
        ball((math.cos(a) * 0.29, math.sin(a) * 0.265, 0.475), (0.095, 0.09, 0.07), mint, seg=16)
    face(scoop, spread=0.155, height=-0.02, eye=0.047, mouth="smile", mouth_drop=0.07)
    for i, (x, z) in enumerate(((-0.24, 0.15), (-0.09, 0.2), (0.1, 0.19), (0.25, 0.13))):
        patch(scoop, x, z, 0.03, 0.017, "#8d6250", lift=0.014, turn=i * 50, gloss=True, seg=12, rings=2)
    Skin((0, 0, 1.0), (0.2, 0.19, 0.15), egg(0.1)).build("#ffd1e0", 24)
    ball((0, 0, 1.17), (0.085,) * 3, "#ff7c8d", gloss=True, seg=18)
    for side in (-1, 1):
        ball((side * 0.3, -0.12, 0.38), (0.055, 0.055, 0.09), mint, rot=(0, side * -42, 0), seg=16)


def cake():
    outline = [(-0.38, -0.3), (0.38, -0.3), (0.0, 0.42)]
    neck_at(0.215, 0.4, 0.33, -0.02)

    def slab(z, height, color, grow=1.0, bevel=0.035):
        prism([(x * grow, y * grow) for x, y in outline], height, color, pos=(0, 0, z), rot=(-90, 0, 0), bevel=bevel, all_edges=True)

    slab(0.12, 0.14, "#ffe9b0")
    slab(0.215, 0.07, "#ff9fb4", 1.01, 0.02)
    slab(0.4, 0.34, "#ffe9b0")
    slab(0.62, 0.14, WHITE, 1.08, 0.055)
    for x, z in ((-0.31, 0.54), (-0.105, 0.565), (0.105, 0.55), (0.31, 0.56)):
        ball((x, -0.3, z), (0.1, 0.045, 0.075), WHITE, seg=18)
    face(Skin((0, 0.1, 0.385), (5, 0.402, 5)), spread=0.15, height=0.0, eye=0.045, mouth="w", mouth_drop=0.065)
    Skin((0, -0.08, 0.71), (0.2, 0.19, 0.075), puffy(2.4)).build(WHITE, 22)
    Skin((0, -0.08, 0.85), (0.135, 0.13, 0.135), lambda z: math.sqrt(max(0, 1 - z * z)) * (1 + 0.14 * z)).build("#ff7486", 22, True)
    for i in range(5):
        ball((math.sin(i * 1.256) * 0.06, -0.08 + math.cos(i * 1.256) * 0.06, 0.975), (0.042, 0.064, 0.016), "#93d99a", rot=(-15, 0, -i * 72), seg=12)
    little_limbs("#ffecc0", y=-0.2, x=0.42, arm_z=0.3, foot_x=0.17)


def macaron():
    def shell(z, height, radius, color, up, seg=34):
        dome = lambda v: max(0.0, 1 - ((v * up + 1) / 2) ** 2.2) ** 0.5
        return Skin((0, 0, z), (radius, radius * 0.96, height), dome).build(color, seg)

    def frill(z, radius, color):
        for i in range(26):
            a = i / 26 * math.tau
            ball((math.cos(a) * radius, math.sin(a) * radius * 0.96, z), (0.034, 0.034, 0.024), color, seg=8)

    pink, cream, blue = "#ffbdd0", "#fffaf0", "#b9e9ff"
    shell(0.13, 0.1, 0.37, pink, -1)
    frill(0.215, 0.35, pink)
    cyl((0, 0, 0.255), 0.335, 0.07, cream, bevel=0.03, seg=32)
    frill(0.3, 0.35, pink)
    top = Skin((0, 0, 0.5), (0.39, 0.375, 0.21), lambda v: max(0.0, 1 - abs(v) ** (3.2 if v > 0 else 9)) ** 0.42).build(pink, 34)
    face(top, spread=0.16, height=-0.02, eye=0.047, mouth="w", mouth_drop=0.068, blush_color="#ff86a4")
    shell(0.735, 0.05, 0.2, blue, -1, 26)
    cyl((0, 0, 0.79), 0.185, 0.05, cream, bevel=0.02, seg=26)
    shell(0.86, 0.06, 0.2, blue, 1, 26)
    cyl((0, 0, 0.93), 0.1, 0.07, "#ffd35c", top=0.118, bevel=0.015, gloss=True)
    for i in range(5):
        a = i / 5 * math.tau - math.pi / 2
        cyl((math.cos(a) * 0.1, math.sin(a) * 0.1, 0.99), 0.045, 0.1, "#ffd35c", top=0.006, gloss=True, seg=10)
        ball((math.cos(a) * 0.1, math.sin(a) * 0.1, 1.04), (0.022,) * 3, ("#ff7fa8", "#7fd0ff")[i % 2], gloss=True, seg=10)
    little_limbs("#ffcfdc", x=0.38, arm_z=0.4)


def star_candy():
    yellow = "#ffe883"
    neck_at(0.29, 0.33, 0.22)
    belly = soft_star((0, 0, 0.47), 0.55, 0.35, 0.27, yellow)
    face(belly, spread=0.14, height=-0.005, eye=0.048, mouth="open", mouth_drop=0.068)
    for i, c in enumerate(("#ffb0d0", "#aee6ff", "#c9b3ff", "#b9f3c4", "#ffd09a")):
        a = i / 5 * math.tau
        ball((math.sin(a) * 0.5, 0, 0.47 + math.cos(a) * 0.5), (0.085, 0.085, 0.085), c, gloss=True, seg=18)
    points = [(math.cos(a) * 0.6, math.sin(a) * 0.45, 0.4 + math.sin(a) * 0.2) for a in (i / 40 * math.tau for i in range(40))]
    tube(points, 0.018, "#ffffff", closed=True, gloss=True, sides=8)
    for i, c in enumerate(("#ff9ac0", "#8fd8ff", "#fff3a8")):
        a = i * 2.1 + 3.7
        ball((math.cos(a) * 0.6, math.sin(a) * 0.45, 0.4 + math.sin(a) * 0.2), (0.05,) * 3, c, gloss=True, seg=14)


# ---------------------------------------------------------------- 빨래집게: 바다 친구들
def octopus():
    color, pale = "#ffa598", "#ffd0c6"
    head = Skin((0, 0, 0.6), (0.4, 0.37, 0.37), egg(0.1, -0.3, 0.45)).build(color, 32)
    look(head, spread=0.17, height=-0.075, eye=0.051, blush_color="#ff7f92")
    x, y, z = head.on(0, -0.165, 0.012)
    ring((0, y, z), 0.034, 0.022, pale, rot=(96, 0, 0), seg=16, sides=8)
    patch(head, 0, -0.165, 0.024, 0.024, "#b5405e", lift=0.004, base=0.012, gloss=True, seg=12, rings=2)
    for i in range(8):
        a = (i + 0.5) / 8 * math.tau
        dx, dy = math.cos(a), math.sin(a)
        tail([(dx * 0.16, dy * 0.15, 0.36), (dx * 0.27, dy * 0.25, 0.17), (dx * 0.38, dy * 0.35, 0.085), (dx * 0.48, dy * 0.45, 0.12), (dx * 0.49, dy * 0.46, 0.2)],
             0.09, color, lambda t: 1.05 - t * 0.5, 12)
    for x, z, r in ((-0.17, 0.2, 0.045), (0.03, 0.27, 0.05), (0.2, 0.17, 0.035)):
        patch(head, x, z, r, r * 0.8, pale, lift=0.006, seg=16, rings=2)


def crab():
    color, pale = "#ff958c", "#ffdcd0"
    shell = Skin((0, 0, 0.36), (0.43, 0.34, 0.29), egg(0.05)).build(color, 32)
    patch(shell, 0, -0.2, 0.25, 0.09, pale, lift=0.012, seg=28, rings=4)
    look(shell, spread=0.165, height=0.02, eye=0.05, mouth="open", drop_by=0.075, blush_color="#ff7488")
    for side in (-1, 1):
        tube(smooth([(side * 0.13, -0.08, 0.6), (side * 0.15, -0.1, 0.7), (side * 0.19, -0.1, 0.76)]), 0.022, color, sides=10)
        ball((side * 0.2, -0.1, 0.79), (0.05,) * 3, "#ffc1b6", seg=16)
        tail([(side * 0.36, -0.08, 0.36), (side * 0.5, -0.12, 0.42), (side * 0.53, -0.15, 0.56)], 0.055, color)
        # 벌린 집게발
        ball((side * 0.53, -0.17, 0.62), (0.09, 0.08, 0.085), color, seg=18)
        tail([(side * 0.56, -0.17, 0.62), (side * 0.655, -0.17, 0.7), (side * 0.645, -0.17, 0.815), (side * 0.56, -0.17, 0.87)], 0.085, color, lambda t: 1.0 - 0.72 * t ** 1.6, 16)
        tail([(side * 0.5, -0.17, 0.63), (side * 0.43, -0.17, 0.7), (side * 0.43, -0.17, 0.78), (side * 0.475, -0.17, 0.825)], 0.062, color, lambda t: 1.0 - 0.68 * t ** 1.6, 14)
        for i in range(3):
            tail([(side * 0.3, 0.02 + i * 0.1 - 0.08, 0.22), (side * 0.45, 0.04 + i * 0.12 - 0.1, 0.19), (side * 0.51, 0.05 + i * 0.13 - 0.1, 0.05)], 0.038, color, lambda t: 1.0 - t * 0.3, 10)


def penguin():
    navy, white, orange = "#8ba9e0", "#ffffff", "#ffbe5c"
    body = Skin((0, 0, 0.45), (0.37, 0.34, 0.45), egg(0.12, -0.45, 0.6)).build(navy, 34)
    patch(body, 0, -0.22, 0.25, 0.225, white, lift=0.014, seg=30, rings=5)
    for side in (-1, 1):
        patch(body, side * 0.125, 0.135, 0.148, 0.145, white, lift=0.014, seg=26, rings=4)
        Skin((side * 0.385, -0.01, 0.36), (0.055, 0.12, 0.19), drop(0.3), (0, side * -24, 0)).build(navy, 18)
        ball((side * 0.14, -0.2, 0.045), (0.1, 0.15, 0.052), orange, rot=(0, 0, side * 14), seg=18)
    look(body, spread=0.15, height=0.145, eye=0.05, base=0.014)
    beak = Skin(body.on(0, 0.075, 0.018), (0.056, 0.052, 0.034)).build(orange, 16)
    mouth_on(beak, -0.004, 0.02, "smile", "#d98a2e", line=0.16)
    belt(body, -0.07, 0.06, "#ff9aac", lift=0.052)
    Skin((0.2, -0.375, 0.265), (0.07, 0.035, 0.125), cone(0.85, 0.6, 5), (8, -10, 0)).build("#ff9aac", 20)
    Skin(body.on(0.17, -0.07, 0.045), (0.066, 0.05, 0.066), puffy(2.5)).build("#ff86a0", 18)


def jellyfish():
    color, pale = "#d9c2ff", "#ecdfff"
    neck_at(0.43, 0.27, 0.26)
    bell = Skin((0, 0, 0.7), (0.41, 0.39, 0.33), egg(0.06, -0.2, 0.4)).build(color, 32)
    for i in range(12):
        a = i / 12 * math.tau
        ball((math.cos(a) * 0.35, math.sin(a) * 0.33, 0.51), (0.11, 0.11, 0.075), pale, seg=16)
    face(bell, spread=0.165, height=0.0, eye=0.05, mouth="smile", mouth_drop=0.075, blush_color="#ff9fd0")
    for i in range(7):
        a = i / 7 * math.tau + 0.3
        x, y = math.cos(a) * 0.21, math.sin(a) * 0.2
        points = [(x * (1 + k * 0.05) + math.sin(k * 1.35 + i) * 0.04, y, 0.5 - k * 0.09) for k in range(6)]
        tail(points, 0.046, ("#ffc6e6", "#bfe3ff", "#ecdfff")[i % 3], lambda t: 1 - t * 0.35, 10)
    for x, z, r in ((-0.2, 0.18, 0.04), (0.02, 0.245, 0.045), (0.21, 0.16, 0.032)):
        patch(bell, x, z, r, r * 0.75, "#ffffff", lift=0.006, seg=16, rings=2)


def turtle():
    skin, shell = "#b3e5aa", "#7cc9a0"
    dome = Skin((0, 0.1, 0.35), (0.41, 0.36, 0.31), egg(0.04)).build(shell, 30)
    ring((0, 0.08, 0.25), 0.385, 0.05, "#ffecb8", scale=(1.06, 0.98, 1), seg=36, sides=10)
    for a, z, size in ((90, 0.93, 0.1), (0, 0.55, 0.085), (60, 0.5, 0.085), (120, 0.5, 0.085), (180, 0.55, 0.085)):
        patch(dome, 0, 0, size, size, "#a9e6c2", lift=0.02, seg=18, way=(math.radians(a), z))
    head = Skin((0, -0.24, 0.47), (0.31, 0.27, 0.26), egg(0.08)).build(skin, 30)
    face(head, spread=0.14, height=-0.015, eye=0.043, mouth="smile", mouth_drop=0.065)
    for side in (-1, 1):
        Skin((side * 0.38, -0.12, 0.13), (0.17, 0.11, 0.065), rot=(0, side * 20, side * -30)).build(skin, 18)
        ball((side * 0.27, 0.34, 0.1), (0.1, 0.12, 0.065), skin, seg=16)
    ball((0.15, -0.25, 0.72), (0.045, 0.035, 0.045), "#ffe07a", seg=12)
    for i in range(5):
        a = i / 5 * math.tau
        ball((0.15 + math.cos(a) * 0.062, -0.255, 0.72 + math.sin(a) * 0.062), (0.04, 0.022, 0.04), "#ffc4da", seg=12)


def _whale(blue, belly, fin, base_z=0.37, **more):
    body = Skin((0, 0, base_z), (0.43, 0.45, 0.35), egg(0.05)).build(blue, 34)
    patch(body, 0, -0.225, 0.33, 0.165, belly, lift=0.014, seg=34, rings=5)
    face(body, spread=0.2, height=0.0, eye=0.049, mouth=None, **more)
    mouth_on(body, -0.1, 0.036, "smile")
    for side in (-1, 1):
        Skin((side * 0.44, -0.02, base_z - 0.15), (0.17, 0.1, 0.05), rot=(0, side * 30, side * -15)).build(fin, 18)
        Skin((side * 0.13, 0.55, base_z + 0.35), (0.17, 0.1, 0.06), rot=(0, side * -28, side * 25)).build(fin, 18)
    tail([(0, 0.3, base_z), (0, 0.46, base_z + 0.1), (0, 0.54, base_z + 0.32)], 0.14, blue, lambda t: 1.2 - t * 0.7)
    return body


def whale():
    _whale("#97cff8", "#f4fbff", "#97cff8")
    for side in (-1, 1):
        tail([(0, -0.02, 0.68), (side * 0.03, -0.02, 0.8), (side * 0.12, -0.02, 0.86), (side * 0.19, -0.02, 0.79)], 0.055, "#eaf8ff", lambda t: 0.8 + 0.3 * t, 14)


def seahorse():
    gold, belly, coral = "#ffd07c", "#fff4cc", "#ffaaa2"
    neck_at(0.58, 0.215, 0.215, 0.05)
    points = [(0, 0.05, 0.72), (0, 0.06, 0.55), (0, -0.01, 0.38), (0, 0.03, 0.2), (0, 0.17, 0.09), (0, 0.31, 0.12), (0, 0.33, 0.25), (0, 0.23, 0.27), (0, 0.22, 0.19)]
    thick = lambda t: 0.85 + 0.5 * math.sin(min(t, 0.5) / 0.5 * math.pi) - max(0, t - 0.32) * 0.85
    tail(points, 0.165, gold, thick, 22)
    # 몸통 굵기에 맞춘 배의 줄무늬
    line = smooth(points)
    round_at = [(p, 0.165 * thick(i / (len(line) - 1))) for i, p in enumerate(line)]
    front = Relief((0, 0, 0), lambda x, z: max(math.sqrt(max(0.0, r * r - x * x - (z - p.z) ** 2)) - p.y for p, r in round_at))
    for i in range(4):
        patch(front, 0, 0.52 - i * 0.088, 0.125 - abs(i - 1.2) * 0.014, 0.034, belly, lift=0.018, seg=20, rings=4)
    head = Skin((0, -0.05, 0.84), (0.31, 0.29, 0.27), egg(0.08)).build(gold, 30)
    x, y, z = head.on(0, -0.1)
    tube([(0, y + 0.05, z), (0, y - 0.07, z - 0.01)], 0.058, gold, sides=16)
    ring((0, y - 0.085, z - 0.012), 0.042, 0.024, belly, rot=(86, 0, 0), seg=18, sides=8)
    look(head, spread=0.155, height=-0.01, eye=0.047, blush_color="#ff9f9f")
    for i in range(5):
        a = math.radians(38 + i * 27)
        ball((0, -0.05 + math.sin(a) * 0.28, 0.84 + math.cos(a) * 0.27), (0.04, 0.07, 0.07), coral, rot=(-math.degrees(a), 0, 0), seg=14)
    for side in (-1, 1):
        prism(heart_outline(0.13), 0.05, coral, pos=(side * 0.225, 0.1, 0.45), rot=(0, side * 60, side * 35), bevel=0.02)
    cyl((0, -0.07, 1.115), 0.095, 0.07, "#fff0a0", top=0.112, bevel=0.012, gloss=True)
    for i in range(5):
        a = i / 5 * math.tau - math.pi / 2
        ball((math.cos(a) * 0.098, -0.07 + math.sin(a) * 0.098, 1.17), (0.03, 0.03, 0.045), "#fff0a0", gloss=True, seg=12)


def star_whale():
    body = _whale("#9691e8", "#e2daff", "#b3aef6", 0.4, blush_color="#ff9fe0", glow="#a08fe0")
    for i, (x, z, r) in enumerate(((-0.22, 0.2, 0.05), (0.06, 0.25, 0.058), (0.27, 0.16, 0.042), (-0.07, 0.17, 0.03), (-0.35, 0.09, 0.035))):
        tilt = math.degrees(math.asin(z / 0.35))
        prism(star_outline(r, r * 0.52), 0.022, ("#fff2a0", "#ffd0f0", "#b0f0ff")[i % 3], pos=body.on(x, z, 0.004), rot=(-tilt, 0, math.degrees(math.asin(x / 0.45))), bevel=0.007, gloss=True)
    points = [(math.cos(a) * 0.36, math.sin(a) * 0.32 + 0.02, 0.87 + math.cos(a) * 0.05) for a in (i / 36 * math.tau for i in range(36))]
    tube(points, 0.022, "#ffe98a", closed=True, gloss=True, sides=8)
    ball((0, 0.02, 0.89), (0.1,) * 3, "#ffc4e4", gloss=True, seg=18)


# ---------------------------------------------------------------- 사격: 신비한 친구들
def duck():
    yellow, orange = "#ffe68c", "#ffb260"
    neck_at(0.42, 0.265, 0.27, 0.01)
    Skin((0, 0.05, 0.26), (0.32, 0.34, 0.26), egg(0.08)).build(yellow, 28)
    head = Skin((0, -0.05, 0.68), (0.36, 0.33, 0.31), egg(0.08)).build(yellow, 32)
    look(head, spread=0.17, height=0.0, eye=0.05)
    x, y, z = head.on(0, -0.085)
    beak = Skin((0, y + 0.012, z), (0.105, 0.085, 0.05), puffy(2.4)).build(orange, 24)
    stroke(beak, [(-0.07, 0.012), (-0.035, -0.006), (0, -0.01), (0.035, -0.006), (0.07, 0.012)], 0.006, "#e08a35")
    for side in (-1, 1):
        Skin((side * 0.325, 0.05, 0.29), (0.07, 0.19, 0.135), egg(0.0), (18, side * -10, 0)).build("#ffdc6e", 18)
        ball((side * 0.15, -0.26, 0.04), (0.1, 0.13, 0.045), orange, rot=(0, 0, side * 15), seg=16)
    Skin((0, 0.4, 0.36), (0.09, 0.08, 0.13), drop(0.5), (-55, 0, 0)).build(yellow, 16)
    for x, lean in ((-0.03, -22), (0.03, 20)):
        Skin((x * 1.6, -0.05, 1.03), (0.036, 0.036, 0.09), drop(0.4), (0, lean, 0)).build(yellow, 12)


def frog():
    green, pale = "#aee296", "#f1fbdf"
    skin = Skin((0, -0.02, 0.62), (0.44, 0.36, 0.3), egg(0.05))
    head = sitting(green, pale, skin=skin)
    for side in (-1, 1):
        bulb = Skin((side * 0.215, -0.08, 0.89), (0.135, 0.125, 0.13)).build(green, 24)
        patch(bulb, 0, 0.004, 0.103, 0.103, "#ffffff", lift=0.014, gloss=True, seg=24, rings=4)
        eye_on(bulb, side * -0.008, 0.0, 0.08, base=0.014, wide=0.92)
        cheek_on(head, side * 0.285, -0.03, 0.055)
    mouth_on(head, 0.0, 0.058, "smile", line=0.17)
    for side in (-1, 1):
        patch(head, side * 0.028, 0.1, 0.009, 0.011, "#7fb868", lift=0.003, gloss=True, seg=10, rings=2)
        Skin((side * 0.075, -0.25, 0.335), (0.062, 0.04, 0.085), drop(0.45), (0, side * -90, 0)).build("#ff9aac", 16)
    ball((0, -0.265, 0.335), (0.035, 0.035, 0.035), "#ff7f96", seg=14)


class Sheet(Skin):
    """아랫단이 물결치는 천"""

    def at(self, angle, z):
        point = super().at(angle, z)
        flow = min(1.0, max(0.0, -0.25 - z) / 0.55)
        wave = math.cos(angle * 7 + math.pi / 2) * flow * flow
        out = 1 + 0.12 * wave
        return Vector((point.x * out, point.y * out, point.z - 0.05 * wave * (1 if z > -0.97 else 0.4)))


def ghost():
    white, lilac = "#f8f5ff", "#a08ee0"
    sheet = Sheet((0, 0, 0.5), (0.4, 0.37, 0.48), lambda z: math.sqrt(max(0, 1 - z * z)) if z > 0.15 else (0.989 + 0.05 * (0.15 - z)) * (1.0 if z > -0.8 else max(0.0, 1 - ((-0.8 - z) / 0.2) ** 2) ** 0.5)).build(white, 56)
    face(sheet, spread=0.155, height=0.09, eye=0.052, mouth="open", mouth_drop=0.075, blush_color="#d3b9ff")
    for side in (-1, 1):
        ball((side * 0.41, -0.12, 0.5), (0.11, 0.075, 0.07), white, rot=(0, side * -28, 0), seg=18)
    Skin((0.09, 0, 0.975), (0.24, 0.24, 0.028), puffy(2.2), (0, 12, 0)).build(lilac, 28)
    Skin((0.13, 0, 1.12), (0.145, 0.145, 0.17), cone(1.0, 0.12, 14), (0, 12, 0)).build(lilac, 24)
    ball((0.168, 0, 1.3), (0.035,) * 3, "#ffd976", gloss=True, seg=12)
    ring((0.103, 0, 1.02), 0.135, 0.022, "#ffd976", rot=(0, 12, 0), seg=26, sides=8)


def cactus():
    green, light = "#9bdaa9", "#d6f5d6"
    Skin((0, 0, 0.14), (0.275, 0.275, 0.14), cone(0.8, 1.0, 12)).build("#f5ad8b", 28)
    ring((0, 0, 0.265), 0.27, 0.042, "#f9c2a5", seg=30, sides=10)
    body = Skin((0, 0, 0.62), (0.315, 0.29, 0.4), egg(0.05)).build(green, 32)
    for x, z in ((-0.15, 0.2), (0.0, 0.25), (0.15, 0.2), (-0.08, 0.31), (0.08, 0.31), (-0.25, 0.04), (0.25, 0.04), (-0.12, -0.2), (0.12, -0.2), (0.0, -0.24), (-0.24, -0.17), (0.24, -0.17)):
        patch(body, x, z, 0.008, 0.02, light, lift=0.008, turn=x * -60, seg=8, rings=2)
    face(body, spread=0.14, height=0.02, eye=0.046, mouth="w", mouth_drop=0.07)
    for side, z in ((-1, 0.53), (1, 0.62)):
        tail([(side * 0.26, 0, z), (side * 0.4, 0, z + 0.01), (side * 0.45, 0, z + 0.09), (side * 0.45, 0, z + 0.19)], 0.078, green, sides=16)
    ball((0.02, -0.02, 1.03), (0.05, 0.05, 0.04), "#ffe98a", seg=14)
    for i in range(6):
        a = i / 6 * math.tau
        ball((0.02 + math.cos(a) * 0.085, -0.02 + math.sin(a) * 0.085, 1.025), (0.06, 0.06, 0.032), "#ffaccd", seg=14)


def dino():
    mint, belly, spike = "#a9e6d6", "#fff8dd", "#ffb39b"
    sitting(mint, belly, pads=spike)
    snout = muzzle(mint, z=-0.12, r=(0.2, 0.1, 0.115), nose=None, mouth="smile", push=0.4)
    nostrils(snout, "#6fb5a3", 0.05, 0.055, 0.015)
    look(spread=0.2, height=0.0)
    place = crown_back(0.35, 0.34)
    for i in range(5):
        a = 4 + i * 29
        x, y, z = place(a)
        Skin((0, y, z), (0.06, 0.085, 0.1), drop(0.6), (-a, 0, 0)).build(spike, 16)
    tail([(0, 0.15, 0.15), (0.08, 0.36, 0.1), (0.24, 0.48, 0.1), (0.36, 0.46, 0.16)], 0.14, mint, lambda t: 1 - t * 0.62, 16)


def robot():
    body, trim, light = "#bfd8f2", "#ffbcaf", "#a8fff0"
    neck_at(0.42, 0.215, 0.18)
    for side in (-1, 1):
        lib._eyes.append(Vector((side * 0.14, -0.31, 0.7)))
    box((0, 0, 0.27), (0.44, 0.36, 0.34), body, 0.11, seg=5)
    box((0, -0.17, 0.27), (0.27, 0.06, 0.18), "#f6fbff", 0.028, gloss=True, seg=4)
    prism(heart_outline(0.062), 0.025, "#ff8fa3", pos=(0, -0.205, 0.275), bevel=0.009, gloss=True)
    box((0, -0.01, 0.7), (0.74, 0.54, 0.5), body, 0.18, seg=6)
    box((0, -0.255, 0.69), (0.58, 0.08, 0.34), "#5f6a8c", 0.039, gloss=True, seg=5)
    screen = Skin((0, 0.7, 0.68), (5, 1.0, 5))
    for side in (-1, 1):
        patch(screen, side * 0.14, 0.02, 0.058, 0.074, light, lift=0.008, seg=24)
        patch(screen, side * 0.14, 0.02, 0.021, 0.025, "#ffffff", lift=0.003, seg=14, rings=2, at=(-0.018, 0.028), base=0.009, floating=True)
        patch(screen, side * 0.14, 0.02, 0.01, 0.011, "#ffffff", lift=0.003, seg=10, rings=2, at=(0.02, -0.03), base=0.009, floating=True)
        cheek_on(screen, side * 0.21, -0.065, 0.036, "#ff9fb8")
        cyl((side * 0.385, 0, 0.7), 0.1, 0.09, trim, rot=(0, 90, 0), bevel=0.028, seg=24)
        tail([(side * 0.2, -0.02, 0.36), (side * 0.32, -0.07, 0.31), (side * 0.36, -0.1, 0.22)], 0.05, trim, sides=12)
        ball((side * 0.365, -0.11, 0.19), (0.075,) * 3, body, seg=18)
        box((side * 0.13, -0.06, 0.065), (0.19, 0.28, 0.13), trim, 0.06, seg=4)
    mouth_on(screen, -0.055, 0.026, "smile", light, line=0.27)
    tube([(0, 0, 0.93), (0, 0, 1.05)], 0.02, "#9aa5c2", sides=10)
    ball((0, 0, 1.09), (0.062,) * 3, "#ffd976", gloss=True, seg=18)


def dragon():
    pink, belly, gold = "#ffabc0", "#fff3d8", "#ffd976"
    head = sitting(pink, belly, pads=gold)
    snout = muzzle("#ffc6d4", z=-0.125, r=(0.165, 0.095, 0.1), nose=None, mouth="smile")
    nostrils(snout, "#e07f9d", 0.05, 0.045, 0.016)
    look()
    for side in (-1, 1):
        tail([(side * 0.17, 0.02, 0.94), (side * 0.23, 0.04, 1.05), (side * 0.215, 0.02, 1.16)], 0.052, gold, lambda t: 1 - t * 0.55, 12)
        Skin((side * 0.41, 0.0, 0.78), (0.075, 0.045, 0.13), drop(0.5), (0, side * 68, 0)).build("#ffc6d4", 16)
        wing = [(0.0, -0.06), (0.05, 0.12), (0.16, 0.27), (0.3, 0.33), (0.42, 0.3), (0.38, 0.22), (0.39, 0.13), (0.3, 0.1), (0.26, 0.02), (0.17, 0.02), (0.1, -0.06)]
        prism([(p.x * side, p.y) for p in smooth([(x, z, 0) for x, z in wing], 3)][::side], 0.06, gold, pos=(side * 0.15, 0.25, 0.36), rot=(0, 0, side * 16), bevel=0.026)
    place = crown_back(0.35, 0.34)
    for i in range(4):
        a = 12 + i * 33
        x, y, z = place(a)
        Skin((0, y, z), (0.045, 0.06, 0.08), drop(0.6), (-a, 0, 0)).build(gold, 14)
    tail([(0, 0.15, 0.15), (-0.12, 0.36, 0.1), (-0.34, 0.4, 0.13), (-0.46, 0.28, 0.24)], 0.12, pink, lambda t: 1 - t * 0.62, 16)
    prism(heart_outline(0.1), 0.06, gold, pos=(-0.48, 0.24, 0.34), bevel=0.025, gloss=True)


def alien():
    green = "#c0f3b5"
    neck_at(0.375, 0.2, 0.185)
    Skin((0, 0, 0.12), (0.5, 0.5, 0.1), puffy(2.0)).build("#cbd3f7", 36, True)
    ring((0, 0, 0.115), 0.46, 0.04, "#a3adec", seg=36, sides=10, gloss=True)
    for i in range(9):
        a = i / 9 * math.tau + math.pi / 2
        ball((math.cos(a) * 0.4, math.sin(a) * 0.4, 0.175), (0.042, 0.042, 0.034), ("#ffe27a", "#ff9fc4", "#9fe8ff")[i % 3], gloss=True, seg=14)
    body = Skin((0, 0, 0.3), (0.2, 0.18, 0.18), egg(0.05)).build("#f7f8ff", 24)
    head = Skin((0, 0, 0.67), (0.41, 0.35, 0.33), egg(0.05, 0.2, 0.5)).build(green, 32)
    for side in (-1, 1):
        eye_on(head, side * 0.165, -0.05, 0.112, "#4a4160", glow="#8f7fc0", turn=side * 14, wide=0.8)
        cheek_on(head, side * 0.265, -0.17, 0.05, "#ff9fc4")
        tail([(side * 0.13, 0, 0.95), (side * 0.17, 0, 1.05), (side * 0.24, 0, 1.1)], 0.02, green, sides=10)
        ball((side * 0.26, 0, 1.11), (0.058,) * 3, "#ffe27a", gloss=True, seg=16)
        ball((side * 0.22, -0.09, 0.32), (0.058, 0.058, 0.105), green, rot=(0, side * -50, 0), seg=16)
    mouth_on(head, -0.16, 0.026, "smile")
    prism(star_outline(0.065, 0.034), 0.03, "#ffd35c", pos=body.on(0, 0.0, 0.004), bevel=0.01, gloss=True)


# ---------------------------------------------------------------- 윷놀이: 윷판과 옛이야기 친구들
def pig():
    """도"""
    pink, pale, deep = "#ffc8d3", "#ffe5ea", "#ffb0c1"
    head = sitting(pink, pale, "#ffb9c7")
    for side in (-1, 1):
        ear = Skin((side * 0.275, -0.1, 0.955), (0.13, 0.05, 0.135), drop(0.55), (52, side * 38, side * 8)).build(pink, 20)
        patch(ear, 0, 0.0, 0.066, 0.08, "#ffa5b9", lift=0.01, seg=16)
    x, y, z = head.on(0, -0.075)
    snout = Skin((0, y + 0.02, z), (0.115, 0.075, 0.085), puffy(2.3)).build(deep, 26)
    nostrils(snout, "#d9798f", 0.04, 0.002, 0.021)
    look(spread=0.195, height=-0.02)
    mouth_on(head, -0.195, 0.024, "w")
    points = [(math.sin(i * 0.8) * 0.05, 0.26 + i * 0.015, 0.22 + math.cos(i * 0.8) * 0.05) for i in range(14)]
    tube(points, 0.022, deep, sides=8)


def sapsal():
    """개. 눈을 덮을 만큼 털이 긴 삽살개."""
    fur, light = "#e4d1b2", "#f8edd8"
    head = sitting(fur, light, light, pads="#ffb9a8")
    for side in (-1, 1):
        Skin((side * 0.4, 0.0, 0.64), (0.12, 0.1, 0.24), egg(0.25, -0.5, 0.6), (0, side * -10, 0)).build(light, 22)
    muzzle(light, r=(0.14, 0.085, 0.095), size=0.048)
    look(spread=0.18, height=-0.045)
    x, y, z = head.on(0, -0.215, 0.035)
    ball((0, y, z), (0.028, 0.018, 0.034), "#ff8fa3", gloss=True, seg=14)
    # 이마를 덮은 앞머리
    cap(head, lambda a: 0.36 - 0.16 * math.cos(a) ** 2, light, lift=0.055, locks=11)
    for x, lean in ((-0.07, -26), (0.0, 0), (0.075, 28)):
        Skin((x, -0.02, 1.05 - abs(x) * 0.3), (0.06, 0.06, 0.085), drop(0.55), (0, lean, 0)).build(light, 16)
    tail([(0.05, 0.24, 0.18), (0.16, 0.36, 0.3), (0.1, 0.34, 0.46)], 0.1, light, lambda t: 0.8 + 0.4 * math.sin(t * 2.8), 16)


def sheep():
    """걸"""
    wool, skin = "#fffaf0", "#ffe3ce"
    neck_at(0.36, 0.28, 0.27, 0.02)
    ball((0, 0.03, 0.25), (0.25, 0.22, 0.24), wool, seg=20)
    for row, (z, r, count) in enumerate(((0.14, 0.23, 9), (0.3, 0.235, 9))):
        for i in range(count):
            a = (i + row * 0.5) / count * math.tau
            ball((math.cos(a) * r, 0.03 + math.sin(a) * r * 0.9, z), (0.1, 0.1, 0.1), wool, seg=13)
    for side in (-1, 1):
        ball((side * 0.16, -0.24, 0.07), (0.09, 0.125, 0.075), "#efc3a6", rot=(0, 0, side * 14), seg=18)
        ball((side * 0.24, -0.18, 0.28), (0.062, 0.07, 0.115), skin, rot=(-35, side * -30, 0), seg=16)
        ear = Skin((side * 0.42, -0.02, 0.68), (0.06, 0.05, 0.14), drop(0.3), (0, side * 112, 0)).build(skin, 18)
        patch(ear, 0, 0, 0.034, 0.085, "#ffc0b8", lift=0.008, seg=14)
    head = Skin((0, -0.04, 0.64), (0.36, 0.32, 0.31), egg(0.08)).build(skin, 32)
    face(head, spread=0.165, height=-0.045, eye=0.049, mouth_drop=0.082, nose="#ff9fae")
    for i in range(8):
        a = math.radians(i * 45 + 22)
        ball((math.cos(a) * 0.24, math.sin(a) * 0.2 - 0.02, 0.9), (0.135, 0.13, 0.115), wool, seg=15)
    ball((0, -0.02, 0.98), (0.19, 0.18, 0.13), wool, seg=20)
    for i in range(7):
        a = math.radians(-30 + i / 6 * 240)
        ball((math.cos(a) * 0.34, 0.12, 0.65 + math.sin(a) * 0.28), (0.125, 0.14, 0.125), wool, seg=13)


def calf():
    """윷. 방울을 단 누렁송아지."""
    gold, cream, brown = "#f5cc96", "#fff6e6", "#b99580"
    head = sitting(gold, cream, brown)
    patch(head, 0.19, 0.03, 0.125, 0.14, cream, lift=0.01, turn=-20, seg=26, rings=4)
    snout = muzzle(cream, z=-0.135, r=(0.19, 0.09, 0.105), nose=None, mouth="smile")
    nostrils(snout, "#d3a590", 0.066, 0.036, 0.02)
    look(height=-0.005, base=0.01)
    for side in (-1, 1):
        ear = Skin((side * 0.44, 0.02, 0.82), (0.07, 0.045, 0.14), drop(0.25), (0, side * 100, 0)).build(gold, 18)
        patch(ear, 0, 0, 0.042, 0.09, "#ffc9bd", lift=0.008, seg=16)
        tail([(side * 0.15, 0, 0.95), (side * 0.21, 0, 1.03), (side * 0.19, 0, 1.12)], 0.045, "#fff0cf", lambda t: 1 - t * 0.5, 12)
    for x, z, lean in ((-0.055, 0.29, 24), (0.055, 0.3, -24), (0.0, 0.26, 0)):
        px, py, pz = head.on(x, z, 0.0)
        ball((px, py, pz), (0.06, 0.06, 0.085), "#dba869", rot=(30, lean, 0), seg=16)
    ring((0, 0.01, 0.38), 0.215, 0.032, "#ee7488", sides=10)
    ball((0, -0.235, 0.325), (0.062,) * 3, "#ffd35c", gloss=True, seg=18)
    ball((0, -0.29, 0.31), (0.014, 0.01, 0.02), "#a67a20", gloss=True, seg=8)
    tail([(0, 0.24, 0.18), (0.1, 0.36, 0.24), (0.15, 0.4, 0.12)], 0.028, gold, sides=10)
    Skin((0.153, 0.41, 0.09), (0.048, 0.048, 0.065), drop(0.4), (180, 0, 0)).build(brown, 14)


def pony():
    """모. 갈기를 땋은 조랑말."""
    coat, mane, cream = "#e0bb9e", "#a9847a", "#fff3e4"
    head = sitting(coat, cream, mane)
    ears_pointed(coat, "#ffc9bd", x=0.2, z=0.98, w=0.08, h=0.13, lean=12)
    patch(head, 0, 0.14, 0.055, 0.13, cream, lift=0.01, seg=22, outline=lambda a: (math.cos(a) * (1 - 0.3 * math.sin(a)), math.sin(a)))
    snout = muzzle(cream, z=-0.13, r=(0.18, 0.105, 0.115), nose=None, mouth="smile")
    nostrils(snout, "#d0a18c", 0.06, 0.04, 0.019)
    look(height=0.0, lash=True)
    place = crown_back(0.34, 0.335)
    for i in range(6):
        x, y, z = place(-4 + i * 28)
        ball((0.035 * (-1) ** i, y, z), (0.095, 0.1, 0.1), mane, seg=18)
    for x, z, lean in ((-0.075, 0.285, 40), (0.075, 0.285, -40)):
        px, py, pz = head.on(x, z, 0.01)
        ball((px, py, pz), (0.062, 0.05, 0.1), mane, rot=(28, lean, 0), seg=16)
    for i in range(3):
        ball((0.02 * i, 0.27 + i * 0.07, 0.3 - i * 0.075), (0.075, 0.08, 0.08), mane, seg=16)
    ring((0, 0.01, 0.38), 0.215, 0.032, "#8fd0b6", sides=10)
    prism(heart_outline(0.075), 0.05, "#ff8fa3", pos=(0, -0.235, 0.33), bevel=0.018, gloss=True)


def tiger():
    """갓을 쓴 민화 속 호랑이."""
    orange, white, dark = "#ffc27a", "#fffaf0", "#5d5468"
    head = sitting(orange, white, white, pads="#ffb3ae")
    ears_round(orange, white, x=0.36, z=0.85, r=0.11)
    for side in (-1, 1):
        patch(head, side * 0.17, -0.155, 0.16, 0.11, white, lift=0.012, seg=26, rings=4)
        for dz, w in ((0.045, 0.045), (-0.02, 0.05)):
            patch(head, side * 0.36, dz, w, 0.015, dark, lift=0.006, turn=side * 10, seg=14, rings=2)
        ball((side * 0.245, 0.0, 0.2), (0.03, 0.09, 0.018), dark, seg=12)
    muzzle(white, r=(0.13, 0.08, 0.09), nose="#ff8f9f", size=0.044)
    look(base=0.012)
    for z, width in ((0.13, 0.026), (0.175, 0.05), (0.22, 0.036)):
        patch(head, 0, z, width, 0.014, dark, lift=0.006, seg=16, rings=2)
    # 갓
    Skin((0, 0, 0.985), (0.4, 0.4, 0.02), puffy(2.5)).build(dark, 40, True)
    Skin((0, 0, 1.085), (0.175, 0.175, 0.11), cone(1.0, 0.84, 9)).build(dark, 30, True)
    ring((0, 0, 1.012), 0.177, 0.016, "#9a8fb2", gloss=True, seg=30)
    for side in (-1, 1):
        for i in range(4):
            ball((side * (0.335 + i * 0.012), -0.2 - i * 0.012, 0.95 - i * 0.055), (0.021,) * 3, ("#ee7488", "#ffd35c")[i % 2], gloss=True, seg=12)
    tail([(0.1, 0.22, 0.1), (0.3, 0.3, 0.12), (0.43, 0.22, 0.27), (0.39, 0.16, 0.42)], 0.055, orange)
    ball((0.38, 0.15, 0.46), (0.062, 0.062, 0.075), dark, seg=16)


def phoenix():
    """봉황"""
    red, gold = "#ffa08f", "#ffd976"
    neck_at(0.45, 0.25, 0.235)
    colors = ("#cdb2ff", "#ff9fc4", "#ffbd70", gold, "#a9ecc0", "#8fd8ff", "#a9bbff")
    for i, c in enumerate(colors):
        a = math.radians(-78 + i * 26)
        tip = (math.sin(a) * 0.62, 0.32, 0.55 + math.cos(a) * 0.5)
        tail([(math.sin(a) * 0.08, 0.2, 0.32), (math.sin(a) * 0.36, 0.31, 0.45 + math.cos(a) * 0.24), tip], 0.07, c, lambda t: 0.6 + t * 0.5, 12)
        plume = Skin(tip, (0.125, 0.065, 0.15), egg(0.0), (0, math.degrees(a), 0)).build(c, 20)
        patch(plume, 0, 0.01, 0.07, 0.085, WHITE, lift=0.01, seg=18)
        patch(plume, 0, 0.01, 0.036, 0.045, colors[(i + 3) % 7], lift=0.006, seg=14, rings=2, base=0.01)
    body = Skin((0, 0.03, 0.29), (0.28, 0.27, 0.28), egg(0.1)).build(red, 28)
    patch(body, 0, -0.03, 0.17, 0.17, "#fff4d2", lift=0.014, seg=26, rings=4)
    head = Skin((0, -0.05, 0.72), (0.35, 0.32, 0.3), egg(0.08)).build(red, 32)
    look(head, spread=0.165, height=-0.015, eye=0.049, blush_color="#ff7f92", lash=True)
    x, y, z = head.on(0, -0.09)
    Skin((0, y - 0.018, z - 0.004), (0.058, 0.042, 0.066), drop(0.55), (102, 0, 0)).build(gold, 18, True)
    for i, (x, lean, c) in enumerate(((-0.08, -28, "#8fd8ff"), (0, 0, gold), (0.08, 28, "#a9ecc0"))):
        Skin((x * 1.25, -0.03, 1.07 - abs(x) * 0.4), (0.045, 0.045, 0.105), drop(-0.45), (0, lean, 0)).build(c, 16)
    for side in (-1, 1):
        for i, c in enumerate((red, "#ffbd70", gold)):
            ball((side * (0.3 + i * 0.022), 0.0, 0.36 - i * 0.075), (0.055, 0.11, 0.12 - i * 0.02), c, rot=(12, side * -26, 0), seg=18)
        ball((side * 0.12, -0.2, 0.045), (0.085, 0.12, 0.05), gold, rot=(0, 0, side * 14), seg=16)


def haetae():
    """별빛을 두른 해태"""
    night, light, gold = "#b3aff6", "#f0ecff", "#ffe58e"
    # 돌돌 말린 갈기
    for i in range(9):
        a = math.radians(-40 + i / 8 * 260)
        x, z = math.cos(a) * 0.41, 0.68 + math.sin(a) * 0.36
        curl = Skin((x, 0.05, z), (0.115, 0.1, 0.115)).build(gold if i % 2 else "#ffcbe6", 18)
        spiral = [(math.cos(t) * r, math.sin(t) * r) for t, r in ((k * 0.62, 0.012 + k * 0.0052) for k in range(11))]
        stroke(curl, spiral, 0.011, "#fffaf0", out=0.004, sides=6)
    head = sitting(night, light, "#c3beff", pads="#ffcbe6")
    snout = muzzle(light, z=-0.12, r=(0.16, 0.09, 0.1), nose="#6d66a6", size=0.05)
    for side in (-1, 1):
        patch(snout, side * 0.034, -0.058, 0.012, 0.018, "#ffffff", lift=0.006, gloss=True, seg=10, rings=2)
    look(blush_color="#ff9fe0", glow="#8f86d8")
    Skin((0, -0.12, 1.04), (0.066, 0.066, 0.11), cone(1.0, 0.3, 6), (12, 0, 0)).build(gold, 18, True)
    ring((0, 0.01, 0.38), 0.222, 0.036, "#ff9dbf", gloss=True, sides=10)
    ball((0, -0.24, 0.33), (0.062,) * 3, gold, gloss=True, seg=18)
    tail([(0, 0.24, 0.18), (0.14, 0.38, 0.28), (0.06, 0.38, 0.46)], 0.07, night)
    Skin((0.05, 0.37, 0.54), (0.11, 0.1, 0.15), drop(0.5)).build(gold, 18)
    points = [(math.cos(a) * 0.57, math.sin(a) * 0.48, 0.32 + math.cos(a) * 0.1) for a in (i / 40 * math.tau for i in range(40))]
    tube(points, 0.016, "#ffffff", closed=True, gloss=True, sides=8)
    for i, c in enumerate((gold, "#9fe8ff", "#ffb3d1")):
        a = i * 2.1 + 3.8
        ball((math.cos(a) * 0.57, math.sin(a) * 0.48, 0.32 + math.cos(a) * 0.1), (0.048,) * 3, c, gloss=True, seg=14)


# ---------------------------------------------------------------- 농구: 운동장 친구들
BALL_AT, BALL_R = (0, 0, 0.5), (0.4, 0.4, 0.4)
BALL_SKIN = Skin(BALL_AT, BALL_R)


def _seam(points, color, thick=0.016, out=1.005):
    """공의 겉면을 따라 도는 줄. points는 공 가운데에서 본 방향이다."""
    result = []
    for x, y, z in points:
        size = math.sqrt(x * x + y * y + z * z)
        result.append((x / size * 0.4 * out, y / size * 0.4 * out, 0.5 + z / size * 0.4 * out))
    return tube(result, thick, color, closed=True, sides=8)


def _wave(turn=0.0, count=64):
    """테니스공과 야구공의 구불구불한 이음선."""
    points = []
    for i in range(count):
        t = i / count * math.tau
        x, y, z = math.cos(t) + 0.33 * math.cos(3 * t), math.sin(t) - 0.33 * math.sin(3 * t), 0.94 * math.sin(2 * t)
        c, s = math.cos(turn), math.sin(turn)
        points.append((x * c - y * s, x * s + y * c, z))
    return points


def tennis():
    BALL_SKIN.build("#e2f192", 34)
    _seam(_wave(math.radians(45)), "#ffffff", 0.02)
    face(BALL_SKIN, spread=0.155, height=-0.02, eye=0.05, mouth="open", mouth_drop=0.075)
    belt(Skin(BALL_AT, BALL_R, rot=(9, 0, 0)), 0.235, 0.045, "#ffa8bd", lift=0.034)
    little_limbs("#d2e67a", x=0.4, arm_z=0.4, foot_z=0.125)


def baseball():
    BALL_SKIN.build(WHITE, 34)
    for side in (-1, 1):
        # 양옆의 빨간 실밥
        points = [(side * 0.33, -math.cos(a) * 0.232, 0.5 + math.sin(a) * 0.232) for a in (i / 36 * math.tau for i in range(36))]
        tube(points, 0.009, "#ff9aa0", closed=True, sides=6)
        for i in range(16):
            a = i / 16 * math.tau
            ball((side * 0.333, -math.cos(a) * 0.232, 0.5 + math.sin(a) * 0.232), (0.03, 0.011, 0.011), "#ff8a92", rot=(0, side * 40, 0), seg=8)
    face(BALL_SKIN, spread=0.15, height=-0.045, eye=0.05, mouth="w", mouth_drop=0.076)
    # 야구 모자
    Skin((0, 0.02, 0.76), (0.335, 0.335, 0.21), egg(0.04, -0.2, 0.4)).build("#8fc0f5", 30)
    Skin((0, -0.29, 0.735), (0.24, 0.2, 0.028), rot=(-10, 0, 0)).build("#6fa6ea", 24)
    ball((0, 0.02, 0.97), (0.04, 0.04, 0.028), "#ffffff", seg=12)
    prism(star_outline(0.08, 0.042), 0.035, "#ffe28a", pos=(0, -0.285, 0.855), rot=(-34, 0, 0), bevel=0.012, gloss=True)
    little_limbs("#f6ece2", x=0.4, arm_z=0.38, foot_z=0.125)


def soccer():
    BALL_SKIN.build("#ffffff", 34)
    navy = "#7d79a6"
    golden = (1 + math.sqrt(5)) / 2

    def pentagon(angle):
        size = 0.86 / math.cos((angle - math.pi / 2 + math.pi / 5) % (math.tau / 5) - math.pi / 5)
        size = min(size, 1.0)
        return math.cos(angle) * size, math.sin(angle) * size

    tilt = Matrix.Rotation(math.radians(31.7), 3, "X")
    for a in (-1, 1):
        for b in (-golden, golden):
            for point in ((0, a, b), (a, b, 0), (b, 0, a)):
                way = (tilt @ Vector(point)).normalized()
                # 얼굴 자리는 비운다.
                if way.y < -0.55 and abs(way.x) < 0.6 and way.z < 0.6:
                    continue
                # 공을 따라 휘는 오각형. 극점에서 찌그러지지 않게 저마다 돌린 공에 붙인다.
                turn = way.to_track_quat("-Y", "Z").to_euler()
                patch(Skin(BALL_AT, BALL_R, rot=tuple(math.degrees(v) for v in turn)), 0, 0, 0.15, 0.15, navy, lift=0.012, seg=30, rings=4, outline=pentagon)
    face(BALL_SKIN, spread=0.155, height=-0.01, eye=0.051, mouth="open", mouth_drop=0.076)
    little_limbs(navy, x=0.4, arm_z=0.38, foot_z=0.125)


def rugby():
    brown, cream = "#e6b08a", "#fff6e8"
    body = Skin((0, 0, 0.5), (0.37, 0.355, 0.47), egg(0.02)).build(brown, 34)
    for z in (-0.3, 0.335):
        belt(body, z, 0.03, cream, lift=0.012)
    face(body, spread=0.15, height=-0.03, eye=0.05, mouth="open", mouth_drop=0.076)
    stroke(body, [(0, 0.21), (0, 0.25), (0, 0.29)], 0.012, cream, sides=8)
    for z in (0.22, 0.25, 0.28):
        stroke(body, [(-0.05, z), (0, z), (0.05, z)], 0.012, cream, sides=8)
    # 머리띠
    belt(body, 0.14, 0.04, "#93dac0", lift=0.03)
    little_limbs("#d79c74", x=0.37, arm_z=0.36)


def bowling():
    white, red = "#fffaf4", "#ff8f9d"
    pin = Skin((0, 0, 0.56), (0.34, 0.325, 0.56), lambda z: math.sqrt(max(0, 1 - z ** 6)) * (0.55 + 0.45 * math.exp(-((z + 0.42) / 0.48) ** 2) - 0.12 * math.exp(-((z - 0.42) / 0.2) ** 2))).build(white, 36)
    for z in (0.735, 0.8):
        belt(pin, z - 0.56, 0.02, red, lift=0.014, gloss=True, seg=30)
    face(pin, spread=0.135, height=-0.17, eye=0.046, mouth="w", mouth_drop=0.07)
    cyl((0, -0.0, 1.14), 0.125, 0.07, "#ffd976", top=0.145, bevel=0.015, gloss=True, seg=26)
    for i in range(5):
        a = i / 5 * math.tau - math.pi / 2
        cyl((math.cos(a) * 0.125, math.sin(a) * 0.125, 1.21), 0.04, 0.1, "#ffd976", top=0.008, gloss=True, seg=12)
        ball((math.cos(a) * 0.125, math.sin(a) * 0.125, 1.265), (0.02,) * 3, red, gloss=True, seg=10)
    little_limbs("#ffe6df", x=0.345, arm_z=0.42, foot_x=0.14)


def trophy():
    gold, deep, pale = "#ffdc76", "#f0b84e", "#ffefb4"
    Skin((0, 0, 0.09), (0.27, 0.27, 0.09), cone(1.0, 0.86, 7)).build("#c99c7c", 30)
    tube(smooth([(0, 0, 0.16), (0, 0, 0.22), (0, 0, 0.32)]), 0.09, deep, gloss=True, sides=20, taper=lambda t: 1.25 - 0.9 * math.sin(t * math.pi * 0.8))
    cup = Skin((0, 0, 0.62), (0.4, 0.38, 0.35), lambda z: math.sqrt(max(0, 1 - z * z)) if z < 0 else 1.0 - 0.02 * z if z < 0.93 else max(0.0, 1 - ((z - 0.93) / 0.07) ** 2) ** 0.5).build(gold, 36, True)
    ring((0, 0, 0.945), 0.395, 0.04, pale, gloss=True, scale=(1, 0.95, 1), seg=36, sides=12)
    face(cup, spread=0.155, height=0.05, eye=0.05, mouth="open", mouth_drop=0.075)
    for side in (-1, 1):
        ring((side * 0.45, 0, 0.7), 0.14, 0.042, deep, rot=(90, 0, 0), scale=(0.9, 1.1, 1), gloss=True, seg=26, sides=10)
        ball((side * 0.13, -0.26, 0.05), (0.09, 0.115, 0.06), pale, seg=16)
    prism(star_outline(0.18, 0.1), 0.1, "#fff3c0", pos=(0, 0, 1.12), bevel=0.04, gloss=True, all_edges=True)


def wing_shoe():
    """날개 달린 운동화"""
    pink, white = "#ff9fb5", WHITE
    box((0, -0.06, 0.09), (0.48, 0.94, 0.16), white, 0.079, seg=5)
    box((0, -0.06, 0.055), (0.5, 0.96, 0.05), "#a5e0ff", 0.024)
    toe = Skin((0, -0.24, 0.3), (0.27, 0.34, 0.24), egg(0.06)).build(pink, 32)
    ball((0, 0.13, 0.4), (0.235, 0.28, 0.32), pink, seg=28)
    cyl((0, 0.18, 0.65), 0.205, 0.2, white, top=0.222, bevel=0.06, seg=30)
    ball((0, 0.18, 0.735), (0.165, 0.165, 0.03), "#e58aa2", seg=20)
    patch(toe, 0, -0.15, 0.19, 0.06, white, lift=0.02, seg=28, rings=4)
    face(toe, spread=0.13, height=0.035, eye=0.048, mouth="w", mouth_drop=0.07)
    for i in range(3):
        y, z = -0.13 + i * 0.05, 0.53 + i * 0.05
        tube(smooth([(-0.13, y + 0.03, z - 0.03), (0, y - 0.01, z), (0.13, y + 0.03, z - 0.03)], 4), 0.021, white, sides=8)
    for side in (-1, 1):
        for i, (dy, dz, length) in enumerate(((0.02, 0.15, 0.26), (0.06, 0.03, 0.21), (0.07, -0.08, 0.16))):
            Skin((side * (0.275 + i * 0.008), 0.25 + dy, 0.45 + dz), (0.045, 0.078, length), drop(-0.2), (-(52 + i * 12), 0, side * -22)).build("#fff0b8" if i == 0 else white, 18)
        prism(star_outline(0.085, 0.045), 0.04, "#ffd976", pos=(side * 0.232, 0.05, 0.38), rot=(0, 0, 90), bevel=0.014, gloss=True)


def saturn():
    """고리를 두른 토성"""
    body, band = "#ffd6ad", "#ffc49b"
    BALL_SKIN.build(body, 34)
    for z, h, c in ((0.25, 0.045, band), (0.165, 0.02, "#fff0d6"), (-0.24, 0.05, band)):
        belt(BALL_SKIN, z, h, c, lift=0.008)
    face(BALL_SKIN, spread=0.155, height=0.015, eye=0.05, mouth="w", mouth_drop=0.076, blush_color="#ff9fc4")
    for radius, thick, c in ((0.62, 0.04, "#cfbaff"), (0.53, 0.03, "#ffecae")):
        points = [(math.cos(a) * radius, math.sin(a) * radius * 0.92, 0.36 + math.sin(a) * 0.17 + math.cos(a) * 0.06) for a in (i / 48 * math.tau for i in range(48))]
        tube(points, thick, c, closed=True, gloss=True, sides=10)
    for x, z, r in ((0.32, 0.98, 0.09), (-0.44, 0.9, 0.065)):
        prism(star_outline(r, r * 0.54), 0.05, "#ffe07a", pos=(x, -0.05, z), rot=(0, x * 60, 0), bevel=0.016, gloss=True)
    ball((0.53, -0.28, 0.34), (0.068,) * 3, "#9fe8ff", gloss=True, seg=16)
    little_limbs("#ffc49b", x=0.36, y=-0.16, arm_z=0.24, foot_z=0.12)


def gift():
    """무엇이 들었는지 모르는 선물 상자. 뽑으면 열려서 인형이 나온다."""
    neck_at(0.2, 0.38, 0.33)
    body, lid, ribbon = "#dccaff", "#c9adfc", "#ffe48c"
    box((0, 0, 0.36), (0.7, 0.62, 0.56), body, 0.13, seg=5)
    box((0, 0, 0.68), (0.8, 0.72, 0.18), lid, 0.08, seg=5)
    box((0, 0, 0.685), (0.15, 0.775, 0.215), ribbon, 0.07, gloss=True, seg=5)
    box((0, 0, 0.685), (0.855, 0.15, 0.215), ribbon, 0.07, gloss=True, seg=5)
    for side in (-1, 1):
        ring((side * 0.16, 0, 0.9), 0.105, 0.052, ribbon, rot=(90, 0, 0), scale=(1.15, 1, 0.8), gloss=True, seg=24, sides=12)
        Skin((side * 0.2, -0.07, 0.8), (0.055, 0.03, 0.12), drop(0.2), (0, side * -62, 0)).build(ribbon, 14, True)
        box((side * 0.335, 0, 0.36), (0.07, 0.14, 0.545), ribbon, 0.034, gloss=True)
    ball((0, 0, 0.86), (0.08, 0.085, 0.075), "#ffd45f", gloss=True, seg=18)
    face(Skin((0, 0.2, 0.35), (5, 0.514, 5)), spread=0.155, height=0.02, eye=0.05, mouth="open", mouth_drop=0.075, blush_color="#ff9fc4")
    little_limbs(lid, x=0.4, arm_z=0.3, foot_x=0.17)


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
