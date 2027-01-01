"""캐릭터 꾸미기에서 고르는 머리, 얼굴, 모자, 안경, 옷을 만든다. 이름은 scripts/core/looks.gd와 맞춘다.

blender --background --factory-startup --python tools/blender/make_looks.py [-- 이름 ... 확인용.png]
머리가 몸보다 크고 넓적한 아트 토이처럼 빚는다. 머리카락은 끝이 뾰족한 도톰한 가닥을 겹쳐 만든다.
게임에서 색을 고르는 부분(피부, 머리카락, 모자, 옷)은 흰색과 옅은 회색으로만 만든다. 게임이 고른 색을 그 위에 곱한다.
머리에 붙는 것은 목을, 옷은 엉덩이를, 팔과 다리는 어깨와 고관절을 원점으로 삼는다.
머리카락은 모자를 썼을 때의 모양(이름 뒤에 _hat)도 함께 만든다. 모자 속에 들어가는 윗머리를 매끈하게 깎아 뚫고 나오지 않는다.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np

import lib
from lib import *  # noqa: F403
from clay import Clay, shade
from faces import *  # noqa: F403

# 고른 색이 그대로 나오는 흰색과, 한 단계 짙게 나오는 색들
FULL = "#ffffff"
SHADE = "#dcd6e0"
DEEP = "#b9b1c1"
CREAM = "#fff9ee"
NAVY = "#5a6596"
CHARCOAL = "#565263"
GOLD = "#ffcf52"
LINE = "#3b303c"
# 머리: 가운데와 반지름, 네모지게 통통한 정도
C = np.array((0.0, 0.0, 0.345))
R = np.array((0.42, 0.352, 0.35))
POWER = 2.35
# 머리카락이 머리에서 부푼 두께
PUFF = np.array((0.03, 0.036, 0.075))
# 모자를 쓰면 cap_line보다 위쪽의 머리카락을 이 두께 안으로 깎는다.
UNDER = np.array((0.036, 0.042, 0.05))
# 눈의 자리(머리의 가운데에서)
EYE = (0.165, -0.085)


def cap_line(p):
    """모자가 덮는 높이. 뒤쪽이 앞쪽보다 낮다."""
    return C[2] + 0.1 - p[:, 1] * 0.3


def _super(p, center, radii, power=POWER):
    """네모지게 통통한 공까지의 거리"""
    part = np.maximum(1e-6, np.abs((p - center) / radii))
    near = (part ** power).sum(axis=1) ** (1 / power)
    slope = np.linalg.norm((part / near[:, None]) ** (power - 1) / radii, axis=1)
    return (near - 1) / np.maximum(1e-6, slope)


def on(yaw, pitch, out=0.0, puff=PUFF):
    """머리 겉면의 자리. yaw는 앞에서 오른쪽(+X)으로, pitch는 위로 돈 각도다."""
    a, b = math.radians(yaw), math.radians(pitch)
    way = np.array((math.sin(a) * math.cos(b), -math.cos(a) * math.cos(b), math.sin(b)))
    size = R + puff
    spot = way * (np.abs(way / size) ** POWER).sum() ** (-1 / POWER)
    normal = np.sign(way) * np.abs(spot / size) ** (POWER - 1) / size
    return C + spot + normal / np.linalg.norm(normal) * out


def _skin(part_from=0, alpha=0.5):
    """지금까지 만든 것을 매끈한 비닐로 바꾼다. 반짝이는 곳은 그대로 둔다."""
    for part in lib._parts[part_from:]:
        data = part.data.color_attributes["Col"].data
        values = np.empty(len(data) * 4, dtype=np.float32)
        data.foreach_get("color", values)
        values[3::4] = np.where(values[3::4] > 0.9, alpha, values[3::4])
        data.foreach_set("color", values)


def _drop(parts):
    for part in parts:
        lib._parts.remove(part)
        bpy.data.objects.remove(part)


# ---------------------------------------------------------------- 몸
def _head(ears=True):
    head = Clay(FULL, 0.02, 0.019)
    head.egg(C, R, taper=-0.045, power=POWER)
    if ears:
        for side in (-1, 1):
            head.egg((side * 0.45, 0.0, 0.262), (0.085, 0.05, 0.098), rot=(0, side * 8, side * -18), blend=0.016, power=2.15)
            head.egg((side * 0.474, -0.052, 0.262), (0.046, 0.03, 0.058), rot=(0, side * 8, side * -18), blend=0.03, carve=True)
    head.build()
    return head


def skin_head():
    head = _head()
    front = head.face(C)
    for side in (-1, 1):
        front.dye(side * 0.262, -0.18, 0.1, 0.072, "#ffb3ad", 0.62)
        # 귓속도 볼처럼 발그레하다.
        head.dye((side * 0.47, -0.035, 0.262), (0, -1, 0), (1, 0, 0), (0, 0, 1), 0.06, 0.08, "#ffc1b8", 0.7)
    shade(lib._parts, reach=0.16, power=0.7, floor=False)


def skin_neck():
    """몸통에 붙은 목. 엉덩이가 원점이다."""
    neck = Clay(FULL, 0.02, 0.016)
    neck.limb([(0, 0.01, 0.4), (0, 0.01, 0.23)], 0.088)
    neck.build()


def skin_arm():
    arm = Clay(FULL, 0.02, 0.015)
    arm.limb([(0, 0, 0), (0, -0.004, -0.1), (0, -0.012, -0.19)], [0.052, 0.05, 0.047])
    arm.egg((0, -0.016, -0.238), (0.063, 0.066, 0.066), power=2.4, blend=0.014)
    arm.limb([(0, -0.055, -0.205), (0, -0.088, -0.228)], [0.026, 0.028], blend=0.01)
    arm.build()
    shade(lib._parts, reach=0.1, power=0.6, floor=False)


def skin_leg():
    leg = Clay(FULL, 0.02, 0.016)
    leg.limb([(0, 0, 0), (0, 0, -0.21)], [0.074, 0.066])
    leg.egg((0, -0.032, -0.232), (0.083, 0.115, 0.056), power=2.4, blend=0.014, trim=lambda p: -0.279 - p[:, 2], edge=0.02)
    leg.build()
    shade(lib._parts, reach=0.1, power=0.6, floor=False)


def _tube(points, radii, low, high, hem=0.0):
    """팔이나 다리를 감싼 천. low와 high는 잘린 높이이고, hem은 끝을 접어 올린 폭이다."""
    cloth = Clay(FULL, 0.01, 0.015)
    cloth.limb(points, radii, trim=lambda p: np.maximum(low - p[:, 2], p[:, 2] - high), edge=0.02)
    if hem:
        cloth.limb(points, [r + 0.01 for r in radii], SHADE, blend=0.003, trim=lambda p: np.maximum(low - 0.004 - p[:, 2], p[:, 2] - low - hem), edge=0.014)
    cloth.build()
    shade(lib._parts, reach=0.1, power=0.6, floor=False)


def sleeve_short():
    _tube([(0, 0, 0.0), (0, 0, -0.14)], [0.064, 0.086], -0.108, 0.1, 0.02)


def sleeve_band():
    """반소매와 흰 손목 띠"""
    sleeve_short()
    band = Clay(FULL, 0.006, 0.012)
    band.limb([(0, -0.009, -0.158), (0, -0.0115, -0.182)], 0.057, trim=lambda p: np.abs(p[:, 2] + 0.17) - 0.017, edge=0.012)
    band.build()


def sleeve_long():
    _tube([(0, 0, 0.0), (0, -0.004, -0.1), (0, -0.012, -0.22)], [0.064, 0.08, 0.076], -0.192, 0.1, 0.034)


def leg_short():
    _tube([(0, 0, 0.03), (0, 0, -0.16)], [0.09, 0.104], -0.122, 0.1, 0.024)


def leg_long():
    _tube([(0, 0, 0.03), (0, 0, -0.24)], [0.09, 0.092], -0.214, 0.1, 0.03)


# ---------------------------------------------------------------- 얼굴. 볼은 피부에 물들어 있다.
def _face(draw):
    head = _head(ears=False)
    draw(head.face(C))
    _drop([head.part])


def _arc(x, z, w, h, start, end, count=9):
    return [(x + math.cos(math.radians(start + (end - start) * i / (count - 1))) * w, z + math.sin(math.radians(start + (end - start) * i / (count - 1))) * h) for i in range(count)]


def _eye(front, side, iris="#4d4453", pupil="#2a222e", lashes=0, wide=0.066, high=0.082, look=0.007):
    """흰자위가 있는 커다란 눈. lashes는 바깥쪽으로 뻗친 속눈썹의 수다."""
    x, z = side * EYE[0], EYE[1]
    patch(front, x, z, wide, high, "#ffffff", lift=0.009, seg=34, rings=5, gloss=True)
    patch(front, x - side * look, z - 0.003, wide * 0.85, high * 0.88, iris, lift=0.003, seg=30, rings=3, base=0.0085, floating=True, gloss=True)
    patch(front, x - side * look, z + 0.005, wide * 0.72, high * 0.75, pupil, lift=0.002, seg=28, rings=3, base=0.0115, floating=True, gloss=True)
    patch(front, x - side * look - wide * 0.24, z + high * 0.34, wide * 0.23, wide * 0.24, "#ffffff", lift=0.002, seg=14, rings=2, base=0.0135, floating=True, gloss=True)
    # 윗눈꺼풀의 선은 바깥쪽으로 갈수록 굵다.
    start, end = (158, 14) if side > 0 else (22, 166)
    stroke(front, _arc(x, z, wide * 1.02, high * 1.03, start, end), [0.006, 0.0105, 0.0125, 0.012 if lashes else 0.007], LINE, 0.004, high=0.7)
    for i in range(lashes):
        a = math.radians(16 + i * 25)
        points = [(x + side * math.cos(a - far * 0.12) * wide * (1.0 + far * 0.42), z + math.sin(a + far * 0.16) * high * (1.0 + far * 0.36)) for far in (0.0, 0.5, 1.0)]
        stroke(front, points, [0.0105, 0.008, 0.003], LINE, 0.004, high=0.7)


def _brows(front, z=0.082, length=0.042, thick=0.0125, tilt=-6, sides=(-1, 1), color="#4c3c44"):
    z -= 0.035
    for side in sides:
        a = math.radians(tilt)
        points = [(side * (EYE[0] + 0.008 + t * length * math.cos(a)), z + t * length * math.sin(a) + 0.16 * length * (1 - t * t)) for t in (-1, -0.5, 0, 0.5, 1)]
        stroke(front, points, [thick * 0.8, thick * 1.1, thick * 0.65], color, 0.002)


def face_smile():
    """동그랗고 반짝이는 눈에 짙은 눈썹"""
    def draw(front):
        for side in (-1, 1):
            _eye(front, side, "#7a5a4c", "#33262a", high=0.079, wide=0.067)
        _brows(front, thick=0.017, length=0.046)
        lips(front, -0.182, 0.042, "smile", ink="#8c4a50", line=0.2)
    _face(draw)


def face_happy():
    def draw(front):
        for side in (-1, 1):
            x, z = side * EYE[0], EYE[1] - 0.03
            stroke(front, _arc(x, z, 0.062, 0.064, 172, 8, 11), [0.0085, 0.0145, 0.0145, 0.0085], LINE, 0.002, high=0.7)
        _brows(front, z=0.088, thick=0.013)
        lips(front, -0.159, 0.058, "laugh")
    _face(draw)


def face_sleepy():
    def draw(front):
        for side in (-1, 1):
            x, z = side * EYE[0], EYE[1] - 0.004
            stroke(front, _arc(x, z, 0.062, 0.046, 188, 352, 11), [0.0085, 0.0135, 0.0135, 0.0085], LINE, 0.002, high=0.7)
            for i in range(2):
                a = math.radians(-22 - i * 27)
                stroke(front, [(x + side * math.cos(a) * 0.062 * r, z + math.sin(a) * 0.046 * r) for r in (1.0, 1.2, 1.42)], [0.009, 0.007, 0.003], LINE, 0.002)
        _brows(front, z=0.07, thick=0.011, tilt=-13)
        lips(front, -0.194, 0.027, "o")
    _face(draw)


def face_cat():
    """속눈썹이 긴 눈과 고양이 입"""
    def draw(front):
        for side in (-1, 1):
            _eye(front, side, lashes=2)
        _brows(front, thick=0.0115, length=0.04)
        lips(front, -0.182, 0.034, "w", ink=LINE, line=0.21)
    _face(draw)


def face_bean():
    """콩알처럼 까만 눈"""
    def draw(front):
        for side in (-1, 1):
            x, z = side * EYE[0], EYE[1]
            patch(front, x, z, 0.04, 0.054, "#33272f", lift=0.016, seg=26, rings=5, gloss=True)
            patch(front, x - 0.011, z + 0.02, 0.0105, 0.0115, "#ffffff", lift=0.002, seg=12, rings=2, base=0.0145, floating=True, gloss=True)
        _brows(front, z=0.07, thick=0.015, length=0.043)
        lips(front, -0.169, 0.03, "smile", ink="#c2545c", line=0.24)
    _face(draw)


def face_wink():
    def draw(front):
        _eye(front, 1, "#5f7f86", "#26333a", lashes=2)
        x, z = -EYE[0], EYE[1] - 0.026
        stroke(front, _arc(x, z, 0.062, 0.058, 172, 8, 11), [0.0095, 0.0145, 0.0145, 0.0085], LINE, 0.002, high=0.7)
        for i in range(2):
            a = math.radians(20 + i * 27)
            stroke(front, [(x - math.cos(a) * 0.062 * r, z + math.sin(a) * 0.058 * r) for r in (1.0, 1.2, 1.42)], [0.009, 0.007, 0.003], LINE, 0.002)
        _brows(front, thick=0.0115, length=0.04)
        lips(front, -0.164, 0.05, "laugh")
    _face(draw)


# ---------------------------------------------------------------- 머리카락
def _opening(top=0.14, wide=0.36, front=-0.09, middle=-0.04):
    """머리카락 사이로 얼굴이 드러나는 곳. top은 이마의 높이, wide는 양옆까지의 폭이다. 턱 밑에는 머리카락이 없다."""
    def inside(p):
        x, z = p[:, 0] / wide, np.maximum(p[:, 2] - C[2] - middle, 0) / (top - middle)
        deep = front + np.clip((C[2] - 0.17 - p[:, 2]) / 0.12, 0, 1) * 0.24
        return np.minimum((1 - np.sqrt(x * x + z * z)) * 0.2, deep - p[:, 1])
    return inside


class Hair(Clay):
    """머리에 꼭 맞는 머리카락. 끝이 뾰족한 가닥(strand)을 겹쳐 얹는다."""

    def __init__(self, puff=PUFF, cell=0.017, **opening):
        super().__init__(FULL, 0.012, cell)
        self.puff = np.array(puff)
        self.egg(C + (0, 0.008, 0.004), R + self.puff, power=POWER, trim=_opening(**opening), edge=0.03)

    def strand(self, path, radii, sink=0.52, blend=None):
        """겉면을 따라 흐르는 가닥. path는 (yaw, pitch[, 띄우는 거리])들이고, radii는 자리마다의 굵기다. sink만큼 머리 속에 묻는다."""
        points = [tuple(on(spot[0], spot[1], (spot[2] if len(spot) > 2 else 0.0) - size * sink, self.puff)) for spot, size in zip(path, radii)]
        return self.limb(points, radii, blend=blend, steps=7)

    def tail(self, points, radii, blend=None, flat=None):
        """머리에서 떨어져 늘어진 가닥"""
        return self.limb(points, radii, blend=blend, steps=7, flat=flat)

    def bangs(self, tips, root=(6, 74), size=0.112, sweep=0.5, low=None):
        """정수리에서 이마로 쏟아지는 앞머리. tips는 끝의 (yaw, pitch)들이다."""
        for i, tip in enumerate(tips):
            yaw, pitch = tip[0], tip[1] - 6
            wide = size * (tip[2] if len(tip) > 2 else 1.0)
            bend = root[0] + (yaw - root[0]) * sweep
            over = (yaw - root[0]) * 0.16
            self.strand([root, (bend, 54), (yaw + over, (pitch + 54) * 0.5), (yaw, pitch)], [wide * 0.6, wide * 1.12, wide * 1.04, 0.014])
        return self

    def locks(self, low=-0.02, wide=0.062, curl=0.05, yaw=66, back=0.0):
        """귀 앞으로 늘어진 옆머리. low는 끝의 높이, curl은 바깥으로 뻗치는 정도다."""
        for side in (-1, 1):
            top = on(side * yaw, 34, -0.03, self.puff)
            middle = on(side * (yaw - 2), -2, -0.012, self.puff)
            end = np.array((side * (0.368 + curl), -0.16 + back, low))
            before = np.array((side * 0.362, -0.172 + back, low * 0.55 + 0.32 * 0.45 - 0.03))
            self.tail([top, middle, before, end], [wide * 0.9, wide * 1.05, wide * 0.86, 0.012])
        return self

    def nape(self, low=0.06, count=5, size=0.105, spread=104):
        """뒷머리의 끝을 이루는 가닥"""
        for i in range(count):
            yaw = 180 + (i - (count - 1) / 2) * spread / max(1, count - 1) * 1.0
            a = math.radians(yaw)
            tip = np.array((math.sin(a) * 0.35, -math.cos(a) * 0.32, low - 0.012 * (i % 2)))
            self.tail([on(yaw, 46, -size * 0.6, self.puff), on(yaw, 2, -size * 0.55, self.puff), on(yaw + 3, -30, -size * 0.35, self.puff), tip], [size, size * 1.1, size * 0.9, 0.02])
        return self


def _finish_hair(hair, hat):
    """머리카락을 빚고, 머리에 가려 어두운 곳에 그늘을 넣는다."""
    if hat:
        # 모자 밑에서는 아래로 갈수록 부풀게 두어 층이 지지 않는다.
        hair.cut(lambda p: _super(p, C + (0, 0.008, 0.004), R + UNDER) - np.maximum(0, cap_line(p) - 0.03 - p[:, 2]) * 0.5)
    hair.build()
    before = len(lib._parts)
    head = _head()
    shade(lib._parts, reach=0.17, power=0.85, floor=False)
    _drop(lib._parts[before:] if head else [])


def hair_ponytail(hat):
    """높이 묶어 옆으로 넘긴 머리. 정수리에 새싹처럼 솟은 가닥이 있다."""
    hair = Hair()
    hair.bangs([(-53, 4), (-30, 12, 1.12), (-3, 13, 1.18), (25, 13, 1.12), (51, 3)], root=(8, 78))
    hair.locks(low=-0.03, curl=0.045)
    hair.nape(low=0.09, size=0.09)
    if hat:
        hair.tail([(0.2, 0.3, 0.33), (0.36, 0.4, 0.28), (0.45, 0.38, 0.06), (0.42, 0.33, -0.12), (0.52, 0.32, -0.21), (0.61, 0.31, -0.18)], [0.07, 0.115, 0.12, 0.085, 0.045, 0.01])
    else:
        hair.tail([(0.14, 0.13, 0.66), (0.28, 0.21, 0.83), (0.5, 0.27, 0.7), (0.6, 0.27, 0.38), (0.555, 0.24, 0.09), (0.68, 0.22, -0.06), (0.8, 0.2, -0.02)], [0.07, 0.125, 0.155, 0.15, 0.115, 0.062, 0.01])
        hair.tail([(0.2, 0.17, 0.77), (0.44, 0.19, 0.74), (0.58, 0.18, 0.42), (0.535, 0.19, 0.16), (0.6, 0.18, 0.0)], [0.05, 0.09, 0.1, 0.07, 0.012])
        hair.tail([(0.02, 0.0, 0.72), (0.0, -0.01, 0.82), (0.03, -0.03, 0.9), (0.12, -0.05, 0.925), (0.225, -0.06, 0.9)], [0.028, 0.04, 0.052, 0.046, 0.006])
    _finish_hair(hair, hat)


def _tie(at, way, radius, color="#ff8fa6", thick=0.026):
    """머리끈. way는 묶은 머리가 뻗는 방향이다."""
    turn = Vector(way).to_track_quat("Z", "Y").to_matrix().to_4x4()
    points = [(math.cos(i / 28 * math.tau) * radius, math.sin(i / 28 * math.tau) * radius, 0) for i in range(28)]
    tube(points, thick, color, closed=True, matrix=Matrix.Translation(Vector(at)) @ turn, sides=12)


def tie_ponytail(hat):
    if hat:
        _tie((0.245, 0.335, 0.325), (1, 0.6, -0.1), 0.078)
    else:
        _tie((0.175, 0.15, 0.71), (0.7, 0.4, 0.85), 0.09)


def hair_bob(hat):
    """턱선에서 안으로 말리는 단발"""
    hair = Hair()
    hair.bangs([(-47, 8), (-22, 15), (3, 14, 1.05), (28, 15), (50, 7)], root=(0, 78))
    for side in (-1, 1):
        hair.tail([on(side * 80, 40, -0.05), on(side * 92, 4, -0.02), np.array((side * 0.42, 0.06, 0.14)), np.array((side * 0.345, 0.0, 0.0))], [0.1, 0.115, 0.115, 0.03])
        hair.tail([on(side * 112, 40, -0.05), on(side * 122, 0, -0.02), np.array((side * 0.385, 0.19, 0.1)), np.array((side * 0.28, 0.17, -0.02))], [0.1, 0.12, 0.12, 0.035])
    hair.locks(low=0.07, curl=-0.02, wide=0.055)
    for yaw in (150, 180, 210):
        a = math.radians(yaw)
        hair.tail([on(yaw, 40, -0.06), on(yaw, 0, -0.04), np.array((math.sin(a) * 0.37, -math.cos(a) * 0.36, 0.1)), np.array((math.sin(a) * 0.27, -math.cos(a) * 0.27, -0.02))], [0.11, 0.13, 0.12, 0.035])
    _finish_hair(hair, hat)


def hair_short(hat):
    """옆으로 시원하게 쓸어 넘긴 짧은 머리"""
    hair = Hair(top=0.17, wide=0.37)
    hair.strand([(28, 62), (0, 50), (-32, 34), (-62, 12)], [0.11, 0.15, 0.13, 0.02])
    hair.strand([(30, 64), (14, 44), (-6, 28), (-34, 16)], [0.1, 0.13, 0.1, 0.02])
    hair.strand([(30, 66), (46, 48), (58, 28), (64, 6)], [0.1, 0.12, 0.1, 0.02])
    for side in (-1, 1):
        hair.strand([(side * 74, 44), (side * 82, 18), (side * 78, -10, -0.01)], [0.08, 0.075, 0.02])
    hair.strand([(150, 72), (60, 82), (-20, 68), (-50, 52)], [0.09, 0.13, 0.11, 0.03])
    hair.nape(low=0.09, size=0.085)
    _finish_hair(hair, hat)


def hair_long(hat):
    """허리까지 내려오는 긴 생머리"""
    hair = Hair()
    hair.bangs([(-46, 9), (-20, 17, 1.05), (6, 14, 1.05), (31, 17), (52, 8)], root=(-6, 78))
    hair.locks(low=-0.06, curl=0.0, wide=0.056)
    for side in (-1, 1):
        hair.tail([on(side * 118, 40, -0.06), on(side * 122, 0, -0.03), np.array((side * 0.4, 0.2, 0.02)), np.array((side * 0.42, 0.2, -0.24)), np.array((side * 0.5, 0.17, -0.34))], [0.11, 0.125, 0.12, 0.1, 0.014])
    for yaw, out in ((146, 0.02), (180, 0.0), (214, 0.02)):
        a = math.radians(yaw)
        x, y = math.sin(a), -math.cos(a)
        hair.tail([on(yaw, 40, -0.07), on(yaw, -4, -0.04), np.array((x * 0.38, y * 0.34, -0.02)), np.array((x * 0.4, y * 0.31, -0.26)), np.array((x * 0.44, y * 0.3, -0.37 + out))], [0.12, 0.14, 0.14, 0.12, 0.02])
    _finish_hair(hair, hat)


def hair_pigtails(hat):
    """양쪽으로 묶어 동그랗게 부푼 머리"""
    hair = Hair()
    hair.bangs([(-48, 8), (-22, 16), (2, 13, 1.05), (27, 16), (50, 7)], root=(0, 78))
    hair.locks(low=0.03, curl=0.02, wide=0.052)
    hair.nape(low=0.1, size=0.085)
    low = -0.16 if hat else 0.0
    for side in (-1, 1):
        hair.tail([(side * 0.38, 0.14, 0.47 + low), (side * 0.52, 0.15, 0.5 + low), (side * 0.63, 0.13, 0.33 + low), (side * 0.6, 0.11, 0.13 + low), (side * 0.7, 0.1, 0.03 + low)], [0.06, 0.105, 0.13, 0.1, 0.012])
        hair.tail([(side * 0.48, 0.09, 0.5 + low), (side * 0.6, 0.06, 0.36 + low), (side * 0.56, 0.05, 0.17 + low), (side * 0.6, 0.05, 0.08 + low)], [0.05, 0.08, 0.06, 0.01])
    _finish_hair(hair, hat)


def tie_pigtails(hat):
    low = -0.16 if hat else 0.0
    for side in (-1, 1):
        _tie((side * 0.435, 0.143, 0.49 + low), (side, 0.05, 0.16), 0.075, "#ffd35c")


def hair_bun(hat):
    """정수리에 동그랗게 말아 올린 똥머리"""
    hair = Hair(top=0.17)
    hair.bangs([(-44, 14), (-12, 24, 1.1), (22, 21, 1.05), (48, 11)], root=(10, 76))
    hair.locks(low=0.04, curl=0.03, wide=0.05)
    for yaw in (130, 157, 180, 203, 230):
        # 목덜미에서 정수리로 끌어 올린 결
        hair.strand([(yaw, -34, -0.02), (yaw, 2), (yaw * 0.6 + 72, 40), (180, 74)], [0.05, 0.1, 0.1, 0.06], sink=0.66)
    if hat:
        hair.egg((0, 0.42, 0.22), (0.13, 0.12, 0.125))
    else:
        hair.egg((0, 0.1, 0.825), (0.165, 0.16, 0.145), power=2.2)
        hair.tail([(-0.13, 0.05, 0.795), (0.02, -0.04, 0.885), (0.14, 0.09, 0.905)], [0.05, 0.075, 0.03])
        hair.tail([(0.15, 0.06, 0.775), (0.1, 0.24, 0.845), (-0.06, 0.2, 0.925)], [0.05, 0.07, 0.03])
    _finish_hair(hair, hat)


def tie_bun(hat):
    if hat:
        _tie((0, 0.36, 0.23), (0, 1, 0), 0.09, "#b9a5f5")
    else:
        _tie((0, 0.085, 0.74), (0, 0.08, 1), 0.125, "#b9a5f5")


def hair_curly(hat):
    """몽글몽글한 곱슬머리"""
    hair = Hair(top=0.17)
    rng = random.Random(4)
    for pitch, count, size in ((84, 1, 0.13), (56, 8, 0.115), (30, 12, 0.108), (4, 11, 0.105), (-20, 9, 0.1)):
        for i in range(count):
            yaw = i / count * 360 + pitch * 2.3
            near = abs((yaw + 180) % 360 - 180)
            if near < (78 if pitch < 20 else 0):
                continue
            hair.egg(tuple(on(yaw, pitch + rng.uniform(-3, 3), -0.02)), size * rng.uniform(0.92, 1.12), blend=0.012)
    for yaw, pitch, size in ((-54, 14, 0.075), (54, 14, 0.075), (-38, 27, 0.08), (38, 28, 0.08), (-13, 32, 0.088), (14, 33, 0.085)):
        hair.egg(tuple(on(yaw, pitch, -0.012)), size, blend=0.012)
    _finish_hair(hair, hat)


def hair_crop(hat):
    """짧게 깎은 스포츠 머리. 윗머리만 앞으로 세운다."""
    hair = Hair(puff=(0.014, 0.02, 0.02), top=0.2, wide=0.4, front=-0.06)
    for yaw, pitch in ((-46, 32), (-28, 36), (-9, 38), (10, 38), (29, 36), (47, 32)):
        hair.strand([(yaw * 0.6, 78), (yaw * 0.9, 60, 0.02), (yaw, pitch + 8, 0.035), (yaw * 1.02, pitch, 0.03)], [0.09, 0.085, 0.07, 0.028], sink=0.4)
    for side in (-1, 1):
        hair.strand([(side * 70, 30), (side * 74, 8), (side * 72, -8, -0.01)], [0.05, 0.05, 0.016], sink=0.6)
    _finish_hair(hair, hat)


def hair_dandy(hat):
    """이마를 덮는 앞머리를 옆으로 흘린 댄디컷"""
    hair = Hair(top=0.15)
    for tip, bend in (((-56, 4), -46), ((-37, 9), -20), ((-15, 11), 2), ((8, 13), 22), ((30, 12), 38)):
        hair.strand([(38, 74), (bend, 48), (tip[0] + 8, 27), tip], [0.09, 0.13, 0.108, 0.018])
    hair.strand([(40, 74), (56, 46), (60, 22), (54, 2)], [0.09, 0.115, 0.095, 0.018])
    for side in (-1, 1):
        hair.strand([(side * 76, 44), (side * 84, 16), (side * 76, -14, -0.01)], [0.085, 0.085, 0.02])
    hair.nape(low=0.08, size=0.095)
    _finish_hair(hair, hat)


def hair_parted(hat):
    """가운데에서 양옆으로 갈라 넘긴 가르마 머리"""
    hair = Hair(top=0.2, wide=0.36)
    for side in (-1, 1):
        hair.strand([(side * 2, 70), (side * 16, 52), (side * 40, 30), (side * 62, 2, 0.01)], [0.075, 0.12, 0.115, 0.018])
        hair.strand([(side * 3, 60), (side * 10, 42), (side * 26, 28), (side * 47, 12, 0.012)], [0.05, 0.085, 0.085, 0.016])
        hair.strand([(side * 4, 76), (side * 52, 56), (side * 74, 28), (side * 76, -8)], [0.09, 0.13, 0.105, 0.02])
    hair.nape(low=0.08, size=0.095)
    _finish_hair(hair, hat)


def hair_spiky(hat):
    """젤을 발라 위로 세운 뾰족 머리"""
    hair = Hair(top=0.17)
    hair.bangs([(-46, 13), (-20, 20), (4, 17), (28, 21), (49, 12)], root=(0, 76), size=0.1)
    if not hat:
        for yaw, pitch, far, size in ((-12, 60, 0.17, 0.115), (28, 62, 0.16, 0.11), (-58, 52, 0.16, 0.11), (64, 50, 0.16, 0.11), (-104, 40, 0.15, 0.11), (106, 38, 0.15, 0.11),
                                      (150, 58, 0.15, 0.12), (-148, 58, 0.15, 0.12), (180, 34, 0.14, 0.12), (0, 88, 0.18, 0.12)):
            hair.strand([(yaw, pitch - 16), (yaw, pitch - 4, 0.03), (yaw * 1.02 + 9, pitch + 4, far)], [size, size * 0.85, 0.012], sink=0.5)
    for side in (-1, 1):
        hair.strand([(side * 74, 36), (side * 80, 12), (side * 74, -10, 0.0)], [0.075, 0.07, 0.016])
    hair.nape(low=0.08, size=0.09)
    _finish_hair(hair, hat)


def hair_wolf(hat):
    """층을 내고 목덜미를 기른 울프컷"""
    hair = Hair()
    hair.bangs([(-52, 1), (-30, 10), (-8, 16), (14, 11), (36, 13), (55, 1)], root=(-14, 76), size=0.1)
    for side in (-1, 1):
        hair.tail([on(side * 84, 44, -0.05), on(side * 90, 14, -0.02), np.array((side * 0.45, 0.07, 0.17)), np.array((side * 0.52, 0.06, 0.07))], [0.09, 0.1, 0.08, 0.012])
        hair.tail([on(side * 122, 30, -0.06), on(side * 126, -10, -0.03), np.array((side * 0.33, 0.21, -0.04)), np.array((side * 0.45, 0.22, -0.16))], [0.1, 0.11, 0.09, 0.012])
    hair.locks(low=0.04, curl=0.06, wide=0.05)
    for yaw, tip in ((152, (0.2, 0.3, -0.17)), (180, (0.0, 0.33, -0.2)), (208, (-0.2, 0.3, -0.17))):
        a = math.radians(yaw)
        hair.tail([on(yaw, 40, -0.07), on(yaw, -4, -0.05), np.array((math.sin(a) * 0.3, -math.cos(a) * 0.3, 0.0)), np.array(tip)], [0.11, 0.12, 0.1, 0.014])
    _finish_hair(hair, hat)


def hair_pompadour(hat):
    """앞머리를 높이 부풀려 뒤로 넘긴 올백 머리"""
    hair = Hair(puff=(0.02, 0.026, 0.026), top=0.2, wide=0.37)
    if hat:
        hair.bangs([(-40, 26), (-14, 31), (14, 31), (40, 26)], root=(0, 78), size=0.09)
    else:
        for yaw, wide in ((-34, 0.115), (0, 0.135), (34, 0.115)):
            hair.strand([(yaw * 1.25, 34, -0.02), (yaw * 1.1, 45, 0.075), (yaw * 0.9, 66, 0.1), (yaw * 0.3 + (180 if yaw == 0 else 0), 86, 0.03)], [wide * 0.72, wide, wide * 1.05, wide * 0.5], sink=0.35)
        for side in (-1, 1):
            hair.strand([(side * 56, 24, -0.01), (side * 74, 32), (side * 104, 38), (side * 140, 34)], [0.05, 0.075, 0.085, 0.03], sink=0.62)
    for side in (-1, 1):
        hair.strand([(side * 70, 26), (side * 76, 6), (side * 72, -12, -0.01)], [0.05, 0.055, 0.016], sink=0.6)
    hair.nape(low=0.1, size=0.08)
    _finish_hair(hair, hat)


# ---------------------------------------------------------------- 모자: 모자 속 머리(UNDER)보다 넉넉하게 덮는다.
def _shell(hat, grow, line=0.0, color=FULL, top=9.0, blend=0.004, edge=0.03):
    """머리를 덮는 껍질. grow는 머리보다 부푼 두께, line은 cap_line에서 잰 아래 끝의 높이, top은 거기에서 위로 덮는 폭이다."""
    low = lambda p: cap_line(p) + line
    hat.egg(C + (0, 0.008, 0.004), R + UNDER + np.array(grow), color, power=2.25, blend=blend, trim=lambda p: np.maximum(low(p) - p[:, 2], p[:, 2] - low(p) - top), edge=edge)


def _over(yaw, pitch, out=0.0):
    """모자를 쓰는 머리 겉면의 자리"""
    return on(yaw, pitch, out, UNDER)


def _hat_done():
    shade(lib._parts, reach=0.13, power=0.75, floor=False)


def _brim(hat, y, z, wide, deep, color, bend=0.1, thick=0.026):
    """앞으로 내민 챙. bend만큼 양옆이 처진다."""
    def distance(p):
        x, away = p[:, 0] / wide, (p[:, 1] - y) / deep
        flat = (np.sqrt(x * x + away * away) - 1) * min(wide, deep)
        high = np.abs(p[:, 2] - z + bend * x * x + (y - p[:, 1]) * 0.16) - thick
        return np.linalg.norm(np.maximum(np.stack([flat + thick, high + thick * 0.9], axis=1), 0), axis=1) + np.minimum(np.maximum(flat + thick, high + thick * 0.9), 0) - thick * 0.9
    hat._put(distance, (-wide, y - deep, z - bend - thick * 3), (wide, y + deep, z + thick * 3), color, 0.004, trim=lambda p: p[:, 1] + 0.12)


def hat_claw():
    """집게가 정수리에서 머리를 살포시 집은 모자"""
    hat = Clay(FULL, 0.006, 0.018)
    _shell(hat, (0.02, 0.022, 0.03))
    _shell(hat, (0.034, 0.036, 0.044), color=SHADE, top=0.055)
    for yaw in (0, 60, -60, 120, -120, 180):
        points = [tuple(_over(yaw, pitch, out)) for pitch, out in ((86, 0.06), (66, 0.06), (46, 0.055), (34, 0.036))]
        hat.limb(points, [0.03, 0.032, 0.034, 0.026], DEEP, steps=7)
    hat.egg(_over(0, 90, 0.055), (0.105, 0.105, 0.055), SHADE)
    hat.egg(_over(0, 90, 0.13), 0.055, FULL)
    hat.build()
    _hat_done()


def hat_cap():
    hat = Clay(FULL, 0.006, 0.018)
    _shell(hat, (0.028, 0.034, 0.07), line=-0.022)
    _brim(hat, -0.3, C[2] + 0.195, 0.37, 0.34, SHADE, bend=0.13)
    hat.egg(_over(0, 90, 0.072), (0.04, 0.04, 0.022), DEEP)
    hat.build()
    front = hat.face(C)
    # 앞판의 둥근 자수
    points = _arc(0, 0.29, 0.066, 0.052, 0, 345, 24)
    stroke(front, points + points[:1], 0.0125, SHADE, 0.004)
    _hat_done()


def hat_beret():
    hat = Clay(FULL, 0.02, 0.018)
    hat.egg((0.03, 0.05, 0.675), (0.52, 0.47, 0.175), rot=(-14, 8, 0), power=2.2)
    hat.egg((0.0, 0.012, 0.56), (0.445, 0.4, 0.05), SHADE, rot=(-15, 6, 0), blend=0.006, power=2.6)
    hat.limb([(0.06, 0.08, 0.82), (0.08, 0.09, 0.92)], [0.024, 0.02], SHADE, blend=0.01)
    hat.build()
    _hat_done()


def hat_beanie():
    hat = Clay(FULL, 0.006, 0.017)
    _shell(hat, (0.03, 0.032, 0.055), line=0.03)
    # 접어 올린 단의 골
    for i in range(26):
        yaw = i / 26 * 360
        rise = 9.0 * math.cos(math.radians(yaw))
        points = [tuple(_over(yaw, pitch + rise, 0.018)) for pitch in (14.0, 20.0, 26.0)]
        hat.limb(points, 0.046, SHADE, blend=0.01)
    # 보송한 방울
    middle = _over(0, 90, 0.1)
    hat.egg(middle, 0.105, FULL)
    for i in range(16):
        up = 1 - 2 * (i + 0.5) / 16
        flat = math.sqrt(1 - up * up)
        hat.egg(middle + np.array((math.cos(i * 2.4) * flat, math.sin(i * 2.4) * flat, up)) * 0.078, 0.052, FULL, blend=0.012)
    hat.build()
    _hat_done()


def _band(hat, color=SHADE):
    points = [tuple(_over(90 if pitch < 90 else -90, pitch if pitch < 90 else 180 - pitch, 0.008) + (0, -0.02, 0)) for pitch in range(2, 179, 16)]
    hat.limb(points, 0.034, color, steps=5)


def hat_bunny():
    hat = Clay(FULL, 0.008, 0.017)
    _band(hat)
    for side, bend in ((-1, 0.0), (1, 1.0)):
        root = _over(side * 90, 64, -0.02) + (0, -0.02, 0)
        up = [root, root + (side * 0.03, 0, 0.17), root + (side * (0.05 + bend * 0.05), -0.01 - bend * 0.02, 0.33)]
        if bend:
            up += [root + (0.23, -0.05, 0.31), root + (0.29, -0.07, 0.18)]
        hat.limb(up, [0.055, 0.085, 0.075, 0.075, 0.05] if bend else [0.055, 0.085, 0.052], flat=(1, 0.62, 1))
        inner = [p + np.array((0, -0.05, 0)) for p in (up[:3] if bend else up)]
        inner[0] = inner[0] + (0, 0, 0.05)
        hat.limb(inner, [0.03, 0.045, 0.028], DEEP, flat=(1, 0.5, 1), blend=0.003)
    hat.build()
    _hat_done()


def hat_cat():
    hat = Clay(FULL, 0.01, 0.017)
    _band(hat)
    for side in (-1, 1):
        root = _over(side * 90, 52, 0.0) + (0, -0.02, 0)
        tip = root + (side * 0.085, 0.0, 0.2)
        hat.limb([root, tip], [0.125, 0.032], flat=(1, 0.52, 1))
        hat.limb([root + (side * 0.012, -0.055, 0.045), tip + (side * -0.012, -0.03, -0.055)], [0.066, 0.02], DEEP, flat=(1, 0.4, 1), blend=0.003)
    hat.build()
    _hat_done()


def hat_flower():
    hat = Clay(SHADE, 0.006, 0.016)
    ring_ = [tuple(_over(yaw, 26 + 6 * math.cos(math.radians(yaw)), 0.0)) for yaw in range(0, 361, 24)]
    hat.limb(ring_, 0.026, DEEP, steps=4)
    hat.build()
    for i in range(11):
        yaw = i / 11 * 360
        at = _over(yaw, 26 + 6 * math.cos(math.radians(yaw)), 0.03)
        out = Vector(at - C).normalized()
        turn = Matrix.Translation(Vector(at)) @ out.to_track_quat("Z", "Y").to_matrix().to_4x4()
        size = 1.0 if i % 2 == 0 else 0.76
        color = FULL if i % 2 == 0 else SHADE
        for k in range(5):
            b = k / 5 * math.tau
            spot = turn @ Vector((math.cos(b) * 0.05 * size, math.sin(b) * 0.05 * size, 0))
            ball(spot, (0.043 * size, 0.043 * size, 0.043 * size), color, seg=14)
        ball(turn @ Vector((0, 0, 0.026)), (0.032 * size,) * 3, DEEP, seg=12)
    _hat_done()


# ---------------------------------------------------------------- 안경
def _glasses(shape, frame, lens=None, thick=0.0165, out=0.032):
    """눈 앞에 떠서 귀에 걸린 안경. 두꺼운 테가 얼굴을 따라 살짝 휜다."""
    head = _head(ears=False)
    front = head.face(C)
    spots = {side: Vector(front.on(side * EYE[0], EYE[1], 0.0)) + Vector((0, -out, 0)) for side in (-1, 1)}
    _drop([head.part])
    for side in (-1, 1):
        turn = Matrix.LocRotScale(spots[side], Euler((0, 0, math.radians(side * 15))), Vector((1, 1, 1)))
        outline = shape(side)
        tube([(x, 0, z) for x, z in outline], thick, frame, closed=True, matrix=turn, gloss=True, sides=12)
        if lens:
            prism(outline, 0.008, lens, pos=spots[side], rot=(0, 0, side * 15), bevel=0.0, gloss=True)
        rim = turn @ Vector((max(x for x, _ in outline) if side > 0 else min(x for x, _ in outline), 0, 0.02))
        tube(smooth([rim, Vector((side * 0.42, -0.262, 0.298)), Vector((side * 0.476, -0.13, 0.304)), Vector((side * 0.49, 0.03, 0.302))], 6), thick * 0.95, frame, gloss=True, sides=10)
    ends = []
    for side in (-1, 1):
        turn = Matrix.LocRotScale(spots[side], Euler((0, 0, math.radians(side * 15))), Vector((1, 1, 1)))
        outline = shape(side)
        ends.append(turn @ Vector((min(x for x, _ in outline) if side > 0 else max(x for x, _ in outline), 0, 0.012)))
    middle = (ends[0] + ends[1]) / 2 + Vector((0, -0.006, 0.014))
    tube(smooth([ends[0], middle, ends[1]], 6), thick * 0.9, frame, gloss=True, sides=10)


def _round(size, tall=1.0):
    return lambda side: [(math.cos(i / 40 * math.tau) * size, math.sin(i / 40 * math.tau) * size * tall) for i in range(40)]


def glasses_round():
    _glasses(_round(0.128), "#37303d", thick=0.018)


def glasses_sun():
    def shape(side):
        result = []
        for i in range(40):
            a = i / 40 * math.tau
            u, v = math.cos(a), math.sin(a)
            size = (abs(u) ** 3.2 + abs(v) ** 3.2) ** (-1 / 3.2)
            result.append((u * size * 0.122, v * size * 0.088 + (0.012 if u * side > 0 else 0)))
        return result
    _glasses(shape, "#4a4258", "#5d5478", 0.015)


def glasses_heart():
    _glasses(lambda side: [(x, z - 0.006) for x, z in heart_outline(0.132, 40)], "#ff7fa6", "#ffc1d6", 0.015)


# ---------------------------------------------------------------- 옷: plain_은 색이 정해진 부분, clothes_는 색을 고르는 부분
# 몸통은 엉덩이(z = 0)에서 목(z = 0.3)까지다.
def _torso(cloth, grow=0.0, color=None, trim=None, edge=0.012, blend=0.004, low=0.0):
    cloth.egg((0, 0, 0.125 - low / 2), (0.178 + grow, 0.146 + grow, 0.19 + grow + low / 2), color, taper=-0.17, power=2.55, trim=trim, edge=edge, blend=blend)


def _hips(cloth, color, top=0.045, grow=0.0):
    """바지의 엉덩이. 다리는 따로 움직인다."""
    cloth.egg((0, 0, -0.005), (0.188 + grow, 0.156 + grow, 0.098), color, power=2.7, blend=0.004, trim=lambda p: p[:, 2] - top, edge=0.014)


def _outfit(plain, tinted):
    """두 부분을 함께 놓고 그늘을 넣은 뒤 하나만 남긴다."""
    def maker(which):
        cloth = Clay(CREAM, 0.01, 0.012)
        plain(cloth)
        cloth.build()
        plain_parts = lib._parts[:]
        cloth = Clay(FULL, 0.01, 0.012)
        tinted(cloth)
        cloth.build()
        shade(lib._parts, reach=0.11, power=0.8, floor=False)
        _drop([part for part in lib._parts if (part in plain_parts) != (which == 0)])
    return maker


def _open_front(wide, spread=0.0, low=-9.0, high=9.0):
    """앞이 벌어진 겉옷에서 비어 있는 곳. 위로 갈수록 spread만큼 더 벌어진다."""
    def empty(p):
        slope = wide + spread * (p[:, 2] - 0.1)
        return np.maximum(np.minimum(slope - np.abs(p[:, 0]), -p[:, 1]), np.maximum(low - p[:, 2], p[:, 2] - high))
    return empty


def _rim(cloth, grow, empty, wide, color):
    """겉옷의 가장자리를 두른 단"""
    _torso(cloth, grow, color, trim=lambda p: np.abs(empty(p) + wide * 0.7) - wide, edge=0.01)


VEST = _open_front(0.082, 0.06, low=0.04, high=0.292)
JACKET = _open_front(0.045, 0.16, low=-0.03, high=0.3)


def _vest_plain(cloth):
    _torso(cloth, 0.0, "#fffdf8")
    _hips(cloth, NAVY, 0.05)
    _hips(cloth, "#4c5684", 0.052, 0.008)
    cloth.cut(lambda p: np.full(len(p), -1.0))
    # 어깨에서 허리로 가로지르는 끈과 작은 가방
    cloth.limb([(-0.1, -0.1, 0.285), (-0.02, -0.146, 0.2), (0.09, -0.152, 0.11), (0.165, -0.1, 0.03)], 0.017, GOLD, blend=0.002)
    _rim(cloth, 0.034, VEST, 0.017, "#fffdf8")
    cloth.box((0, -0.166, 0.028), (0.062, 0.02, 0.044), "#e9ecf5", radius=0.009, blend=0.002)
    cloth.box((0, -0.176, 0.028), (0.034, 0.012, 0.02), "#4c5684", radius=0.005, blend=0.002)
    cloth.box((0.196, -0.05, 0.0), (0.06, 0.1, 0.1), GOLD, radius=0.028, blend=0.002)


def _vest_tinted(cloth):
    _torso(cloth, 0.026, FULL, trim=VEST)
    for side in (-1, 1):
        cloth.box((side * 0.125, -0.142, 0.1), (0.078, 0.05, 0.05), SHADE, radius=0.014, rot=(4, 0, side * 32), blend=0.002)


def _overalls_plain(cloth):
    _torso(cloth, 0.0, CREAM)
    for side in (-1, 1):
        cloth.egg((side * 0.077, -0.166, 0.196), (0.02, 0.013, 0.02), GOLD, blend=0.002)
    cloth.egg((0, -0.17, 0.118), (0.03, 0.014, 0.024), "#fffdf8", blend=0.002)


def _overalls_tinted(cloth):
    _torso(cloth, 0.018, FULL, trim=lambda p: np.maximum(p[:, 2] - 0.068, -9))
    _hips(cloth, FULL, 0.09, 0.012)
    # 가슴판과 어깨끈
    _torso(cloth, 0.018, FULL, trim=lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - 0.098, p[:, 2] - 0.205), p[:, 1] + 0.03))
    _torso(cloth, 0.028, SHADE, trim=lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - 0.06, np.abs(p[:, 2] - 0.118) - 0.036), p[:, 1] + 0.03))
    for side in (-1, 1):
        cloth.limb([(side * 0.077, -0.14, 0.19), (side * 0.088, -0.09, 0.272), (side * 0.085, 0.02, 0.298), (side * 0.07, 0.11, 0.24), (side * 0.05, 0.15, 0.07)], 0.024, FULL)


def _hoodie_plain(cloth):
    _torso(cloth, -0.02, CHARCOAL)
    _hips(cloth, CHARCOAL, 0.03)
    for side in (-1, 1):
        cloth.limb([(side * 0.045, -0.142, 0.262), (side * 0.05, -0.174, 0.205), (side * 0.052, -0.182, 0.155)], [0.0115, 0.0115, 0.0145], "#fffdf8", blend=0.002)


def _hoodie_tinted(cloth):
    _torso(cloth, 0.03, FULL, trim=lambda p: 0.0 - p[:, 2], low=0.02)
    _torso(cloth, 0.036, SHADE, trim=lambda p: np.abs(p[:, 2] - 0.018) - 0.022, low=0.02)
    # 캥거루 주머니
    _torso(cloth, 0.043, SHADE, trim=lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) + np.maximum(p[:, 2] - 0.095, 0) * 0.9 - 0.105, np.abs(p[:, 2] - 0.095) - 0.044), p[:, 1] + 0.03))
    # 목 뒤로 넘긴 모자
    cloth.limb([(0.0, -0.118, 0.262), (0.115, -0.085, 0.292), (0.165, 0.03, 0.315), (0.115, 0.14, 0.32), (0, 0.18, 0.315), (-0.115, 0.14, 0.32), (-0.165, 0.03, 0.315), (-0.115, -0.085, 0.292), (0.0, -0.118, 0.262)],
               [0.028, 0.04, 0.05, 0.066, 0.074, 0.066, 0.05, 0.04, 0.028])
    cloth.egg((0, 0.175, 0.25), (0.125, 0.07, 0.085))


def _dress_plain(cloth):
    _torso(cloth, -0.02, CREAM)
    for side in (-1, 1):
        cloth.egg((side * 0.062, -0.1, 0.288), (0.072, 0.055, 0.024), "#fffdf8", rot=(24, side * 12, side * 18), power=2.5)
    for y, z in ((-0.139, 0.215), (-0.151, 0.155)):
        cloth.egg((0, y, z), (0.0155, 0.011, 0.0155), GOLD, blend=0.002)


def _dress_tinted(cloth):
    _torso(cloth, 0.008, FULL, trim=lambda p: 0.06 - p[:, 2])
    cloth.turned((0, 0, 0.0), (0.285, 0.262, 0.12), lambda z: 0.8 - 0.19 * z - 0.05 * z * z, FULL, blend=0.02, edge=0.02)
    cloth.turned((0, 0, -0.098), (0.296, 0.273, 0.022), lambda z: (1 - abs(z) ** 6) ** (1 / 6) * 0.97, SHADE, blend=0.004)
    _torso(cloth, 0.016, SHADE, trim=lambda p: np.abs(p[:, 2] - 0.095) - 0.016)


def _stripe_plain(cloth):
    _torso(cloth, 0.008, CREAM, trim=lambda p: 0.02 - p[:, 2])


def _stripe_tinted(cloth):
    _hips(cloth, FULL, 0.05)
    for z in (0.085, 0.145, 0.205):
        _torso(cloth, 0.013, FULL, trim=lambda p, z=z: np.abs(p[:, 2] - z) - 0.0145, edge=0.006)
    cloth.limb([(0.0, -0.088, 0.288), (0.075, -0.052, 0.3), (0.093, 0.02, 0.305), (0, 0.095, 0.31), (-0.093, 0.02, 0.305), (-0.075, -0.052, 0.3), (0, -0.088, 0.288)], 0.02, SHADE, blend=0.002)


def _apron_plain(cloth):
    _torso(cloth, 0.0, CREAM)
    _hips(cloth, NAVY, 0.05)
    cloth.limb([(0.0, -0.085, 0.288), (0.075, -0.05, 0.3), (0.093, 0.02, 0.305), (0, 0.095, 0.31), (-0.093, 0.02, 0.305), (-0.075, -0.05, 0.3), (0, -0.085, 0.288)], 0.018, "#fffdf8", blend=0.002)
    cloth.egg((0, -0.17, 0.205), (0.026, 0.014, 0.026), GOLD, blend=0.002)


def _apron_tinted(cloth):
    front = lambda p: p[:, 1] - 0.035
    cloth.turned((0, 0, 0.0), (0.232, 0.202, 0.118), lambda z: 0.94 - 0.06 * z, FULL, trim=front, edge=0.012)
    _torso(cloth, 0.016, FULL, trim=lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - 0.095, p[:, 2] - 0.245), p[:, 1] + 0.03))
    _torso(cloth, 0.024, SHADE, trim=lambda p: np.abs(p[:, 2] - 0.085) - 0.014)
    cloth.box((0, -0.196, 0.0), (0.17, 0.05, 0.085), SHADE, radius=0.02, blend=0.002)
    for side in (-1, 1):
        cloth.limb([(side * 0.08, -0.13, 0.23), (side * 0.085, -0.07, 0.29), (side * 0.06, 0.08, 0.3), (side * 0.02, 0.15, 0.2)], 0.017, SHADE, blend=0.002)
        cloth.egg((side * 0.06, 0.175, 0.085), (0.062, 0.026, 0.042), SHADE, rot=(0, side * -20, 0), blend=0.004)


def _jacket_plain(cloth):
    _torso(cloth, 0.0, "#fffdf8")


def _jacket_tinted(cloth):
    _hips(cloth, SHADE, 0.05)
    _torso(cloth, 0.03, FULL, trim=JACKET, low=0.05)
    # 접은 깃
    for side in (-1, 1):
        cloth.limb([(side * 0.066, -0.142, 0.17), (side * 0.092, -0.12, 0.25), (side * 0.112, -0.03, 0.305), (side * 0.07, 0.085, 0.322), (0, 0.108, 0.325)], [0.012, 0.032, 0.036, 0.034, 0.034], FULL, blend=0.004)
        cloth.box((side * 0.125, -0.15, 0.055), (0.07, 0.03, 0.014), SHADE, radius=0.006, rot=(0, 0, side * 32), blend=0.002)


OUTFITS = {name: _outfit(globals()[f"_{name}_plain"], globals()[f"_{name}_tinted"]) for name in ("overalls", "hoodie", "dress", "stripe", "apron", "vest", "jacket")}


def _makers():
    """이름 → [만드는 함수, 재질의 알파]. 피부와 머리카락은 비닐, 옷과 모자는 천이다."""
    result = {}
    for name, value in list(globals().items()):
        if not callable(value) or name.startswith("_"):
            continue
        if name.startswith(("hair_", "tie_")):
            result[name] = (lambda value=value: value(False), 0.5)
            result[name + "_hat"] = (lambda value=value: value(True), 0.5)
        elif name.startswith(("skin_", "face_")):
            result[name] = (value, 0.5)
        elif name.startswith(("hat_", "glasses_", "sleeve_", "leg_")):
            result[name] = (value, 1.0)
    for name, maker in OUTFITS.items():
        result["plain_" + name] = (lambda maker=maker: maker(0), 1.0)
        result["clothes_" + name] = (lambda maker=maker: maker(1), 1.0)
    return result


if __name__ == "__main__":
    reset()
    results = []
    names, sheet = chosen()
    for name, (maker, alpha) in _makers().items():
        # 이름이 hair_, hat_처럼 밑줄로 끝나면 그 종류를 모두 만든다.
        if names and not any(name == word or word.endswith("_") and name.startswith(word) for word in names):
            continue
        maker()
        if alpha < 1.0:
            _skin(alpha=alpha)
        obj = finish(name, "look")
        size = max(obj.dimensions)
        obj.scale = (1.15 / size,) * 3
        results.append(obj)
    if sheet:
        contact_sheet(results, sheet, columns=9, size=(1800, 1000))
