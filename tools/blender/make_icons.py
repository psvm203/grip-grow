"""업그레이드와 메뉴 아이콘으로 그릴 모델을 만든다. 그림은 Godot의 dev/render_icons.tscn이 그린다.

blender --background --factory-startup --python tools/blender/make_icons.py [-- 이름 ... 확인용.png]
이름을 주면 그것만 만든다.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib
from lib import *  # noqa: F403
from faces import *  # noqa: F403
import make_dolls as D
import make_machines as M
import make_props as P
import make_tests as T

WHITE = "#fffaf6"
METAL = "#dfe4f2"
GOLD = "#ffd04f"


def part(maker, pos=(0, 0, 0), rot=(0, 0, 0), scale=1.0, **kwargs):
    """다른 파일의 모델을 옮기거나 돌려서 함께 쓴다."""
    first = len(lib._parts)
    maker(**kwargs)
    matrix = lib._matrix(pos, rot, scale)
    for obj in lib._parts[first:]:
        obj.data.transform(matrix)


def lines(points, color="#9fd3ff"):
    for x, z, length in points:
        tube([(x, 0, z), (x - length, 0, z)], 0.035, color)


def straight_arrow(pos, angle, color, size=1.0):
    outline = [(0, 0.32), (0.24, 0.05), (0.1, 0.05), (0.1, -0.28), (-0.1, -0.28), (-0.1, 0.05), (-0.24, 0.05)]
    prism([(x * size, z * size) for x, z in outline], 0.14, color, pos=pos, rot=(0, angle, 0), bevel=0.035, all_edges=True, gloss=True)


def _ride(maker, *spot):
    part(maker, *spot)
    lines(((-0.35, 0.05, 0.4), (-0.42, 0.25, 0.3), (-0.3, -0.15, 0.3)))


def up_speed_1():
    _ride(P.shoe_1, (0.1, 0, 0.8), (24, 0, 48), 3.3)


def up_speed_2():
    _ride(P.shoe_2, (0.1, 0, 0.72), (18, 0, 48), 3.3)


def up_speed_3():
    _ride(P.shoe_3, (0.1, 0, 0.74), (18, 0, 48), 3.1)


def up_speed_4():
    _ride(P.kickboard, (0.15, 0, -0.35), (0, 0, 60), 1.35)


def up_speed_5():
    _ride(P.shoe_5, (0.1, 0, 0.74), (12, 0, 48), 3.0)
    for x, y in ((0.02, 0.05), (0.16, -0.03)):
        cyl((x, y, -0.28), 0.1, 0.24, "#ffcf66", rot=(180, 0, 0), top=0.02, bevel=0.01, gloss=True)


def up_bag_1():
    part(P.bag_1, (0, 0, 0), (0, 0, 180))


def up_bag_2():
    part(P.bag_2, (0, 0, 0), (0, 0, 180))


def up_bag_3():
    part(P.bag_3, (0, 0, 0), (0, 0, 180))


def up_bag_4():
    part(P.bag_4, (0, 0, 0), (0, 0, 180))


def up_bag_5():
    part(P.bag_5, (0, 0, 0), (0, 0, 180))
    for x, y, z, size in ((-0.2, -0.7, 0.1, 1.0), (0.13, -0.71, -0.13, 1.25), (0.2, -0.68, 0.16, 0.8)):
        prism(star_outline(0.09 * size, 0.045 * size), 0.06, "#ffe28a", pos=(x, y, z), bevel=0.012, gloss=True)


def up_turtle():
    """인형을 실은 수레를 끄는 거북이 직원."""
    first = len(lib._parts)
    part(P.turtle_cart, (0, 0.95, 0), scale=0.85)
    for x in (-0.31, 0.31):
        part(P.cart_wheel, (x, 0.95, 0.16), scale=0.85)
    _head((0, 0.98, 0.62), 0.72, "#ffe3ea", "#ffb3c7")
    part(P.turtle_clerk, scale=0.92)
    matrix = lib._matrix((-0.2, 0, 0), (0, 0, 40))
    for obj in lib._parts[first:]:
        obj.data.transform(matrix)


def up_turtle_load():
    """인형을 산처럼 쌓은 수레."""
    first = len(lib._parts)
    part(P.turtle_cart, (0, 0, 0), scale=1.0)
    for x in (-0.365, 0.365):
        part(P.cart_wheel, (x, 0, 0.19), scale=1.0)
    matrix = lib._matrix((0, 0, 0), (0, 0, 30))
    for obj in lib._parts[first:]:
        obj.data.transform(matrix)
    mini_bear((-0.24, 0.08, 0.68), "#ffc2d4", 0.9)
    mini_bear((0.24, 0.12, 0.68), "#b9dcf5", 0.9)
    mini_bear((0, -0.16, 0.72), "#d8a878", 0.95)
    mini_bear((0.02, 0.04, 1.08), "#ffe08f", 0.95)


def up_atm():
    part(M.atm)


def up_exchange():
    part(M.exchanger)


def up_bet():
    """크레딧과 인형 값을 함께 두 배로: 빛나는 별 두 개와 위쪽 화살표."""
    star_at((-0.22, 0.05, 0.62), 0.72, smile=False, color="#ffe28a")
    star_at((0.12, -0.12, 0.42), 0.9)
    straight_arrow((0.62, -0.12, 0.72), 0, "#ff86ac", 0.95)


def _head(pos, size, color, inner="#ffc2d4"):
    """토끼 인형의 머리."""
    x, y, z = pos
    for side in (-1, 1):
        ear = Skin((x + side * 0.15 * size, y + 0.02, z + 0.42 * size), (0.09 * size, 0.07 * size, 0.24 * size), egg(0.12, 0.3, 0.6), (0, side * 9, 0)).build(color, 18)
        patch(ear, 0, 0, 0.05 * size, 0.17 * size, inner, lift=0.012 * size, seg=18)
    skin = Skin(pos, (0.37 * size, 0.32 * size, 0.31 * size), egg(0.08)).build(color, 28)
    beads(skin, 0.155 * size, -0.01 * size, 0.033 * size)
    nose(skin, -0.065 * size, 0.026 * size, "#ff8fab", "heart")
    lips(skin, -0.125 * size, 0.04 * size, "y")
    blush(skin, 0.21 * size, -0.085 * size, 0.042 * size)


def _glint(pos, size, color="#fffdf0"):
    prism(star_outline(size, size * 0.3, 4), size * 0.35, color, pos=pos, bevel=size * 0.05, all_edges=True, gloss=True)


def up_shiny():
    """금빛 토끼와 별빛."""
    _head((0, 0, 0.4), 1.0, GOLD, "#ffe9a6")
    for x, z, size in ((-0.4, 0.78, 0.2), (0.43, 0.6, 0.15), (0.34, 0.1, 0.17), (-0.42, 0.18, 0.11)):
        _glint((x, -0.28, z), size)


def up_order():
    """인형이 그려진 말풍선을 띄운 손님."""
    mini_bear((-0.12, 0, 0.12), "#ffd6b0", 1.2)
    box((0.16, -0.08, 0.76), (0.72, 0.2, 0.52), WHITE, 0.14)
    prism([(-0.1, 0.1), (0.1, 0.1), (-0.05, -0.14)], 0.14, WHITE, pos=(0.02, -0.08, 0.46), bevel=0.02, all_edges=True)
    prism(heart_outline(0.2), 0.1, "#ff86ac", pos=(0.16, -0.2, 0.77), bevel=0.03, all_edges=True, gloss=True)


def up_fever():
    """무지개 불꽃을 두른 별."""
    for i, (size, color) in enumerate(((1.0, "#ff86ac"), (0.84, "#ffb35c"), (0.68, "#ffe07a"))):
        outline = [(0, 0.72), (0.2, 0.36), (0.3, 0.44), (0.42, 0.05), (0.36, -0.24), (0.18, -0.42), (-0.18, -0.42), (-0.36, -0.24), (-0.42, 0.05), (-0.34, 0.34), (-0.2, 0.22)]
        prism([(x * size, z * size) for x, z in outline], 0.16, color, pos=(0, 0.1 - i * 0.09, 0.42 - (1 - size) * 0.36), bevel=0.05, all_edges=True, gloss=True)
    star_at((0, -0.2, 0.3), 0.5, color="#fffaf0")


def ui_star():
    star_at((0, 0, 0.5))


def ui_cork():
    part(M.cork, (0, 0, 0.5), (62, 0, 28), 12)


def ui_dart():
    part(_big_dart, (0, 0, 0.5), (0, 0, 0), 1.0)


def ui_bowl():
    part(M.bowling_ball, (0, 0, 0.5), (0, 0, 0), 0.46)


def ui_ball():
    part(M.basketball, (0, 0, 0.5), (20, 25, 0), 6)


def _add(cabinet, color="#6fcf9a"):
    """기계 한 대 더."""
    part(cabinet, (0, 0, 0), scale=0.4)
    for size in ((0.46, 0.2, 0.17), (0.17, 0.2, 0.46)):
        box((0.42, -0.62, 0.3), size, color, 0.06, gloss=True)


def up_claw_add():
    _add(M.claw_cabinet)


def up_push_add():
    _add(M.pusher_cabinet, "#ff9a76")


def up_clip_add():
    _add(M.clip_cabinet)


def up_gun_add():
    _add(M.gun_cabinet)


def up_dart_add():
    _add(M.dart_cabinet)


def up_bowl_add():
    _add(M.bowl_cabinet)


def up_yut_add():
    _add(M.yut_cabinet)


def up_hoop_add():
    _add(M.hoop_cabinet)


def up_card():
    box((0, 0, 0.35), (1.1, 0.06, 0.7), "#9c82ea", 0.028, rot=(0, -10, 0), gloss=True)
    box((0.02, -0.035, 0.49), (1.1, 0.02, 0.12), "#5a5674", 0.004, rot=(0, -10, 0))
    box((-0.3, -0.04, 0.23), (0.2, 0.03, 0.15), GOLD, 0.012, rot=(0, -10, 0), gloss=True)
    prism(heart_outline(0.1), 0.03, "#ff9fbd", pos=(0.33, -0.04, 0.17), rot=(0, -10, 0), bevel=0.008, gloss=True)


def mini_bear(pos, color, size=1.0):
    """곰 인형의 머리"""
    x, y, z = pos
    for side in (-1, 1):
        ear = Skin((x + side * 0.185 * size, y, z + 0.18 * size), (0.09 * size, 0.055 * size, 0.09 * size)).build(color, 16)
        patch(ear, 0, 0, 0.052 * size, 0.052 * size, WHITE, lift=0.008 * size, seg=14)
    skin = Skin(pos, (0.265 * size, 0.24 * size, 0.225 * size), egg(0.08)).build(color, 24)
    x, y, z = skin.on(0, -0.07 * size)
    snout = Skin((x, y + 0.02 * size, z), (0.1 * size, 0.06 * size, 0.068 * size)).build(WHITE, 20)
    nose(snout, 0.03 * size, 0.03 * size)
    lips(snout, -0.028 * size, 0.026 * size, "y", line=0.2)
    beads(skin, 0.095 * size, 0.02 * size, 0.021 * size)


def up_claw_count():
    mini_bear((0, 0, 0.62), "#d8a878")
    mini_bear((-0.28, -0.12, 0.25), "#ffc2d4")
    mini_bear((0.28, -0.12, 0.25), "#b9dcf5")


def up_price():
    outline = [(-0.32, -0.45), (0.32, -0.45), (0.32, 0.25), (0.14, 0.45), (-0.14, 0.45), (-0.32, 0.25)]
    prism(outline, 0.12, "#ff9fb5", pos=(0, 0, 0.5), rot=(0, 16, 0), bevel=0.04, all_edges=True)
    ring((0.08, -0.06, 0.8), 0.06, 0.025, WHITE, rot=(90, 0, 0))
    star_at((-0.03, -0.1, 0.4), 0.42, smile=False)
    tube([(0.09, -0.02, 0.84), (0.2, 0, 1.0), (0.32, 0, 0.98)], 0.018, WHITE)


def up_luck():
    for i in range(4):
        a = math.radians(45 + i * 90)
        prism(heart_outline(0.25), 0.14, ("#8ed694", "#a5e3a0")[i % 2], pos=(math.sin(a) * 0.27, 0, 0.6 + math.cos(a) * 0.27),
              rot=(0, 45 + i * 90, 0), bevel=0.04)
    tube([(0, 0.02, 0.55), (0.06, 0.02, 0.25), (0.2, 0.02, 0.02)], 0.04, "#6fbf7c")


def _clerk(maker, color, sink, extra, ahead=0.0):
    """모자를 쓴 인형 점원과 맡은 기계의 물건. 모자는 정수리에서 sink만큼 내려 쓰고, ahead만큼 앞으로 당겨 쓴다."""
    first = len(lib._parts)
    place = (-0.1, 0.12, 0), (0, 0, 8), 0.86
    part(lambda: D.made(maker), *place)
    head = lib._matrix(place[0], place[1], (place[2],) * 3) @ Vector((*lib._neck[5], 0))
    top = lib.crown([obj.data for obj in lib._parts[first:]], head.x, head.y)
    part(M.clerk_cap, (head.x, head.y - ahead, top - sink), (4, 8, 8), 1.0, color=color, star=True)
    extra()


def up_claw_clerk():
    _clerk(D.rabbit, "#ff9fbd", 0.05, lambda: (part(M.claw_top, (0.33, -0.3, 0.22), (0, 0, 0), 0.9),
                   [part(M.claw_finger, (0.33, -0.3, 0.28), (18, 0, a), 0.85) for a in (90, -90, 0)]), 0.08)


def short_rod():
    """아이콘용으로 짧고 굵게 만든 봉. 오른쪽을 향한다."""
    cyl((-0.1, 0, 0), 0.12, 1.0, "#ff9a76", rot=(0, 90, 0), gloss=True, bevel=0.015, seg=28)


def up_push_clerk():
    _clerk(D.pudding, "#8fe0c0", 0.11, lambda: part(short_rod, (0.36, -0.35, 0.2), (0, -12, 0), 0.62))


def up_clip_clerk():
    _clerk(D.penguin, "#9fd0ff", 0.06, lambda: pin((0.34, -0.3, 0.2), 1.9, 10))


def up_gun_clerk():
    _clerk(D.frog, "#c4b0ff", -0.03, lambda: part(M.gun, (0.5, -0.35, 0.24), (0, 0, -80), 0.85), -0.02)


def up_yut_clerk():
    _clerk(D.sapsal, "#ffcf7a", 0.07, lambda: [part(M.yut_stick, (0.3 + i * 0.11, -0.35 - i * 0.03, 0.22), (60, 72 + i * 14, 0), 1.6) for i in range(3)])


def up_dart_clerk():
    _clerk(D.windup, "#ff9fa6", 0.05, lambda: part(_big_dart, (0.33, -0.36, 0.24), (0, 10, 0), 0.52))


def up_bowl_clerk():
    _clerk(D.gummy, "#f0b0ee", 0.05, lambda: part(M.bowling_ball, (0.34, -0.36, 0.2), (0, 0, 0), 0.19))


def up_hoop_clerk():
    _clerk(D.soccer, "#ffab8a", 0.06, lambda: part(M.basketball, (0.34, -0.35, 0.22), (20, 25, 0), 2.9))


def pin(pos, scale, tilt=0, spread=14):
    x, y, z = pos
    for s in (-1, 1):
        first = len(lib._parts)
        M.pin_half()
        matrix = lib._matrix(pos, (0, tilt, 0)) @ lib._matrix((0, 0, 0), (0, -s * spread, 0), (scale * s, scale, scale))
        for obj in lib._parts[first:]:
            obj.data.transform(matrix)
            if s < 0:
                obj.data.flip_normals()
    part(M.pin_spring, pos, (0, tilt, 0), scale)


def _clock(color):
    cyl((0, 0, 0.5), 0.46, 0.16, color, rot=(90, 0, 0), bevel=0.06, seg=36)
    cyl((0, -0.08, 0.5), 0.37, 0.05, WHITE, rot=(90, 0, 0), bevel=0.015, seg=36)
    tube([(0, -0.13, 0.5), (0, -0.13, 0.75)], 0.03, INK, gloss=True)
    tube([(0, -0.13, 0.5), (0.17, -0.13, 0.42)], 0.03, "#ff7f8f", gloss=True)
    for s in (-1, 1):
        ball((s * 0.3, 0, 0.93), (0.15, 0.1, 0.12), "#ffd76e", rot=(0, s * 35, 0))
        tube([(s * 0.27, 0, 0.12), (s * 0.36, 0, 0.0)], 0.045, "#ffd76e")


def up_claw_wait():
    _clock("#ff9fbd")


def up_push_wait():
    _clock("#8ed9bb")


def up_clip_wait():
    _clock("#9fd3ff")


def up_gun_wait():
    _clock("#c0aef5")


def up_yut_wait():
    _clock("#ffcf7a")


def up_dart_wait():
    _clock("#ff9fa6")


def up_bowl_wait():
    _clock("#eeb0ec")


def up_hoop_wait():
    _clock("#ffab8a")


def _stock(color, bear):
    """다시 들어온 인형 상자. 인형이 고개를 내민다."""
    mini_bear((0, 0.02, 0.62), bear, 1.35)
    box((0, 0, 0.24), (0.86, 0.6, 0.48), "#eec08f", 0.05)
    for side in (-1, 1):
        box((side * 0.5, 0, 0.5), (0.3, 0.56, 0.05), "#f8d9b4", 0.02, rot=(0, side * 32, 0))
    box((0, -0.29, 0.24), (0.88, 0.04, 0.14), color, 0.015)
    prism(heart_outline(0.13), 0.05, WHITE, pos=(0, -0.32, 0.24), bevel=0.018, all_edges=True, gloss=True)


def up_push_stock():
    _stock("#5cc6a0", "#ffc2d4")


def up_clip_stock():
    _stock("#6fb4f0", "#ffd98f")


def up_claw_aim():
    """바닥의 예상 위치 고리와 그 위의 집게."""
    part(M.claw_top, (0, 0, 0.62), scale=1.3)
    for a in (90, -90):
        part(M.claw_finger, (0, 0, 0.72), (6, 0, a), 1.15)
    ring((0, 0, 0.05), 0.42, 0.05, "#ff6f94", gloss=True)
    ring((0, 0, 0.05), 0.2, 0.04, "#ffb3cb", gloss=True)


def _lines(color):
    """앞뒤로 줄지어 선 인형."""
    box((0, 0.1, 0.04), (1.0, 1.0, 0.08), color, 0.03)
    for y, shade in ((0.42, "#b9dcf5"), (0.08, "#ffd3b0"), (-0.26, "#ffc2d4")):
        for x in (-0.26, 0.26):
            part(lambda: mini_bear((0, 0, 0.22), shade), (x, y, 0.08), scale=0.85)


def up_push_lines():
    _lines("#5cc6a0")


def up_gun_lines():
    _lines("#9c82ea")


def up_claw_h():
    part(M.claw_trolley, (0, 0, 0.55), scale=1.4)
    part(M.claw_top, (0, 0, 0.05), scale=1.1)
    straight_arrow((-0.45, -0.1, 0.28), -90, "#ff86ac", 0.75)
    straight_arrow((0.45, -0.1, 0.28), 90, "#ff86ac", 0.75)


def up_claw_v():
    part(M.claw_top, (-0.2, 0, 0.4), scale=1.4)
    for a in (90, -90):
        part(M.claw_finger, (-0.2, 0, 0.5), (10, 0, a), 1.2)
    straight_arrow((0.38, -0.1, 0.72), 0, "#ff86ac", 0.8)
    straight_arrow((0.38, -0.1, 0.24), 180, "#ff86ac", 0.8)


def full_claw(count, scale=1.5, grip=0):
    part(M.claw_top, (0, 0, 0.5), scale=scale)
    for i in range(count):
        part(M.claw_finger, (0, 0, 0.62), (grip, 0, i / count * 360 + 25), scale)


def up_claw_steady():
    """기울어지려다 바로 서는 집게와, 양옆으로 잦아드는 흔들림."""
    full_claw(3, 1.3)
    for side in (-1, 1):
        for i, (far, size) in enumerate(((0.44, 0.3), (0.56, 0.17))):
            tube([(side * (far + 0.05 * math.cos(t)), -0.1, 0.5 + size * math.sin(t)) for t in (math.radians(a) for a in range(-60, 61, 20))], 0.03 - i * 0.008, ("#ff86ac", "#ffb3cb")[i], gloss=True)


def up_claw_keep():
    full_claw(3)
    prism(heart_outline(0.2), 0.12, "#ff7f94", pos=(0.0, -0.35, 0.22), bevel=0.035, gloss=True)


def up_claw_legs():
    full_claw(5, 1.6, -8)


def up_claw_force():
    tube([(-0.36, 0, 0.45), (0.36, 0, 0.45)], 0.06, METAL, gloss=True)
    for s in (-1, 1):
        cyl((s * 0.36, 0, 0.45), 0.3, 0.17, "#ff86ac", rot=(0, 90, 0), bevel=0.05, seg=28)
        cyl((s * 0.53, 0, 0.45), 0.2, 0.15, "#ffb3cb", rot=(0, 90, 0), bevel=0.05, seg=28)


def up_claw_size():
    part(full_claw, (0.12, 0.1, 0), count=4)
    part(full_claw, (-0.48, -0.35, 0.05), scale=0.42, count=3)


def up_claw_magnet():
    part(M.magnet, (0, 0, 0.4), (0, 160, 0), 3.0)
    for x, z in ((-0.12, 1.0), (0.12, 1.08), (0.38, 0.98)):
        prism(star_outline(0.075, 0.035), 0.04, GOLD, pos=(x, 0, z), bevel=0.01, gloss=True)


def up_push_speed():
    part(short_rod, (0.1, 0, 0.45))
    lines(((-0.05, 0.75, 0.4), (-0.28, 0.63, 0.28), (-0.05, 0.17, 0.4)))


def up_push_force():
    ball((0, 0, 0.55), (0.36, 0.3, 0.32), "#ff8f7a", seg=22)
    ball((-0.3, -0.12, 0.5), (0.13, 0.13, 0.2), "#ff8f7a", rot=(0, -15, 0))
    box((0.02, 0, 0.17), (0.44, 0.4, 0.24), WHITE, 0.08)
    box((0.02, 0, 0.25), (0.47, 0.43, 0.07), "#5cc6a0", 0.03)
    for i in range(3):
        a = math.radians(-40 + i * 40)
        tube([(math.sin(a) * 0.46, 0, 0.55 + math.cos(a) * 0.42), (math.sin(a) * 0.6, 0, 0.55 + math.cos(a) * 0.56)], 0.03, GOLD)


def up_push_head():
    """가는 봉과 굵은 봉."""
    for x, z, r in ((-0.36, 0.2, 0.09), (0.14, 0.46, 0.27)):
        cyl((x, 0.3, z), r, 1.0, "#ff9a76", rot=(64, 0, -34), bevel=0.02, seg=40)


def up_push_slick():
    box((0, 0, 0.25), (0.86, 0.55, 0.34), "#a5e3cb", 0.14, rot=(0, -6, 0), gloss=True, seg=5)
    box((0, -0.22, 0.27), (0.46, 0.15, 0.13), "#c9f2e2", 0.05, rot=(0, -6, 0), gloss=True)
    for x, z, r in ((-0.3, 0.62, 0.14), (0.05, 0.72, 0.19), (0.34, 0.58, 0.11), (0.26, 0.86, 0.07)):
        ball((x, -0.05, z), (r,) * 3, "#e3f6ff", gloss=True)


def up_clip_arrow():
    part(M.pin_arrow, (0, 0, 0.5), scale=3.2)


def up_clip_loose():
    pin((0, 0, 0.5), 3.4, 18, 26)


def up_clip_multi():
    for i, x in enumerate((-0.38, 0, 0.38)):
        pin((x, -0.1 * (i % 2), 0.5), 2.6, (i - 1) * 14, 14)


def up_gun_power():
    part(M.gun, (0.45, 0, 0.5), (0, 0, -62), 1.2)
    for a in (60, 90, 120):
        r = math.radians(a)
        tube([(0.52 + math.sin(r) * 0.1, 0, 0.5 + math.cos(r) * 0.1), (0.52 + math.sin(r) * 0.27, 0, 0.5 + math.cos(r) * 0.27)], 0.025, GOLD)


def up_gun_size():
    part(M.cork, (0.12, 0, 0.5), (60, 0, 30), 13)
    part(M.cork, (-0.42, -0.2, 0.2), (60, 0, 30), 5)


def up_gun_count():
    for x, z in ((-0.28, 0.22), (0.28, 0.22), (0, 0.66)):
        part(M.cork, (x, 0, z), (25, 0, 0), 7.5)


def up_gun_reload():
    points = [(math.cos(math.radians(a)) * 0.36, 0, 0.5 + math.sin(math.radians(a)) * 0.36) for a in range(60, 345, 15)]
    tube(points, 0.075, "#9c82ea")
    straight_arrow((0.36, 0, 0.55), 5, "#9c82ea", 0.9)
    part(M.cork, (0, -0.05, 0.5), (60, 0, 25), 5)


def up_gun_steady():
    for r, c, y in ((0.46, "#ff8f9f", 0), (0.33, WHITE, -0.04), (0.2, "#ff8f9f", -0.08), (0.08, WHITE, -0.12)):
        cyl((0, y, 0.5), r, 0.1, c, rot=(90, 0, 0), bevel=0.025, seg=32)


def up_gun_bounce():
    points = [(math.cos(i * 0.5) * 0.22, math.sin(i * 0.5) * 0.22, 0.05 + i * 0.011) for i in range(52)]
    tube(points, 0.04, METAL, gloss=True)
    part(M.cork, (0, 0, 0.88), (0, 25, 0), 6)


def _big_dart():
    """왼쪽 위를 겨누어 비스듬히 날아가는 다트."""
    part(M.dart, (0, 0, 0), (0, 58, 90), 4.6)


def _balloon(pos, size, color):
    x, y, z = pos
    Skin(pos, (size, size, size * 1.14), lambda v: math.sqrt(max(0.0, 1 - v * v)) * (1 + 0.1 * v)).build(color, seg=24, gloss=True)
    cyl((x, y, z - size * 1.18), size * 0.17, size * 0.16, color, top=size * 0.05, seg=12)
    ball((x - size * 0.36, y - size * 0.8, z + size * 0.42), (size * 0.12, size * 0.06, size * 0.17), "#ffffff", rot=(0, 25, 0), gloss=True, seg=12)


def up_dart_slow():
    """풍선 위를 천천히 지나는 두 조준선."""
    _balloon((0, 0.1, 0.5), 0.38, "#ff9fa6")
    box((0.2, -0.36, 0.5), (0.07, 0.06, 1.1), "#5fa9ef", 0.025, gloss=True)
    box((0, -0.36, 0.42), (1.1, 0.06, 0.07), "#5fa9ef", 0.025, gloss=True)
    straight_arrow((-0.26, -0.4, 0.1), -90, "#8ed694", 0.7)


def up_dart_size():
    part(_big_dart, (0.05, 0, 0.55), scale=1.15)
    part(_big_dart, (-0.36, -0.2, 0.16), scale=0.4)


def up_dart_count():
    for i in range(3):
        part(_big_dart, (-0.16 + i * 0.16, -0.12 * i, 0.72 - i * 0.24), scale=0.85)


def up_dart_reload():
    points = [(math.cos(math.radians(a)) * 0.36, 0, 0.5 + math.sin(math.radians(a)) * 0.36) for a in range(60, 345, 15)]
    tube(points, 0.075, "#ef6f7c")
    straight_arrow((0.36, 0, 0.55), 5, "#ef6f7c", 0.9)
    part(_big_dart, (0, -0.1, 0.5), scale=0.5)


def up_dart_pop():
    """터지는 풍선 옆에서 함께 터지려는 풍선들."""
    outline = [(math.sin(math.radians(i * 22.5)) * (0.44 if i % 2 == 0 else 0.25), math.cos(math.radians(i * 22.5)) * (0.44 if i % 2 == 0 else 0.25)) for i in range(16)]
    _balloon((-0.34, 0.16, 0.7), 0.27, "#9fd3ff")
    _balloon((0.36, 0.16, 0.74), 0.25, "#a5e3a0")
    prism(outline, 0.12, "#ffd35c", pos=(0, -0.1, 0.42), bevel=0.035, all_edges=True, gloss=True)
    prism([(x * 0.62, z * 0.62) for x, z in outline], 0.12, "#ff8f9f", pos=(0, -0.17, 0.42), bevel=0.03, all_edges=True, gloss=True)


def up_yut_speed():
    part(M.yut_horse, (0.12, 0, 0.0), (0, 14, 32), 1.0)
    lines(((-0.32, 0.3, 0.34), (-0.26, 0.58, 0.4), (-0.2, 0.86, 0.3)))


def up_yut_clear():
    part(M.yut_tile_bang, (-0.18, 0.15, 0.72), (0, -12, 0), 5.6)
    part(M.yut_tile_flower, (0.14, -0.12, 0.3), (0, 7, 0), 6.6)


def up_yut_shield():
    half = [(0, 0.5), (0.2, 0.42), (0.42, 0.38), (0.4, 0.02), (0.26, -0.3), (0, -0.52)]
    outline = [*half, *[(-x, z) for x, z in reversed(half[1:-1])]]
    prism(outline, 0.16, "#ffd35c", pos=(0, 0, 0.55), bevel=0.045, all_edges=True, gloss=True)
    prism([(x * 0.76, z * 0.76) for x, z in outline], 0.12, "#8fd0ff", pos=(0, -0.06, 0.55), bevel=0.03, all_edges=True, gloss=True)
    star_at((0, -0.14, 0.58), 0.42, smile=False)


def _pin_doll(pos, tilt=0, color="#ffc2d4", size=0.7):
    """기울어지는 핀 모양의 인형."""
    first = len(lib._parts)
    Skin((0, 0, 0.3), (0.22, 0.2, 0.32), egg(0.2)).build(WHITE, 24)
    mini_bear((0, 0, 0.66), color, 0.95)
    matrix = lib._matrix(pos, (0, tilt, 0), size)
    for obj in lib._parts[first:]:
        obj.data.transform(matrix)


def up_bowl_power():
    part(M.bowling_ball, (0, 0, 0.42), (0, 0, 0), 0.4)
    prism([(-0.2, -0.13), (0.2, -0.13), (0.14, 0.13), (-0.14, 0.13)], 0.2, "#6f7896", pos=(0, 0.0, 0.93), bevel=0.03, all_edges=True, gloss=True)
    ring((0, 0, 1.11), 0.075, 0.03, "#6f7896", rot=(90, 0, 0), gloss=True)


def up_bowl_size():
    part(M.bowling_ball, (0.08, 0, 0.54), (0, 0, 0), 0.48)
    part(M.bowling_ball, (-0.44, -0.3, 0.17), (0, 0, 0), 0.16)


def up_bowl_count():
    for x, y, z in ((-0.28, 0, 0.27), (0.28, 0, 0.27), (0, 0.02, 0.74)):
        part(M.bowling_ball, (x, y, z), (0, 0, 0), 0.265)


def up_bowl_slow():
    part(M.bowling_ball, (0, -0.1, 0.24), (0, 0, 0), 0.24)
    for i, angle in enumerate((-38, 0, 38)):
        a = math.radians(angle)
        straight_arrow((math.sin(a) * 0.56, 0, 0.34 + math.cos(a) * 0.5), angle, ("#ffc9dc", "#ff7fa8", "#ffc9dc")[i], 0.85 if i == 1 else 0.65)


def up_bowl_reload():
    points = [(math.cos(math.radians(a)) * 0.36, 0, 0.5 + math.sin(math.radians(a)) * 0.36) for a in range(60, 345, 15)]
    tube(points, 0.075, "#d987d6")
    straight_arrow((0.36, 0, 0.55), 5, "#d987d6", 0.9)
    part(M.bowling_ball, (0, -0.05, 0.5), (0, 0, 0), 0.2)


def up_bowl_domino():
    _pin_doll((-0.42, 0, 0.02), 40, "#ffc2d4", 0.8)
    _pin_doll((0.0, 0.06, 0.0), 22, "#b9dcf5", 0.8)
    _pin_doll((0.4, 0.12, 0.0), 4, "#ffe08f", 0.8)


def up_hoop_size():
    part(M.hoop_rim, (0, 0, 0.62), (24, 0, 0), 3.3)
    part(M.basketball, (0.0, 0.02, 0.98), (20, 25, 0), 2.6)


def up_hoop_slow():
    part(M.hoop_board, (0, 0.1, 0.42), scale=1.45)
    part(M.hoop_rim, (0, -0.2, 0.45), (14, 0, 0), 1.45)
    for side in (-1, 1):
        straight_arrow((side * 0.34, -0.2, 0.02), side * 90, "#8ed694", 0.75)


def up_hoop_count():
    for x, z in ((-0.27, 0.27), (0.27, 0.27), (0, 0.72)):
        part(M.basketball, (x, 0, z), (20, 25, 0), 3.5)


def up_hoop_reload():
    points = [(math.cos(math.radians(a)) * 0.36, 0, 0.5 + math.sin(math.radians(a)) * 0.36) for a in range(60, 345, 15)]
    tube(points, 0.075, "#f5835a")
    straight_arrow((0.36, 0, 0.55), 5, "#f5835a", 0.9)
    part(M.basketball, (0, -0.05, 0.5), (20, 25, 0), 2.6)


def up_hoop_magnet():
    part(M.magnet, (0, 0, 0.32), (0, 180, 0), 2.9)
    part(M.basketball, (0, -0.08, 0.92), (20, 25, 0), 2.4)
    for side in (-1, 1):
        tube([(side * 0.3, 0, 0.86), (side * 0.34, 0, 1.02)], 0.022, "#9fd3ff")


def up_hoop_fire():
    for size, color, y in ((1.0, "#ff8a4a", 0.1), (0.76, "#ffb03f", 0.02), (0.5, "#ffe07a", -0.05)):
        flame = [(0, 0.72), (0.12, 0.42), (0.26, 0.52), (0.34, 0.2), (0.4, -0.08), (0.28, -0.36), (0, -0.46),
                 (-0.28, -0.36), (-0.4, -0.08), (-0.36, 0.18), (-0.22, 0.4), (-0.13, 0.3)]
        prism([(x * size, z * size) for x, z in flame], 0.12, color, pos=(0, y, 0.52 - (1 - size) * 0.3), bevel=0.04, all_edges=True)
    part(M.basketball, (0, -0.2, 0.34), (20, 25, 0), 3.0)


def up_fight_wall():
    """벽에 쿵 부딪혀 금을 낸 곰돌이."""
    box((0, 0.2, 0.52), (1.06, 0.22, 1.0), "#c3b7e0", 0.06)
    for turn in range(0, 360, 45):
        a = math.radians(turn + 14)
        far = 0.5 if turn % 90 else 0.44
        tube([(math.sin(a) * r, 0.085, 0.52 + math.cos(a + k) * r) for r, k in ((0.2, 0), (0.33, 0.13), (far, -0.04))], 0.02, "#6f6397")
    mini_bear((0, -0.05, 0.5), "#c98d5b", 1.25)
    for x, z, size in ((-0.36, 0.93, 0.13), (0.4, 0.88, 0.16), (0.42, 0.16, 0.11)):
        prism(star_outline(size, size * 0.5), 0.07, GOLD, pos=(x, -0.1, z), rot=(0, x * 50, 0), bevel=0.02, all_edges=True, gloss=True)


def up_fight_rage():
    """붉은 불길을 두른 권투 장갑."""
    for size, color, y in ((1.0, "#ff4f6a", 0.16), (0.76, "#ffb45f", 0.08)):
        flame = [(0, 0.72), (0.12, 0.42), (0.26, 0.52), (0.34, 0.2), (0.4, -0.08), (0.28, -0.36), (0, -0.46),
                 (-0.28, -0.36), (-0.4, -0.08), (-0.36, 0.18), (-0.22, 0.4), (-0.13, 0.3)]
        prism([(x * size * 1.15, z * size) for x, z in flame], 0.12, color, pos=(0, y, 0.52 - (1 - size) * 0.3), bevel=0.04, all_edges=True)
    part(T.glove, (0.02, -0.1, 0.36), (-90, 0, 200), 2.2)


def up_shop():
    box((0, 0, 0.35), (1.0, 0.7, 0.7), "#fff0d8", 0.06)
    box((0, 0, 0.05), (1.1, 0.8, 0.1), "#ffcf9a", 0.03)
    box((-0.22, -0.34, 0.3), (0.28, 0.06, 0.46), "#a9d4ff", 0.03)
    box((0.22, -0.34, 0.38), (0.36, 0.06, 0.3), "#c9f2e2", 0.03, gloss=True)
    for i in range(6):
        box((-0.46 + i * 0.184, -0.42, 0.7), (0.184, 0.34, 0.06), ("#ff9fb5", WHITE)[i % 2], 0.02, rot=(-25, 0, 0))
    box((0, 0, 0.85), (1.04, 0.74, 0.24), "#ff9fb5", 0.08)
    prism(star_outline(0.17, 0.09), 0.09, GOLD, pos=(0, -0.1, 1.08), bevel=0.03, gloss=True)


def ui_album():
    box((0, 0, 0.45), (0.76, 0.24, 0.9), "#b18cf0", 0.05)
    box((0.03, -0.0, 0.45), (0.72, 0.17, 0.84), WHITE, 0.02)
    box((0, -0.11, 0.45), (0.76, 0.05, 0.9), "#b18cf0", 0.024)
    prism(heart_outline(0.2), 0.06, "#ffc2d4", pos=(0.03, -0.14, 0.46), bevel=0.02)
    box((-0.31, -0.13, 0.45), (0.05, 0.04, 0.9), "#9c82ea", 0.015)


def ui_looks():
    """옷걸이에 걸린 옷."""
    tube(smooth([(0, 0, 0.86), (0, 0, 0.95), (0.075, 0, 1.0), (0.06, 0, 1.09), (-0.03, 0, 1.1), (-0.07, 0, 1.05)]), 0.028, METAL, gloss=True)
    tube([(-0.36, 0, 0.7), (0, 0, 0.87), (0.36, 0, 0.7)], 0.035, "#eec08f")
    half = [(0.13, 0.8), (0.3, 0.76), (0.58, 0.48), (0.42, 0.31), (0.31, 0.42), (0.33, 0.0)]
    outline = [*half, *[(-x, z) for x, z in reversed(half)], (0, 0.7)]
    prism(outline, 0.22, "#ff9fbd", pos=(0, 0, 0), bevel=0.06, all_edges=True)
    prism(heart_outline(0.17), 0.08, WHITE, pos=(0, -0.13, 0.36), bevel=0.028, all_edges=True, gloss=True)


def ui_mission():
    box((0, 0, 0.48), (0.76, 0.08, 0.96), "#e0a870", 0.035)
    box((0, -0.05, 0.45), (0.64, 0.03, 0.8), WHITE, 0.012)
    box((0, -0.07, 0.94), (0.32, 0.09, 0.14), METAL, 0.04, gloss=True)
    for i in range(3):
        ball((-0.2, -0.08, 0.7 - i * 0.23), (0.055, 0.025, 0.055), ("#7fcf9a", "#7fcf9a", "#ffc2d4")[i])
        tube([(-0.07, -0.075, 0.7 - i * 0.23), (0.24, -0.075, 0.7 - i * 0.23)], 0.025, "#c9bfd6")


def ui_settings():
    cyl((0, 0, 0.5), 0.33, 0.2, "#a99fc4", rot=(90, 0, 0), bevel=0.05, seg=32)
    for i in range(8):
        a = i / 8 * math.tau
        box((math.sin(a) * 0.36, 0, 0.5 + math.cos(a) * 0.36), (0.17, 0.19, 0.2), "#a99fc4", 0.045, rot=(0, math.degrees(a), 0))
    cyl((0, -0.06, 0.5), 0.15, 0.16, WHITE, rot=(90, 0, 0), bevel=0.03, seg=24)


def ui_goal():
    cyl((0, 0, 0.07), 0.27, 0.14, "#c98d5b", bevel=0.03)
    cyl((0, 0, 0.24), 0.07, 0.24, GOLD, top=0.1, gloss=True)
    cyl((0, 0, 0.62), 0.16, 0.56, GOLD, top=0.36, bevel=0.03, gloss=True, seg=28)
    ring((0, 0, 0.9), 0.36, 0.035, "#ffe48a", gloss=True)
    for s in (-1, 1):
        ring((s * 0.36, 0, 0.68), 0.14, 0.035, GOLD, rot=(90, 0, 0), gloss=True)
    prism(heart_outline(0.13), 0.06, "#ff8fa8", pos=(0, -0.27, 0.66), rot=(-10, 0, 0), bevel=0.02, gloss=True)


def ui_lock():
    ring((0, 0, 0.6), 0.2, 0.055, "#cfc6e6", rot=(90, 0, 0), gloss=True)
    for s in (-1, 1):
        cyl((s * 0.2, 0, 0.5), 0.055, 0.22, "#cfc6e6", gloss=True)
    box((0, 0, 0.27), (0.66, 0.36, 0.5), "#ffb3cb", 0.12)
    prism(heart_outline(0.13), 0.05, "#ffe28a", pos=(0, -0.185, 0.28), bevel=0.018, gloss=True)


def ui_drawer():
    part(M.drawer)


ICONS = [value for name, value in list(globals().items()) if name.startswith(("up_", "ui_")) and callable(value)]

if __name__ == "__main__":
    reset()
    results = []
    names, sheet = chosen()
    for maker in ICONS:
        if names and maker.__name__ not in names:
            continue
        maker()
        results.append(finish(maker.__name__, "icons", normalize=1.0))
    if sheet:
        contact_sheet(results, sheet, columns=11, spacing=1.4, size=(1800, 860))
