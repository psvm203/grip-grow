"""인형 64종과 선물 상자를 만든다.

blender --background --factory-startup --python tools/blender/make_dolls.py [-- 이름 ... 확인용.png]
이름을 주면 그것만 만든다.

매끈하고 통통한 비닐 토이처럼 빚는다. 머리는 몸보다 넓고, 목의 이음새는 또렷하며, 팔다리는 짧고 뭉툭하다.
무늬는 겉에 도톰하게 얹은 큰 조각으로 나타내고, 색의 경계는 칼로 자른 듯 또렷하다. 볼만 물감을 뿌린 듯 번진다.
자세와 실루엣은 저마다 다르게 하여, 그림자만 보아도 누구인지 알 수 있게 한다.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *  # noqa: F403
from clay import *  # noqa: F403
from faces import *  # noqa: F403
import lib
import numpy as np

CREAM = "#fff3e0"
WHITE = "#fdf8f1"
PINK = "#ff9c9c"
DOT = "#241d22"


def vinyl(part, much=0.05):
    """매끈한 비닐 재질로 바꾸고, 어두운 눈과 입은 그대로 둔 채 몸의 색만 조금 옅게 한다."""
    colors = part.data.color_attributes["Col"].data
    values = np.empty(len(colors) * 4, dtype=np.float32)
    colors.foreach_get("color", values)
    values = values.reshape(-1, 4)
    shade = np.where(values[:, :3] <= 0.0031308, values[:, :3] * 12.92, 1.055 * np.maximum(values[:, :3], 1e-6) ** (1 / 2.4) - 0.055)
    t = np.clip((shade.max(axis=1) - 0.34) / 0.3, 0, 1)[:, None] * much
    shade = shade + (1 - shade) * t
    values[:, :3] = np.where(shade <= 0.04045, shade / 12.92, ((shade + 0.055) / 1.055) ** 2.4)
    values[:, 3] = np.where(values[:, 3] > 0.5, 0.5, values[:, 3])
    colors.foreach_set("color", values.ravel())


def made(maker):
    """인형 하나를 만들어 재질을 정하고, 바닥에 닿는 곳을 누른 뒤 맞닿은 곳에 옅은 그늘을 넣는다."""
    before = len(lib._parts)
    maker()
    parts = lib._parts[before:]
    for part in parts:
        vinyl(part)
    settle(parts)
    shade(parts, reach=0.2, power=0.9)


def dough(color, blend=0.05, cell=0.02):
    """인형의 몸을 빚는 덩어리"""
    return Clay(color, blend, cell)


def dots(face, spread, z, size=0.046, **more):
    """세로로 살짝 긴 까만 눈. 넓게 놓을수록 아기 같다."""
    beads(face, spread, z, size, **{"ink": DOT, "wide": 0.82, "puff": 0.5, "shine": 0.2, "sink": False, **more})


def ringed(face, spread, z, size=0.05, white="#ffffff", rim=1.75):
    """흰 테를 두른 동그란 눈"""
    for side in (-1, 1):
        patch(face, side * spread, z, size * rim, size * rim, white, lift=0.014, seg=30, rings=5)
        bead(face, side * spread, z, size, DOT, 0.2, 0.95, 0, 0.3, base=0.012, sink=False)


def mouth(face, z, size=0.045, kind="w", ink=DOT, line=0.2, x=0.0):
    """도톰한 줄로 그린 입"""
    lips(face, z, size, kind, x, ink, line)


def paws(body, wide, y, size=0.1, color=None, line=None, z=None, deep=1.25, blend=0.02):
    """앞으로 톡 나온 두 발. line을 주면 발가락 사이의 금을 두 줄씩 긋는다."""
    z = size * 0.62 if z is None else z
    for side in (-1, 1):
        body.egg((side * wide, y, z), (size, size * deep, size * 0.72), color, blend=blend, power=2.3)
    if line:
        body.toes = [(side * wide + t * size * 0.36, y, z, size, line) for side in (-1, 1) for t in (-1, 1)]


def toes(body):
    """paws가 적어 둔 자리에 발가락 사이의 금을 긋는다. 몸을 다 빚은 뒤에 부른다."""
    front = body.face((0, 0, 0))
    for x, y, z, size, line in body.toes:
        stroke(front, [(x, z - size * 0.3), (x, z + size * 0.22)], size * 0.075, line, 0.0, high=0.3)


def claws(body, wide, y, size, color, spread=0.62, z=None):
    """발가락이 셋인 새의 발"""
    z = size * 0.5 if z is None else z
    for side in (-1, 1):
        body.egg((side * wide, y + size * 0.5, z), (size * 0.95, size * 0.9, size * 0.6), color, blend=0.01)
        for t in (-1, 0, 1):
            body.egg((side * wide + t * size * spread, y - size * (0.55 - 0.18 * abs(t)), z), (size * 0.44, size * 0.75, size * 0.52), color, rot=(0, 0, t * 14), blend=0.018)


def hem(low, wave, count, turn=0.0, center=(0, 0)):
    """둘레를 따라 count번 물결치며 내려온 끝자락. low보다 낮은 쪽을 잘라 낸다(Clay의 trim)."""
    def outside(p):
        a = np.arctan2(p[:, 1] - center[1], p[:, 0] - center[0]) + math.radians(turn)
        return (low - wave * np.sqrt(np.abs(np.cos(a * count / 2)) + 0.02) - p[:, 2]) * 0.85

    return outside


def pricks(body, spots, wide, tip, inner=None, y=0.0, flat=0.6, color=None, shift=0.0):
    """쫑긋한 세모 귀 한 쌍. spots는 오른쪽 귀의 [뿌리, 끝]의 (x, z)이고, inner는 귓속의 색이다. 귓속은 몸을 다 빚은 뒤 ear_inside가 칠한다."""
    (x, z), (to_x, to_z) = spots
    for side in (-1, 1):
        body.limb([(shift + side * x, y, z), (shift + side * to_x, y, to_z)], [wide, tip], color, 0.02, flat=(1, flat, 1))
    body.ears = (spots, wide, tip, inner, shift)


def ear_inside(body, low=0.35, high=0.86, size=0.52):
    spots, wide, tip, inner, shift = body.ears
    (x, z), (to_x, to_z) = spots
    front = body.face((0, 0, 0))
    at = lambda t, side: (shift + side * (x + (to_x - x) * t), z + (to_z - z) * t)
    for side in (-1, 1):
        stroke(front, [at(low, side), at(high, side)], [(wide + (tip - wide) * t) * size for t in (low, high)], inner, 0.0, high=0.22)


def posed(center, roll=0.0, pitch=0.0, yaw=0.0):
    """고개를 돌린 머리의 자리. 머리 가운데에서 잰 (x, y, z)를 공간의 점으로 바꾼다."""
    turn = Euler([math.radians(a) for a in (pitch, roll, yaw)]).to_matrix()
    return lambda x, y, z: tuple(Vector(center) + turn @ Vector((x, y, z)))


def rump(turn):
    """비스듬히 선 네발짐승의 자리. (뒤로 간 거리, 옆으로 간 거리, 높이)를 공간의 점으로 바꾼다. turn이 클수록 옆모습이 보인다."""
    a = math.radians(turn)
    return lambda back, side, z: (math.sin(a) * back + math.cos(a) * side, math.cos(a) * back - math.sin(a) * side, z)


# ---------------------------------------------------------------- 집게: 동물 친구들
def rabbit():
    """한쪽 귀를 접고, 데려가 달라고 두 손을 내민 토끼"""
    fur, inner = "#ffd3d6", "#ff9fae"
    body = dough(fur)
    body.egg((0, 0.02, 0.21), (0.22, 0.19, 0.205), taper=-0.14, power=2.3)
    for side in (-1, 1):
        body.limb([(side * 0.15, -0.06, 0.31), (side * 0.2, -0.24, 0.37)], [0.055, 0.07], blend=0.02)
    paws(body, 0.12, -0.1, 0.095, blend=0.03)
    body.egg((0, 0.2, 0.15), 0.085, WHITE, blend=0.004)
    # 선 귀와 접힌 귀
    body.limb([(-0.17, 0.02, 0.8), (-0.21, 0.02, 1.0), (-0.21, 0.02, 1.14)], [0.085, 0.115, 0.09], flat=(1, 0.62, 1), blend=0.03)
    body.limb([(0.16, 0.02, 0.8), (0.23, 0.02, 1.0), (0.38, -0.02, 1.01), (0.46, -0.05, 0.85)], [0.08, 0.1, 0.105, 0.1], flat=(1, 0.65, 1), blend=0.03)
    body.egg((0, 0, 0.6), (0.4, 0.335, 0.285), taper=-0.06, power=2.4, blend=0.012)
    body.build()
    stroke(body.face((0, 0, 0)), [(-0.2, 0.94), (-0.21, 1.13)], [0.045, 0.058], inner, 0.0, high=0.2)
    head = body.face((0, 0, 0.6))
    dots(head, 0.185, -0.015)
    nose(head, -0.045, 0.026, "#f27a8e", "heart")
    mouth(head, -0.1, 0.045)
    blush(head, 0.275, -0.095, 0.06, PINK)
    neck_at(0.29, 0.2, 0.18, 0.02, head=(0, 0))


def bear():
    """배가 아주 말랑말랑한 곰돌이. 두 발을 뻗고 털썩 앉았다."""
    fur, cream = "#b9794c", "#ffe2bd"
    body = dough(fur)
    body.egg((0, 0.04, 0.27), (0.36, 0.31, 0.27), taper=-0.12, power=2.3)
    for side in (-1, 1):
        body.limb([(side * 0.31, 0.0, 0.42), (side * 0.39, -0.05, 0.28), (side * 0.36, -0.12, 0.19)], [0.065, 0.085, 0.08], blend=0.02)
        body.egg((side * 0.215, -0.27, 0.115), (0.125, 0.16, 0.12), blend=0.02, power=2.3)
    bear_head(body)
    body.build()
    front = body.face((0, 0, 0))
    plate(front, 0, 0.352, 0.17, 0.115, cream)
    for side in (-1, 1):
        plate(front, side * 0.215, 0.115, 0.075, 0.072, cream, lift=0.01, seg=30, rings=4)
    bear_face(body)
    neck_at(0.43, 0.28, 0.25, 0.02)


def bear_head(body):
    """곰돌이의 머리. 격투 선수(make_fighters.py)도 이 머리를 쓴다."""
    for side in (-1, 1):
        body.egg((side * 0.31, 0.02, 0.985), (0.13, 0.075, 0.125), blend=0.02)
    body.egg((0, 0, 0.74), (0.41, 0.34, 0.29), taper=-0.05, power=2.4, blend=0.012)
    body.egg((0, -0.29, 0.66), (0.135, 0.09, 0.09), "#ffe2bd", blend=0.004, power=2.2)


def bear_face(body):
    cream, dark = "#ffe2bd", "#4a2f27"
    front = body.face((0, 0, 0))
    for side in (-1, 1):
        plate(front, side * 0.328, 1.022, 0.06, 0.058, cream, lift=0.01, seg=30, rings=4)
    head = body.face((0, 0, 0.74))
    dots(head, 0.185, 0.0)
    ball((0, -0.375, 0.705), (0.05, 0.03, 0.034), dark, gloss=True, seg=20)
    stroke(head, [(0, -0.055), (0, -0.09)], 0.008, dark)
    mouth(head, -0.09, 0.04, ink=dark)
    blush(head, 0.275, -0.085, 0.055, "#ff8a6b")


def cat():
    """관심 없는 척 꼿꼿하게 선 고양이. 꼬리 끝만 살랑거린다."""
    fur = "#f4efec"
    body = dough(fur)
    body.egg((0, 0.02, 0.24), (0.23, 0.2, 0.23), taper=-0.12, power=2.3)
    for side in (-1, 1):
        body.limb([(side * 0.115, -0.01, 0.13), (side * 0.12, -0.03, 0.06)], [0.095, 0.1], blend=0.03)
        body.limb([(side * 0.19, 0.0, 0.36), (side * 0.27, -0.03, 0.2)], [0.055, 0.068], blend=0.02)
    body.limb([(0.08, 0.17, 0.12), (0.3, 0.22, 0.12), (0.42, 0.17, 0.24), (0.38, 0.12, 0.38)], [0.06, 0.062, 0.06, 0.058], blend=0.04)
    pricks(body, ((0.21, 0.83), (0.32, 1.01)), 0.17, 0.05, "#ffc6c4")
    body.egg((0, 0, 0.67), (0.42, 0.35, 0.29), taper=-0.05, power=2.4, blend=0.012)
    body.build()
    ear_inside(body, 0.5, 0.84)
    head = body.face((0, 0, 0.67))
    dots(head, 0.2, -0.02, 0.05)
    mouth(head, -0.075, 0.06, "w", line=0.2)
    neck_at(0.35, 0.2, 0.18, 0.02)


def shiba():
    """엉덩이를 치켜들고 산책을 조르는 시바견. 웃는 얼굴로 태어났다."""
    fur, cream, pink = "#ffb648", CREAM, "#f2808f"
    body = dough(fur, 0.07)
    body.egg((-0.02, 0.02, 0.27), (0.25, 0.25, 0.23)).egg((0.27, 0.05, 0.4), (0.33, 0.31, 0.35), power=2.2, blend=0.12)
    for x, y in ((0.25, -0.2), (0.42, 0.2)):
        body.egg((x, y, 0.06), (0.17, 0.13, 0.072), cream, blend=0.006, power=2.3)
    # 도르르 말린 꼬리
    body.limb([(0.38, 0.08, 0.68), (0.46, 0.04, 0.88), (0.32, 0.0, 1.0), (0.17, -0.02, 0.9), (0.24, -0.05, 0.79)], [0.1, 0.115, 0.115, 0.1, 0.07], blend=0.02)
    at = posed((-0.31, -0.08, 0.3), -30)
    for side in (-1, 1):
        body.limb([at(side * 0.19, 0.02, 0.16), at(side * 0.26, 0.02, 0.33)], [0.13, 0.045], blend=0.02, flat=(1, 0.6, 1))
    body.egg(at(0, 0, 0), (0.33, 0.28, 0.265), rot=(0, -30, 0), taper=-0.08, power=2.3, blend=0.012)
    body.egg(at(0, -0.26, -0.09), (0.115, 0.085, 0.075), cream, rot=(0, -30, 0), blend=0.004)
    body.build()
    head = body.face((-0.31, -0.08, 0.3), roll=-30)
    for side in (-1, 1):
        plate(head, side * 0.21, -0.125, 0.105, 0.095, cream, turn=side * 24, seg=36)
        patch(head, side * 0.115, 0.115, 0.032, 0.026, cream, lift=0.012, turn=side * -16, seg=18)
        stroke(head, [(side * 0.21, 0.22), (side * 0.25, 0.31)], [0.05, 0.026], pink, 0.0, high=0.22)
    shut(head, 0.145, 0.015, 0.048, "up", DOT, 0.22)
    nose(head, -0.06, 0.036, pink)
    mouth(head, -0.115, 0.04)
    front = body.face((0, 0, 0))
    for x in (0.2, 0.27):
        stroke(front, [(x, 0.03), (x, 0.085)], 0.008, "#c98a7a", 0.0, high=0.3)
    neck_at(0.2, 0.31, 0.27, -0.08, -0.3, head=at(0, 0, 0.27)[:2])


def panda():
    """바닥에 납작 엎드린 졸린 판다. 손에는 대나무 잎을 쥐었다."""
    white, black = "#f8f4ee", "#38333b"
    body = dough(white)
    body.egg((0, 0.32, 0.25), (0.34, 0.33, 0.25), power=2.3)
    body.egg((0, 0.06, 0.2), (0.33, 0.12, 0.17), black, blend=0.01)
    for side in (-1, 1):
        body.limb([(side * 0.27, 0.02, 0.13), (side * 0.45, -0.26, 0.095)], [0.105, 0.1], black, 0.01)
        body.limb([(side * 0.24, 0.48, 0.12), (side * 0.42, 0.6, 0.1)], [0.12, 0.11], black, 0.01)
        body.egg((side * 0.3, -0.12, 0.55), (0.115, 0.07, 0.11), black, blend=0.004)
    body.egg((0, -0.14, 0.305), (0.41, 0.31, 0.285), taper=-0.05, power=2.4, blend=0.012)
    body.build()
    head = body.face((0, 0, 0.305))
    for side in (-1, 1):
        plate(head, side * 0.18, 0.0, 0.075, 0.1, black, turn=side * 32, seg=34, rings=5)
    shut(head, 0.172, -0.012, 0.038, "down", white, 0.26, base=0.012)
    ball((0, -0.447, 0.265), (0.042, 0.028, 0.03), black, gloss=True, seg=18)
    mouth(head, -0.1, 0.042, ink=black)
    blush(head, 0.285, -0.1, 0.05, PINK)
    tube([(0.47, -0.36, 0.1), (0.53, -0.35, 0.29)], 0.02, "#7fbf62", sides=12)
    for x, z, turn in ((0.46, 0.32, -48), (0.61, 0.34, 48), (0.535, 0.4, 0)):
        Skin((x, -0.35, z), (0.048, 0.024, 0.092), drop(0.4), (0, turn, 0)).build("#8fd070", 16)
    neck_at(0.12, 0.34, 0.26, 0.0, head=(0, -0.12))


def fox():
    """꼬리 자랑이 끝없는 여우. 몸보다 큰 꼬리를 세우고 새침하게 앉았다."""
    fur, white, dark = "#ff8a4a", CREAM, "#4d3230"
    body = dough(fur)
    body.egg((-0.13, 0.02, 0.2), (0.2, 0.18, 0.2), taper=-0.18, power=2.3)
    for side in (-1, 1):
        body.limb([(-0.13 + side * 0.07, -0.13, 0.22), (-0.13 + side * 0.075, -0.16, 0.07)], [0.062, 0.07], dark, 0.006)
    # 끝이 하얗고 통통한 꼬리
    body.limb([(-0.02, 0.16, 0.12), (0.26, 0.17, 0.13), (0.45, 0.12, 0.34), (0.43, 0.09, 0.56)], [0.08, 0.15, 0.2, 0.18], blend=0.02)
    body.limb([(0.43, 0.09, 0.62), (0.45, 0.08, 0.76), (0.54, 0.07, 0.88)], [0.187, 0.13, 0.04], white, 0.004)
    pricks(body, ((0.2, 0.7), (0.3, 0.91)), 0.155, 0.04, dark, shift=-0.13)
    body.egg((-0.13, -0.01, 0.55), (0.38, 0.31, 0.255), taper=-0.1, power=2.35, blend=0.012)
    body.build()
    ear_inside(body, 0.48, 0.86)
    head = body.face((-0.13, 0, 0.55))
    for side in (-1, 1):
        plate(head, side * 0.215, -0.095, 0.165, 0.105, white, turn=side * 14)
    dots(head, 0.17, 0.02, 0.044, turn=-8)
    ball((-0.13, -0.33, 0.505), (0.042, 0.03, 0.03), dark, gloss=True, seg=18)
    mouth(head, -0.1, 0.042, "smirk", ink=dark)
    neck_at(0.28, 0.17, 0.16, 0.02, -0.13, head=(-0.13, 0))


def unicorn():
    """소원을 듣느라 눈을 감은 유니콘. 솜사탕 같은 갈기를 늘어뜨리고 섰다."""
    white, hoof = "#fbf6f6", "#b79fe0"
    colors = ("#ff9fbd", "#ffd37a", "#8fcdf0", "#b79fe8")
    at = rump(58)
    body = dough(white)
    body.limb([at(0.02, 0, 0.29), at(0.34, 0, 0.3)], [0.18, 0.185])
    for side in (-1, 1):
        for back in (0.0, 0.36):
            body.limb([at(back, side * 0.1, 0.2), at(back, side * 0.105, 0.08)], [0.08, 0.082], blend=0.03)
            body.egg(at(back, side * 0.105, 0.045), (0.088, 0.088, 0.05), hoof, blend=0.004, power=2.6)
    hx, hy, hz = at(-0.1, 0, 0.66)
    for side in (-1, 1):
        body.limb([(hx + side * 0.21, hy + 0.02, hz + 0.18), (hx + side * 0.27, hy + 0.02, hz + 0.32)], [0.08, 0.035], blend=0.02, flat=(1, 0.65, 1))
    body.egg((hx, hy, hz), (0.35, 0.29, 0.265), taper=-0.06, power=2.4, blend=0.012)
    body.egg((hx, hy - 0.21, hz - 0.125), (0.19, 0.115, 0.105), "#ffd9de", blend=0.006, power=2.2)
    body.build()
    head = body.face((hx, hy, hz))
    shut(head, 0.175, 0.0, 0.05, "down", DOT, 0.2, lash=1)
    mouth(head, -0.125, 0.045, "smile")
    blush(head, 0.265, -0.075, 0.048, PINK)
    Skin((hx, hy - 0.06, hz + 0.37), (0.065, 0.065, 0.15), cone(1.0, 0.25, 7), (8, 0, 0)).build("#ffc94f", 20, True)
    mane = dough(colors[0], 0.02)
    mane.egg((hx + 0.06, hy - 0.13, hz + 0.245), (0.15, 0.095, 0.085), rot=(0, 18, 0), power=2.3)
    for i, (dx, dz, size) in enumerate(((0.27, 0.2, 0.125), (0.36, 0.02, 0.13), (0.36, -0.17, 0.115))):
        mane.egg((hx + dx, hy + 0.1, hz + dz), size, colors[i + 1], blend=0.01)
    mane.limb([at(0.48, 0.05, 0.38), at(0.66, 0.07, 0.46), at(0.8, 0.07, 0.32)], [0.055, 0.1, 0.055], colors[3], 0.01)
    mane.limb([at(0.48, 0, 0.34), at(0.63, 0, 0.35), at(0.7, 0, 0.16)], [0.06, 0.105, 0.055], colors[0], 0.01)
    mane.build()
    neck_at(0.43, 0.18, 0.18, hy + 0.05, hx + 0.02, head=(hx, hy))


def moon_rabbit():
    """초승달을 타고 놀러 온 달토끼. 귀가 달빛처럼 길게 늘어졌다."""
    fur, inner = "#e6ddf6", "#b39be6"
    moon = dough("#ffd45e", 0.05)
    arc_points = [(math.cos(math.radians(a)) * 0.5, 0.03, 0.55 + math.sin(math.radians(a)) * 0.45) for a in range(172, 370, 14)]
    moon.limb(arc_points, [0.035, 0.06, 0.1, 0.13, 0.15, 0.16, 0.163, 0.16, 0.15, 0.13, 0.1, 0.06, 0.035, 0.025], steps=6)
    moon.build()
    body = dough(fur)
    body.egg((0, 0.0, 0.4), (0.2, 0.18, 0.18), power=2.3)
    for side in (-1, 1):
        body.limb([(side * 0.18, 0.02, 0.92), (side * 0.37, 0.01, 0.93), (side * 0.47, -0.03, 0.75), (side * 0.45, -0.07, 0.56)], [0.08, 0.095, 0.115, 0.1], blend=0.02, flat=(1, 0.7, 1))
        body.limb([(side * 0.09, -0.1, 0.33), (side * 0.13, -0.27, 0.3)], [0.08, 0.085], blend=0.02)
        body.limb([(side * 0.16, -0.05, 0.48), (side * 0.07, -0.2, 0.43)], [0.052, 0.058], blend=0.02)
    body.egg((0, -0.03, 0.75), (0.365, 0.31, 0.265), taper=-0.06, power=2.4, blend=0.012)
    body.build()
    front = body.face((0, 0, 0))
    for side in (-1, 1):
        stroke(front, [(side * 0.47, 0.78), (side * 0.455, 0.57)], [0.04, 0.056], inner, 0.0, high=0.2)
        plate(front, side * 0.13, 0.3, 0.045, 0.045, inner, lift=0.008, seg=24, rings=3)
    head = body.face((0, 0, 0.75))
    dots(head, 0.17, -0.02, 0.044)
    mouth(head, -0.075, 0.05)
    blush(head, 0.25, -0.09, 0.055, "#ff9dbb")
    prism(star_outline(0.075, 0.044), 0.05, "#ffd24f", pos=tuple(head.on(0.0, 0.15, 0.006)), rot=(-26, 0, 0), bevel=0.018, gloss=True)
    neck_at(0.47, 0.19, 0.17, -0.01)


# ---------------------------------------------------------------- 밀어내기: 간식 친구들
def bread():
    """갓 구운 채로 폭 잠든 식빵. 머리 위에서 버터가 녹는다."""
    crust, inside = "#d4904f", "#ffe9c6"
    loaf = dough(crust)
    loaf.box((0, 0.03, 0.36), (0.72, 0.36, 0.56), radius=0.15)
    slab = dough(inside)
    slab.box((0, -0.1, 0.375), (0.56, 0.2, 0.43), radius=0.09)
    for side in (-1, 1):
        loaf.egg((side * 0.19, 0.03, 0.64), (0.24, 0.18, 0.175), power=2.3)
        slab.egg((side * 0.155, -0.1, 0.61), (0.175, 0.1, 0.13), power=2.3)
        loaf.egg((side * 0.17, -0.1, 0.055), (0.1, 0.135, 0.068), blend=0.02, power=2.3)
        loaf.limb([(side * 0.34, 0.0, 0.36), (side * 0.43, -0.08, 0.25)], [0.062, 0.07], blend=0.02)
    loaf.build()
    slab.build()
    front = slab.face((0, 0, 0.44))
    shut(front, 0.155, 0.0, 0.05, "down", DOT, 0.22)
    lips(front, -0.08, 0.032, "o")
    blush(front, 0.205, -0.085, 0.055, "#ff9a78")
    butter = dough("#ffd64f", 0.05, 0.018)
    butter.box((0.12, 0.0, 0.83), (0.28, 0.28, 0.12), radius=0.05, rot=(0, 10, 12)).egg((0.13, -0.02, 0.785), (0.2, 0.2, 0.055), rot=(0, 10, 0))
    butter.limb([(0.09, -0.15, 0.785), (0.09, -0.215, 0.72), (0.09, -0.225, 0.65)], [0.055, 0.046, 0.052], blend=0.03)
    butter.build(gloss=True)
    neck_at(0.2, 0.38, 0.22, 0.02)


def strawberry():
    """부끄럼쟁이 딸기. 잎사귀 모자를 푹 눌러썼다."""
    red, leaf = "#f4596a", "#74b856"
    berry = dough(red)
    berry.egg((0, 0, 0.46), (0.4, 0.36, 0.385), taper=0.22, power=2.25)
    for side in (-1, 1):
        berry.egg((side * 0.12, -0.05, 0.055), (0.095, 0.125, 0.066), blend=0.02, power=2.3)
        berry.limb([(side * 0.33, -0.08, 0.4), (side * 0.33, -0.24, 0.3)], [0.058, 0.066], blend=0.02)
    berry.build()
    front = berry.face((0, 0, 0.46))
    for x, z in ((-0.31, 0.13), (-0.12, 0.17), (0.12, 0.17), (0.31, 0.13), (-0.11, -0.22), (0.11, -0.22), (0, -0.3)):
        patch(front, x, z, 0.018, 0.028, "#ffe49a", lift=0.01, seg=14, rings=3)
    dots(front, 0.165, 0.0)
    mouth(front, -0.075, 0.042, "smile")
    blush(front, 0.265, -0.07, 0.058, "#c9304d")
    top = dough(leaf, 0.03)
    top.egg((0, 0, 0.83), (0.2, 0.18, 0.055))
    for i in range(5):
        a = i / 5 * math.tau - math.pi / 2
        dx, dy = math.cos(a), math.sin(a)
        top.limb([(dx * 0.1, dy * 0.09, 0.83), (dx * 0.28, dy * 0.25, 0.835), (dx * 0.42, dy * 0.38, 0.74)], [0.1, 0.13, 0.05], flat=(1, 1, 0.5), blend=0.02)
    top.limb([(0, 0, 0.84), (0.03, 0, 0.97)], [0.045, 0.05], blend=0.03)
    top.build()
    neck_at(0.24, 0.3, 0.27)


def pudding():
    """접시 위에서 출렁이는 푸딩. 캐러멜은 모자가 아니라 머리 모양이다."""
    cream, caramel = "#ffd98c", "#a8602c"
    Skin((0, 0, 0.04), (0.54, 0.5, 0.04), puffy(2.6)).build("#fbf7f3", 44, True)
    body = dough(cream)
    body.turned((0, 0, 0.34), (0.44, 0.41, 0.31), cone(1.0, 0.78, 5))
    for side in (-1, 1):
        body.egg((side * 0.4, -0.12, 0.27), (0.06, 0.075, 0.06), blend=0.02)
    body.build()
    # 물결치며 흘러내린 캐러멜
    hair = dough(caramel, 0.03)
    hair.turned((0, 0, 0.375), (0.455, 0.425, 0.31), cone(1.0, 0.78, 5), trim=hem(0.56, 0.1, 8, 12), edge=0.045)
    hair.limb([(0.0, 0, 0.66), (0.02, 0, 0.76), (0.1, 0, 0.79)], [0.09, 0.06, 0.042], blend=0.04)
    hair.build(gloss=True)
    front = body.face((0, 0, 0.3))
    dots(front, 0.17, 0.0)
    mouth(front, -0.055, 0.05)
    blush(front, 0.26, -0.065, 0.058, "#ff9a6b")
    neck_at(0.16, 0.42, 0.39)


def donut():
    """구멍으로 세상을 보는 도넛. 딸기 설탕옷을 입었다."""
    bread_color, icing = "#e2a663", "#ff93b4"
    body = dough(bread_color)
    body.donut((0, 0.03, 0.48), 0.265, 0.19)
    for side in (-1, 1):
        body.egg((side * 0.15, -0.06, 0.055), (0.095, 0.125, 0.066), blend=0.02, power=2.3)
        body.limb([(side * 0.4, 0.02, 0.4), (side * 0.5, -0.05, 0.31)], [0.058, 0.066], blend=0.02)
    body.build()
    glaze = dough(icing)
    glaze.donut((0, -0.025, 0.48), 0.265, 0.182, trim=lambda p: (p[:, 1] - 0.0 - 0.028 * np.sin(np.arctan2(p[:, 2] - 0.48, p[:, 0]) * 8)) * 0.8)
    glaze.build(gloss=True)
    front = glaze.face((0, 0, 0.48))
    colors = ("#fff8ee", "#ffe05c", "#8fe0c0", "#8fc8ff")
    for i, turn in enumerate((-14, 22, 56, 90, 124, 158, 194)):
        a, far = math.radians(turn), 0.265 + (0.05 if i % 2 else -0.045)
        x, z, way = math.cos(a) * far, math.sin(a) * far, math.radians(turn * 2.3 + 30)
        stroke(front, [(x - math.cos(way) * 0.022, z - math.sin(way) * 0.022), (x + math.cos(way) * 0.022, z + math.sin(way) * 0.022)], 0.018, colors[i % 4], gloss=True, high=0.8)
    dots(front, 0.165, -0.225)
    mouth(front, -0.3, 0.045)
    blush(front, 0.25, -0.275, 0.05, "#f2557f")
    neck_at(0.12, 0.22, 0.17, 0.0)


def ice_cream():
    """절대 녹지 않는 아이스크림. 딸기와 우유를 돌돌 말아 올렸다."""
    cone_color, line, cream, pink = "#e0a45c", "#b9783a", "#fff3e2", "#ffb0bf"
    shell = Skin((0, 0, 0.27), (0.29, 0.29, 0.27), cone(0.42, 0.98, 12))
    shell.build(cone_color, 40)
    belt(shell, 0.22, 0.055, "#cf8f48", lift=0.03, seg=40)
    for turn in (24, -24):
        for x in (-0.13, 0.0, 0.13):
            stroke(shell, [(x - 0.05 * turn / 24, -0.2), (x, -0.03), (x + 0.05 * turn / 24, 0.14)], 0.011, line, 0.0)
    swirl_ = dough(cream, 0.03)
    swirl_.egg((0, 0, 0.69), (0.41, 0.37, 0.225), power=2.35).egg((0.01, 0, 0.92), (0.285, 0.26, 0.135), pink, blend=0.012, power=2.3).egg((0.0, 0, 1.06), (0.175, 0.16, 0.1), blend=0.012, power=2.3)
    swirl_.limb([(0.0, 0, 1.09), (0.02, 0, 1.19), (0.09, 0, 1.23)], [0.1, 0.06, 0.04], pink, 0.012)
    swirl_.build()
    front = swirl_.face((0, 0, 0.67))
    dots(front, 0.17, 0.02)
    mouth(front, -0.05, 0.048)
    blush(front, 0.265, -0.045, 0.058, PINK)
    neck_at(0.49, 0.31, 0.29)


def cake():
    """생일 노래를 흥얼거리는 조각 케이크. 커다란 딸기를 이고 있다."""
    sponge, cream, red = "#ffcf7a", "#fff6ea", "#f4596a"
    body = dough(sponge, 0.02)
    body.box((0, 0, 0.32), (0.78, 0.58, 0.54), radius=0.1)
    body.layer(lambda p: np.abs(p[:, 2] - 0.2) - 0.045, "#ff9fae", 0.014)
    for side in (-1, 1):
        body.egg((side * 0.17, -0.2, 0.05), (0.095, 0.13, 0.062), "#f0b45e", blend=0.006, power=2.3)
        body.limb([(side * 0.37, -0.04, 0.38), (side * 0.47, -0.11, 0.29)], [0.055, 0.064], blend=0.01)
    body.build()
    # 물결치며 흘러내린 크림
    top = dough(cream, 0.03)
    top.box((0, 0, 0.5), (0.83, 0.63, 0.36), radius=0.12, trim=lambda p: (0.565 + 0.035 * np.sin((p[:, 0] + p[:, 1]) * 21) - p[:, 2]) * 0.8)
    top.egg((0, 0, 0.7), (0.24, 0.22, 0.085), blend=0.03)
    top.build()
    berry = dough(red)
    berry.egg((0, 0, 0.88), (0.17, 0.165, 0.165), taper=-0.22, power=2.2)
    berry.build()
    leaf = dough("#74b856", 0.02, 0.018)
    for i in range(5):
        a = i / 5 * math.tau - math.pi / 2
        leaf.limb([(0, 0, 1.04), (math.cos(a) * 0.1, math.sin(a) * 0.1, 1.0)], [0.035, 0.03], flat=(1, 1, 0.7))
    leaf.build()
    front = body.face((0, 0, 0.4))
    shut(front, 0.18, 0.0, 0.05, "up", DOT, 0.22)
    lips(front, -0.045, 0.042, "laugh")
    blush(front, 0.275, -0.055, 0.052, "#ff8a6b")
    neck_at(0.12, 0.42, 0.31)


def macaron():
    """설탕 왕관을 쓴 마카롱 나라의 왕"""
    shell, cream, gold = "#cbb2ee", "#fff0d6", "#ffc83d"
    for edge, high, flip in ((0.32, 0.28, -1), (0.42, 0.42, 1)):
        half = dough(shell, 0.02)
        half.turned((0, 0, edge), (0.45, 0.42, high), puffy(2.5), trim=lambda p, edge=edge, flip=flip: (edge - p[:, 2]) * flip)
        for i in range(16):
            a = i / 16 * math.tau + 0.1
            half.egg((math.cos(a) * 0.42, math.sin(a) * 0.39, edge + flip * 0.03), (0.095, 0.095, 0.052), blend=0.012)
        half.build()
        if flip > 0:
            front = half.face((0, 0, 0.62))
    filling = dough(cream, 0.03)
    filling.turned((0, 0, 0.37), (0.45, 0.42, 0.1), puffy(4))
    filling.build()
    dots(front, 0.175, 0.02)
    mouth(front, -0.05, 0.05)
    blush(front, 0.275, -0.05, 0.058, "#ff8fb0")
    crown_ = dough(gold, 0.02, 0.016)
    crown_.turned((0, 0, 0.87), (0.17, 0.165, 0.065), lambda z: 1.0)
    for i in range(5):
        a = i / 5 * math.tau - math.pi / 2
        crown_.limb([(math.cos(a) * 0.14, math.sin(a) * 0.135, 0.9), (math.cos(a) * 0.17, math.sin(a) * 0.165, 1.0)], [0.07, 0.03])
    crown_.build(gloss=True)
    patch(crown_.face((0, 0, 0)), 0, 0.885, 0.034, 0.034, "#f4596a", lift=0.02, seg=18, rings=4, gloss=True)
    neck_at(0.37, 0.45, 0.42)


def star_candy():
    """은하수를 끓여서 굳힌 별사탕. 분홍에서 하늘빛으로 물들었다."""
    body = dough("#ffffff", 0.05)
    body.egg((0, 0, 0.47), 0.32)
    # 고르게 돋은 뿔. 얼굴 자리는 비운다.
    for x, y, z in scatter(20):
        if y < -0.5 and abs(x) < 0.72 and -0.5 < z < 0.45:
            continue
        body.limb([(x * 0.27, y * 0.27, 0.47 + z * 0.27), (x * 0.375, y * 0.375, 0.47 + z * 0.375)], [0.125, 0.085], blend=0.025)
    for side in (-1, 1):
        body.egg((side * 0.13, -0.1, 0.055), (0.095, 0.125, 0.066), blend=0.02, power=2.3)
    shades = ("#7fb0f7", "#ad92f0", "#ff96c0", "#ffd97a")

    def night(points):
        result = []
        for z in points[:, 2]:
            t = min(2.999, max(0.0, (z - 0.05) / 0.82 * 3))
            result.append(mix(shades[int(t)], shades[int(t) + 1], t - int(t)))
        return result

    body.build(paint=night)
    front = body.face((0, 0, 0.47))
    dots(front, 0.145, -0.005)
    lips(front, -0.065, 0.04, "laugh")
    blush(front, 0.22, -0.08, 0.05, "#ff6f9f")
    neck_at(0.2, 0.25, 0.25)


# ---------------------------------------------------------------- 빨래집게: 바다 친구들
def octopus():
    """하이파이브를 기다리는 문어. 다리 하나를 번쩍 들었다."""
    red, pale = "#f4735f", "#ffc4b0"
    body = dough(red)
    body.egg((0, 0, 0.23), (0.27, 0.26, 0.15), power=2.3)
    for turn, reach in ((-150, 0.4), (-112, 0.37), (-68, 0.37), (30, 0.36), (90, 0.36), (150, 0.36)):
        a = math.radians(turn)
        dx, dy = math.cos(a), math.sin(a)
        body.limb([(dx * 0.14, dy * 0.14, 0.2), (dx * reach * 0.8, dy * reach * 0.8, 0.085), (dx * reach * 1.1, dy * reach * 1.1, 0.09), (dx * reach * 1.22, dy * reach * 1.22, 0.16)], [0.11, 0.1, 0.085, 0.062], blend=0.015)
    body.limb([(0.18, -0.06, 0.22), (0.44, -0.1, 0.19), (0.56, -0.1, 0.36), (0.53, -0.1, 0.55)], [0.1, 0.1, 0.095, 0.078], blend=0.015)
    body.egg((0, 0.01, 0.57), (0.42, 0.37, 0.33), power=2.3, blend=0.03)
    body.build()
    front = body.face((0, 0, 0))
    for x, z, size in ((0.545, 0.53, 0.036), (0.565, 0.42, 0.034), (0.525, 0.31, 0.03)):
        patch(front, x, z, size, size, pale, lift=0.012, seg=20, rings=3)
    head = body.face((0, 0, 0.54))
    dots(head, 0.185, 0.0, 0.05)
    # 뾰족 내민 입
    spot = Vector(head.on(0, -0.07, 0.006))
    ring(tuple(spot), 0.036, 0.024, pale, rot=(80, 0, 0), seg=24, sides=12)
    blush(head, 0.285, -0.08, 0.062, "#d93c48")
    neck_at(0.29, 0.28, 0.27)


def crab():
    """가위만 내는 꽃게. 커다란 집게를 번쩍 들었다."""
    red, pale = "#f2604c", "#ffd9bd"
    body = dough(red)
    for side in (-1, 1):
        for x, y in ((0.3, -0.12), (0.38, 0.02), (0.32, 0.15)):
            body.limb([(side * x, y, 0.2), (side * (x + 0.15), y * 1.2, 0.07)], [0.06, 0.058], blend=0.015)
        body.limb([(side * 0.34, -0.04, 0.38), (side * 0.52, -0.08, 0.46)], [0.07, 0.075], blend=0.02)
        body.egg((side * 0.56, -0.09, 0.62), (0.16, 0.11, 0.17), blend=0.015, power=2.2)
        # 벌린 집게의 틈
        body.egg((side * 0.52, -0.09, 0.82), (0.045, 0.2, 0.15), rot=(0, side * -12, 0), blend=0.02, carve=True)
        body.limb([(side * 0.15, -0.04, 0.48), (side * 0.165, -0.06, 0.6)], [0.045, 0.045], blend=0.02)
    body.egg((0, 0, 0.32), (0.43, 0.32, 0.24), power=2.4, blend=0.015)
    body.egg((0, -0.075, 0.2), (0.33, 0.25, 0.14), pale, blend=0.004, power=2.4)
    for side in (-1, 1):
        body.egg((side * 0.165, -0.07, 0.68), 0.095, "#fdf8f1", blend=0.004)
    body.build()
    head = body.face((0, 0, 0.68))
    dots(head, 0.16, 0.0, 0.044)
    front = body.face((0, 0, 0.38))
    mouth(front, 0.0, 0.055)
    blush(front, 0.2, 0.0, 0.058, "#c92f3c")
    neck_at(0.2, 0.4, 0.28, head=(0, 0))


def penguin():
    """멋으로 목도리를 두른 펭귄. 짧은 날개를 파닥인다."""
    navy, white, bill, red = "#7a93b8", CREAM, "#ffae2b", "#f0705f"
    body = dough(navy)
    body.turned((0, 0, 0.47), (0.4, 0.36, 0.45), lambda z: max(0.0, 1 - abs((z + 0.35) / (1.35 if z > -0.35 else 0.65)) ** 2.5) ** (1 / 2.3))
    body.layer([oval(0, 0.27, 0.29, 0.26, power=2.3), oval(-0.145, 0.64, 0.17, 0.17), oval(0.145, 0.64, 0.17, 0.17)], white, 0.012)
    for side in (-1, 1):
        body.limb([(side * 0.33, 0.02, 0.5), (side * 0.45, 0.0, 0.36), (side * 0.5, -0.01, 0.27)], [0.055, 0.075, 0.058], blend=0.02, flat=(1, 0.75, 1))
    claws(body, 0.14, -0.2, 0.1, bill)
    body.build()
    head = body.face((0, 0, 0.65))
    dots(head, 0.155, 0.0, 0.046)
    Skin(head.on(0, -0.04, 0.014), (0.072, 0.075, 0.042)).build(bill, 24)
    blush(head, 0.235, -0.075, 0.058, PINK)
    scarf = dough(red, 0.02)
    points = [(math.cos(a) * 0.365, math.sin(a) * 0.335, 0.465 + math.sin(a) * 0.025) for a in (i / 20 * math.tau for i in range(21))]
    scarf.limb(points, 0.068, steps=2)
    scarf.limb([(0.17, -0.3, 0.45), (0.21, -0.37, 0.34), (0.22, -0.385, 0.23)], [0.06, 0.078, 0.082], flat=(1, 0.6, 1), blend=0.012)
    scarf.build()
    neck_at(0.47, 0.36, 0.33, 0.0)


def jellyfish():
    """흐물흐물 떠다니며 조는 해파리"""
    lilac, frill = "#cdb3f2", "#f0e4ff"
    cap = dough(lilac)
    cap.egg((0, 0, 0.68), (0.45, 0.42, 0.37), power=2.3, trim=lambda p: 0.52 - p[:, 2], edge=0.05)
    cap.build()
    rim = dough(frill, 0.02)
    for i in range(10):
        a = i / 10 * math.tau + math.pi / 10
        rim.egg((math.cos(a) * 0.375, math.sin(a) * 0.35, 0.53), (0.15, 0.15, 0.09), blend=0.012)
    for i, (turn, reach) in enumerate(((-140, 0.25), (-90, 0.17), (-40, 0.25), (40, 0.24), (90, 0.18), (140, 0.24))):
        a = math.radians(turn)
        x, y = math.cos(a) * reach, math.sin(a) * reach
        rim.limb([(x, y, 0.5), (x * 1.12 + 0.045, y, 0.35), (x * 1.12 - 0.035, y, 0.2), (x * 1.2 + 0.04, y, 0.07)], [0.085, 0.084, 0.08, 0.07], ("#ffa9c4", "#a3bff5")[i % 2], 0.008)
    rim.build()
    front = cap.face((0, 0, 0.75))
    shut(front, 0.18, 0.0, 0.052, "down", DOT, 0.2)
    mouth(front, -0.085, 0.042, "smile")
    blush(front, 0.27, -0.075, 0.062, "#ff7fae")
    for x, z, size in ((-0.2, 0.2, 0.045), (-0.09, 0.265, 0.028)):
        patch(front, x, z, size, size * 0.8, frill, lift=0.01, seg=20, rings=3, turn=30)
    neck_at(0.5, 0.38, 0.36)


def turtle(turn=52):
    """천천히 웃는 거북이. 동그란 등딱지를 업고 아장아장 걷는다."""
    skin, shell, rim, spot = "#9ccf6a", "#4f9a78", "#f6dfa4", "#74bd97"
    at = rump(turn)
    body = dough(skin)
    body.egg(at(0.2, 0, 0.23), (0.34, 0.33, 0.13), power=2.3)
    for side in (-1, 1):
        for back in (-0.02, 0.42):
            body.limb([at(back, side * 0.2, 0.18), at(back - 0.02, side * 0.23, 0.08)], [0.09, 0.098], blend=0.015)
    body.limb([at(0.5, 0, 0.18), at(0.64, 0, 0.13)], [0.065, 0.04], blend=0.03)
    hx, hy, hz = at(-0.25, 0, 0.54)
    body.limb([at(-0.04, 0, 0.26), (hx, hy, hz - 0.1)], [0.15, 0.14], blend=0.03)
    body.egg((hx, hy, hz), (0.31, 0.27, 0.235), taper=-0.06, power=2.4, blend=0.015)
    body.build()
    cx, cy, _ = at(0.22, 0, 0)
    dome = dough(shell, 0.04)
    dome.egg((cx, cy, 0.33), (0.4, 0.39, 0.35), power=2.2, trim=lambda p: 0.28 - p[:, 2])
    dome.build()
    ring((cx, cy, 0.285), 0.36, 0.068, rim, seg=44, sides=14)
    for yaw, z, size in ((38, 0.47, 0.105), (-28, 0.45, 0.095), (92, 0.46, 0.1), (5, 0.62, 0.08), (75, 0.63, 0.08)):
        plate(dome.face((cx, cy, 0), yaw=yaw), 0, z, size, size * 0.85, spot, lift=0.014, seg=30, rings=4, power=3)
    head = body.face((hx, hy, hz))
    dots(head, 0.15, 0.0, 0.044)
    mouth(head, -0.075, 0.055, "wide", line=0.17)
    blush(head, 0.225, -0.07, 0.05, "#ff8f7a")
    neck_at(0.36, 0.16, 0.16, hy + 0.05, hx + 0.02, head=(hx, hy))


def whale():
    """바다가 그리워 물을 뿜는 고래"""
    blue, belly = "#6faada", "#fdf6ea"
    body = dough(blue)
    body.egg((0, 0, 0.37), (0.48, 0.46, 0.35), taper=-0.06, power=2.35)
    body.egg((0, -0.012, 0.36), (0.485, 0.465, 0.355), belly, taper=-0.06, power=2.35, blend=0.004, trim=lambda p: p[:, 2] - 0.235 - 0.04 * np.cos(p[:, 0] * 5), edge=0.02)
    body.limb([(0.1, 0.36, 0.36), (0.32, 0.5, 0.44), (0.45, 0.47, 0.62)], [0.18, 0.115, 0.08], blend=0.05)
    for side in (-1, 1):
        body.limb([(0.45, 0.47, 0.62), (0.45 + side * 0.14, 0.45, 0.74)], [0.075, 0.08], blend=0.03, flat=(1, 0.6, 1))
        body.limb([(side * 0.42, -0.1, 0.24), (side * 0.6, -0.15, 0.14)], [0.085, 0.075], blend=0.015, flat=(1, 1, 0.65))
    body.build()
    front = body.face((0, 0, 0.38))
    dots(front, 0.25, 0.0, 0.05)
    mouth(front, -0.045, 0.055, "smile")
    blush(front, 0.35, -0.07, 0.055, PINK)
    # 뿜어 올린 물
    water = dough("#bfe4fb", 0.03)
    water.limb([(0, 0, 0.7), (0, 0, 0.85)], [0.05, 0.05])
    for side in (-1, 1):
        water.limb([(0, 0, 0.84), (side * 0.1, 0, 0.97), (side * 0.22, 0, 0.9)], [0.05, 0.068, 0.075])
    water.build(gloss=True)
    neck_at(0.14, 0.42, 0.42)


def seahorse():
    """주황빛 갈기를 하루에 백 번 빗는 황금 해마"""
    gold, belly, mane_color = "#ffc64d", "#fff0c9", "#f7834f"
    body = dough(gold)
    body.limb([(0, 0.03, 0.7), (0.02, 0.05, 0.5), (0.03, 0.04, 0.33), (0.0, 0.02, 0.17), (-0.1, -0.02, 0.095), (-0.21, -0.04, 0.13), (-0.19, -0.04, 0.23)], [0.15, 0.22, 0.18, 0.12, 0.095, 0.08, 0.062])
    for side in (-1, 1):
        body.egg((side * 0.23, 0.02, 0.54), (0.105, 0.04, 0.09), mane_color, rot=(0, side * -30, 0), blend=0.006)
    for i, (x, z) in enumerate(((-0.03, 1.1), (0.13, 1.08), (0.25, 0.99), (0.31, 0.85), (0.28, 0.71))):
        body.egg((x, 0.02 + i * 0.035, z), (0.105, 0.1, 0.1), mane_color, blend=0.01)
    body.egg((0, 0, 0.84), (0.32, 0.28, 0.245), taper=-0.05, power=2.4, blend=0.012)
    body.limb([(0, -0.2, 0.79), (0, -0.33, 0.775)], [0.085, 0.075], blend=0.03)
    body.egg((0, -0.38, 0.775), (0.09, 0.05, 0.078), belly, blend=0.004)
    body.build()
    front = body.face((0, 0, 0))
    for z, wide in ((0.5, 0.125), (0.4, 0.12), (0.3, 0.095)):
        plate(front, 0.02, z, wide, 0.044, belly, power=3, seg=34, rings=4)
    head = body.face((0, 0, 0.84))
    dots(head, 0.175, 0.01, 0.045)
    blush(head, 0.245, -0.07, 0.05, "#ff8a5c")
    neck_at(0.63, 0.17, 0.17, 0.04, head=(0, 0.0))


def star_whale():
    """밤하늘을 헤엄치는 별고래. 꼬리를 하늘로 세우고 단잠에 빠졌다."""
    night, belly, gold = "#6660b8", "#cdc4f5", "#ffd24f"
    body = dough(night)
    body.egg((-0.05, -0.02, 0.33), (0.45, 0.39, 0.32), rot=(0, -8, 0), power=2.3)
    body.egg((-0.05, -0.03, 0.322), (0.455, 0.395, 0.325), belly, rot=(0, -8, 0), power=2.3, blend=0.004, trim=lambda p: p[:, 2] - 0.2 - 0.035 * np.cos((p[:, 0] + 0.06) * 6), edge=0.02)
    body.limb([(0.2, 0.08, 0.38), (0.45, 0.12, 0.5), (0.49, 0.1, 0.74), (0.43, 0.08, 0.9)], [0.22, 0.155, 0.1, 0.08], blend=0.05)
    for side in (-1, 1):
        body.limb([(0.43, 0.08, 0.9), (0.43 + side * 0.16, 0.06, 1.02)], [0.075, 0.08], blend=0.03, flat=(1, 0.6, 1))
    body.limb([(-0.4, -0.12, 0.22), (-0.57, -0.18, 0.12)], [0.085, 0.07], blend=0.015, flat=(1, 1, 0.65))
    body.limb([(0.26, -0.26, 0.2), (0.39, -0.4, 0.11)], [0.085, 0.07], blend=0.015, flat=(1, 1, 0.65))
    body.build()
    front = body.face((-0.07, 0, 0.36))
    shut(front, 0.2, 0.0, 0.052, "down", ink=DOT, line=0.2)
    mouth(front, -0.065, 0.044, "smile")
    blush(front, 0.29, -0.055, 0.055, "#ff7fb8")
    for x, z, size in ((-0.08, 0.185, 0.062), (0.17, 0.2, 0.042), (-0.27, 0.13, 0.038)):
        spot = Vector(front.on(x, z, 0.004))
        out = front.frame(*front.front(x, z))[2]
        prism(star_outline(size, size * 0.6), 0.034, gold, pos=tuple(spot), rot=(-math.degrees(math.asin(max(-1, min(1, out.z)))), 0, math.degrees(math.atan2(out.x, -out.y))), bevel=0.013, gloss=True)
    neck_at(0.12, 0.38, 0.34, -0.04, -0.06, head=(-0.07, -0.02))


# ---------------------------------------------------------------- 사격: 장난감 친구들
def duck():
    """맞아도 꽥 하고 웃어 주는 오리. 물 위에 뜬 듯 동그랗게 앉았다."""
    yellow, bill = "#ffd24f", "#ff9a3d"
    body = dough(yellow)
    body.egg((0, 0.07, 0.25), (0.37, 0.38, 0.25), power=2.3)
    body.limb([(0, 0.34, 0.3), (0, 0.5, 0.46)], [0.15, 0.055], blend=0.05)
    for side in (-1, 1):
        body.limb([(side * 0.31, 0.02, 0.33), (side * 0.43, 0.05, 0.31), (side * 0.51, 0.08, 0.4)], [0.095, 0.11, 0.06], blend=0.02, flat=(1, 0.6, 1))
    claws(body, 0.15, -0.3, 0.1, bill, z=0.045)
    body.egg((0, -0.03, 0.66), (0.36, 0.32, 0.29), taper=-0.05, power=2.35, blend=0.012)
    for x, top in ((-0.03, 1.01), (0.05, 1.04)):
        body.limb([(0, 0.0, 0.92), (x, 0.0, 0.98), (x * 2.6, 0.0, top)], [0.05, 0.045, 0.036], blend=0.02)
    body.build()
    head = body.face((0, 0, 0.66))
    dots(head, 0.175, 0.03, 0.048)
    lip = dough(bill, 0.02, 0.016)
    spot = Vector(head.on(0, -0.05, 0.0))
    lip.egg((0, spot.y - 0.03, spot.z + 0.012), (0.125, 0.115, 0.045), power=2.3).egg((0, spot.y - 0.012, spot.z - 0.034), (0.095, 0.085, 0.032), "#e87a2a", blend=0.004)
    lip.build()
    blush(head, 0.265, -0.055, 0.056, "#ff8f5c")
    neck_at(0.37, 0.24, 0.24, 0.0, head=(0, -0.03))


def frog():
    """폴짝 뛰고 싶은 걸 꾹 참는 개구리 왕자. 나비넥타이를 맸다."""
    green, pale, red = "#8ccb5e", "#f4f6cf", "#f0596a"
    body = dough(green)
    body.egg((0, 0.05, 0.2), (0.3, 0.27, 0.2), power=2.3)
    body.egg((0, -0.12, 0.2), (0.2, 0.135, 0.15), pale, blend=0.004)
    for side in (-1, 1):
        # 접은 뒷다리와 앞발
        body.egg((side * 0.36, 0.04, 0.16), (0.15, 0.21, 0.155), blend=0.02, power=2.2)
        body.egg((side * 0.4, -0.2, 0.05), (0.13, 0.12, 0.058), blend=0.015, power=2.3)
        body.limb([(side * 0.17, -0.12, 0.24), (side * 0.15, -0.28, 0.065)], [0.06, 0.07], blend=0.015)
        body.egg((side * 0.235, -0.03, 0.81), (0.145, 0.13, 0.135), blend=0.03)
        body.egg((side * 0.232, -0.095, 0.82), (0.105, 0.095, 0.105), "#fdf8f1", blend=0.004)
    body.egg((0, 0, 0.56), (0.45, 0.35, 0.265), taper=-0.05, power=2.45, blend=0.012)
    body.build()
    for side in (-1, 1):
        eye = body.face((0, 0, 0.82))
        bead(eye, side * 0.225, 0.0, 0.056, DOT, 0.2, 0.92, 0, 0.3, sink=False)
    front = body.face((0, 0, 0.56))
    mouth(front, 0.0, 0.12, "wide", line=0.09)
    blush(front, 0.31, -0.02, 0.065, "#ff8f8a")
    bow = dough(red, 0.02, 0.016)
    for side in (-1, 1):
        bow.limb([(side * 0.02, -0.265, 0.285), (side * 0.115, -0.265, 0.285)], [0.035, 0.066], flat=(1, 0.65, 1))
    bow.egg((0, -0.275, 0.285), (0.04, 0.04, 0.04), "#c93b50", blend=0.004)
    bow.build()
    neck_at(0.27, 0.27, 0.24, 0.02)


def ghost():
    """놀라게 하고 싶은데 다들 귀엽다고만 해서 시무룩한 꼬마 유령"""
    white, hat, band = "#f8f3f8", "#8f77cf", "#ffc94f"
    body = dough(white)
    body.egg((0, 0, 0.5), (0.39, 0.35, 0.46), taper=-0.1, power=2.4, trim=hem(0.12, 0.07, 7, 64), edge=0.06)
    body.limb([(0.3, 0.04, 0.24), (0.48, 0.06, 0.15), (0.59, 0.06, 0.21)], [0.14, 0.09, 0.045], blend=0.05)
    for side in (-1, 1):
        body.limb([(side * 0.35, -0.06, 0.46), (side * 0.46, -0.2, 0.42)], [0.075, 0.075], blend=0.02)
    body.build()
    head = body.face((0, 0, 0.6))
    dots(head, 0.165, 0.0, 0.05)
    brow(head, 0.17, 0.105, 0.045, -22, 0.017, "#6f6390")
    mouth(head, -0.1, 0.038, "pout")
    blush(head, 0.255, -0.07, 0.055, "#ff9fc0")
    cap = dough(hat, 0.03)
    cap.egg((0.06, 0, 0.925), (0.3, 0.28, 0.045), power=2.4)
    cap.limb([(0.06, 0, 0.93), (0.08, 0, 1.06), (0.14, 0, 1.19), (0.25, 0, 1.2)], [0.18, 0.13, 0.08, 0.05])
    cap.build()
    belt(Skin((0.065, 0, 0.985), (0.172, 0.172, 0.1), lambda z: 1.0 - 0.1 * z), 0.0, 0.03, band, lift=0.018, seg=30)
    neck_at(0.42, 0.38, 0.35, head=(0.06, 0))


def cactus():
    """솜 가시라 안아도 아프지 않은 선인장. 칭찬을 들으면 꽃이 핀다."""
    green, pot, spike = "#6fbd86", "#e8875a", "#fdf6d8"
    vase = dough(pot, 0.02)
    vase.turned((0, 0, 0.15), (0.3, 0.3, 0.15), cone(0.8, 0.98, 10))
    vase.turned((0, 0, 0.29), (0.36, 0.35, 0.065), puffy(3.2), blend=0.01)
    vase.build()
    body = dough(green)
    body.egg((0, 0, 0.64), (0.33, 0.3, 0.37), power=2.35)
    body.limb([(-0.27, 0, 0.52), (-0.47, 0, 0.54), (-0.49, 0, 0.73)], [0.095, 0.1, 0.1], blend=0.03)
    body.limb([(0.27, 0, 0.6), (0.46, 0, 0.63), (0.48, 0, 0.86)], [0.095, 0.1, 0.1], blend=0.03)
    body.build()
    front = body.face((0, 0, 0.64))
    for x, z in ((-0.17, 0.2), (0.0, 0.235), (0.17, 0.2), (-0.18, -0.16), (0.18, -0.16), (-0.49, 0.1), (0.48, 0.21)):
        for side in (-1, 1):
            stroke(front, [(x, z), (x + side * 0.022, z + 0.034)], 0.0115, spike, 0.0, high=0.8)
    dots(front, 0.15, 0.02)
    mouth(front, -0.055, 0.045)
    blush(front, 0.225, -0.055, 0.054, "#ff8f7a")
    flower = dough("#ff86a8", 0.012, 0.016)
    for i in range(5):
        a = i / 5 * math.tau + math.pi / 2
        flower.egg((0.02 + math.cos(a) * 0.1, -0.03 + math.sin(a) * 0.09, 1.035), (0.082, 0.078, 0.05), blend=0.008)
    flower.egg((0.02, -0.035, 1.065), (0.062, 0.06, 0.045), "#ffd24f", blend=0.004)
    flower.build()
    neck_at(0.36, 0.28, 0.27)


def dino():
    """크앙! 하고 울지만 "꺄앙"으로 들리는 아기 공룡. 알껍데기를 아직 쓰고 있다."""
    mint, pale, spike = "#76c9b4", "#fdf1cd", "#ff9f57"
    body = dough(mint)
    body.egg((0, 0.04, 0.23), (0.26, 0.24, 0.23), taper=-0.14, power=2.3)
    body.limb([(0, 0.18, 0.14), (0.2, 0.34, 0.1), (0.42, 0.34, 0.13)], [0.16, 0.115, 0.05], blend=0.04)
    paws(body, 0.15, -0.13, 0.105, line="#4d9a86", blend=0.02)
    for side in (-1, 1):
        body.limb([(side * 0.21, -0.05, 0.35), (side * 0.34, -0.15, 0.4)], [0.06, 0.066], blend=0.015)
    body.egg((0, -0.01, 0.64), (0.4, 0.34, 0.285), taper=-0.06, power=2.4, blend=0.012)
    for y, z in ((0.34, 0.68), (0.33, 0.5), (0.28, 0.33)):
        body.egg((0, y, z), (0.045, 0.085, 0.085), spike, blend=0.006)
    body.build()
    toes(body)
    plate(body.face((0, 0, 0)), 0, 0.23, 0.145, 0.125, pale)
    head = body.face((0, 0, 0.62))
    dots(head, 0.185, 0.015, 0.048)
    lips(head, -0.075, 0.075, "roar")
    blush(head, 0.285, -0.065, 0.056, "#ff9486")
    # 톱니처럼 깨진 알껍데기
    egg_ = dough("#fbf3e6", 0.02, 0.018)
    egg_.egg((0, -0.005, 0.7), (0.43, 0.37, 0.32), power=2.4, trim=lambda p: (0.79 + 0.045 * np.abs(((np.arctan2(p[:, 1], p[:, 0]) / math.tau * 8 + 0.25) % 1) * 2 - 1) * 2 - p[:, 2]) * 0.85, edge=0.02)
    egg_.build()
    neck_at(0.34, 0.22, 0.21, 0.02)


def robot():
    """포옹을 배우는 꼬마 로봇. 두 팔을 벌리고 기다린다."""
    blue, screen, red = "#9fc3e8", "#36405f", "#ff8878"
    body = dough(blue, 0.02)
    body.box((0, 0, 0.27), (0.46, 0.36, 0.34), radius=0.13)
    body.limb([(0, 0, 0.38), (0, 0, 0.5)], 0.12)
    for side in (-1, 1):
        body.limb([(side * 0.2, 0, 0.34), (side * 0.36, -0.06, 0.36), (side * 0.45, -0.12, 0.46)], [0.062, 0.062, 0.062], blend=0.012)
        body.egg((side * 0.47, -0.13, 0.5), 0.092, red, blend=0.004)
        body.egg((side * 0.13, -0.05, 0.065), (0.115, 0.15, 0.075), red, blend=0.004, power=2.5)
        body.egg((side * 0.41, 0, 0.7), (0.07, 0.115, 0.115), red, blend=0.004, power=2.4)
    body.box((0, 0, 0.7), (0.82, 0.56, 0.48), radius=0.17, blend=0.012)
    body.build()
    front = body.face((0, 0, 0.7))
    plate(front, 0, 0, 0.31, 0.165, screen, lift=0.016, power=4, gloss=True, seg=56)
    for side in (-1, 1):
        lib._eyes.append(Vector(front.on(side * 0.14, 0.015, 0.02)))
        patch(front, side * 0.14, 0.02, 0.036, 0.052, "#9ff2df", lift=0.012, seg=22, rings=4, base=0.013, floating=True, gloss=True)
        patch(front, side * 0.215, -0.065, 0.036, 0.022, "#ff8fa8", lift=0.006, seg=18, rings=2, base=0.013, floating=True)
    lips(front, -0.055, 0.042, "smile", ink="#9ff2df", line=0.26, out=0.02)
    prism(heart_outline(0.085), 0.06, "#ff6f7d", pos=(0, -0.175, 0.29), bevel=0.022, gloss=True)
    tube([(0, 0, 0.92), (0, 0, 1.05)], 0.024, "#7fa3cc", sides=12)
    ball((0, 0, 1.1), (0.078,) * 3, "#ffc94f", gloss=True, seg=22)
    neck_at(0.44, 0.14, 0.14)


def dragon():
    """모아 둔 금화를 꼭 끌어안은 꼬마 용. 불 대신 따뜻한 바람을 분다."""
    red, pale, gold, wing = "#ee7470", "#ffe9c2", "#ffc83d", "#ffb05c"
    body = dough(red)
    for side in (-1, 1):
        # 동그란 날개
        body.limb([(side * 0.14, 0.24, 0.42), (side * 0.45, 0.32, 0.62)], [0.06, 0.13], wing, 0.006, flat=(1, 0.42, 1))
        body.limb([(side * 0.14, 0.24, 0.4), (side * 0.5, 0.32, 0.42)], [0.06, 0.105], wing, 0.012, flat=(1, 0.42, 1))
    body.egg((0, 0.05, 0.24), (0.27, 0.25, 0.24), taper=-0.14, power=2.3, blend=0.012)
    body.limb([(0.05, 0.2, 0.14), (0.32, 0.26, 0.1), (0.48, 0.12, 0.1), (0.5, -0.02, 0.17)], [0.15, 0.115, 0.085, 0.045], blend=0.03)
    paws(body, 0.18, -0.2, 0.105, line="#b3433f", blend=0.02)
    for side in (-1, 1):
        body.limb([(side * 0.21, 0.02, 0.9), (side * 0.27, 0.03, 1.02), (side * 0.25, 0.04, 1.12)], [0.075, 0.058, 0.034], pale, 0.006)
        # 지느러미 같은 귀
        for to_x, to_z in ((0.5, 0.79), (0.52, 0.67), (0.46, 0.57)):
            body.limb([(side * 0.34, 0.04, 0.68), (side * to_x, 0.06, to_z)], [0.06, 0.048], wing, 0.01, flat=(1, 0.5, 1))
    for y, z, size in ((-0.1, 0.95, 0.055), (0.05, 0.97, 0.07), (0.2, 0.91, 0.07), (0.3, 0.78, 0.065)):
        body.egg((0, y, z), (0.04, size, size), wing, blend=0.006)
    body.egg((0, 0, 0.67), (0.4, 0.33, 0.275), taper=-0.06, power=2.4, blend=0.012)
    body.egg((0, -0.27, 0.585), (0.17, 0.1, 0.09), "#ffa79b", blend=0.006, power=2.3)
    for side in (-1, 1):
        body.limb([(side * 0.21, 0.0, 0.38), (side * 0.27, -0.2, 0.33), (side * 0.17, -0.335, 0.29)], [0.062, 0.066, 0.068], blend=0.015)
    body.build()
    toes(body)
    head = body.face((0, 0, 0.67))
    dots(head, 0.19, 0.02, 0.048)
    for side in (-1, 1):
        patch(head, side * 0.05, -0.045, 0.014, 0.016, "#c25a50", lift=0.004, seg=12, rings=2)
    mouth(head, -0.105, 0.05, "smile")
    blush(head, 0.285, -0.06, 0.055, "#d6383f")
    Skin((0, -0.31, 0.245), (0.18, 0.18, 0.055), puffy(3.4), (82, 0, 0)).build(gold, 40, True)
    prism(star_outline(0.1, 0.06), 0.034, "#fff0b0", pos=(0, -0.365, 0.253), rot=(-8, 0, 0), bevel=0.013, gloss=True)
    neck_at(0.38, 0.26, 0.26, 0.0)


def alien():
    """사격 기계를 우주선인 줄 알고 탄 외계인. 손을 흔들며 출발을 기다린다."""
    green, ship, trim_ = "#a9dc7f", "#a894e0", "#d6c9f7"
    plate_ = Skin((0, 0, 0.14), (0.57, 0.54, 0.14), lambda z: max(0.0, 1 - abs(z) ** 1.8) ** 0.7)
    plate_.build(ship, 48)
    Skin((0, 0, 0.225), (0.34, 0.32, 0.07), puffy(2.6)).build(trim_, 40)
    for i in range(8):
        a = i / 8 * math.tau - math.pi / 2 + 0.2
        ball((math.cos(a) * 0.46, math.sin(a) * 0.435, 0.185), (0.046, 0.046, 0.036), ("#ffd24f", "#ff8fb0", "#7fdcc0")[i % 3], gloss=True, seg=16)
    body = dough(green)
    body.egg((0, 0, 0.33), (0.18, 0.17, 0.16), power=2.3)
    body.limb([(-0.14, -0.02, 0.38), (-0.28, -0.13, 0.31)], [0.055, 0.066], blend=0.015)
    body.limb([(0.14, -0.02, 0.38), (0.34, -0.08, 0.37), (0.44, -0.1, 0.52)], [0.055, 0.058, 0.07], blend=0.015)
    for side in (-1, 1):
        body.limb([(side * 0.14, 0, 0.96), (side * 0.2, 0, 1.1)], [0.034, 0.03], blend=0.02)
        body.egg((side * 0.21, 0, 1.14), 0.068, "#ffd24f", blend=0.004)
    body.egg((0, -0.01, 0.73), (0.41, 0.34, 0.29), taper=0.1, power=2.35, blend=0.012)
    body.build()
    head = body.face((0, 0, 0.71))
    for side in (-1, 1):
        bead(head, side * 0.175, 0.0, 0.09, DOT, 0.16, 0.74, side * -16, 0.24, sink=False)
    mouth(head, -0.125, 0.036, "smile", line=0.24)
    blush(head, 0.28, -0.1, 0.05, "#ff8f8a")
    neck_at(0.42, 0.15, 0.14)


# ---------------------------------------------------------------- 윷놀이: 말판 친구들
def pig():
    """누구보다 자신 있게 한 칸을 걷는, 공처럼 동그란 아기 돼지"""
    pink, deep = "#ffb3b5", "#f58a94"
    body = dough(pink)
    body.egg((0, 0, 0.44), (0.44, 0.41, 0.385), power=2.3)
    for side in (-1, 1):
        for y in (-0.15, 0.18):
            body.limb([(side * 0.19, y, 0.16), (side * 0.2, y * 1.1, 0.08)], [0.095, 0.095], blend=0.015)
            body.egg((side * 0.2, y * 1.1, 0.04), (0.1, 0.1, 0.045), deep, blend=0.004, power=2.6)
        body.limb([(side * 0.23, -0.03, 0.75), (side * 0.32, -0.1, 0.88), (side * 0.38, -0.2, 0.8)], [0.12, 0.092, 0.042], blend=0.02, flat=(1, 0.65, 1))
    body.egg((0, -0.4, 0.42), (0.14, 0.07, 0.1), deep, blend=0.006, power=2.5)
    body.limb([(0, 0.38, 0.45), (0.07, 0.48, 0.5), (0.0, 0.52, 0.57), (-0.05, 0.5, 0.49)], [0.042, 0.04, 0.036, 0.03], blend=0.02)
    body.build()
    head = body.face((0, 0, 0.44))
    dots(head, 0.215, 0.04, 0.05)
    for side in (-1, 1):
        patch(head, side * 0.048, -0.018, 0.019, 0.032, "#b8505f", lift=0.004, seg=16, rings=3)
    mouth(head, -0.155, 0.042, "smile")
    blush(head, 0.31, -0.05, 0.064, "#f56f80")
    neck_at(0.2, 0.38, 0.36)


def sapsal():
    """털이 눈을 덮은 삽살개. 굵은 털 사이로 코와 혀만 보인다."""
    fur, light = "#dcc39c", "#f3e3c6"
    body = dough(fur, 0.03)
    body.egg((0, 0.03, 0.27), (0.34, 0.31, 0.27), power=2.3)
    # 바닥까지 늘어진 몸의 털
    for i in range(9):
        a = i / 9 * math.tau - math.pi / 2
        x, y = math.cos(a), math.sin(a)
        body.limb([(x * 0.24, 0.03 + y * 0.21, 0.38), (x * 0.36, 0.03 + y * 0.32, 0.2), (x * 0.38, 0.03 + y * 0.34, 0.065)], [0.11, 0.135, 0.075], blend=0.014)
    body.egg((0, 0, 0.66), (0.4, 0.34, 0.29), power=2.4, blend=0.012)
    # 귀와 정수리에서 눈을 덮고 내려온 털
    for side in (-1, 1):
        body.limb([(side * 0.26, 0.02, 0.86), (side * 0.43, 0.0, 0.7), (side * 0.45, -0.03, 0.44)], [0.11, 0.14, 0.09], light, 0.012)
    for side in (-1, 1):
        body.egg((side * 0.085, -0.33, 0.49), (0.115, 0.09, 0.09), light, blend=0.012)
    for x, low in ((-0.27, 0.55), (0.27, 0.55), (-0.145, 0.575), (0.145, 0.575), (0.0, 0.64)):
        body.limb([(x * 0.35, -0.02, 0.93), (x * 0.9, -0.25, 0.81), (x, -0.33 + abs(x) * 0.3, low)], [0.09, 0.125, 0.07], light, 0.012)
    body.build()
    head = body.face((0, 0, 0.62))
    # 눈은 털 속에 있어 보이지 않지만, 안경을 씌울 자리는 적어 둔다.
    for side in (-1, 1):
        lib._eyes.append(Vector(head.on(side * 0.15, 0.03, 0.01)))
    spot = Vector(head.on(0, -0.075, 0.0))
    ball((spot.x, spot.y - 0.02, spot.z), (0.068, 0.052, 0.05), DOT, gloss=True, seg=24)
    tongue = dough("#f57a8a", 0.02, 0.016)
    spot = Vector(head.on(0.0, -0.18, 0.0))
    tongue.limb([(0, spot.y + 0.02, spot.z + 0.02), (0, spot.y - 0.045, spot.z - 0.07)], [0.044, 0.054], flat=(1, 0.5, 1))
    tongue.build()
    neck_at(0.36, 0.34, 0.31, 0.02)


def sheep():
    """몇 칸 갔는지 세다가 웃는 양. 공처럼 둥근 털에 폭 파묻혔다."""
    wool, skin, dark = "#f9f1e6", "#ffd9c4", "#6b4d46"
    body = dough(wool, 0.05)
    body.egg((0, 0.03, 0.47), (0.36, 0.34, 0.36))
    for i, (x, y, z) in enumerate(scatter(44)):
        if y < -0.5 and -0.45 < z < 0.62 and abs(x) < 0.72:
            continue
        body.egg((x * 0.345, 0.03 + y * 0.325, 0.47 + z * 0.345), 0.092 + 0.022 * (i % 3), blend=0.028)
    body.layer(oval(0, 0.5, 0.265, 0.205, power=2.2), skin, 0.03)
    for x, z, size in ((-0.1, 0.735, 0.1), (0.07, 0.75, 0.115), (0.2, 0.7, 0.08), (-0.21, 0.68, 0.075)):
        body.egg((x, -0.26 + abs(x) * 0.3, z), size, blend=0.024)
    for side in (-1, 1):
        body.limb([(side * 0.27, -0.06, 0.68), (side * 0.41, -0.1, 0.67), (side * 0.5, -0.12, 0.62)], [0.05, 0.075, 0.05], skin, 0.01, flat=(1, 0.6, 1))
        body.limb([(side * 0.37, -0.06, 0.4), (side * 0.47, -0.09, 0.36)], [0.06, 0.062], skin, 0.01)
        body.egg((side * 0.5, -0.1, 0.345), (0.055, 0.066, 0.066), dark, blend=0.004)
        body.limb([(side * 0.13, -0.04, 0.12), (side * 0.13, -0.05, 0.07)], 0.078, skin, 0.01)
        body.egg((side * 0.13, -0.055, 0.045), (0.086, 0.095, 0.05), dark, blend=0.004, power=2.6)
    body.build()
    front = body.face((0, 0, 0))
    for side in (-1, 1):
        stroke(front, [(side * 0.36, 0.672), (side * 0.47, 0.64)], [0.03, 0.034], "#ff9f97", 0.0, high=0.22)
    head = body.face((0, 0, 0.5))
    dots(head, 0.13, 0.02, 0.044)
    nose(head, -0.02, 0.022, "#f5877d", "heart")
    mouth(head, -0.065, 0.045, "w", line=0.15, ink="#5b3a3a")
    blush(head, 0.185, -0.055, 0.056, "#ff8f86")
    neck_at(0.3, 0.38, 0.36, 0.03)


def calf():
    """웃을 때마다 방울이 딸랑거리는 송아지"""
    fur, white, spot_color, dark = "#fbf4ea", "#ffcfc0", "#a96f48", "#5d423a"
    at = rump(-44)
    body = dough(fur)
    body.limb([at(0.0, 0, 0.3), at(0.38, 0, 0.3)], [0.2, 0.205])
    for side in (-1, 1):
        for back in (-0.02, 0.42):
            body.limb([at(back, side * 0.115, 0.2), at(back, side * 0.12, 0.08)], [0.085, 0.084], blend=0.03)
            body.egg(at(back, side * 0.12, 0.045), (0.09, 0.09, 0.05), dark, blend=0.004, power=2.6)
    body.limb([at(0.55, 0, 0.38), at(0.7, 0, 0.3), at(0.71, 0, 0.18)], [0.035, 0.032, 0.03], blend=0.02)
    body.egg(at(0.71, 0, 0.15), (0.055, 0.055, 0.065), spot_color, blend=0.006)
    hx, hy, hz = at(-0.14, 0, 0.66)
    for side in (-1, 1):
        body.limb([(hx + side * 0.28, hy + 0.0, hz + 0.12), (hx + side * 0.47, hy - 0.03, hz + 0.09)], [0.075, 0.085], spot_color, 0.015, flat=(1, 0.6, 1))
        body.limb([(hx + side * 0.15, hy, hz + 0.22), (hx + side * 0.19, hy, hz + 0.35)], [0.06, 0.042], "#ffe2a0", 0.006)
    body.egg((hx, hy, hz), (0.36, 0.3, 0.265), taper=-0.02, power=2.4, blend=0.012)
    body.egg((hx, hy - 0.22, hz - 0.125), (0.24, 0.125, 0.115), white, blend=0.006, power=2.4)
    body.build()
    side_of = body.face((*at(0.3, 0, 0)[:2], 0), yaw=46)
    plate(side_of, 0.05, 0.37, 0.11, 0.095, spot_color, turn=20, seg=36)
    head = body.face((hx, hy, hz))
    plate(head, 0.17, 0.045, 0.115, 0.125, spot_color, turn=-14, lift=0.008)
    shut(head, 0.175, 0.03, 0.05, "up", DOT, 0.22, base=0.011)
    for side in (-1, 1):
        patch(head, side * 0.085, -0.08, 0.022, 0.026, "#e08f80", lift=0.004, seg=16, rings=2)
    mouth(head, -0.145, 0.05, "smile", ink=dark)
    blush(head, 0.285, -0.05, 0.05, PINK)
    bell = Skin((hx, hy - 0.15, 0.35), (0.085, 0.085, 0.078), puffy(2.4)).build("#ffc83d", 26, True)
    stroke(bell, [(-0.034, -0.014), (0.034, -0.014)], 0.011, "#a8742c", 0.0)
    neck_at(0.44, 0.2, 0.2, hy + 0.06, hx, head=(hx, hy))


def pony():
    """다섯 칸을 한숨에 달리는 조랑말. 네발이 땅에서 떠 있다."""
    fur, mane_color, white = "#c98a5a", "#6e4536", "#fdf1df"
    at = rump(62)
    body = dough(fur)
    body.limb([at(0.0, 0, 0.42), at(0.38, 0, 0.36)], [0.195, 0.2])
    for side in (-1, 1):
        body.limb([at(-0.02, side * 0.1, 0.34), at(-0.23, side * 0.115, 0.25), at(-0.31, side * 0.115, 0.16)], [0.088, 0.082, 0.078], blend=0.03)
        body.egg(at(-0.335, side * 0.115, 0.125), (0.085, 0.09, 0.068), mane_color, blend=0.004, power=2.4)
        body.limb([at(0.42, side * 0.1, 0.28), at(0.59, side * 0.115, 0.17), at(0.71, side * 0.115, 0.125)], [0.095, 0.082, 0.078], blend=0.03)
        body.egg(at(0.745, side * 0.115, 0.11), (0.085, 0.09, 0.068), mane_color, blend=0.004, power=2.4)
    hx, hy, hz = at(-0.18, 0, 0.77)
    for side in (-1, 1):
        body.limb([(hx + side * 0.19, hy + 0.02, hz + 0.18), (hx + side * 0.24, hy + 0.02, hz + 0.33)], [0.08, 0.036], blend=0.02, flat=(1, 0.65, 1))
    # 바람에 날리는 갈기와 꼬리
    for dx, dy, dz, size in ((0.19, 0.13, 0.22, 0.13), (0.3, 0.15, 0.06, 0.13), (0.33, 0.16, -0.12, 0.115)):
        body.egg((hx + dx, hy + dy, hz + dz), size, mane_color, blend=0.012)
    body.limb([at(0.52, 0, 0.42), at(0.74, 0, 0.54), at(0.96, 0, 0.42)], [0.06, 0.125, 0.05], mane_color, 0.008)
    body.egg((hx, hy, hz), (0.345, 0.285, 0.265), taper=-0.02, power=2.4, blend=0.012)
    body.egg((hx + 0.03, hy - 0.1, hz + 0.255), (0.14, 0.12, 0.09), mane_color, blend=0.008)
    body.egg((hx, hy - 0.21, hz - 0.12), (0.2, 0.125, 0.11), white, blend=0.006, power=2.4)
    body.build()
    head = body.face((hx, hy, hz))
    plate(head, 0, 0.085, 0.042, 0.085, white, seg=30, rings=4)
    dots(head, 0.18, 0.015, 0.047)
    for side in (-1, 1):
        patch(head, side * 0.065, -0.075, 0.018, 0.022, "#d0906f", lift=0.004, seg=16, rings=2)
    mouth(head, -0.135, 0.046, "smile")
    blush(head, 0.275, -0.06, 0.05, "#ff8a6b")
    neck_at(0.53, 0.18, 0.18, hy + 0.06, hx + 0.02, head=(hx, hy))


def tiger():
    """떡 하나 주면 안 잡아먹는, 갓 쓴 호랑이. 이마에 임금 왕 자가 있다."""
    fur, white, dark = "#ff9a3c", "#fdf5ea", "#3b3338"
    body = dough(fur)
    body.egg((0, 0.02, 0.22), (0.25, 0.21, 0.215), taper=-0.12, power=2.3)
    for side in (-1, 1):
        body.limb([(side * 0.21, 0.0, 0.34), (side * 0.27, -0.03, 0.2)], [0.055, 0.07], blend=0.02)
    paws(body, 0.125, -0.09, 0.098, line="#c96f22", blend=0.03)
    body.limb([(0.1, 0.17, 0.12), (0.34, 0.2, 0.12), (0.45, 0.15, 0.26)], [0.06, 0.062, 0.062], blend=0.03)
    body.egg((0.465, 0.14, 0.31), (0.068, 0.066, 0.068), dark, blend=0.004)
    tiger_head(body)
    body.build()
    toes(body)
    plate(body.face((0, 0, 0)), 0, 0.225, 0.12, 0.1, white)
    tiger_face(body)
    neck_at(0.31, 0.21, 0.19, 0.02)


def tiger_head(body):
    """호랑이의 머리. 격투 선수(make_fighters.py)도 이 머리를 쓴다."""
    for side in (-1, 1):
        body.egg((side * 0.335, 0.02, 0.83), (0.125, 0.07, 0.125), blend=0.02)
    body.egg((0, 0, 0.62), (0.43, 0.34, 0.285), taper=-0.04, power=2.5, blend=0.012)
    for side in (-1, 1):
        body.egg((side * 0.052, -0.33, 0.52), (0.07, 0.055, 0.058), "#fdf5ea", blend=0.004)


def tiger_face(body):
    white, dark = "#fdf5ea", "#3b3338"
    front = body.face((0, 0, 0))
    for side in (-1, 1):
        plate(front, side * 0.368, 0.878, 0.058, 0.058, white, lift=0.01, seg=30, rings=4)
        for z in (0.635, 0.545):
            stroke(front, [(side * 0.31, z), (side * 0.36, z + 0.004), (side * 0.41, z + 0.012)], [0.008, 0.022, 0.03], dark, high=0.6)
    head = body.face((0, 0, 0.62))
    for z, wide in ((0.185, 0.045), (0.135, 0.055), (0.085, 0.075)):
        stroke(head, [(-wide, z), (wide, z)], 0.0135, dark, high=0.7)
    stroke(head, [(0, 0.185), (0, 0.085)], 0.0125, dark, high=0.7)
    ringed(head, 0.185, -0.01, 0.052)
    ball((0, -0.365, 0.562), (0.04, 0.03, 0.028), dark, gloss=True, seg=20)
    # 비스듬히 얹은 갓
    hat = "#3a333c"
    Skin((0, 0.02, 0.9), (0.33, 0.31, 0.03), puffy(2.4), (3, -5, 0)).build(hat, 48, True)
    Skin((0.005, 0.025, 1.0), (0.165, 0.16, 0.125), cone(1.0, 0.86, 8), (3, -5, 0)).build(hat, 34, True)
    belt(Skin((0.005, 0.025, 1.0), (0.165, 0.16, 0.125), cone(1.0, 0.86, 8), (3, -5, 0)), -0.055, 0.022, "#c94f4a", lift=0.012, seg=34)


def phoenix():
    """불꽃 깃털을 부채처럼 펼친 봉황"""
    red, gold, bill, tip = "#e2624a", "#ffdf94", "#ff9f2e", "#fff3d6"
    fan = dough("#ffb3c9", 0.02)
    shades = ("#8f7fd6", "#6fb0e6", "#ffc94f", "#ff8fa8", "#7fcf9a")
    for turn, color in zip((-68, -34, 0, 34, 68), shades):
        a = math.radians(turn)
        dx, dz = math.sin(a), math.cos(a)
        fan.limb([(dx * 0.1, 0.22, 0.42 + dz * 0.1), (dx * 0.38, 0.28, 0.42 + dz * 0.42), (dx * 0.54, 0.29, 0.42 + dz * 0.64)], [0.06, 0.1, 0.145], color, 0.008, flat=(1, 0.42, 1))
    fan.build()
    back = fan.face((0, 0, 0))
    for turn in (-68, -34, 0, 34, 68):
        a = math.radians(turn)
        plate(back, math.sin(a) * 0.555, 0.42 + math.cos(a) * 0.66, 0.072, 0.072, tip, lift=0.014, seg=26, rings=3)
    body = dough(red)
    body.egg((0, 0, 0.36), (0.36, 0.32, 0.33), power=2.4, taper=-0.05)
    for side in (-1, 1):
        body.egg((side * 0.365, 0.0, 0.32), (0.075, 0.15, 0.18), rot=(0, side * -10, 0), blend=0.015)
    claws(body, 0.15, -0.2, 0.095, bill)
    # 물결치는 목깃까지 덮인 머리
    body.egg((0, 0, 0.61), (0.37, 0.33, 0.3), gold, blend=0.006, power=2.35, trim=hem(0.53, 0.085, 9, 0), edge=0.05)
    for x, z, size in ((-0.1, 0.98, 0.055), (0.0, 1.03, 0.066), (0.1, 0.98, 0.055)):
        body.limb([(x * 0.4, 0.0, 0.86), (x, 0.0, z)], [0.05, size], red, 0.006)
    body.build()
    head = body.face((0, 0, 0.66))
    dots(head, 0.165, 0.03, 0.048)
    beak = dough(bill, 0.03, 0.016)
    spot = Vector(head.on(0, -0.035, 0.0))
    beak.limb([(0, spot.y + 0.02, spot.z + 0.02), (0, spot.y - 0.075, spot.z - 0.005), (0, spot.y - 0.085, spot.z - 0.06)], [0.075, 0.058, 0.026], flat=(1.15, 1, 1))
    beak.build()
    blush(head, 0.25, -0.05, 0.055, "#ff8a6b")
    neck_at(0.42, 0.34, 0.31)


def haetae():
    """별을 먹고 자란 해태. 구름 같은 갈기를 두르고 든든하게 앉았다."""
    blue, pale, gold = "#959ce6", "#eeebfd", "#ffc83d"
    shades = ("#ffa3c0", "#ffd98a", "#9fd4f5")
    body = dough(blue)
    body.egg((0, 0.06, 0.24), (0.29, 0.28, 0.24), taper=-0.1, power=2.3)
    for side in (-1, 1):
        body.limb([(side * 0.15, -0.12, 0.3), (side * 0.16, -0.22, 0.09)], [0.09, 0.1], blend=0.02)
    paws(body, 0.16, -0.25, 0.1, line="#5259a8", blend=0.02)
    body.egg((0, -0.06, 0.65), (0.36, 0.31, 0.27), taper=-0.06, power=2.4, blend=0.012)
    body.egg((0, -0.32, 0.565), (0.165, 0.1, 0.09), pale, blend=0.006, power=2.3)
    body.build()
    toes(body)
    # 동글동글 말린 갈기
    mane = dough(shades[0], 0.02)
    for i in range(9):
        a = math.radians(-38 + i * 32)
        mane.egg((math.cos(a) * 0.4, 0.08, 0.66 + math.sin(a) * 0.35), (0.155, 0.13, 0.155), shades[i % 3], blend=0.008)
    mane.egg((0.34, 0.32, 0.24), 0.15, shades[0], blend=0.008).egg((0.43, 0.3, 0.43), 0.13, shades[1], blend=0.008)
    mane.build()
    swirl_ = mane.face((0, 0, 0.66))
    for i in range(9):
        a = math.radians(-38 + i * 32)
        x, z = math.cos(a) * 0.42, math.sin(a) * 0.37
        stroke(swirl_, [(x + math.cos(t * 1.25) * 0.016 * t, z + math.sin(t * 1.25) * 0.016 * t) for t in (0.4, 1.2, 2.0, 2.8, 3.6, 4.4)], 0.009, "#fff6ea", 0.0, high=0.6)
    Skin((0, -0.15, 0.96), (0.065, 0.065, 0.115), cone(1.0, 0.3, 7), (10, 0, 0)).build(gold, 20, True)
    head = body.face((0, 0, 0.64))
    dots(head, 0.175, 0.02, 0.048)
    brow(head, 0.175, 0.115, 0.05, 9, 0.024, "#4a4f9e")
    ball((0, -0.42, 0.61), (0.05, 0.035, 0.036), "#3a3a68", gloss=True, seg=20)
    mouth(head, -0.105, 0.046, ink="#3a3a68")
    blush(head, 0.265, -0.055, 0.052, "#ff86b8")
    ball((0, -0.3, 0.375), (0.075, 0.065, 0.072), gold, gloss=True, seg=22)
    neck_at(0.36, 0.24, 0.23, 0.0, head=(0, -0.03))


# ---------------------------------------------------------------- 농구: 운동장 친구들
BALL = (0.0, 0.0, 0.54)
SIZE = 0.4


def ball_body(color, shoe=None, arms=((-0.38, 0.46, -0.5, 0.36), (0.38, 0.46, 0.5, 0.36)), legs=(-1, 1), shoe_line="#ffffff"):
    """짧은 팔다리가 달린 공. arms는 팔마다의 [뿌리 x, z, 끝 x, z]다."""
    body = dough(color)
    for side in legs:
        body.limb([(side * 0.145, 0.0, 0.2), (side * 0.15, 0.0, 0.1)], 0.062, blend=0.015)
        body.egg((side * 0.155, -0.055, 0.066), (0.105, 0.155, 0.075), shoe, blend=0.004 if shoe else 0.015, power=2.4)
    body.egg(BALL, SIZE, blend=0.012)
    for x, z, to_x, to_z in arms:
        body.limb([(x, 0, z), (to_x, -0.04, to_z)], [0.062, 0.074], blend=0.015)
    return body


def seam(points, color, thick=0.014):
    """공의 겉면을 따라 도는 도톰한 줄"""
    return tube([tuple(Vector(BALL) + Vector(p).normalized() * SIZE) for p in points], thick, color, closed=True, sides=10)


def tennis():
    """강아지를 피해 운동화를 신은 테니스공. 이마에 땀 닦는 띠를 둘렀다."""
    lime = "#cfe05a"
    body = ball_body(lime, "#6fb0e6", ((-0.37, 0.52, -0.5, 0.63), (0.38, 0.46, 0.5, 0.36)))
    body.build()
    for side in (-1, 1):
        seam([(side * (0.8 + 0.1 * math.cos(2 * a)), -0.58 * math.cos(a), 0.62 * math.sin(a)) for a in (i / 44 * math.tau for i in range(44))], "#fdfbe8", 0.018)
    belt(Skin(BALL, (SIZE,) * 3), 0.215, 0.058, "#ff8878", lift=0.034, seg=44)
    head = body.face(BALL)
    dots(head, 0.165, 0.0, 0.05)
    lips(head, -0.07, 0.044, "laugh")
    blush(head, 0.25, -0.075, 0.056, "#ff9a5c")
    neck_at(0.26, 0.29, 0.29)


def baseball():
    """담장을 넘어간 날을 이야기하는 야구공. 야구 모자를 눌러쓰고 찡긋 웃는다."""
    white, red, blue = "#fbf5ea", "#ee5f55", "#5b8fd6"
    body = ball_body(white, red)
    body.build()
    for side in (-1, 1):
        points = [(side * (0.84 - 0.12 * math.cos(a) ** 2), -0.54 * math.cos(a), 0.56 * math.sin(a)) for a in (i / 44 * math.tau for i in range(44))]
        for i in range(0, 44, 2):
            spot = Vector(points[i]).normalized()
            along = (Vector(points[(i + 1) % 44]).normalized() - spot).normalized()
            across = spot.cross(along)
            tube([tuple(Vector(BALL) + (spot + across * 0.1 * t + along * 0.05 * abs(t)).normalized() * (SIZE + 0.002)) for t in (-1, -0.5, 0, 0.5, 1)], 0.013, red, sides=8)
    cap = dough(blue, 0.012)
    cap.egg((0, 0.02, 0.7), (0.385, 0.385, 0.3), power=2.2, trim=lambda p: 0.75 - p[:, 2])
    cap.egg((0, -0.35, 0.765), (0.26, 0.2, 0.038), "#4676b8", blend=0.006, power=2.3)
    cap.egg((0, 0.02, 1.0), (0.045, 0.045, 0.032), "#4676b8", blend=0.004)
    cap.build()
    head = body.face(BALL)
    bead(head, -0.165, -0.01, 0.05, DOT, 0.2, 0.82, 0, 0.5, sink=False)
    shut(head, 0.165, -0.01, 0.05, "up", DOT, 0.22, sides=(1,))
    mouth(head, -0.075, 0.048)
    blush(head, 0.25, -0.08, 0.056, PINK)
    neck_at(0.26, 0.29, 0.29)


def soccer():
    """점이 몇 개인지 데굴데굴 굴러서 보여 주는 축구공. 한 발로 뻥 찬다."""
    white, navy, red = "#fbf6ef", "#46435e", "#ff7a66"
    body = ball_body(white, red, ((-0.37, 0.52, -0.5, 0.62), (0.37, 0.53, 0.5, 0.63)), (-1,))
    body.limb([(0.17, 0.0, 0.23), (0.36, -0.03, 0.17)], 0.062, blend=0.015)
    body.egg((0.46, -0.04, 0.19), (0.082, 0.105, 0.145), red, rot=(0, -14, 0), blend=0.004, power=2.4)
    body.build()
    # 정이십면체의 꼭짓점마다 오각형 점을 붙인다. 얼굴 자리는 비운다.
    phi = (1 + math.sqrt(5)) / 2
    corners_ = [p for a in (-1, 1) for b in (-phi, phi) for p in ((a, 0, b), (b, a, 0), (0, b, a))]

    def pentagon(a):
        size = math.cos(math.pi / 5) / math.cos((a - math.pi / 2 + math.pi / 5) % (math.tau / 5) - math.pi / 5)
        # 모서리를 둥글린 오각형
        size = size * 0.75 + 0.86 * 0.25
        return math.cos(a) * size, math.sin(a) * size

    for corner in corners_:
        x, y, z = Vector(corner).normalized()
        if y < -0.8 and z < 0:
            continue
        spot = Skin(BALL, (SIZE,) * 3, rot=(-math.degrees(math.asin(z)), 0, math.degrees(math.atan2(x, -y))))
        plate(spot, 0, 0, 0.145, 0.145, navy, lift=0.012, seg=40, rings=4, outline=pentagon)
    head = body.face(BALL)
    dots(head, 0.165, -0.01, 0.05)
    mouth(head, -0.08, 0.05)
    blush(head, 0.25, -0.085, 0.056, PINK)
    neck_at(0.26, 0.29, 0.29)


def rugby():
    """어디로 튈지 본인도 모르는 럭비공. 비스듬히 기울어 달린다."""
    brown, white, shoe = "#c4774a", "#fdf4e6", "#5fbfa0"
    tilt = 24
    body = dough(brown)
    for side in (-1, 1):
        x = side * 0.13 - 0.08
        body.limb([(x, 0.0, 0.2), (x, 0.0, 0.1)], 0.062, blend=0.015)
        body.egg((x, -0.055, 0.066), (0.1, 0.15, 0.075), shoe, blend=0.004, power=2.4)
    profile = lambda z: max(0.0, 1 - abs(z) ** 1.8) ** 0.62
    body.turned((0, 0, 0.54), (0.36, 0.35, 0.48), profile, rot=(0, tilt, 0), blend=0.012)
    body.limb([(-0.32, 0, 0.44), (-0.47, -0.05, 0.38)], [0.062, 0.074], blend=0.015)
    body.limb([(0.34, 0, 0.6), (0.48, -0.03, 0.72)], [0.062, 0.074], blend=0.015)
    body.build()
    shape = Skin((0, 0, 0.54), (0.36, 0.35, 0.48), profile, (0, tilt, 0))
    for z in (-0.3, 0.3):
        belt(shape, z, 0.034, white, lift=0.016, seg=44)
    head = body.face((0, 0, 0.52))
    dots(head, 0.15, -0.015, 0.048)
    brow(head, 0.155, 0.08, 0.05, 16, 0.02, "#6e3a22")
    mouth(head, -0.09, 0.05, "smirk")
    blush(head, 0.23, -0.085, 0.05, "#f0603f")
    # 이마의 끈
    lace = body.face((0, 0, 0.52))
    a = math.radians(tilt)
    spot = lambda u, v: (u * math.cos(a) + v * math.sin(a), v * math.cos(a) - u * math.sin(a))
    stroke(lace, [spot(-0.09, 0.195), spot(0.09, 0.195)], 0.017, white, 0.002, high=0.8)
    for u in (-0.055, 0.0, 0.055):
        stroke(lace, [spot(u, 0.16), spot(u, 0.23)], 0.016, white, 0.006, high=0.8)
    neck_at(0.25, 0.27, 0.27, 0.0, -0.05, head=(0.14, 0))


def bowling():
    """넘어지는 데 가장 자신 있는 볼링핀. 지금도 기우뚱하다."""
    white, red = "#fbf5ee", "#ee5f55"
    line = ((-1.0, 0.0), (-0.985, 0.4), (-0.9, 0.66), (-0.7, 0.9), (-0.42, 1.0), (-0.1, 0.92), (0.2, 0.64), (0.36, 0.55), (0.52, 0.58), (0.72, 0.68), (0.88, 0.58), (0.97, 0.32), (1.0, 0.0))
    levels = np.linspace(-1, 1, 201)
    table = np.interp(levels, [p[0] for p in line], [p[1] for p in line])
    for _ in range(70):
        table[1:-1] = (table[:-2] + table[1:-1] * 2 + table[2:]) / 4
    round_ = lambda z: float(np.interp(z, levels, table))
    body = dough(white)
    for side in (-1, 1):
        body.egg((side * 0.145, -0.05, 0.062), (0.1, 0.145, 0.07), red, blend=0.004, power=2.4)
    body.turned((0, 0, 0.6), (0.39, 0.37, 0.56), round_, blend=0.012)
    for side in (-1, 1):
        body.limb([(side * 0.34, 0, 0.44), (side * 0.47, -0.03, (0.56, 0.36)[side > 0])], [0.062, 0.074], blend=0.015)
    body.build()
    for z in (0.205, 0.295):
        belt(Skin((0, 0, 0.6), (0.39, 0.37, 0.56), round_), z, 0.03, red, lift=0.012, seg=40)
    lean((0, 11, 0), (0, 0, 0))
    head = Gaze(body, (0.07, 0, 0.42), (0, 11, 0))
    body._read()
    shut(head, 0.155, 0.02, 0.05, "squeeze", DOT, 0.2)
    mouth(head, -0.07, 0.042, "wavy", line=0.19)
    blush(head, 0.24, -0.055, 0.056, PINK)
    neck_at(0.72, 0.21, 0.2, 0.0, 0.14, head=(0.21, 0))


def trophy():
    """뽑은 사람은 누구나 1등이라는 황금 트로피. 흐뭇하게 눈을 감았다."""
    gold, wood = "#ffc83d", "#a86a45"
    cup = dough(gold, 0.03)
    cup.turned((0, 0, 0.68), (0.37, 0.35, 0.31), lambda z: (max(0.0, 1 - abs(min(z, 0.35) - 0.35) ** 2.4 / 1.35 ** 2.4)) ** (1 / 2.4) if z < 0.96 else 0.97)
    cup.turned((0, 0, 0.96), (0.415, 0.395, 0.062), puffy(2.8), blend=0.012)
    cup.limb([(0, 0, 0.42), (0, 0, 0.2)], [0.1, 0.09])
    cup.turned((0, 0, 0.215), (0.22, 0.21, 0.055), puffy(2.6), blend=0.012)
    for side in (-1, 1):
        cup.limb([(side * 0.34, 0, 0.86), (side * 0.54, 0, 0.86), (side * 0.55, 0, 0.64), (side * 0.32, 0, 0.55)], [0.058, 0.064, 0.064, 0.056], blend=0.015)
    cup.build(gloss=True)
    box((0, 0, 0.09), (0.56, 0.46, 0.18), wood, 0.06, seg=5)
    front = cup.face((0, 0, 0.7))
    shut(front, 0.16, 0.0, 0.05, "up", ink="#4d331c", line=0.22)
    mouth(front, -0.065, 0.048, ink="#4d331c")
    blush(front, 0.245, -0.06, 0.055, "#ff8a4a")
    prism(star_outline(0.15, 0.09), 0.1, "#ffe98f", pos=(0, 0, 1.11), bevel=0.034, gloss=True, all_edges=True)
    neck_at(0.36, 0.11, 0.11)


def wing_shoe():
    """한 짝뿐이라 빙글빙글 도는 날개 운동화"""
    pink, white, sky = "#ff7f96", "#fdf8f1", "#7fc4f5"
    at = rump(60)
    shoe = dough(pink)
    shoe.limb([at(-0.26, 0, 0.29), at(0.08, 0, 0.3), at(0.3, 0, 0.31)], [0.25, 0.215, 0.2])
    shoe.limb([at(0.24, 0, 0.4), at(0.25, 0, 0.68)], [0.205, 0.195], blend=0.05)
    shoe.egg(at(0.25, 0, 0.83), (0.16, 0.155, 0.1), "#ffe2b0", blend=0.006, power=2.3)
    shoe.cut(lambda p: 0.1 - p[:, 2])
    shoe.build()
    sole = dough(white, 0.03)
    sole.limb([at(-0.28, 0, 0.09), at(0.3, 0, 0.09)], [0.29, 0.25], flat=(1, 1, 0.32))
    sole.build()
    lower = dough(sky, 0.03)
    lower.limb([at(-0.27, 0, 0.035), at(0.29, 0, 0.035)], [0.275, 0.235], flat=(1, 1, 0.14))
    lower.build()
    # 끈
    for back, z in ((-0.005, 0.51), (0.075, 0.565)):
        a, b, c = at(back, -0.12, z - 0.02), at(back - 0.015, 0, z + 0.018), at(back, 0.12, z - 0.02)
        tube(smooth([a, b, c], 6), 0.032, white, sides=12)
    wing = dough(white, 0.03)
    for side in (-1, 1):
        for i, (far, up, size) in enumerate(((0.55, 0.92, 0.12), (0.62, 0.77, 0.112), (0.58, 0.62, 0.1))):
            wing.limb([at(0.32, side * 0.19, 0.54), at(0.5, side * 0.29, (up + 0.54) / 2), at(far, side * 0.33, up)], [0.08, size, size * 0.86], ("#ffe9b0", white, "#ffd3dc")[i], 0.008)
    wing.build()
    tx, ty, _ = at(-0.28, 0, 0)
    head = shoe.face((tx, ty, 0.33), yaw=0)
    dots(head, 0.145, 0.03, 0.048)
    mouth(head, -0.045, 0.048)
    blush(head, 0.215, -0.035, 0.05, "#e63f63")
    neck_at(0.6, 0.2, 0.2, at(0.25, 0, 0)[1], at(0.25, 0, 0)[0], head=at(0.25, 0, 0)[:2])


def saturn():
    """고리로 훌라후프를 십억 년째 돌리는 토성"""
    cream, band = "#ffc887", "#f29a5c"
    body = dough(cream)
    for side in (-1, 1):
        body.egg((side * 0.15, -0.06, 0.085), (0.11, 0.14, 0.085), blend=0.015, power=2.3)
    body.egg((0, 0, 0.53), 0.4, blend=0.015)
    for side in (-1, 1):
        body.limb([(side * 0.36, -0.02, 0.63), (side * 0.51, -0.04, 0.75)], [0.066, 0.078], blend=0.015)
    body.build()
    for z, high in ((0.255, 0.046), (0.345, 0.024)):
        belt(Skin((0, 0, 0.53), (0.4,) * 3), z, high, band, lift=0.014, seg=44)
    # 앞이 살짝 내려간 고리
    turn = Euler((math.radians(13), math.radians(-7), 0)).to_matrix()
    for radius, size, color in ((0.575, 0.075, "#a98fe8"), (0.72, 0.05, "#ff9fbd")):
        hoop = dough(color, 0.02, 0.026)
        hoop.limb([tuple(Vector((0, 0, 0.36)) + turn @ Vector((math.cos(a) * radius, math.sin(a) * radius * 0.94, 0))) for a in (i / 30 * math.tau for i in range(31))], size, steps=1)
        hoop.build(gloss=True)
    head = body.face((0, 0, 0.56))
    shut(head, 0.165, 0.03, 0.052, "up", DOT, 0.22)
    lips(head, -0.04, 0.044, "laugh")
    blush(head, 0.26, -0.03, 0.055, "#ff7f5c")
    neck_at(0.24, 0.25, 0.25)


# ---------------------------------------------------------------- 다트: 장난감 가게의 친구들
def dice():
    """늘 여섯만 나오는 척하는 주사위. 두 눈까지 더해야 여섯이다."""
    white, navy, red = "#fbf4ea", "#46435e", "#ff6f6a"
    tilt = -9
    body = dough(white)
    for side in (-1, 1):
        body.egg((side * 0.17, -0.06, 0.068), (0.115, 0.15, 0.075), red, blend=0.004, power=2.4)
    body.box((0, 0, 0.5), (0.8, 0.7, 0.76), radius=0.19, rot=(0, tilt, 0), blend=0.012)
    body.limb([(-0.37, 0, 0.46), (-0.52, -0.03, 0.62)], [0.062, 0.076], blend=0.015)
    body.limb([(0.38, 0, 0.44), (0.52, -0.05, 0.36)], [0.062, 0.076], blend=0.015)
    body.build()
    front = body.face((0, 0, 0.5), roll=tilt)
    for x in (-1, 1):
        for z in (-1, 1):
            plate(front, x * 0.27, z * 0.255 + 0.005, 0.062, 0.062, navy, lift=0.01, seg=30, rings=4)
    dots(front, 0.145, 0.03, 0.058)
    mouth(front, -0.075, 0.05)
    blush(front, 0.245, -0.075, 0.052, PINK)
    top = body.face((0, 0, 0.5), pitch=-90)
    plate(top, 0.02, 0.0, 0.13, 0.13, red, lift=0.012, seg=40, rings=5)
    # 옆면의 점은 팔을 비켜 모서리 쪽에 둔다.
    for side, spots in ((-1, ((-0.2, 0.22), (0.2, -0.22))), (1, ((-0.2, 0.22), (0.2, 0.22), (-0.2, -0.22), (0.2, -0.22)))):
        way = body.face((0, 0, 0.5), yaw=side * 90)
        for x, z in spots:
            plate(way, x, z, 0.062, 0.062, navy, lift=0.01, seg=26, rings=4)
    neck_at(0.2, 0.3, 0.27)


def yoyo():
    """줄만 있으면 어디든 다녀오는 요요. 줄 끝의 고리를 하늘로 뻗었다."""
    teal, cream, yellow = "#2fb8b0", CREAM, "#ffd04a"
    body = dough(teal)
    for side in (-1, 1):
        body.egg((side * 0.16, -0.05, 0.066), (0.1, 0.15, 0.074), yellow, blend=0.004, power=2.4)
    body.turned((0, 0.14, 0.5), (0.42, 0.42, 0.13), puffy(2.6), rot=(90, 0, 0), blend=0.006)
    body.turned((0, 0.0, 0.5), (0.2, 0.2, 0.16), puffy(4), yellow, rot=(90, 0, 0), blend=0.004)
    body.turned((0, -0.14, 0.5), (0.42, 0.42, 0.13), puffy(2.6), rot=(90, 0, 0), blend=0.006)
    for side in (-1, 1):
        body.limb([(side * 0.4, 0.0, 0.42), (side * 0.53, -0.06, 0.34)], [0.056, 0.07], cream, blend=0.006)
    body.build()
    string = smooth([(0.02, 0.0, 0.68), (0.03, 0.0, 0.95), (0.14, 0.0, 1.08), (0.03, 0.0, 1.2), (0.0, 0.0, 1.3)], 8)
    tube(string, 0.022, cream, sides=10)
    ring((0.0, 0.0, 1.405), 0.098, 0.03, "#ff7f8f", rot=(90, 0, 0), sides=12, seg=30, gloss=True)
    head = body.face((0, 0, 0.5))
    plate(head, 0, 0, 0.3, 0.3, cream, lift=0.012, seg=60)
    dots(head, 0.135, 0.02, 0.05, base=0.012)
    lips(head, -0.07, 0.046, "w", ink=DOT, line=0.2, out=0.013)
    blush(head, 0.2, -0.07, 0.045, PINK, base=0.013)
    neck_at(0.16, 0.24, 0.2)


def spin_top():
    """도는 게 제일 쉬운 팽이. 멈추면 어지러워 눈이 뱅글뱅글 돈다."""
    red, cream, blue, wood = "#ff6a5e", CREAM, "#4f9fe8", "#e2ac6c"
    line = ((-1.0, 0.0), (-0.97, 0.1), (-0.86, 0.16), (-0.7, 0.36), (-0.4, 0.7), (-0.1, 0.94), (0.14, 1.0), (0.4, 0.95), (0.6, 0.72), (0.72, 0.42), (0.85, 0.3), (1.0, 0.0))
    levels = np.linspace(-1, 1, 201)
    table = np.interp(levels, [p[0] for p in line], [p[1] for p in line])
    for _ in range(26):
        table[1:-1] = (table[:-2] + table[1:-1] * 2 + table[2:]) / 4
    round_ = lambda z: float(np.interp(z, levels, table))
    place, size, turn = (0, 0, 0.55), (0.45, 0.42, 0.53), (0, 13, 0)
    body = dough(red)
    body.turned(place, size, round_, rot=turn, blend=0.012)
    knob = posed(place, 13)
    body.limb([knob(0, 0, 0.42), knob(0, 0, 0.62)], [0.085, 0.062], wood, blend=0.004)
    body.egg(knob(0, 0, 0.69), (0.105, 0.105, 0.082), wood, blend=0.02)
    for side in (-1, 1):
        body.limb([knob(side * 0.4, 0, 0.06), knob(side * 0.58, -0.02, 0.16 if side < 0 else 0.0)], [0.06, 0.076], blend=0.015)
    body.build()
    shape = Skin(place, size, round_, turn)
    belt(shape, 0.31, 0.05, cream, lift=0.014, seg=48)
    belt(shape, 0.46, 0.034, "#ffcf4a", lift=0.012, seg=48)
    belt(shape, -0.5, 0.07, blue, lift=0.014, seg=48)
    head = body.face(place, roll=13)
    for side in (-1, 1):
        lib._eyes.append(Vector(head.on(side * 0.16, 0.02, 0.01)))
        spiral = [(side * 0.16 + math.cos(t * 0.62) * (0.008 + t * 0.0036), 0.015 + math.sin(t * 0.62) * (0.008 + t * 0.0036)) for t in range(19)]
        stroke(head, spiral, 0.013, DOT, 0.001, high=0.6)
    mouth(head, -0.09, 0.05, "wavy", line=0.19)
    blush(head, 0.27, -0.06, 0.05, "#c92f45")
    neck_at(0.22, 0.2, 0.18, 0, -0.06, head=(0.13, 0))


def windup():
    """등의 태엽이 다 풀리기 전에 집에 가야 하는 태엽 생쥐"""
    steel, pale, gold, pink = "#8fa6d8", "#dfe7fa", "#ffc83d", "#ff9fb0"
    body = dough(steel)
    body.egg((0, 0.03, 0.24), (0.25, 0.22, 0.23), taper=-0.14, power=2.3)
    for side in (-1, 1):
        body.limb([(side * 0.2, -0.02, 0.34), (side * 0.29, -0.09, 0.22)], [0.055, 0.068], blend=0.02)
        body.egg((side * 0.3, 0.03, 0.93), (0.2, 0.075, 0.2), blend=0.02)
    paws(body, 0.13, -0.08, 0.1, pale, blend=0.006)
    # 등에 꽂은 큼직한 태엽
    body.limb([(0.12, 0.16, 0.3), (0.42, 0.24, 0.42)], 0.042, gold, 0.006)
    body.limb([(-0.05, 0.22, 0.12), (-0.32, 0.26, 0.09), (-0.47, 0.16, 0.2), (-0.42, 0.1, 0.36)], [0.04, 0.036, 0.034, 0.03], pink, 0.008)
    body.egg((0, 0, 0.65), (0.41, 0.33, 0.27), taper=-0.08, power=2.4, blend=0.012)
    body.egg((0, -0.29, 0.585), (0.13, 0.1, 0.085), pale, blend=0.006, power=2.2)
    body.build()
    key = dough(gold, 0.03)
    key.donut((0.56, 0.27, 0.62), 0.085, 0.042)
    key.donut((0.66, 0.27, 0.44), 0.085, 0.042)
    key.limb([(0.42, 0.24, 0.42), (0.57, 0.27, 0.52)], 0.045)
    key.build(gloss=True)
    front = body.face((0, 0, 0))
    for side in (-1, 1):
        plate(front, side * 0.305, 0.945, 0.115, 0.115, pink, lift=0.01, seg=36, rings=5)
    plate(front, 0, 0.23, 0.125, 0.125, pale, lift=0.01)
    head = body.face((0, 0, 0.65))
    dots(head, 0.185, 0.015, 0.05)
    ball((0, -0.395, 0.61), (0.045, 0.035, 0.036), pink, gloss=True, seg=18)
    mouth(head, -0.105, 0.042)
    blush(head, 0.28, -0.07, 0.052, PINK)
    neck_at(0.38, 0.21, 0.19, 0.02)


def jack_box():
    """놀래 주고 자기가 더 놀라는 깜짝 상자"""
    blue, yellow, cream, purple, pink = "#4fa8ee", "#ffd04a", "#ffe9d2", "#9a78e6", "#ff7f9f"
    crate = dough(blue, 0.02)
    crate.box((0, 0, 0.26), (0.66, 0.6, 0.5), radius=0.06)
    crate.build()
    for x in (-1, 1):
        for y in (-1, 1):
            box((x * 0.31, y * 0.28, 0.26), (0.1, 0.1, 0.54), yellow, 0.045, seg=4)
    box((0, 0, 0.05), (0.72, 0.66, 0.1), yellow, 0.045, seg=4)
    box((0, 0.36, 0.72), (0.68, 0.09, 0.44), yellow, 0.04, rot=(-16, 0, 0), seg=4)
    prism(star_outline(0.17, 0.1), 0.07, "#fff0b0", pos=(0, -0.31, 0.275), bevel=0.025, gloss=True)
    # 상자에서 튀어나온 용수철
    coil = [(math.cos(t * 0.5) * 0.15 + 0.03 * t / 50, math.sin(t * 0.5) * 0.14, 0.48 + t * 0.0072) for t in range(50)]
    tube(coil, 0.034, "#e9edf8", sides=10, gloss=True)
    head_at = (0.05, -0.04, 0.98)
    body = dough(cream)
    at = posed(head_at, 8)
    # 방울이 달린 세 갈래 모자
    body.egg(head_at, (0.33, 0.285, 0.235), rot=(0, 8, 0), power=2.4)
    body.limb([at(-0.06, 0.05, 0.2), at(-0.3, 0.05, 0.36), at(-0.44, 0.02, 0.22)], [0.15, 0.1, 0.045], purple, 0.006)
    body.limb([at(0.06, 0.05, 0.2), at(0.3, 0.05, 0.36), at(0.44, 0.02, 0.22)], [0.15, 0.1, 0.045], pink, 0.006)
    body.limb([at(0, 0.06, 0.2), at(0, 0.06, 0.38), at(0.04, 0.02, 0.5)], [0.16, 0.1, 0.045], yellow, 0.006)
    body.build()
    for spot in (at(-0.47, 0.01, 0.17), at(0.47, 0.01, 0.17), at(0.05, 0.01, 0.55)):
        ball(spot, (0.06,) * 3, "#ffe28a", gloss=True, seg=18)
    collar = dough(pink, 0.012)
    for i in range(9):
        a = i / 9 * math.tau
        collar.egg((0.04 + math.cos(a) * 0.15, -0.03 + math.sin(a) * 0.14, 0.775), (0.085, 0.085, 0.045), (pink, "#fff5e6")[i % 2])
    collar.build()
    head = body.face(head_at, roll=8)
    dots(head, 0.15, 0.0, 0.05)
    ball(at(0, -0.29, -0.055), (0.052, 0.045, 0.048), "#ff5f5f", gloss=True, seg=20)
    lips(head, -0.115, 0.05, "o")
    blush(head, 0.23, -0.075, 0.05, PINK)
    neck_at(0.76, 0.14, 0.13, -0.03, 0.04, head=(0.05, -0.04))


def nutcracker():
    """호두보다 젤리를 더 잘 씹는 호두까기 병정. 털모자가 몸만큼 크다."""
    red, navy, skin, white, gold = "#ee5350", "#3e4f86", "#ffd9bd", "#fdf6ec", "#ffc83d"
    body = dough(red)
    for side in (-1, 1):
        body.limb([(side * 0.1, 0.0, 0.2), (side * 0.105, 0.0, 0.09)], 0.085, white, 0.006)
        body.egg((side * 0.115, -0.04, 0.062), (0.105, 0.14, 0.068), navy, blend=0.004, power=2.5)
    body.box((0, 0, 0.32), (0.42, 0.34, 0.3), radius=0.12, blend=0.006)
    for side in (-1, 1):
        body.limb([(side * 0.22, 0, 0.4), (side * 0.285, 0, 0.25)], [0.062, 0.062], blend=0.012)
        body.egg((side * 0.295, -0.01, 0.19), 0.068, white, blend=0.004)
        body.egg((side * 0.225, 0, 0.435), (0.105, 0.115, 0.05), gold, blend=0.004)
    body.box((0, 0, 0.645), (0.62, 0.5, 0.42), skin, radius=0.17, blend=0.006)
    # 하얀 곱슬머리
    for side in (-1, 1):
        for z in (0.53, 0.65):
            body.egg((side * 0.315, 0.04, z), (0.085, 0.13, 0.085), white, blend=0.01)
    body.egg((0, 0.05, 0.99), (0.33, 0.29, 0.27), navy, blend=0.004, power=2.6)
    body.build()
    front = body.face((0, 0, 0))
    hat = Skin((0, 0.05, 0.99), (0.33, 0.29, 0.27), puffy(2.6))
    belt(hat, -0.17, 0.045, gold, lift=0.018, seg=44)
    prism(star_outline(0.095, 0.056), 0.05, "#fff0b0", pos=(0, -0.25, 1.05), rot=(-10, 0, 0), bevel=0.018, gloss=True)
    Skin((0.2, -0.02, 1.27), (0.07, 0.06, 0.14), drop(0.35), (0, 18, 0)).build(red, 20)
    head = body.face((0, 0, 0.645))
    dots(head, 0.15, 0.055, 0.045)
    ball((0, -0.265, 0.645), (0.045, 0.04, 0.04), "#f7a98c", seg=18)
    # 벌린 입 속의 큰 이
    plate(head, 0, -0.125, 0.105, 0.062, "#ffffff", lift=0.012, power=3.4, gloss=True, seg=40)
    for x in (-0.05, 0.0, 0.05):
        stroke(head, [(x, -0.16), (x, -0.09)], 0.006, "#b8a9a4", 0.012, high=0.4)
    whisk = dough("#5b3a34", 0.02)
    for side in (-1, 1):
        whisk.limb([(side * 0.02, -0.262, 0.592), (side * 0.12, -0.258, 0.575), (side * 0.2, -0.225, 0.635)], [0.036, 0.034, 0.018], flat=(1, 0.7, 1))
    whisk.build()
    blush(head, 0.225, -0.02, 0.045, "#ff8a7a")
    for z in (0.27, 0.35):
        ball((0, -0.178, z), (0.028, 0.02, 0.028), gold, gloss=True, seg=14)
    neck_at(0.45, 0.2, 0.17, head=(0, 0.05))


def genie():
    """소원을 들어주기 전에 낮잠부터 자는 요술 램프의 요정"""
    gold, deep, blue, pale = "#ffc53a", "#f0a12e", "#58aef2", "#a7dbff"
    lamp = dough(gold, 0.03)
    lamp.turned((0.04, 0, 0.055), (0.21, 0.18, 0.055), puffy(2.6), deep, blend=0.01)
    lamp.egg((0.04, 0, 0.21), (0.33, 0.25, 0.145), power=2.3)
    lamp.limb([(-0.2, 0, 0.2), (-0.42, 0, 0.22), (-0.55, 0, 0.36)], [0.1, 0.07, 0.052])
    lamp.limb([(0.3, 0, 0.28), (0.5, 0, 0.32), (0.52, 0, 0.16), (0.33, 0, 0.13)], [0.042, 0.045, 0.045, 0.04])
    lamp.build(gloss=True)
    body = dough(blue, 0.05)
    # 주둥이에서 피어올라 몸이 된 연기
    body.limb([(-0.55, 0, 0.42), (-0.5, 0.0, 0.53), (-0.27, 0.02, 0.5), (-0.08, 0.02, 0.56)], [0.045, 0.09, 0.125, 0.19])
    body.egg((0.0, 0.01, 0.6), (0.22, 0.17, 0.14))
    for side in (-1, 1):
        body.limb([(side * 0.21, 0, 0.67), (side * 0.27, -0.12, 0.58), (side * -0.06, -0.21, 0.575 + side * 0.012)], [0.062, 0.064, 0.058], blend=0.012)
    body.egg((0.01, -0.01, 0.92), (0.36, 0.3, 0.245), taper=-0.05, power=2.4, blend=0.012)
    for side in (-1, 1):
        body.limb([(0.01 + side * 0.33, 0.01, 0.94), (0.01 + side * 0.47, 0.01, 1.02)], [0.07, 0.03], blend=0.015, flat=(1, 0.6, 1))
    body.limb([(0.01, 0.03, 1.14), (0.02, 0.04, 1.26), (0.13, 0.03, 1.33), (0.2, 0.0, 1.24)], [0.07, 0.085, 0.07, 0.03], "#3f5fa8", 0.006)
    body.build()
    ring((0.012, 0.035, 1.175), 0.075, 0.025, gold, sides=10, gloss=True)
    for side in (-1, 1):
        ring((0.01 + side * 0.42, -0.02, 0.9), 0.045, 0.015, gold, rot=(90, 0, 0), sides=8, gloss=True)
    head = body.face((0.01, 0, 0.92))
    shut(head, 0.165, 0.0, 0.05, "down", DOT, 0.21)
    mouth(head, -0.09, 0.045, "smile")
    blush(head, 0.25, -0.075, 0.052, "#ff8fb8")
    prism(star_outline(0.055, 0.032), 0.02, "#fff0b0", pos=(0.01, -0.268, 1.045), rot=(-24, 0, 0), bevel=0.008, gloss=True)
    neck_at(0.7, 0.18, 0.15, 0.0)


def ufo():
    """지구에서 가장 먼저 배운 말이 "한 판만 더"인 꼬마 UFO"""
    lilac, dark, glass, glow = "#a995ee", "#7a63cf", "#8fe8e0", "#ffe05c"
    body = dough(lilac, 0.03)
    for turn in (-140, -40, 90):
        a = math.radians(turn)
        x, y = math.cos(a), math.sin(a)
        body.limb([(x * 0.22, y * 0.2, 0.3), (x * 0.31, y * 0.27, 0.12)], [0.05, 0.045], dark, 0.01)
        body.egg((x * 0.325, y * 0.285, 0.055), (0.095, 0.095, 0.055), dark, blend=0.01)
    body.egg((0, 0, 0.5), (0.4, 0.36, 0.26), power=2.3)
    body.turned((0, 0, 0.55), (0.62, 0.54, 0.105), puffy(2.2), blend=0.05)
    body.build()
    dome = dough(glass)
    dome.egg((0, 0, 0.67), (0.33, 0.3, 0.32), power=2.2, trim=lambda p: 0.6 - p[:, 2], edge=0.03)
    dome.build(gloss=True)
    patch(dome.face((0, 0, 0.67)), -0.16, 0.17, 0.055, 0.035, "#ffffff", lift=0.006, turn=38, seg=20, rings=3, gloss=True)
    for i in range(10):
        a = (i + 0.5) / 10 * math.tau
        if math.sin(a) < -0.86:
            continue
        ball((math.cos(a) * 0.585, math.sin(a) * 0.51, 0.575), (0.05, 0.05, 0.042), (glow, "#ff8fb0")[i % 2], gloss=True, seg=16)
    tube(smooth([(0, 0, 0.97), (0.02, 0, 1.08), (0.0, 0, 1.17)]), 0.02, dark, sides=10)
    ball((0, 0, 1.23), (0.07,) * 3, glow, gloss=True, seg=20)
    head = body.face((0, 0, 0.47))
    dots(head, 0.16, -0.045, 0.048)
    mouth(head, -0.125, 0.044)
    blush(head, 0.255, -0.105, 0.045, "#ff7fb0")
    neck_at(0.3, 0.3, 0.28, head=(0, 0))


# ---------------------------------------------------------------- 볼링: 과자나라의 친구들
def gummy():
    """누르면 누른 만큼 신나는 젤리곰. 온몸으로 만세를 부른다."""
    red, pale = "#ff5a5f", "#ff9a94"
    body = dough(red, 0.05)
    body.egg((0, 0.02, 0.28), (0.27, 0.21, 0.25), taper=-0.1, power=2.4)
    for side in (-1, 1):
        body.egg((side * 0.15, -0.07, 0.085), (0.125, 0.15, 0.09), power=2.3, blend=0.04)
        body.limb([(side * 0.2, 0.0, 0.42), (side * 0.41, -0.03, 0.63)], [0.085, 0.098], blend=0.04)
        body.egg((side * 0.24, 0.02, 0.985), (0.115, 0.08, 0.11), blend=0.04)
    body.egg((0, 0, 0.75), (0.345, 0.29, 0.255), power=2.4, blend=0.05)
    body.egg((0, -0.25, 0.68), (0.13, 0.09, 0.085), blend=0.03)
    body.build(gloss=True)
    front = body.face((0, 0, 0))
    plate(front, 0, 0.29, 0.13, 0.13, pale, lift=0.01, gloss=True)
    for side in (-1, 1):
        plate(front, side * 0.24, 1.0, 0.055, 0.05, pale, lift=0.008, seg=26, rings=4, gloss=True)
    head = body.face((0, 0, 0.75))
    dots(head, 0.165, 0.02, 0.048)
    ball((0, -0.335, 0.715), (0.042, 0.028, 0.03), "#a3233a", gloss=True, seg=18)
    mouth(head, -0.1, 0.042, ink="#a3233a")
    for x, z in ((-0.2, 0.15), (-0.14, 0.185)):
        patch(head, x, z, 0.034 if x < -0.15 else 0.018, 0.022, "#ffd9d6", lift=0.006, turn=36, seg=16, rings=2, gloss=True)
    neck_at(0.5, 0.24, 0.2, 0.02)


def lollipop():
    """보고 있으면 빨려 들 것 같은 막대사탕. 소용돌이가 머리의 전부다."""
    pink, white, mint = "#ff6fa5", "#fff7f2", "#5fd0b4"
    body = dough(white)
    for side in (-1, 1):
        body.egg((side * 0.12, -0.05, 0.06), (0.1, 0.14, 0.068), mint, blend=0.006, power=2.4)
    body.limb([(0, 0, 0.09), (0, 0, 0.5)], 0.068, blend=0.012)
    body.build()
    candy = dough(pink)
    candy.turned((0, 0, 0.86), (0.46, 0.46, 0.15), puffy(2.7), rot=(90, 0, 0))
    candy.build(gloss=True)
    front = candy.face((0, 0, 0.86))
    for arm in range(5):
        swirl = []
        for t in range(12):
            far = 0.24 + t * 0.0185
            a = arm / 5 * math.tau + t * 0.13
            swirl.append((math.cos(a) * far, math.sin(a) * far))
        stroke(front, swirl, [0.012, 0.03, 0.045, 0.055], white, 0.0, gloss=True, high=0.22)
    plate(front, 0, -0.005, 0.255, 0.235, "#ffd3e2", lift=0.012, power=2.2, seg=56)
    dots(front, 0.125, 0.02, 0.048, base=0.012)
    lips(front, -0.065, 0.045, "w", ink=DOT, line=0.2, out=0.013)
    blush(front, 0.185, -0.065, 0.042, "#ff5f8f", base=0.013)
    bow = dough(mint, 0.02)
    for side in (-1, 1):
        bow.limb([(side * 0.03, -0.05, 0.37), (side * 0.2, -0.06, 0.45)], [0.045, 0.092], flat=(1, 0.6, 1))
        bow.limb([(side * 0.03, -0.05, 0.36), (side * 0.13, -0.07, 0.23)], [0.04, 0.05], flat=(1, 0.5, 1))
    bow.egg((0, -0.08, 0.375), (0.062, 0.055, 0.058), "#ffd04a", blend=0.006)
    bow.build()
    neck_at(0.4, 0.09, 0.09)


def marshmallow():
    """모닥불 곁에서 졸다가 머리 위가 노릇하게 구워진 마시멜로"""
    white, toast, brown = "#fffaf2", "#e7a45c", "#b9713a"
    place, size, form = (0, 0, 0.46), (0.41, 0.36, 0.4), puffy(3.6)
    body = dough(white)
    for side in (-1, 1):
        body.egg((side * 0.17, -0.07, 0.065), (0.115, 0.15, 0.072), blend=0.02, power=2.3)
    body.turned(place, size, form, blend=0.012)
    for side in (-1, 1):
        body.limb([(side * 0.38, 0.0, 0.42), (side * 0.41, -0.16, 0.36), (side * 0.27, -0.33, 0.33)], [0.062, 0.066, 0.07], blend=0.015)
    body.build()
    cap = dough(toast, 0.02)
    cap.turned((0, 0, 0.475), (0.426, 0.376, 0.405), form, trim=hem(0.7, 0.13, 7, 12), edge=0.03)
    cap.build()
    crust = dough(brown, 0.02)
    crust.turned((0, 0, 0.485), (0.415, 0.365, 0.412), form, trim=hem(0.83, 0.07, 6, 40), edge=0.02)
    crust.build()
    head = body.face(place)
    shut(head, 0.165, 0.01, 0.05, "down", DOT, 0.2)
    mouth(head, -0.065, 0.044, "smile")
    blush(head, 0.265, -0.055, 0.056, PINK)
    neck_at(0.22, 0.38, 0.33)


def ginger():
    """머리를 한 입 베어 먹혔지만 씩씩하게 달리는 생강 쿠키"""
    cookie, icing, crumb = "#d08a49", "#fffaf2", "#e9b377"
    body = dough(cookie, 0.05)
    flat = (1, 0.62, 1)
    body.egg((0, 0, 0.37), (0.21, 0.125, 0.21), power=2.3)
    body.limb([(0.1, 0, 0.24), (0.21, 0, 0.09)], [0.115, 0.118], flat=flat)
    body.limb([(-0.1, 0, 0.24), (-0.22, 0, 0.12)], [0.115, 0.118], flat=flat)
    body.limb([(0.15, 0, 0.46), (0.42, 0, 0.62)], [0.1, 0.108], flat=flat)
    body.limb([(-0.15, 0, 0.45), (-0.41, 0, 0.34)], [0.1, 0.108], flat=flat)
    body.egg((0, 0, 0.84), (0.385, 0.165, 0.315), power=2.3, blend=0.03)
    # 베어 먹힌 자리
    for x, z, size in ((0.3, 1.17, 0.12), (0.41, 1.05, 0.1), (0.17, 1.24, 0.09)):
        body.egg((x, 0, z), (size, 0.4, size), crumb, blend=0.012, carve=True)
    body.build()
    front = body.face((0, 0, 0))
    for a, b in (((0.34, 0.66), (0.41, 0.53)), ((-0.38, 0.43), (-0.33, 0.29)), ((0.09, 0.115), (0.24, 0.175)), ((-0.26, 0.205), (-0.12, 0.125))):
        way = Vector((b[0] - a[0], b[1] - a[1]))
        side = Vector((-way.y, way.x)).normalized() * 0.022
        stroke(front, [(a[0] + way.x * t + side.x * (-1) ** i, a[1] + way.y * t + side.y * (-1) ** i) for i, t in enumerate((0, 0.25, 0.5, 0.75, 1.0))], 0.017, icing, 0.0, high=0.8)
    for z, c in ((0.44, "#ff6f7f"), (0.33, "#5fc79a")):
        patch(front, 0, z, 0.042, 0.042, c, lift=0.03, seg=22, rings=5, gloss=True)
    head = body.face((0, 0, 0.84))
    dots(head, 0.17, -0.005, 0.05)
    mouth(head, -0.09, 0.055, "smile", ink=icing, line=0.32)
    blush(head, 0.26, -0.085, 0.052, "#ff7a5c")
    stroke(head, [(-0.27, 0.17), (-0.2, 0.225), (-0.13, 0.19), (-0.06, 0.245), (0.0, 0.205)], 0.02, icing, 0.0, high=0.8)
    neck_at(0.54, 0.17, 0.12)


def cotton():
    """바람만 불면 조금씩 작아지는 솜사탕. 온통 폭신한 머리뿐이다."""
    pink, sky, paper = "#ffa3cf", "#8fcdf8", "#fff4e6"
    cone_ = Skin((0, 0, 0.24), (0.17, 0.17, 0.24), cone(0.28, 1.0, 9))
    cone_.build(paper, 34)
    belt(cone_, -0.02, 0.03, "#ff7fa5", lift=0.012, seg=34)
    belt(cone_, 0.1, 0.03, "#ff7fa5", lift=0.012, seg=34)
    cloud = dough(pink, 0.035)
    cloud.egg((0, 0, 0.75), (0.4, 0.35, 0.33), power=2.2)
    for x, y, z, size, c in ((-0.33, 0.03, 0.6, 0.2, sky), (0.34, 0.03, 0.62, 0.2, None), (-0.38, 0.05, 0.86, 0.19, None), (0.37, 0.05, 0.89, 0.19, sky),
                             (-0.18, 0.04, 1.08, 0.2, sky), (0.17, 0.05, 1.09, 0.19, None), (0.0, 0.22, 0.76, 0.27, sky), (-0.14, -0.06, 0.5, 0.17, None), (0.15, -0.06, 0.5, 0.17, sky)):
        cloud.egg((x, y, z), size, c)
    # 돌돌 말린 꼭대기
    cloud.limb([(0.0, 0.03, 1.12), (0.03, 0.02, 1.3), (0.16, 0.0, 1.33)], [0.14, 0.09, 0.05], None)
    cloud.build()
    head = cloud.face((0, 0, 0.75))
    dots(head, 0.15, 0.0, 0.05)
    mouth(head, -0.075, 0.045)
    blush(head, 0.235, -0.075, 0.056, "#ff5f95")
    neck_at(0.44, 0.17, 0.16)


def choco():
    """더운 날엔 말수가 줄어드는 초콜릿. 금박 옷을 반쯤 벗었다."""
    brown, light, gold, wrap = "#7d4a34", "#96603f", "#ffcf4f", "#ff6f7f"
    body = dough(brown, 0.02)
    for side in (-1, 1):
        body.egg((side * 0.16, -0.05, 0.062), (0.105, 0.14, 0.07), blend=0.015, power=2.4)
    body.box((0, 0, 0.62), (0.7, 0.3, 1.02), radius=0.09, blend=0.012)
    for side in (-1, 1):
        body.limb([(side * 0.34, 0, 0.66), (side * 0.48, -0.05, (0.58, 0.79)[side > 0])], [0.056, 0.07], blend=0.015)
    # 톡 떼어 먹는 네모 칸
    for x in (-0.215, 0, 0.215):
        body.box((x, -0.13, 1.015), (0.185, 0.09, 0.17), light, radius=0.035, blend=0.004)
    body.build()
    foil = dough(gold, 0.012)
    foil.box((0, 0, 0.36), (0.765, 0.365, 0.52), radius=0.07, trim=lambda p: (p[:, 2] - 0.5 - 0.055 * np.abs(((p[:, 0] + p[:, 1] * 0.6) * 6.4) % 2 - 1)) * 0.7)
    foil.build(gloss=True)
    paper = dough(wrap, 0.012)
    paper.box((0, 0, 0.27), (0.795, 0.395, 0.36), radius=0.07)
    paper.build()
    prism(heart_outline(0.105), 0.03, "#fff3e0", pos=(0, -0.2, 0.275), bevel=0.012)
    head = body.face((0, 0, 0.74))
    dots(head, 0.165, 0.045, 0.048, shine=0.24)
    mouth(head, -0.03, 0.046, ink="#2b1712")
    blush(head, 0.26, -0.025, 0.05, "#ff7a6a")
    neck_at(0.13, 0.36, 0.17)


def candy_house():
    """비가 오면 지붕이 조금 줄어드는 과자집. 문을 활짝 열고 손님을 부른다."""
    cookie, dark, icing = "#dc9a5e", "#b9733f", "#fffaf4"
    body = dough(cookie, 0.02)
    body.box((0, 0, 0.36), (0.74, 0.62, 0.66), radius=0.08)
    body.limb([(0.0, -0.12, 0.72), (0.0, 0.12, 0.72)], 0.24, blend=0.02)
    for side in (-1, 1):
        body.limb([(side * 0.36, -0.02, 0.36), (side * 0.51, -0.07, 0.47)], [0.058, 0.074], blend=0.015)
    body.build()
    # 설탕 눈이 녹아 흐르는 지붕
    snow = dough(icing, 0.045)
    for side in (-1, 1):
        snow.box((side * 0.245, 0, 0.875), (0.66, 0.84, 0.17), radius=0.08, rot=(0, side * 40, 0))
        for i, y in enumerate((-0.36, -0.12, 0.14, 0.36)):
            snow.egg((side * 0.475, y, 0.63 - 0.03 * (i % 2)), (0.07, 0.085, 0.1))
    for x, z in ((-0.36, 0.71), (-0.2, 0.85), (0.2, 0.85), (0.36, 0.71)):
        snow.egg((x, -0.41, z), (0.075, 0.05, 0.085))
    snow.build()
    colors = ("#ff6f86", "#ffcf4a", "#5fcfa0", "#6fb8f5", "#c08bf0")
    for i in range(5):
        t = (i - 2) / 2
        ball((t * 0.37, -0.43, 1.05 - abs(t) * 0.32), (0.055, 0.05, 0.055), colors[i], gloss=True, seg=18)
    for side in (-1, 1):
        for i, (far, y) in enumerate(((0.17, -0.14), (0.33, 0.1), (0.15, 0.27))):
            ball((side * far, y, 1.115 - far * 0.84), (0.05, 0.05, 0.045), colors[(i + (side > 0) * 2) % 5], gloss=True, seg=16)
    cyl((0.24, 0.18, 1.12), 0.085, 0.34, dark, bevel=0.03, seg=24)
    ball((0.24, 0.18, 1.3), (0.115, 0.115, 0.05), icing, seg=20)
    front = body.face((0, 0, 0.4))
    # 창문 같은 눈과 문 같은 입
    for side in (-1, 1):
        plate(front, side * 0.2, 0.1, 0.092, 0.092, "#fff0b8", lift=0.01, power=4, seg=40, rings=4)
    dots(front, 0.2, 0.1, 0.046, base=0.01)
    plate(front, 0, -0.17, 0.098, 0.135, "#8a4632", lift=0.01, seg=44, outline=lambda a: (math.cos(a) * min(1.0, 1.18 - 0.18 * abs(math.sin(a))) if math.sin(a) > 0 else max(-1.0, min(1.0, math.cos(a) * 1.5)), math.sin(a) if math.sin(a) > 0 else max(-1.0, math.sin(a) * 1.5)))
    patch(front, 0, -0.2, 0.055, 0.05, "#ff8fa3", lift=0.012, seg=22, rings=3, base=0.012, floating=True)
    blush(front, 0.265, -0.035, 0.045, "#ff7a5c")
    neck_at(0.17, 0.38, 0.32)


def slime():
    """작은 은하 하나를 통째로 삼킨 젤리. 배 속에서 별이 반짝인다."""
    shades = ("#3a2c86", "#5a3fb8", "#9a58d8", "#ff86c8")
    body = dough(shades[1], 0.05)
    body.egg((0, 0, 0.36), (0.47, 0.41, 0.38), power=2.3, trim=lambda p: 0.02 - p[:, 2], edge=0.06)
    # 바닥에 퍼진 자락과 흘러내리는 방울
    for i in range(9):
        a = i / 9 * math.tau + 0.25
        far = 1.0 + 0.09 * (-1) ** i
        body.egg((math.cos(a) * 0.45 * far, math.sin(a) * 0.4 * far, 0.075), (0.16, 0.15, 0.078), blend=0.05)
    body.limb([(0, 0, 0.7), (0.0, 0, 0.86), (0.07, -0.01, 0.98), (0.17, -0.02, 0.97)], [0.17, 0.09, 0.062, 0.045], blend=0.07)

    def night(points):
        result = []
        for z in points[:, 2]:
            t = min(2.999, max(0.0, (z - 0.03) / 0.86 * 3))
            result.append(mix(shades[int(t)], shades[int(t) + 1], t - int(t)))
        return result

    body.build(gloss=True, paint=night)
    head = body.face((0, 0, 0.4))
    for x, z, size, turn in ((-0.29, 0.13, 0.05, 12), (0.27, 0.17, 0.062, -14), (-0.14, 0.27, 0.036, 20), (0.36, -0.03, 0.036, 8), (-0.36, -0.06, 0.04, -10), (0.1, -0.235, 0.045, 14), (-0.16, -0.24, 0.032, 0)):
        plate(head, x, z, size, size, "#ffe680", lift=0.012, turn=turn, gloss=True, seg=40, rings=3,
              outline=lambda a: tuple(v * (0.6 + 0.4 * (0.5 + 0.5 * math.cos((a - math.pi / 2) * 5)) ** 1.3) for v in (math.cos(a), math.sin(a))))
    dots(head, 0.155, 0.015, 0.05, shine=0.3)
    mouth(head, -0.07, 0.046, "smile")
    blush(head, 0.245, -0.055, 0.052, "#ff6fc0")
    neck_at(0.12, 0.44, 0.38)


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
    dice, yoyo, spin_top, windup, jack_box, nutcracker, genie, ufo,
    gummy, lollipop, marshmallow, ginger, cotton, choco, candy_house, slime,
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
