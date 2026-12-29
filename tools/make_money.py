"""지폐(assets/bills)와 크레딧(assets/credits), 돈 아이콘을 만든다. 인물은 tools/blender/make_money.py가 그린다.

python tools/make_money.py [확인용.png]
"""
import math
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PICTURES = os.path.join(ROOT, "tools", "money")
FONT = os.path.join(ROOT, "assets", "fonts", "Jua-Regular.ttf")
ASSETS = os.path.join(ROOT, "assets")
SIZE = (1024, 536)
SCALE = 2
# 금액: [한글 금액, 바탕, 연한 색, 중간색, 진한 색, 인물, 이름, 배경]
BILLS = {
    1000: ("천 원", "#a9cdf2", "#eaf4fe", "#8ab6e6", "#4a78b5", "toegye", "토끼 이황", "school"),
    5000: ("오천 원", "#fbc3a3", "#fff1e6", "#f0a078", "#b9603c", "yulgok", "율곰 이이", "bamboo"),
    50000: ("오만 원", "#ffe08c", "#fff9dd", "#eec14c", "#a5781a", "saimdang", "신사임냥", "grapes"),
}


def s(value):
    return value * SCALE


def dot(draw, x, y, rx, ry, fill, outline=None, width=2):
    draw.ellipse((s(x - rx), s(y - ry), s(x + rx), s(y + ry)), fill, outline, s(width) if outline else 0)


def line(draw, points, fill, width):
    draw.line([(s(x), s(y)) for x, y in points], fill, s(width), joint="curve")
    for x, y in (points[0], points[-1]):
        dot(draw, x, y, width / 2, width / 2, fill)


def shape(draw, points, fill):
    draw.polygon([(s(x), s(y)) for x, y in points], fill)


def write(draw, x, y, text, size, fill, anchor="lt"):
    draw.text((s(x), s(y)), text, fill, ImageFont.truetype(FONT, s(size)), anchor)


def tilted(image, x, y, rx, ry, angle, fill):
    """기울어진 타원(잎, 꽃잎, 가지)."""
    side = int(s(max(rx, ry) * 2 + 4))
    leaf = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    ImageDraw.Draw(leaf).ellipse((side / 2 - s(rx), side / 2 - s(ry), side / 2 + s(rx), side / 2 + s(ry)), fill)
    leaf = leaf.rotate(angle, Image.BICUBIC)
    image.alpha_composite(leaf, (int(s(x) - side / 2), int(s(y) - side / 2)))


def blossom(image, x, y, size, petal, heart):
    for i in range(5):
        angle = i / 5 * math.tau - math.pi / 2
        tilted(image, x + math.cos(angle) * size * 0.62, y + math.sin(angle) * size * 0.62, size * 0.5, size * 0.5, 0, petal)
    tilted(image, x, y, size * 0.32, size * 0.32, 0, heart)


def hall(image, x, y, width, roof, wall, wood):
    """기와집. (x, y)는 지붕 아래 가운데."""
    draw = ImageDraw.Draw(image)
    half = width / 2
    draw.rounded_rectangle((s(x - half * 0.86), s(y + 104), s(x + half * 0.86), s(y + 122)), s(7), "#e6dfd8")
    draw.rectangle((s(x - half * 0.74), s(y), s(x + half * 0.74), s(y + 106)), wall)
    for i in range(5):
        left = x - half * 0.74 + i * half * 1.48 / 4 - 5
        draw.rectangle((s(left), s(y), s(left + 10), s(y + 106)), wood)
        if i < 4:
            draw.rounded_rectangle((s(left + 20), s(y + 28), s(left + half * 0.37 - 10), s(y + 104)), s(5), "#ffffff", wood, s(3))
            middle = left + 5 + half * 0.185
            draw.rectangle((s(middle - 1.5), s(y + 28), s(middle + 1.5), s(y + 104)), wood)
            draw.rectangle((s(left + 20), s(y + 62), s(left + half * 0.37 - 10), s(y + 65)), wood)
    # 처마 끝이 올라간 지붕
    eaves = [(x - half + i * width / 24, y + 14 - 30 * abs(i / 12 - 1) ** 2.4) for i in range(25)]
    top = [(x + half * 0.72 - i * half * 1.44 / 24, y - 62 - 12 * abs(i / 12 - 1) ** 2) for i in range(25)]
    shape(draw, eaves + top, roof)
    line(draw, eaves, "#ffffff", 5)
    line(draw, top, "#ffffff", 7)
    for i in range(1, 12):
        t = i / 12
        line(draw, [(x + half * 0.72 * (2 * t - 1), y - 58 - 12 * abs(2 * t - 1) ** 2), (x + half * 0.98 * (2 * t - 1), y + 4 - 28 * abs(2 * t - 1) ** 2.4)], "#ffffff60", 3)


def school(image, light, middle, dark):
    """천 원의 명륜당과 매화."""
    hall(image, 400, 268, 330, middle, light, dark)
    draw = ImageDraw.Draw(image)
    branch = "#8d7a86"
    line(draw, [(176, 330), (214, 262), (232, 196), (276, 140)], branch, 10)
    line(draw, [(220, 240), (262, 214), (300, 196)], branch, 6)
    line(draw, [(228, 204), (206, 162), (212, 128)], branch, 6)
    for x, y, size in ((276, 138, 19), (302, 194, 17), (212, 126, 18), (196, 180, 14), (246, 172, 15), (262, 218, 13), (190, 300, 14)):
        blossom(image, x, y, size, "#ffb6ce", "#fff3b8")


def bamboo(image, light, middle, dark):
    """오천 원의 오죽헌과 검은 대나무."""
    hall(image, 408, 280, 306, "#c98a74", light, dark)
    draw = ImageDraw.Draw(image)
    for x, top, lean in ((188, 112, 6), (222, 150, 10), (258, 124, 4)):
        for i in range(6):
            y = 396 - i * (396 - top) / 6
            line(draw, [(x + lean * i, y), (x + lean * (i + 1), y - (396 - top) / 6 + 8)], "#6b5f6e", 9)
        for i, (side, turn) in enumerate(((1, 28), (-1, -24), (1, 40), (-1, -44), (1, 12))):
            y = top + 8 + i * 27
            tilted(image, x + lean * (396 - y) / ((396 - top) / 6) + side * 26, y + 4, 27, 7.5, -turn, ("#8fcf9b", "#73b985")[i % 2])


def grapes(image, light, middle, dark):
    """오만 원의 묵포도와 가지, 나비."""
    draw = ImageDraw.Draw(image)
    line(draw, [(170, 138), (250, 118), (340, 132), (430, 112), (520, 134)], "#9a7a5a", 8)
    line(draw, [(300, 128), (292, 160), (304, 186)], "#9a7a5a", 5)
    line(draw, [(520, 134), (548, 118), (560, 138), (546, 150)], "#9a7a5a", 4)
    for x, y, size in ((214, 148, 40), (420, 140, 44), (494, 162, 32)):
        for i, turn in enumerate((-58, 0, 58)):
            angle = math.radians(90 + turn)
            tilted(image, x + math.cos(angle) * size * 0.5, y + math.sin(angle) * size * 0.5, size * 0.62, size * 0.36, -(90 + turn), ("#9fcf8f", "#8cc37e")[i % 2])
    for row, count in enumerate((4, 5, 4, 3, 2, 1)):
        for i in range(count):
            x, y = 304 + (i - (count - 1) / 2) * 27, 200 + row * 24
            dot(draw, x, y, 15, 15, "#8f78b8" if (i + row) % 3 else "#a78fd0")
            dot(draw, x - 5, y - 5, 4, 4, "#d9caf0")
    # 초충도의 가지
    line(draw, [(430, 384), (440, 300), (470, 252)], "#7fae72", 7)
    for x, y, turn in ((414, 316, 12), (482, 306, -16)):
        tilted(image, x, y + 22, 21, 38, turn, "#8a6fb5")
        tilted(image, x - 7, y + 14, 5, 17, turn, "#b7a1da")
        tilted(image, x, y - 14, 20, 11, turn, "#8cc37e")
    for x, y, turn in ((456, 246, 35), (492, 250, -30), (446, 350, 60)):
        tilted(image, x, y, 25, 12, turn, "#9fcf8f")
    for side in (-1, 1):
        tilted(image, 552 + side * 13, 236, 17, 11, side * -35, "#ff9fbd")
        tilted(image, 552 + side * 10, 254, 11, 8, side * 30, "#ffc2d4")
    line(draw, [(552, 226), (552, 262)], "#7a5f6a", 4)


SCENES = {"school": school, "bamboo": bamboo, "grapes": grapes}


def waves(image, color):
    """지폐 바탕의 잔무늬(구불구불한 선)."""
    layer = Image.new("RGBA", image.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    for i in range(34):
        points = [(x, 20 + i * 15 + math.sin(x / 74 + i * 0.42) * 13 * math.sin(i / 5)) for x in range(0, SIZE[0] + 9, 8)]
        draw.line([(s(x), s(y)) for x, y in points], color + "55", s(2))
    image.alpha_composite(layer)


def rosette(image, x, y, radius, color):
    """꽃처럼 겹친 둥근 무늬."""
    layer = Image.new("RGBA", image.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    for ring in range(5):
        size = radius * (1 - ring * 0.14)
        points = [(x + math.cos(a / 120 * math.tau) * size * (1 + 0.09 * math.sin(a / 120 * math.tau * 12 + ring)),
                   y + math.sin(a / 120 * math.tau) * size * (1 + 0.09 * math.sin(a / 120 * math.tau * 12 + ring))) for a in range(121)]
        draw.line([(s(px), s(py)) for px, py in points], color + "90", s(3))
    image.alpha_composite(layer)


def bill(value, korean, base, light, middle, dark, person, name, scene):
    image = Image.new("RGBA", (s(SIZE[0]), s(SIZE[1])), base)
    draw = ImageDraw.Draw(image)
    draw.rounded_rectangle((s(20), s(20), s(SIZE[0] - 20), s(SIZE[1] - 20)), s(30), light)
    waves(image, middle)
    rosette(image, 760, 268, 214, middle)
    draw = ImageDraw.Draw(image)
    draw.rounded_rectangle((s(20), s(20), s(SIZE[0] - 20), s(SIZE[1] - 20)), s(30), None, middle, s(7))
    SCENES[scene](image, light, middle, dark)
    # 인물은 오른쪽에 크게, 테두리 안쪽까지만 그린다.
    picture = Image.open(os.path.join(PICTURES, person + ".png")).convert("RGBA").resize((s(490), s(490)), Image.LANCZOS)
    layer = Image.new("RGBA", image.size, (0, 0, 0, 0))
    glow = Image.new("RGBA", picture.size, (255, 255, 255, 0))
    glow.putalpha(picture.getchannel("A").filter(ImageFilter.MaxFilter(13)).filter(ImageFilter.GaussianBlur(5)))
    layer.alpha_composite(glow, (s(520), s(22)))
    layer.alpha_composite(picture, (s(520), s(22)))
    mask = Image.new("L", image.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((s(24), s(24), s(SIZE[0] - 24), s(SIZE[1] - 24)), s(26), 255)
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), mask))
    image.alpha_composite(layer)
    draw = ImageDraw.Draw(image)
    write(draw, 52, 44, f"{value}", 74, dark)
    write(draw, 288 if value < 10000 else 320, 56, "인형은행권", 34, dark)
    write(draw, 56, 474, korean, 66, dark, "ls")
    write(draw, SIZE[0] - 48, 46, f"{value}", 40, dark, "rt")
    # 이름은 실제 지폐처럼 인물 옆에 세로로 적는다.
    letters = name.replace(" ", "")
    for i, letter in enumerate(letters):
        write(draw, SIZE[0] - 66, 366 + (i - (len(letters) - 1) / 2) * 38, letter, 33, dark, "mm")
    folder = os.path.join(ASSETS, "bills")
    os.makedirs(folder, exist_ok=True)
    result = image.resize(SIZE, Image.LANCZOS).convert("RGB")
    result.save(os.path.join(folder, f"bill_{value}.png"), optimize=True)
    return result


# ---------------------------------------------------------------- 크레딧
# 크레딧: [인물, 옆면, 옆면의 홈, 아이콘에서 보이는 옆면]
COINS = {
    1: ("yi_sunsin", "#d9deec", "#b4bbd0", "#a3abc4"),
    2: ("sejong", "#dfe2ee", "#2b2b36", "#1d1d26"),
    5: ("crane", "#ffd96b", "#d79a27", "#c4861d"),
}


def coin(value):
    """CylinderMesh의 UV에 맞춘 그림. 위쪽 절반은 옆면, 아래 왼쪽은 앞면, 아래 오른쪽은 뒷면."""
    person, side, groove, _ = COINS[value]
    sheet = Image.new("RGB", (1024, 1024), side)
    draw = ImageDraw.Draw(sheet)
    for x in range(0, 1024, 16):
        draw.rectangle((x, 0, x + 6, 512), groove)
    for x, picture in ((0, coin_face(person)), (512, Image.open(os.path.join(PICTURES, f"coin_back_{value}.png")).convert("RGBA"))):
        sheet.paste(picture, (x, 512), picture)
    folder = os.path.join(ASSETS, "credits")
    os.makedirs(folder, exist_ok=True)
    sheet.save(os.path.join(folder, f"credit_{value}.png"), optimize=True)


def coin_face(person):
    return Image.open(os.path.join(PICTURES, f"coin_{person}.png")).convert("RGBA")


def icon(name, parts):
    """[(크레딧, 가운데 x, 가운데 y, 지름)]을 겹쳐 그린 아이콘."""
    size = 768
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    for value, x, y, wide in parts:
        person, _, _, rim = COINS[value]
        wide = int(wide * size)
        spot = (int(x * size - wide / 2), int(y * size - wide / 2))
        # 옆면이 살짝 보이도록 어두운 원을 아래에 깐다.
        edge = Image.new("RGBA", image.size, (0, 0, 0, 0))
        ImageDraw.Draw(edge).ellipse((spot[0], spot[1] + size * 0.035, spot[0] + wide, spot[1] + wide + size * 0.035), rim)
        image.alpha_composite(edge)
        image.alpha_composite(coin_face(person).resize((wide, wide), Image.LANCZOS), spot)
    image.resize((192, 192), Image.LANCZOS).save(os.path.join(ASSETS, "icons", name + ".png"), optimize=True)


if __name__ == "__main__":
    pictures = [bill(value, *look) for value, look in BILLS.items()]
    for credit in COINS:
        coin(credit)
    icon("ui_credit", [(1, 0.5, 0.48, 0.94)])
    icon("up_coin", [(1, 0.32, 0.4, 0.56), (2, 0.54, 0.66, 0.6), (5, 0.68, 0.32, 0.56)])
    if len(sys.argv) > 1:
        sheet = Image.new("RGB", (SIZE[0], SIZE[1] * 3), "white")
        for i, picture in enumerate(pictures):
            sheet.paste(picture, (0, SIZE[1] * i))
        sheet.save(sys.argv[1])
