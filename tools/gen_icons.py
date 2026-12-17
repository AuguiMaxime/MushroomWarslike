"""Generates the app icons, Android launcher icons and the boot splash.

Run from the repository root:  python3 tools/gen_icons.py   (needs Pillow)
"""
import math
from PIL import Image, ImageDraw, ImageFilter

BG = (8, 11, 22)
CYAN = (38, 230, 255)
MAGENTA = (255, 72, 184)
AMBER = (255, 173, 38)


def hexagon(cx, cy, r, rot=math.pi / 6):
    return [(cx + r * math.cos(rot + i * math.pi / 3 - math.pi / 2), cy + r * math.sin(rot + i * math.pi / 3 - math.pi / 2)) for i in range(6)]


def glow_layer(size, draw_fn, blur):
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(layer))
    return layer.filter(ImageFilter.GaussianBlur(blur))


def emblem(size, transparent=False, scale=1.0):
    """Glowing hexagonal nest with orbiting fireflies."""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0) if transparent else BG + (255,))
    c = size / 2
    r = size * 0.30 * scale
    hexpts = hexagon(c, c, r)
    img.alpha_composite(glow_layer(size, lambda d: d.ellipse([c - r * 1.6, c - r * 1.6, c + r * 1.6, c + r * 1.6], fill=CYAN + (90,)), size * 0.08))
    img.alpha_composite(glow_layer(size, lambda d: d.polygon(hexpts, outline=CYAN + (255,), width=max(2, int(size * 0.05))), size * 0.03))
    d = ImageDraw.Draw(img)
    d.polygon(hexpts, fill=(10, 58, 72, 255), outline=(200, 250, 255, 255), width=max(2, int(size * 0.035)))
    # Fireflies.
    for i, (col, ang, dist) in enumerate([(CYAN, -0.6, 1.45), (MAGENTA, 2.2, 1.5), (AMBER, 3.6, 1.38), (CYAN, 1.0, 1.55)]):
        x = c + math.cos(ang) * r * dist
        y = c + math.sin(ang) * r * dist
        fr = size * 0.035 * scale
        img.alpha_composite(glow_layer(size, lambda dd: dd.ellipse([x - fr * 2.5, y - fr * 2.5, x + fr * 2.5, y + fr * 2.5], fill=col + (160,)), size * 0.02))
        ImageDraw.Draw(img).ellipse([x - fr, y - fr, x + fr, y + fr], fill=(255, 255, 255, 255))
    # Core light.
    cr = r * 0.22
    img.alpha_composite(glow_layer(size, lambda dd: dd.ellipse([c - cr * 2, c - cr * 2, c + cr * 2, c + cr * 2], fill=(255, 255, 255, 200)), size * 0.03))
    ImageDraw.Draw(img).ellipse([c - cr, c - cr, c + cr, c + cr], fill=(255, 255, 255, 255))
    return img


def rounded(img, radius):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, img.size[0] - 1, img.size[1] - 1], radius=radius, fill=255)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    return out


emblem(512).convert("RGB").save("store/icon_512.png")          # Play Console icon (no transparency)
rounded(emblem(192), 36).save("assets/icons/icon_192.png")     # legacy launcher icon
emblem(432, transparent=True, scale=0.62).save("assets/icons/adaptive_fg_432.png")  # safe zone ~66%
Image.new("RGBA", (432, 432), BG + (255,)).save("assets/icons/adaptive_bg_432.png")
emblem(256, transparent=True).save("assets/icons/splash.png")
rounded(emblem(128), 24).save("icon.png")
print("ok")
