#!/usr/bin/env python3
"""앱 클립 카드 그림(1800×1200, 글자 없음) — 앱 아이콘의 밤하늘 · 초승달 · 반짝이 별에
링크로 받는 카드 석 장을 더했다. 다시 그리려면: python3 docs/app-clip/make-card.py"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

W, H, S = 1800, 1200, 2
OUT = Path(__file__).with_name("card.png")

img = Image.new("RGB", (W * S, H * S))
d = ImageDraw.Draw(img)
top, bottom = (36, 42, 84), (58, 42, 98)
for y in range(H * S):
    t = y / (H * S)
    d.line([(0, y), (W * S, y)], fill=tuple(round(a + (b - a) * t) for a, b in zip(top, bottom)))

glow = Image.new("L", img.size, 0)
ImageDraw.Draw(glow).ellipse([(560 * S, 200 * S), (1240 * S, 880 * S)], fill=90)
img.paste((110, 88, 120), mask=glow.filter(ImageFilter.GaussianBlur(160 * S)))
d = ImageDraw.Draw(img)

def p(x, y): return (x * S, y * S)

# 별 가루
for x, y, r in [(180, 180, 7), (1620, 240, 6), (300, 980, 6), (1500, 1020, 7), (980, 120, 5), (120, 640, 5), (1700, 720, 5)]:
    d.ellipse([p(x - r, y - r), p(x + r, y + r)], fill=(225, 225, 240))

# 초승달 (아이콘과 같은 모양)
moon = Image.new("L", img.size, 0)
m = ImageDraw.Draw(moon)
cx, cy, r = 560, 560, 300
m.ellipse([p(cx - r, cy - r), p(cx + r, cy + r)], fill=255)
m.ellipse([p(cx + 120 - 270, cy - 130 - 270), p(cx + 120 + 270, cy - 130 + 270)], fill=0)
img.paste((245, 208, 110), mask=moon)

def sparkle(x, y, s, color):
    """아이콘의 네 갈래 별 — 꼭짓점 넷을 가운데 쪽으로 휜 곡선(2차 베지어)으로 잇는다."""
    tips = [(x, y - s), (x + s, y), (x, y + s), (x - s, y)]
    pts = []
    for i in range(4):
        (ax, ay), (bx, by) = tips[i], tips[(i + 1) % 4]
        cx, cy = x + (ax + bx - 2 * x) * 0.11, y + (ay + by - 2 * y) * 0.11
        for k in range(24):
            t = k / 24
            pts.append(p((1 - t) ** 2 * ax + 2 * (1 - t) * t * cx + t * t * bx,
                         (1 - t) ** 2 * ay + 2 * (1 - t) * t * cy + t * t * by))
    d.polygon(pts, fill=color)

sparkle(1560, 400, 120, (255, 217, 112))
sparkle(1680, 580, 64, (255, 240, 191))

# 카드 석 장 — 가운데 한 장만 앞면(빛나는 달)
def card(x, y, angle, face):
    cw, ch = 300, 420
    layer = Image.new("RGBA", (cw * S, ch * S), (0, 0, 0, 0))
    c = ImageDraw.Draw(layer)
    c.rounded_rectangle([(0, 0), (cw * S - 1, ch * S - 1)], radius=34 * S,
                        fill=(158, 143, 245, 255) if face else (44, 36, 86, 255),
                        outline=(255, 255, 255, 70), width=4 * S)
    if face:
        c.ellipse([(cw / 2 - 70) * S, (ch / 2 - 70) * S, (cw / 2 + 70) * S, (ch / 2 + 70) * S], fill=(255, 240, 191, 255))
    else:
        for i in range(3):
            c.ellipse([((cw / 2 - 14) + (i - 1) * 46) * S, (ch / 2 - 14) * S, ((cw / 2 + 14) + (i - 1) * 46) * S, (ch / 2 + 14) * S],
                      fill=(158, 143, 245, 160))
    layer = layer.rotate(angle, resample=Image.BICUBIC, expand=True)
    pos = (int(x * S - layer.width / 2), int(y * S - layer.height / 2))
    img.paste(layer, pos, layer)

card(1000, 760, 14, False)
card(1440, 780, -14, False)
card(1220, 720, 0, True)

img.resize((W, H), Image.LANCZOS).save(OUT)
print(OUT)
