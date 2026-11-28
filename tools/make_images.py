"""Draw the app icons and the link-preview image into assets/.

Run:  python3 tools/make_images.py
Needs Pillow and the macOS Hiragino fonts.
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets")
os.makedirs(OUT, exist_ok=True)

FONT_DIR = "/System/Library/Fonts"
def font(weight, size):
    for w in (weight, "W6", "W5", "W4"):
        path = os.path.join(FONT_DIR, f"ヒラギノ角ゴシック {w}.ttc")
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    raise SystemExit("Hiragino font not found")

# colours from the page's light theme
BG = (238, 240, 236)
SIGN = (251, 251, 248)
INK = (27, 35, 44)
MUTED = (93, 104, 115)
LINE = (31, 122, 92)
STAMP = (192, 57, 47)


def centered(draw, box, text, fnt, fill):
    x0, y0, x1, y1 = box
    l, t, r, b = draw.textbbox((0, 0), text, font=fnt)
    draw.text((x0 + (x1 - x0 - (r - l)) / 2 - l, y0 + (y1 - y0 - (b - t)) / 2 - t), text, font=fnt, fill=fill)


def icon(size):
    """A station name sign: white plate, green line band, a question mark for the hidden name."""
    s = size / 512
    im = Image.new("RGB", (size, size), LINE)
    d = ImageDraw.Draw(im)
    plate = (int(56 * s), int(120 * s), int(456 * s), int(392 * s))
    d.rounded_rectangle(plate, radius=int(28 * s), fill=SIGN)
    band = (plate[0], int(300 * s), plate[2], int(352 * s))
    d.rectangle(band, fill=LINE)
    centered(d, (plate[0], plate[1], plate[2], band[1]), "？？", font("W8", int(150 * s)), INK)
    d.polygon([(int(84 * s), int(326 * s)), (int(108 * s), int(312 * s)), (int(108 * s), int(340 * s))], fill=SIGN)
    d.polygon([(int(428 * s), int(326 * s)), (int(404 * s), int(312 * s)), (int(404 * s), int(340 * s))], fill=SIGN)
    return im


for size, name in ((512, "icon-512.png"), (192, "icon-192.png"), (180, "apple-touch-icon.png"), (32, "favicon-32.png")):
    icon(size).save(os.path.join(OUT, name), optimize=True)

# 1200x630 link preview
W, H = 1200, 630
im = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(im)
d.text((80, 70), "ツギハ？", font=font("W8", 64), fill=INK)
d.text((80, 156), "毎日1駅、首都圏の駅を当てる駅名パズル", font=font("W6", 34), fill=MUTED)
plate = (80, 250, 1120, 520)
d.rounded_rectangle(plate, radius=18, fill=SIGN, outline=(213, 217, 211), width=2)
centered(d, (plate[0], plate[1] + 10, plate[2], plate[1] + 150), "？？？？", font("W8", 104), INK)
centered(d, (plate[0], plate[1] + 150, plate[2], plate[1] + 195), "4文字の駅・6回以内に当てよう", font("W4", 28), MUTED)
band = (plate[0], 455, plate[2], 520)
d.rounded_rectangle(band, radius=18, fill=LINE)
d.rectangle((band[0], band[1], band[2], band[1] + 20), fill=LINE)
bf = font("W6", 32)
d.text((band[0] + 34, band[1] + 14), "← 秋葉原", font=bf, fill=(255, 255, 255))
l, t, r, b = d.textbbox((0, 0), "？？？ →", font=bf)
d.text((band[2] - 34 - (r - l), band[1] + 14), "？？？ →", font=bf, fill=(255, 255, 255))
# a stamp in the corner
cx, cy, rad = 1040, 170, 74
d.ellipse((cx - rad, cy - rad, cx + rad, cy + rad), outline=STAMP, width=6)
d.ellipse((cx - rad + 12, cy - rad + 12, cx + rad - 12, cy + rad - 12), outline=STAMP, width=3)
centered(d, (cx - rad, cy - rad, cx + rad, cy + rad), "正解", font("W8", 44), STAMP)
im.save(os.path.join(OUT, "og.png"), optimize=True)
print("wrote", sorted(os.listdir(OUT)))
