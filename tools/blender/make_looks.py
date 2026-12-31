"""캐릭터 꾸미기에서 고르는 머리, 얼굴, 모자, 안경, 옷을 만든다. 이름은 scripts/core/looks.gd와 맞춘다.

blender --background --factory-startup --python tools/blender/make_looks.py [-- 이름 ... 확인용.png]
게임에서 색을 고르는 부분(피부, 머리카락, 모자, 옷)은 흰색과 옅은 회색으로만 만든다. 게임이 고른 색을 그 위에 곱한다.
머리에 붙는 것은 목을, 옷은 엉덩이를, 팔과 다리는 어깨와 고관절을 원점으로 삼는다.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *  # noqa: F403
from faces import *  # noqa: F403

# 고른 색이 그대로 나오는 흰색과, 한 단계 짙게 나오는 색들
FULL = "#ffffff"
SHADE = "#e2dde6"
DEEP = "#c6bfcd"
CREAM = "#fff6e2"
DENIM = "#8f9ccb"
HEAD = (0, 0, 0.3), (0.34, 0.31, 0.3)


def _head():
    return Skin(*HEAD, egg(0.06))


# ---------------------------------------------------------------- 몸
def skin_head():
    _head().build(FULL, 28)


def skin_hand():
    ball((0, -0.03, -0.24), (0.07, 0.07, 0.075), FULL, seg=12)


def skin_foot():
    ball((0, -0.04, -0.22), (0.082, 0.12, 0.06), FULL, seg=14)


def skin_leg():
    tube([(0, 0, 0), (0, 0, -0.17)], 0.068, FULL, sides=12)
    skin_foot()


def sleeve():
    tube([(0, 0, 0), (0, -0.02, -0.14)], 0.075, FULL, sides=12)


def trouser():
    tube([(0, 0, 0), (0, 0, -0.13)], 0.092, FULL, sides=12)


# ---------------------------------------------------------------- 얼굴
def face_smile():
    face(_head(), spread=0.13, height=-0.055, eye=0.03, mouth="smile", mouth_drop=0.075)


def face_happy():
    skin = _head()
    shut(skin, 0.13, -0.045, 0.042, "up", line=0.24)
    blush(skin, 0.18, -0.105, 0.034)
    lips(skin, -0.115, 0.045, "laugh")


def face_sleepy():
    skin = _head()
    shut(skin, 0.13, -0.06, 0.04, "down", line=0.22)
    blush(skin, 0.18, -0.112, 0.034)
    lips(skin, -0.145, 0.02, "o")


def face_cat():
    skin = _head()
    beads(skin, 0.135, -0.05, 0.036)
    blush(skin, 0.19, -0.11, 0.036)
    lips(skin, -0.12, 0.042, "w", line=0.2)


# ---------------------------------------------------------------- 머리카락
def _hair(high=0.3):
    ball((0, 0.05, 0.36), (0.365, 0.325, high), FULL, seg=24)


def _bangs(drop=0.0):
    for x, r, z in ((-0.2, 0.13, 0.5), (0.0, 0.14, 0.54), (0.19, 0.13, 0.5)):
        ball((x, -0.21, z - drop), (r, 0.11, 0.09), FULL, rot=(0, x * 80, 0), seg=12)


def _locks(low=0.27, long=0.17):
    for side in (-1, 1):
        ball((side * 0.33, 0.02, low), (0.07, 0.12, long), FULL, seg=12)


def hair_bob():
    _hair()
    _bangs()
    _locks()


def hair_short():
    ball((0, 0.06, 0.41), (0.355, 0.31, 0.26), FULL, seg=24)
    # 옆으로 쓸어 넘긴 앞머리
    for x, r, z, turn in ((-0.2, 0.12, 0.5, -34), (-0.04, 0.15, 0.545, -20), (0.17, 0.15, 0.525, 22)):
        ball((x, -0.2, z), (r, 0.11, 0.075), FULL, rot=(0, turn, 0), seg=12)
    for side in (-1, 1):
        ball((side * 0.325, 0.03, 0.36), (0.055, 0.1, 0.1), FULL, seg=12)


def hair_long():
    _hair()
    _bangs()
    _locks(0.2, 0.25)
    ball((0, 0.21, 0.12), (0.32, 0.15, 0.36), FULL, seg=20)


def hair_pigtails():
    _hair()
    _bangs()
    for side in (-1, 1):
        ball((side * 0.375, 0.09, 0.42), (0.065,) * 3, SHADE, seg=12)
        tube(smooth([(side * 0.39, 0.09, 0.41), (side * 0.51, 0.08, 0.32), (side * 0.52, 0.06, 0.16), (side * 0.47, 0.05, 0.06)]), 0.105, FULL, sides=12,
             taper=lambda t: 0.62 + 0.5 * math.sin(math.pi * min(1.0, t * 0.75 + 0.1)) - 0.45 * max(0.0, t - 0.7) / 0.3)


def hair_bun():
    _hair()
    _bangs()
    # 앞에서도, 모자를 써도 보이게 정수리 뒤쪽에 묶는다.
    ball((0, 0.27, 0.68), (0.175, 0.16, 0.16), FULL, seg=18)
    ring((0, 0.21, 0.585), 0.11, 0.032, SHADE, rot=(34, 0, 0), seg=20)
    _locks(0.3, 0.1)


def hair_curly():
    _hair(0.29)
    rng = random.Random(4)
    for level, count, r in ((0.5, 9, 0.29), (0.34, 11, 0.36), (0.19, 9, 0.35)):
        for i in range(count):
            a = i / count * math.tau + level * 7
            x, y = math.sin(a) * r, math.cos(a) * r * 0.9 + 0.04
            # 얼굴은 가리지 않는다.
            if y < -0.08 and level < 0.45:
                continue
            ball((x, y, level + rng.uniform(-0.02, 0.02)), (0.115 + rng.random() * 0.02,) * 3, FULL, seg=12)
    for i in range(4):
        ball((-0.21 + i * 0.14, -0.215, 0.5 + (0.03 if i in (1, 2) else 0)), (0.095, 0.085, 0.085), FULL, seg=12)


def _lock(x, z, wide, long, turn, y=-0.24, thick=0.07):
    """이마 위로 흘러내리는 도톰한 머리카락 한 가닥"""
    ball((x, y, z), (wide, thick, long), FULL, rot=(0, turn, 0), seg=14)


def hair_crop():
    """짧게 깎은 스포츠 머리. 윗머리만 살짝 도톰하다."""
    ball((0, 0.05, 0.375), (0.352, 0.305, 0.25), FULL, seg=26)
    ball((0, 0.0, 0.52), (0.27, 0.26, 0.13), FULL, seg=22)
    for side in (-1, 1):
        ball((side * 0.33, -0.02, 0.33), (0.028, 0.06, 0.09), FULL, seg=12)


def hair_dandy():
    """이마를 덮는 앞머리를 옆으로 흘린 댄디컷"""
    ball((0, 0.055, 0.4), (0.368, 0.32, 0.27), FULL, seg=26)
    for x, z, wide, long, turn, y in ((0.22, 0.49, 0.115, 0.17, -52, -0.18), (0.07, 0.485, 0.125, 0.19, 46, -0.205), (-0.1, 0.465, 0.12, 0.175, 38, -0.2), (-0.245, 0.43, 0.085, 0.15, 22, -0.16)):
        _lock(x, z, wide, long, turn, y, 0.1)
    for side in (-1, 1):
        ball((side * 0.335, 0.02, 0.34), (0.045, 0.1, 0.12), FULL, seg=12)


def hair_parted():
    """가운데에서 양옆으로 갈라 넘긴 가르마 머리"""
    ball((0, 0.055, 0.4), (0.37, 0.32, 0.275), FULL, seg=26)
    for side in (-1, 1):
        ball((side * 0.115, -0.2, 0.575), (0.14, 0.1, 0.07), FULL, rot=(0, side * 30, 0), seg=16)
        ball((side * 0.245, -0.19, 0.475), (0.085, 0.085, 0.15), FULL, rot=(0, side * -28, 0), seg=16)
        ball((side * 0.338, 0.0, 0.35), (0.045, 0.1, 0.13), FULL, seg=12)


def hair_spiky():
    """젤을 발라 위로 세운 뾰족 머리"""
    ball((0, 0.05, 0.39), (0.36, 0.31, 0.255), FULL, seg=26)
    for x, y, z, high, wide, lean, turn in (
            (0.03, -0.06, 0.66, 0.3, 0.15, 16, 5), (-0.17, -0.05, 0.62, 0.28, 0.14, 14, -28), (0.21, -0.04, 0.61, 0.27, 0.135, 14, 32),
            (-0.07, 0.13, 0.65, 0.28, 0.15, -14, -12), (0.13, 0.14, 0.64, 0.27, 0.14, -16, 20), (-0.29, 0.06, 0.51, 0.23, 0.115, 0, -56), (0.3, 0.06, 0.51, 0.23, 0.115, 0, 58), (0, 0.27, 0.52, 0.24, 0.14, -48, 0)):
        cyl((x, y, z), wide, high, FULL, rot=(lean, turn, 0), top=0.035, bevel=0.03, seg=18)
    for x, turn in ((-0.17, 32), (0.0, 6), (0.17, -30)):
        _lock(x, 0.53, 0.115, 0.085, turn, -0.2, 0.09)
    for side in (-1, 1):
        ball((side * 0.33, 0.0, 0.34), (0.035, 0.08, 0.1), FULL, seg=12)


def hair_wolf():
    """층을 내고 목덜미를 기른 울프컷"""
    ball((0, 0.055, 0.405), (0.375, 0.325, 0.285), FULL, seg=26)
    for x, z, wide, long, turn, y in ((-0.23, 0.45, 0.095, 0.17, 30, -0.17), (-0.05, 0.485, 0.12, 0.165, 18, -0.21), (0.14, 0.475, 0.115, 0.17, -24, -0.2), (0.27, 0.42, 0.075, 0.16, -30, -0.14)):
        _lock(x, z, wide, long, turn, y, 0.095)
    ball((0, 0.2, 0.16), (0.29, 0.14, 0.27), FULL, seg=22)
    for side in (-1, 1):
        ball((side * 0.345, 0.04, 0.27), (0.055, 0.11, 0.17), FULL, rot=(0, side * 6, 0), seg=14)
        # 바깥으로 뻗친 목덜미
        ball((side * 0.27, 0.17, 0.06), (0.09, 0.09, 0.17), FULL, rot=(0, side * -42, 0), seg=16)


def hair_pompadour():
    """앞머리를 높이 부풀려 뒤로 넘긴 올백 머리"""
    ball((0, 0.06, 0.385), (0.355, 0.3, 0.25), FULL, seg=26)
    ball((0, -0.1, 0.6), (0.25, 0.2, 0.125), FULL, rot=(-14, 0, 0), seg=26)
    ball((0, 0.1, 0.57), (0.26, 0.22, 0.11), FULL, rot=(12, 0, 0), seg=22)
    for side in (-1, 1):
        ball((side * 0.17, -0.06, 0.56), (0.12, 0.2, 0.09), FULL, rot=(-8, side * 24, 0), seg=16)
        ball((side * 0.333, 0.01, 0.35), (0.032, 0.08, 0.12), FULL, seg=12)


# ---------------------------------------------------------------- 모자
def hat_claw():
    """집게 모양 모자"""
    ball((0, 0.02, 0.57), (0.35, 0.335, 0.165), FULL, seg=24)
    ball((0, -0.29, 0.56), (0.25, 0.18, 0.035), SHADE, rot=(10, 0, 0), seg=18)
    ball((0, 0.02, 0.745), (0.055,) * 3, SHADE, seg=10)


def hat_cap():
    # 앞머리가 모자를 뚫고 나오지 않게 머리카락보다 넉넉하게 덮는다.
    Skin((0, 0.0, 0.53), (0.42, 0.42, 0.25), puffy(2.3)).build(FULL, 28)
    ball((0, -0.46, 0.51), (0.28, 0.19, 0.032), SHADE, rot=(12, 0, 0), seg=20)
    ball((0, 0.0, 0.785), (0.04, 0.04, 0.024), DEEP, seg=10)


def hat_beret():
    ball((0.05, 0.05, 0.6), (0.39, 0.36, 0.105), FULL, rot=(4, 12, 0), seg=26)
    ring((0, 0.03, 0.535), 0.3, 0.032, SHADE, rot=(2, 5, 0), seg=30)
    tube([(0.07, 0.05, 0.68), (0.085, 0.05, 0.75)], 0.022, DEEP)


def hat_beanie():
    Skin((0, 0.0, 0.55), (0.415, 0.41, 0.26), puffy(2.15)).build(FULL, 28)
    for i in range(14):
        a = i / 14 * math.tau
        box((math.sin(a) * 0.405, math.cos(a) * 0.4, 0.53), (0.165, 0.085, 0.14), SHADE, 0.04, rot=(0, 0, -math.degrees(a)))
    for i in range(9):
        a = i / 8 * math.tau
        z = 0.0 if i == 8 else 0.02 * (-1) ** i
        ball((math.sin(a) * 0.055 * (i < 8), math.cos(a) * 0.055 * (i < 8), 0.86 + z), (0.065,) * 3, FULL, seg=10)


def _band(color=SHADE):
    points = [(math.sin(a) * 0.372, 0.03, 0.34 + math.cos(a) * 0.325) for a in (math.radians(-80 + i * 10) for i in range(17))]
    tube(points, 0.028, color, sides=10)


def hat_bunny():
    _band()
    for side, lean in ((-1, -9), (1, 16)):
        x = side * 0.13
        Skin((x + math.sin(math.radians(lean)) * 0.2, 0.03, 0.85), (0.085, 0.05, 0.21), rot=(0, lean, 0)).build(FULL, 18)
        ball((x + math.sin(math.radians(lean)) * 0.19, -0.012, 0.84), (0.045, 0.02, 0.14), DEEP, rot=(0, lean, 0), seg=14)


def hat_cat():
    _band()
    for side in (-1, 1):
        for size, y, color in ((1.0, 0.03, FULL), (0.6, -0.02, DEEP)):
            prism([(-0.11 * size, -0.05), (0.11 * size, -0.05), (0.02 * size * side, 0.2 * size)], 0.07, color, pos=(side * 0.21, y, 0.66), rot=(0, side * 24, 0), bevel=0.03, all_edges=True)


def hat_flower():
    ring((0, 0.03, 0.54), 0.31, 0.022, DEEP, rot=(-8, 0, 0), seg=36)
    for i in range(9):
        a = i / 9 * math.tau
        x, y = math.sin(a) * 0.325, 0.03 - math.cos(a) * 0.31
        z = 0.555 - math.cos(a) * 0.044 * -1
        size = 1.0 if i % 2 == 0 else 0.74
        for k in range(5):
            b = k / 5 * math.tau
            ball((x + math.cos(b) * 0.042 * size, y + math.sin(b) * 0.042 * size, z + 0.02), (0.034 * size, 0.034 * size, 0.024), FULL if i % 2 == 0 else SHADE, seg=9)
        ball((x, y, z + 0.035), (0.025 * size, 0.025 * size, 0.022), DEEP, seg=8)


# ---------------------------------------------------------------- 안경
def _glasses(shape, frame, lens=None, thick=0.013):
    skin = _head()
    for side in (-1, 1):
        x, y, z = skin.on(side * 0.13, -0.052, 0.03)
        turn = (0, 0, side * 17)
        outline = shape(side)
        points = [(px, 0, pz) for px, pz in outline]
        tube(points, thick, frame, closed=True, matrix=lib_matrix((x, y, z), turn), gloss=True, sides=8)
        if lens:
            prism(outline, 0.008, lens, pos=(x, y, z), rot=turn, bevel=0.0, gloss=True)
        tube([(x + side * 0.075, y + 0.015, z + 0.01), (side * 0.335, -0.06, 0.262), (side * 0.36, 0.05, 0.27)], thick * 0.8, frame, gloss=True, sides=6)
    left, right = (Vector(skin.on(side * 0.055, -0.04, 0.035)) for side in (-1, 1))
    tube([left, (left + right) / 2 + Vector((0, -0.006, 0.012)), right], thick * 0.9, frame, gloss=True, sides=6)


def lib_matrix(pos, rot):
    return Matrix.LocRotScale(Vector(pos), Euler([math.radians(a) for a in rot]), Vector((1, 1, 1)))


def _round(size, tall=1.0):
    return lambda side: [(math.cos(i / 24 * math.tau) * size, math.sin(i / 24 * math.tau) * size * tall) for i in range(24)]


def glasses_round():
    _glasses(_round(0.078), "#b07a4e")


def glasses_sun():
    def shape(side):
        result = []
        for i in range(24):
            a = i / 24 * math.tau
            u, v = math.cos(a), math.sin(a)
            size = (abs(u) ** 3.4 + abs(v) ** 3.4) ** (-1 / 3.4)
            result.append((u * size * 0.082, v * size * 0.056 + (0.008 if u * side > 0 else 0)))
        return result
    _glasses(shape, "#4a4258", "#5d5478", 0.012)


def glasses_heart():
    _glasses(lambda side: [(x, z - 0.004) for x, z in heart_outline(0.088)], "#ff86ac", "#ffb9d0", 0.012)


# ---------------------------------------------------------------- 옷: plain_은 색이 정해진 부분, clothes_는 색을 고르는 부분
def _torso(color, wide=0.225):
    ball((0, 0, 0.24), (wide, 0.19, 0.27), color, seg=20)


def plain_overalls():
    _torso(CREAM)
    for side in (-1, 1):
        ball((side * 0.1, -0.2, 0.33), (0.026, 0.014, 0.026), "#ffd35c", gloss=True, seg=8)
    prism(heart_outline(0.05), 0.02, "#ffffff", pos=(0, -0.2, 0.25), bevel=0.006)


def clothes_overalls():
    ball((0, 0, 0.14), (0.24, 0.205, 0.19), FULL, seg=20)
    box((0, -0.16, 0.26), (0.24, 0.07, 0.2), FULL, 0.05)
    for side in (-1, 1):
        tube([(side * 0.1, -0.17, 0.34), (side * 0.13, -0.09, 0.47), (side * 0.12, 0.08, 0.46), (side * 0.09, 0.17, 0.3)], 0.03, FULL)


def plain_hoodie():
    ball((0, 0, 0.09), (0.215, 0.185, 0.15), DENIM, seg=18)
    for side in (-1, 1):
        tube([(side * 0.055, -0.185, 0.4), (side * 0.06, -0.215, 0.3)], 0.013, "#fffaf6")


def clothes_hoodie():
    Skin((0, 0, 0.27), (0.245, 0.21, 0.235), puffy(2.4)).build(FULL, 24)
    ring((0, 0, 0.075), 0.205, 0.038, SHADE, scale=(1, 0.86, 1), seg=26)
    box((0, -0.195, 0.19), (0.23, 0.05, 0.12), SHADE, 0.024, rot=(-6, 0, 0))
    # 목 뒤로 넘긴 모자
    ball((0, 0.19, 0.44), (0.2, 0.12, 0.13), FULL, rot=(20, 0, 0), seg=18)
    ring((0, 0.02, 0.45), 0.16, 0.05, SHADE, rot=(-14, 0, 0), scale=(1.05, 1.0, 1.0), seg=24)


def plain_dress():
    for side in (-1, 1):
        ball((side * 0.075, -0.13, 0.435), (0.085, 0.07, 0.035), "#fffaf6", rot=(20, side * 14, 0), seg=14)
    for i in range(3):
        ball((0, -0.205 - 0.006 * (i == 1), 0.36 - i * 0.075), (0.018, 0.012, 0.018), "#ffd35c", gloss=True, seg=8)


def clothes_dress():
    _torso(FULL, 0.215)
    cyl((0, 0, 0.055), 0.33, 0.24, FULL, top=0.2, bevel=0.03, seg=26)
    for i in range(18):
        a = i / 18 * math.tau
        ball((math.sin(a) * 0.315, math.cos(a) * 0.315, -0.055), (0.06, 0.06, 0.035), SHADE, seg=9)
    ring((0, 0, 0.18), 0.205, 0.024, SHADE, scale=(1, 0.95, 1), seg=26)


def plain_stripe():
    ball((0, 0, 0.09), (0.225, 0.19, 0.16), DENIM, seg=18)
    _torso(CREAM)


def clothes_stripe():
    skin = Skin((0, 0, 0.24), (0.225, 0.19, 0.27))
    for z in (-0.05, 0.045, 0.135):
        belt(skin, z, 0.026, FULL, lift=0.012, seg=28)
    ring((0, 0, 0.45), 0.135, 0.028, FULL, scale=(1, 0.9, 1), seg=22)


def plain_apron():
    ball((0, 0, 0.09), (0.225, 0.19, 0.16), DENIM, seg=18)
    _torso(CREAM)
    prism(star_outline(0.05, 0.03), 0.02, "#ffd35c", pos=(0, -0.222, 0.3), bevel=0.008, gloss=True)


def clothes_apron():
    box((0, -0.175, 0.3), (0.22, 0.06, 0.2), FULL, 0.05)
    Skin((0, -0.012, 0.09), (0.255, 0.215, 0.17), puffy(2.6)).build(FULL, 24)
    box((0, -0.222, 0.1), (0.2, 0.035, 0.1), SHADE, 0.016)
    for side in (-1, 1):
        tube([(side * 0.09, -0.17, 0.38), (side * 0.1, -0.06, 0.48), (side * 0.05, 0.1, 0.46)], 0.02, SHADE)
        ball((side * 0.07, 0.225, 0.2), (0.07, 0.03, 0.05), SHADE, rot=(0, side * 24, 0), seg=12)


LOOKS = [value for name, value in list(globals().items())
         if callable(value) and (name in ("sleeve", "trouser") or name.startswith(("skin_", "face_", "hair_", "hat_", "glasses_", "plain_", "clothes_")))]

if __name__ == "__main__":
    reset()
    results = []
    names, sheet = chosen()
    for maker in LOOKS:
        if names and maker.__name__ not in names:
            continue
        maker()
        obj = finish(maker.__name__, "look")
        size = max(obj.dimensions)
        obj.scale = (1.15 / size,) * 3
        results.append(obj)
    if sheet:
        contact_sheet(results, sheet, columns=9, size=(1800, 1000))
