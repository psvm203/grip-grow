"""인형 48종과 선물 상자를 만든다.

blender --background --factory-startup --python tools/blender/make_dolls.py [-- 이름 ... 확인용.png]
이름을 주면 그것만 만든다.

큰 머리와 작은 몸, 콩알 같은 눈으로 단순하게 빚는다. 주름, 바늘땀, 자잘한 장식은 넣지 않고 인형마다 눈에 띄는 특징을 하나만 준다.
대신 자세와 실루엣은 저마다 다르게 하여, 그림자만 보아도 누구인지 알 수 있게 한다.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *  # noqa: F403
from clay import *  # noqa: F403
from faces import *  # noqa: F403
import lib
import numpy as np

WHITE = "#fffaf6"
PINK = "#ffa3b8"
DOT = "#2b2131"


def soften(part, much=0.16):
    """어두운 눈과 입은 그대로 두고 몸의 색만 파스텔로 옅게 한다."""
    colors = part.data.color_attributes["Col"].data
    values = np.empty(len(colors) * 4, dtype=np.float32)
    colors.foreach_get("color", values)
    values = values.reshape(-1, 4)
    shade = np.where(values[:, :3] <= 0.0031308, values[:, :3] * 12.92, 1.055 * np.maximum(values[:, :3], 1e-6) ** (1 / 2.4) - 0.055)
    t = np.clip((shade.max(axis=1) - 0.34) / 0.3, 0, 1)[:, None] * much
    shade = shade + (1 - shade) * t
    values[:, :3] = np.where(shade <= 0.04045, shade / 12.92, ((shade + 0.055) / 1.055) ** 2.4)
    colors.foreach_set("color", values.ravel())


def made(maker):
    """인형 하나를 만들어 색을 옅게 하고, 고개를 살짝 기울인 뒤 맞닿은 곳에 옅은 그늘을 넣는다."""
    before = len(lib._parts)
    maker()
    parts = lib._parts[before:]
    for part in parts:
        soften(part)
    settle(parts, maker.__name__)
    shade(parts, reach=0.2, power=0.95)


def dough(color, blend=0.058, cell=0.021):
    """인형의 몸을 빚는 덩어리"""
    return Clay(color, blend, cell)


def dots(face, spread, z, size=0.038, **more):
    """콩알 같은 눈. 낮고 넓게 놓을수록 아기 같다."""
    beads(face, spread, z, size, **{"ink": DOT, "wide": 0.86, "puff": 0.4, "shine": 0.25, "sink": False, **more})


def feet(body, wide, y, z=0.055, size=0.085, color=None):
    """몸 앞으로 톡 나온 두 발"""
    for side in (-1, 1):
        body.egg((side * wide, y, z), (size, size * 1.2, size * 0.8), color, blend=None if color is None else 0.02)


def rump(turn):
    """비스듬히 선 네발짐승의 자리. (뒤로 간 거리, 옆으로 간 거리, 높이)를 공간의 점으로 바꾼다. turn이 클수록 옆모습이 보인다."""
    a = math.radians(turn)
    return lambda back, side, z: (math.sin(a) * back + math.cos(a) * side, math.cos(a) * back - math.sin(a) * side, z)


# ---------------------------------------------------------------- 집게: 동물 친구들
def rabbit():
    """한쪽 귀를 쫑긋 세우고 두 손을 모은 채 데려가 주길 기다리는 토끼"""
    fur, inner = "#ffe1e8", "#ffb0c4"
    body = dough(fur)
    body.egg((0, 0.03, 0.2), (0.225, 0.2, 0.2)).egg((0, 0, 0.57), (0.345, 0.3, 0.275), taper=-0.08)
    feet(body, 0.125, -0.17)
    for side in (-1, 1):
        body.limb([(side * 0.18, -0.04, 0.31), (side * 0.055, -0.22, 0.25)], [0.055, 0.058], blend=0.03)
    # 선 귀와 접힌 귀
    body.limb([(-0.13, 0.03, 0.78), (-0.16, 0.03, 0.98), (-0.165, 0.03, 1.12)], [0.075, 0.105, 0.085], flat=(1, 0.6, 1))
    body.limb([(-0.148, -0.03, 0.88), (-0.163, -0.036, 1.12)], [0.03, 0.054], inner, 0.01)
    body.limb([(0.13, 0.03, 0.78), (0.19, 0.02, 0.98), (0.32, -0.03, 1.0), (0.4, -0.07, 0.83)], [0.072, 0.09, 0.1, 0.092], flat=(1, 0.65, 1))
    body.egg((0, 0.22, 0.14), 0.085, WHITE, blend=0.03)
    body.build()
    head = body.face((0, 0, 0.57))
    dots(head, 0.15, -0.035)
    nose(head, -0.065, 0.02, "#ff8aa8", "heart")
    lips(head, -0.108, 0.04, "w", line=0.16)
    blush(head, 0.225, -0.1, 0.045, PINK)
    neck_at(0.35, 0.2, 0.18, 0.02, head=(0, 0))


def bear():
    """배가 아주 말랑말랑한 곰돌이. 두 손을 배에 얹고 앉았다."""
    fur, cream = "#d6a372", "#fbe8cd"
    body = dough(fur)
    body.egg((0, 0.04, 0.28), (0.345, 0.31, 0.28), taper=-0.1).egg((0, 0, 0.72), (0.35, 0.3, 0.275), taper=-0.06)
    body.egg((0, -0.17, 0.27), (0.215, 0.15, 0.2), cream, blend=0.02)
    body.egg((0, -0.24, 0.645), (0.12, 0.08, 0.085), cream, blend=0.02)
    for side in (-1, 1):
        body.egg((side * 0.255, 0.02, 0.945), (0.105, 0.065, 0.105), blend=0.05).egg((side * 0.255, -0.035, 0.94), (0.06, 0.035, 0.06), cream, blend=0.01)
        body.egg((side * 0.23, -0.25, 0.085), (0.11, 0.12, 0.1), blend=0.05).egg((side * 0.235, -0.35, 0.09), (0.062, 0.03, 0.06), cream, blend=0.01)
        body.limb([(side * 0.29, 0.0, 0.42), (side * 0.36, -0.12, 0.31), (side * 0.25, -0.25, 0.27)], [0.075, 0.08, 0.078], blend=0.04)
    body.build()
    head = body.face((0, 0, 0.72))
    dots(head, 0.16, -0.025)
    nose(head, -0.04, 0.036, "#5b4238", "oval")
    lips(head, -0.098, 0.036, "w", ink="#5b4238", line=0.16)
    blush(head, 0.235, -0.095, 0.042, "#ff9d8c")
    neck_at(0.51, 0.27, 0.24, 0.02)


def cat():
    """관심 없는 척 식빵을 굽는 고양이. 꼬리 끝만 살랑거린다."""
    fur, white, stripe = "#c9c3dd", "#fdfbff", "#a49bc4"
    body = dough(fur)
    body.box((0.1, 0.06, 0.18), (0.86, 0.52, 0.36), radius=0.178)
    body.egg((-0.14, -0.05, 0.45), (0.34, 0.28, 0.255), taper=-0.08)
    body.egg((-0.14, -0.23, 0.36), (0.14, 0.1, 0.085), white, blend=0.03)
    for side in (-1, 1):
        body.limb([(-0.14 + side * 0.19, -0.04, 0.62), (-0.14 + side * 0.24, -0.04, 0.76)], [0.11, 0.045], blend=0.04, flat=(1, 0.6, 1))
        body.limb([(-0.14 + side * 0.205, -0.095, 0.66), (-0.14 + side * 0.232, -0.08, 0.735)], [0.055, 0.022], "#ffb9cb", 0.01)
        body.egg((-0.14 + side * 0.1, -0.24, 0.05), (0.075, 0.075, 0.05), white, blend=0.02)
    body.limb([(0.42, 0.14, 0.14), (0.62, 0.14, 0.22), (0.6, 0.12, 0.44), (0.66, 0.1, 0.58)], [0.07, 0.068, 0.062, 0.06])
    body.egg((0.675, 0.095, 0.6), (0.064, 0.062, 0.064), white, blend=0.02)
    body.build()
    head = body.face((-0.14, 0, 0.45))
    shut(head, 0.155, 0.0, 0.042, "flat", line=0.24)
    nose(head, -0.055, 0.019, "#ff93ae", "heart")
    lips(head, -0.092, 0.042, "w", line=0.16)
    blush(head, 0.225, -0.085, 0.04, PINK)
    for x in (-0.055, 0, 0.055):
        stroke(head, [(x, 0.15), (x, 0.21 - abs(x) * 0.3)], 0.015, stripe, 0.0)
    neck_at(0.26, 0.26, 0.22, 0.0, -0.12, head=(-0.14, -0.04))


def shiba():
    """웃는 얼굴로 태어난 시바견. 꼬리를 말고 네발로 서서 산책을 기다린다."""
    fur, cream = "#f3b06a", "#fff5e4"
    at = rump(50)
    body = dough(fur)
    body.limb([at(0.0, 0, 0.27), at(0.36, 0, 0.27)], [0.19, 0.18])
    for side in (-1, 1):
        for back in (0.0, 0.38):
            body.limb([at(back, side * 0.105, 0.18), at(back, side * 0.11, 0.06)], [0.075, 0.068], blend=0.04)
            body.egg(at(back - 0.015, side * 0.11, 0.035), (0.072, 0.075, 0.04), cream, blend=0.01)
    hx, hy, hz = at(-0.12, 0, 0.62)
    body.egg((hx, hy, hz), (0.335, 0.28, 0.26), taper=-0.08)
    body.egg((hx, hy - 0.235, hz - 0.08), (0.12, 0.08, 0.075), cream, blend=0.03)
    for side in (-1, 1):
        body.egg((hx + side * 0.2, hy - 0.14, hz - 0.1), (0.135, 0.115, 0.115), cream, blend=0.03)
        body.limb([(hx + side * 0.2, hy + 0.01, hz + 0.18), (hx + side * 0.245, hy + 0.01, hz + 0.31)], [0.1, 0.045], blend=0.04, flat=(1, 0.6, 1))
        body.limb([(hx + side * 0.21, hy - 0.045, hz + 0.215), (hx + side * 0.237, hy - 0.03, hz + 0.285)], [0.048, 0.018], cream, 0.01)
    # 도르르 말린 꼬리
    body.donut(at(0.5, 0, 0.52), 0.07, 0.068)
    body.build()
    head = body.face((hx, 0, hz))
    shut(head, 0.15, 0.0, 0.044, "up", line=0.22)
    nose(head, -0.04, 0.03, "#54403c", "oval")
    lips(head, -0.092, 0.04, "w", line=0.16)
    for side in (-1, 1):
        patch(head, side * 0.115, 0.115, 0.028, 0.02, cream, lift=0.004, turn=side * -16, seg=14, rings=2)
    neck_at(0.41, 0.2, 0.19, hy + 0.06, hx, head=(hx, hy))


def panda():
    """바닥에 납작 엎드린 졸린 판다. 손에는 대나무 잎을 쥐었다."""
    white, black = "#fffdf9", "#5a5468"
    body = dough(white)
    body.egg((0, 0.32, 0.25), (0.33, 0.33, 0.25)).egg((0, 0.06, 0.2), (0.33, 0.12, 0.17), black, blend=0.04)
    body.egg((0, -0.14, 0.3), (0.38, 0.29, 0.28), taper=-0.08)
    for side in (-1, 1):
        body.limb([(side * 0.27, 0.02, 0.13), (side * 0.42, -0.24, 0.085)], [0.1, 0.09], black, 0.04)
        body.limb([(side * 0.24, 0.48, 0.12), (side * 0.4, 0.6, 0.09)], [0.115, 0.1], black, 0.04)
        body.egg((side * 0.27, -0.1, 0.54), (0.1, 0.065, 0.1), black, blend=0.02)
    body.build()
    head = body.face((0, 0, 0.3))
    for side in (-1, 1):
        patch(head, side * 0.158, -0.02, 0.07, 0.092, black, lift=0.004, turn=side * 38, seg=26, rings=4)
    shut(head, 0.152, -0.03, 0.034, "down", white, 0.24, base=0.006)
    nose(head, -0.07, 0.028, black, "oval")
    lips(head, -0.12, 0.034, "w", ink=black, line=0.17)
    blush(head, 0.245, -0.11, 0.038, PINK)
    tube([(0.45, -0.33, 0.1), (0.5, -0.32, 0.27)], 0.017, "#8fcf7e", sides=10)
    for x, z, turn in ((0.44, 0.3, -48), (0.57, 0.32, 48), (0.505, 0.37, 0)):
        Skin((x, -0.32, z), (0.042, 0.018, 0.085), drop(0.4), (0, turn, 0)).build("#a5e08f", 14)
    neck_at(0.12, 0.34, 0.26, 0.0, head=(0, -0.12))


def fox():
    """꼬리 자랑이 끝없는 여우. 몸보다 큰 꼬리를 세우고 새침하게 앉았다."""
    fur, white, dark = "#ffa06b", "#fffaf3", "#7d5652"
    body = dough(fur)
    body.egg((-0.1, 0.03, 0.2), (0.2, 0.185, 0.21), taper=-0.18).egg((-0.1, -0.12, 0.25), (0.11, 0.07, 0.11), white, blend=0.02)
    body.egg((-0.1, 0, 0.56), (0.34, 0.28, 0.24), taper=-0.1)
    for side in (-1, 1):
        body.egg((-0.1 + side * 0.18, -0.15, 0.485), (0.155, 0.12, 0.105), white, rot=(0, side * 12, 0), blend=0.02)
        body.limb([(-0.1 + side * 0.2, 0.01, 0.71), (-0.1 + side * 0.255, 0.01, 0.91)], [0.115, 0.04], blend=0.04, flat=(1, 0.6, 1))
        body.limb([(-0.1 + side * 0.215, -0.05, 0.76), (-0.1 + side * 0.247, -0.03, 0.875)], [0.058, 0.02], dark, 0.01)
        body.egg((-0.1 + side * 0.085, -0.17, 0.05), (0.07, 0.085, 0.055), dark, blend=0.02)
    # 끝이 하얗고 북슬북슬한 꼬리
    body.limb([(0.0, 0.16, 0.12), (0.26, 0.16, 0.14), (0.44, 0.1, 0.34), (0.42, 0.07, 0.56)], [0.08, 0.135, 0.185, 0.16], blend=0.04)
    body.limb([(0.42, 0.07, 0.6), (0.44, 0.06, 0.72), (0.52, 0.05, 0.84)], [0.158, 0.105, 0.03], white, 0.02)
    body.build()
    head = body.face((-0.1, 0, 0.56))
    dots(head, 0.15, -0.02, 0.036)
    nose(head, -0.06, 0.027, "#5e4240", "oval")
    lips(head, -0.105, 0.036, "smirk", line=0.18)
    neck_at(0.36, 0.17, 0.16, 0.02, -0.1, head=(-0.1, 0))


def unicorn():
    """소원을 듣느라 눈을 감은 유니콘. 솜사탕 같은 갈기를 늘어뜨리고 섰다."""
    white, hoof = "#fffafe", "#d6c3f3"
    colors = ("#ffb0cf", "#ffe0a3", "#b5e6ff", "#d3bcff")
    at = rump(58)
    body = dough(white)
    body.limb([at(0.02, 0, 0.29), at(0.34, 0, 0.3)], [0.17, 0.165])
    for side in (-1, 1):
        for back in (0.0, 0.36):
            body.limb([at(back, side * 0.095, 0.2), at(back, side * 0.1, 0.07)], [0.072, 0.064], blend=0.04)
            body.limb([at(back, side * 0.1, 0.06), at(back, side * 0.1, 0.045)], [0.07, 0.074], hoof, 0.01)
    hx, hy, hz = at(-0.1, 0, 0.66)
    body.egg((hx, hy, hz), (0.315, 0.27, 0.26), taper=-0.08)
    body.egg((hx, hy - 0.2, hz - 0.115), (0.16, 0.1, 0.09), "#ffe6f0", blend=0.03)
    for side in (-1, 1):
        body.limb([(hx + side * 0.19, hy + 0.02, hz + 0.19), (hx + side * 0.23, hy + 0.02, hz + 0.29)], [0.065, 0.03], blend=0.03, flat=(1, 0.65, 1))
    body.build()
    head = body.face((hx, hy, hz))
    shut(head, 0.155, -0.02, 0.044, "down", line=0.22, lash=1)
    lips(head, -0.125, 0.036, "smile", line=0.2)
    blush(head, 0.225, -0.095, 0.04, PINK)
    Skin((hx, hy - 0.05, hz + 0.36), (0.055, 0.055, 0.14), cone(1.0, 0.25, 7), (8, 0, 0)).build("#ffd76e", 18, True)
    mane = dough(colors[0], 0.03)
    mane.egg((hx + 0.09, hy - 0.09, hz + 0.24), (0.12, 0.08, 0.075), rot=(0, 22, 0))
    for i, (dx, dz, size) in enumerate(((0.25, 0.17, 0.105), (0.32, 0.02, 0.11), (0.33, -0.15, 0.1))):
        mane.egg((hx + dx, hy + 0.1, hz + dz), size, colors[i + 1])
    mane.limb([at(0.48, 0, 0.36), at(0.62, 0, 0.36), at(0.68, 0, 0.18)], [0.06, 0.09, 0.05], colors[0])
    mane.limb([at(0.5, 0.07, 0.38), at(0.66, 0.08, 0.42), at(0.77, 0.08, 0.27)], [0.05, 0.08, 0.045], colors[3])
    mane.build()
    neck_at(0.43, 0.17, 0.17, hy + 0.05, hx + 0.02, head=(hx, hy))


def moon_rabbit():
    """초승달을 타고 놀러 온 달토끼. 귀가 달빛처럼 길게 늘어졌다."""
    fur, inner = "#efe9ff", "#c9b5ff"
    moon = dough("#ffe48a", 0.05)
    arc_points = [(math.cos(math.radians(a)) * 0.5, 0.03, 0.55 + math.sin(math.radians(a)) * 0.45) for a in range(172, 370, 14)]
    moon.limb(arc_points, [0.03, 0.06, 0.1, 0.13, 0.15, 0.16, 0.163, 0.16, 0.15, 0.13, 0.1, 0.06, 0.03, 0.02], steps=6)
    moon.build(gloss=True)
    body = dough(fur)
    body.egg((0, 0.0, 0.4), (0.21, 0.19, 0.19)).egg((0, -0.03, 0.74), (0.33, 0.28, 0.255), taper=-0.08)
    for side in (-1, 1):
        body.limb([(side * 0.17, 0.02, 0.93), (side * 0.34, 0.01, 0.93), (side * 0.43, -0.03, 0.74), (side * 0.42, -0.06, 0.56)], [0.075, 0.085, 0.1, 0.08], blend=0.04, flat=(1, 0.7, 1))
        body.limb([(side * 0.425, -0.1, 0.76), (side * 0.42, -0.13, 0.58)], [0.036, 0.052], inner, 0.01)
        body.limb([(side * 0.09, -0.1, 0.33), (side * 0.12, -0.25, 0.3)], [0.075, 0.07], blend=0.04)
        body.limb([(side * 0.16, -0.05, 0.48), (side * 0.06, -0.2, 0.44)], [0.05, 0.05], blend=0.03)
    body.build()
    head = body.face((0, 0, 0.74))
    dots(head, 0.145, -0.035, 0.035)
    lips(head, -0.082, 0.046, "w", line=0.15)
    blush(head, 0.215, -0.1, 0.043, "#ffb0cc")
    prism(star_outline(0.062, 0.036), 0.04, "#ffd95a", pos=tuple(head.on(0.0, 0.13, 0.004)), rot=(-24, 0, 0), bevel=0.014, gloss=True)
    neck_at(0.54, 0.19, 0.17, -0.01)


# ---------------------------------------------------------------- 밀어내기: 간식 친구들
def bread():
    """갓 구운 채로 폭 잠든 식빵. 머리 위에서 버터가 녹는다."""
    crust, inside = "#dfa267", "#fff3d6"
    loaf = dough(crust)
    loaf.box((0, 0.03, 0.36), (0.68, 0.32, 0.56), radius=0.14)
    slab = dough(inside)
    slab.box((0, -0.09, 0.365), (0.53, 0.2, 0.43), radius=0.095)
    for side in (-1, 1):
        loaf.egg((side * 0.18, 0.03, 0.63), (0.225, 0.16, 0.165))
        slab.egg((side * 0.15, -0.09, 0.595), (0.165, 0.1, 0.12))
        loaf.egg((side * 0.17, -0.1, 0.05), (0.09, 0.12, 0.06))
        loaf.limb([(side * 0.32, 0.0, 0.33), (side * 0.41, -0.07, 0.24)], [0.06, 0.058], blend=0.03)
    loaf.build()
    slab.build()
    front = slab.face((0, 0, 0.42))
    shut(front, 0.15, 0.0, 0.043, "down", line=0.22)
    lips(front, -0.075, 0.026, "o")
    blush(front, 0.2, -0.075, 0.045, "#ffab8a")
    butter = dough("#ffe07a", 0.05, 0.018)
    butter.box((0.12, 0.0, 0.8), (0.26, 0.27, 0.1), radius=0.045, rot=(0, 10, 12)).egg((0.13, -0.02, 0.765), (0.19, 0.18, 0.05), rot=(0, 10, 0))
    butter.limb([(0.09, -0.14, 0.76), (0.09, -0.2, 0.7), (0.09, -0.21, 0.645)], [0.05, 0.04, 0.045], blend=0.03)
    butter.build(gloss=True)
    neck_at(0.2, 0.36, 0.2, 0.02)


def strawberry():
    """부끄럼쟁이 딸기. 잎사귀 모자를 푹 눌러썼다."""
    red, leaf = "#ff7489", "#8fd694"
    berry = dough(red)
    berry.egg((0, 0, 0.45), (0.385, 0.34, 0.385), taper=0.24)
    for side in (-1, 1):
        berry.egg((side * 0.105, -0.05, 0.05), (0.08, 0.1, 0.055), "#f0607a", blend=0.03)
        berry.limb([(side * 0.3, -0.12, 0.36), (side * 0.18, -0.29, 0.32)], [0.055, 0.056], blend=0.03)
    berry.build()
    front = berry.face((0, 0, 0.45))
    for x, z in ((-0.29, 0.13), (-0.11, 0.17), (0.11, 0.17), (0.29, 0.13), (0, 0.08), (-0.1, -0.24), (0.1, -0.24)):
        patch(front, x, z, 0.013, 0.02, "#fff0b3", lift=0.005, seg=10, rings=2)
    dots(front, 0.15, -0.015)
    lips(front, -0.075, 0.036, "smile", line=0.2)
    blush(front, 0.235, -0.07, 0.04, "#d8435f", "hatch")
    top = dough(leaf, 0.03)
    top.egg((0, 0, 0.82), (0.19, 0.17, 0.045))
    for i in range(6):
        a = i / 6 * math.tau + math.pi / 6
        dx, dy = math.cos(a), math.sin(a)
        top.limb([(dx * 0.1, dy * 0.09, 0.82), (dx * 0.27, dy * 0.24, 0.81), (dx * 0.39, dy * 0.35, 0.72)], [0.08, 0.095, 0.045], flat=(1, 1, 0.55))
    top.limb([(0, 0, 0.83), (0.02, 0, 0.93)], [0.036, 0.04])
    top.build()
    neck_at(0.24, 0.27, 0.25)


def pudding():
    """접시 위에서 출렁이는 푸딩. 캐러멜은 모자가 아니라 머리 모양이다."""
    cream, caramel = "#ffe8a3", "#bd7843"
    Skin((0, 0, 0.035), (0.54, 0.5, 0.035), puffy(2.4)).build("#ffffff", 40, True)
    body = dough(cream)
    body.turned((0, 0, 0.32), (0.42, 0.39, 0.29), cone(1.0, 0.74, 5))
    body.build()
    hair = dough(caramel, 0.04)
    hair.turned((0, 0, 0.585), (0.33, 0.305, 0.07), puffy(2.6))
    for turn, down in ((-150, 0.49), (-112, 0.45), (-70, 0.5), (-28, 0.44), (20, 0.48), (75, 0.44), (130, 0.48), (172, 0.45)):
        a = math.radians(turn)
        dx, dy = math.cos(a), math.sin(a) * 0.93
        hair.limb([(dx * 0.26, dy * 0.26, 0.6), (dx * 0.33, dy * 0.33, 0.56), (dx * 0.36, dy * 0.36, down)], [0.055, 0.06, 0.055])
    hair.limb([(0.0, 0, 0.64), (0.02, 0, 0.72), (0.09, 0, 0.75)], [0.07, 0.05, 0.035])
    hair.build(gloss=True)
    front = body.face((0, 0, 0.28))
    dots(front, 0.15, 0.0)
    lips(front, -0.05, 0.044, "w", line=0.15)
    blush(front, 0.23, -0.06, 0.045, "#ffab7d")
    neck_at(0.16, 0.4, 0.37)


def donut():
    """구멍으로 세상을 보는 도넛. 딸기 설탕옷을 입었다."""
    bread_color, icing = "#eec084", "#ffa9c6"
    body = dough(bread_color)
    body.donut((0, 0.03, 0.47), 0.27, 0.175)
    for side in (-1, 1):
        body.egg((side * 0.14, -0.06, 0.05), (0.08, 0.1, 0.055), blend=0.03)
    body.build()
    glaze = dough(icing)
    glaze.donut((0, -0.025, 0.47), 0.27, 0.165)
    edge = lambda p: p[:, 1] - 0.0 - 0.022 * np.sin(np.arctan2(p[:, 2] - 0.47, p[:, 0]) * 9)
    glaze.cut(edge)
    glaze.build(gloss=True)
    front = glaze.face((0, 0, 0.47))
    colors = ("#ffffff", "#fff09a", "#a9ecd0", "#bfe0ff")
    for i, turn in enumerate((-12, 22, 55, 90, 125, 158, 192)):
        a, far = math.radians(turn), 0.27 + (0.055 if i % 2 else -0.05)
        patch(front, math.cos(a) * far, math.sin(a) * far, 0.03, 0.012, colors[i % 4], lift=0.008, turn=turn * 2.3 + 30, seg=12, rings=2)
    dots(front, 0.15, -0.235)
    lips(front, -0.292, 0.04, "w", line=0.16)
    blush(front, 0.225, -0.275, 0.036, "#ff7ba3")
    neck_at(0.12, 0.22, 0.17, 0.0)


def ice_cream():
    """절대 녹지 않는 아이스크림. 딸기와 우유를 돌돌 말아 올렸다."""
    cone_color, cream = "#ecb878", "#fffaf0"
    shell = Skin((0, 0, 0.27), (0.27, 0.27, 0.27), cone(0.34, 0.98, 12))
    shell.build(cone_color, 36)
    belt(shell, 0.225, 0.05, "#dfa25f", lift=0.028, seg=36)
    for turn in (24, -24):
        for x in (-0.13, 0.0, 0.13):
            stroke(shell, [(x - 0.05 * turn / 24, -0.2), (x, -0.03), (x + 0.05 * turn / 24, 0.15)], 0.008, "#d2934f", 0.0)
    swirl_ = dough(cream, 0.035)
    swirl_.egg((0, 0, 0.67), (0.37, 0.34, 0.21)).egg((0.01, 0, 0.88), (0.255, 0.235, 0.12), "#ffc3d6", blend=0.03).egg((0.0, 0, 1.01), (0.155, 0.145, 0.09), blend=0.03)
    swirl_.limb([(0.0, 0, 1.03), (0.02, 0, 1.12), (0.07, 0, 1.15)], [0.08, 0.045, 0.028], "#ffc3d6", 0.03)
    swirl_.build()
    front = swirl_.face((0, 0, 0.65))
    dots(front, 0.15, 0.015)
    lips(front, -0.045, 0.042, "w", line=0.16)
    blush(front, 0.235, -0.04, 0.045, PINK)
    neck_at(0.49, 0.29, 0.27)


def cake():
    """생일 노래를 흥얼거리는 조각 케이크. 커다란 딸기를 이고 있다."""
    sponge, cream = "#ffe2a8", "#fffaf4"
    body = dough(sponge, 0.02)
    body.box((0, 0, 0.3), (0.74, 0.54, 0.52), radius=0.09)
    body.build(paint=lambda p: [mix(cream, "#ffb3c4", 0.0 if abs(z - 0.27) > 0.035 else 1.0) if abs(z - 0.27) < 0.05 else sponge for z in p[:, 2]])
    top = dough(cream, 0.045)
    top.box((0, 0, 0.59), (0.78, 0.58, 0.14), radius=0.068)
    for i, x in enumerate((-0.31, -0.16, 0.0, 0.16, 0.31)):
        top.limb([(x, -0.25, 0.56), (x, -0.275, 0.5 - 0.035 * (i % 2))], [0.07, 0.066])
    top.egg((0, 0, 0.67), (0.2, 0.19, 0.07))
    top.build()
    berry = dough("#ff7489")
    berry.egg((0, 0, 0.84), (0.145, 0.14, 0.15), taper=-0.25)
    berry.build(gloss=True)
    for i in range(5):
        a = i / 5 * math.tau + 0.3
        Skin((math.cos(a) * 0.06, math.sin(a) * 0.06, 0.975), (0.055, 0.03, 0.018), rot=(0, 0, math.degrees(a))).build("#8fd694", 12)
    for side in (-1, 1):
        ball((side * 0.17, -0.2, 0.04), (0.085, 0.11, 0.05), "#ffd592")
    front = body.face((0, 0, 0.36))
    shut(front, 0.165, 0.0, 0.044, "up", line=0.22)
    lips(front, -0.1, 0.034, "laugh")
    blush(front, 0.255, -0.05, 0.042, "#ff9d8c")
    neck_at(0.12, 0.4, 0.29)


def macaron():
    """설탕 왕관을 쓴 마카롱 나라의 왕"""
    shell, cream, gold = "#dcc0ff", "#fff3df", "#ffd35c"
    # 위아래 껍데기의 둥근 등과, 크림에 닿은 자리의 자잘한 주름
    for low, high, flip in ((0.04, 0.32, -1), (0.42, 0.82, 1)):
        half = dough(shell, 0.025)
        edge = high if flip < 0 else low
        half.turned((0, 0, edge), (0.44, 0.41, high - low), puffy(2.5))
        half.cut(lambda p, edge=edge, flip=flip: (edge - p[:, 2]) * flip)
        for i in range(22):
            a = i / 22 * math.tau
            half.egg((math.cos(a) * 0.42, math.sin(a) * 0.39, edge + flip * 0.022), (0.07, 0.07, 0.046))
        half.build()
        if flip > 0:
            front = half.face((0, 0, 0.6))
    filling = dough(cream, 0.03)
    filling.turned((0, 0, 0.37), (0.45, 0.42, 0.1), puffy(4))
    filling.build()
    dots(front, 0.155, 0.02)
    lips(front, -0.045, 0.046, "w", line=0.15)
    blush(front, 0.245, -0.045, 0.045, "#ff9fc0")
    crown_ = dough(gold, 0.02, 0.016)
    crown_.turned((0, 0, 0.84), (0.15, 0.15, 0.055), lambda z: 1.0)
    for i in range(5):
        a = i / 5 * math.tau - math.pi / 2
        crown_.limb([(math.cos(a) * 0.13, math.sin(a) * 0.13, 0.87), (math.cos(a) * 0.155, math.sin(a) * 0.155, 0.965)], [0.045, 0.034])
    crown_.build(gloss=True)
    neck_at(0.37, 0.45, 0.42)



def star_candy():
    """은하수를 끓여서 굳힌 별사탕. 분홍에서 하늘빛으로 물들었다."""
    body = dough("#ffffff", 0.05)
    body.egg((0, 0, 0.45), 0.31)
    # 고르게 돋은 뿔. 얼굴 자리는 비운다.
    for x, y, z in scatter(24):
        if y < -0.55 and abs(x) < 0.7 and -0.45 < z < 0.4:
            continue
        body.limb([(x * 0.27, y * 0.27, 0.45 + z * 0.27), (x * 0.355, y * 0.355, 0.45 + z * 0.355)], [0.105, 0.068], blend=0.03)
    for side in (-1, 1):
        body.egg((side * 0.12, -0.08, 0.05), (0.08, 0.1, 0.055), blend=0.03)
    shades = ("#a5c8ff", "#cbb4ff", "#ffb3d6", "#fff0b0")

    def night(points):
        result = []
        for z in points[:, 2]:
            t = min(2.999, max(0.0, (z - 0.05) / 0.78 * 3))
            result.append(mix(shades[int(t)], shades[int(t) + 1], t - int(t)))
        return result

    body.build(gloss=True, paint=night)
    front = body.face((0, 0, 0.45))
    dots(front, 0.135, -0.015)
    lips(front, -0.075, 0.034, "laugh")
    blush(front, 0.2, -0.08, 0.042, "#ff8fbb")
    neck_at(0.2, 0.25, 0.25)


# ---------------------------------------------------------------- 빨래집게: 바다 친구들
def octopus():
    """하이파이브를 기다리는 문어. 다리 하나를 번쩍 들었다."""
    red = "#ff9486"
    body = dough(red)
    body.egg((0, 0.02, 0.53), (0.4, 0.36, 0.335), taper=0.04).egg((0, 0, 0.22), (0.26, 0.25, 0.15))
    for turn, reach in ((-155, 0.4), (-115, 0.36), (-65, 0.36), (30, 0.36), (90, 0.36), (150, 0.36)):
        a = math.radians(turn)
        dx, dy = math.cos(a), math.sin(a)
        body.limb([(dx * 0.14, dy * 0.14, 0.2), (dx * reach * 0.8, dy * reach * 0.8, 0.075), (dx * reach * 1.1, dy * reach * 1.1, 0.085), (dx * reach * 1.2, dy * reach * 1.2, 0.15)], [0.1, 0.085, 0.07, 0.05], blend=0.04)
    body.limb([(0.18, -0.06, 0.22), (0.42, -0.1, 0.18), (0.52, -0.1, 0.34), (0.5, -0.1, 0.5), (0.58, -0.1, 0.56)], [0.095, 0.09, 0.082, 0.07, 0.05], blend=0.04)
    body.build()
    head = body.face((0, 0, 0.5))
    dots(head, 0.17, -0.02, 0.04)
    # 뾰족 내민 입
    spot = Vector(head.on(0, -0.08, 0.004))
    ring(tuple(spot), 0.032, 0.02, "#ffb9ac", rot=(80, 0, 0), seg=20, sides=10)
    blush(head, 0.265, -0.085, 0.05, "#ff6f7d")
    neck_at(0.29, 0.26, 0.25)


def crab():
    """가위만 내는 꽃게. 커다란 집게를 번쩍 들었다."""
    red, pale = "#ff8478", "#ffe0d3"
    body = dough(red)
    body.egg((0, 0, 0.3), (0.42, 0.3, 0.235)).egg((0, -0.09, 0.19), (0.29, 0.21, 0.12), pale, blend=0.02)
    for side in (-1, 1):
        for x, y in ((0.3, -0.1), (0.36, 0.03), (0.32, 0.15)):
            body.limb([(side * x, y, 0.18), (side * (x + 0.14), y * 1.2, 0.06)], [0.055, 0.045], blend=0.03)
        body.limb([(side * 0.34, -0.04, 0.38), (side * 0.51, -0.08, 0.46)], [0.065, 0.07], blend=0.04)
        body.egg((side * 0.55, -0.09, 0.6), (0.14, 0.095, 0.15), blend=0.04)
        # 벌린 집게의 틈
        body.egg((side * 0.52, -0.09, 0.77), (0.035, 0.2, 0.13), rot=(0, side * -12, 0), blend=0.02, carve=True)
        body.limb([(side * 0.15, -0.04, 0.48), (side * 0.16, -0.06, 0.6)], [0.038, 0.04], blend=0.03)
        body.egg((side * 0.16, -0.07, 0.66), 0.075, blend=0.03)
    body.build()
    head = body.face((0, 0, 0.66))
    dots(head, 0.16, 0.0, 0.036)
    front = body.face((0, 0, 0.36))
    lips(front, 0.0, 0.055, "w", line=0.14)
    blush(front, 0.17, 0.0, 0.045, "#ff5f73")
    neck_at(0.2, 0.4, 0.28, head=(0, 0))


def penguin():
    """멋으로 목도리를 두른 펭귄. 짧은 날개를 파닥인다."""
    navy, white = "#7f9fd6", "#fffdfa"
    body = dough(navy)
    body.egg((0, 0.02, 0.43), (0.36, 0.32, 0.42), taper=-0.2)
    body.egg((0, -0.12, 0.27), (0.27, 0.24, 0.26), white, blend=0.01)
    for side in (-1, 1):
        body.egg((side * 0.1, -0.13, 0.62), (0.165, 0.18, 0.14), white, blend=0.01)
        body.limb([(side * 0.31, 0.0, 0.43), (side * 0.45, -0.02, 0.33), (side * 0.5, -0.03, 0.27)], [0.075, 0.07, 0.045], blend=0.04, flat=(1, 0.65, 1))
        body.egg((side * 0.14, -0.19, 0.035), (0.095, 0.12, 0.045), "#ffbb63", blend=0.01)
    body.build()
    head = body.face((0, 0, 0.62))
    dots(head, 0.13, 0.0)
    Skin(head.on(0, -0.055, 0.005), (0.06, 0.055, 0.035)).build("#ffb347", 18)
    blush(head, 0.195, -0.065, 0.04, PINK)
    scarf = dough("#ff93a8", 0.03)
    points = [(math.cos(a) * 0.335, 0.02 + math.sin(a) * 0.31, 0.47 + math.sin(a) * 0.03) for a in (i / 16 * math.tau for i in range(17))]
    scarf.limb(points, 0.058, steps=2, flat=None)
    scarf.limb([(0.17, -0.26, 0.45), (0.2, -0.33, 0.35), (0.21, -0.35, 0.25)], [0.055, 0.065, 0.07], flat=(1, 0.6, 1))
    scarf.build()
    neck_at(0.47, 0.32, 0.3, 0.02)


def jellyfish():
    """흐물흐물 떠다니며 조는 해파리"""
    lilac, frill = "#d9c2ff", "#efe0ff"
    cap = dough(lilac)
    cap.turned((0, 0, 0.72), (0.44, 0.41, 0.33), lambda z: math.sqrt(max(0.0, 1 - max(z, -0.1) ** 2)) if z > -0.5 else 0.0)
    cap.build()
    rim = dough(frill, 0.04)
    for i in range(12):
        a = i / 12 * math.tau
        rim.egg((math.cos(a) * 0.385, math.sin(a) * 0.36, 0.52), (0.115, 0.115, 0.08))
    for i, (turn, reach) in enumerate(((-140, 0.24), (-90, 0.16), (-40, 0.24), (40, 0.24), (90, 0.18), (140, 0.24))):
        a = math.radians(turn)
        x, y = math.cos(a) * reach, math.sin(a) * reach
        rim.limb([(x, y, 0.5), (x * 1.12 + 0.045, y, 0.34), (x * 1.12 - 0.035, y, 0.2), (x * 1.2 + 0.04, y, 0.06)], [0.075, 0.07, 0.064, 0.055], ("#ffc4dc", "#c9dcff")[i % 2])
    rim.build()
    front = cap.face((0, 0, 0.74))
    shut(front, 0.165, 0.0, 0.046, "down", line=0.21)
    lips(front, -0.085, 0.034, "smile", line=0.2)
    blush(front, 0.245, -0.08, 0.05, "#ff9fc6")
    neck_at(0.5, 0.36, 0.34)


def turtle():
    """천천히 웃는 거북이. 동그란 등딱지를 업고 아장아장 걷는다."""
    skin, shell, rim = "#b5e3a0", "#6fc09a", "#f3e3b0"
    at = rump(52)
    body = dough(skin)
    body.egg(at(0.2, 0, 0.23), (0.33, 0.32, 0.13))
    for side in (-1, 1):
        for back, out in ((-0.02, 0.2), (0.42, 0.2)):
            body.limb([at(back, side * out, 0.18), at(back - 0.02, side * (out + 0.03), 0.06)], [0.085, 0.08], blend=0.04)
    body.limb([at(0.5, 0, 0.18), at(0.62, 0, 0.13)], [0.06, 0.03])
    hx, hy, hz = at(-0.24, 0, 0.53)
    body.limb([at(-0.04, 0, 0.26), (hx, hy, hz - 0.1)], [0.14, 0.13])
    body.egg((hx, hy, hz), (0.275, 0.24, 0.22), taper=-0.08)
    body.build()
    cx, cy, _ = at(0.22, 0, 0)
    dome = dough(shell, 0.04)
    dome.turned((cx, cy, 0.4), (0.37, 0.36, 0.26), lambda z: math.sqrt(max(0.0, 1 - max(z, 0.0) ** 2)) if z > -0.48 else 0.0)
    dome.build()
    ring((cx, cy, 0.275), 0.335, 0.06, rim, seg=36, sides=10)
    side_of = dome.face((cx, cy, 0.42), yaw=38)
    for x, z in ((0.0, 0.1), (0.15, 0.0), (-0.12, -0.03), (0.04, -0.07)):
        patch(side_of, x, z, 0.055, 0.05, "#8fd3ae", lift=0.004, seg=18, rings=2)
    head = body.face((hx, hy, hz))
    dots(head, 0.125, -0.005, 0.035)
    lips(head, -0.075, 0.05, "wide", line=0.14)
    blush(head, 0.185, -0.065, 0.04, "#ffa99a")
    neck_at(0.36, 0.15, 0.15, hy + 0.05, hx + 0.02, head=(hx, hy))


def whale():
    """바다가 그리워 물을 뿜는 고래"""
    blue, belly = "#8fc4f2", "#fdfdff"
    body = dough(blue)
    body.egg((0, 0, 0.35), (0.46, 0.46, 0.335), taper=-0.08)
    body.egg((0, -0.07, 0.2), (0.4, 0.4, 0.2), belly, blend=0.01)
    body.limb([(0.1, 0.36, 0.34), (0.3, 0.5, 0.42), (0.42, 0.48, 0.6)], [0.17, 0.1, 0.07])
    for side in (-1, 1):
        body.limb([(0.42, 0.48, 0.6), (0.42 + side * 0.12, 0.46, 0.7)], [0.065, 0.062], blend=0.04, flat=(1, 0.6, 1))
        body.limb([(side * 0.4, -0.08, 0.22), (side * 0.56, -0.12, 0.11)], [0.08, 0.06], blend=0.04, flat=(1, 1, 0.65))
    body.build()
    front = body.face((0, 0, 0.36))
    dots(front, 0.24, 0.0, 0.04)
    lips(front, -0.09, 0.055, "smile", line=0.15)
    blush(front, 0.33, -0.075, 0.045, PINK)
    # 뿜어 올린 물
    water = dough("#cfeaff", 0.03)
    water.limb([(0, 0, 0.66), (0, 0, 0.8)], [0.04, 0.042])
    for side in (-1, 1):
        water.limb([(0, 0, 0.79), (side * 0.09, 0, 0.9), (side * 0.19, 0, 0.84)], [0.042, 0.055, 0.06])
    water.build(gloss=True)
    neck_at(0.14, 0.4, 0.4)


def seahorse():
    """황금빛 갈기를 하루에 백 번 빗는 해마"""
    gold, belly, mane_color = "#ffd06b", "#fff0c4", "#ff9f6e"
    body = dough(gold)
    body.egg((0, 0, 0.83), (0.285, 0.26, 0.235), taper=-0.06)
    body.limb([(0, 0.03, 0.7), (0.02, 0.05, 0.5), (0.03, 0.04, 0.33), (0.0, 0.02, 0.17), (-0.09, -0.02, 0.09), (-0.19, -0.04, 0.12), (-0.18, -0.04, 0.21)], [0.15, 0.205, 0.165, 0.11, 0.085, 0.07, 0.05])
    body.egg((0.015, -0.1, 0.47), (0.12, 0.1, 0.17), belly, blend=0.02)
    body.limb([(0, -0.2, 0.78), (0, -0.32, 0.765)], [0.075, 0.062], blend=0.05)
    body.egg((0, -0.36, 0.765), (0.075, 0.04, 0.066), belly, blend=0.02)
    for side in (-1, 1):
        body.egg((side * 0.21, 0.02, 0.53), (0.085, 0.03, 0.075), mane_color, rot=(0, side * -30, 0), blend=0.02)
    for i, (y, z) in enumerate(((-0.03, 1.07), (0.1, 1.06), (0.21, 0.98), (0.27, 0.86), (0.25, 0.73))):
        body.egg((y, 0.02 + i * 0.035, z), (0.085, 0.085, 0.08), mane_color, blend=0.03)
    body.build()
    head = body.face((0, 0, 0.83))
    dots(head, 0.15, 0.0)
    blush(head, 0.205, -0.07, 0.038, "#ff9d8c")
    neck_at(0.63, 0.17, 0.17, 0.04, head=(0, 0.0))


def star_whale():
    """밤하늘을 헤엄치는 별고래. 꼬리를 하늘로 세우고 단잠에 빠졌다."""
    night, belly = "#8a83dc", "#d9d4ff"
    body = dough(night)
    body.egg((-0.05, -0.02, 0.31), (0.43, 0.38, 0.3), rot=(0, -8, 0))
    body.egg((-0.07, -0.08, 0.18), (0.36, 0.33, 0.175), belly, blend=0.01)
    body.limb([(0.2, 0.08, 0.36), (0.43, 0.12, 0.48), (0.46, 0.1, 0.72), (0.4, 0.08, 0.86)], [0.22, 0.14, 0.085, 0.065])
    for side in (-1, 1):
        body.limb([(0.4, 0.08, 0.86), (0.4 + side * 0.14, 0.06, 0.97)], [0.06, 0.062], blend=0.04, flat=(1, 0.6, 1))
    body.limb([(-0.38, -0.12, 0.2), (-0.53, -0.18, 0.1)], [0.075, 0.055], blend=0.04, flat=(1, 1, 0.65))
    body.limb([(0.24, -0.26, 0.17), (0.35, -0.38, 0.08)], [0.075, 0.055], blend=0.04, flat=(1, 1, 0.65))
    body.build()
    front = body.face((-0.07, 0, 0.34))
    shut(front, 0.19, 0.0, 0.046, "down", ink="#3d3566", line=0.21)
    lips(front, -0.075, 0.036, "smile", ink="#3d3566", line=0.18)
    blush(front, 0.275, -0.06, 0.045, "#ff9fd0")
    for x, z, size in ((-0.08, 0.19, 0.045), (0.14, 0.215, 0.028), (-0.23, 0.155, 0.024)):
        spot = Vector(front.on(x, z, 0.0))
        out = front.frame(*front.front(x, z))[2]
        prism(star_outline(size, size * 0.58), 0.024, "#ffe27a", pos=tuple(spot), rot=(-math.degrees(math.asin(max(-1, min(1, out.z)))), math.degrees(out.x) * 0.4, math.degrees(math.atan2(out.x, -out.y)) * 0.5), bevel=0.008, gloss=True)
    neck_at(0.12, 0.36, 0.33, -0.04, -0.06, head=(-0.07, -0.02))


# ---------------------------------------------------------------- 사격: 장난감 친구들
def duck():
    """맞아도 꽥 하고 웃어 주는 오리. 물 위에 뜬 듯 동그랗게 앉았다."""
    yellow, bill = "#ffe07a", "#ffa95c"
    body = dough(yellow)
    body.egg((0, 0.06, 0.25), (0.35, 0.37, 0.25)).egg((0, -0.03, 0.64), (0.31, 0.28, 0.265), taper=-0.06)
    body.limb([(0, 0.32, 0.3), (0, 0.46, 0.42)], [0.13, 0.05])
    for side in (-1, 1):
        body.limb([(side * 0.3, -0.02, 0.34), (side * 0.42, 0.0, 0.33), (side * 0.5, 0.02, 0.41)], [0.1, 0.1, 0.05], blend=0.04, flat=(1, 0.6, 1))
        body.egg((side * 0.13, -0.28, 0.035), (0.09, 0.12, 0.04), bill, blend=0.01)
    body.limb([(0, 0.0, 0.88), (0.02, 0.0, 0.97), (0.08, 0.0, 1.0)], [0.045, 0.034, 0.026], blend=0.03)
    body.build()
    head = body.face((0, 0, 0.64))
    dots(head, 0.15, 0.015)
    lip = dough(bill, 0.02, 0.016)
    spot = Vector(head.on(0, -0.055, 0.0))
    lip.egg((0, spot.y - 0.025, spot.z + 0.008), (0.1, 0.095, 0.034)).egg((0, spot.y - 0.01, spot.z - 0.028), (0.075, 0.07, 0.024), "#f08c48", blend=0.005)
    lip.build()
    blush(head, 0.22, -0.06, 0.045, "#ffa27a")
    neck_at(0.43, 0.22, 0.22, 0.0, head=(0, -0.03))


def frog():
    """폴짝 뛰고 싶은 걸 꾹 참는 개구리 왕자. 나비넥타이를 맸다."""
    green, pale = "#a3dc8c", "#f2fbdc"
    body = dough(green)
    body.egg((0, 0.05, 0.2), (0.3, 0.27, 0.2)).egg((0, -0.12, 0.19), (0.18, 0.13, 0.14), pale, blend=0.02)
    body.egg((0, 0, 0.52), (0.42, 0.33, 0.25), taper=-0.06)
    for side in (-1, 1):
        body.egg((side * 0.21, -0.02, 0.75), (0.125, 0.115, 0.115), blend=0.05)
        # 접은 뒷다리와 앞발
        body.egg((side * 0.34, 0.04, 0.14), (0.14, 0.2, 0.14), blend=0.04)
        body.egg((side * 0.37, -0.2, 0.04), (0.11, 0.1, 0.045), blend=0.03)
        body.limb([(side * 0.16, -0.12, 0.2), (side * 0.13, -0.26, 0.045)], [0.055, 0.058], blend=0.03)
    body.build()
    head = body.face((0, 0, 0.75))
    dots(head, 0.215, 0.0, 0.044)
    front = body.face((0, 0, 0.52))
    lips(front, -0.005, 0.11, "wide", line=0.085)
    blush(front, 0.29, -0.02, 0.055, "#ff9fa8")
    for side in (-1, 1):
        Skin((side * 0.075, -0.285, 0.265), (0.05, 0.035, 0.075), drop(-0.4), (0, side * 90, 0)).build("#ff8fa6", 16)
    ball((0, -0.3, 0.265), (0.03, 0.03, 0.032), "#f0708c", seg=14)
    neck_at(0.3, 0.27, 0.24, 0.02)


def ghost():
    """놀라게 하고 싶은데 다들 귀엽다고만 해서 시무룩한 꼬마 유령"""
    white, hat = "#fbf8ff", "#b9a0f0"
    body = dough(white)
    body.turned((0, 0, 0.46), (0.36, 0.32, 0.42), lambda z: math.sqrt(max(0.0, 1 - max(z, 0.0) ** 2)) * (1.04 - 0.1 * min(z, 0.0)))
    for i in range(7):
        a = i / 7 * math.tau - math.pi / 2
        body.egg((math.cos(a) * 0.3, math.sin(a) * 0.27, 0.085), (0.125, 0.125, 0.085), blend=0.04)
    body.limb([(0.32, 0.0, 0.3), (0.46, 0.04, 0.17), (0.56, 0.05, 0.2)], [0.15, 0.085, 0.03])
    for side in (-1, 1):
        body.limb([(side * 0.31, -0.08, 0.45), (side * 0.42, -0.2, 0.42)], [0.07, 0.055], blend=0.04)
    body.build()
    head = body.face((0, 0, 0.58))
    dots(head, 0.145, 0.0, 0.042)
    brow(head, 0.15, 0.1, 0.038, -22, 0.012, "#8d82a8")
    lips(head, -0.085, 0.03, "pout", line=0.22)
    blush(head, 0.215, -0.07, 0.042, "#ffb5cf")
    cap = dough(hat, 0.03)
    Skin((0.06, 0, 0.875), (0.25, 0.24, 0.026), puffy(2.2)).build(hat, 36)
    cap.limb([(0.06, 0, 0.88), (0.08, 0, 1.0), (0.13, 0, 1.12), (0.21, 0, 1.13)], [0.135, 0.1, 0.055, 0.03])
    cap.build()
    neck_at(0.42, 0.36, 0.32, head=(0.06, 0))


def cactus():
    """솜 가시라 안아도 아프지 않은 선인장. 칭찬을 들으면 꽃이 핀다."""
    green, pot = "#8ed0a0", "#f2a684"
    vase = dough(pot, 0.03)
    vase.turned((0, 0, 0.14), (0.27, 0.27, 0.14), cone(0.78, 0.98, 10))
    vase.turned((0, 0, 0.27), (0.32, 0.32, 0.055), puffy(3.2))
    vase.build()
    body = dough(green)
    body.egg((0, 0, 0.6), (0.29, 0.27, 0.37))
    body.limb([(-0.24, 0, 0.5), (-0.42, 0, 0.52), (-0.44, 0, 0.7)], [0.085, 0.088, 0.085], blend=0.04)
    body.limb([(0.24, 0, 0.58), (0.41, 0, 0.61), (0.43, 0, 0.83)], [0.085, 0.088, 0.085], blend=0.04)
    body.build()
    front = body.face((0, 0, 0.6))
    for x, z in ((-0.15, 0.2), (0.0, 0.24), (0.15, 0.2), (-0.17, -0.16), (0.17, -0.16)):
        for side in (-1, 1):
            stroke(front, [(x, z), (x + side * 0.016, z + 0.026)], 0.008, "#fdfff0", 0.0)
    dots(front, 0.13, 0.01)
    lips(front, -0.055, 0.04, "w", line=0.16)
    blush(front, 0.195, -0.055, 0.042, "#ff9fa8")
    flower = dough("#ff9cc0", 0.02, 0.016)
    for i in range(5):
        a = i / 5 * math.tau + math.pi / 2
        flower.egg((0.02 + math.cos(a) * 0.085, -0.03 + math.sin(a) * 0.075, 0.975), (0.066, 0.06, 0.036))
    flower.egg((0.02, -0.035, 0.995), (0.05, 0.05, 0.036), "#ffe07a", blend=0.005)
    flower.build()
    neck_at(0.36, 0.25, 0.24)


def dino():
    """크앙! 하고 울지만 "꺄앙"으로 들리는 아기 공룡. 알껍데기를 아직 쓰고 있다."""
    mint, pale, spike = "#92dccb", "#fff6d9", "#ffb98a"
    body = dough(mint)
    body.egg((0, 0.04, 0.23), (0.245, 0.23, 0.23), taper=-0.14).egg((0, -0.12, 0.2), (0.15, 0.1, 0.15), pale, blend=0.02)
    body.egg((0, -0.01, 0.64), (0.35, 0.31, 0.27), taper=-0.08)
    body.limb([(0, 0.18, 0.14), (0.16, 0.34, 0.09), (0.34, 0.36, 0.11)], [0.15, 0.1, 0.04])
    feet(body, 0.14, -0.13, 0.06, 0.095)
    for side in (-1, 1):
        body.limb([(side * 0.19, -0.05, 0.36), (side * 0.31, -0.13, 0.42)], [0.058, 0.05], blend=0.03)
    for y, z in ((0.29, 0.7), (0.3, 0.54), (0.27, 0.36)):
        body.egg((0, y, z), (0.035, 0.07, 0.07), spike, blend=0.02)
    body.build()
    head = body.face((0, 0, 0.62))
    dots(head, 0.165, 0.0)
    lips(head, -0.075, 0.066, "roar")
    blush(head, 0.25, -0.075, 0.045, "#ff9fa8")
    # 톱니처럼 깨진 알껍데기
    egg_ = dough("#fffaf0", 0.02, 0.018)
    egg_.egg((0, 0.0, 0.7), (0.355, 0.315, 0.285))
    egg_.cut(lambda p: 0.845 + 0.032 * np.abs(((np.arctan2(p[:, 1], p[:, 0]) / math.tau * 9) % 1) * 2 - 1) * 2 - p[:, 2])
    egg_.build()
    neck_at(0.42, 0.21, 0.2, 0.02)


def robot():
    """포옹을 배우는 꼬마 로봇. 두 팔을 벌리고 기다린다."""
    blue, screen, red = "#b5d4f5", "#4a5578", "#ff9d9d"
    body = dough(blue, 0.03)
    body.box((0, 0, 0.67), (0.76, 0.52, 0.46), radius=0.17).box((0, 0, 0.27), (0.42, 0.34, 0.32), radius=0.12)
    body.limb([(0, 0, 0.38), (0, 0, 0.5)], 0.1)
    for side in (-1, 1):
        body.limb([(side * 0.18, 0, 0.32), (side * 0.34, -0.05, 0.36), (side * 0.42, -0.1, 0.45)], [0.055, 0.055, 0.055], blend=0.02)
        body.egg((side * 0.44, -0.11, 0.48), 0.075, red, blend=0.01)
        body.egg((side * 0.12, -0.05, 0.055), (0.1, 0.13, 0.06), red, blend=0.01)
        body.egg((side * 0.385, 0, 0.67), (0.05, 0.1, 0.1), red, blend=0.01)
    body.build()
    front = body.face((0, 0, 0.67))
    square = lambda a: (math.copysign(abs(math.cos(a)) ** 0.5, math.cos(a)), math.copysign(abs(math.sin(a)) ** 0.5, math.sin(a)))
    patch(front, 0, 0, 0.275, 0.15, screen, lift=0.012, seg=40, rings=5, outline=square, gloss=True)
    for side in (-1, 1):
        lib._eyes.append(Vector(front.on(side * 0.13, 0.015, 0.02)))
        patch(front, side * 0.13, 0.015, 0.03, 0.044, "#a9f5e4", lift=0.01, seg=18, rings=3, base=0.012, floating=True, gloss=True)
        patch(front, side * 0.195, -0.06, 0.03, 0.018, "#ff9db4", lift=0.004, seg=14, rings=2, base=0.012, floating=True)
    lips(front, -0.05, 0.036, "smile", ink="#a9f5e4", line=0.2, out=0.013)
    prism(heart_outline(0.075), 0.05, "#ff8fa6", pos=(0, -0.165, 0.29), bevel=0.018, gloss=True)
    tube([(0, 0, 0.88), (0, 0, 1.0)], 0.018, "#8fb2dc")
    ball((0, 0, 1.04), (0.06,) * 3, "#ffd76e", gloss=True, seg=18)
    neck_at(0.42, 0.13, 0.13)


def dragon():
    """모아 둔 금화를 꼭 끌어안은 꼬마 용. 불 대신 따뜻한 바람을 분다."""
    pink, pale, gold = "#ff9fae", "#fff0d9", "#ffd35c"
    body = dough(pink)
    body.egg((0, 0.05, 0.24), (0.26, 0.24, 0.24), taper=-0.14)
    body.egg((0, 0, 0.66), (0.35, 0.3, 0.265), taper=-0.08)
    body.egg((0, -0.24, 0.585), (0.15, 0.09, 0.08), "#ffc3c6", blend=0.04)
    body.limb([(0.05, 0.2, 0.14), (0.3, 0.26, 0.09), (0.45, 0.12, 0.09), (0.47, 0.0, 0.14)], [0.14, 0.1, 0.07, 0.03])
    feet(body, 0.17, -0.2, 0.065, 0.095)
    for side in (-1, 1):
        body.limb([(side * 0.2, 0.0, 0.88), (side * 0.25, 0.02, 0.99), (side * 0.24, 0.03, 1.07)], [0.062, 0.045, 0.022], pale, 0.02)
        body.limb([(side * 0.31, 0.02, 0.74), (side * 0.44, 0.03, 0.8)], [0.07, 0.035], blend=0.04, flat=(1, 0.55, 1))
        body.limb([(side * 0.2, -0.03, 0.38), (side * 0.25, -0.2, 0.33), (side * 0.17, -0.3, 0.3)], [0.06, 0.06, 0.058], blend=0.03)
        # 동그란 날개
        body.limb([(side * 0.14, 0.22, 0.42), (side * 0.38, 0.3, 0.55)], [0.05, 0.1], "#ffc98f", 0.02, flat=(1, 0.4, 1))
        body.limb([(side * 0.14, 0.22, 0.4), (side * 0.42, 0.3, 0.42)], [0.05, 0.08], "#ffc98f", 0.02, flat=(1, 0.4, 1))
    body.build()
    head = body.face((0, 0, 0.66))
    dots(head, 0.165, 0.0)
    for side in (-1, 1):
        patch(head, side * 0.045, -0.045, 0.012, 0.012, "#d9627c", lift=0.002, seg=10, rings=2)
    lips(head, -0.105, 0.045, "smile", line=0.17)
    blush(head, 0.25, -0.075, 0.045, "#ff7088")
    Skin((0, -0.29, 0.25), (0.165, 0.165, 0.045), puffy(3.4), (82, 0, 0)).build(gold, 34, True)
    prism(star_outline(0.085, 0.05), 0.03, "#fff1b0", pos=(0, -0.335, 0.257), rot=(-8, 0, 0), bevel=0.012, gloss=True)
    neck_at(0.45, 0.25, 0.25, 0.0)


def alien():
    """사격 기계를 우주선인 줄 알고 탄 외계인. 손을 흔들며 출발을 기다린다."""
    green, ship = "#bdeba6", "#cbbcf7"
    plate = Skin((0, 0, 0.13), (0.55, 0.52, 0.12), lambda z: max(0.0, 1 - abs(z) ** 1.7) ** 0.75)
    plate.build(ship, 44, True)
    for i in range(8):
        a = i / 8 * math.tau - math.pi / 2 + 0.2
        ball((math.cos(a) * 0.45, math.sin(a) * 0.425, 0.165), (0.038, 0.038, 0.03), ("#ffe07a", "#ffa9c6", "#a9ecd8")[i % 3], gloss=True, seg=12)
    body = dough(green)
    body.egg((0, 0, 0.29), (0.17, 0.16, 0.15)).egg((0, -0.01, 0.68), (0.36, 0.3, 0.28), taper=0.14)
    body.limb([(-0.13, -0.02, 0.33), (-0.25, -0.13, 0.27)], [0.05, 0.052], blend=0.03)
    body.limb([(0.13, -0.02, 0.33), (0.31, -0.08, 0.33), (0.4, -0.1, 0.46)], [0.05, 0.05, 0.058], blend=0.03)
    for side in (-1, 1):
        body.limb([(side * 0.12, 0, 0.92), (side * 0.17, 0, 1.03)], [0.026, 0.022], blend=0.02)
        body.egg((side * 0.18, 0, 1.07), 0.052, "#ffe07a", blend=0.005)
    body.build()
    head = body.face((0, 0, 0.66))
    for side in (-1, 1):
        bead(head, side * 0.15, -0.01, 0.075, DOT, 0.16, 0.72, side * -16, 0.22, sink=False)
    lips(head, -0.125, 0.03, "smile", line=0.22)
    blush(head, 0.245, -0.1, 0.04, "#ff9fb0")
    neck_at(0.41, 0.14, 0.13)


# ---------------------------------------------------------------- 윷놀이: 말판 친구들
def pig():
    """누구보다 자신 있게 한 칸을 걷는, 공처럼 동그란 아기 돼지"""
    pink, deep = "#ffc0cb", "#ff9db0"
    body = dough(pink)
    body.egg((0, 0, 0.42), (0.42, 0.39, 0.375))
    for side in (-1, 1):
        body.limb([(side * 0.17, -0.14, 0.14), (side * 0.18, -0.16, 0.05)], [0.085, 0.078], blend=0.03)
        body.limb([(side * 0.2, 0.17, 0.14), (side * 0.21, 0.19, 0.05)], [0.085, 0.078], blend=0.03)
        body.limb([(side * 0.21, -0.04, 0.72), (side * 0.29, -0.09, 0.83), (side * 0.34, -0.17, 0.78)], [0.1, 0.075, 0.03], blend=0.04, flat=(1, 0.65, 1))
    body.egg((0, -0.37, 0.38), (0.115, 0.055, 0.085), deep, blend=0.015)
    body.limb([(0, 0.36, 0.42), (0.06, 0.45, 0.47), (0.0, 0.48, 0.53), (-0.04, 0.46, 0.46)], [0.035, 0.032, 0.028, 0.022], blend=0.02)
    body.build()
    head = body.face((0, 0, 0.42))
    dots(head, 0.19, 0.03)
    for side in (-1, 1):
        patch(head, side * 0.036, -0.038, 0.013, 0.022, "#c95f78", lift=0.002, seg=12, rings=2)
    lips(head, -0.155, 0.036, "smile", line=0.2)
    blush(head, 0.27, -0.055, 0.052, "#ff8ba3")
    neck_at(0.2, 0.36, 0.34)


def sapsal():
    """털이 눈을 덮은 삽살개. 걸레처럼 복슬복슬한 털 사이로 코와 혀만 보인다."""
    fur, light = "#e9d9bd", "#f7ecd8"
    body = dough(fur, 0.045)
    body.egg((0, 0.03, 0.27), (0.35, 0.32, 0.27)).egg((0, 0, 0.64), (0.37, 0.32, 0.28))
    # 바닥까지 늘어진 몸의 털
    for i in range(11):
        a = i / 11 * math.tau - math.pi / 2
        x, y = math.cos(a), math.sin(a)
        body.limb([(x * 0.26, 0.03 + y * 0.23, 0.36), (x * 0.36, 0.03 + y * 0.32, 0.17), (x * 0.37, 0.03 + y * 0.33, 0.055)], [0.1, 0.105, 0.06])
    # 귀와 정수리에서 눈을 덮고 내려온 털
    for side in (-1, 1):
        body.limb([(side * 0.24, 0.02, 0.83), (side * 0.39, 0.0, 0.68), (side * 0.41, -0.03, 0.45)], [0.1, 0.125, 0.07], light, 0.03)
    for x, low in ((-0.235, 0.56), (-0.12, 0.575), (0.0, 0.62), (0.12, 0.575), (0.235, 0.56)):
        body.limb([(x * 0.35, -0.04, 0.9), (x * 0.85, -0.24, 0.78), (x, -0.3 + abs(x) * 0.3, low)], [0.08, 0.1, 0.05], light, 0.02)
    for side in (-1, 1):
        body.egg((side * 0.075, -0.3, 0.485), (0.095, 0.08, 0.075), light, blend=0.03)
    body.build()
    head = body.face((0, 0, 0.6))
    # 눈은 털 속에 있어 보이지 않지만, 안경을 씌울 자리는 적어 둔다.
    for side in (-1, 1):
        lib._eyes.append(Vector(head.on(side * 0.14, 0.03, 0.01)))
    spot = Vector(head.on(0, -0.065, 0.0))
    ball((spot.x, spot.y - 0.012, spot.z), (0.052, 0.04, 0.04), DOT, gloss=True, seg=20)
    tongue = dough("#ff93a6", 0.02, 0.016)
    spot = Vector(head.on(0.0, -0.155, 0.0))
    tongue.limb([(0, spot.y + 0.03, spot.z + 0.01), (0, spot.y - 0.02, spot.z - 0.06)], [0.036, 0.042], flat=(1, 0.5, 1))
    tongue.build()
    neck_at(0.42, 0.33, 0.3, 0.02)


def sheep():
    """몇 칸 갔는지 세다가 잠든 양. 구름 같은 털에 폭 파묻혔다."""
    wool, skin, dark = "#fffaf2", "#ffe3d0", "#b59a94"
    body = dough(wool, 0.05)
    body.egg((0, 0.06, 0.4), (0.36, 0.33, 0.27))
    for x, y, z in scatter(26):
        if y < -0.6 and z > -0.3:
            continue
        body.egg((x * 0.34, 0.07 + y * 0.31, 0.4 + z * 0.24), 0.125)
    for side in (-1, 1):
        for y in (-0.1, 0.24):
            body.limb([(side * 0.17, y, 0.16), (side * 0.175, y, 0.05)], [0.062, 0.06], dark, 0.01)
    body.egg((0, -0.25, 0.44), (0.235, 0.17, 0.2), skin, blend=0.01)
    for side in (-1, 1):
        body.limb([(side * 0.2, -0.22, 0.52), (side * 0.36, -0.25, 0.47)], [0.055, 0.06], skin, 0.02, flat=(1, 0.6, 1))
    for x, z, size in ((-0.13, 0.62, 0.1), (0.0, 0.66, 0.115), (0.13, 0.62, 0.1)):
        body.egg((x, -0.27, z), size, blend=0.03)
    body.build()
    head = body.face((0, 0, 0.42))
    shut(head, 0.115, 0.02, 0.038, "down", line=0.23)
    lips(head, -0.055, 0.034, "w", line=0.17)
    blush(head, 0.165, -0.05, 0.038, PINK)
    neck_at(0.25, 0.32, 0.3, 0.04, head=(0, -0.2))


def calf():
    """웃을 때마다 방울이 딸랑거리는 송아지"""
    fur, white, spot_color = "#f1bd85", "#fff8ee", "#c98a5a"
    at = rump(-44)
    body = dough(fur)
    body.limb([at(0.0, 0, 0.3), at(0.38, 0, 0.3)], [0.195, 0.19])
    body.egg(at(0.36, 0.12, 0.36), (0.13, 0.13, 0.12), spot_color, blend=0.005)
    for side in (-1, 1):
        for back in (-0.02, 0.42):
            body.limb([at(back, side * 0.11, 0.2), at(back, side * 0.115, 0.07)], [0.075, 0.068], blend=0.04)
            body.limb([at(back, side * 0.115, 0.055), at(back, side * 0.115, 0.045)], [0.07, 0.074], "#8a6a5c", 0.01)
    body.limb([at(0.55, 0, 0.36), at(0.66, 0, 0.26), at(0.66, 0, 0.17)], [0.03, 0.026, 0.045], blend=0.03)
    hx, hy, hz = at(-0.13, 0, 0.66)
    body.egg((hx, hy, hz), (0.32, 0.27, 0.255), taper=-0.04)
    body.egg((hx, hy - 0.2, hz - 0.12), (0.2, 0.12, 0.11), white, blend=0.015)
    for side in (-1, 1):
        body.limb([(hx + side * 0.27, hy + 0.0, hz + 0.1), (hx + side * 0.43, hy - 0.03, hz + 0.06)], [0.07, 0.066], blend=0.04, flat=(1, 0.6, 1))
        body.limb([(hx + side * 0.14, hy, hz + 0.22), (hx + side * 0.17, hy, hz + 0.32)], [0.045, 0.03], white, 0.02)
    body.build()
    head = body.face((hx, hy, hz))
    shut(head, 0.155, 0.02, 0.044, "up", line=0.22)
    for side in (-1, 1):
        patch(head, side * 0.06, -0.075, 0.014, 0.018, "#d99a86", lift=0.002, seg=12, rings=2)
    lips(head, -0.13, 0.042, "smile", line=0.17)
    blush(head, 0.24, -0.05, 0.042, "#ff9d8c")
    bell = Skin((hx, hy - 0.14, 0.355), (0.072, 0.072, 0.066), puffy(2.4)).build("#ffd35c", 22, True)
    stroke(bell, [(-0.03, -0.012), (0.03, -0.012)], 0.009, "#a8742c", 0.0)
    neck_at(0.44, 0.19, 0.19, hy + 0.06, hx, head=(hx, hy))


def pony():
    """다섯 칸을 한숨에 달리는 조랑말. 네발이 땅에서 떠 있다."""
    fur, mane_color, white = "#cf9c78", "#8a6152", "#fff6ea"
    at = rump(62)
    body = dough(fur)
    body.limb([at(0.0, 0, 0.42), at(0.38, 0, 0.36)], [0.185, 0.18])
    for side in (-1, 1):
        body.limb([at(-0.02, side * 0.1, 0.34), at(-0.22, side * 0.11, 0.24), at(-0.3, side * 0.11, 0.15)], [0.078, 0.068, 0.062], blend=0.04)
        body.egg(at(-0.32, side * 0.11, 0.125), (0.066, 0.07, 0.055), mane_color, blend=0.01)
        body.limb([at(0.42, side * 0.1, 0.28), at(0.58, side * 0.11, 0.16), at(0.7, side * 0.11, 0.11)], [0.085, 0.068, 0.062], blend=0.04)
        body.egg(at(0.725, side * 0.11, 0.1), (0.066, 0.07, 0.055), mane_color, blend=0.01)
    hx, hy, hz = at(-0.17, 0, 0.76)
    body.egg((hx, hy, hz), (0.3, 0.26, 0.255), taper=-0.04)
    body.egg((hx, hy - 0.19, hz - 0.115), (0.16, 0.12, 0.1), white, blend=0.02)
    body.egg((hx, hy - 0.2, hz + 0.09), (0.045, 0.09, 0.12), white, blend=0.005)
    for side in (-1, 1):
        body.limb([(hx + side * 0.17, hy + 0.02, hz + 0.19), (hx + side * 0.2, hy + 0.02, hz + 0.3)], [0.06, 0.03], blend=0.03, flat=(1, 0.65, 1))
    # 바람에 날리는 갈기와 꼬리
    body.egg((hx + 0.03, hy - 0.08, hz + 0.25), (0.1, 0.1, 0.075), mane_color, blend=0.02)
    for dx, dy, dz, size in ((0.17, 0.12, 0.2, 0.11), (0.26, 0.14, 0.05, 0.11), (0.29, 0.15, -0.11, 0.095)):
        body.egg((hx + dx, hy + dy, hz + dz), size, mane_color, blend=0.03)
    body.limb([at(0.52, 0, 0.42), at(0.72, 0, 0.52), at(0.92, 0, 0.42)], [0.055, 0.1, 0.04], mane_color, 0.02)
    body.build()
    head = body.face((hx, hy, hz))
    dots(head, 0.155, 0.0)
    for side in (-1, 1):
        patch(head, side * 0.045, -0.075, 0.012, 0.016, "#d39a84", lift=0.002, seg=12, rings=2)
    lips(head, -0.125, 0.04, "smile", line=0.17)
    blush(head, 0.23, -0.065, 0.04, "#ff9d8c")
    neck_at(0.53, 0.17, 0.17, hy + 0.06, hx + 0.02, head=(hx, hy))


def tiger():
    """떡 하나 주면 안 잡아먹는, 갓 쓴 호랑이"""
    fur, white, dark = "#ffb866", "#fffaf0", "#6a5044"
    body = dough(fur)
    body.egg((0, 0.03, 0.22), (0.25, 0.225, 0.22), taper=-0.1).egg((0, -0.13, 0.2), (0.15, 0.1, 0.14), white, blend=0.02)
    body.egg((0, 0, 0.62), (0.37, 0.3, 0.275), taper=-0.08)
    body.egg((0, -0.23, 0.53), (0.15, 0.09, 0.08), white, blend=0.02)
    feet(body, 0.15, -0.18, 0.06, 0.09, white)
    body.limb([(0.14, 0.16, 0.12), (0.38, 0.2, 0.12), (0.46, 0.14, 0.3)], [0.075, 0.068, 0.062], blend=0.04)
    body.egg((0.465, 0.13, 0.34), (0.066, 0.064, 0.066), dark, blend=0.01)
    for side in (-1, 1):
        body.egg((side * 0.33, 0.0, 0.77), (0.095, 0.06, 0.09), blend=0.03).egg((side * 0.34, -0.05, 0.77), (0.052, 0.03, 0.05), white, blend=0.01)
        body.limb([(side * 0.21, -0.02, 0.35), (side * 0.27, -0.15, 0.24)], [0.062, 0.066], blend=0.03)
    body.build()
    head = body.face((0, 0, 0.62))
    dots(head, 0.165, -0.01)
    nose(head, -0.05, 0.028, "#ff8f9f", "heart")
    lips(head, -0.1, 0.044, "w", line=0.15)
    blush(head, 0.24, -0.085, 0.042, "#ff9676")
    for side in (-1, 1):
        for z in (0.02, -0.04):
            stroke(head, [(side * 0.31, z), (side * 0.265, z - 0.008)], 0.013, dark, 0.0)
    for z, wide in ((0.115, 0.05), (0.155, 0.034)):
        stroke(head, [(-wide, z + 0.008), (0, z), (wide, z + 0.008)], 0.014, dark, 0.0)
    # 갓
    hat = "#4c4356"
    Skin((0, 0.01, 0.885), (0.43, 0.4, 0.024), puffy(2.2), (4, 0, 0)).build(hat, 44, True)
    Skin((0, 0.015, 0.995), (0.17, 0.165, 0.12), cone(1.0, 0.9, 9), (4, 0, 0)).build(hat, 32, True)
    neck_at(0.4, 0.21, 0.19, 0.02)


def phoenix():
    """불꽃 깃털을 부채처럼 펼친 봉황"""
    red, gold = "#ff8f7a", "#ffd06b"
    fan = dough("#ffb3c9", 0.02)
    colors = ("#c6b3ff", "#a5d6ff", "#ffe08a", "#ffb3c9", "#b5ebc4")
    for turn, color in zip((-64, -32, 0, 32, 64), colors):
        a = math.radians(turn)
        dx, dz = math.sin(a), math.cos(a)
        fan.limb([(dx * 0.1, 0.2, 0.36 + dz * 0.1), (dx * 0.34, 0.25, 0.36 + dz * 0.42), (dx * 0.5, 0.26, 0.36 + dz * 0.62)], [0.05, 0.085, 0.125], color, 0.01, flat=(1, 0.5, 1))
    fan.build()
    for turn in (-64, -32, 0, 32, 64):
        a = math.radians(turn)
        ball((math.sin(a) * 0.51, 0.205, 0.36 + math.cos(a) * 0.635), (0.06, 0.026, 0.06), "#fff6dc", seg=18)
    body = dough(red)
    body.egg((0, 0, 0.36), (0.34, 0.3, 0.33), taper=-0.1).egg((0, -0.13, 0.22), (0.21, 0.19, 0.17), gold, blend=0.04)
    for side in (-1, 1):
        body.limb([(side * 0.28, 0.0, 0.36), (side * 0.41, -0.03, 0.27), (side * 0.44, -0.02, 0.2)], [0.095, 0.085, 0.04], gold, 0.03, flat=(1, 0.6, 1))
        body.egg((side * 0.12, -0.14, 0.03), (0.075, 0.1, 0.035), "#ffb347", blend=0.01)
    for x, z, size in ((-0.07, 0.72, 0.05), (0.0, 0.76, 0.06), (0.07, 0.72, 0.05)):
        body.limb([(x * 0.4, -0.02, 0.64), (x, -0.02, z)], [0.045, size], gold, 0.02)
    body.build()
    head = body.face((0, 0, 0.45))
    dots(head, 0.145, 0.015)
    spot = Vector(head.on(0, -0.045, 0.0))
    Skin((0, spot.y - 0.02, spot.z), (0.05, 0.06, 0.036)).build("#ffc04d", 18)
    blush(head, 0.215, -0.05, 0.042, "#ff6370")
    neck_at(0.3, 0.33, 0.29)


def haetae():
    """별을 먹고 자란 해태. 구름 같은 갈기를 두르고 든든하게 앉았다."""
    blue, pale, gold = "#a9a4f0", "#efecff", "#ffd76e"
    body = dough(blue)
    body.egg((0, 0.06, 0.24), (0.28, 0.27, 0.24), taper=-0.1).egg((0, -0.14, 0.24), (0.16, 0.12, 0.15), pale, blend=0.02)
    body.egg((0, -0.04, 0.63), (0.33, 0.29, 0.265), taper=-0.08)
    body.egg((0, -0.27, 0.555), (0.145, 0.09, 0.08), pale, blend=0.02)
    for side in (-1, 1):
        body.limb([(side * 0.16, -0.12, 0.3), (side * 0.17, -0.24, 0.07)], [0.085, 0.09], blend=0.04)
    body.build()
    # 동글동글 말린 갈기
    mane = dough("#ffc3da", 0.02)
    shades = ("#ffc3da", "#ffe5a3", "#bfe4ff")
    for i in range(9):
        a = math.radians(-38 + i * 32)
        mane.egg((math.cos(a) * 0.36, 0.08, 0.64 + math.sin(a) * 0.33), (0.135, 0.12, 0.135), shades[i % 3])
    mane.egg((0.3, 0.32, 0.26), (0.13, 0.13, 0.13), shades[0]).egg((0.38, 0.3, 0.42), (0.11, 0.11, 0.11), shades[1])
    mane.build()
    Skin((0, -0.13, 0.93), (0.05, 0.05, 0.1), cone(1.0, 0.3, 7), (10, 0, 0)).build(gold, 18, True)
    head = body.face((0, 0, 0.62))
    dots(head, 0.155, 0.0)
    brow(head, 0.155, 0.09, 0.04, 9, 0.02, "#7a72c9")
    nose(head, -0.045, 0.034, "#5b5490", "oval")
    lips(head, -0.1, 0.044, "w", ink="#4a4478", line=0.16)
    blush(head, 0.24, -0.07, 0.042, "#ff9fd0")
    ball((0, -0.26, 0.375), (0.062, 0.055, 0.06), gold, gloss=True, seg=20)
    neck_at(0.42, 0.22, 0.21, 0.0, head=(0, -0.03))


# ---------------------------------------------------------------- 농구: 운동장 친구들
BALL = (0.0, 0.0, 0.53)
SIZE = 0.385


def ball_body(color, shoes=None):
    """짧은 팔다리가 달린 공"""
    body = dough(color)
    body.egg(BALL, SIZE)
    for side in (-1, 1):
        body.limb([(side * 0.13, 0.0, 0.2), (side * 0.14, 0.0, 0.1)], 0.055, shoes or color, 0.02)
        body.egg((side * 0.145, -0.05, 0.055), (0.085, 0.13, 0.062), shoes, blend=0.03)
        body.limb([(side * 0.36, 0, 0.47), (side * 0.47, -0.03, 0.4)], [0.06, 0.062], blend=0.03)
    return body


def seam(points, color, thick=0.014):
    """공의 겉면을 따라 도는 줄"""
    return tube([tuple(Vector(BALL) + Vector(p).normalized() * SIZE) for p in points], thick, color, closed=True, sides=8)


def tennis():
    """강아지를 피해 운동화를 신은 테니스공. 이마에 땀 닦는 띠를 둘렀다."""
    lime = "#dcee7c"
    body = dough(lime)
    body.egg(BALL, SIZE)
    for side in (-1, 1):
        body.limb([(side * 0.13, 0.0, 0.2), (side * 0.14, 0.0, 0.1)], 0.052, blend=0.03)
        body.egg((side * 0.145, -0.05, 0.055), (0.09, 0.14, 0.062), "#8fc4f2", blend=0.01)
    body.limb([(-0.35, 0, 0.5), (-0.47, -0.02, 0.6)], [0.06, 0.06], blend=0.03)
    body.limb([(0.36, 0, 0.47), (0.48, -0.03, 0.39)], [0.06, 0.06], blend=0.03)
    body.build()
    for side in (-1, 1):
        seam([(side * (0.76 + 0.1 * math.cos(2 * a)), -0.62 * math.cos(a), 0.66 * math.sin(a)) for a in (i / 40 * math.tau for i in range(40))], "#fdfff2", 0.013)
    belt(Skin(BALL, (SIZE,) * 3), 0.2, 0.048, "#ff9fb4", lift=0.024)
    head = body.face(BALL)
    dots(head, 0.15, -0.01)
    lips(head, -0.075, 0.034, "laugh")
    blush(head, 0.225, -0.08, 0.045, "#ffab7d")
    neck_at(0.26, 0.28, 0.28)


def baseball():
    """담장을 넘어간 날을 이야기하는 야구공. 야구 모자를 눌러쓰고 찡긋 웃는다."""
    white, red, blue = "#fffcf6", "#ff8f8f", "#8fb8f0"
    body = ball_body(white)
    body.build()
    for side in (-1, 1):
        points = [(side * (0.8 - 0.12 * math.cos(a) ** 2), -0.6 * math.cos(a), 0.6 * math.sin(a)) for a in (i / 44 * math.tau for i in range(44))]
        seam(points, red, 0.009)
        for i in range(0, 44, 2):
            spot = Vector(points[i]).normalized()
            along = (Vector(points[(i + 1) % 44]).normalized() - spot).normalized()
            across = spot.cross(along)
            tube([tuple(Vector(BALL) + (spot + across * 0.09 * t).normalized() * (SIZE + 0.002)) for t in (-1, 0, 1)], 0.008, red, sides=6)
    cap = dough(blue, 0.03)
    cap.egg((0, 0.02, 0.69), (0.36, 0.36, 0.27))
    cap.cut(lambda p: 0.725 - p[:, 2])
    cap.egg((0, -0.33, 0.735), (0.22, 0.17, 0.03), blend=0.03)
    cap.egg((0, 0.02, 0.965), (0.035, 0.035, 0.025), blend=0.01)
    cap.build()
    head = body.face(BALL)
    bead(head, -0.15, -0.015, 0.038, DOT, 0.25, 0.86, 0, 0.4, sink=False)
    shut(head, 0.15, -0.015, 0.044, "up", line=0.22, sides=(1,))
    lips(head, -0.075, 0.042, "w", line=0.16)
    blush(head, 0.225, -0.085, 0.045, PINK)
    neck_at(0.26, 0.28, 0.28)


def soccer():
    """점이 몇 개인지 데굴데굴 굴러서 보여 주는 축구공. 한 발로 뻥 찬다."""
    white, navy, red = "#fffdfa", "#6b6a8f", "#ff9d9d"
    body = dough(white)
    body.egg(BALL, SIZE)
    body.limb([(-0.13, 0.0, 0.2), (-0.14, 0.0, 0.1)], 0.055, blend=0.03)
    body.egg((-0.145, -0.05, 0.055), (0.09, 0.14, 0.062), red, blend=0.01)
    body.limb([(0.16, 0.0, 0.22), (0.34, -0.03, 0.17)], 0.055, blend=0.03)
    body.egg((0.43, -0.04, 0.18), (0.068, 0.085, 0.12), red, rot=(0, -14, 0), blend=0.01)
    body.limb([(-0.36, 0, 0.5), (-0.48, -0.02, 0.58)], [0.06, 0.06], blend=0.03)
    body.limb([(0.35, 0, 0.52), (0.47, -0.02, 0.6)], [0.06, 0.06], blend=0.03)
    body.build()
    # 정이십면체의 꼭짓점마다 오각형 점을 붙인다. 얼굴 자리는 비운다.
    phi = (1 + math.sqrt(5)) / 2
    corners = [p for a in (-1, 1) for b in (-phi, phi) for p in ((a, 0, b), (b, a, 0), (0, b, a))]
    pentagon = lambda a: (math.cos(a) * math.cos(math.pi / 5) / math.cos((a - math.pi / 2 + math.pi / 5) % (math.tau / 5) - math.pi / 5), math.sin(a) * math.cos(math.pi / 5) / math.cos((a - math.pi / 2 + math.pi / 5) % (math.tau / 5) - math.pi / 5))
    for corner in corners:
        x, y, z = Vector(corner).normalized()
        if y < -0.8 and z < 0:
            continue
        spot = Skin(BALL, (SIZE,) * 3, rot=(-math.degrees(math.asin(z)), 0, math.degrees(math.atan2(x, -y))))
        patch(spot, 0, 0, 0.125, 0.125, navy, lift=0.004, seg=40, rings=4, outline=pentagon)
    head = body.face(BALL)
    dots(head, 0.15, -0.01)
    lips(head, -0.075, 0.042, "w", line=0.16)
    blush(head, 0.225, -0.08, 0.045, PINK)
    neck_at(0.26, 0.28, 0.28)


def rugby():
    """어디로 튈지 본인도 모르는 럭비공. 비스듬히 기울어 달린다."""
    brown, white = "#d9986c", "#fffaf0"
    body = dough(brown)
    tilt = 24
    body.turned((0, 0, 0.52), (0.33, 0.32, 0.46), lambda z: max(0.0, 1 - abs(z) ** 1.75) ** 0.62, rot=(0, tilt, 0))
    for side in (-1, 1):
        x = side * 0.12 - 0.08
        body.limb([(x, 0.0, 0.2), (x, 0.0, 0.1)], 0.055, blend=0.03)
        body.egg((x, -0.05, 0.055), (0.085, 0.13, 0.062), "#8ed0b8", blend=0.01)
    body.limb([(-0.3, 0, 0.43), (-0.44, -0.04, 0.38)], [0.06, 0.06], blend=0.03)
    body.limb([(0.32, 0, 0.58), (0.45, -0.02, 0.68)], [0.06, 0.06], blend=0.03)
    body.build()
    shape = Skin((0, 0, 0.52), (0.33, 0.32, 0.46), lambda z: max(0.0, 1 - abs(z) ** 1.75) ** 0.62, (0, tilt, 0))
    for z in (-0.285, 0.285):
        belt(shape, z, 0.024, white, lift=0.008)
    head = body.face((0, 0, 0.5))
    dots(head, 0.135, -0.02)
    brow(head, 0.14, 0.06, 0.04, 16, 0.015, "#8a5638")
    lips(head, -0.085, 0.044, "smirk", line=0.17)
    blush(head, 0.205, -0.085, 0.04, "#ff8f73")
    # 이마의 끈
    lace = body.face((0, 0, 0.5))
    a = math.radians(tilt)
    spot = lambda u, v: (u * math.cos(a) + v * math.sin(a), v * math.cos(a) - u * math.sin(a))
    stroke(lace, [spot(-0.075, 0.185), spot(0.075, 0.185)], 0.013, white, 0.002)
    for u in (-0.045, 0.0, 0.045):
        stroke(lace, [spot(u, 0.158), spot(u, 0.212)], 0.012, white, 0.004)
    neck_at(0.25, 0.26, 0.26, 0.0, -0.05, head=(0.14, 0))


def bowling():
    """넘어지는 데 가장 자신 있는 볼링핀. 지금도 기우뚱하다."""
    white, red = "#fffcf8", "#ff9292"
    line = ((-1.0, 0.0), (-0.985, 0.4), (-0.9, 0.62), (-0.7, 0.86), (-0.42, 1.0), (-0.1, 0.9), (0.2, 0.6), (0.36, 0.5), (0.52, 0.52), (0.72, 0.62), (0.88, 0.52), (0.97, 0.28), (1.0, 0.0))
    profile = lambda z: float(np.interp(z, [p[0] for p in line], [p[1] for p in line]))
    levels = np.linspace(-1, 1, 121)
    table = np.array([profile(z) for z in levels])
    for _ in range(6):
        table[1:-1] = (table[:-2] + table[1:-1] * 2 + table[2:]) / 4
    round_ = lambda z: float(np.interp(z, levels, table))
    body = dough(white)
    body.turned((0, 0, 0.6), (0.36, 0.34, 0.56), round_)
    for side in (-1, 1):
        body.egg((side * 0.13, -0.05, 0.055), (0.085, 0.12, 0.06), red, blend=0.02)
        body.limb([(side * 0.29, 0, 0.42), (side * 0.43, -0.02, (0.52, 0.36)[side > 0])], [0.06, 0.055], blend=0.03)
    body.build()
    for z in (0.215, 0.285):
        belt(Skin((0, 0, 0.6), (0.36, 0.34, 0.56), round_), z, 0.022, red, lift=0.006)
    lean((0, 11, 0), (0, 0, 0))
    head = Gaze(body, (0.07, 0, 0.42), (0, 11, 0))
    body._read()
    shut(head, 0.14, 0.02, 0.042, "squeeze", line=0.2)
    lips(head, -0.07, 0.036, "wavy", line=0.16)
    blush(head, 0.21, -0.055, 0.045, PINK)
    neck_at(0.72, 0.19, 0.18, 0.0, 0.14, head=(0.21, 0))


def trophy():
    """뽑은 사람은 누구나 1등이라는 황금 트로피. 흐뭇하게 눈을 감았다."""
    gold, wood = "#ffd35c", "#c08a66"
    cup = dough(gold, 0.04)
    cup.turned((0, 0, 0.66), (0.35, 0.33, 0.3), lambda z: (max(0.0, 1 - abs(min(z, 0.35) - 0.35) ** 2.4 / 1.35 ** 2.4)) ** (1 / 2.4) if z < 0.96 else 0.97)
    cup.turned((0, 0, 0.93), (0.385, 0.365, 0.05), puffy(2.6))
    cup.limb([(0, 0, 0.4), (0, 0, 0.2)], [0.085, 0.075])
    cup.turned((0, 0, 0.2), (0.19, 0.185, 0.045), puffy(2.4))
    for side in (-1, 1):
        cup.limb([(side * 0.32, 0, 0.84), (side * 0.5, 0, 0.84), (side * 0.51, 0, 0.64), (side * 0.3, 0, 0.55)], [0.048, 0.052, 0.052, 0.046], blend=0.03)
    cup.build(gloss=True)
    box((0, 0, 0.09), (0.5, 0.42, 0.18), wood, 0.05, seg=4)
    front = cup.face((0, 0, 0.68))
    shut(front, 0.145, 0.0, 0.043, "up", ink="#5e4326", line=0.22)
    lips(front, -0.065, 0.042, "w", ink="#5e4326", line=0.17)
    blush(front, 0.22, -0.065, 0.045, "#ff9d6c")
    prism(star_outline(0.13, 0.076), 0.085, "#fff1ad", pos=(0, 0, 1.06), bevel=0.028, gloss=True, all_edges=True)
    neck_at(0.36, 0.1, 0.1)


def wing_shoe():
    """한 짝뿐이라 빙글빙글 도는 날개 운동화"""
    pink, white, sky = "#ff9fb8", "#fffdf8", "#a9d8ff"
    at = rump(60)
    shoe = dough(pink)
    shoe.limb([at(-0.24, 0, 0.27), at(0.08, 0, 0.29), at(0.3, 0, 0.3)], [0.225, 0.2, 0.185])
    shoe.limb([at(0.24, 0, 0.4), at(0.25, 0, 0.66)], [0.19, 0.175])
    shoe.egg(at(0.25, 0, 0.8), (0.13, 0.13, 0.09), "#fff3e0", blend=0.03)
    x, y, z = at(-0.36, 0, 0.21)
    shoe.egg((x, y, z), (0.2, 0.17, 0.14), white, blend=0.01)
    shoe.cut(lambda p: 0.1 - p[:, 2])
    shoe.build()
    sole = dough(white, 0.03)
    sole.limb([at(-0.26, 0, 0.075), at(0.3, 0, 0.075)], [0.265, 0.225], flat=(1, 1, 0.3))
    sole.build()
    lower = dough(sky, 0.03)
    lower.limb([at(-0.25, 0, 0.03), at(0.29, 0, 0.03)], [0.255, 0.215], flat=(1, 1, 0.12))
    lower.build()
    # 끈
    for back, z in ((0.0, 0.475), (0.075, 0.52)):
        a, b, c = at(back, -0.11, z - 0.02), at(back - 0.015, 0, z + 0.018), at(back, 0.11, z - 0.02)
        tube(smooth([a, b, c], 6), 0.024, white, sides=10)
    wing = dough(white, 0.03)
    for side in (-1, 1):
        for i, (far, up, size) in enumerate(((0.62, 0.86, 0.075), (0.64, 0.7, 0.07), (0.58, 0.56, 0.062))):
            wing.limb([at(0.3, side * 0.17, 0.52), at(0.46, side * 0.27, (up + 0.52) / 2), at(far, side * 0.31, up)], [0.05, size, size * 0.8], ("#fff3c9", white, "#ffe3ee")[i], 0.02)
    wing.build()
    tx, ty, _ = at(-0.26, 0, 0)
    head = shoe.face((tx, ty, 0.3), yaw=0)
    dots(head, 0.13, 0.02, 0.04)
    lips(head, -0.05, 0.04, "w", line=0.17)
    blush(head, 0.19, -0.045, 0.038, "#ff6f8f")
    neck_at(0.6, 0.18, 0.18, at(0.25, 0, 0)[1], at(0.25, 0, 0)[0], head=at(0.25, 0, 0)[:2])


def saturn():
    """고리로 훌라후프를 십억 년째 돌리는 토성"""
    cream, band = "#ffdcae", "#ffc495"
    body = dough(cream)
    body.egg((0, 0, 0.52), 0.375)
    for side in (-1, 1):
        body.egg((side * 0.14, -0.05, 0.09), (0.09, 0.11, 0.075), blend=0.05)
        body.limb([(side * 0.34, -0.02, 0.6), (side * 0.48, -0.03, 0.7)], [0.062, 0.062], blend=0.04)
    body.build()
    belt(Skin((0, 0, 0.52), (0.375,) * 3), 0.245, 0.034, band, lift=0.007)
    # 앞이 살짝 내려간 고리
    turn = Euler((math.radians(13), math.radians(-7), 0)).to_matrix()
    for radius, size, color in ((0.555, 0.062, "#cdb8ff"), (0.675, 0.04, "#ffc3dc")):
        hoop = dough(color, 0.02, 0.026)
        hoop.limb([tuple(Vector((0, 0, 0.36)) + turn @ Vector((math.cos(a) * radius, math.sin(a) * radius * 0.94, 0))) for a in (i / 30 * math.tau for i in range(31))], size, steps=1)
        hoop.build(gloss=True)
    head = body.face((0, 0, 0.55))
    shut(head, 0.15, 0.02, 0.046, "up", line=0.22)
    lips(head, -0.05, 0.036, "laugh")
    blush(head, 0.235, -0.035, 0.045, "#ff9676")
    neck_at(0.24, 0.24, 0.24)


def gift():
    """무엇이 들었는지 모르는 선물 상자. 살짝 들린 뚜껑 틈으로 누군가 내다본다."""
    body, lid, ribbon, dark = "#cdb4ff", "#b89bf7", "#ffd84f", "#6a5690"
    box((0, 0, 0.29), (0.74, 0.66, 0.56), body, 0.07, seg=4)
    box((0, 0, 0.29), (0.15, 0.685, 0.575), ribbon, 0.03, gloss=True, seg=3)
    box((0, 0, 0.29), (0.765, 0.15, 0.575), ribbon, 0.03, gloss=True, seg=3)
    # 어두운 상자 속에서 내다보는 눈과 상자를 붙잡은 손
    box((0, 0.02, 0.62), (0.64, 0.56, 0.24), dark, 0.03, seg=3)
    front = Skin((0, 0.75, 0.64), (5, 1.012, 5))
    for side in (-1, 1):
        lib._eyes.append(Vector((side * 0.115, -0.27, 0.64)))
        patch(front, side * 0.115, 0.0, 0.056, 0.056, "#fff8d8", lift=0.012, seg=20, rings=3, gloss=True)
        patch(front, side * 0.115, 0.0, 0.029, 0.033, INK, lift=0.004, seg=14, rings=2, base=0.0125, floating=True, at=(0.012, -0.006), gloss=True)
        ball((side * 0.25, -0.325, 0.58), (0.06, 0.045, 0.05), "#fff1dc", seg=16)
    before = len(lib._parts)
    box((0, 0, 0.72), (0.84, 0.76, 0.19), lid, 0.06, seg=5)
    box((0, 0, 0.722), (0.16, 0.785, 0.205), ribbon, 0.05, gloss=True, seg=5)
    box((0, 0, 0.722), (0.865, 0.16, 0.205), ribbon, 0.05, gloss=True, seg=5)
    bow = Clay(ribbon, 0.03, 0.028)
    for side in (-1, 1):
        bow.limb([(side * 0.03, 0, 0.86), (side * 0.18, 0, 1.0), (side * 0.32, 0, 0.95), (side * 0.24, 0, 0.84), (side * 0.04, 0, 0.84)], [0.045, 0.055, 0.058, 0.05, 0.04], flat=(1, 1.4, 1))
        bow.limb([(side * 0.04, -0.06, 0.84), (side * 0.16, -0.18, 0.845), (side * 0.22, -0.29, 0.84)], [0.04, 0.05, 0.052], flat=(1, 1, 0.6))
    bow.egg((0, -0.01, 0.87), (0.075, 0.08, 0.065), "#ffc02e", blend=0.01)
    bow.build(gloss=True)
    lean((-11, 0, 0), (0, 0.33, 0.66), before)
    neck_at(0.25, 0.42, 0.38)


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
        made(maker)
        results.append(finish(maker.__name__, "dolls", normalize=1.0))
    if sheet:
        contact_sheet(results, sheet)
