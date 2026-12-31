"""돈에 들어가는 인물 그림을 그린다. 한국 지폐와 동전의 인물을 인형으로 패러디한다.

blender --background --factory-startup --python tools/blender/make_money.py [-- 이름 ...]
결과는 tools/money에 저장하고, tools/make_money.py가 지폐와 크레딧 그림으로 합친다.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib
from lib import *  # noqa: F403
from faces import *  # noqa: F403

OUT = os.path.join(ROOT, "tools", "money")
FONT = os.path.join(ROOT, "assets", "fonts", "Jua-Regular.ttf")
BLACK = "#3b3644"
HAIR = "#413848"
# 옷 위에 얹는 머리
HEAD = Skin((0, -0.02, 0.66), (0.41, 0.36, 0.34), egg(0.08))


def robe(color, trim, collar="#ffffff"):
    """두루마기. 앞섶이 겹치는 깃을 두른다."""
    ball((0, 0.03, 0.22), (0.4, 0.31, 0.32), color, seg=24)
    for side in (-1, 1):
        ball((side * 0.33, -0.04, 0.24), (0.15, 0.17, 0.25), color, rot=(-14, side * -22, 0), seg=18)
    for radius, shade, out in ((0.05, trim, 0.0), (0.026, collar, 0.03)):
        tube([(-0.2, -0.2 - out, 0.45), (-0.08, -0.29 - out, 0.34), (0.07, -0.315 - out, 0.2), (0.12, -0.31 - out, 0.02)], radius, shade)
        tube([(0.2, -0.2 - out, 0.45), (0.1, -0.28 - out, 0.35), (0.02, -0.3 - out, 0.27)], radius, shade)


def beard(color, long=0.2, y=-0.36, z=0.55):
    """콧수염과 턱수염."""
    for side in (-1, 1):
        tube([(side * 0.025, y - 0.015, z + 0.005), (side * 0.09, y + 0.0, z - 0.02), (side * 0.15, y + 0.03, z - 0.075)], 0.016, color,
             taper=lambda t: 1.1 - 0.7 * t)
    for x, size in ((-0.05, 0.8), (0.05, 0.8), (0.0, 1.0)):
        tube([(x, y + 0.02, z - 0.07), (x * 1.1, y - 0.02, z - 0.07 - long * 0.5 * size), (x * 0.6, y + 0.0, z - 0.07 - long * size)], 0.042, color,
             taper=lambda t: 1.0 - 0.75 * t * t)


def brows(color, z=0.095, x=0.185):
    """머리 겉면을 따라 그린 눈썹"""
    for side in (-1, 1):
        stroke(HEAD, [(side * (x - 0.06), z - 0.006), (side * x, z + 0.012), (side * (x + 0.06), z - 0.008)], 0.014, color, out=0.006)


# ---------------------------------------------------------------- 지폐
def toegye():
    """천 원: 복건을 쓴 퇴계 이황 → 토끼 이황."""
    HEAD.build("#ffe3ea", 32)
    shut(HEAD, 0.165, -0.015, 0.062, "flat", BLACK, 0.17)
    nose(HEAD, -0.075, 0.03, "#ff8fab", "heart")
    blush(HEAD, 0.25, -0.1, 0.05, "#ffb3c4")
    robe("#f4f1ea", BLACK, "#f4f1ea")
    ball((0, 0.1, 0.72), (0.465, 0.36, 0.37), BLACK, seg=30)
    for side in (-1, 1):
        ball((side * 0.37, 0.07, 0.48), (0.1, 0.2, 0.27), BLACK, rot=(0, side * -8, 0), seg=18)
        ear = Skin((side * 0.15, 0.02, 1.16), (0.095, 0.06, 0.25), egg(0.12, 0.3, 0.6), (0, side * 9, 0)).build("#ffe3ea", 20)
        patch(ear, 0, 0.0, 0.052, 0.18, "#ffb3c7", lift=0.012, seg=20)
    brows("#ffffff")
    beard("#ffffff", 0.27, y=-0.385, z=0.53)


def yulgok():
    """오천 원: 정자관을 쓴 율곡 이이 → 율곰 이이."""
    HEAD.build("#dcab7a", 32)
    for side in (-1, 1):
        ear = Skin((side * 0.31, 0, 0.92), (0.115, 0.07, 0.115), rot=(0, side * 20, 0)).build("#dcab7a", 20)
        patch(ear, 0, 0.01, 0.07, 0.07, "#fbe9cf", lift=0.012, seg=18)
    x, y, z = HEAD.on(0, -0.115)
    snout = Skin((x, y + 0.03, z), (0.16, 0.09, 0.105)).build("#fbe9cf", 24)
    nose(snout, 0.045, 0.052)
    beads(HEAD, 0.14, 0.015, 0.035)
    robe("#dfe6f2", "#ffffff", "#ffffff")
    # 정자관: 봉우리가 셋인 관을 두 겹으로 쌓는다.
    low = [(-0.3, 0), (0.3, 0), (0.34, 0.27), (0.2, 0.17), (0.0, 0.3), (-0.2, 0.17), (-0.34, 0.27)]
    high = [(-0.2, 0), (0.2, 0), (0.25, 0.25), (0.13, 0.15), (0.0, 0.29), (-0.13, 0.15), (-0.25, 0.25)]
    ball((0, 0.02, 0.88), (0.31, 0.28, 0.13), BLACK, seg=22)
    prism(low, 0.34, "#4a4454", pos=(0, 0.0, 0.92), bevel=0.02, all_edges=True)
    prism(high, 0.26, BLACK, pos=(0, 0.02, 1.12), bevel=0.02, all_edges=True)
    brows(BLACK)
    beard(BLACK, 0.18, y=-0.42, z=0.49)


def saimdang():
    """오만 원: 머리를 얹은 신사임당 → 신사임냥."""
    HEAD.build("#cbc5e0", 32)
    drowsy(HEAD, 0.16, -0.03, 0.06, "#cbc5e0", close=0.42, slant=4)
    nose(HEAD, -0.105, 0.026, "#ff8fab", "heart")
    lips(HEAD, -0.16, 0.055, "cat")
    blush(HEAD, 0.25, -0.115, 0.05, "#ffb3c7")
    robe("#ffeeb0", "#b5476b", "#ffffff")
    for side in (-1, 1):
        # 앞가르마를 탄 머리
        ball((side * 0.215, 0.0, 0.87), (0.265, 0.34, 0.185), HAIR, rot=(0, side * 26, 0), seg=26)
        ball((side * 0.385, 0.06, 0.66), (0.085, 0.27, 0.23), HAIR, seg=18)
        ear = Skin((side * 0.3, 0.03, 1.06), (0.13, 0.07, 0.17), drop(0.6), (0, side * 22, 0)).build("#cbc5e0", 20)
        patch(ear, 0, 0.01, 0.065, 0.1, "#ffb3c7", lift=0.012, seg=18, outline=lambda a: (math.cos(a) * (1 - 0.35 * math.sin(a)), math.sin(a)))
    ball((0, 0.13, 0.74), (0.43, 0.32, 0.34), HAIR, seg=24)
    # 땋아서 둘러 얹은 머리
    for i in range(18):
        angle = i / 18 * math.tau
        ball((math.cos(angle) * 0.23, 0.03 + math.sin(angle) * 0.2, 1.06 - math.sin(angle) * 0.03), (0.082, 0.062, 0.07), HAIR if i % 2 else "#544a60",
             rot=(0, 28, math.degrees(angle) + 90), seg=12)
    ball((0, -0.2, 1.07), (0.06, 0.035, 0.05), "#ff7f94", gloss=True, seg=14)
    ball((0, -0.235, 1.07), (0.024,) * 3, "#ffd35c", gloss=True, seg=10)
    # 고름
    for x, z, turn in ((0.05, 0.12, 8), (0.13, 0.15, -12)):
        box((x, -0.34, z), (0.055, 0.03, 0.26), "#b5476b", 0.012, rot=(6, turn, 0))


# ---------------------------------------------------------------- 크레딧
def official_robe(color):
    """둥근 깃을 단 관복."""
    ball((0, 0.03, 0.2), (0.43, 0.3, 0.33), color, seg=24)
    for side in (-1, 1):
        ball((side * 0.35, -0.02, 0.2), (0.15, 0.17, 0.27), color, rot=(-10, side * -20, 0), seg=18)
    ring((0, -0.03, 0.43), 0.23, 0.035, "#ffffff", rot=(14, 0, 0))


def yi_sunsin():
    """1크레딧(백 원): 사모를 쓴 이순신 → 거북 장군."""
    skin = "#b9e6ae"
    ball((0, 0.2, 0.42), (0.5, 0.2, 0.46), "#6fbf95", seg=26)
    ring((0, 0.1, 0.42), 0.46, 0.05, "#ffe9b0", rot=(90, 0, 0), scale=(1.06, 1, 1))
    official_robe("#e88b8b")
    box((0, -0.29, 0.17), (0.24, 0.04, 0.22), "#ffe9b0", 0.015)
    prism(star_outline(0.075, 0.035), 0.05, "#e8b04f", pos=(0, -0.32, 0.17), bevel=0.008)
    HEAD.build(skin, 32)
    felt(HEAD, 0.15, -0.03, 0.036)
    blush(HEAD, 0.24, -0.11, 0.045)
    # 사모: 앞은 낮고 뒤는 높으며 양옆에 뿔이 달렸다.
    cyl((0, 0.0, 0.93), 0.335, 0.14, BLACK, bevel=0.04, seg=30)
    ball((0, 0.06, 1.04), (0.26, 0.2, 0.2), BLACK, seg=24)
    for side in (-1, 1):
        ball((side * 0.46, 0.06, 1.0), (0.2, 0.03, 0.085), BLACK, rot=(0, side * -6, 0), seg=16)
    brows(BLACK)
    beard("#5d5568", 0.22, y=-0.385, z=0.53)


def sejong():
    """2크레딧(이백 원, 상상): 익선관을 쓴 세종대왕 → 세종대왕펭귄."""
    navy = "#7f9ed8"
    official_robe("#f08a7c")
    cyl((0, -0.29, 0.17), 0.13, 0.04, "#ffd76e", rot=(90, 0, 0), bevel=0.012, seg=28)
    prism(star_outline(0.085, 0.045), 0.05, "#fff6d8", pos=(0, -0.32, 0.17), bevel=0.008)
    head = HEAD.build(navy, 32)
    for side in (-1, 1):
        patch(head, side * 0.155, -0.03, 0.175, 0.175, "#ffffff", lift=0.014, seg=28, rings=4)
    shut(head, 0.15, -0.02, 0.058, "up", line=0.19, base=0.014)
    blush(head, 0.235, -0.1, 0.04, base=0.014)
    Skin(head.on(0, -0.085, 0.02), (0.075, 0.07, 0.04)).build("#ffb648", 18)
    # 익선관: 매미 날개 모양의 뿔 두 개가 위로 솟는다.
    cyl((0, 0.0, 0.94), 0.33, 0.14, BLACK, bevel=0.04, seg=30)
    ball((0, 0.05, 1.05), (0.27, 0.2, 0.18), BLACK, seg=24)
    for side in (-1, 1):
        ball((side * 0.13, 0.1, 1.26), (0.085, 0.025, 0.17), "#544d60", rot=(0, side * 12, 0), seg=16)
    beard("#5d5568", 0.2, y=-0.385, z=0.505)


def crane():
    """5크레딧(오백 원): 날아가는 학 → 아기 학."""
    white, dark = "#ffffff", "#5d5668"
    # 뒤로 활짝 편 두 날개. 끝 깃털만 검다.
    for side, lift in ((-1, 0.0), (1, 0.05)):
        for i in range(7):
            angle = math.radians(8 + i * 10)
            reach = 0.5 + 0.13 * math.sin(i / 6 * math.pi)
            tip = (side * math.cos(angle) * reach * 1.25, 0.14, 0.52 + lift + math.sin(angle) * reach)
            root = (side * 0.1, 0.1, 0.46)
            middle = tuple(root[k] * 0.4 + tip[k] * 0.6 for k in range(3))
            turn = -side * math.degrees(math.atan2(tip[2] - root[2], abs(tip[0] - root[0])))
            ball(middle, (reach * 0.55, 0.05, 0.085), white, rot=(0, turn, 0), seg=16)
            if i < 5:
                ball(tip, (0.13, 0.055, 0.07), dark, rot=(0, turn, 0), seg=14)
    ball((0.02, 0, 0.4), (0.3, 0.2, 0.24), white, rot=(0, 14, 0), seg=28)
    ball((0.3, 0, 0.3), (0.16, 0.12, 0.09), dark, rot=(0, 24, 0), seg=16)
    # 다리는 뒤로 뻗는다.
    for z in (0.12, 0.04):
        tube([(0.16, -0.05, 0.24), (0.36, -0.05, z + 0.03), (0.6, -0.05, z)], 0.022, dark)
    tube([(-0.12, -0.1, 0.46), (-0.22, -0.14, 0.58), (-0.26, -0.16, 0.7)], 0.11, white, sides=14)
    head, radii = (-0.27, -0.2, 0.82), (0.25, 0.22, 0.215)
    ball(head, radii, white, seg=28)
    ball((-0.27, -0.22, 1.0), (0.14, 0.15, 0.06), "#ff6f7f", seg=18)
    beads(Skin(head, radii), 0.1, 0.0, 0.03)
    blush(Skin(head, radii), 0.15, -0.055, 0.03)
    # 부리는 아래를 향해 앞에서도 보이게 한다.
    cyl((-0.27, -0.43, 0.72), 0.045, 0.2, "#e8a03f", rot=(150, 0, 0), top=0.008, bevel=0.004, seg=14)


# ---------------------------------------------------------------- 그리기
def stage(size, scale, center):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 48
    scene.cycles.use_denoising = True
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x = scene.render.resolution_y = size
    scene.render.image_settings.color_mode = "RGBA"
    world = bpy.data.worlds.new("light")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (1.0, 0.97, 0.99, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.62
    scene.world = world
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 1.9
    sun.angle = 0.5
    sun_object = bpy.data.objects.new("sun", sun)
    sun_object.rotation_euler = (math.radians(52), 0, math.radians(-32))
    scene.collection.objects.link(sun_object)
    camera = bpy.data.cameras.new("camera")
    camera.type = "ORTHO"
    camera.ortho_scale = scale
    camera_object = bpy.data.objects.new("camera", camera)
    camera_object.location = (0, -8, center)
    camera_object.rotation_euler = (math.radians(90), 0, 0)
    scene.collection.objects.link(camera_object)
    scene.camera = camera_object


# 크레딧의 금속: [어두운 곳의 색, 밝은 곳의 색, 바탕의 밝기(회색), 뒷면 글자 색]
METALS = {
    1: ("#666c88", "#eef1fb", "#d2d2d2", "#9096b2"),  # 은색
    2: ("#17171f", "#eef1fa", "#0c0c0c", "#e3e6f1"),  # 검은 바탕에 은색을 새긴 고급스러운 색
    5: ("#7d4a06", "#ffc93c", "#a8a8a8", "#8f560a"),  # 금색
}


def paint_by_color(metal=None):
    """정점 색을 쓰는 재질. metal을 주면 밝기만 남겨 그 금속으로 만든 동전처럼 칠한다."""
    nodes, links = lib._material.node_tree.nodes, lib._material.node_tree.links
    shader = next(node for node in nodes if node.type == "BSDF_PRINCIPLED")
    shader.inputs["Roughness"].default_value = 0.4 if metal else 0.8
    shader.inputs["Specular IOR Level"].default_value = 0.35 if metal else 0.15
    color = nodes.new("ShaderNodeVertexColor")
    color.layer_name = "Col"
    if metal is None:
        links.new(color.outputs[0], shader.inputs["Base Color"])
        return
    gray = nodes.new("ShaderNodeRGBToBW")
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (*linear(metal[0]), 1)
    ramp.color_ramp.elements[1].color = (*linear(metal[1]), 1)
    ramp.color_ramp.elements[1].position = 0.75
    links.new(color.outputs[0], gray.inputs[0])
    links.new(gray.outputs[0], ramp.inputs[0])
    links.new(ramp.outputs[0], shader.inputs["Base Color"])


def snap(name):
    bpy.context.scene.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)
    print("saved", name)


def portrait(maker):
    reset()
    paint_by_color()
    stage(640, 1.5, 0.68)
    maker()
    doll = join(maker.__name__)
    doll.rotation_euler = (math.radians(4), 0, math.radians(-16))
    snap(maker.__name__)


def coin_base(field):
    """지름이 2인 동전. 앞은 -Y. field는 바탕의 밝기."""
    cyl((0, 0.05, 0), 1.0, 0.1, field, rot=(90, 0, 0), bevel=0.02, seg=96)
    ring((0, 0.0, 0), 0.93, 0.062, "#f4f5fb", rot=(90, 0, 0), scale=(1, 1, 0.8), seg=96)
    for i in range(48):
        angle = i / 48 * math.tau
        ball((math.cos(angle) * 0.83, -0.01, math.sin(angle) * 0.83), (0.017, 0.02, 0.017), "#f4f5fb", seg=8)


def coin_front(value, maker, size, down):
    reset()
    paint_by_color(METALS[value])
    stage(512, 2.0, 0)
    maker()
    # 인형을 납작하게 눌러 동전에 새긴 것처럼 만든다.
    for part in lib._parts:
        part.data.transform(lib._matrix((0, -0.16, down), scale=(size, size * 0.42, size)))
    coin_base(METALS[value][2])
    join("coin")
    snap("coin_" + maker.__name__)


def words(text, size, z, color, bevel=0.012):
    curve = bpy.data.curves.new("words", "FONT")
    curve.body = text
    curve.font = bpy.data.fonts.load(FONT, check_existing=True)
    curve.size = size
    curve.align_x, curve.align_y = "CENTER", "CENTER"
    curve.extrude = 0.045
    curve.bevel_depth = bevel
    text_object = bpy.data.objects.new("words", curve)
    text_object.rotation_euler = (math.radians(90), 0, 0)
    text_object.location = (0, -0.03, z)
    bpy.context.scene.collection.objects.link(text_object)
    paint = bpy.data.materials.new("words")
    paint.use_nodes = True
    shader = next(node for node in paint.node_tree.nodes if node.type == "BSDF_PRINCIPLED")
    shader.inputs["Base Color"].default_value = (*linear(color), 1)
    curve.materials.append(paint)


def coin_back(value):
    reset()
    paint_by_color(METALS[value])
    stage(512, 2.0, 0)
    coin_base(METALS[value][2])
    join("coin")
    ink = METALS[value][3]
    words(str(value), 1.2, 0.02, ink)
    words("인형은행", 0.22, 0.6, ink, 0.0)
    words("크레딧", 0.22, -0.6, ink, 0.0)
    snap(f"coin_back_{value}")


JOBS = {maker.__name__: (lambda maker=maker: portrait(maker)) for maker in (toegye, yulgok, saimdang)}
JOBS.update({
    "yi_sunsin": lambda: coin_front(1, yi_sunsin, 1.13, -0.72),
    "sejong": lambda: coin_front(2, sejong, 1.08, -0.74),
    "crane": lambda: coin_front(5, crane, 1.05, -0.62),
})
JOBS.update({f"back_{value}": (lambda value=value: coin_back(value)) for value in (1, 2, 5)})

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    chosen = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else JOBS
    for name in chosen:
        JOBS[name]()
