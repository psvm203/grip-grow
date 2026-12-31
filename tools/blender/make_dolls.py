"""인형 48종과 선물 상자를 만든다.

blender --background --factory-startup --python tools/blender/make_dolls.py [-- 이름 ... 확인용.png]
이름을 주면 그것만 만든다.

인형마다 성격에 맞는 자세, 체형, 표정을 따로 빚는다. 같은 얼굴이나 같은 몸을 돌려쓰지 않는다.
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
# 모서리가 둥근 네모난 조각의 테두리
SQUARE = lambda a: (math.copysign(abs(math.cos(a)) ** 0.5, math.cos(a)), math.copysign(abs(math.sin(a)) ** 0.5, math.sin(a)))


def soften(part, much=0.2):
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
    """인형 하나를 만들고 색을 옅게 한다."""
    before = len(lib._parts)
    maker()
    for part in lib._parts[before:]:
        soften(part)


def pads(skin, x, z, size, color):
    """발바닥의 젤리"""
    patch(skin, x, z - size * 0.25, size, size * 0.85, color, lift=0.008, seg=16, rings=2)
    for dx, dz in ((-0.95, 0.85), (0, 1.2), (0.95, 0.85)):
        patch(skin, x + dx * size, z + dz * size, size * 0.38, size * 0.44, color, lift=0.006, seg=10, rings=2)


def rump(turn):
    """비스듬히 선 네발짐승의 자리. (뒤로 간 거리, 옆으로 간 거리, 높이)를 공간의 점으로 바꾼다. turn이 클수록 옆모습이 보인다."""
    a = math.radians(turn)
    return lambda back, side, z: (math.sin(a) * back + math.cos(a) * side, math.cos(a) * back - math.sin(a) * side, z)


# ---------------------------------------------------------------- 집게: 동물 친구들
def rabbit():
    """한쪽 귀를 쫑긋 세우고 데려가 주길 기다리는 토끼. 당근을 꼭 쥐고 서 있다."""
    fur, inner = "#ffe6ec", "#ffb6c8"
    body = Clay(fur, 0.07)
    body.egg((0, 0.02, 0.27), (0.235, 0.21, 0.27), taper=-0.12).egg((0, -0.02, 0.66), (0.285, 0.26, 0.235))
    body.egg((0, -0.12, 0.27), (0.15, 0.1, 0.17), WHITE, blend=0.03)
    for side in (-1, 1):
        body.limb([(side * 0.12, 0.0, 0.05), (side * 0.13, -0.2, 0.055)], [0.07, 0.075], blend=0.04)
        body.limb([(side * 0.2, 0.0, 0.42), (side * 0.2, -0.15, 0.33), (side * 0.07, -0.24, 0.32)], [0.06, 0.058, 0.055], blend=0.03)
        body.egg((side * 0.15, -0.12, 0.6), (0.13, 0.12, 0.1))
    # 선 귀와 접힌 귀
    body.limb([(-0.11, 0.02, 0.84), (-0.14, 0.03, 1.06), (-0.15, 0.03, 1.32)], [0.062, 0.088, 0.05], blend=0.03, flat=(1, 0.62, 1))
    body.limb([(-0.125, -0.022, 0.94), (-0.142, -0.026, 1.08), (-0.15, -0.008, 1.26)], [0.03, 0.05, 0.02], inner, 0.01)
    body.limb([(0.11, 0.02, 0.84), (0.16, 0.02, 1.05), (0.25, -0.02, 1.15), (0.35, -0.07, 1.05), (0.37, -0.09, 0.94)], [0.062, 0.08, 0.082, 0.08, 0.045], blend=0.03, flat=(1, 0.7, 1))
    body.limb([(0.12, -0.022, 0.92), (0.15, -0.036, 1.04)], [0.028, 0.034], inner, 0.01)
    body.egg((0, 0.24, 0.2), 0.095, WHITE, blend=0.02)
    body.build()
    head = body.face((0, 0, 0.66))
    beads(head, 0.155, 0.0, 0.031)
    nose(head, -0.052, 0.024, "#ff8fab", "heart")
    lips(head, -0.108, 0.036, "y")
    blush(head, 0.205, -0.075, 0.042, "#ffb3c4")
    # 당근
    Skin((0.0, -0.31, 0.3), (0.062, 0.058, 0.16), drop(-0.45), (0, 24, 0)).build("#ffab6b", 18)
    for lean in (-14, 12, 38):
        Skin((0.075 + math.sin(math.radians(lean + 12)) * 0.06, -0.31, 0.465 + math.cos(math.radians(lean + 12)) * 0.05), (0.022, 0.018, 0.07), rot=(0, lean + 12, 0)).build("#8fd18f", 10)
    neck_at(0.445, 0.2, 0.18, 0.0, head=(0, 0))


def bear():
    """꿀단지를 끼고 앉은, 배가 아주 큰 곰돌이"""
    fur, cream, dark = "#cf9d6c", "#f6dfbd", "#5b4238"
    body = Clay(fur, 0.07)
    body.egg((0, 0.05, 0.37), (0.395, 0.35, 0.37), taper=-0.12).egg((0, -0.05, 0.83), (0.27, 0.245, 0.225))
    body.egg((0, -0.2, 0.75), (0.15, 0.13, 0.11), cream, blend=0.03).egg((0, -0.125, 0.36), (0.25, 0.215, 0.255), cream, blend=0.01)
    for side in (-1, 1):
        body.egg((side * 0.205, -0.02, 1.015), (0.085, 0.055, 0.085), blend=0.03).egg((side * 0.205, -0.06, 1.012), (0.05, 0.035, 0.05), cream, blend=0.01)
        body.limb([(side * 0.24, -0.1, 0.14), (side * 0.29, -0.36, 0.13)], [0.13, 0.125], blend=0.05)
    body.limb([(-0.3, 0.02, 0.58), (-0.43, -0.12, 0.42), (-0.33, -0.3, 0.33)], [0.09, 0.095, 0.09], blend=0.04)
    body.limb([(0.3, 0.02, 0.58), (0.46, -0.06, 0.44), (0.46, -0.24, 0.42)], [0.09, 0.095, 0.09], blend=0.04)
    body.build()
    head = body.face((0, 0, 0.83))
    beads(head, 0.092, 0.035, 0.025)
    nose(head, -0.035, 0.05, dark, "oval", puff=0.4)
    lips(head, -0.115, 0.04, "y", ink=dark)
    belly = body.face((0, 0, 0.4))
    # 배꼽을 꿰맨 자국
    for turn in (45, -45):
        a = math.radians(turn)
        stroke(belly, [(-math.cos(a) * 0.026, -0.09 - math.sin(a) * 0.026), (math.cos(a) * 0.026, -0.09 + math.sin(a) * 0.026)], 0.007, "#c79a6e", gloss=False)
    for side in (-1, 1):
        pads(body.face((side * 0.29, 0, 0.13)), 0, 0, 0.052, cream)
    # 꿀단지
    Skin((0.47, -0.34, 0.53), (0.13, 0.125, 0.13), puffy(3.4)).build("#ffcf8a", 24)
    Skin((0.47, -0.34, 0.665), (0.112, 0.108, 0.03), puffy(3)).build("#ffb53f", 24, True)
    ball((0.42, -0.455, 0.61), (0.03, 0.02, 0.06), "#ffb53f", gloss=True, seg=12)
    neck_at(0.655, 0.25, 0.225, -0.03)


def cat():
    """관심 없는 척 식빵을 굽는 고양이. 꼬리 끝만 살랑거린다."""
    fur, white, stripe = "#c3bdd6", "#fbf9ff", "#948bb4"
    body = Clay(fur, 0.07)
    body.egg((0.1, 0.1, 0.25), (0.46, 0.27, 0.27), blend=0.05).box((0.1, 0.08, 0.14), (0.84, 0.5, 0.28), radius=0.13)
    body.egg((-0.19, -0.1, 0.56), (0.275, 0.24, 0.215))
    body.egg((-0.19, -0.2, 0.32), (0.15, 0.12, 0.17), white, blend=0.04)
    for side in (-1, 1):
        body.egg((-0.19 + side * 0.1, -0.24, 0.05), (0.075, 0.1, 0.05), white, blend=0.02)
        body.egg((-0.19 + side * 0.09, -0.25, 0.495), (0.075, 0.06, 0.055), white, blend=0.03)
        body.limb([(-0.19 + side * 0.155, -0.08, 0.69), (-0.19 + side * 0.2, -0.08, 0.85)], [0.095, 0.034], blend=0.03, flat=(1, 0.65, 1))
        body.limb([(-0.19 + side * 0.16, -0.125, 0.72), (-0.19 + side * 0.19, -0.105, 0.805)], [0.045, 0.018], "#ffb9cb", 0.01)
    body.limb([(0.46, 0.2, 0.14), (0.62, 0.18, 0.3), (0.57, 0.14, 0.52), (0.6, 0.1, 0.7), (0.72, 0.06, 0.72)], [0.07, 0.066, 0.06, 0.058, 0.05])
    body.egg((0.73, 0.055, 0.72), (0.05, 0.05, 0.05), stripe, blend=0.02)
    body.build()
    head = body.face((-0.19, 0, 0.56))
    drowsy(head, 0.115, 0.01, 0.045, "#bdb6d2", close=0.5, slant=-5, line=0.15)
    nose(head, -0.052, 0.02, "#ff9db4", "heart")
    lips(head, -0.095, 0.05, "cat")
    whiskers(head, 0.16, -0.075, 0.16, "#8d85a8", 0.005)
    for x in (-0.06, 0, 0.06):
        stroke(head, [(x, 0.13), (x * 0.9, 0.19 - abs(x) * 0.3)], 0.014, stripe, 0.0, gloss=False)
    side_of = body.face((0.1, 0, 0.3))
    for x in (0.12, 0.23, 0.34):
        stroke(side_of, [(x, 0.21 - x * 0.2), (x + 0.012, 0.12 - x * 0.1), (x + 0.005, 0.02)], 0.018, stripe, -0.002, gloss=False)
    neck_at(0.37, 0.2, 0.16, -0.08, -0.19, head=(-0.19, -0.08))


def shiba():
    """웃는 얼굴로 태어난 시바견. 네발로 서서 산책을 기다린다."""
    fur, cream, dark = "#eea860", "#fff3df", "#54403c"
    at = rump(48)
    body = Clay(fur, 0.07)
    body.limb([at(-0.06, 0, 0.4), at(0.24, 0, 0.4), at(0.48, 0, 0.4)], [0.215, 0.2, 0.205])
    body.egg(at(-0.18, 0, 0.36), (0.17, 0.14, 0.18), cream, blend=0.05)
    for side in (-1, 1):
        for back in (-0.08, 0.5):
            body.limb([at(back, side * 0.115, 0.32), at(back - 0.01, side * 0.12, 0.065)], [0.09, 0.072], blend=0.05)
            body.egg(at(back - 0.03, side * 0.12, 0.045), (0.08, 0.085, 0.048), cream, blend=0.02)
    head_at = at(-0.18, 0, 0.74)
    hx, hy, hz = head_at
    body.egg(head_at, (0.29, 0.25, 0.235))
    body.egg((hx, hy - 0.17, hz - 0.075), (0.135, 0.13, 0.095), cream, blend=0.05)
    for side in (-1, 1):
        body.egg((hx + side * 0.17, hy - 0.1, hz - 0.08), (0.13, 0.12, 0.115), cream, blend=0.05)
        body.limb([(hx + side * 0.17, hy + 0.02, hz + 0.16), (hx + side * 0.21, hy + 0.0, hz + 0.295)], [0.09, 0.036], blend=0.03, flat=(1, 0.65, 1))
        body.limb([(hx + side * 0.178, hy - 0.025, hz + 0.19), (hx + side * 0.206, hy - 0.018, hz + 0.265)], [0.04, 0.012], cream, 0.01)
    # 도르르 말린 꼬리
    center = at(0.62, 0, 0.72)
    curl = [at(0.6 + math.cos(a) * 0.1, 0, 0.71 + math.sin(a) * 0.1) for a in (math.radians(d) for d in range(-110, 190, 30))]
    body.limb([at(0.58, 0, 0.48)] + curl, [0.06] + [0.085] * 6 + [0.05], steps=2)
    body.build()
    head = body.face((hx, 0, hz), yaw=-4)
    shut(head, 0.125, 0.03, 0.05, "up", dark, 0.2)
    nose(head, -0.028, 0.034, dark, "oval")
    lips(head, -0.075, 0.072, "laugh")
    for side in (-1, 1):
        patch(head, side * 0.085, 0.125, 0.027, 0.019, cream, lift=0.006, turn=side * -16, seg=12, rings=2)
    blush(head, 0.2, -0.045, 0.036, "#ffb08f")
    # 목에 맨 손수건
    neck_at(0.545, 0.2, 0.19, hy + 0.05, hx, head=(hx, hy))
    ring((hx + 0.05, hy + 0.06, 0.565), 0.165, 0.034, "#7fc6b2", rot=(8, 14, 0), seg=30, sides=10)
    prism([(-0.13, 0), (0.13, 0), (0.0, -0.17)], 0.03, "#7fc6b2", pos=(hx + 0.02, hy - 0.135, 0.525), rot=(-12, 0, 0), bevel=0.014, all_edges=True)


def panda():
    """바닥에 엎드린 졸린 판다. 대나무를 문 채로 반쯤 잠들었다."""
    white, black = "#fdfaf6", "#5d566c"
    body = Clay(white, 0.07)
    body.egg((0, 0.3, 0.3), (0.37, 0.36, 0.31)).egg((0, 0.05, 0.27), (0.33, 0.16, 0.25), black, blend=0.05)
    body.egg((0, -0.16, 0.29), (0.345, 0.28, 0.265))
    for side in (-1, 1):
        body.limb([(side * 0.27, 0.05, 0.2), (side * 0.45, -0.12, 0.1), (side * 0.47, -0.32, 0.085)], [0.11, 0.105, 0.09], black, 0.05)
        body.limb([(side * 0.27, 0.45, 0.16), (side * 0.48, 0.5, 0.11)], [0.13, 0.11], black, 0.05)
        body.egg((side * 0.245, -0.12, 0.51), (0.095, 0.06, 0.09), black, blend=0.02)
    body.egg((0, 0.65, 0.3), 0.07, white, blend=0.03)
    body.build()
    head = body.face((0, 0, 0.29))
    for side in (-1, 1):
        patch(head, side * 0.158, 0.0, 0.082, 0.108, black, lift=0.01, turn=side * 40, seg=26, rings=4)
    shut(head, 0.148, 0.0, 0.038, "down", "#fdfaf6", 0.19, base=0.012)
    nose(head, -0.07, 0.034, black, "oval")
    lips(head, -0.118, 0.026, "o")
    # 입에 문 대나무
    tube([(-0.22, -0.49, 0.1), (0.02, -0.46, 0.15), (0.3, -0.44, 0.24)], 0.022, "#8fcf7e", sides=10)
    for x, z, turn in ((0.36, 0.3, 40), (0.33, 0.2, 95), (0.24, 0.3, -5)):
        Skin((x, -0.44, z), (0.036, 0.014, 0.085), drop(0.5), (0, turn, 0)).build("#a9e394", 12)
    neck_at(0.13, 0.36, 0.27, -0.02, head=(0, -0.14))


def fox():
    """꼬리 자랑이 끝없는 여우. 꼬리가 몸보다 크다."""
    fur, white, dark = "#ff9a63", "#fff8f0", "#6d4c4a"
    body = Clay(fur, 0.06)
    body.egg((-0.08, 0.02, 0.26), (0.2, 0.18, 0.26), taper=-0.2).egg((-0.08, -0.1, 0.34), (0.11, 0.1, 0.16), white, blend=0.03)
    body.egg((-0.08, -0.03, 0.66), (0.25, 0.215, 0.18))
    for side in (-1, 1):
        x = -0.08 + side * 0.2
        # 양옆으로 뾰족한 볼
        body.limb([(-0.08 + side * 0.1, -0.12, 0.6), (-0.08 + side * 0.31, -0.03, 0.575)], [0.105, 0.03], white, 0.05)
        body.limb([(-0.08 + side * 0.14, 0.02, 0.78), (-0.08 + side * 0.2, 0.02, 1.0)], [0.1, 0.034], blend=0.03, flat=(1, 0.62, 1))
        body.limb([(-0.08 + side * 0.152, -0.025, 0.83), (-0.08 + side * 0.188, -0.008, 0.955)], [0.047, 0.012], dark, 0.01)
        body.limb([(-0.08 + side * 0.07, -0.1, 0.3), (-0.08 + side * 0.075, -0.17, 0.06)], [0.055, 0.05], dark, 0.03)
        body.egg((-0.08 + side * 0.19, -0.02, 0.1), (0.1, 0.15, 0.1), blend=0.05)
    body.limb([(-0.08, -0.2, 0.61), (-0.08, -0.36, 0.605)], [0.085, 0.04], white, 0.05)
    # 몸을 감싸는 커다란 꼬리
    body.limb([(0.02, 0.18, 0.12), (0.3, 0.16, 0.13), (0.5, 0.06, 0.32), (0.5, 0.02, 0.62)], [0.07, 0.15, 0.195, 0.17], blend=0.04)
    body.limb([(0.5, 0.02, 0.68), (0.44, 0.02, 0.86), (0.33, 0.01, 0.96)], [0.165, 0.115, 0.02], white, 0.05)
    body.build()
    head = body.face((-0.08, 0, 0.66))
    shut(head, 0.115, 0.012, 0.055, "flat", dark, 0.2, turn=17, lash=1)
    ball(tuple(head.on(0, -0.042, 0.002)), (0.03, 0.024, 0.023), dark, gloss=True, seg=16)
    lips(head, -0.098, 0.04, "smirk", ink=dark, line=0.2)
    neck_at(0.49, 0.15, 0.14, -0.0, -0.08, head=(-0.08, 0))


def unicorn():
    """소원을 듣는 유니콘. 눈을 감고 고개를 세운 채 서 있다."""
    white, hoof, gold = "#fdf7ff", "#cdb6ee", "#ffd76e"
    colors = ("#ff9fc4", "#ffc98a", "#fff09a", "#a9ecc0", "#9fd3ff", "#cdb2ff")
    at = rump(62)
    body = Clay(white, 0.06)
    body.limb([at(0.0, 0, 0.45), at(0.25, 0, 0.44), at(0.46, 0, 0.46)], [0.17, 0.16, 0.17])
    for side in (-1, 1):
        for back in (-0.02, 0.48):
            body.limb([at(back, side * 0.09, 0.4), at(back, side * 0.095, 0.2), at(back - 0.01, side * 0.095, 0.08)], [0.085, 0.052, 0.058], blend=0.05)
            body.limb([at(back - 0.01, side * 0.095, 0.075), at(back - 0.01, side * 0.095, 0.045)], [0.066, 0.072], hoof, 0.01)
    hx, hy, _ = at(-0.2, 0, 0)
    body.limb([at(-0.03, 0, 0.5), at(-0.13, 0, 0.68), at(-0.19, 0, 0.84)], [0.155, 0.12, 0.13])
    body.egg((hx, hy, 0.9), (0.185, 0.175, 0.17))
    face_yaw = -14
    turn = math.radians(face_yaw)
    ahead = lambda far, z: (hx + math.sin(turn) * far, hy - math.cos(turn) * far, z)
    body.limb([ahead(0.08, 0.86), ahead(0.24, 0.79)], [0.13, 0.1], "#ffe9f2", 0.07)
    for side in (-1, 1):
        body.limb([(hx + side * 0.11, hy + 0.05, 1.02), (hx + side * 0.145, hy + 0.05, 1.14)], [0.05, 0.03], blend=0.03, flat=(1, 0.7, 1))
    body.build()
    head = body.face((hx, hy, 0.9), yaw=face_yaw)
    shut(head, 0.115, 0.0, 0.05, "down", "#7a5f8f", 0.17, lash=2)
    snout = body.face((hx, hy, 0.79), yaw=face_yaw)
    for side in (-1, 1):
        patch(snout, side * 0.04, 0.022, 0.011, 0.016, "#e3a5c0", lift=0.002, seg=10, rings=2)
    lips(snout, -0.04, 0.034, "smile", ink="#a87a96", line=0.16)
    blush(head, 0.15, -0.06, 0.03, "#ffc2dc")
    horn = Skin(ahead(0.07, 1.17), (0.044, 0.044, 0.17), cone(1.0, 0.16, 10), (12, 0, face_yaw)).build(gold, 16, True)
    for i in range(3):
        z = -0.6 + i * 0.45
        spot = horn.at(0, z) * 0.5 + horn.at(math.pi, z) * 0.5
        ring(tuple(spot), 0.045 * (0.88 - i * 0.2), 0.009, "#fff3c4", rot=(20, 12, 0), gloss=True, seg=16, sides=6)
    # 무지개 갈기와 꼬리
    mane = Clay(colors[0], 0.03)
    for i, c in enumerate(colors):
        t = i / 5
        x, y, z = at(-0.08 + 0.1 * t, 0.02, 1.08 - 0.52 * t)
        mane.egg((x + 0.02 * (-1) ** i, y + 0.05, z), (0.105 - 0.01 * i, 0.1, 0.09), c)
    mane.egg((hx + 0.05, hy - 0.08, 1.075), (0.09, 0.07, 0.055), colors[1], rot=(0, 25, 0))
    for i, c in enumerate(colors[::2]):
        mane.limb([at(0.6, 0.0, 0.5), at(0.76, 0.0, 0.52 - i * 0.05), at(0.84 - i * 0.03, 0.0, 0.3 - i * 0.05), at(0.94 - i * 0.05, 0.0, 0.14 - i * 0.015)], [0.05, 0.06, 0.055, 0.025], c)
    mane.build()
    neck_at(0.68, 0.14, 0.14, hy + 0.05, hx + 0.03, head=(hx, hy))


def moon_rabbit():
    """초승달을 타고 놀러 온 달토끼. 떡메를 들었다."""
    fur, inner = "#f1ecff", "#cfc0ff"
    moon = Clay("#ffe27d", 0.05)
    arc_points = [(math.cos(math.radians(a)) * 0.5, 0.03, 0.55 + math.sin(math.radians(a)) * 0.45) for a in range(172, 370, 14)]
    moon.limb(arc_points, [0.015, 0.075, 0.13, 0.155, 0.13, 0.075, 0.015], steps=2)
    moon.build(gloss=True)
    body = Clay(fur, 0.06)
    body.egg((0, 0.0, 0.42), (0.22, 0.2, 0.2)).egg((0, -0.03, 0.7), (0.27, 0.235, 0.2))
    for side in (-1, 1):
        # 축 처진 귀
        body.limb([(side * 0.14, 0.02, 0.86), (side * 0.29, 0.01, 0.84), (side * 0.36, -0.02, 0.66), (side * 0.36, -0.04, 0.47)], [0.05, 0.075, 0.085, 0.06], blend=0.025, flat=(1, 0.75, 1))
        body.limb([(side * 0.37, -0.075, 0.68), (side * 0.37, -0.092, 0.52)], [0.042, 0.03], inner, 0.01)
        body.limb([(side * 0.1, -0.1, 0.34), (side * 0.13, -0.27, 0.32), (side * 0.13, -0.3, 0.24)], [0.07, 0.065, 0.06], blend=0.04)
    body.limb([(-0.16, -0.06, 0.52), (-0.2, -0.2, 0.44)], [0.055, 0.05], blend=0.03)
    body.limb([(0.16, -0.06, 0.52), (0.19, -0.2, 0.47)], [0.055, 0.05], blend=0.03)
    body.build()
    head = body.face((0, 0, 0.7))
    felt(head, 0.115, -0.005, 0.017)
    lips(head, -0.052, 0.05, "w", line=0.14)
    blush(head, 0.16, -0.06, 0.042, "#ffb9d2")
    prism(star_outline(0.055, 0.03), 0.03, "#ffd95a", pos=tuple(head.on(0.0, 0.12, 0.006)), rot=(-26, 0, 0), bevel=0.01, gloss=True)
    # 떡메
    tube([(-0.27, -0.24, 0.36), (0.3, -0.27, 0.56)], 0.022, "#c69a72", sides=10)
    cyl((0.33, -0.272, 0.57), 0.082, 0.24, "#e0b88f", rot=(0, 19, 0), bevel=0.025, seg=22)
    neck_at(0.565, 0.19, 0.17, -0.01)


# ---------------------------------------------------------------- 밀어내기: 간식 친구들
def bread():
    """폭 잠든 식빵. 버터를 베개처럼 이고 있다."""
    crust, inside = "#d9985a", "#fff0cf"
    loaf = Clay(crust, 0.07)
    loaf.box((0, 0, 0.42), (0.64, 0.27, 0.52), radius=0.09)
    slab = Clay(inside, 0.05)
    slab.box((0, -0.09, 0.42), (0.52, 0.16, 0.42), radius=0.06)
    for side in (-1, 1):
        loaf.egg((side * 0.17, 0, 0.7), (0.215, 0.135, 0.16)).limb([(side * 0.14, -0.02, 0.16), (side * 0.17, -0.27, 0.06)], [0.05, 0.05], blend=0.03)
        loaf.egg((side * 0.175, -0.31, 0.075), (0.066, 0.05, 0.075), blend=0.02)
        slab.egg((side * 0.15, -0.09, 0.665), (0.165, 0.078, 0.115))
    loaf.build()
    slab.build()
    front = slab.face((0, 0, 0.46))
    shut(front, 0.125, -0.01, 0.047, "down", "#6b4a3a", 0.17)
    lips(front, -0.105, 0.024, "o")
    blush(front, 0.2, -0.09, 0.042, "#f7bf8c")
    # 녹아내리는 버터
    butter = Clay("#ffdf70", 0.035)
    butter.box((0.17, -0.02, 0.895), (0.25, 0.25, 0.1), radius=0.035, rot=(0, 4, 12)).egg((0.17, -0.03, 0.85), (0.2, 0.17, 0.045))
    butter.limb([(0.08, -0.12, 0.85), (0.075, -0.185, 0.79), (0.075, -0.18, 0.7)], [0.05, 0.034, 0.042]).limb([(0.25, -0.12, 0.84), (0.26, -0.175, 0.79), (0.26, -0.17, 0.755)], [0.05, 0.03, 0.034])
    butter.build(gloss=True)
    neck_at(0.21, 0.36, 0.16, 0.0)


def strawberry():
    """부끄럼쟁이 딸기. 주근깨 같은 씨가 몇 개인지 아무도 모른다."""
    red, leaf = "#fb7084", "#86cf8f"
    berry = Clay(red, 0.06)
    berry.egg((0, 0, 0.44), (0.335, 0.31, 0.385), taper=0.34)
    for side in (-1, 1):
        berry.limb([(side * 0.09, -0.02, 0.1), (side * 0.11, -0.05, 0.03)], [0.055, 0.058], "#e85a70", 0.03)
    berry.build()
    front = berry.face((0, 0, 0.44))
    for x, z in ((-0.3, 0.12), (-0.17, 0.2), (0, 0.17), (0.17, 0.2), (0.3, 0.12), (-0.14, -0.2), (0.14, -0.2), (0, -0.25), (-0.27, -0.07), (0.27, -0.07), (0.0, 0.03)):
        patch(front, x, z, 0.012, 0.02, "#ffe9a0", lift=0.006, gloss=True, seg=10, rings=2)
    felt(front, 0.135, 0.02, 0.019)
    lips(front, -0.065, 0.026, "smile", line=0.22)
    blush(front, 0.19, -0.045, 0.036, "#c93f5c", "hatch")
    # 모자처럼 푹 눌러쓴 꼭지
    top = Clay(leaf, 0.025)
    top.egg((0, 0, 0.8), (0.17, 0.16, 0.05))
    for i in range(7):
        a = i / 7 * math.tau + math.pi / 2 + 0.45
        dx, dy = math.cos(a), math.sin(a)
        top.limb([(dx * 0.08, dy * 0.08, 0.815), (dx * 0.25, dy * 0.235, 0.825), (dx * 0.37, dy * 0.35, 0.735)], [0.07, 0.075, 0.022], flat=(1, 1, 0.55))
    top.limb([(0, 0, 0.82), (0.01, 0, 0.91), (0.07, 0, 0.97)], [0.034, 0.028, 0.034], "#6dba7a")
    top.build()
    neck_at(0.27, 0.25, 0.24)


def pudding():
    """접시 위에서 출렁이는 푸딩. 캐러멜은 모자가 아니라 머리 모양이다."""
    cream, caramel = "#ffe39a", "#b56f3c"
    Skin((0, 0, 0.035), (0.52, 0.5, 0.035), puffy(2.4)).build("#ffffff", 40, True)
    ring((0, 0, 0.05), 0.47, 0.022, "#a9d3f5", scale=(1, 0.96, 1), gloss=True, seg=40)
    body = Clay(cream, 0.05)
    body.box((0, 0, 0.32), (0.74, 0.7, 0.58), radius=0.16, taper=-0.17).egg((0, 0, 0.13), (0.42, 0.4, 0.09))
    body.build()
    hair = Clay(caramel, 0.05)
    hair.egg((0, 0, 0.615), (0.3, 0.285, 0.06))
    for i, down in enumerate((0.52, 0.42, 0.5, 0.4, 0.47, 0.5, 0.41, 0.52, 0.44, 0.49)):
        a = i / 10 * math.tau - math.pi / 2 - 0.62
        reach = 0.315 + (0.6 - down) * 0.2
        hair.limb([(math.cos(a) * 0.22, math.sin(a) * 0.21, 0.63), (math.cos(a) * 0.3, math.sin(a) * 0.285, 0.59), (math.cos(a) * reach, math.sin(a) * reach * 0.95, down)], [0.05, 0.055, 0.05])
    # 돌돌 말아 세운 머리끝
    hair.limb([(0.0, 0, 0.65), (0.07, 0, 0.72), (0.03, 0, 0.8), (-0.06, 0, 0.77), (-0.03, 0, 0.71)], [0.07, 0.055, 0.045, 0.036, 0.026], blend=0.02)
    hair.build(gloss=True)
    front = body.face((0, 0, 0.3))
    beads(front, 0.19, 0.02, 0.026)
    lips(front, -0.035, 0.062, "wavy", ink="#8a5638", line=0.12)
    blush(front, 0.265, -0.045, 0.046, "#ffb87c")
    neck_at(0.2, 0.39, 0.37)


def donut():
    """잃어버린 가운데 조각을 찾는 도넛. 구멍이 동그랗게 벌린 입이 된다."""
    dough, icing = "#e2a766", "#ffa9c9"
    bite = lambda clay: [clay.egg((x, 0, z), (r, 0.4, r), carve=True, blend=0.02) for x, z, r in ((0.34, 0.88, 0.12), (0.46, 0.76, 0.1), (0.2, 0.96, 0.08))]
    base = Clay(dough, 0.03).donut((0, 0, 0.5), 0.29, 0.175)
    for side in (-1, 1):
        base.limb([(side * 0.14, -0.02, 0.1), (side * 0.15, -0.05, 0.035)], [0.05, 0.055])
    bite(base)
    base.build()
    glaze = Clay(icing, 0.02)

    def drip(p):
        x, y, z = p[:, 0], p[:, 1] + 0.035, p[:, 2] - 0.5
        a = np.arctan2(z, x)
        return np.maximum(np.hypot(np.hypot(x, z) - 0.29, y) - 0.172, p[:, 1] + 0.02 + 0.03 * np.sin(a * 7) * (np.hypot(x, z) > 0.29))

    glaze.shape(drip, (-0.47, -0.21, 0.03), (0.47, 0.06, 0.97))
    bite(glaze)
    glaze.build(gloss=True)
    front = glaze.face((0, 0, 0.5))
    for i, (degrees, r) in enumerate(((205, 0.36), (232, 0.27), (252, 0.37), (275, 0.27), (296, 0.36), (318, 0.28), (340, 0.37), (75, 0.27), (100, 0.37), (122, 0.27), (180, 0.38))):
        a = math.radians(degrees)
        patch(front, math.cos(a) * r, math.sin(a) * r, 0.03, 0.011, ("#fff3a8", "#9fe3ff", "#b7f0b4", "#ffffff", "#b99bff")[i % 5], lift=0.012, turn=i * 47, gloss=True, seg=10, rings=2)
    beads(front, 0.225, 0.165, 0.034)
    brow(front, 0.22, 0.25, 0.045, -22, 0.012, "#a04a6e")
    blush(front, 0.31, 0.08, 0.036, "#ff7ba8")
    neck_at(0.16, 0.36, 0.17, head=(0, 0))


def ice_cream():
    """녹지 않는다고 큰소리치지만 땀을 흘리는 소프트아이스크림. 선글라스를 썼다."""
    waffle, line, milk = "#efbd7a", "#dba05c", "#fff7ea"
    horn = Skin((0, 0, 0.33), (0.31, 0.3, 0.33), cone(0.36, 1.0, 9)).build(waffle, 40)
    # 비스듬히 엇갈린 격자
    for way in (-1, 1):
        for start in range(11):
            points = []
            for i in range(10):
                z = -0.93 + i * 0.196
                a = start / 11 * math.tau + way * z * 0.5
                points.append(tuple(horn.at(a, z) - horn.frame(a, z)[2] * 0.002))
            tube(points, 0.0075, line, sides=6)
    Skin((0, 0, 0.655), (0.345, 0.33, 0.055), puffy(3)).build("#e3a65c", 40)
    # 소용돌이치며 쌓인 크림
    cream = Clay(milk, 0.035)
    points, sizes = [], []
    for i in range(23):
        t = i / 22
        a = -math.pi / 2 + t * math.tau * 2.75
        r = 0.21 * (1 - t) ** 0.8
        points.append((math.cos(a) * r, math.sin(a) * r, 0.74 + t * 0.38))
        sizes.append(0.125 - 0.075 * t)
    points += [(0.02, 0, 1.17), (0.075, 0, 1.195)]
    cream.limb(points, sizes + [0.042, 0.03], steps=2).egg((0, 0, 0.79), (0.22, 0.21, 0.13)).egg((0, 0, 0.96), (0.12, 0.12, 0.12))
    cream.build()
    # 선글라스
    lens = lambda a: (math.copysign(abs(math.cos(a)) ** 0.62, math.cos(a)), math.copysign(abs(math.sin(a)) ** 0.62, math.sin(a)) * (1.0 if math.sin(a) > 0 else 1.12))
    for side in (-1, 1):
        lib._eyes.append(Vector(horn.on(side * 0.108, 0.115, 0.04)))
        patch(horn, side * 0.108, 0.115, 0.094, 0.066, "#ff8f7a", lift=0.03, seg=30, rings=3, outline=lens, gloss=True)
        patch(horn, side * 0.108, 0.115, 0.077, 0.05, "#4a4258", lift=0.006, seg=30, rings=3, outline=lens, gloss=True, base=0.026, floating=True)
        stroke(horn, [(side * 0.108 - 0.045, 0.095), (side * 0.108 - 0.018, 0.14)], 0.006, "#8d84a3", 0.033)
    stroke(horn, [(-0.03, 0.14), (0, 0.146), (0.03, 0.14)], 0.013, "#ff8f7a", 0.014)
    lips(horn, -0.03, 0.055, "smirk", ink="#7a4a2c", line=0.15)
    # 땀방울
    for x, z, r in ((0.235, 0.0, 0.034), (-0.2, 0.225, 0.026)):
        Skin(tuple(horn.on(x, z, 0.016)), (r, r * 0.8, r * 1.35), drop(0.7)).build("#a5dcff", 14, True)
    for side in (-1, 1):
        ball((side * 0.1, -0.06, 0.03), (0.075, 0.1, 0.035), "#d0934f", seg=16)
    neck_at(0.2, 0.2, 0.19)


def cake():
    """생일 노래를 흥얼거리는 조각 케이크. 초에 아직 불이 켜져 있다."""
    sponge, cream, jam = "#ffdf9a", "#fffaf4", "#ff8fa6"
    outline = [(-0.52, -0.2), (0.36, -0.2), (0.45, -0.02), (0.42, 0.26)]

    def slab(z, height, color, grow=0.0, bevel=0.025, move=0.0):
        middle = (0.1, 0.0)
        points = [(x + (x - middle[0]) * grow, y + (y - middle[1]) * grow + move) for x, y in outline]
        prism([(x, y) for x, y in points], height, color, pos=(0, 0, z), rot=(-90, 0, 0), bevel=bevel, all_edges=True)

    slab(0.15, 0.2, sponge)
    slab(0.275, 0.08, cream, 0.02, 0.03)
    slab(0.44, 0.27, sponge)
    slab(0.61, 0.12, cream, 0.06, 0.05)
    # 딸기 단면
    for x in (-0.22, 0.02, 0.25):
        ball((x, -0.2, 0.275), (0.06, 0.02, 0.034), jam, seg=14)
    # 오른쪽 둥근 옆면을 덮은 크림
    prism([(0.35, -0.215), (0.41, -0.215), (0.505, -0.02), (0.47, 0.3), (0.4, 0.27), (0.42, -0.02)], 0.5, cream, pos=(0, 0, 0.33), rot=(-90, 0, 0), bevel=0.02, all_edges=True)
    for i, x in enumerate((-0.36, -0.2, -0.04, 0.12, 0.28)):
        ball((x, -0.205, 0.565 - 0.012 * (i % 2)), (0.082, 0.032, 0.055), cream, seg=16)
    front = Skin((0, 0.8, 0.44), (5, 1.004, 5))
    shut(front, 0.115, 0.0, 0.045, "up", "#6b4636", 0.18)
    lips(front, -0.055, 0.038, "o")
    blush(front, 0.18, -0.06, 0.032, "#ffae8f")
    Skin((0.28, 0.03, 0.74), (0.12, 0.115, 0.13), lambda z: math.sqrt(max(0, 1 - z * z)) * (1 - 0.16 * z)).build("#ff6f82", 22, True)
    ball((-0.3, -0.12, 0.68), (0.07, 0.06, 0.055), cream, seg=16)
    # 노래하는 초
    cyl((0.02, -0.02, 0.81), 0.036, 0.3, "#a9dcff", bevel=0.01, seg=18)
    for z in (0.74, 0.82, 0.9):
        ring((0.02, -0.02, z), 0.034, 0.009, "#ffffff", rot=(16, 0, 0), seg=18, sides=6)
    Skin((0.02, -0.02, 1.03), (0.045, 0.04, 0.075), drop(0.75)).build("#ffc04d", 16, True)
    for side in (-1, 1):
        ball((side * 0.12 - 0.02, -0.17, 0.03), (0.07, 0.1, 0.04), "#eebf74", seg=16)
    neck_at(0.2, 0.44, 0.24, head=(0.13, -0.04))


def macaron():
    """콧수염을 기른 마카롱 나라의 왕. 크림은 왕의 털목도리다."""
    shell, dark, cream = "#c9b2f0", "#a48ad8", "#fffaf0"
    low = Clay(shell, 0.03)
    low.egg((0, 0, 0.17), (0.4, 0.385, 0.16)).build()
    top = Clay(shell, 0.05)
    top.egg((0, 0, 0.54), (0.41, 0.395, 0.27)).egg((0, 0, 0.44), (0.42, 0.405, 0.13)).build()
    # 털목도리
    fur = Clay(cream, 0.03)
    for i in range(16):
        a = i / 16 * math.tau
        fur.egg((math.cos(a) * 0.35, math.sin(a) * 0.335, 0.285 + 0.012 * (i % 2)), (0.085, 0.085, 0.06))
    fur.build()
    for i in range(9):
        a = math.radians(-160 + i * 17.5)
        ball((math.cos(a) * 0.425, math.sin(a) * 0.41, 0.3 - 0.02 * (i % 2)), (0.016, 0.016, 0.026), "#5b5266", seg=10)
    for z, r in ((0.355, 0.405), (0.225, 0.385)):
        frill = Clay(dark, 0.02, 0.024)
        for i in range(24):
            a = i / 24 * math.tau
            frill.egg((math.cos(a) * r, math.sin(a) * r * 0.97, z), (0.04, 0.04, 0.028))
        frill.build()
    front = top.face((0, 0, 0.56))
    drowsy(front, 0.125, 0.035, 0.044, shell, close=0.42, slant=8, line=0.15)
    brow(front, 0.13, 0.115, 0.05, -8, 0.018, "#5b4a78", bend=0.35)
    for side in (-1, 1):
        # 양쪽으로 말아 올린 콧수염
        stroke(front, [(p.x, p.z) for p in smooth([(side * 0.008, 0, -0.05), (side * 0.06, 0, -0.075), (side * 0.125, 0, -0.07), (side * 0.165, 0, -0.035), (side * 0.145, 0, -0.012)], 4)], 0.019, "#6d5a90", 0.006, gloss=False, sides=8)
    nose(front, -0.03, 0.026, "#ff9fc0", "oval", puff=0.8)
    lips(front, -0.115, 0.028, "smile", ink="#5b4a78", line=0.2)
    blush(front, 0.225, -0.035, 0.04, "#ff9fc0")
    # 비뚤게 쓴 왕관
    crown = (0.05, 0.0, 0.83)
    gold = "#ffd35c"
    cyl(crown, 0.15, 0.09, gold, top=0.165, rot=(0, 9, 0), bevel=0.018, gloss=True, seg=28)
    for i in range(5):
        a = i / 5 * math.tau - math.pi / 2
        x, y = math.cos(a) * 0.145, math.sin(a) * 0.145
        cyl((crown[0] + x + 0.013, y, 0.925 - x * 0.15), 0.052, 0.12, gold, top=0.01, rot=(0, 9, 0), gloss=True, seg=12)
        ball((crown[0] + x + 0.022, y, 0.985 - x * 0.15), (0.026,) * 3, ("#ff7fa8", "#7fd0ff")[i % 2], gloss=True, seg=12)
    ball((crown[0], -0.01, 0.87), (0.13, 0.13, 0.09), "#ff8fa8", seg=20)
    neck_at(0.285, 0.41, 0.39, head=(0, 0))


def star_candy():
    """우주에서 톡톡 튀는 별사탕. 온몸에 뿔이 돋았다."""
    colors = ("#9fc4ff", "#c9b0ff", "#ffb3dc", "#ffe39a")
    spikes = np.array([way for way in scatter(30) if not (way[1] < -0.68 and abs(way[2]) < 0.6)])
    candy = Clay(colors[1], 0.02, 0.028)
    candy.egg((0, 0, 0.5), 0.31)

    def horns(p):
        way = p - np.array([0, 0, 0.5])
        way = way / np.maximum(1e-6, np.linalg.norm(way, axis=1, keepdims=True))
        return 0.13 * np.exp((way @ spikes.T - 1) * 34).sum(axis=1)

    def shade(points):
        result = []
        for x, y, z in points:
            t = min(2.999, max(0.0, (z + x * 0.35 - 0.1) / 0.82 * 3))
            result.append(mix(colors[int(t)], colors[int(t) + 1], t - int(t)))
        return result

    candy.bump(horns)
    candy._low -= 0.14
    candy._high += 0.14
    candy.build(gloss=True, paint=shade)
    front = candy.face((0, 0, 0.5))
    shut(front, 0.115, 0.015, 0.05, "squeeze", "#54417a", 0.2)
    lips(front, -0.045, 0.05, "laugh")
    blush(front, 0.19, -0.05, 0.034, "#ff86bd")
    orbit = lambda a: (math.cos(a) * 0.62, math.sin(a) * 0.52, 0.42 + math.cos(a) * 0.14 + math.sin(a) * 0.24)
    tube([orbit(i / 40 * math.tau) for i in range(40)], 0.013, "#ffffff", closed=True, gloss=True, sides=8)
    # 둘레를 도는 꼬마 별사탕
    for a, c, size in ((3.6, "#ffb3dc", 0.07), (5.3, "#ffe39a", 0.055), (0.5, "#9fe3ff", 0.085)):
        x, y, z = orbit(a)
        ball((x, y, z), (size * 0.72,) * 3, c, gloss=True, seg=14)
        for way in scatter(12):
            ball((x + way[0] * size * 0.7, y + way[1] * size * 0.7, z + way[2] * size * 0.7), (size * 0.26,) * 3, c, gloss=True, seg=8)
    neck_at(0.24, 0.25, 0.25)


# ---------------------------------------------------------------- 빨래집게: 바다 친구들
def octopus():
    """하이파이브를 끝까지 안 해 주면 삐치는 문어. 다리 하나를 높이 들고 기다린다."""
    color, pale, deep = "#f7836f", "#ffd2c4", "#d85f52"
    body = Clay(color, 0.07)
    body.egg((0.02, 0.05, 0.68), (0.31, 0.3, 0.33), taper=0.12).egg((0, -0.02, 0.42), (0.25, 0.23, 0.18))
    body.egg((-0.15, -0.14, 0.5), (0.1, 0.09, 0.08)).egg((0.15, -0.14, 0.5), (0.1, 0.09, 0.08))
    for i, degrees in enumerate((-155, -112, -68, 20, 65, 115, 160)):
        a = math.radians(degrees)
        dx, dy = math.cos(a), math.sin(a)
        body.limb([(dx * 0.14, dy * 0.13, 0.32), (dx * 0.29, dy * 0.27, 0.12), (dx * 0.45, dy * 0.4, 0.07), (dx * 0.53, dy * 0.47, 0.13), (dx * 0.47, dy * 0.42, 0.2)], [0.1, 0.09, 0.07, 0.055, 0.04], blend=0.05)
    # 번쩍 든 다리
    body.limb([(0.15, -0.1, 0.34), (0.36, -0.16, 0.28), (0.5, -0.16, 0.44), (0.49, -0.16, 0.68), (0.54, -0.16, 0.86)], [0.1, 0.09, 0.08, 0.075, 0.085], blend=0.05)
    body.build()
    palm = body.face((0.5, 0, 0.6))
    for x, z, r in ((0.045, 0.27, 0.036), (0.0, 0.17, 0.032), (-0.012, 0.08, 0.03), (-0.004, -0.01, 0.028)):
        patch(palm, x, z, r, r, pale, lift=0.012, seg=14, rings=3)
        patch(palm, x, z, r * 0.45, r * 0.45, deep, lift=0.002, seg=10, rings=2, base=0.012, floating=True)
    head = body.face((0, 0, 0.55))
    felt(head, 0.105, 0.03, 0.03, "#4a2a30", wide=0.8)
    brow(head, 0.11, 0.095, 0.03, 9, 0.011, "#a34a44", bend=0.0)
    blush(head, 0.185, -0.045, 0.05, "#ff5f6d")
    # 삐죽 내민 입
    x, y, z = head.on(0.0, -0.07, 0.0)
    tube([(x, y + 0.03, z), (x, y - 0.055, z - 0.004)], 0.046, color, sides=16, taper=lambda t: 1.1 - 0.2 * t)
    ring((x, y - 0.075, z - 0.005), 0.026, 0.021, pale, rot=(90, 0, 0), seg=18, sides=8)
    ball((x, y - 0.075, z - 0.005), (0.02, 0.01, 0.02), "#93405a", seg=10)
    for px, pz, r in ((-0.16, 0.33, 0.045), (-0.05, 0.38, 0.03), (0.12, 0.35, 0.05)):
        patch(head, px, pz, r, r * 0.8, pale, lift=0.005, seg=16, rings=2)
    neck_at(0.36, 0.26, 0.24, 0.0, head=(0.02, 0.05))


def crab():
    """옆으로 걸으며 곁눈질하는 꽃게. 한쪽 집게발이 유난히 크다."""
    color, pale, dark = "#ff8172", "#ffe0d2", "#e5604f"
    shell = Clay(color, 0.05)
    shell.egg((0, 0.02, 0.33), (0.43, 0.3, 0.185), taper=0.1).egg((0, 0.0, 0.25), (0.36, 0.27, 0.13), pale, blend=0.02)
    for side in (-1, 1):
        shell.limb([(side * 0.13, -0.1, 0.44), (side * 0.15, -0.13, 0.66)], [0.04, 0.032], blend=0.03)
        shell.egg((side * 0.155, -0.14, 0.72), (0.088, 0.08, 0.088), blend=0.02)
        for i in range(3):
            shell.limb([(side * 0.3, 0.02 + i * 0.09, 0.24), (side * 0.47, 0.0 + i * 0.12, 0.26), (side * 0.54, -0.02 + i * 0.14, 0.03)], [0.05, 0.045, 0.026], blend=0.03)
    shell.limb([(-0.34, -0.08, 0.32), (-0.48, -0.2, 0.34), (-0.5, -0.24, 0.46)], [0.06, 0.055, 0.06], blend=0.03)
    shell.limb([(0.34, -0.08, 0.32), (0.5, -0.18, 0.36), (0.54, -0.2, 0.5)], [0.065, 0.06, 0.07], blend=0.03)

    def claw(x, y, z, size, side):
        shell.egg((x, y, z), (size, size * 0.72, size * 0.95), blend=0.03)
        shell.limb([(x + side * size * 0.35, y, z + size * 0.4), (x + side * size * 0.75, y, z + size * 1.2), (x + side * size * 0.15, y, z + size * 1.95)], [size * 0.62, size * 0.5, size * 0.2], blend=0.02)
        shell.limb([(x - side * size * 0.5, y, z + size * 0.4), (x - side * size * 0.85, y, z + size * 0.95), (x - side * size * 0.5, y, z + size * 1.5)], [size * 0.42, size * 0.34, size * 0.17], blend=0.02)

    claw(-0.5, -0.24, 0.51, 0.085, -1)
    claw(0.55, -0.2, 0.58, 0.14, 1)
    shell.build()
    for side in (-1, 1):
        stalk = shell.face((side * 0.155, 0, 0.72))
        goggle(stalk, 0, 0.005, 0.068, look=(-0.42, 0.0), pupil=0.5)
    front = shell.face((0, 0, 0.36))
    lips(front, -0.05, 0.13, "wide", ink="#8e3b38", line=0.07)
    blush(front, 0.24, 0.0, 0.04, "#ff5a5f")
    for x, z, r in ((-0.22, 0.12, 0.03), (0.2, 0.125, 0.036), (0.29, 0.08, 0.022), (-0.3, 0.085, 0.02)):
        patch(front, x, z, r, r * 0.7, dark, lift=0.004, seg=14, rings=2)
    neck_at(0.17, 0.34, 0.25, 0.02, head=(0, 0.02))


def penguin():
    """목도리는 멋이라는 펭귄. 한쪽 날개를 허리에 얹고 서 있다."""
    navy, white, orange, red = "#5f7fb5", "#fffdf8", "#ffb04a", "#f2788a"
    body = Clay(navy, 0.06)
    body.egg((0, 0.03, 0.36), (0.28, 0.26, 0.34), taper=-0.14).egg((0, -0.01, 0.78), (0.235, 0.22, 0.21))
    body.egg((0, -0.075, 0.33), (0.225, 0.2, 0.275), white, blend=0.01)
    for side in (-1, 1):
        body.egg((side * 0.09, -0.085, 0.755), (0.115, 0.15, 0.115), white, blend=0.01)
        body.egg((side * 0.12, -0.13, 0.035), (0.105, 0.155, 0.04), orange, rot=(0, 0, side * 16), blend=0.02)
    body.limb([(-0.24, 0.02, 0.52), (-0.38, -0.01, 0.36), (-0.48, -0.03, 0.24)], [0.06, 0.065, 0.025], blend=0.04, flat=(0.75, 1.5, 1))
    body.limb([(0.24, 0.02, 0.54), (0.43, 0.0, 0.42), (0.28, -0.1, 0.29)], [0.055, 0.055, 0.035], blend=0.03, flat=(1, 1.3, 1))
    body.build()
    head = body.face((0, 0, 0.76))
    beads(head, 0.092, 0.02, 0.022)
    beak = Clay(orange, 0.02, 0.016)
    x, y, z = head.on(0, -0.03)
    beak.limb([(0, y + 0.02, z), (0, y - 0.075, z - 0.012)], [0.042, 0.016], flat=(1.25, 1, 0.75))
    beak.build()
    # 바람에 날리는 긴 목도리
    scarf = Clay(red, 0.03, 0.02)
    scarf.shape(lambda p: np.hypot(np.hypot(p[:, 0] / 1.08, p[:, 1] - 0.01) - 0.185, (p[:, 2] - 0.595 - 0.1 * p[:, 1]) / 1.15) - 0.052, (-0.27, -0.26, 0.5), (0.27, 0.27, 0.68))
    scarf.limb([(0.16, -0.14, 0.6), (0.34, -0.16, 0.64), (0.47, -0.12, 0.57), (0.6, -0.12, 0.63)], [0.05, 0.066, 0.075, 0.082], flat=(1, 0.55, 1))
    scarf.limb([(0.16, -0.16, 0.59), (0.24, -0.2, 0.47), (0.22, -0.22, 0.36)], [0.05, 0.066, 0.074], flat=(1, 0.6, 1))
    scarf.build()
    scarf_front = scarf.face((0, 0, 0.6))
    for x, z in ((0.42, -0.005), (0.535, 0.0)):
        stroke(scarf_front, [(x, z - 0.05), (x + 0.004, z), (x + 0.008, z + 0.05)], 0.013, "#ffd6dc", 0.0, gloss=False)
    neck_at(0.6, 0.2, 0.19, 0.01, head=(0, 0))


def jellyfish():
    """어디에서나 흐물흐물 늘어지는 해파리"""
    bell, pale, pink = "#cdb7f6", "#efe4ff", "#ffc2e2"
    top = Clay(bell, 0.05)
    top.egg((0, 0, 0.8), (0.46, 0.43, 0.25)).egg((0, 0, 0.92), (0.3, 0.29, 0.2))
    for i in range(14):
        a = i / 14 * math.tau
        top.egg((math.cos(a) * 0.4, math.sin(a) * 0.375, 0.655), (0.095, 0.095, 0.06), pale, blend=0.03)
    top.egg((0, 0, 0.6), (0.36, 0.34, 0.1), carve=True, blend=0.03)
    top.build()
    arms = Clay(pale, 0.03)
    # 가운데의 주름진 팔과 가장자리의 가는 실
    for i in range(4):
        a = i / 4 * math.tau + 0.5
        x, y = math.cos(a) * 0.1, math.sin(a) * 0.09
        arms.limb([(x + math.sin(k * 1.7 + i) * 0.05, y, 0.72 - k * 0.1) for k in range(7)], [0.075, 0.08, 0.07, 0.075, 0.06, 0.055, 0.03], (pink, pale)[i % 2])
    for i in range(8):
        a = i / 8 * math.tau + 0.2
        x, y = math.cos(a) * 0.3, math.sin(a) * 0.28
        arms.limb([(x * (1 + 0.04 * k) + math.sin(k * 1.2 + i * 1.3) * 0.045, y, 0.68 - k * (0.095 + 0.012 * (i % 3))) for k in range(6)], [0.03, 0.026, 0.024, 0.022, 0.022, 0.03], ("#bfe3ff", bell)[i % 2])
    arms.build()
    front = top.face((0, 0, 0.8))
    shut(front, 0.155, -0.02, 0.046, "down", "#5f4a80", 0.17)
    lips(front, -0.075, 0.028, "smile", ink="#5f4a80", line=0.2)
    blush(front, 0.24, -0.075, 0.042, "#ff9fcf")
    for x, z, r in ((-0.24, 0.15, 0.05), (-0.1, 0.24, 0.035), (0.15, 0.21, 0.055), (0.3, 0.12, 0.03)):
        patch(front, x, z, r, r * 0.72, "#ffffff", lift=0.005, seg=16, rings=2)
    neck_at(0.6, 0.33, 0.31, head=(0, 0))


def turtle():
    """천천히, 아주 천천히 웃는 거북이. 목을 길게 빼고 걷는다."""
    skin, shell, rim = "#b7e09b", "#5fb58c", "#ffe6ad"
    body = Clay(skin, 0.05)
    body.egg((0.1, 0.08, 0.27), (0.38, 0.3, 0.12))
    for x, y in ((-0.17, -0.12), (0.33, -0.13), (-0.12, 0.3), (0.36, 0.28)):
        body.limb([(x, y, 0.24), (x * 1.06, y * 1.15, 0.065)], [0.1, 0.095])
        body.egg((x * 1.06, y * 1.15 - 0.03, 0.045), (0.105, 0.11, 0.045), blend=0.03)
    body.limb([(-0.2, 0.0, 0.28), (-0.36, -0.08, 0.37), (-0.42, -0.12, 0.58)], [0.12, 0.095, 0.1])
    body.egg((-0.42, -0.15, 0.71), (0.185, 0.17, 0.155))
    body.egg((-0.42, -0.25, 0.665), (0.12, 0.1, 0.085))
    body.limb([(0.46, 0.12, 0.24), (0.58, 0.14, 0.2)], [0.05, 0.02])
    body.build()
    dome = Clay(shell, 0.03)
    dome.egg((0.12, 0.08, 0.34), (0.4, 0.34, 0.33)).egg((0.12, 0.08, 0.05), (0.5, 0.45, 0.24), carve=True, blend=0.02)
    dome.build()
    ring((0.12, 0.08, 0.3), 0.4, 0.045, rim, scale=(1.0, 0.86, 1), seg=40, sides=10)
    back = dome.face((0.12, 0.08, 0.4))
    hexagon = lambda a: (math.cos(a) * 0.92 / max(0.87, math.cos((a % (math.pi / 3)) - math.pi / 6)), math.sin(a) * 0.92 / max(0.87, math.cos((a % (math.pi / 3)) - math.pi / 6)))
    for x, z, size in ((0, 0.08, 0.105), (-0.2, 0.05, 0.085), (0.2, 0.05, 0.085), (-0.1, 0.2, 0.07), (0.11, 0.2, 0.07), (0.33, -0.01, 0.05), (-0.33, -0.01, 0.05)):
        patch(back, x, z, size, size, "#8fd6ac", lift=0.016, seg=24, rings=4, outline=hexagon)
    head = body.face((-0.42, 0, 0.71), yaw=-3)
    beads(head, 0.105, 0.03, 0.021)
    lips(head, -0.05, 0.062, "smile", ink="#4f7350", line=0.11)
    blush(head, 0.125, -0.03, 0.028, "#ffb39f")
    patch(head, 0, 0.13, 0.05, 0.03, "#9fd084", lift=0.004, seg=16, rings=2)
    neck_at(0.53, 0.11, 0.11, -0.1, -0.41, head=(-0.42, -0.13))


def whale():
    """아주 낮은 소리로 노래하는 커다란 고래. 눈이 아주 작다."""
    blue, belly, line = "#7fbdf0", "#f6fbff", "#c5dcee"
    body = Clay(blue, 0.08)
    body.egg((0, 0.02, 0.36), (0.5, 0.42, 0.33), taper=0.06).egg((0, -0.05, 0.2), (0.44, 0.39, 0.2), belly, blend=0.02)
    body.limb([(0.05, 0.25, 0.36), (0.18, 0.46, 0.42), (0.26, 0.5, 0.64)], [0.24, 0.13, 0.06])
    for side in (-1, 1):
        body.limb([(0.26, 0.5, 0.66), (0.26 + side * 0.13, 0.5, 0.79), (0.26 + side * 0.25, 0.49, 0.77)], [0.05, 0.07, 0.022], blend=0.04, flat=(1, 0.6, 1))
        body.limb([(side * 0.42, -0.05, 0.2), (side * 0.56, -0.1, 0.1), (side * 0.62, -0.1, 0.035)], [0.08, 0.07, 0.03], blend=0.05, flat=(1, 1.4, 0.8))
    body.build()
    front = body.face((0, 0, 0.36))
    beads(front, 0.335, 0.015, 0.024)
    # 배의 긴 주름
    for x in (-0.27, -0.16, -0.053, 0.053, 0.16, 0.27):
        stroke(front, [(x, -0.13 - abs(x) * 0.02), (x * 0.94, -0.21), (x * 0.82, -0.29)], 0.0085, line, 0.003, gloss=False)
    stroke(front, [(t * 0.38, -0.055 - 0.035 * (1 - t * t)) for t in (i / 6 - 1 for i in range(13))], 0.0075, "#456b8d", 0.001)
    blush(front, 0.4, -0.035, 0.036, "#ffb3c4")
    # 물줄기
    water = Clay("#d3efff", 0.03)
    water.limb([(0, 0.0, 0.64), (0, 0, 0.84)], [0.035, 0.045])
    for side in (-1, 1):
        water.limb([(0, 0, 0.82), (side * 0.07, 0, 0.95), (side * 0.18, 0, 0.93), (side * 0.22, 0, 0.82)], [0.045, 0.05, 0.05, 0.04])
        ball((side * 0.28, 0, 0.73), (0.03, 0.03, 0.04), "#d3efff", gloss=True, seg=12)
    water.build(gloss=True)
    neck_at(0.12, 0.42, 0.36, 0.0, head=(0, -0.1))


def seahorse():
    """황금빛 갈기를 하루에 백 번 빗는 해마. 옆모습에 자신 있다."""
    gold, belly, mane, dark = "#ffc65c", "#fff1c4", "#ff9d8a", "#6d4a3a"
    a = math.radians(-52)
    at = lambda ahead, z, side=0.0: (math.sin(a) * ahead + math.cos(a) * side, -math.cos(a) * ahead + math.sin(a) * side, z)
    body = Clay(gold, 0.05)
    body.limb([at(0.0, 0.84), at(-0.11, 0.7), at(-0.02, 0.5), at(-0.05, 0.33), at(-0.17, 0.17), at(-0.13, 0.055), at(0.02, 0.05), at(0.07, 0.14), at(0.0, 0.2), at(-0.05, 0.145)],
              [0.12, 0.125, 0.185, 0.15, 0.09, 0.062, 0.052, 0.044, 0.036, 0.028], steps=5)
    body.limb([at(0.09, 0.62), at(0.13, 0.5), at(0.07, 0.36)], [0.07, 0.11, 0.07], belly, 0.02)
    body.egg(at(0.04, 0.93), (0.2, 0.19, 0.175), rot=(0, 0, -52))
    body.limb([at(0.16, 0.89), at(0.3, 0.86), at(0.4, 0.865)], [0.085, 0.052, 0.062], blend=0.05)
    body.build()
    # 몸의 마디
    side_of = body.face((0, 0, 0.5), yaw=-52)
    for i in range(5):
        z = 0.115 - i * 0.075
        stroke(side_of, [(x, z + 0.012 * (1 - (x / 0.09) ** 2)) for x in (-0.09, -0.045, 0, 0.045, 0.09)], 0.008, "#f0d59a", 0.001, gloss=False)
    # 물결치는 갈기와 등지느러미
    hair = Clay(mane, 0.03)
    for k, (ahead, z, r) in enumerate(((0.12, 1.1, 0.055), (0.02, 1.13, 0.07), (-0.09, 1.1, 0.078), (-0.18, 1.01, 0.08), (-0.23, 0.89, 0.078), (-0.25, 0.77, 0.07), (-0.24, 0.66, 0.055))):
        hair.limb([at(ahead * 0.75, z - 0.06), at(ahead * 1.08, z + 0.02), at(ahead * 1.08 - 0.075, z - 0.035)], [r, r * 0.8, r * 0.35])
    hair.build()
    fin = Clay("#ffd9a0", 0.02)
    for i in range(4):
        fin.limb([at(-0.17, 0.5 - i * 0.03), at(-0.33, 0.6 - i * 0.075)], [0.04, 0.03], flat=(1, 1, 1))
    fin.build()
    head = body.face(at(0.04, 0.93), yaw=-40)
    for side in (-1, 1):
        patch(head, side * 0.115, 0.022, 0.05, 0.052, "#ff9d8a", lift=0.004, seg=18, rings=2)
        bead(head, side * 0.115, 0.012, 0.034, base=0.003, wide=0.86)
        for k, (dx, dz) in enumerate(((0.036, 0.045), (0.05, 0.03))):
            stroke(head, [(side * (0.115 + dx * 0.55), 0.012 + dz * 0.7), (side * (0.115 + dx * 1.25), 0.012 + dz * 1.4)], 0.006, dark, 0.004)
    neck_at(0.74, 0.125, 0.125, 0.06, 0.08, head=(at(0.0, 0)[0], at(0.0, 0)[1]))


def star_whale():
    """밤하늘로 헤엄쳐 오르는 별고래. 한숨을 쉬면 별똥별이 된다."""
    night, violet, belly = "#5c5fc0", "#a98be8", "#d9d2ff"
    body = Clay(night, 0.07)
    body.limb([(-0.22, -0.14, 0.32), (0.05, -0.02, 0.36), (0.3, 0.1, 0.5), (0.44, 0.16, 0.7), (0.47, 0.18, 0.88)], [0.3, 0.29, 0.2, 0.105, 0.06])
    body.limb([(-0.3, -0.22, 0.2), (0.0, -0.1, 0.18), (0.24, 0.02, 0.3)], [0.225, 0.2, 0.1], belly, 0.02)
    for side in (-1, 1):
        body.limb([(0.47, 0.18, 0.88), (0.47 + side * 0.13, 0.18 + side * 0.04, 1.0), (0.47 + side * 0.25, 0.18 + side * 0.08, 0.98)], [0.05, 0.07, 0.024], blend=0.04, flat=(1, 0.7, 1))
    body.limb([(-0.02, -0.28, 0.2), (0.1, -0.42, 0.1), (0.2, -0.46, 0.04)], [0.09, 0.075, 0.03], blend=0.04, flat=(1.2, 1, 0.7))
    body.limb([(-0.44, 0.02, 0.18), (-0.56, 0.06, 0.07)], [0.08, 0.03], blend=0.04, flat=(1.2, 1, 0.7))
    pale = np.array(lib.linear(belly))

    def shade(points):
        gaps = np.stack([part(points) for part, _, _, _ in body._lumps], axis=1)
        result = []
        for gap, (x, y, z) in zip(gaps, points):
            under = min(1.0, max(0.0, (np.delete(gap, 1).min() - gap[1]) / 0.02 + 0.5))
            sky = mix(night, violet, (z - 0.35) / 0.65 + x * 0.35)
            result.append(tuple(sky[i] * (1 - under) + (0.851, 0.824, 1.0)[i] * under for i in range(3)))
        return result

    body.build(paint=shade)
    head = body.face((-0.22, -0.14, 0.32), yaw=-16)
    shut(head, 0.16, 0.03, 0.055, "flat", "#f3efff", 0.18, turn=-10)
    lips(head, -0.06, 0.036, "o")
    blush(head, 0.23, -0.035, 0.038, "#d58bf0")
    for i, (x, z, r) in enumerate(((-0.08, 0.19, 0.036), (0.1, 0.23, 0.045), (0.26, 0.17, 0.03), (0.02, 0.27, 0.022))):
        spot = head.front(x, z)
        out = head.frame(*spot)[2]
        turn = out.to_track_quat("-Y", "Z").to_euler()
        prism(star_outline(r, r * 0.5), 0.02, ("#fff2a0", "#ffd0f0", "#b0f0ff")[i % 3], pos=tuple(Vector(spot) + out * 0.004), rot=tuple(math.degrees(v) for v in turn), bevel=0.006, gloss=True)
    side_of = body.face((0.2, 0, 0.5), yaw=20)
    for i, (x, z, r) in enumerate(((0.0, 0.02, 0.026), (0.12, 0.1, 0.034), (0.2, 0.26, 0.022), (0.08, -0.08, 0.018))):
        patch(side_of, x, z, r * 0.5, r * 0.5, ("#fff2a0", "#ffffff")[i % 2], lift=0.006, seg=10, rings=2, gloss=True)
    # 한숨이 만든 별똥별
    x, y, z = head.on(0.0, -0.06)
    prism(star_outline(0.06, 0.034), 0.04, "#ffe27a", pos=(x + 0.13, y - 0.09, z - 0.07), rot=(0, 18, 0), bevel=0.012, gloss=True)
    for i in range(3):
        ball((x + 0.05 + i * 0.022, y - 0.05, z - 0.02 - i * 0.012), (0.008 + 0.003 * i,) * 3, "#fff3b8", gloss=True, seg=8)
    neck_at(0.2, 0.32, 0.3, -0.12, -0.2, head=(-0.2, -0.1))


# ---------------------------------------------------------------- 사격: 신비한 친구들
def duck():
    """사격장에서 가장 오래 일한 오리. 맞아도 꽥 하고 웃는다."""
    yellow, orange = "#ffd95a", "#ff9a3d"
    body = Clay(yellow, 0.07)
    body.limb([(-0.14, -0.04, 0.24), (0.06, 0.14, 0.23), (0.18, 0.28, 0.28)], [0.23, 0.25, 0.16]).limb([(0.2, 0.32, 0.34), (0.27, 0.42, 0.5)], [0.11, 0.04])
    body.egg((-0.14, -0.08, 0.64), (0.25, 0.235, 0.225))
    # 번쩍 든 날개
    body.limb([(0.06, -0.06, 0.33), (0.2, -0.08, 0.41), (0.29, -0.08, 0.53)], [0.09, 0.085, 0.036], blend=0.05, flat=(1, 0.55, 1))
    body.limb([(-0.32, 0.0, 0.33), (-0.47, 0.0, 0.41), (-0.55, 0.0, 0.53)], [0.09, 0.085, 0.036], blend=0.05, flat=(1, 0.6, 1))
    for i, lean_to in enumerate((-0.05, 0.02, 0.085)):
        body.limb([(-0.13, -0.05, 0.84), (-0.14 + lean_to, -0.05, 0.93 + 0.02 * (i == 1))], [0.035, 0.022], blend=0.02)
    body.build()
    head = body.face((-0.14, 0, 0.64))
    felt(head, 0.115, 0.065, 0.026, wide=0.8)
    # 활짝 벌린 부리
    x, y, z = head.on(0, -0.02)
    bill = Clay(orange, 0.02, 0.018)
    bill.egg((x, y - 0.045, z + 0.012), (0.105, 0.115, 0.032), rot=(10, 0, 0)).egg((x, y - 0.025, z - 0.075), (0.082, 0.085, 0.026), rot=(-24, 0, 0)).egg((x, y + 0.025, z - 0.03), (0.09, 0.06, 0.055))
    bill.build()
    ball((x, y - 0.022, z - 0.034), (0.07, 0.055, 0.034), "#a8405a", seg=16)
    ball((x, y - 0.045, z - 0.052), (0.048, 0.05, 0.016), "#ff8fa3", rot=(-20, 0, 0), seg=14)
    # 맞은 자리에 붙인 반창고
    for turn in (35, -55):
        patch(head, 0.1, 0.165, 0.062, 0.022, "#ffe6d0", lift=0.006, turn=turn, seg=20, rings=3, outline=SQUARE, base=0.002 if turn < 0 else 0.0)
    for side in (-1, 1):
        ball((side * 0.13 - 0.1, -0.24, 0.035), (0.09, 0.13, 0.035), orange, rot=(0, 0, side * 14), seg=16)
    neck_at(0.425, 0.19, 0.18, -0.07, -0.14, head=(-0.14, -0.05))


def frog():
    """볼이 빵빵한 개구리 왕자. 폴짝 뛰기 직전의 자세로 앉아 있다."""
    green, pale, dark = "#8fd078", "#f2f8d2", "#5f9a55"
    body = Clay(green, 0.06)
    body.egg((0, 0.06, 0.26), (0.31, 0.28, 0.25)).egg((0, -0.05, 0.53), (0.4, 0.29, 0.21))
    body.egg((0, -0.09, 0.24), (0.21, 0.2, 0.19), pale, blend=0.01)
    for side in (-1, 1):
        body.egg((side * 0.31, -0.1, 0.46), (0.145, 0.14, 0.12), blend=0.05)
        body.egg((side * 0.215, -0.07, 0.75), (0.115, 0.11, 0.115), blend=0.03)
        # 접은 뒷다리와 앞발
        body.limb([(side * 0.26, 0.12, 0.13), (side * 0.47, 0.0, 0.29), (side * 0.41, -0.13, 0.06)], [0.12, 0.105, 0.07], blend=0.03)
        for toe in (-0.6, 0.0, 0.6):
            body.limb([(side * 0.41, -0.14, 0.045), (side * (0.42 + 0.1 * toe), -0.27, 0.035)], [0.05, 0.036], blend=0.015)
        body.limb([(side * 0.19, -0.13, 0.28), (side * 0.16, -0.24, 0.06)], [0.062, 0.055], blend=0.03)
    body.build()
    head = body.face((0, 0, 0.53))
    for side in (-1, 1):
        bulb = body.face((side * 0.215, 0, 0.75))
        goggle(bulb, side * -0.004, 0.0, 0.082, white="#fffbe2", look=(side * -0.12, -0.02), pupil=0.55, puff=0.2)
        # 졸린 듯 점잖은 눈꺼풀
        patch(bulb, side * -0.004, 0.072, 0.09, 0.036, green, lift=0.02, seg=22, rings=3, base=0.012, turn=side * -4)
        stroke(head, [(side * 0.022, 0.05), (side * 0.03, 0.056)], 0.007, dark, 0.0)
    lips(head, -0.075, 0.185, "wide", ink="#3f6b41", line=0.05)
    blush(head, 0.33, -0.055, 0.052, "#ffab9d")
    # 나비넥타이
    tie = Clay("#f06a80", 0.02, 0.02)
    for side in (-1, 1):
        tie.limb([(side * 0.02, -0.29, 0.335), (side * 0.12, -0.3, 0.335)], [0.026, 0.066], flat=(1, 0.6, 1))
    tie.egg((0, -0.305, 0.335), (0.036, 0.034, 0.036), "#d4506a")
    tie.build()
    neck_at(0.345, 0.27, 0.25, 0.02, head=(0, -0.05))


class Sheet(Skin):
    """아랫단이 물결치는 천"""
    def at(self, angle, z):
        point = super().at(angle, z)
        flow = min(1.0, max(0.0, -0.25 - z) / 0.55)
        wave = math.cos(angle * 7 + math.pi / 2) * flow * flow
        out = 1 + 0.12 * wave
        return Vector((point.x * out, point.y * out, point.z - 0.05 * wave * (1 if z > -0.97 else 0.4)))


def ghost():
    """놀라게 하려 했는데 다들 귀엽다고만 해서 시무룩한 꼬마 유령"""
    white, lilac, ink = "#f6f3ff", "#8d7ad0", "#4b4066"
    sheet = Sheet((0, 0, 0.49), (0.35, 0.33, 0.47), lambda z: math.sqrt(max(0, 1 - z * z)) if z > 0.15 else (0.989 + 0.16 * (0.15 - z)) * (1.0 if z > -0.8 else max(0.0, 1 - ((-0.8 - z) / 0.2) ** 2) ** 0.5)).build(white, 56)
    felt(sheet, 0.092, 0.115, 0.05, ink, wide=0.62)
    brow(sheet, 0.115, 0.205, 0.04, -26, 0.0125, ink, bend=0.0)
    lips(sheet, 0.0, 0.034, "pout", ink=ink, line=0.24)
    blush(sheet, 0.185, 0.035, 0.04, "#c9b2ff")
    # 글썽이는 눈물
    Skin(tuple(sheet.on(0.142, 0.048, 0.012)), (0.02, 0.014, 0.03), drop(0.6)).build("#a5dcff", 12, True)
    # 놀래 주려고 들었다가 축 늘어진 손
    hands = Clay(white, 0.04)
    for side in (-1, 1):
        hands.limb([(side * 0.27, -0.12, 0.43), (side * 0.4, -0.26, 0.5), (side * 0.41, -0.35, 0.4)], [0.08, 0.066, 0.05])
    hands.build()
    # 끝이 꺾인 마법사 모자
    hat = Clay(lilac, 0.03)
    hat.egg((0.03, 0, 0.925), (0.31, 0.31, 0.032), rot=(0, 7, 0))
    hat.limb([(0.035, 0, 0.94), (0.06, 0, 1.08), (0.13, 0, 1.2), (0.26, -0.02, 1.2), (0.32, -0.03, 1.11)], [0.19, 0.135, 0.085, 0.052, 0.034])
    hat.build()
    ring((0.045, 0, 0.99), 0.172, 0.022, "#ffd35c", rot=(0, 9, 0), seg=30, sides=8)
    ball((0.33, -0.03, 1.065), (0.042,) * 3, "#ffd35c", gloss=True, seg=14)
    neck_at(0.34, 0.375, 0.355)


def cactus():
    """칭찬을 들어야 꽃이 피는 선인장. 수줍어서 눈길을 피한다."""
    green, light = "#79c48b", "#e9ffe2"
    Skin((0, 0, 0.145), (0.27, 0.27, 0.145), cone(0.78, 1.0, 12)).build("#ee9a74", 30)
    Skin((0, 0, 0.275), (0.31, 0.31, 0.05), puffy(3)).build("#f7b08e", 34)
    ball((0, 0, 0.315), (0.26, 0.26, 0.02), "#a87a5c", seg=24)
    body = Clay(green, 0.05)
    body.limb([(0, 0, 0.36), (0, 0, 0.62), (0, 0, 0.88)], [0.215, 0.245, 0.225])
    body.limb([(-0.18, 0, 0.6), (-0.4, 0, 0.6), (-0.43, 0, 0.72), (-0.43, 0, 0.86)], [0.075, 0.08, 0.082, 0.078], blend=0.04)
    body.limb([(0.18, 0, 0.5), (0.37, 0, 0.5), (0.41, 0, 0.6), (0.41, 0, 0.7)], [0.07, 0.072, 0.074, 0.07], blend=0.04)

    def ribs(p):
        a = np.arctan2(p[:, 1], p[:, 0])
        near = np.hypot(p[:, 0], p[:, 1]) < 0.3
        front = np.exp(-((np.abs(np.arctan2(p[:, 0], -p[:, 1])) / 0.95) ** 4))
        return 0.017 * np.cos(a * 11 + math.pi / 2) * near * (1 - front)

    body.bump(ribs)
    body.build()
    front = body.face((0, 0, 0.64))
    for x, z in ((-0.12, 0.27), (0.0, 0.31), (0.12, 0.27), (-0.06, 0.2), (0.07, 0.2), (-0.17, 0.17), (0.18, 0.16), (-0.1, -0.2), (0.1, -0.2), (0, -0.16), (-0.43, 0.12), (-0.42, 0.2), (-0.44, 0.04), (0.41, 0.04), (0.42, -0.04)):
        stroke(front, [(x - 0.016, z + 0.014), (x, z), (x + 0.016, z + 0.014)], 0.005, light, 0.002, gloss=False)
    # 옆으로 피하는 눈길
    felt(front, 0.088, 0.045, 0.024)
    brow(front, 0.095, 0.108, 0.028, -16, 0.008, "#3f6d50")
    lips(front, -0.028, 0.034, "wavy", ink="#3f6d50", line=0.17, x=0.012)
    blush(front, 0.15, -0.02, 0.05, "#ff8f8a", "hatch")
    # 머리에 핀 큰 꽃
    flower = Clay("#ff9cc4", 0.02)
    for i in range(6):
        a = i / 6 * math.tau
        flower.limb([(0.05 + math.cos(a) * 0.03, -0.05 + math.sin(a) * 0.025, 1.1 + math.sin(a) * 0.015), (0.05 + math.cos(a) * 0.145, -0.05 + math.sin(a) * 0.11, 1.13 + math.sin(a) * 0.08)], [0.042, 0.064], flat=(1, 0.8, 0.8))
    flower.build()
    ball((0.05, -0.075, 1.135), (0.056, 0.05, 0.05), "#ffe27a", seg=14)
    neck_at(0.5, 0.245, 0.24)


def dino():
    """크앙 하고 울지만 "꺄앙"으로 들리는 아기 공룡. 알껍데기를 아직 쓰고 있다."""
    mint, belly, spike = "#6fcbb4", "#fff3c9", "#ff9d7d"
    body = Clay(mint, 0.07)
    body.egg((0, 0.03, 0.34), (0.23, 0.22, 0.26), taper=-0.2).egg((0, -0.04, 0.76), (0.24, 0.235, 0.21))
    body.egg((0, -0.19, 0.69), (0.19, 0.17, 0.125)).egg((0, -0.075, 0.33), (0.165, 0.16, 0.215), belly, blend=0.01)
    # 튼튼한 다리와 굵은 꼬리
    for side in (-1, 1):
        body.limb([(side * 0.15, 0.03, 0.22), (side * 0.18, -0.02, 0.08)], [0.115, 0.085], blend=0.04)
        body.egg((side * 0.185, -0.09, 0.045), (0.095, 0.13, 0.05), blend=0.03)
        for toe in (-0.055, 0, 0.055):
            body.egg((side * 0.185 + toe, -0.21, 0.035), (0.022, 0.024, 0.024), "#fff7e6", blend=0.006)
        # 번쩍 든 짧은 팔
        body.limb([(side * 0.19, -0.08, 0.46), (side * 0.3, -0.17, 0.5), (side * 0.32, -0.19, 0.585)], [0.052, 0.048, 0.044], blend=0.03)
    body.limb([(0.02, 0.15, 0.2), (0.16, 0.36, 0.13), (0.36, 0.44, 0.13), (0.52, 0.4, 0.22)], [0.17, 0.125, 0.08, 0.03], blend=0.06)
    body.build()
    plates = Clay(spike, 0.01)
    for x, y, z, r in ((0, 0.2, 0.85, 0.075), (0, 0.235, 0.7, 0.07), (0.0, 0.25, 0.54, 0.08), (0.02, 0.285, 0.38, 0.078), (0.12, 0.385, 0.27, 0.062), (0.26, 0.45, 0.225, 0.05)):
        plates.egg((x, y, z), (0.032, r, r))
    plates.build()
    head = body.face((0, 0, 0.76))
    beads(head, 0.128, 0.05, 0.03, shine=0.2)
    blush(head, 0.178, -0.015, 0.032, "#ff9d7d")
    lips(head, -0.075, 0.105, "roar")
    for side in (-1, 1):
        patch(head, side * 0.04, 0.028, 0.009, 0.012, "#3f9482", lift=0.002, seg=10, rings=2, gloss=True)
    for i in range(3):
        stroke(body.face((0, 0, 0.33)), [(x, 0.07 - i * 0.09 - 0.012 * (1 - (x / 0.1) ** 2)) for x in (-0.1, -0.05, 0, 0.05, 0.1)], 0.007, "#eedca0", 0.001, gloss=False)
    # 머리에 쓴 알껍데기
    shell = Clay("#fffaf0", 0.01, 0.022)
    shell.egg((0, 0.0, 0.89), (0.215, 0.215, 0.18))

    def crack(p):
        a = np.arctan2(p[:, 1], p[:, 0])
        saw = np.abs(((a / math.tau * 9) % 1) * 2 - 1)
        return (p[:, 2] - (0.885 + 0.075 * saw)) * 0.75

    shell.shape(crack, (-0.3, -0.3, 0.9), (0.3, 0.3, 0.9), carve=False)
    lumps = shell._lumps
    egg_part = lumps[0][0]
    shell._lumps = [(lambda p: np.maximum(egg_part(p), -crack(p)), "#fffaf0", 0.01, False)]
    shell._low, shell._high = np.array([-0.24, -0.24, 0.84]), np.array([0.24, 0.24, 1.09])
    shell.build()
    top = shell.face((0, 0, 0.97))
    for x, z, r in ((-0.09, 0.02, 0.028), (0.07, 0.05, 0.034), (0.02, -0.02, 0.018)):
        patch(top, x, z, r, r, "#a9dfc9", lift=0.003, seg=14, rings=2)
    neck_at(0.55, 0.19, 0.18, 0.0, head=(0, 0))


def robot():
    """포옹을 배우는 로봇. 두 팔을 벌리고 기다린다. 진행률 98%."""
    body, trim, light, dark = "#a9c8ea", "#ff9f8a", "#9dfbe9", "#4b5578"
    box((0, 0.0, 0.34), (0.46, 0.36, 0.36), body, 0.07, seg=4)
    # 배의 화면: 심장과 98% 막대
    box((0, -0.175, 0.35), (0.35, 0.03, 0.25), "#f4f9ff", 0.014, gloss=True, seg=3)
    prism(heart_outline(0.058), 0.025, "#ff7f95", pos=(0, -0.195, 0.395), bevel=0.009, gloss=True)
    box((0, -0.195, 0.28), (0.27, 0.02, 0.045), "#c9d6ea", 0.009, seg=3)
    box((-0.006, -0.203, 0.28), (0.25, 0.02, 0.032), "#6fd9a8", 0.009, gloss=True, seg=3)
    # 네모난 머리
    box((0, 0.0, 0.79), (0.66, 0.44, 0.42), body, 0.075, seg=5)
    box((0, -0.205, 0.79), (0.53, 0.05, 0.29), dark, 0.024, gloss=True, seg=4)
    for side in (-1, 1):
        lib._eyes.append(Vector((side * 0.125, -0.25, 0.81)))
        box((side * 0.125, -0.232, 0.81), (0.062, 0.02, 0.105), light, 0.009, gloss=True, seg=3)
        box((side * 0.2, -0.232, 0.715), (0.06, 0.018, 0.022), "#ff9fb8", 0.008, gloss=True, seg=2)
        cyl((side * 0.35, 0, 0.79), 0.085, 0.07, trim, rot=(0, 90, 0), bevel=0.02, seg=24)
        cyl((side * 0.4, 0, 0.79), 0.035, 0.06, "#ffd9cf", rot=(0, 90, 0), bevel=0.012, seg=18)
        # 주름관 팔과 집게손
        points = smooth([(side * 0.23, 0, 0.43), (side * 0.36, -0.06, 0.4), (side * 0.47, -0.14, 0.47), (side * 0.52, -0.18, 0.56)], 4)
        tube(points, 0.036, "#8594b8", sides=12)
        for p in points[1:-1:2]:
            ball(tuple(p), (0.047,) * 3, "#a9b6d3", seg=12)
        ball((side * 0.525, -0.185, 0.59), (0.062,) * 3, trim, seg=18)
        for bend in (-1, 1):
            tube(smooth([(side * 0.525 + bend * 0.03, -0.19, 0.62), (side * 0.525 + bend * 0.075, -0.19, 0.67), (side * 0.525 + bend * 0.045, -0.19, 0.73)]), 0.022, trim, sides=10)
        cyl((side * 0.125, 0.0, 0.14), 0.05, 0.1, "#8594b8", seg=16)
        box((side * 0.13, -0.03, 0.055), (0.19, 0.28, 0.11), trim, 0.045, seg=4)
    tube([(-0.05, -0.234, 0.735), (0.05, -0.234, 0.735)], 0.009, light, gloss=True, sides=8)
    for side in (-1, 1):
        tube([(side * 0.05, -0.234, 0.735), (side * 0.05, -0.234, 0.752)], 0.009, light, gloss=True, sides=8)
    # 용수철 안테나
    tube([(math.cos(t) * 0.028, math.sin(t) * 0.028, 1.0 + t * 0.0055) for t in (i * 0.5 for i in range(38))], 0.008, "#8594b8", sides=6)
    prism(heart_outline(0.062), 0.05, "#ffd35c", pos=(0, 0, 1.165), bevel=0.018, gloss=True)
    neck_at(0.55, 0.24, 0.19)


def dragon():
    """보물 위에 엎드려 매일 크레딧을 세는 꼬마 용"""
    red, pale, gold, wing = "#ee7f84", "#f7aaa4", "#ffcf52", "#ffc08a"
    # 크레딧 더미
    heap = Clay("#f2b83c", 0.05, 0.035)
    heap.egg((0, 0.03, 0.02), (0.47, 0.4, 0.2)).egg((0, 0, -0.2), (0.7, 0.7, 0.2), carve=True, blend=0.01)
    heap._low[2] = -0.03
    heap.build(gloss=True)
    for i, way in enumerate(scatter(64)):
        if way[2] < 0.02:
            continue
        x, y, z = way[0] * 0.5, 0.03 + way[1] * 0.42, 0.03 + way[2] * 0.19
        cyl((x, y, z), 0.085, 0.026, (gold, "#ffe59a", "#e3e8f4", "#ffc23a")[i % 4], rot=(-38 * way[1] + (i % 3 - 1) * 12, 38 * way[0] + (i % 2) * 10, 0), bevel=0.008, gloss=True, seg=16)
    body = Clay(red, 0.06, 0.028)
    body.egg((0.05, 0.12, 0.36), (0.27, 0.25, 0.2)).egg((0, -0.1, 0.6), (0.25, 0.225, 0.2))
    body.egg((0, -0.27, 0.54), (0.155, 0.12, 0.095), pale, blend=0.04)
    for side in (-1, 1):
        body.egg((side * 0.05, -0.355, 0.58), (0.038, 0.035, 0.03), pale, blend=0.02)
        body.limb([(side * 0.18, -0.02, 0.32), (side * 0.24, -0.24, 0.27)], [0.08, 0.07], blend=0.04)
        body.limb([(side * 0.21, -0.03, 0.66), (side * 0.33, 0.02, 0.7), (side * 0.39, 0.04, 0.77)], [0.055, 0.048, 0.026], pale, 0.03, flat=(1, 0.7, 1))
    body.limb([(0.18, 0.24, 0.3), (0.42, 0.24, 0.24), (0.53, 0.02, 0.22), (0.47, -0.18, 0.25)], [0.13, 0.09, 0.062, 0.036], blend=0.05)
    body.build()
    head = body.face((0, 0, 0.6))
    beads(head, 0.128, 0.04, 0.033, shine=0.2, wide=0.85)
    for side in (-1, 1):
        patch(head, side * 0.05, -0.018, 0.011, 0.014, "#c25f68", lift=0.002, seg=10, rings=2)
    lips(head, -0.09, 0.085, "smile", ink="#8a3646", line=0.085)
    for side in (-1, 1):
        fang(head, side * 0.055, -0.088, 0.02)
    blush(head, 0.185, -0.03, 0.036, "#ff5f70")
    # 뿔, 등의 가시, 날개
    horns = Clay("#fff0c9", 0.02)
    for side in (-1, 1):
        horns.limb([(side * 0.12, -0.04, 0.77), (side * 0.175, 0.01, 0.87), (side * 0.155, 0.02, 0.97)], [0.05, 0.038, 0.024])
    horns.build()
    for y, z, r in ((0.04, 0.785, 0.055), (0.13, 0.67, 0.05), (0.23, 0.57, 0.055), (0.34, 0.46, 0.045)):
        Skin((0.02, y, z), (0.03, r, r * 1.3), drop(0.6), (-30, 0, 0)).build(gold, 12)
    for side in (-1, 1):
        shape = [(0.0, -0.05), (0.03, 0.14), (0.13, 0.3), (0.29, 0.36), (0.46, 0.31), (0.41, 0.22), (0.43, 0.12), (0.32, 0.1), (0.28, 0.0), (0.17, 0.02), (0.1, -0.06)]
        place, turn = (side * 0.12, 0.22, 0.5), (0, side * -6, side * 14)
        prism([(p.x * side, p.y) for p in smooth([(x, z, 0) for x, z in shape], 3)][::side], 0.05, wing, pos=place, rot=turn, bevel=0.022)
        # 날개의 뼈대
        for x, z in ((0.43, 0.29), (0.4, 0.13), (0.25, 0.03)):
            points = [Vector(place) + Euler([math.radians(v) for v in turn]).to_matrix() @ Vector((side * x * t, -0.026, 0.02 + (z - 0.02) * t + 0.06 * math.sin(t * math.pi))) for t in (0.1, 0.3, 0.5, 0.7, 0.92)]
            tube(points, 0.016, "#ee7f84", sides=8, taper=lambda t: 1.1 - 0.6 * t)
    # 꼭 안은 큰 크레딧
    cyl((0.0, -0.335, 0.33), 0.15, 0.045, gold, rot=(76, 0, 0), bevel=0.014, gloss=True, seg=32)
    ring((0.0, -0.358, 0.336), 0.118, 0.011, "#fff0b8", rot=(76, 0, 0), gloss=True, seg=28, sides=6)
    prism(star_outline(0.075, 0.042), 0.03, "#fff6d0", pos=(0.0, -0.36, 0.338), rot=(-14, 0, 0), bevel=0.01, gloss=True)
    neck_at(0.44, 0.22, 0.2, -0.02, head=(0, -0.1))


def alien():
    """사격 기계를 우주선인 줄 알고 탄 외계인. 아직도 출발을 기다린다."""
    green, suit = "#a5e08f", "#8f9ff0"
    Skin((0, 0, 0.13), (0.52, 0.5, 0.1), puffy(2.0)).build("#c3cbf5", 40, True)
    ring((0, 0, 0.12), 0.485, 0.034, "#8f9be0", scale=(1, 0.96, 1), seg=40, sides=10, gloss=True)
    for i in range(10):
        a = i / 10 * math.tau + math.pi / 2
        ball((math.cos(a) * 0.4, math.sin(a) * 0.385, 0.185), (0.036, 0.036, 0.028), ("#ffe27a", "#ff9fc4", "#9fe8ff")[i % 3], gloss=True, seg=12)
    ring((0, 0, 0.225), 0.235, 0.032, "#8f9be0", seg=32, sides=10, gloss=True)
    body = Clay(green, 0.05)
    body.egg((0, 0, 0.33), (0.12, 0.11, 0.17), suit).egg((0, -0.01, 0.8), (0.31, 0.275, 0.235)).egg((0, -0.04, 0.6), (0.15, 0.14, 0.13))
    body.limb([(0, 0, 0.44), (0, 0, 0.54)], 0.055, blend=0.03)
    body.limb([(-0.09, -0.02, 0.4), (-0.21, -0.08, 0.35), (-0.25, -0.13, 0.27)], [0.04, 0.034, 0.036], blend=0.02)
    # 인사하는 손
    body.limb([(0.09, -0.02, 0.4), (0.27, -0.05, 0.38), (0.36, -0.08, 0.5)], [0.04, 0.034, 0.036], blend=0.02)
    for dx in (-0.055, 0.0, 0.055):
        body.limb([(0.36, -0.08, 0.5), (0.365 + dx, -0.085, 0.585 - abs(dx) * 0.3)], [0.028, 0.027], blend=0.01)
    body.limb([(0, 0, 1.0), (0.02, 0, 1.1), (0.09, 0, 1.15)], [0.028, 0.021, 0.02], blend=0.02)
    body.egg((0.11, 0, 1.155), (0.05, 0.05, 0.05), "#ffe27a", blend=0.01)
    body.build()
    head = body.face((0, 0, 0.75))
    for side in (-1, 1):
        lib._eyes.append(Vector(head.on(side * 0.125, 0.0, 0.02)))
        # 빛이 비치지 않는 커다란 까만 눈
        patch(head, side * 0.128, 0.005, 0.068, 0.11, "#2f2940", lift=0.02, turn=side * -26, seg=26, rings=4, gloss=True,
              outline=lambda a: (math.cos(a) * (1 - 0.16 * math.sin(a)), math.sin(a)))
    lips(head, -0.15, 0.032, "smile", ink="#4f7a45", line=0.2)
    blush(head, 0.2, -0.105, 0.032, "#ff9fb0")
    for side in (-1, 1):
        stroke(head, [(side * 0.012, -0.095), (side * 0.013, -0.088)], 0.006, "#6fa95e", 0.0)
    prism(star_outline(0.05, 0.027), 0.025, "#ffd35c", pos=(0, -0.118, 0.37), bevel=0.008, gloss=True)
    neck_at(0.47, 0.085, 0.085, 0.0, head=(0, -0.01))


# ---------------------------------------------------------------- 윷놀이: 윷판과 옛이야기 친구들
def pig():
    """도. 공처럼 동그란 돼지. 한 칸이라도 자신 있게 걷는다."""
    pink, deep, dark = "#ffb9c6", "#ff93a8", "#8a4a5a"
    turn = -20
    a = math.radians(turn)
    at = lambda ahead, side, z: (math.sin(a) * ahead + math.cos(a) * side, 0.03 - math.cos(a) * ahead + math.sin(a) * side, z)
    body = Clay(pink, 0.06, 0.028)
    body.egg(at(0, 0, 0.45), (0.38, 0.4, 0.35), rot=(0, 0, turn))
    # 한 발을 내딛는 짧은 다리
    for ahead, side, step, lift in ((0.17, -0.2, 0.0, 0.0), (0.17, 0.2, 0.1, 0.05), (-0.2, -0.2, -0.05, 0.0), (-0.2, 0.2, 0.0, 0.0)):
        body.limb([at(ahead, side, 0.22), at(ahead + step, side * 1.04, 0.075 + lift)], [0.1, 0.076], blend=0.04)
        body.egg(at(ahead + step + 0.01, side * 1.04, 0.04 + lift), (0.076, 0.076, 0.042), deep, blend=0.01)
    body.egg(at(0.4, 0, 0.44), (0.125, 0.07, 0.092), deep, rot=(0, 0, turn), blend=0.03)
    for side in (-1, 1):
        body.limb([at(0.1, side * 0.2, 0.72), at(0.2, side * 0.27, 0.8), at(0.29, side * 0.27, 0.72)], [0.075, 0.072, 0.034], blend=0.03)
    body.build()
    head = body.face(at(0, 0, 0.45), yaw=turn)
    felt(head, 0.155, 0.09, 0.024, dark)
    for side in (-1, 1):
        patch(head, side * 0.043, 0.0, 0.017, 0.03, dark, lift=0.002, seg=12, rings=2)
    brow(head, 0.16, 0.155, 0.032, 10, 0.009, deep, bend=0.25)
    lips(head, -0.135, 0.06, "smile", ink=dark, line=0.13)
    blush(head, 0.235, 0.0, 0.044, "#ff8fa8")
    # 돌돌 말린 꼬리
    tube([at(-0.4 - i * 0.01, 0.045 * math.sin(i * 0.72), 0.52 + 0.045 * math.cos(i * 0.72)) for i in range(15)], 0.021, deep, sides=8)
    neck_at(0.23, 0.31, 0.31, 0.03, head=at(0.02, 0, 0)[:2])


def sapsal():
    """개. 털이 눈을 덮어 앞이 보이지 않는 삽살개"""
    fur, light, under = "#e3cda6", "#f6e8cb", "#cdb48c"
    body = Clay(fur, 0.045)
    body.egg((0, 0.06, 0.3), (0.29, 0.28, 0.29), under).egg((0, -0.03, 0.68), (0.29, 0.27, 0.23), under)
    # 몸을 덮은 긴 털
    for i in range(15):
        a = i / 15 * math.tau + 0.2
        dx, dy = math.cos(a), math.sin(a)
        body.limb([(dx * 0.16, 0.05 + dy * 0.15, 0.5), (dx * 0.31, 0.05 + dy * 0.29, 0.33), (dx * 0.385, 0.05 + dy * 0.36, 0.05 + 0.03 * (i % 2))], [0.08, 0.09, 0.036], (fur, light)[i % 2], 0.02)
    # 양옆으로 늘어진 귀
    for side in (-1, 1):
        for k, (dx, y, low) in enumerate(((0.0, -0.05, 0.42), (0.045, 0.03, 0.46), (-0.02, 0.1, 0.45))):
            body.limb([(side * 0.18, y, 0.84), (side * (0.33 + dx), y, 0.68), (side * (0.35 + dx), y - 0.02, low)], [0.07, 0.085, 0.036], (light, fur, light)[k], 0.02)
        # 입가의 털
        body.limb([(side * 0.05, -0.28, 0.62), (side * 0.13, -0.33, 0.55), (side * 0.15, -0.31, 0.43)], [0.07, 0.075, 0.034], light, 0.02)
        for toe in (0.0, 0.09):
            body.egg((side * (0.09 + toe), -0.32, 0.04), (0.058, 0.07, 0.042), light, blend=0.015)
    body.limb([(0, -0.28, 0.5), (0, -0.31, 0.4)], [0.07, 0.034], light, 0.02)
    # 눈을 덮은 앞머리
    for i, x in enumerate((-0.24, -0.15, -0.06, 0.04, 0.13, 0.22)):
        depth = math.sqrt(max(0.0, 1 - (x / 0.33) ** 2))
        body.limb([(x * 0.25, -0.02, 0.905), (x * 0.95, -0.2 * depth - 0.03, 0.85), (x * 1.18, -0.29 * depth - 0.025, 0.67 + 0.02 * (i % 2))], [0.07, 0.078, 0.036], (light, fur)[i % 2], 0.016)
    for lean_to, h in ((-0.075, 0.99), (0.0, 1.03), (0.08, 0.995)):
        body.limb([(0, 0.0, 0.9), (lean_to, 0.0, h)], [0.05, 0.024], light, 0.02)
    body.build()
    head = body.face((0, 0, 0.66))
    for side in (-1, 1):
        lib._eyes.append(Vector(head.on(side * 0.12, 0.05, 0.02)))
    x, y, z = head.on(0, -0.045)
    ball((0, y - 0.012, z), (0.062, 0.05, 0.046), "#4b3a3a", gloss=True, seg=20)
    ball((-0.018, y - 0.055, z + 0.02), (0.014, 0.006, 0.008), "#ffffff", gloss=True, seg=8)
    x, y, z = head.on(0.0, -0.13)
    tongue = Clay("#ff8fa3", 0.02, 0.018)
    tongue.limb([(0.0, y + 0.01, z + 0.02), (0.0, y - 0.03, z - 0.025), (0.0, y - 0.03, z - 0.075)], [0.035, 0.036, 0.034], flat=(1, 0.55, 1))
    tongue.build()
    neck_at(0.45, 0.31, 0.29, 0.02, head=(0, 0))


def sheep():
    """걸. 칸을 세다가 선 채로 잠든 까만 얼굴의 양"""
    wool, skin, soft_ink = "#fff8ec", "#6f6070", "#f6e6d8"
    at = rump(46)
    cloud = Clay(wool, 0.035)
    middle = np.array(at(0.2, 0, 0.5))
    cloud.egg(tuple(middle), (0.3, 0.3, 0.27))
    for way in scatter(30):
        side, back = way[0], way[1]
        spot = at(0.2 + back * 0.34, side * 0.26, 0.5 + way[2] * 0.245)
        cloud.egg(spot, 0.115)
    cloud.build()
    legs = Clay(skin, 0.04)
    for side in (-1, 1):
        for back in (0.02, 0.4):
            legs.limb([at(back, side * 0.13, 0.32), at(back, side * 0.13, 0.05)], [0.062, 0.056])
            legs.egg(at(back - 0.02, side * 0.13, 0.035), (0.066, 0.07, 0.035), "#564857", blend=0.01)
    legs.build()
    hx, hy, _ = at(-0.24, 0, 0)
    head = Clay(skin, 0.05)
    head.egg((hx, hy, 0.68), (0.18, 0.165, 0.2)).egg((hx, hy - 0.1, 0.59), (0.115, 0.11, 0.095))
    for side in (-1, 1):
        head.limb([(hx + side * 0.13, hy + 0.03, 0.75), (hx + side * 0.27, hy + 0.02, 0.72), (hx + side * 0.35, hy + 0.0, 0.64)], [0.045, 0.058, 0.03], blend=0.02, flat=(1, 0.65, 1))
    head.build()
    face_of = head.face((hx, 0, 0.68))
    shut(face_of, 0.088, 0.0, 0.042, "down", soft_ink, 0.18)
    lips(face_of, -0.13, 0.036, "y", ink=soft_ink, line=0.17)
    blush(face_of, 0.12, -0.06, 0.026, "#e08a96")
    # 뭉게뭉게 솟은 머리털
    top = Clay(wool, 0.03)
    for x, y, z, r in ((0, 0, 0.9, 0.12), (-0.11, 0.01, 0.86, 0.09), (0.11, 0.01, 0.86, 0.09), (-0.055, -0.1, 0.855, 0.075), (0.055, -0.1, 0.855, 0.075), (0, 0.09, 0.86, 0.1), (0.02, -0.01, 0.98, 0.08)):
        top.egg((hx + x, hy + y, z), r)
    top.build()
    neck_at(0.52, 0.17, 0.16, hy + 0.06, hx + 0.03, head=(hx, hy))


def calf():
    """윷. 크게 웃을수록 방울이 딸랑거리는 누렁송아지. 혀로 코를 핥는다."""
    gold, cream, brown, dark = "#f0b56a", "#fff3dc", "#9c7259", "#5d4038"
    at = rump(-50)
    body = Clay(gold, 0.06)
    body.limb([at(-0.02, 0, 0.42), at(0.22, 0, 0.42), at(0.42, 0, 0.44)], [0.19, 0.19, 0.185])
    body.egg(at(0.2, 0, 0.28), (0.17, 0.17, 0.1), cream, blend=0.04)
    for side in (-1, 1):
        for back in (-0.03, 0.45):
            body.limb([at(back, side * 0.12, 0.34), at(back, side * 0.125, 0.2), at(back - 0.01, side * 0.12, 0.08)], [0.085, 0.056, 0.062], blend=0.04)
            body.egg(at(back - 0.02, side * 0.12, 0.045), (0.075, 0.08, 0.048), brown, blend=0.01)
    hx, hy, _ = at(-0.22, 0, 0)
    body.egg((hx, hy, 0.74), (0.235, 0.215, 0.215)).egg((hx, hy - 0.16, 0.63), (0.2, 0.14, 0.115), cream, blend=0.03)
    for side in (-1, 1):
        body.limb([(hx + side * 0.18, hy + 0.04, 0.83), (hx + side * 0.35, hy + 0.03, 0.82), (hx + side * 0.43, hy + 0.01, 0.74)], [0.05, 0.07, 0.032], blend=0.03, flat=(1, 0.6, 1))
        body.limb([(hx + side * 0.1, hy + 0.03, 0.93), (hx + side * 0.125, hy + 0.03, 1.0)], [0.042, 0.032], "#fff3cf", 0.012)
    body.limb([at(0.58, 0, 0.5), at(0.68, 0, 0.42), at(0.7, 0, 0.26)], [0.034, 0.024, 0.024], blend=0.02)
    body.egg(at(0.7, 0, 0.21), (0.046, 0.046, 0.065), brown, blend=0.01)
    body.build()
    flank = body.face(at(0.2, 0, 0.44), yaw=40)
    for x, z, w, h in ((0.05, 0.08, 0.085, 0.07), (-0.13, -0.02, 0.055, 0.065), (0.2, -0.04, 0.05, 0.045)):
        patch(flank, x, z, w, h, brown, lift=0.004, seg=22, rings=3)
    head = body.face((hx, 0, 0.74), yaw=6)
    patch(head, 0.0, 0.1, 0.05, 0.085, cream, lift=0.005, seg=22, rings=3)
    shut(head, 0.125, 0.035, 0.05, "up", dark, 0.19)
    for side in (-1, 1):
        patch(head, side * 0.075, -0.075, 0.02, 0.028, "#c98f78", lift=0.002, seg=14, rings=2)
    lips(head, -0.155, 0.075, "smile", ink=dark, line=0.1)
    x, y, z = head.on(0.055, -0.155)
    tongue = Clay("#ff8fa3", 0.02, 0.018)
    tongue.limb([(x - 0.01, y + 0.015, z), (x + 0.015, y - 0.03, z + 0.005), (x + 0.03, y - 0.03, z + 0.055)], [0.034, 0.036, 0.03], flat=(1, 0.7, 1))
    tongue.build()
    for dx, lean_to in ((-0.045, -25), (0.0, 0), (0.045, 25)):
        ball((hx + dx, hy - 0.09, 0.945 - abs(dx) * 0.3), (0.04, 0.05, 0.05), brown, rot=(25, lean_to, 0), seg=14)
    # 큰 방울
    ring((hx - 0.03, hy + 0.09, 0.5), 0.165, 0.026, "#e8667c", rot=(16, 0, 0), sides=10)
    ball((hx, hy - 0.1, 0.42), (0.085,) * 3, "#ffc93f", gloss=True, seg=20)
    ring((hx, hy - 0.1, 0.415), 0.085, 0.01, "#e0a020", gloss=True, seg=24, sides=6)
    ball((hx, hy - 0.178, 0.39), (0.018, 0.014, 0.022), "#8a5f16", gloss=True, seg=10)
    neck_at(0.52, 0.16, 0.16, hy + 0.08, hx, head=(hx, hy + 0.02))


def pony():
    """모. 다섯 칸을 한숨에 내달리는 조랑말"""
    coat, mane, cream, dark = "#c9936a", "#7a5348", "#fff1dc", "#4f3630"
    at = rump(56)
    body = Clay(coat, 0.06)
    body.limb([at(-0.02, 0, 0.56), at(0.22, 0, 0.5), at(0.42, 0, 0.47)], [0.165, 0.155, 0.165])
    # 앞다리는 모으고 뒷다리는 힘껏 뻗는다.
    for side, reach in ((-1, 0.0), (1, 0.07)):
        body.limb([at(-0.05, side * 0.09, 0.48), at(-0.24 - reach, side * 0.1, 0.4 + reach * 0.5), at(-0.27 - reach, side * 0.1, 0.24 + reach)], [0.08, 0.052, 0.048], blend=0.04)
        body.egg(at(-0.27 - reach, side * 0.1, 0.2 + reach), (0.056, 0.056, 0.045), mane, blend=0.01)
        body.limb([at(0.45, side * 0.09, 0.42), at(0.6 + reach, side * 0.1, 0.27), at(0.76 + reach, side * 0.1, 0.13 - reach * 0.6)], [0.09, 0.054, 0.048], blend=0.04)
        body.egg(at(0.79 + reach, side * 0.1, 0.09 - reach * 0.6), (0.056, 0.056, 0.05), mane, blend=0.01)
    hx, hy, _ = at(-0.27, 0, 0)
    body.limb([at(-0.05, 0, 0.62), at(-0.17, 0, 0.76), at(-0.25, 0, 0.88)], [0.14, 0.115, 0.13])
    body.egg((hx, hy, 0.93), (0.165, 0.155, 0.155))
    turn = math.radians(-18)
    ahead = lambda far, z: (hx + math.sin(turn) * far, hy - math.cos(turn) * far, z)
    body.limb([ahead(0.09, 0.88), ahead(0.29, 0.79)], [0.125, 0.105], cream, 0.05)
    for side in (-1, 1):
        body.limb([(hx + side * 0.09, hy + 0.04, 1.05), (hx + side * 0.115, hy + 0.05, 1.16)], [0.044, 0.026], blend=0.02, flat=(1, 0.7, 1))
    body.build()
    head = body.face((hx, hy, 0.93), yaw=-18)
    beads(head, 0.105, 0.012, 0.033, shine=0.2, wide=0.88)
    snout = body.face((hx, hy, 0.79), yaw=-18)
    for side in (-1, 1):
        patch(snout, side * 0.045, 0.03, 0.014, 0.02, "#c99a80", lift=0.002, seg=12, rings=2)
    lips(snout, -0.03, 0.055, "laugh")
    # 바람에 날리는 갈기와 꼬리
    hair = Clay(mane, 0.03)
    for i in range(6):
        t = i / 5
        x, y, z = at(-0.24 + 0.2 * t, 0, 1.1 - 0.42 * t)
        hair.limb([(x, y, z), at(-0.12 + 0.2 * t, 0.02, 1.13 - 0.4 * t), at(0.02 + 0.2 * t, 0.03, 1.09 - 0.42 * t)], [0.065, 0.06, 0.024])
    hair.limb([(hx, hy, 1.08), (hx - 0.02, hy - 0.11, 1.08), (hx - 0.05, hy - 0.17, 1.0)], [0.06, 0.055, 0.026])
    hair.limb([at(0.55, 0, 0.55), at(0.74, 0, 0.62), at(0.9, 0, 0.56), at(1.02, 0, 0.6)], [0.05, 0.075, 0.065, 0.024])
    hair.build()
    # 발굽 뒤에 이는 먼지
    for x, y, z, r in ((0.0, 0, 0.0, 0.075), (0.08, 0.03, -0.01, 0.055), (0.03, -0.04, 0.05, 0.05)):
        bx, by, _ = at(0.95, 0, 0)
        ball((bx + x, by + y, 0.09 + z), (r,) * 3, "#fff4e4", seg=14)
    neck_at(0.72, 0.135, 0.135, hy + 0.09, hx + 0.07, head=(hx, hy))


def tiger():
    """갓을 쓴 민화 속 호랑이. 두 눈이 저마다 다른 곳을 본다."""
    orange, white, dark = "#f7a94f", "#fff8ea", "#4f4450"
    body = Clay(orange, 0.06)
    body.egg((0.04, 0.08, 0.3), (0.24, 0.24, 0.29), taper=-0.18).egg((0, -0.04, 0.72), (0.285, 0.25, 0.22))
    body.egg((0, -0.08, 0.38), (0.15, 0.15, 0.2), white, blend=0.02)
    for side in (-1, 1):
        # 곧게 세운 앞다리
        body.limb([(side * 0.12, -0.08, 0.42), (side * 0.13, -0.17, 0.2), (side * 0.13, -0.19, 0.07)], [0.09, 0.07, 0.072], blend=0.03)
        body.egg((side * 0.13, -0.23, 0.05), (0.085, 0.1, 0.052), white, blend=0.02)
        body.egg((side * 0.24 + 0.02, 0.06, 0.13), (0.12, 0.17, 0.13), blend=0.05)
        body.egg((side * 0.25, 0.0, 0.88), (0.075, 0.05, 0.075), blend=0.02).egg((side * 0.25, -0.035, 0.88), (0.042, 0.03, 0.042), white, blend=0.01)
        body.egg((side * 0.095, -0.24, 0.63), (0.11, 0.08, 0.08), white, blend=0.03)
    body.limb([(0.18, 0.24, 0.12), (0.44, 0.26, 0.14), (0.5, 0.22, 0.4), (0.4, 0.2, 0.6), (0.5, 0.18, 0.76)], [0.065, 0.062, 0.058, 0.056, 0.05], blend=0.03)
    body.egg((0.515, 0.175, 0.79), (0.058, 0.055, 0.062), dark, blend=0.01)
    body.build()
    head = body.face((0, 0, 0.72))
    goggle(head, -0.112, 0.035, 0.066, "#ffe98a", look=(0.24, 0.3), pupil=0.36, rim=dark, puff=0.2)
    goggle(head, 0.112, 0.035, 0.066, "#ffe98a", look=(0.3, -0.24), pupil=0.36, rim=dark, puff=0.2)
    nose(head, -0.045, 0.042, "#ff8b8f", "heart")
    lips(head, -0.115, 0.1, "w", ink=dark, line=0.08)
    for x in (-0.055, 0.055):
        fang(head, x, -0.15, 0.02)
    for side in (-1, 1):
        for dz, w in ((0.03, 0.05), (-0.03, 0.055), (-0.085, 0.045)):
            stroke(head, [(side * 0.27, dz), (side * (0.27 - w), dz - 0.008)], 0.0125, dark, -0.002, gloss=False)
        for i in range(3):
            patch(head, side * (0.095 + (i % 2) * 0.03), -0.075 - i * 0.02, 0.006, 0.006, dark, lift=0.002, seg=8, rings=1)
        for z in (0.17, 0.26):
            stroke(body.face((0.04, 0, 0.0)), [(side * 0.32, z), (side * 0.25, z - 0.012), (side * 0.2, z + 0.005)], 0.014, dark, -0.003, gloss=False)
    tail_side = body.face((0.45, 0, 0.4))
    for x, z in ((0.05, -0.1), (0.045, 0.02), (-0.03, 0.14), (0.0, 0.26)):
        stroke(tail_side, [(x - 0.045, z), (x, z + 0.008), (x + 0.045, z)], 0.014, dark, -0.002, gloss=False)
    # 갓
    Skin((0, -0.02, 0.945), (0.42, 0.42, 0.02), puffy(2.5)).build(dark, 44, True)
    Skin((0, -0.02, 1.045), (0.165, 0.165, 0.11), cone(1.0, 0.84, 9)).build(dark, 30, True)
    ring((0, -0.02, 0.972), 0.167, 0.014, "#e8667c", gloss=True, seg=30)
    # 입에 문 막대 사탕
    x, y, z = head.on(0.085, -0.13)
    tube([(x, y + 0.01, z), (x + 0.13, y - 0.075, z - 0.055)], 0.0095, "#ffffff", sides=8)
    ball((x + 0.165, y - 0.098, z - 0.07), (0.062,) * 3, "#ff8fb1", gloss=True, seg=18)
    ring((x + 0.165, y - 0.098, z - 0.07), 0.05, 0.016, "#fff0f5", rot=(70, 20, 0), gloss=True, seg=20, sides=6)
    neck_at(0.53, 0.2, 0.19, 0.0, head=(0, -0.02))


def phoenix():
    """오백 살 봉황. 꽁지깃을 활짝 펴고 도도하게 서 있다."""
    red, gold, orange = "#ef6a62", "#ffcf52", "#ff9a5c"
    colors = ("#a98be8", "#ff86b0", orange, gold, "#8fdca8", "#6fc6f2", "#8f9cf0")
    for i, c in enumerate(colors):
        a = math.radians(-72 + i * 24)
        reach = 0.66 + 0.06 * math.cos(a)
        tip = (math.sin(a) * reach, 0.24, 0.42 + math.cos(a) * reach)
        feather = Clay(c, 0.05)
        feather.limb([(math.sin(a) * 0.05, 0.17, 0.4), (math.sin(a) * reach * 0.6, 0.23, 0.42 + math.cos(a) * reach * 0.6), tip], [0.045, 0.06, 0.1], flat=(1, 0.55, 1))
        feather.build()
        eye_of = feather.face((tip[0], 0, tip[2]), roll=math.degrees(a))
        patch(eye_of, 0, 0, 0.062, 0.075, "#fff8e0", lift=0.008, seg=18, rings=3)
        patch(eye_of, 0, -0.008, 0.034, 0.043, colors[(i + 3) % 7], lift=0.005, seg=14, rings=2, base=0.008, floating=True)
    body = Clay(red, 0.05)
    body.egg((0, 0.03, 0.33), (0.2, 0.21, 0.21)).limb([(0, -0.02, 0.44), (0, -0.05, 0.58), (0, -0.06, 0.72)], [0.13, 0.095, 0.12])
    body.egg((0, -0.075, 0.78), (0.2, 0.185, 0.175)).egg((0, -0.095, 0.33), (0.125, 0.12, 0.15), gold, blend=0.02)
    for side in (-1, 1):
        for i, (c, z, long) in enumerate(((red, 0.42, 0.24), (orange, 0.35, 0.2), (gold, 0.29, 0.15))):
            body.limb([(side * 0.15, 0.03, z), (side * (0.2 + long * 0.7), 0.05, z + 0.02), (side * (0.2 + long), 0.06, z + 0.09)], [0.07, 0.056, 0.022], c, 0.015, flat=(1, 0.6, 1))
        body.limb([(side * 0.085, -0.02, 0.18), (side * 0.09, -0.04, 0.04)], [0.034, 0.028], gold, 0.02)
        for toe in (-1, 0, 1):
            body.limb([(side * 0.09, -0.04, 0.03), (side * 0.09 + toe * 0.055, -0.14 + abs(toe) * 0.02, 0.024)], [0.028, 0.02], gold, 0.01)
    body.build()
    head = body.face((0, 0, 0.78))
    for side in (-1, 1):
        # 눈꼬리를 길게 뺀 눈
        lib._eyes.append(Vector(head.on(side * 0.085, 0.01, 0.01)))
        patch(head, side * 0.1, 0.012, 0.046, 0.04, "#ffe0a0", lift=0.003, seg=20, rings=2)
        bead(head, side * 0.09, 0.004, 0.027, "#4a2630", shine=0.2, wide=0.86, mark=False, base=0.003)
        stroke(head, [(side * 0.112, 0.004), (side * 0.13, 0.003), (side * 0.146, 0.012)], 0.0065, "#4a2630", 0.004)
        patch(head, side * 0.128, -0.045, 0.026, 0.018, "#ffb0a0", lift=0.003, seg=14, rings=2)
    beak = Clay("#ffb52e", 0.015, 0.015)
    x, y, z = head.on(0, -0.035)
    beak.limb([(0, y + 0.02, z + 0.005), (0, y - 0.055, z - 0.005), (0, y - 0.075, z - 0.045)], [0.036, 0.024, 0.013])
    beak.build(gloss=True)
    # 구불거리는 볏
    crest = Clay(gold, 0.015)
    for lean_to, c, h in ((-0.1, orange, 0.12), (0.0, gold, 0.17), (0.1, "#ff86b0", 0.12)):
        crest.limb([(lean_to * 0.3, -0.05, 0.9), (lean_to * 0.9, -0.04, 0.9 + h), (lean_to * 1.7 + 0.02, -0.04, 0.93 + h)], [0.034, 0.03, 0.04], c)
    crest.build()
    neck_at(0.59, 0.1, 0.1, -0.04, head=(0, -0.07))


def haetae():
    """궁궐 앞을 지키다 휴가를 나온 별 해태. 무서운 표정을 지어 보지만 잘 되지 않는다."""
    night, light, gold, ink = "#7f82d8", "#e9e4ff", "#ffd35c", "#3d3a66"
    body = Clay(night, 0.05)
    body.box((0, 0.08, 0.28), (0.46, 0.44, 0.5), radius=0.18).egg((0, -0.06, 0.7), (0.32, 0.27, 0.22))
    body.box((0, -0.24, 0.6), (0.38, 0.2, 0.2), light, 0.09, blend=0.03)
    body.egg((0, -0.1, 0.35), (0.16, 0.14, 0.17), light, blend=0.02)
    for side in (-1, 1):
        body.limb([(side * 0.16, -0.08, 0.42), (side * 0.18, -0.18, 0.2), (side * 0.18, -0.2, 0.08)], [0.1, 0.085, 0.085], blend=0.03)
        for toe in (-0.05, 0.0, 0.05):
            body.egg((side * 0.18 + toe, -0.28, 0.05), (0.042, 0.055, 0.05), light, blend=0.01)
        body.egg((side * 0.25, 0.14, 0.12), (0.12, 0.17, 0.12), blend=0.05)
        body.limb([(side * 0.27, 0.0, 0.8), (side * 0.38, 0.0, 0.84)], [0.05, 0.036], blend=0.02)
    body.limb([(0, -0.1, 0.88), (0, -0.09, 1.0)], [0.055, 0.032], gold, 0.015)
    body.build()
    # 돌돌 말린 갈기
    for i in range(9):
        a = math.radians(-32 + i / 8 * 244)
        x, z = math.cos(a) * 0.36, 0.68 + math.sin(a) * 0.3
        curl = Skin((x, 0.09, z), (0.105, 0.09, 0.105)).build(gold if i % 2 else "#ff9fc4", 18)
        stroke(curl, [(math.cos(t) * r, math.sin(t) * r) for t, r in ((k * 0.62, 0.012 + k * 0.0048) for k in range(11))], 0.0105, "#fffaf0", out=0.004, sides=6)
    head = body.face((0, 0, 0.7))
    for side in (-1, 1):
        goggle(head, side * 0.125, 0.04, 0.062, "#fffdf2", look=(side * -0.14, 0.0), pupil=0.5, puff=0.2)
        # 불꽃처럼 굵은 눈썹
        stroke(head, [(p.x, p.z) for p in smooth([(side * 0.07, 0, 0.132), (side * 0.12, 0, 0.148), (side * 0.175, 0, 0.134)], 4)], 0.022, "#ff9fc4", 0.0, gloss=False, sides=8)
    nose(head, -0.03, 0.062, ink, "oval", puff=0.55)
    stroke(head, [(-0.13, -0.115), (-0.07, -0.125), (0, -0.115), (0.07, -0.125), (0.13, -0.115)], 0.0095, ink, 0.001)
    for side in (-1, 1):
        # 아래에서 솟은 송곳니
        patch(head, side * 0.085, -0.102, 0.02, 0.03, "#ffffff", lift=0.01, seg=14, rings=2, gloss=True, outline=lambda a: (math.cos(a) * (1 - 0.5 * math.sin(a)), math.sin(a)))
    for x, y, z, r in ((0.215, 0.12, 0.42, 0.03), (-0.21, 0.15, 0.34, 0.026), (0.22, 0.2, 0.3, 0.02), (-0.19, 0.05, 0.47, 0.022)):
        prism(star_outline(r * 1.4, r * 0.75), 0.02, "#fff2a0", pos=(x * 1.09, y - 0.03, z), rot=(0, 0, 75 if x > 0 else -75), bevel=0.006, gloss=True)
    # 앞발 사이의 별 방울
    ring((0, 0.02, 0.5), 0.215, 0.03, "#ef6a82", rot=(12, 0, 0), sides=10, seg=30)
    ball((0, -0.24, 0.42), (0.06,) * 3, gold, gloss=True, seg=18)
    prism(star_outline(0.04, 0.022), 0.02, "#fffbe0", pos=(0, -0.3, 0.42), bevel=0.006, gloss=True)
    neck_at(0.5, 0.23, 0.22, 0.02, head=(0, -0.04))


# ---------------------------------------------------------------- 농구: 운동장 친구들
BALL = Skin((0, 0, 0.6), (0.37, 0.37, 0.37))


def _seam(points, color, thick=0.016, out=1.003):
    """공의 겉면을 따라 도는 줄. points는 공 가운데에서 본 방향이다."""
    size = BALL.radii[0] * out
    return tube([tuple(BALL.center + Vector(p).normalized() * size) for p in points], thick, color, closed=True, sides=8)


def _wave(turn=0.0, count=64):
    """테니스공의 구불구불한 이음선"""
    points = []
    for i in range(count):
        t = i / count * math.tau
        x, y, z = math.cos(t) + 0.33 * math.cos(3 * t), math.sin(t) - 0.33 * math.sin(3 * t), 0.94 * math.sin(2 * t)
        c, s = math.cos(turn), math.sin(turn)
        points.append((x * c - y * s, x * s + y * c, z))
    return points


def sneaker(x, y, z, color, sole="#ffffff", turn=0, size=1.0):
    """운동화 한 짝. 밑창은 따로 만들어 색이 번지지 않게 한다."""
    a = math.radians(turn)
    ahead = lambda far, up: (x + math.sin(a) * far * size, y - math.cos(a) * far * size, z + up * size)
    Clay(color, 0.02, 0.02).limb([ahead(-0.02, 0.06), ahead(0.12, 0.048)], [0.072 * size, 0.062 * size]).build()
    Clay(sole, 0.02, 0.022).limb([ahead(-0.03, 0.024), ahead(0.13, 0.024)], [0.082 * size, 0.074 * size], flat=(1, 1, 0.32)).build()


def tennis():
    """강아지를 피해 운동화를 신은 테니스공. 고개가 왔다 갔다 한다."""
    BALL.build("#d3e85c", 36)
    _seam(_wave(math.radians(45)), "#ffffff", 0.017)
    for side in (-1, 1):
        goggle(BALL, side * 0.098, 0.04, 0.078, look=(0.4, 0.02), pupil=0.42, puff=0.22, wide=0.86)
    lips(BALL, -0.095, 0.05, "o", ink="#7a4a40")
    belt(Skin(BALL.center, BALL.radii, rot=(9, 0, 0)), 0.215, 0.042, "#ff7f9a", lift=0.03)
    belt(Skin(BALL.center, BALL.radii, rot=(9, 0, 0)), 0.215, 0.012, "#ffffff", lift=0.036)
    legs = Clay("#c3da4e", 0.03, 0.02)
    # 한 발은 디디고 한 발은 든 채 뛴다.
    legs.limb([(-0.12, 0.0, 0.28), (-0.17, -0.04, 0.17), (-0.15, 0.0, 0.07)], 0.034)
    legs.limb([(0.12, 0.0, 0.28), (0.2, -0.13, 0.22), (0.23, -0.06, 0.13)], 0.034)
    legs.limb([(-0.33, 0, 0.56), (-0.47, -0.05, 0.5), (-0.5, -0.1, 0.61)], [0.034, 0.032, 0.046])
    legs.limb([(0.33, 0, 0.56), (0.46, -0.02, 0.46), (0.56, -0.04, 0.38)], [0.034, 0.032, 0.046])
    legs.limb([(-0.156, 0.0, 0.11), (-0.152, 0.0, 0.08)], 0.042, "#ffffff", 0.004)
    sneaker(-0.15, 0.02, 0.0, "#6fb7f0", turn=-12)
    sneaker(0.24, -0.03, 0.06, "#6fb7f0", turn=16)
    legs.build()
    neck_at(0.36, 0.28, 0.28)


def baseball():
    """웃을 때마다 실밥 주름이 느는 야구공. 방망이를 짊어졌다."""
    BALL.build("#fffaf2", 36)
    for side in (-1, 1):
        r = 0.24
        x = side * math.sqrt(BALL.radii[0] ** 2 - r * r) * 1.0
        spot = lambda a, out=1.0: tuple(BALL.center + Vector((side * 0.282, -math.cos(a) * r, math.sin(a) * r)).normalized() * 0.372 * out)
        tube([spot(i / 40 * math.tau) for i in range(40)], 0.008, "#ef6a70", closed=True, sides=6)
        for i in range(18):
            a = i / 18 * math.tau
            here, there = Vector(spot(a)), Vector(spot(a + 0.12))
            for push in (-1, 1):
                end = BALL.center + (there + Vector((push * 0.032, 0, 0)) - BALL.center).normalized() * 0.374
                tube([tuple(here), tuple(end)], 0.0065, "#ef6a70", sides=5)
    shut(BALL, 0.1, 0.025, 0.044, "up", line=0.2)
    lips(BALL, -0.055, 0.088, "grin")
    # 뒤로 돌려 쓴 모자
    cap_of = Clay("#4f86d8", 0.02)
    cap_of.egg((0, 0.045, 0.74), (0.335, 0.33, 0.27), rot=(-14, 0, 0))
    cap_of.shape(lambda p: (0.735 + (p[:, 1] - 0.0) * -0.2) - p[:, 2], (0, 0, 0.8), (0, 0, 0.8))
    dome, brim = cap_of._lumps[0][0], cap_of._lumps[1][0]
    cap_of._lumps = [(lambda p: np.maximum(dome(p), brim(p)), "#4f86d8", 0.02, False)]
    cap_of.egg((0, 0.42, 0.68), (0.2, 0.19, 0.03), "#ffd35c", rot=(-12, 0, 0))
    cap_of.build()
    ball((0, 0.09, 1.005), (0.034, 0.034, 0.022), "#ffd35c", seg=12)
    patch(cap_of.face((0, 0, 0.83)), 0, 0.0, 0.07, 0.032, "#fffaf2", lift=0.004, seg=20, rings=2, outline=lambda a: (math.cos(a), math.sin(a) if math.sin(a) > 0 else math.sin(a) * 0.12))
    # 어깨에 걸친 방망이
    tube([(0.27, -0.22, 0.42), (0.6, 0.12, 0.98)], 0.062, "#d9a066", sides=16, taper=lambda t: 0.38 + 0.62 * min(1.0, max(0.0, (t - 0.15) / 0.5)))
    tube([(0.262, -0.228, 0.407), (0.258, -0.232, 0.4)], 0.036, "#b97f4a", sides=12)
    limbs = Clay("#f1e4d4", 0.03, 0.02)
    limbs.limb([(0.3, -0.12, 0.5), (0.38, -0.24, 0.45), (0.31, -0.24, 0.47)], [0.036, 0.034, 0.052])
    limbs.limb([(-0.33, 0, 0.55), (-0.46, -0.03, 0.44), (-0.37, -0.1, 0.36)], [0.036, 0.034, 0.044])
    for side in (-1, 1):
        limbs.limb([(side * 0.12, 0.0, 0.29), (side * 0.13, 0.0, 0.07)], 0.038)
        sneaker(side * 0.13, 0.02, 0.0, "#4a4a5e", turn=side * 16)
    limbs.build()
    neck_at(0.38, 0.29, 0.29)


def soccer():
    """까만 점을 세어 보라며 구르는 축구공. 한쪽 눈에 점이 걸쳤다."""
    BALL.build("#ffffff", 36)
    navy = "#4d4a66"
    golden = (1 + math.sqrt(5)) / 2

    def pentagon(angle):
        size = 0.86 / math.cos((angle - math.pi / 2 + math.pi / 5) % (math.tau / 5) - math.pi / 5)
        return math.cos(angle) * min(size, 1.0), math.sin(angle) * min(size, 1.0)

    # 오각형 하나가 오른쪽 눈에 오도록 공을 돌린다.
    aim = Vector((0.33, -0.93, 0.16)).normalized()
    tilt = Vector((0, 1, golden)).normalized().rotation_difference(aim).to_matrix()
    spots = []
    for a in (-1, 1):
        for b in (-golden, golden):
            for point in ((0, a, b), (a, b, 0), (b, 0, a)):
                spots.append((tilt @ Vector(point)).normalized())
    for way in spots:
        turn = way.to_track_quat("-Y", "Z").to_euler()
        skin = Skin(BALL.center, BALL.radii, rot=tuple(math.degrees(v) for v in turn))
        patch(skin, 0, 0, 0.128, 0.128, navy, lift=0.008, seg=30, rings=4, outline=pentagon)
        for other in spots:
            if other is not way and way.dot(other) > 0.2 and way.x < other.x:
                # 오각형 사이를 잇는 이음선
                line = [BALL.center + way.lerp(other, t).normalized() * (BALL.radii[0] * 1.0) for t in (0.3, 0.4, 0.5, 0.6, 0.7)]
                tube([tuple(p) for p in line], 0.006, "#b9b5cc", sides=5)
    bead(BALL, -0.12, 0.055, 0.036)
    shut(BALL, 0.125, 0.055, 0.046, "up", "#ffffff", 0.2, base=0.01, sides=(1,))
    lips(BALL, -0.035, 0.07, "laugh")
    limbs = Clay("#ffffff", 0.03, 0.02)
    # 두 팔을 들어 응원하고 한 발을 찬다.
    for side in (-1, 1):
        limbs.limb([(side * 0.32, 0, 0.62), (side * 0.45, -0.03, 0.66), (side * 0.5, -0.05, 0.79)], [0.036, 0.034, 0.05])
    limbs.limb([(-0.12, 0, 0.28), (-0.13, 0, 0.09)], 0.04)
    limbs.limb([(-0.13, 0, 0.2), (-0.13, 0, 0.1)], 0.05, "#ff7f7a", 0.004)
    limbs.limb([(0.12, 0, 0.29), (0.2, -0.12, 0.24), (0.27, -0.24, 0.2)], 0.04)
    limbs.limb([(0.19, -0.11, 0.245), (0.255, -0.21, 0.21)], 0.05, "#ff7f7a", 0.004)
    sneaker(-0.13, 0.02, 0.0, navy, "#ffcf5c", turn=-14)
    limbs.build()
    kick = Clay(navy, 0.02, 0.022)
    kick.limb([(0.27, -0.25, 0.185), (0.32, -0.33, 0.255)], [0.07, 0.058]).build()
    neck_at(0.36, 0.28, 0.28)


def rugby():
    """어디로 튈지 모르는 럭비공. 비스듬히 기운 채 힘을 자랑한다."""
    brown, cream, dark, green = "#c98a62", "#fff3df", "#5a3a2c", "#6fcaa8"
    lemon = lambda z: max(0.0, 1 - abs(z) ** 1.9) ** 0.62
    ball_of = Skin((0, 0, 0.6), (0.31, 0.31, 0.47), lemon, (0, 90, 0)).build(brown, 40)
    for z in (-0.3, 0.3):
        belt(ball_of, z, 0.022, cream, lift=0.008)
    shell = Clay(brown, 0.05, 0.03)
    shell.shape(lambda p: np.hypot(p[:, 1], p[:, 2] - 0.6) - 0.31 * np.maximum(1e-6, 1 - np.minimum(1, np.abs(p[:, 0] / 0.47)) ** 1.9) ** 0.62, (-0.47, -0.31, 0.29), (0.47, 0.31, 0.91))
    # 얼굴을 붙일 겉면만 쓰고 같은 모양의 덩어리는 버린다.
    shell.build()
    bpy.data.objects.remove(lib._parts.pop())
    front = shell.face((0, 0, 0.6))
    stroke(front, [(-0.11, 0.225), (0, 0.23), (0.11, 0.225)], 0.012, cream, 0.001, gloss=False)
    for x in (-0.08, -0.027, 0.027, 0.08):
        stroke(front, [(x, 0.195), (x, 0.228), (x, 0.255)], 0.011, cream, 0.004, gloss=False)
    felt(front, 0.11, 0.045, 0.029, dark)
    brow(front, 0.112, 0.112, 0.045, 14, 0.016, dark, bend=0.08)
    for side in (-1, 1):
        # 눈 밑에 그은 검은 줄
        patch(front, side * 0.115, -0.015, 0.04, 0.013, dark, lift=0.003, seg=16, rings=2, outline=SQUARE)
    lips(front, -0.065, 0.085, "grin")
    limbs = Clay("#b87a55", 0.03, 0.024)
    # 알통을 뽐내는 두 팔
    for side in (-1, 1):
        limbs.limb([(side * 0.34, -0.02, 0.58), (side * 0.53, -0.04, 0.56), (side * 0.57, -0.05, 0.74)], [0.05, 0.056, 0.05])
        limbs.egg((side * 0.48, -0.045, 0.62), (0.07, 0.058, 0.06)).egg((side * 0.56, -0.055, 0.79), (0.066, 0.06, 0.06))
        limbs.limb([(side * 0.15, 0, 0.34), (side * 0.18, 0, 0.09)], 0.046)
    limbs.build()
    for side in (-1, 1):
        Clay(green, 0.02, 0.024).limb([(side * 0.17, 0, 0.21), (side * 0.178, 0, 0.1)], 0.058).build()
        sneaker(side * 0.18, 0.02, 0.0, "#6a6788", "#ffcf5c", turn=side * 18)
    lean((0, -9, 0), (0, 0, 0.1))
    neck_at(0.36, 0.33, 0.27, 0.0)


def bowling():
    """넘어지는 게 일인 볼링핀. 어질어질 비틀거린다."""
    white, red, ink = "#fffaf4", "#ef6a7a", "#5a4a5e"
    pin = Skin((0, 0, 0.6), (0.3, 0.29, 0.55), lambda z: math.sqrt(max(0, 1 - z ** 6)) * (0.55 + 0.45 * math.exp(-((z + 0.42) / 0.48) ** 2) - 0.13 * math.exp(-((z - 0.42) / 0.2) ** 2))).build(white, 40)
    for z in (0.17, 0.235):
        belt(pin, z, 0.019, red, lift=0.012, gloss=True, seg=34)
    swirl(pin, 0.092, -0.09, 0.062, ink)
    lips(pin, -0.21, 0.05, "wavy", ink=ink, line=0.15)
    # 반창고
    for turn in (40, -50):
        patch(pin, 0.055, 0.42, 0.05, 0.018, "#ffcfa8", lift=0.005, turn=turn, seg=20, rings=3, base=0.003 if turn < 0 else 0.0,
              outline=SQUARE)
    limbs = Clay("#f6e6de", 0.03, 0.02)
    limbs.limb([(-0.26, 0, 0.5), (-0.42, -0.04, 0.6), (-0.5, -0.06, 0.72)], [0.036, 0.034, 0.05])
    limbs.limb([(0.26, 0, 0.5), (0.42, -0.04, 0.44), (0.52, -0.06, 0.5)], [0.036, 0.034, 0.05])
    limbs.build()
    lean((0, 13, 0), (0, 0, 0.1))
    legs = Clay("#f6e6de", 0.03, 0.02)
    legs.limb([(-0.09, 0, 0.13), (-0.17, -0.03, 0.05)], 0.045).limb([(0.12, 0, 0.13), (0.1, -0.03, 0.05)], 0.045)
    sneaker(-0.19, 0.0, 0.0, red, turn=-26)
    sneaker(0.12, 0.0, 0.0, red, turn=22)
    legs.build()
    # 머리 위를 도는 별
    for i in range(4):
        a = i / 4 * math.tau + 0.5
        prism(star_outline(0.055, 0.03), 0.03, "#ffd35c", pos=(0.24 + math.cos(a) * 0.25, math.sin(a) * 0.22, 1.13 + math.cos(a) * -0.05), rot=(0, i * 24, 0), bevel=0.01, gloss=True)
    neck_at(0.72, 0.17, 0.165, 0.0, 0.14, head=(0.235, 0.0))


def trophy():
    """누구나 1등이라는 황금 트로피. 두 손을 허리에 얹고 으쓱한다."""
    gold, deep, pale, ink = "#ffcb45", "#eda92e", "#ffe898", "#7a4d14"
    box((0, 0, 0.07), (0.44, 0.36, 0.14), "#8d5f4a", 0.03, seg=4)
    box((0, -0.175, 0.07), (0.24, 0.03, 0.075), pale, 0.012, gloss=True, seg=3)
    stem = Clay(deep, 0.05)
    stem.egg((0, 0, 0.16), (0.17, 0.165, 0.05)).limb([(0, 0, 0.18), (0, 0, 0.3), (0, 0, 0.4)], [0.07, 0.05, 0.09]).egg((0, 0, 0.29), (0.08, 0.08, 0.04))
    stem.build(gloss=True)
    cup = Skin((0, 0, 0.66), (0.35, 0.33, 0.31), lambda z: math.sqrt(max(0, 1 - z * z)) if z < 0 else 1.0 + 0.09 * z * z if z < 0.93 else 1.08 * max(0.0, 1 - ((z - 0.93) / 0.07) ** 2) ** 0.5).build(gold, 40, True)
    ring((0, 0, 0.955), 0.375, 0.034, pale, gloss=True, scale=(1, 0.95, 1), seg=40, sides=12)
    # 허리에 얹은 손잡이
    for side in (-1, 1):
        tube(smooth([(side * 0.36, 0, 0.87), (side * 0.54, 0, 0.83), (side * 0.53, 0, 0.66), (side * 0.3, -0.05, 0.52)], 6), 0.036, deep, gloss=True, sides=12)
        ball((side * 0.3, -0.07, 0.52), (0.055, 0.05, 0.05), deep, gloss=True, seg=16)
    shut(cup, 0.11, 0.05, 0.055, "flat", ink, 0.18, turn=-12)
    brow(cup, 0.115, 0.145, 0.042, -10, 0.012, ink, bend=0.3)
    lips(cup, -0.05, 0.062, "smirk", ink=ink, line=0.16)
    blush(cup, 0.2, -0.02, 0.036, "#ff9a5c")
    prism(star_outline(0.15, 0.085), 0.08, "#fff0b0", pos=(0, 0.02, 1.13), bevel=0.032, gloss=True, all_edges=True)
    neck_at(0.42, 0.23, 0.22, head=(0, 0.02))


def wing_shoe():
    """한 짝뿐이라 빙글빙글 돌기만 하는 날개 운동화. 앞코가 얼굴이다."""
    pink, white, blue = "#ff8aa5", "#fffaf6", "#8fd3f7"
    a = math.radians(-40)
    at = lambda ahead, side, z: (math.sin(a) * ahead + math.cos(a) * side, -math.cos(a) * ahead + math.sin(a) * side, z)
    for color, wide, z, thin in ((blue, 1.04, 0.035, 0.2), (white, 1.0, 0.09, 0.42)):
        sole = Clay(color, 0.03, 0.03)
        sole.limb([at(-0.38, 0, z), at(-0.1, 0, z), at(0.2, 0.0, z), at(0.36, 0.0, z + 0.01)], [0.175 * wide, 0.17 * wide, 0.2 * wide, 0.2 * wide], flat=(1, 1, thin))
        sole.build()
    upper = Clay(pink, 0.06, 0.03)
    upper.limb([at(-0.34, 0, 0.25), at(-0.08, 0, 0.25), at(0.18, 0, 0.27), at(0.32, 0, 0.26)], [0.165, 0.165, 0.2, 0.195])
    upper.limb([at(-0.3, 0, 0.3), at(-0.31, 0, 0.6)], [0.175, 0.168]).limb([at(-0.12, 0, 0.42), at(0.06, 0, 0.33)], [0.15, 0.155])
    upper.egg(at(-0.31, 0, 0.8), (0.13, 0.13, 0.17), carve=True, blend=0.02)
    upper.build()
    # 하얀 앞코
    cap_of = Clay(white, 0.03, 0.026)
    cap_of.egg(at(0.37, 0, 0.17), (0.205, 0.205, 0.1)).build()
    ring(at(-0.31, 0, 0.71), 0.142, 0.045, white, seg=30, sides=10)
    ball(at(-0.31, 0, 0.69), (0.125, 0.125, 0.05), "#d9647e", seg=20)
    for i in range(3):
        ahead, z = -0.115 + i * 0.09, 0.585 - i * 0.055
        for lift_to in (-1, 1):
            tube(smooth([at(ahead - 0.02, -0.11 * lift_to, z - 0.055), at(ahead + 0.035, 0, z + 0.012), at(ahead + 0.06, 0.11 * lift_to, z - 0.085)], 4), 0.019, white, sides=8)
    toe = upper.face(at(0.28, 0, 0.3), yaw=-36)
    beads(toe, 0.1, 0.035, 0.034, shine=0.2)
    blush(toe, 0.155, -0.03, 0.032, "#ff5f80")
    lips(cap_of.face(at(0.28, 0, 0.2), yaw=-36), 0.012, 0.055, "smile", line=0.16)
    # 양옆의 날개
    for side in (-1, 1):
        for i, (reach, high, r) in enumerate(((0.36, 0.4, 0.07), (0.37, 0.27, 0.064), (0.33, 0.15, 0.056), (0.25, 0.05, 0.046))):
            feather = Clay((white, "#fff0b8", white, "#fff0b8")[i], 0.02, 0.026)
            feather.limb([at(-0.18, side * (0.17 + i * 0.012), 0.42 - i * 0.03), at(-0.2 - reach * 0.6, side * (0.235 + i * 0.012), 0.42 + high * 0.55 - i * 0.02), at(-0.2 - reach, side * (0.29 + i * 0.012), 0.42 + high)], [0.045, r, r * 0.5])
            feather.build()
        ball(at(-0.17, side * 0.19, 0.4), (0.065,) * 3, "#ffd35c", gloss=True, seg=16)
    neck_at(0.52, 0.205, 0.205, at(-0.31, 0, 0)[1], at(-0.31, 0, 0)[0], head=at(-0.02, 0, 0)[:2])


def saturn():
    """십억 년째 훌라후프를 돌리는 할아버지 토성"""
    body, band = "#f7c98f", "#e9a870"
    ball_of = Skin((0, 0, 0.55), (0.36, 0.36, 0.34)).build(body, 40)
    for z, h, c in ((0.24, 0.035, band), (0.175, 0.016, "#ffe3bd"), (-0.215, 0.04, band), (-0.275, 0.016, "#ffe3bd")):
        belt(ball_of, z, h, c, lift=0.005)
    shut(ball_of, 0.11, 0.045, 0.048, "flat", "#6d4a3a", 0.17, turn=-10)
    # 하얀 눈썹과 수염
    fluff = Clay("#fffdf8", 0.025, 0.02)
    for side in (-1, 1):
        points = [ball_of.on(side * x, z, 0.012) for x, z in ((0.055, 0.105), (0.11, 0.13), (0.17, 0.115))]
        fluff.limb(points, [0.026, 0.032, 0.02])
        fluff.limb([ball_of.on(side * x, z, 0.014) for x, z in ((0.012, -0.028), (0.06, -0.04), (0.12, -0.065), (0.15, -0.045))], [0.03, 0.036, 0.028, 0.016])
    x, y, z = ball_of.on(0, -0.14)
    for dx, low in ((-0.075, 0.075), (0.075, 0.075), (0.0, 0.125)):
        fluff.limb([(dx, y - 0.0, z + 0.015), (dx * 0.95, y - 0.02, z - 0.03), (dx * 0.55 + 0.008, y - 0.01, z - low)], [0.046, 0.052, 0.022])
    fluff.build()
    patch(ball_of, 0, 0.012, 0.03, 0.024, "#f59a7d", lift=0.02, seg=16, rings=3)
    lips(ball_of, -0.09, 0.026, "o")
    # 넓고 납작한 고리
    for inner, outer, c, drop_z in ((0.45, 0.545, "#bfa6f2", 0.0), (0.565, 0.6, "#fff0b8", 0.0), (0.615, 0.68, "#8f9cf0", 0.0)):
        middle, half = (inner + outer) / 2, (outer - inner) / 2
        count = 56
        loops = []
        for k in range(10):
            t = k / 10 * math.tau
            r, up = middle + math.cos(t) * half, math.sin(t) * 0.014
            loops.append([(math.cos(b) * r, math.sin(b) * r * 0.9, up) for b in (i / count * math.tau for i in range(count))])
        bm = bmesh.new()
        rows = [[bm.verts.new((px, py, 0.44 + py * 0.36 + px * 0.16 + pz)) for px, py, pz in loop] for loop in loops]
        for first, second in zip(rows, rows[1:] + rows[:1]):
            for i in range(count):
                bm.faces.new((first[i], first[(i + 1) % count], second[(i + 1) % count], second[i]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        lib._add(bm, c, True)
    for a, r, c in ((3.9, 0.07, "#9fe8ff"), (0.4, 0.055, "#ffb3d1")):
        px, py = math.cos(a) * 0.71, math.sin(a) * 0.64
        ball((px, py, 0.44 + py * 0.36 + px * 0.16), (r,) * 3, c, gloss=True, seg=16)
    limbs = Clay(band, 0.03, 0.022)
    for side in (-1, 1):
        limbs.limb([(side * 0.31, -0.03, 0.62), (side * 0.43, -0.06, 0.74), (side * 0.4, -0.08, 0.86)], [0.034, 0.032, 0.046])
        limbs.limb([(side * 0.1, 0, 0.24), (side * 0.12, -0.02, 0.05)], [0.042, 0.04])
        limbs.egg((side * 0.125, -0.06, 0.035), (0.07, 0.1, 0.036))
    limbs.build()
    neck_at(0.3, 0.24, 0.24)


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
