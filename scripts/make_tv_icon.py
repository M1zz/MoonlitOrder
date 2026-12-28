#!/usr/bin/env python3
"""Apple TV · Vision Pro 앱 아이콘(하늘 · 달 · 별 세 겹)과 톱 셸프 그림을 만든다. 모양은 MoonlitOrder/AppIcon.icon 의 SVG 와 같다."""
import json, math, os, shutil
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(__file__), "..", "MoonlitOrderTV", "Assets.xcassets")
BRAND = os.path.join(ROOT, "TVIcon.brandassets")
INFO = {"author": "xcode", "version": 1}
ZOOM = 1.05  # 그림에서 달과 별이 차지하는 크기
SS = 3  # 크게 그려 줄여 가장자리를 매끈하게

def write(path, data):
    os.makedirs(path, exist_ok=True)
    json.dump(data, open(os.path.join(path, "Contents.json"), "w"), indent=2)

def center(p, q, r, side):
    mx, my = (p[0] + q[0]) / 2, (p[1] + q[1]) / 2
    dx, dy = q[0] - p[0], q[1] - p[1]
    d = math.hypot(dx, dy)
    h = math.sqrt(max(r * r - d * d / 4, 0)) * side
    return mx - dy / d * h, my + dx / d * h

def place(w, h):
    """1024 좌표를 그림 가운데로. 돌려주는 값은 (배율, 옮김)."""
    k = h * SS / 1024 * ZOOM
    return k, w * SS / 2 - 505 * k, h * SS / 2 - 505 * k

def moon(w, h):
    k, ox, oy = place(w, h)
    a, b = (430, 212), (786, 626)
    mask = Image.new("L", (w * SS, h * SS), 0)
    d = ImageDraw.Draw(mask)
    for r, side, v in ((302, 1, 255), (282, -1, 0)):
        c = min((center(a, b, r, s) for s in (1, -1)), key=lambda c: c[0]) if v else max((center(a, b, r, s) for s in (1, -1)), key=lambda c: c[0])
        d.ellipse([(c[0] - r) * k + ox, (c[1] - r) * k + oy, (c[0] + r) * k + ox, (c[1] + r) * k + oy], fill=v)
    img = Image.new("RGBA", mask.size, (247, 208, 106, 255))
    img.putalpha(mask)
    return img.resize((w, h), Image.LANCZOS)

def stars(w, h):
    k, ox, oy = place(w, h)
    img = Image.new("RGBA", (w * SS, h * SS), (255, 217, 112, 0))
    d = ImageDraw.Draw(img)
    for cx, cy, r, fill in ((724, 330, 120, (255, 217, 112, 255)), (832, 488, 64, (255, 240, 191, 255))):
        tips = [(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)]
        pts = []
        for i in range(4):
            p, q = tips[i], tips[(i + 1) % 4]
            m = (cx + .22 * (p[0] + q[0] - 2 * cx), cy + .22 * (p[1] + q[1] - 2 * cy))
            for t in (j / 24 for j in range(24)):
                pts.append(tuple(((1 - t) ** 2 * p[n] + 2 * t * (1 - t) * m[n] + t * t * q[n]) * k + (ox, oy)[n] for n in (0, 1)))
        d.polygon(pts, fill=fill)
    return img.resize((w, h), Image.LANCZOS)

def sky(w, h):
    top, bottom = (36, 42, 82), (62, 45, 100)
    col = Image.new("RGB", (1, h))
    for y in range(h):
        t = y / (h - 1)
        col.putpixel((0, y), tuple(round(a + (b - a) * t) for a, b in zip(top, bottom)))
    img = col.resize((w * SS, h * SS))
    d = ImageDraw.Draw(img)
    for x, y, r in ((.06, .24, 9), (.15, .82, 7), (.30, .10, 6), (.80, .86, 9), (.93, .30, 7), (.96, .66, 6), (.64, .07, 6)):
        r = r * h * SS / 1024
        d.ellipse([x * w * SS - r, y * h * SS - r, x * w * SS + r, y * h * SS + r], fill=(205, 205, 225))
    return img.resize((w, h), Image.LANCZOS)

def imageset(path, draw, w, h, scales):
    images = []
    for s in scales:
        name = f"{s}x.png"
        os.makedirs(path, exist_ok=True)
        draw(w * s, h * s).save(os.path.join(path, name))
        images.append({"filename": name, "idiom": "tv", "scale": f"{s}x"})
    write(path, {"images": images, "info": INFO})

def stack(name, w, h, scales):
    path = os.path.join(BRAND, name)
    layers = []
    for layer, draw in (("Front", stars), ("Middle", moon), ("Back", sky)):
        p = os.path.join(path, layer + ".imagestacklayer")
        write(p, {"info": INFO})
        imageset(os.path.join(p, "Content.imageset"), draw, w, h, scales)
        layers.append({"filename": layer + ".imagestacklayer"})
    write(path, {"info": INFO, "layers": layers})

def flat(w, h):
    img = sky(w, h).convert("RGBA")
    for layer in (moon, stars):
        img.alpha_composite(layer(w, h))
    return img.convert("RGB")

shutil.rmtree(BRAND, ignore_errors=True)   # 이 스크립트가 만든 것만 있다
write(ROOT, {"info": INFO})
stack("Small.imagestack", 400, 240, (1, 2))
stack("Large.imagestack", 1280, 768, (1,))
imageset(os.path.join(BRAND, "Shelf.imageset"), flat, 1920, 720, (1, 2))
imageset(os.path.join(BRAND, "ShelfWide.imageset"), flat, 2320, 720, (1, 2))
write(BRAND, {"assets": [
    {"filename": "Large.imagestack", "idiom": "tv", "role": "primary-app-icon", "size": "1280x768"},
    {"filename": "Small.imagestack", "idiom": "tv", "role": "primary-app-icon", "size": "400x240"},
    {"filename": "ShelfWide.imageset", "idiom": "tv", "role": "top-shelf-image-wide", "size": "2320x720"},
    {"filename": "Shelf.imageset", "idiom": "tv", "role": "top-shelf-image", "size": "1920x720"},
], "info": INFO})

# Vision Pro 아이콘은 동그랗게 잘린다 — 달과 별을 원 안에 들어오게 줄인다
ZOOM = 0.88
VISION = os.path.join(ROOT, "..", "..", "MoonlitOrder", "Assets.xcassets", "VisionIcon.solidimagestack")
for layer, draw in (("Front", stars), ("Middle", moon), ("Back", sky)):
    p = os.path.join(VISION, layer + ".solidimagestacklayer")
    write(p, {"info": INFO})
    c = os.path.join(p, "Content.imageset")
    os.makedirs(c, exist_ok=True)
    draw(1024, 1024).save(os.path.join(c, "icon.png"))
    write(c, {"images": [{"filename": "icon.png", "idiom": "vision", "scale": "2x"}], "info": INFO})
write(VISION, {"info": INFO, "layers": [{"filename": n + ".solidimagestacklayer"} for n in ("Front", "Middle", "Back")]})
