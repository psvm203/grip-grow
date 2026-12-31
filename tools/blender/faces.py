"""인형마다 다른 눈, 코, 입, 볼을 겉면(Skin)을 따라 그리는 도구.

눈의 반짝임은 단추 눈에만 작게 하나 넣는다. x와 z는 얼굴 가운데에서 잰 거리다.
"""
import math

from mathutils import Vector

import lib
from lib import BLUSH, INK, Skin, patch, prism, star_outline, stroke


# ---------------------------------------------------------------- 눈
def _mark(skin, x, z, out=0.01):
    """안경을 씌울 수 있게 눈의 자리를 적어 둔다."""
    lib._eyes.append(Vector(skin.on(x, z, out)))


def _ring(cx, cz, size, start, end, count=9, tall=1.0, turn=0.0):
    tilt = math.radians(turn)
    result = []
    for i in range(count):
        a = math.radians(start + (end - start) * i / (count - 1))
        u, v = math.cos(a) * size, math.sin(a) * size * tall
        result.append((cx + u * math.cos(tilt) - v * math.sin(tilt), cz + u * math.sin(tilt) + v * math.cos(tilt)))
    return result


def bead(skin, x, z, size, ink=INK, shine=0.24, wide=1.0, turn=0.0, puff=0.42, base=0.0, mark=True):
    """단추 눈. 작은 반짝임을 하나만 넣고, shine이 0이면 넣지 않는다."""
    if mark:
        _mark(skin, x, z, base + size * puff)
    patch(skin, x, z, size * wide, size, ink, lift=size * puff, turn=turn, gloss=True, seg=18, rings=4, base=base)
    if shine:
        spot = (-0.26 * size * wide, 0.36 * size)
        patch(skin, x, z, size * shine, size * shine, "#ffffff", lift=size * 0.05, turn=turn, gloss=True, seg=10, rings=2, at=spot,
              base=lambda a, b: base + size * puff * math.sqrt(max(0.0, 1 - (a / size / wide) ** 2 - (b / size) ** 2)) + 0.001, floating=True)


def beads(skin, spread, z, size, **more):
    for side in (-1, 1):
        bead(skin, side * spread, z, size, **{**more, "turn": more.get("turn", 0.0) * side})


def felt(skin, spread, z, size, ink=INK, wide=1.0, turn=0.0, base=0.0):
    """펠트를 오려 붙인 듯 반짝임이 없는 점 눈."""
    for side in (-1, 1):
        _mark(skin, side * spread, z)
        patch(skin, side * spread, z, size * wide, size, ink, lift=0.006, turn=turn * side, seg=18, rings=2, base=base)


def drowsy(skin, spread, z, size, lid, ink=INK, close=0.5, slant=0.0, base=0.0, line=0.15):
    """눈꺼풀이 반쯤 내려온 눈. close가 클수록 더 감긴다. slant가 양수면 바깥쪽이 처진다."""
    for side in (-1, 1):
        x = side * spread
        _mark(skin, x, z)
        patch(skin, x, z, size, size, ink, lift=size * 0.12, seg=22, rings=3, base=base, gloss=True)
        # 눈꺼풀: 아래쪽이 곧은 반원
        level = 1 - 2 * close
        rim = 1.1

        def half(angle, level=level):
            u, v = math.cos(angle), math.sin(angle)
            middle = (rim + level) / 2
            if v < 0:
                reach = (level - middle) / v
                if abs(u * reach) <= math.sqrt(max(0.0, rim * rim - level * level)):
                    return u * reach, middle + v * reach - middle
            # 가운데에서 뻗은 선이 원과 만나는 곳
            b = middle * v
            reach = -b + math.sqrt(max(0.0, b * b - middle * middle + rim * rim))
            return u * reach, v * reach

        middle = (rim + level) / 2
        tilt = math.radians(-slant * side)
        lift_at = (-math.sin(tilt) * middle * size, math.cos(tilt) * middle * size)
        patch(skin, x + lift_at[0], z + lift_at[1], size, size, lid, lift=size * 0.1, turn=-slant * side, seg=26, rings=3, outline=half, base=base + size * 0.17, floating=True)
        wide = math.sqrt(max(0.05, 1 - level * level)) * size * 1.12
        ends = [(x + t * wide * math.cos(tilt) - (level * size - size * 0.02 * (1 - t * t)) * math.sin(tilt), z + t * wide * math.sin(tilt) + (level * size - size * 0.05 * (1 - t * t)) * math.cos(tilt)) for t in (-1, -0.5, 0, 0.5, 1)]
        stroke(skin, ends, size * line, ink, out=base + size * 0.24)


def shut(skin, spread, z, size, kind="down", ink=INK, line=0.2, base=0.002, turn=0.0, sides=(-1, 1), lash=0):
    """선으로 그린 눈. down은 잠든 눈, up은 웃는 눈, flat은 지그시 감은 눈, squeeze는 꼭 감은 눈이다."""
    for side in sides:
        x = side * spread
        _mark(skin, x, z)
        if kind == "down":
            points = _ring(x, z + size * 0.45, size, 205, 335, 9, 0.9, turn * side)
        elif kind == "up":
            points = _ring(x, z - size * 0.45, size, 155, 25, 9, 1.0, turn * side)
        elif kind == "flat":
            points = _ring(x, z + size * 2.6, size * 2.8, 249, 291, 7, 1.0, turn * side)
        else:
            tip, back = x - side * size * 0.75, x + side * size * 0.8
            points = [(back, z + size * 0.72), (x, z + size * 0.32), (tip, z), (x, z - size * 0.32), (back, z - size * 0.72)]
        stroke(skin, points, size * line, ink, base)
        for i in range(lash):
            a = math.radians(-24 - i * 32)
            cx, cz = x, z + size * 0.45
            stroke(skin, [(cx + side * math.cos(a) * size * r, cz + math.sin(a) * size * r * 0.9) for r in (0.98, 1.25, 1.5)], size * line * 0.7, ink, base)


def goggle(skin, x, z, size, white="#ffffff", look=(0, 0), pupil=0.4, ink=INK, base=0.0, rim=None, puff=0.3, wide=1.0):
    """흰자가 보이는 동그란 눈. look은 눈동자가 보는 쪽(-0.5~0.5)이다."""
    _mark(skin, x, z, base + size * puff)
    if rim:
        patch(skin, x, z, size * wide * 1.16, size * 1.16, rim, lift=size * 0.1, seg=24, rings=3, base=base)
    patch(skin, x, z, size * wide, size, white, lift=size * puff, seg=24, rings=4, base=base + (size * 0.07 if rim else 0), gloss=True)
    spot = (look[0] * size * wide, look[1] * size)
    dome = lambda a, b: base + (size * 0.07 if rim else 0) + size * puff * math.sqrt(max(0.0, 1 - (a / size / wide) ** 2 - (b / size) ** 2))
    patch(skin, x, z, size * pupil, size * pupil, ink, lift=size * 0.05, seg=16, rings=3, at=spot, base=dome, floating=True, gloss=True)


def swirl(skin, spread, z, size, ink=INK, turns=2.1):
    """어질어질한 눈"""
    for side in (-1, 1):
        _mark(skin, side * spread, z)
        points = [(side * spread + math.cos(t * side) * size * (0.1 + 0.9 * t / (turns * math.tau)), z + math.sin(t * side) * size * (0.1 + 0.9 * t / (turns * math.tau))) for t in (i * 0.42 for i in range(int(turns * math.tau / 0.42) + 1))]
        stroke(skin, points, size * 0.11, ink, 0.003)


def brow(skin, x, z, length, tilt, thick=0.014, color=INK, bend=0.12, out=0.004):
    """눈썹. tilt가 양수면 안쪽이 내려간 화난 눈썹, 음수면 시무룩한 눈썹이다."""
    for side in (-1, 1):
        a = math.radians(tilt)
        points = [(side * (x + t * length * math.cos(a)), z + t * length * math.sin(a) + bend * length * (1 - t * t)) for t in (-1, -0.5, 0, 0.5, 1)]
        stroke(skin, points, thick, color, out, gloss=False)


# ---------------------------------------------------------------- 코, 입, 볼
def nose(skin, z, size, color=INK, shape="oval", x=0.0, puff=0.5):
    """코. oval은 동글납작, heart는 아래가 뾰족한 코다."""
    outline = (lambda a: (math.cos(a) * (1 + 0.28 * math.sin(a)), math.sin(a) * (0.82 if math.sin(a) > 0 else 1.0))) if shape == "heart" else None
    patch(skin, x, z, size, size * 0.72, color, lift=size * puff, gloss=True, seg=20, rings=4, outline=outline)


def lips(skin, z, size, kind, x=0.0, ink=INK, line=0.13, out=0.002, tongue="#ff8fa3"):
    """입. size는 입의 폭의 절반이다."""
    thick = size * line
    draw = lambda points, width=thick: stroke(skin, points, width, ink, out)
    if kind == "smile":
        draw(_ring(x, z + size * 0.75, size * 1.18, 218, 322))
    elif kind == "wide":
        # 양끝이 살짝 올라간 긴 입
        draw([(x + t * size, z + size * (0.1 * t * t + 0.13 * t ** 8)) for t in (i / 10 - 1 for i in range(21))])
    elif kind == "w":
        for side in (-1, 1):
            draw(_ring(x + side * size * 0.5, z, size * 0.5, 185, 355, 9, 0.85))
    elif kind == "y":
        # 코에서 내려온 선과 양쪽으로 갈라진 입
        draw([(x, z + size * 0.75), (x, z + size * 0.35), (x, z)])
        for side in (-1, 1):
            draw([(x, z), (x + side * size * 0.45, z - size * 0.28), (x + side * size, z - size * 0.12)])
    elif kind == "smirk":
        draw([(x - size * 0.8, z - size * 0.05), (x, z - size * 0.12), (x + size * 0.7, z + size * 0.12), (x + size, z + size * 0.42)])
    elif kind == "pout":
        draw(_ring(x, z - size * 0.85, size * 1.1, 145, 35))
    elif kind == "wavy":
        draw([(x + t * size, z + math.sin(t * 6.3) * size * 0.17) for t in (i / 12 - 1 for i in range(25))])
    elif kind == "o":
        patch(skin, x, z, size * 0.62, size * 0.78, "#a84660", lift=0.003, seg=18, rings=2, base=out, gloss=True)
    elif kind in ("laugh", "grin", "roar"):
        # 활짝 벌린 입: laugh는 혀, grin은 가지런한 이, roar는 송곳니와 혀
        high = {"laugh": 0.12, "grin": 0.12, "roar": 0.75}[kind]
        deep = {"laugh": 0.95, "grin": 0.8, "roar": 0.85}[kind]
        half = lambda a: (math.cos(a) * (1 if abs(math.sin(a)) < 0.6 or kind != "roar" else 0.97), math.sin(a) * (deep if math.sin(a) < 0 else high))
        patch(skin, x, z, size, size, "#93405a", lift=0.003, seg=30, rings=4, outline=half, base=out, gloss=True)
        if kind != "grin":
            patch(skin, x, z, size * 0.62, size * 0.36, tongue, lift=0.006, seg=18, rings=2, at=(0, -size * deep * 0.62), base=out + 0.004, floating=True)
        else:
            patch(skin, x, z, size * 0.86, size * 0.2, "#ffffff", lift=0.004, seg=20, rings=2, at=(0, -size * 0.12), base=out + 0.004, floating=True, gloss=True)
        if kind == "roar":
            for side in (-1, 1):
                fang(skin, x + side * size * 0.52, z + size * high * 0.72, size * 0.2, out + 0.004)
    elif kind == "cat":
        for side in (-1, 1):
            draw(_ring(x + side * size * 0.5, z, size * 0.5, 185, 340, 9, 0.7))


def fang(skin, x, z, size, base=0.004, color="#ffffff"):
    """입 아래로 나온 작은 송곳니"""
    patch(skin, x, z - size * 0.5, size * 0.75, size, color, lift=size * 0.3, seg=14, rings=2, base=base, gloss=True, floating=True,
          outline=lambda a: (math.cos(a) * (1 + 0.55 * math.sin(a)), math.sin(a)))


def blush(skin, spread, z, size, color=BLUSH, kind="round", base=0.0):
    """볼. hatch는 빗금을 그은 부끄러운 볼이다."""
    for side in (-1, 1):
        if kind == "round":
            patch(skin, side * spread, z, size, size * 0.72, color, lift=0.004, seg=18, rings=2, base=base)
        else:
            for i in (-1, 0, 1):
                x = side * spread + i * size * 0.55
                stroke(skin, [(x - size * 0.16, z - size * 0.42), (x, z), (x + size * 0.16, z + size * 0.42)], size * 0.13, color, base + 0.002, gloss=False)


def whiskers(skin, spread, z, length, color="#ffffff", thick=0.007, rows=2, gap=0.045):
    for side in (-1, 1):
        for i in range(rows):
            dz = (rows - 1) / 2 - i
            stroke(skin, [(side * spread, z + dz * gap), (side * (spread + length * 0.5), z + dz * gap * 1.35), (side * (spread + length), z + dz * gap * 1.9)], thick, color, 0.003)


# ---------------------------------------------------------------- 물건의 얼굴
def face(center, radii=None, spread=0.15, height=0.0, eye=0.03, mouth="w", mouth_drop=0.1, blush_color=BLUSH, base=0.0):
    """스타나 기계처럼 단순한 물건의 얼굴. center에는 Skin을 넣거나, 타원체의 가운데와 반지름을 따로 넣는다."""
    skin = center if isinstance(center, Skin) else Skin(center, radii)
    beads(skin, spread, height, eye, base=base)
    blush(skin, spread + eye * 1.5, height - eye * 1.75, eye * 1.05, blush_color, base=base)
    if mouth:
        lips(skin, height - mouth_drop, eye * 1.25, mouth, line=0.2, out=base + 0.002)


def star_at(pos, size=1.0, smile=True, color="#ffd04f"):
    """웃는 별(스타)."""
    x, y, z = pos
    prism(star_outline(0.55 * size, 0.33 * size), 0.26 * size, color, pos=pos, bevel=0.085 * size, all_edges=True, gloss=True)
    if smile:
        # 별의 앞면은 납작하다.
        face(Skin((x, y + size, z), (9 * size, 1.131 * size, 9 * size)), spread=0.135 * size, height=0.01 * size, eye=0.042 * size, mouth="smile", mouth_drop=0.085 * size)
