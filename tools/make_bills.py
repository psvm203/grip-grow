"""지폐 그림(assets/bills)을 만든다. 얼굴 자리에는 인형 아이콘을 쓴다.

python tools/make_bills.py
"""
import math
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ICONS = os.path.join(ROOT, "assets", "icons")
FONT = os.path.join(ROOT, "assets", "fonts", "Jua-Regular.ttf")
OUT = os.path.join(ROOT, "assets", "bills")
SIZE = (512, 268)
SCALE = 3
# 금액: [바탕, 연한 색, 진한 색, 인형]
BILLS = {
    1000: ("#b5ebcb", "#e4f9ec", "#5fb98a", "rabbit"),
    5000: ("#ffcfae", "#fff0e2", "#e8925c", "shiba"),
    50000: ("#ffe48a", "#fff8d8", "#d9a02e", "unicorn"),
}


def heart(size, x, y):
    points = []
    for i in range(48):
        t = i / 48 * math.tau
        points.append((x + size * 16 * math.sin(t) ** 3 / 17,
                       y - size * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 17))
    return points


def make(value, base, light, dark, doll):
    w, h = SIZE[0] * SCALE, SIZE[1] * SCALE
    image = Image.new("RGBA", (w, h), base)
    draw = ImageDraw.Draw(image)
    edge = 14 * SCALE
    draw.rounded_rectangle((edge, edge, w - edge, h - edge), 26 * SCALE, light, dark, 4 * SCALE)
    # 잔잔한 물방울 무늬
    for row in range(9):
        for column in range(18):
            x, y = (34 + column * 27 + row % 2 * 13) * SCALE, (32 + row * 26) * SCALE
            if x < w - 30 * SCALE and y < h - 28 * SCALE:
                draw.ellipse((x - 3 * SCALE, y - 3 * SCALE, x + 3 * SCALE, y + 3 * SCALE), base)
    cx, cy, r = w // 2, h // 2, 92 * SCALE
    draw.ellipse((cx - r, cy - r, cx + r, cy + r), base, dark, 4 * SCALE)
    picture = Image.open(os.path.join(ICONS, f"doll_{doll}.png")).convert("RGBA").resize((160 * SCALE, 160 * SCALE), Image.LANCZOS)
    image.alpha_composite(picture, (cx - 80 * SCALE, cy - 80 * SCALE))
    number = f"{value:,}"
    font = ImageFont.truetype(FONT, (50 if value < 10000 else 41) * SCALE)
    for x, y, anchor in ((32, 26, "lt"), (SIZE[0] - 32, SIZE[1] - 26, "rb")):
        draw.text((x * SCALE, y * SCALE), number, dark, font, anchor)
    for x, y in ((SIZE[0] - 58, 58), (58, SIZE[1] - 58)):
        draw.polygon(heart(24 * SCALE, x * SCALE, y * SCALE), "#ff9fbd")
    os.makedirs(OUT, exist_ok=True)
    image.resize(SIZE, Image.LANCZOS).convert("RGB").save(os.path.join(OUT, f"bill_{value}.png"), optimize=True)


for amount, look in BILLS.items():
    make(amount, *look)
