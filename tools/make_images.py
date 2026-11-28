"""Draw the app icons, the link-preview image and the promo image into assets/.

Run:  python3 tools/make_images.py
Needs Pillow and the macOS Hiragino fonts. Uses the Gemini line art in art/ (landscape and train).
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets")
ART = os.path.join(ROOT, "art")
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
RULE = (213, 217, 211)
LINE = (31, 122, 92)
NEAR = (201, 138, 18)
STAMP = (192, 57, 47)


def ink_mask(path, threshold=140):
    """Black line art on white -> an L mask where the ink is 255, cropped to the drawing."""
    im = Image.open(path).convert("L")
    m = im.point(lambda v: 255 if v < threshold else 0)
    return m.crop(m.getbbox())


LAND = ink_mask(os.path.join(ART, "gemini_header_original.jpeg"))
TRAIN = ink_mask(os.path.join(ART, "gemini_train_original.jpeg"), 150)


def train_body(lines):
    """Solid silhouette of the train: each column filled between its top and bottom ink."""
    w, h = lines.size
    px = lines.load()
    body = Image.new("L", (w, h), 0)
    bp = body.load()
    for x in range(w):
        ys = [y for y in range(h) if px[x, y]]
        if ys:
            for y in range(ys[0], ys[-1] + 1):
                bp[x, y] = 255
    return body


def paste_ink(canvas, mask, xy, width, colour, alpha=1.0):
    m = mask.resize((width, round(mask.height * width / mask.width)), Image.LANCZOS)
    if alpha < 1:
        m = m.point(lambda v: int(v * alpha))
    canvas.paste(Image.new("RGB", m.size, colour), xy, m)
    return m.size


def paste_train(canvas, xy, width, line_colour, body_colour):
    lines = TRAIN.resize((width, round(TRAIN.height * width / TRAIN.width)), Image.LANCZOS)
    canvas.paste(Image.new("RGB", lines.size, body_colour), xy, train_body(lines.point(lambda v: 255 if v > 100 else 0)))
    canvas.paste(Image.new("RGB", lines.size, line_colour), xy, lines)
    return lines.size


def centered(draw, box, text, fnt, fill):
    x0, y0, x1, y1 = box
    l, t, r, b = draw.textbbox((0, 0), text, font=fnt)
    draw.text((x0 + (x1 - x0 - (r - l)) / 2 - l, y0 + (y1 - y0 - (b - t)) / 2 - t), text, font=fnt, fill=fill)


def stamp(draw, cx, cy, rad, text="正解"):
    draw.ellipse((cx - rad, cy - rad, cx + rad, cy + rad), outline=STAMP, width=max(3, rad // 12))
    draw.ellipse((cx - rad + rad // 6, cy - rad + rad // 6, cx + rad - rad // 6, cy + rad - rad // 6), outline=STAMP, width=max(2, rad // 25))
    centered(draw, (cx - rad, cy - rad, cx + rad, cy + rad), text, font("W8", int(rad * .6)), STAMP)


# ---------- icons: green, a station sign with the hidden name, a train below ----------
def icon(size, with_train=True):
    s = size / 512
    im = Image.new("RGB", (size, size), LINE)
    d = ImageDraw.Draw(im)
    top, bottom = (88, 330) if with_train else (120, 392)
    plate = (int(56 * s), int(top * s), int(456 * s), int(bottom * s))
    d.rounded_rectangle(plate, radius=int(28 * s), fill=SIGN)
    band_h = int((bottom - top) * .19 * s)
    band = (plate[0], plate[3] - band_h, plate[2], plate[3])
    d.rounded_rectangle(band, radius=int(28 * s), fill=LINE)
    d.rectangle((band[0], band[1], band[2], band[1] + int(28 * s)), fill=LINE)
    centered(d, (plate[0], plate[1], plate[2], band[1]), "？？", font("W8", int(140 * s)), INK)
    if with_train:
        paste_train(im, (int(40 * s), int(372 * s)), int(432 * s), SIGN, LINE)
        d.line((int(24 * s), int(470 * s), int(488 * s), int(470 * s)), fill=SIGN, width=max(1, int(8 * s)))
    return im


for size, name in ((512, "icon-512.png"), (192, "icon-192.png"), (180, "apple-touch-icon.png")):
    icon(size).save(os.path.join(OUT, name), optimize=True)
icon(32, with_train=False).save(os.path.join(OUT, "favicon-32.png"), optimize=True)


# ---------- link preview (1200x630) and promo for X (1600x900) ----------
def poster(W, H):
    k = W / 1200
    im = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(im)
    # landscape along the bottom, train on the track
    land_w = W
    lw, lh = LAND.size
    land_h = round(lh * land_w / lw)
    land_y = H - land_h + int(10 * k)
    paste_ink(im, LAND, (0, land_y), land_w, MUTED, .55)
    track_y = land_y + int(land_h * .945)          # the rails sit near the bottom of the drawing
    tw = int(380 * k)
    th = round(TRAIN.height * tw / TRAIN.width)
    paste_train(im, (int(W * .46), track_y - th), tw, LINE, BG)
    # title and tagline
    P = int(70 * k)
    d.text((P, int(54 * k)), "ツギハ？", font=font("W8", int(100 * k)), fill=INK)
    d.text((P + int(4 * k), int(184 * k)), "毎日1駅、首都圏の駅を当てる駅名パズル", font=font("W6", int(34 * k)), fill=MUTED)
    # feature chips
    x, y = P, int(250 * k)
    for t in ("距離と方角がヒント", "駅スタンプを集める", "土日は難読駅"):
        f = font("W6", int(24 * k))
        l, tt, r, b = d.textbbox((0, 0), t, font=f)
        w = r - l + int(32 * k)
        d.rounded_rectangle((x, y, x + w, y + int(46 * k)), radius=int(23 * k), fill=SIGN, outline=RULE, width=max(1, int(2 * k)))
        centered(d, (x, y, x + w, y + int(46 * k)), t, f, INK)
        x += w + int(12 * k)
    # the station sign with the hidden name
    sx0, sy0, sx1, sy1 = int(W - 470 * k), int(56 * k), int(W - 70 * k), int(236 * k)
    d.rounded_rectangle((sx0, sy0, sx1, sy1), radius=int(16 * k), fill=SIGN, outline=RULE, width=max(1, int(2 * k)))
    by = sy1 - int(48 * k)
    d.rounded_rectangle((sx0, by, sx1, sy1), radius=int(16 * k), fill=LINE)
    d.rectangle((sx0, by, sx1, by + int(18 * k)), fill=LINE)
    centered(d, (sx0, sy0, sx1, by), "？？？？", font("W8", int(78 * k)), INK)
    bf = font("W6", int(24 * k))
    d.text((sx0 + int(22 * k), by + int(10 * k)), "← 秋葉原", font=bf, fill=SIGN)
    l, t, r, b = d.textbbox((0, 0), "？？？ →", font=bf)
    d.text((sx1 - int(22 * k) - (r - l), by + int(10 * k)), "？？？ →", font=bf, fill=SIGN)
    stamp(d, sx1 - int(70 * k), sy1 + int(64 * k), int(54 * k))
    return im


poster(1200, 630).save(os.path.join(OUT, "og.png"), optimize=True)
poster(1600, 900).save(os.path.join(ROOT, "告知用_画像.png"), optimize=True)
print("wrote", sorted(os.listdir(OUT)))
