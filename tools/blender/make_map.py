"""가게를 옮길 때 보여 주는 지도의 섬과 이삿짐 트럭을 만든다. 섬의 순서는 게임의 가게 순서(Data.SHOPS)와 같다.

blender --background --factory-startup --python tools/blender/make_map.py [-- 이름들 확인용.png]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib
from lib import *  # noqa: F403
import make_props as P

WHITE = "#fffaf6"


def place(maker, x, y, z=0.3, size=1.0, turn=0.0):
    """소품을 줄여 섬 위에 놓는다. turn은 도 단위다."""
    first = len(lib._parts)
    maker()
    matrix = lib._matrix((x, y, z), (0, 0, turn), size)
    for part in lib._parts[first:]:
        part.data.transform(matrix)


def ground(top, side, seed=1):
    """위가 평평하고 옆이 몽실몽실한 섬."""
    cyl((0, 0, 0.0), 1.5, 0.5, side, top=1.62, bevel=0.14, seg=44)
    cyl((0, 0, 0.23), 1.6, 0.16, top, top=1.56, bevel=0.07, seg=44)
    rng = random.Random(seed)
    for i in range(11):
        a = (i + rng.random() * 0.4) / 11 * math.tau
        r = 0.26 + rng.random() * 0.12
        ball((math.cos(a) * 1.44, math.sin(a) * 1.44, -0.08), (r, r, r * 0.8), side, seg=14)


def bush(x, y, size=0.2, color="#9bd98f"):
    for dx, dy, s in ((0, 0, 1.0), (0.75, 0.1, 0.7), (-0.7, 0.05, 0.75)):
        ball((x + dx * size, y + dy * size, 0.3 + size * s * 0.6), (size * s,) * 3, color, seg=14)


def house(x, y, wall, roof, wide=0.62, high=0.6, turn=0.0):
    def build():
        box((0, 0, high / 2), (wide, wide * 0.86, high), wall, 0.06)
        prism([(-wide * 0.66, 0), (wide * 0.66, 0), (0, wide * 0.62)], wide * 1.06, roof, pos=(0, 0, high - 0.02), bevel=0.05, all_edges=True)
        box((0, -wide * 0.43, high * 0.3), (wide * 0.26, 0.05, high * 0.58), "#b98a68", 0.02)
        for side in (-1, 1):
            box((side * wide * 0.3, -wide * 0.43, high * 0.62), (wide * 0.2, 0.05, wide * 0.2), "#fff2b8", 0.02, gloss=True)
    place(build, x, y, 0.3, 1.0, turn)


def map_0():
    """골목: 옹기종기 모인 집과 가로등."""
    ground("#b9e6a6", "#e9cfa6", 1)
    house(-0.62, 0.45, "#fff1dc", "#ff9f8a", 0.8, 0.62, 12)
    house(0.45, 0.62, "#e8f1ff", "#8fb4ef", 0.7, 0.9, -8)
    house(0.9, -0.2, "#ffe6ee", "#ffb35c", 0.56, 0.46, -30)
    place(P.lamp_post, -0.05, -0.35, 0.3, 0.36, 30)
    place(P.crates, -0.85, -0.55, 0.3, 0.36, 10)
    bush(0.45, -0.9, 0.17)
    bush(-1.2, 0.05, 0.15)


def map_1():
    """오락실: 커다란 조이스틱을 얹은 건물."""
    ground("#cdbcf7", "#a58fe0", 2)
    box((0, 0.35, 0.78), (1.7, 1.0, 1.0), "#8f7bd6", 0.16, seg=4)
    box((0, -0.14, 0.72), (1.3, 0.12, 0.62), "#43405f", 0.05, gloss=True)
    for i, (x, z, c) in enumerate(((-0.42, 0.62, "#ffe28a"), (-0.1, 0.84, "#ff9fbd"), (0.18, 0.62, "#a8fff0"), (0.44, 0.86, "#b7f0b4"))):
        box((x, -0.21, z), (0.15, 0.04, 0.15), c, 0.03, gloss=True)
    cyl((-0.35, 0.35, 1.32), 0.3, 0.12, "#5a5674", top=0.24, bevel=0.04)
    cyl((-0.35, 0.35, 1.6), 0.07, 0.6, METAL, bevel=0.01, gloss=True)
    ball((-0.35, 0.35, 1.98), (0.25,) * 3, "#ff7f9f", gloss=True, seg=22)
    for x, c in ((0.2, "#ffe28a"), (0.58, "#9fe8ff")):
        cyl((x, 0.3, 1.34), 0.17, 0.16, c, bevel=0.05, gloss=True)
    place(P.dance_machine, 0.95, -0.72, 0.3, 0.3, -24)
    place(P.gumball, -1.02, -0.62, 0.3, 0.42, 0)


def map_2():
    """쇼핑몰: 유리문이 달린 백화점과 쇼핑백."""
    ground("#ffe3ea", "#f3b7c6", 3)
    box((0, 0.42, 0.75), (1.9, 0.95, 0.95), WHITE, 0.14, seg=4)
    box((0, 0.46, 1.42), (1.3, 0.8, 0.5), "#ffd1de", 0.12, seg=4)
    for i in range(7):
        ball((-0.84 + i * 0.28, -0.08, 0.98), (0.145, 0.17, 0.1), ("#ff9fbd", WHITE)[i % 2], seg=14)
    for x in (-0.62, 0, 0.62):
        box((x, -0.07, 0.56), (0.42, 0.06, 0.5), "#bfe6ff", 0.04, gloss=True)
    prism(heart_outline(0.2), 0.08, "#ff7f9f", pos=(0, 0.02, 1.45), bevel=0.03)
    for x, y, c, s in ((-0.85, -0.75, "#8fd8c0", 1.0), (0.9, -0.68, "#ffcf66", 0.8)):
        box((x, y, 0.3 + 0.22 * s), (0.36 * s, 0.2 * s, 0.44 * s), c, 0.035)
        arc((x, y, 0.3 + 0.44 * s), 0.09 * s, 0.02, WHITE, 0, 180)


def map_3():
    """수족관: 유리 지붕 안에서 고래가 물을 뿜는다."""
    ground("#f8e6c4", "#8fd3ea", 4)
    cyl((0, 0.2, 0.42), 1.02, 0.3, "#ffffff", bevel=0.08, seg=40)
    ball((0, 0.2, 0.52), (0.94, 0.94, 0.8), "#6fc8ec", gloss=True, seg=36)
    ball((0, -0.02, 1.02), (0.56, 0.66, 0.46), "#4f9fe0", seg=26)
    ball((0, -0.2, 0.93), (0.47, 0.54, 0.34), WHITE, seg=22)
    for side in (-1, 1):
        ball((side * 0.36, -0.42, 1.12), (0.055, 0.05, 0.075), INK, gloss=True, seg=12)
        ball((side * 0.2, 0.86, 1.2), (0.24, 0.13, 0.07), "#4f9fe0", rot=(20, 0, side * 28), seg=14)
        tube(smooth([(0, 0.05, 1.42), (side * 0.06, 0.05, 1.72), (side * 0.26, 0.05, 1.82), (side * 0.36, 0.05, 1.64)]), 0.055, "#d5f1ff", gloss=True)
    place(P.coral, -1.05, -0.72, 0.28, 0.42, 20)
    place(P.submarine, 1.02, -0.72, 0.3, 0.36, -30)


def map_4():
    """놀이공원: 관람차와 회전목마."""
    ground("#b9ecc0", "#f2c0d8", 5)
    place(P.ferris_wheel, -0.35, 0.55, 0.28, 0.32, 0)
    place(P.carousel, 0.78, -0.12, 0.3, 0.29, 0)
    place(P.balloon_cart, -0.75, -0.7, 0.3, 0.34, 15)
    bush(0.05, -1.02, 0.16, "#8fd6a0")


def map_5():
    """과자나라: 쿠키 집과 컵케이크, 막대사탕."""
    ground("#ffd9e6", "#c9946a", 6)
    for i in range(9):
        a = i / 9 * math.tau + 0.2
        ball((math.cos(a) * 1.52, math.sin(a) * 1.52, 0.2), (0.24, 0.24, 0.13), "#ffd9e6", seg=14)
        ball((math.cos(a) * 1.62, math.sin(a) * 1.62, 0.02), (0.1, 0.1, 0.2), "#ffd9e6", seg=12)
    place(P.cookie_house, -0.15, 0.5, 0.3, 0.3, 6)
    place(P.lollipop_tree, 0.95, 0.3, 0.3, 0.42, -10)
    place(P.cupcake, -1.0, -0.4, 0.3, 0.36, 0)
    place(P.candy_cane, 0.62, -0.72, 0.3, 0.34, 0)
    place(P.macarons, -0.2, -0.95, 0.3, 0.36, 0)


def map_6():
    """우주: 분화구가 있는 달과 로켓."""
    ball((0, 0, -0.55), (1.6, 1.6, 0.98), "#cfc6f2", seg=40)
    for x, y, r in ((-0.72, -0.62, 0.3), (0.2, -0.95, 0.2), (0.95, -0.25, 0.24), (-1.05, 0.25, 0.2)):
        z = -0.55 + 0.98 * math.sqrt(max(0.0, 1 - (x * x + y * y) / 2.56))
        ring((x, y, z + 0.0), r, 0.055, "#e2dbfb", rot=(-math.degrees(y * 0.38), math.degrees(x * 0.38), 0), scale=(1, 1, 0.8), seg=28)
        ball((x, y, z - 0.03), (r * 0.86, r * 0.86, 0.05), "#b0a4e2", rot=(-math.degrees(y * 0.38), math.degrees(x * 0.38), 0), seg=18)
    place(P.rocket, 0.05, 0.35, 0.32, 0.5, 0)
    place(P.moon_rock, 0.85, 0.55, 0.22, 0.42, -20)
    ring((0, 0, -0.6), 2.0, 0.12, "#ffe2a8", rot=(10, 8, 0), scale=(1, 1, 0.14), seg=56)


def map_truck():
    """이삿짐을 가득 실은 트럭. 앞(-Y)으로 달린다."""
    box((0, 0.02, 0.2), (0.52, 1.1, 0.1), "#8f88a8", 0.03)
    box((0, -0.36, 0.44), (0.54, 0.4, 0.44), "#ff8fb3", 0.12, seg=4)
    box((0, -0.55, 0.52), (0.42, 0.06, 0.2), "#cfeeff", 0.03, gloss=True)
    for side in (-1, 1):
        box((side * 0.265, -0.38, 0.53), (0.03, 0.22, 0.17), "#cfeeff", 0.012, gloss=True)
        ball((side * 0.17, -0.565, 0.33), (0.05, 0.03, 0.05), "#fff2a8", gloss=True, seg=12)
        for y in (-0.34, 0.34):
            cyl((side * 0.25, y, 0.14), 0.14, 0.11, "#5a5674", rot=(0, 90, 0), bevel=0.03)
            cyl((side * 0.305, y, 0.14), 0.065, 0.03, WHITE, rot=(0, 90, 0), bevel=0.01)
    box((0, 0.22, 0.32), (0.58, 0.72, 0.16), WHITE, 0.05)
    for x, y, z, s, c in ((-0.13, 0.05, 0.5, 0.26, "#e8bd8f"), (0.15, 0.1, 0.47, 0.22, "#a9d7f7"), (0.12, 0.38, 0.5, 0.27, "#e8bd8f"), (-0.14, 0.38, 0.48, 0.23, "#ffdf8f")):
        box((x, y, z), (s, s, s), c, 0.03)
        box((x, y, z), (s * 0.24, s * 1.03, s * 1.03), WHITE, 0.01)


MAKERS = [map_0, map_1, map_2, map_3, map_4, map_5, map_6, map_truck]
METAL = P.METAL

if __name__ == "__main__":
    reset()
    results = []
    names, sheet = chosen()
    for maker in MAKERS:
        if names and maker.__name__ not in names:
            continue
        maker()
        obj = finish(maker.__name__, "map")
        obj.scale = (1.15 / max(obj.dimensions),) * 3
        results.append(obj)
    if sheet:
        contact_sheet(results, sheet, columns=4, size=(1800, 1000))
