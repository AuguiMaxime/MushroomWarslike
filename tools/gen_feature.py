"""Builds the Play Store feature graphic (1024x500) from a screenshot and the emblem.

Run from the repository root after tools/store_shots.tscn and tools/gen_icons.py:
    python3 tools/gen_feature.py [font.ttf]
"""
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageEnhance

font_path = sys.argv[1] if len(sys.argv) > 1 else "/usr/share/fonts/opentype/inter/InterDisplay-Bold.otf"
bg = Image.open("store/screenshot_3.png").convert("RGB")
w, h = bg.size
crop_h = int(w * 500 / 1024)
bg = bg.crop((0, (h - crop_h) // 2, w, (h - crop_h) // 2 + crop_h)).resize((1024, 500), Image.LANCZOS)
bg = ImageEnhance.Brightness(bg.filter(ImageFilter.GaussianBlur(3))).enhance(0.55)
img = bg.convert("RGBA")
# Dark band behind the title for readability.
shade = Image.new("RGBA", img.size, (0, 0, 0, 0))
ImageDraw.Draw(shade).rectangle([0, 150, 1024, 350], fill=(5, 7, 15, 170))
img.alpha_composite(shade.filter(ImageFilter.GaussianBlur(30)))
emblem = Image.open("store/icon_512.png").convert("RGBA").resize((200, 200), Image.LANCZOS)
mask = Image.new("L", (200, 200), 0)
ImageDraw.Draw(mask).ellipse([0, 0, 199, 199], fill=255)
img.paste(emblem, (90, 150), mask.filter(ImageFilter.GaussianBlur(6)))
font = ImageFont.truetype(font_path, 96)
small = ImageFont.truetype(font_path, 30)
glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
ImageDraw.Draw(glow).text((320, 170), "GLOWFRONT", font=font, fill=(38, 230, 255, 255))
img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(12)))
d = ImageDraw.Draw(img)
d.text((320, 170), "GLOWFRONT", font=font, fill=(220, 252, 255, 255))
d.text((324, 285), "Allume la forêt à tes couleurs", font=small, fill=(200, 215, 230, 255))
img.convert("RGB").save("store/feature_graphic_1024x500.png")
print("ok")
