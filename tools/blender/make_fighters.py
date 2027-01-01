"""철권 기계에서 겨루는 선수를 관절마다 나누어 만든다. 결과는 assets/models/fighters에 둔다.

blender --background --factory-startup --python tools/blender/make_fighters.py [-- 이름들 확인용.png]
머리는 인형(make_dolls.py)의 것을 그대로 쓴다. 팔과 다리는 관절을 원점으로 삼아 아래(-Z)로 뻗으며, 길이는 scripts/machines/trial/fighter.gd와 맞춘다.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_dolls import *  # noqa: F403
import make_dolls as D

# 호랑이는 흰 도복 바지에 붉은 장갑, 곰돌이는 보라 바지에 보라 장갑을 낀다.
LOOKS = {
    "tiger": {"fur": "#ff9a3c", "belly": "#fdf5ea", "pants": "#fbf4ea", "hem": "#d8433f", "belt": "#c8332f", "glove": "#e0443f", "cuff": "#ffd45c", "line": "#a82c2a"},
    "bear": {"fur": "#b9794c", "belly": "#ffe2bd", "pants": "#6a56a8", "hem": "#ffcf5c", "belt": "#3a3350", "glove": "#7a55d0", "cuff": "#ffd45c", "line": "#52379c"},
}
# 머리: 빚는 함수, 얼굴을 그리는 함수, 목의 높이, 줄이는 배율
HEADS = {"tiger": (D.tiger_head, D.tiger_face, 0.37, 0.6), "bear": (D.bear_head, D.bear_face, 0.485, 0.6)}


def _done(reach=0.12, power=0.8):
    for part in lib._parts:
        vinyl(part)
    shade(lib._parts, reach=reach, power=power, floor=False)


def head(who, look):
    sculpt, paint, low, size = HEADS[who]
    clay = dough(look["fur"])
    sculpt(clay)
    clay.build()
    paint(clay)
    _done(0.2, 0.9)
    for part in lib._parts:
        part.data.transform(Matrix.Scale(size, 4) @ Matrix.Translation((0, 0, -low)))


def chest(who, look):
    """허리가 원점인 가슴"""
    clay = Clay(look["fur"], 0.02, 0.012)
    clay.egg((0, 0, 0.095), (0.145, 0.118, 0.13), taper=0.08, power=2.3)
    clay.build()
    plate(clay.face((0, 0, 0)), 0, 0.085, 0.085, 0.09, look["belly"], lift=0.008)
    _done()


def hips(who, look):
    """고관절의 가운데가 원점인 바지 윗부분. 허리띠를 앞에서 묶는다."""
    clay = Clay(look["pants"], 0.02, 0.012)
    clay.egg((0, 0, 0.005), (0.145, 0.122, 0.085), power=2.4)
    clay.build()
    clay = Clay(look["belt"], 0.012, 0.01)
    clay.turned((0, 0, 0.058), (0.146, 0.124, 0.022), puffy(4))
    clay.egg((0, -0.128, 0.056), (0.03, 0.022, 0.026), blend=0.004)
    for side in (-1, 1):
        clay.limb([(side * 0.008, -0.132, 0.05), (side * 0.03, -0.142, 0.0), (side * 0.042, -0.136, -0.055)], [0.014, 0.019, 0.021], flat=(1, 0.5, 1), blend=0.004)
    clay.build()
    if who == "tiger":
        tail = Clay(look["fur"], 0.02, 0.014)
        tail.limb([(0, 0.1, 0.0), (0.05, 0.2, -0.02), (0.1, 0.27, 0.06), (0.09, 0.28, 0.15)], [0.034, 0.036, 0.036, 0.034])
        tail.egg((0.088, 0.28, 0.18), (0.039, 0.039, 0.042), "#3b3338", blend=0.004)
        tail.build()
    else:
        ball((0, 0.13, 0.02), (0.045, 0.04, 0.045), look["fur"], seg=20)
    _done()


def arm(who, look):
    clay = Clay(look["fur"], 0.02, 0.011)
    clay.limb([(0, 0, 0.0), (0, 0, -0.11)], [0.053, 0.048])
    clay.build()
    _done()


def forearm(who, look):
    clay = Clay(look["fur"], 0.02, 0.011)
    clay.limb([(0, 0, 0.0), (0, 0, -0.1)], [0.048, 0.049])
    clay.build()
    _done()


def fist(who, look):
    """손목이 원점인 주먹. 손가락 마디 사이에 금을 긋고 손목에 금띠를 두른다."""
    clay = Clay(look["glove"], 0.014, 0.011)
    clay.egg((0, 0, -0.05), (0.07, 0.07, 0.064), power=2.5)
    clay.limb([(0.045, -0.045, -0.03), (0.0, -0.072, -0.052)], [0.026, 0.026], blend=0.006)
    clay.turned((0, 0, 0.008), (0.058, 0.058, 0.022), puffy(5), look["cuff"], blend=0.003)
    clay.build()
    front = clay.face((0, 0, 0))
    for x in (-0.024, 0.012, 0.045):
        stroke(front, [(x, -0.082), (x, -0.1)], 0.006, look["line"], 0.0, high=0.3)
    _done()


def thigh(who, look):
    clay = Clay(look["pants"], 0.02, 0.012)
    clay.limb([(0, 0, 0.0), (0, 0, -0.14)], [0.078, 0.07])
    clay.build()
    _done()


def shin(who, look):
    """무릎이 원점인 바짓단. 아래로 갈수록 넓어지고 끝에 띠를 두른다."""
    clay = Clay(look["pants"], 0.02, 0.011)
    low = -0.128
    clay.limb([(0, 0, 0.0), (0, 0, -0.14)], [0.068, 0.09], trim=lambda p: low - p[:, 2], edge=0.016)
    clay.limb([(0, 0, 0.0), (0, 0, -0.14)], [0.074, 0.096], look["hem"], blend=0.003, trim=lambda p: np.maximum(low - 0.004 - p[:, 2], p[:, 2] - low - 0.03), edge=0.01)
    clay.build()
    _done()


def foot(who, look):
    """발목이 원점인 발. 바닥은 발목에서 0.055 아래다."""
    clay = Clay(look["fur"], 0.016, 0.011)
    clay.limb([(0, 0, 0.02), (0, 0, -0.01)], 0.05)
    clay.egg((0, -0.038, -0.016), (0.062, 0.1, 0.05), power=2.3, trim=lambda p: -0.055 - p[:, 2], edge=0.016)
    clay.build()
    front = clay.face((0, 0, 0))
    for x in (-0.02, 0.02):
        stroke(front, [(x, -0.034), (x, -0.006)], 0.0055, mix(look["fur"], "#3b2018", 0.35), 0.0, high=0.3)
    _done()


PARTS = [head, chest, hips, arm, forearm, fist, thigh, shin, foot]

if __name__ == "__main__":
    reset()
    results = []
    names, sheet = chosen()
    for who, look in LOOKS.items():
        for part in PARTS:
            name = "%s_%s" % (who, part.__name__)
            if names and name not in names:
                continue
            part(who, look)
            obj = finish(name, "fighters")
            obj.scale = (1.1 / max(obj.dimensions),) * 3
            results.append(obj)
    if sheet:
        contact_sheet(results, sheet, columns=9, size=(1800, 460))
