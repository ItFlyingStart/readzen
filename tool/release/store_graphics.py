"""Draws the store icon and the feature graphic from the app's own icon and scene.

python tool/release/store_graphics.py
"""

import math
import pathlib

from PIL import Image, ImageDraw, ImageFont

root = pathlib.Path(__file__).resolve().parents[2]
SCALE = 4  # drawn large and made smaller, for smooth edges


def curve(p0, p1, p2, p3, n=60):
    return [
        tuple((1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * b + 3 * (1 - t) * t * t * c + t**3 * d
              for a, b, c, d in zip(p0, p1, p2, p3))
        for t in (i / n for i in range(n + 1))
    ]


# The shapes of android/app/src/main/res/drawable/ic_foreground.xml.
PETAL = curve((54, 72), (41, 60), (42, 44), (54, 31)) + curve((54, 31), (66, 44), (67, 60), (54, 72))
BOOK = (
    curve((54, 74), (46, 67), (36, 65.5), (27, 67.5))
    + curve((27, 73), (36, 71), (46, 73), (54, 80))
    + curve((54, 80), (62, 73), (72, 71), (81, 73))
    + curve((81, 67.5), (72, 65.5), (62, 67), (54, 74))
)


def mix(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def gradient(size, top, bottom):
    image = Image.new("RGB", (1, size[1]))
    for y in range(size[1]):
        image.putpixel((0, y), mix(top, bottom, y / (size[1] - 1)))
    return image.resize(size)


def draw_icon(image, x, y, width):
    """Puts the lotus on image; width is that of the 72 visible units of 108."""
    unit = width / 72

    def place(points, angle=0.0, scale=1.0):
        out = []
        for px, py in points:
            dx, dy = (px - 54) * scale, (py - 72) * scale
            a = math.radians(angle)
            px, py = 54 + dx * math.cos(a) - dy * math.sin(a), 72 + dx * math.sin(a) + dy * math.cos(a)
            px, py = 54 + (px - 54) * 0.9, 55.5 + (py - 55.5) * 0.9 - 1.5
            out.append((x + (px - 18) * unit, y + (py - 18) * unit))
        return out

    pen = ImageDraw.Draw(image)
    for angle, scale, color in [(-62, 0.82, "#3FB8A5"), (62, 0.82, "#3FB8A5"), (-32, 0.93, "#7FE3D0"), (32, 0.93, "#7FE3D0")]:
        pen.polygon(place(PETAL, angle, scale), fill=color)
    petal = place(PETAL)
    mask = Image.new("L", image.size)
    ImageDraw.Draw(mask).polygon(petal, fill=255)
    top, bottom = round(min(p[1] for p in petal)), round(max(p[1] for p in petal))
    fill = Image.new("RGB", image.size)
    fill.paste(gradient((image.width, bottom - top), (0xFF, 0xE7, 0xB8), (0xF2, 0xA6, 0x5E)), (0, top))
    image.paste(fill, (0, 0), mask)
    pen.polygon(place(BOOK), fill="#FFFBF1")


NIGHT, TEAL = (0x0E, 0x1A, 0x2B), (0x1F, 0x5A, 0x5E)

icon = gradient((512 * SCALE,) * 2, NIGHT, TEAL)
draw_icon(icon, 0, 0, 512 * SCALE)
icon.resize((512, 512), Image.LANCZOS).save(root / "store/icon-512.png", optimize=True)

w, h = 1024 * SCALE, 500 * SCALE
lake = Image.open(root / "assets/retreats/lake.webp").convert("RGB")
lake = lake.resize((w, round(lake.height * w / lake.width)), Image.LANCZOS)
top = round((lake.height - h) * 0.42)
banner = lake.crop((0, top, w, top + h))
shade = Image.new("L", (w, 1))
for i in range(w):
    shade.putpixel((i, 0), round(225 * max(0.0, 1 - i / (w * 0.85))))
banner.paste(Image.new("RGB", (w, h), NIGHT), (0, 0), shade.resize((w, h)))
draw_icon(banner, 220, 500, 1000)


def font(name, size, weight):
    f = ImageFont.truetype(root / f"assets/fonts/{name}.ttf", size)
    try:
        axes = f.get_variation_axes()
        f.set_variation_by_axes([weight if b"eight" in a["name"] else a["default"] for a in axes])
    except OSError:
        pass
    return f


ImageDraw.Draw(banner).text((1300, 1000), "ReadZen", font=font("Lora", 420, 600), fill="#FFFBF1", anchor="lm")
banner.resize((1024, 500), Image.LANCZOS).save(root / "store/feature-graphic.png", optimize=True)
