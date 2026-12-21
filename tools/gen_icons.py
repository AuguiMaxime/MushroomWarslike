"""Generates the app icons, Android launcher icons and the boot splash (Universe Attack).

Needs the planet renders first:
    xvfb-run godot --rendering-driver opengl3 --resolution 1024x1024 res://tools/planet_renders.tscn -- /tmp/art
Then, from the repository root:  python3 tools/gen_icons.py /tmp/art   (needs Pillow)
"""
import math
import random
import sys
from PIL import Image, ImageDraw, ImageFilter

ART = sys.argv[1] if len(sys.argv) > 1 and __name__ == "__main__" else "/tmp/art"
BG = (6, 8, 20)
CYAN = (38, 230, 255)
PINK = (255, 72, 184)
VIOLET = (120, 70, 255)


def planet(name):
    im = Image.open(f"{ART}/{name}.png").convert("RGBA")
    return im.crop(im.getbbox())


def space(size, seed=4):
    """Deep-space backdrop: dark gradient, two soft nebulae, stars."""
    img = Image.new("RGBA", (size, size), BG + (255,))
    q = max(64, size // 4)
    neb = Image.new("RGBA", (q, q), (0, 0, 0, 0))
    d = ImageDraw.Draw(neb)
    d.ellipse([q * 0.35, -q * 0.15, q * 1.15, q * 0.6], fill=VIOLET + (120,))
    d.ellipse([-q * 0.2, q * 0.45, q * 0.55, q * 1.2], fill=(20, 120, 200, 90))
    img.alpha_composite(neb.filter(ImageFilter.GaussianBlur(q * 0.12)).resize((size, size), Image.BILINEAR))
    rnd = random.Random(seed)
    d = ImageDraw.Draw(img)
    for _ in range(size // 6):
        x, y = rnd.random() * size, rnd.random() * size
        r = rnd.choice([0.6, 0.8, 1.0, 1.4]) * size / 512
        a = rnd.randint(90, 230)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 255, 255, a))
    return img


def glow(size, fn, blur):
    """Draws with fn on a quarter-size layer, blurs it, scales back up (cheap wide glow)."""
    q = max(16, size // 4)
    layer = Image.new("RGBA", (q, q), (0, 0, 0, 0))
    fn(ImageDraw.Draw(layer), q / size)
    return layer.filter(ImageFilter.GaussianBlur(blur * q / size)).resize((size, size), Image.BILINEAR)


def paste_planet(img, pl, cx, cy, r, halo):
    s = img.size[0]
    img.alpha_composite(glow(s, lambda d, k: d.ellipse([(cx - r * 1.25) * k, (cy - r * 1.25) * k, (cx + r * 1.25) * k, (cy + r * 1.25) * k], fill=halo + (150,)), r * 0.25))
    # The render's bbox includes the thin rim: its width is about 2r.
    p = pl.resize((int(r * 2), int(r * 2)), Image.LANCZOS)
    img.alpha_composite(p, (int(cx - r), int(cy - r)))


def orbs(img, a, b, n, col, bend, rad):
    """A stream of glowing orbs from a to b along a gentle arc, each with a comet tail."""
    s = img.size[0]
    dx, dy = b[0] - a[0], b[1] - a[1]
    ln = math.hypot(dx, dy)
    ux, uy = dx / ln, dy / ln
    pts = []
    for i in range(n):
        t = (i + 0.5) / n
        off = math.sin(t * math.pi) * bend
        pts.append((a[0] + dx * t - uy * off, a[1] + dy * t + ux * off, rad * (0.8 + 0.4 * ((i * 7) % 3) / 2)))

    def tail(r, x, y, k):
        tl = r * 7
        return [((x - uy * r) * k, (y + ux * r) * k), ((x + uy * r) * k, (y - ux * r) * k), ((x - ux * tl) * k, (y - uy * tl) * k)]

    def halo(d, k):
        for x, y, r in pts:
            d.polygon(tail(r * 1.3, x, y, k), fill=col + (160,))
            d.ellipse([(x - r * 2.4) * k, (y - r * 2.4) * k, (x + r * 2.4) * k, (y + r * 2.4) * k], fill=col + (220,))

    img.alpha_composite(glow(s, halo, rad * 1.2))
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for x, y, r in pts:
        d.polygon(tail(r * 0.8, x, y, 1.0), fill=col + (150,))
        d.ellipse([x - r * 1.3, y - r * 1.3, x + r * 1.3, y + r * 1.3], fill=col + (255,))
        d.ellipse([x - r * 0.8, y - r * 0.8, x + r * 0.8, y + r * 0.8], fill=(240, 255, 255, 255))
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(max(0.6, rad * 0.12))))


def emblem(size, transparent=False, scale=1.0):
    """Player Earth launching a stream of orbs at an enemy Mars."""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0)) if transparent else space(size)
    c = size / 2
    k = size * scale

    def at(fx, fy):
        return c + (fx - 0.5) * k, c + (fy - 0.5) * k

    ex, ey = at(0.32, 0.68)
    mx, my = at(0.81, 0.20)
    er, mr = 0.25 * k, 0.11 * k
    dx, dy = mx - ex, my - ey
    ln = math.hypot(dx, dy)
    ux, uy = dx / ln, dy / ln
    paste_planet(img, planet("mars_enemy"), mx, my, mr, PINK)
    paste_planet(img, planet("earth_player"), ex, ey, er, CYAN)
    start = (ex + ux * er * 1.08, ey + uy * er * 1.08)
    end = (mx - ux * mr * 1.25, my - uy * mr * 1.25)
    orbs(img, start, end, 5, CYAN, 0.05 * k, 0.016 * k)
    return img


def rounded(img, radius):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, img.size[0] - 1, img.size[1] - 1], radius=radius, fill=255)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    return out


if __name__ == "__main__":
    big = emblem(1024)
    big.convert("RGB").resize((512, 512), Image.LANCZOS).save("store/icon_512.png")  # Play Console icon (no transparency)
    rounded(big.resize((192, 192), Image.LANCZOS), 36).save("assets/icons/icon_192.png")  # legacy launcher icon
    emblem(864, transparent=True, scale=0.66).resize((432, 432), Image.LANCZOS).save("assets/icons/adaptive_fg_432.png")  # safe zone ~66%
    space(432).save("assets/icons/adaptive_bg_432.png")
    emblem(512, transparent=True).resize((256, 256), Image.LANCZOS).save("assets/icons/splash.png")
    rounded(big.resize((128, 128), Image.LANCZOS), 24).save("icon.png")
    print("ok")
