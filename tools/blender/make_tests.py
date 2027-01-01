"""시험용 기계 13종에 쓰는 몸통과 도구를 만든다. 결과는 assets/models/tests에 둔다.

blender --background --factory-startup --python tools/blender/make_tests.py [-- 이름들 확인용.png]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *  # noqa: F403
import make_machines as M

WHITE = "#fffaf6"
METAL = "#dfe4f2"
DARK = "#5a5674"
SKIN = "#ffe0cc"


def cabinet():
    """어느 시험 기계나 같은 몸통을 쓰고, 게임에서 색을 돌려 구별한다."""
    M.cabinet("#a8d3fb", WHITE, "#5fa9ef", "#f3f1ff")
    M.outlet(-0.66, "#5fa9ef")
    M.coin_slot(0.86)
    M.panel("#ffcf5c", WHITE)
    for i, (x, r) in enumerate(((-0.08, 0.075), (0.14, 0.1), (0.4, 0.075))):
        cyl((x, -0.95, 0.42), r, 0.05, (WHITE, "#ffe28a", WHITE)[i], rot=(90, 0, 0), bevel=0.018)


def glove():
    """권투 장갑. 앞(-Y)으로 뻗는다."""
    ball((0, -0.04, 0), (0.1, 0.125, 0.095), "#ff6f7f", seg=20)
    ball((0.075, -0.02, 0.05), (0.042, 0.07, 0.045), "#ff6f7f", rot=(0, 0, -14), seg=14)
    cyl((0, 0.1, 0), 0.066, 0.09, WHITE, rot=(90, 0, 0), top=0.074, bevel=0.02)


def boot():
    """발차기를 할 때 뻗는 운동화. 앞(-Y)으로 뻗는다."""
    ball((0, -0.05, 0.03), (0.075, 0.13, 0.06), "#8fc4f7", seg=20)
    ball((0, 0.055, 0.07), (0.068, 0.075, 0.075), "#8fc4f7", seg=18)
    box((0, -0.02, -0.024), (0.15, 0.26, 0.05), WHITE, 0.024)
    cyl((0, 0.07, 0.13), 0.058, 0.06, WHITE, bevel=0.02)


def bat():
    """야구 방망이. 손잡이 끝이 원점이고 위(+Z)로 뻗는다."""
    ball((0, 0, 0.0), (0.045, 0.045, 0.025), "#c98a5a", seg=14)
    tube([(0, 0, 0.01), (0, 0, 0.2), (0, 0, 0.45), (0, 0, 0.72)], 0.055, "#e8b27c", sides=14, taper=lambda t: 0.45 + 0.55 * min(1.0, max(0.0, t - 0.2) * 1.8))
    ball((0, 0, 0.72), (0.055, 0.055, 0.045), "#e8b27c", seg=16)
    cyl((0, 0, 0.1), 0.031, 0.15, "#ff8f9f", bevel=0.008, seg=14)


def baseball():
    ball((0, 0, 0), (0.06,) * 3, WHITE, seg=18)
    for side in (-1, 1):
        ring((side * 0.034, 0, 0), 0.05, 0.006, "#ff6f7f", rot=(0, 90, 0), sides=5)


def _fist():
    cyl((0, 0, -0.2), 0.085, 0.12, "#8fd0ff", top=0.1, bevel=0.025)
    ball((0, 0, 0), (0.17, 0.12, 0.155), SKIN, seg=22)
    for i in range(4):
        ball((-0.108 + i * 0.072, -0.085, 0.045), (0.042, 0.058, 0.07), SKIN, seg=12)
    ball((0.05, -0.13, -0.045), (0.09, 0.042, 0.042), SKIN, rot=(0, -14, 0), seg=12)


def _finger(points, thick=0.042):
    tube(smooth(points), thick, SKIN, sides=12)
    ball(points[-1], (thick,) * 3, SKIN, seg=12)


def hand_rock():
    _fist()


def hand_scissors():
    _fist()
    _finger([(-0.06, -0.03, 0.08), (-0.1, -0.03, 0.22), (-0.13, -0.03, 0.34)])
    _finger([(0.03, -0.03, 0.08), (0.07, -0.03, 0.22), (0.1, -0.03, 0.34)])


def hand_paper():
    cyl((0, 0, -0.2), 0.085, 0.12, "#8fd0ff", top=0.1, bevel=0.025)
    ball((0, 0, 0), (0.165, 0.075, 0.16), SKIN, seg=22)
    for i in range(4):
        x = -0.115 + i * 0.077
        _finger([(x, -0.01, 0.08), (x * 1.18, -0.01, 0.2), (x * 1.3, -0.01, 0.31 - 0.03 * abs(i - 1.4))])
    _finger([(0.11, -0.02, -0.03), (0.21, -0.03, 0.05), (0.26, -0.03, 0.13)])


def hand_point():
    """옆(+X)을 가리키는 손."""
    _fist()
    _finger([(0.1, -0.03, 0.06), (0.24, -0.03, 0.08), (0.36, -0.03, 0.08)], 0.046)


def cup():
    """야바위 컵. 엎어 놓은 모습이고 원점은 바닥이다."""
    cyl((0, 0, 0.17), 0.18, 0.34, WHITE, top=0.13, bevel=0.03, seg=32)
    ring((0, 0, 0.025), 0.18, 0.024, "#ffd35c", seg=32)
    ring((0, 0, 0.2), 0.156, 0.02, "#ffd35c", seg=32)
    prism(star_outline(0.055, 0.028), 0.03, "#ffd35c", pos=(0, -0.165, 0.11), rot=(-8, 0, 0), bevel=0.008)


def hammer():
    """뿅망치. 손잡이 끝이 원점이고 위(+Z)로 뻗는다."""
    cyl((0, 0, 0.22), 0.028, 0.44, "#ffd35c", bevel=0.01, seg=14)
    for side in (-1, 1):
        cyl((side * 0.13, 0, 0.47), 0.1, 0.07, "#ff7f8f", rot=(0, 90, 0), bevel=0.025)
    for i in range(3):
        cyl(((i - 1) * 0.062, 0, 0.47), 0.082, 0.05, "#ff9fb0", rot=(0, 90, 0), bevel=0.018)


def burrow():
    """두더지 굴의 테두리."""
    ring((0, 0, 0.0), 0.205, 0.055, "#c99a6e", scale=(1, 1, 0.8), seg=32, sides=10)
    cyl((0, 0, 0.004), 0.19, 0.012, "#6d5348", bevel=0.0, seg=32)


def mole():
    """두더지. 굴에서 튀어나오는 윗몸만 만든다."""
    cyl((0, 0, 0.1), 0.15, 0.2, "#a97f66", bevel=0.04, seg=28)
    ball((0, 0, 0.23), (0.152, 0.145, 0.16), "#a97f66", seg=26)
    ball((0, -0.115, 0.215), (0.082, 0.062, 0.056), "#ffe6d2", seg=18)
    ball((0, -0.17, 0.245), (0.036, 0.03, 0.028), "#ff8f9f", gloss=True, seg=14)
    for side in (-1, 1):
        ball((side * 0.066, -0.118, 0.285), (0.017, 0.013, 0.023), INK, gloss=True, seg=12)
        ball((side * 0.115, -0.095, 0.08), (0.05, 0.05, 0.036), "#ffc4b4", seg=14)


def helmet():
    """때리면 안 되는 두더지가 쓰는 안전모."""
    ball((0, 0.0, 0.3), (0.165, 0.16, 0.115), "#ffd35c", gloss=True, seg=24)
    cyl((0, -0.02, 0.292), 0.19, 0.022, "#ffd35c", bevel=0.01, gloss=True, seg=28)
    box((0, 0, 0.405), (0.05, 0.25, 0.03), "#ffe9a0", 0.014)


def kart():
    """경주용 자동차. 몸은 희게 두고 게임에서 물들인다. 뒤에서 보며 달리므로 앞은 +Y다."""
    box((0, 0.02, 0.075), (0.2, 0.4, 0.07), WHITE, 0.034)
    ball((0, 0.16, 0.1), (0.085, 0.13, 0.055), WHITE, seg=18)
    box((0, -0.18, 0.18), (0.26, 0.06, 0.03), WHITE, 0.014)
    for side in (-1, 1):
        box((side * 0.1, -0.175, 0.14), (0.02, 0.05, 0.08), DARK, 0.008)
        for y, r in ((-0.12, 0.062), (0.15, 0.05)):
            cyl((side * 0.135, y, r), r, 0.06, DARK, rot=(0, 90, 0), bevel=0.018)
            cyl((side * 0.168, y, r), r * 0.45, 0.01, "#ffe28a", rot=(0, 90, 0), bevel=0.003)
        cyl((side * 0.05, -0.215, 0.085), 0.02, 0.05, METAL, rot=(90, 0, 0), bevel=0.006, gloss=True)


def cone():
    box((0, 0, 0.012), (0.17, 0.17, 0.024), "#ff9a5c", 0.01)
    cyl((0, 0, 0.12), 0.066, 0.2, "#ff9a5c", top=0.016, bevel=0.008)
    cyl((0, 0, 0.125), 0.05, 0.05, WHITE, top=0.037, bevel=0.004)


def roulette():
    """여덟 칸짜리 돌림판. 앞(-Y)을 보고 서 있으며, 맨 위 칸부터 시계 방향으로 0번이다."""
    colors = ("#ff9fb5", "#ffe28a", "#9fd3ff", "#b7e8b0")
    cyl((0, 0.05, 0), 0.72, 0.08, WHITE, rot=(90, 0, 0), bevel=0.03, seg=64)
    for i in range(8):
        middle = i / 8 * math.tau
        outline = [(0, 0)]
        for k in range(9):
            a = middle + (k / 8 - 0.5) * math.tau / 8
            outline.append((math.sin(a) * 0.66, math.cos(a) * 0.66))
        prism(outline, 0.05, colors[i % 4], pos=(0, 0.0, 0), bevel=0.004)
        edge = middle + math.tau / 16
        ball((math.sin(edge) * 0.69, -0.0, math.cos(edge) * 0.69), (0.026,) * 3, "#ffd35c", gloss=True, seg=12)
    ball((0, -0.03, 0), (0.1, 0.05, 0.1), "#ffd35c", gloss=True, seg=24)


def pad():
    """리듬 게임의 화살표 판. 위(+Z)를 가리키며, 희게 두고 게임에서 물들인다."""
    box((0, 0, 0), (0.24, 0.05, 0.24), WHITE, 0.045)
    prism([(0, 0.075), (0.078, -0.005), (0.032, -0.005), (0.032, -0.07), (-0.032, -0.07), (-0.032, -0.005), (-0.078, -0.005)], 0.05, "#7d6f92", pos=(0, -0.014, 0), bevel=0.01)


def balloon():
    """바람을 넣는 풍선. 꼭지가 원점이다."""
    ball((0, 0, 0.55), (0.46, 0.46, 0.53), "#ff8fb0", gloss=True, seg=36)
    cyl((0, 0, 0.02), 0.035, 0.06, "#ff8fb0", top=0.012, bevel=0.006, gloss=True, seg=14)
    ball((-0.17, -0.36, 0.76), (0.055, 0.03, 0.09), "#ffe3ec", rot=(0, 24, 0), seg=14)


def pump():
    """발판을 밟아 바람을 넣는 펌프."""
    box((0, 0, 0.03), (0.42, 0.34, 0.06), DARK, 0.025)
    cyl((0, 0, 0.17), 0.1, 0.24, "#9fd3ff", bevel=0.025)
    ring((0, 0, 0.11), 0.103, 0.015, WHITE)


def pump_handle():
    cyl((0, 0, 0.0), 0.024, 0.3, METAL, bevel=0.005, gloss=True, seg=14)
    tube([(-0.15, 0, 0.16), (0.15, 0, 0.16)], 0.034, "#ff8f9f", sides=12)
    for side in (-1, 1):
        ball((side * 0.15, 0, 0.16), (0.036,) * 3, "#ff8f9f", seg=12)


def tetris_cell():
    """테트리스의 네모 한 칸. 한 변이 1이고 앞(-Y)이 도톰하다. 희게 두고 게임에서 물들인다."""
    box((0, 0, 0), (0.95, 0.8, 0.95), "#dcd6e6", 0.16)
    box((0, -0.36, 0), (0.66, 0.16, 0.66), WHITE, 0.07)


def goal():
    """축구 골대. 바닥 가운데가 원점이고 앞(-Y)이 열려 있다."""
    w, h, d = 0.74, 0.56, 0.26
    for side in (-1, 1):
        tube([(side * w, 0, 0), (side * w, 0, h)], 0.032, WHITE, sides=12)
        tube([(side * w, 0, h), (side * w, d, 0.02)], 0.014, WHITE, sides=8)
        ball((side * w, 0, h), (0.032,) * 3, WHITE, seg=14)
    tube([(-w, 0, h), (w, 0, h)], 0.032, WHITE, sides=12)
    tube([(-w, d, 0.02), (w, d, 0.02)], 0.014, WHITE, sides=8)
    # 그물
    for i in range(13):
        x = -w + 2 * w * i / 12
        tube([(x, 0.0, h - 0.01), (x, d, 0.02)], 0.005, "#e6eefa", sides=4)
    for i in range(1, 6):
        t = i / 6
        tube([(-w, d * t, h + (0.02 - h) * t), (w, d * t, h + (0.02 - h) * t)], 0.005, "#e6eefa", sides=4)


def football():
    """축구공."""
    ball((0, 0, 0), (0.085,) * 3, WHITE, gloss=True, seg=26)
    for i in range(12):
        # 정이십면체의 꼭짓점마다 검은 오각형을 얹는다.
        if i in (0, 11):
            way = Vector((0, 0, 1 if i == 0 else -1))
        else:
            turn = (i - 1) % 5 * math.tau / 5 + (math.tau / 10 if i > 5 else 0)
            z = 0.4472 if i <= 5 else -0.4472
            way = Vector((math.cos(turn) * 0.8944, math.sin(turn) * 0.8944, z))
        rot = way.to_track_quat("Z", "Y").to_euler()
        cyl(way * 0.0815, 0.032, 0.012, DARK, rot=tuple(math.degrees(a) for a in rot), bevel=0.004, gloss=True, seg=5)


def volleyball():
    """배구공. 세 갈래 띠를 도톰하게 두른다."""
    ball((0, 0, 0), (0.105,) * 3, "#fff3c4", gloss=True, seg=28)
    for axis, color in (((90, 0, 0), "#8fc4f7"), ((0, 90, 0), "#ffd35c"), ((0, 0, 0), "#8fc4f7")):
        for off in (-0.028, 0.028):
            r = math.sqrt(0.107 ** 2 - off ** 2)
            m = Euler(tuple(math.radians(a) for a in axis)).to_matrix()
            at = m @ Vector((0, 0, off))
            ring(tuple(at), r - 0.002, 0.0045, "#ffffff" if off < 0 else color, rot=axis, gloss=True, seg=36, sides=6)


def volley_net():
    """배구 그물. 폭은 게임의 앞뒤(-Y와 +Y) 방향이고 바닥 가운데가 원점이다."""
    for side in (-1, 1):
        cyl((0, side * 0.42, 0.33), 0.024, 0.66, "#ff9fb5", bevel=0.01, gloss=True, seg=16)
        ball((0, side * 0.42, 0.67), (0.034,) * 3, "#ffd35c", gloss=True, seg=16)
    for z in (0.6, 0.34):
        box((0, 0, z), (0.02, 0.84, 0.035), WHITE, 0.008)
    for i in range(13):
        y = -0.4 + 0.8 * i / 12
        tube([(0, y, 0.35), (0, y, 0.59)], 0.004, "#eef2fb", sides=4)
    for i in range(1, 5):
        z = 0.34 + 0.26 * i / 5
        tube([(0, -0.41, z), (0, 0.41, z)], 0.004, "#eef2fb", sides=4)


MAKERS = [cabinet, glove, boot, bat, baseball, hand_rock, hand_scissors, hand_paper, hand_point, cup, hammer, burrow, mole, helmet, kart, cone, roulette, pad, balloon, pump, pump_handle, tetris_cell, goal, football, volleyball, volley_net]

if __name__ == "__main__":
    reset()
    results = []
    names, sheet = chosen()
    for maker in MAKERS:
        if names and maker.__name__ not in names:
            continue
        maker()
        obj = finish(maker.__name__, "tests")
        obj.scale = (1.1 / max(obj.dimensions),) * 3
        results.append(obj)
    if sheet:
        contact_sheet(results, sheet, columns=7, size=(1800, 860))
