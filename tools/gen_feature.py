"""Builds the Play Store feature graphic (1024x500) for Universe Attack.

Needs the planet renders (see tools/gen_icons.py). From the repository root:
    python3 tools/gen_feature.py /tmp/art [font.ttf] [fr|en]
French goes to store/, English to store/en/.
"""
import math
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, "tools")
import gen_icons as gi  # noqa: E402

gi.ART = sys.argv[1] if len(sys.argv) > 1 else "/tmp/art"
font_path = sys.argv[2] if len(sys.argv) > 2 else "/usr/share/fonts/opentype/inter/InterDisplay-Black.otf"
lang = sys.argv[3] if len(sys.argv) > 3 else "fr"
W, H = 1024, 500

bg = gi.space(1024, seed=9)
img = bg.crop((0, 262, 1024, 762)).copy()
# Planets: big player Earth on the left, enemies on the right, orbs flying between.
ex, ey, er = 150, 330, 170
jx, jy, jr = 930, 120, 95
mx, my, mr = 830, 400, 62
gi.paste_planet(img, gi.planet("jupiter_enemy"), jx, jy, jr, (255, 173, 38))
gi.paste_planet(img, gi.planet("mars_enemy"), mx, my, mr, gi.PINK)
gi.paste_planet(img, gi.planet("earth_player"), ex, ey, er, gi.CYAN)
gi.orbs(img, (ex + 150, ey - 80), (mx - 75, my - 20), 7, gi.CYAN, -40, 7)
gi.orbs(img, (jx - 95, jy + 40), (ex + 175, ey - 150), 5, gi.PINK, 30, 6)

# Title with a neon glow, tagline under it.
font = ImageFont.truetype(font_path, 92)
small = ImageFont.truetype(font_path.replace("Black", "SemiBold"), 30)
title = "UNIVERSE ATTACK"
tw = font.getbbox(title)[2]
tx, ty = (W - tw) // 2 + 60, 150
shade = Image.new("RGBA", img.size, (0, 0, 0, 0))
ImageDraw.Draw(shade).rounded_rectangle([tx - 40, ty - 10, tx + tw + 40, ty + 175], radius=60, fill=(4, 6, 16, 150))
img.alpha_composite(shade.filter(ImageFilter.GaussianBlur(28)))
glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
gd = ImageDraw.Draw(glow)
gd.text((tx, ty), title, font=font, fill=(150, 80, 255, 255))
img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(16)))
glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
ImageDraw.Draw(glow).text((tx, ty), title, font=font, fill=gi.CYAN + (255,))
img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(5)))
d = ImageDraw.Draw(img)
d.text((tx, ty), title, font=font, fill=(225, 252, 255, 255))
tag = {"fr": "Conquiers la galaxie, une planète à la fois", "en": "Conquer the galaxy, one planet at a time"}[lang]
gw = small.getbbox(tag)[2]
d.text((tx + (tw - gw) // 2, ty + 118), tag, font=small, fill=(200, 220, 240, 255))
img.convert("RGB").save("store/%sfeature_graphic_1024x500.png" % ("en/" if lang == "en" else ""))
print("ok")
