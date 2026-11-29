"""App Store screenshots (6.9-inch, 1320x2868) from simulator captures in ios/screenshots/raw/.

Each image: a short catchphrase on the game's green, and the screen below it in a rounded frame.
    python3 tools/make_appstore_shots.py
Output: ios/screenshots/appstore_N.png
"""
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "ios", "screenshots", "raw")
OUT = os.path.join(ROOT, "ios", "screenshots")
W, H = 1320, 2868
GREEN, DEEP, CREAM = (31, 122, 92), (20, 86, 64), (251, 251, 248)
BOLD = "/System/Library/Fonts/ヒラギノ角ゴシック W8.ttc"
SEMI = "/System/Library/Fonts/ヒラギノ角ゴシック W6.ttc"

SHOTS = [
    ("1_home", "毎日1駅、", "首都圏の駅を当てよう"),
    ("2_guess", "距離と方角をヒントに", "6回以内で正解へ"),
    ("3_result", "当てた駅は", "スタンプになる"),
    ("4_mini", "ミニゲームで", "もうひと遊び"),
    ("5_book", "スタンプ帳と", "カレンダーで毎日コツコツ"),
    ("6_nandoku", "読めそうで読めない", "難読駅に毎日挑戦"),
]


def rounded(im, r):
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, im.width - 1, im.height - 1), r, fill=255)
    im.putalpha(mask)
    return im


def make(name, line1, line2, n):
    canvas = Image.new("RGB", (W, H), GREEN)
    d = ImageDraw.Draw(canvas)
    # soft diagonal light, like a platform canopy
    for y in range(H):
        t = y / H
        d.line([(0, y), (W, y)], fill=tuple(int(GREEN[i] * (1 - t) + DEEP[i] * t) for i in range(3)))
    f1, f2 = ImageFont.truetype(SEMI, 74), ImageFont.truetype(BOLD, 104)
    d.text((W / 2, 230), line1, font=f1, fill=(225, 240, 232), anchor="mm")
    d.text((W / 2, 370), line2, font=f2, fill=CREAM, anchor="mm")
    # the screen, scaled into a rounded frame with a shadow
    shot = Image.open(os.path.join(RAW, name + ".png")).convert("RGBA")
    sw = 1080
    shot = shot.resize((sw, round(shot.height * sw / shot.width)), Image.LANCZOS)
    shot = rounded(shot, 70)
    x, y = (W - sw) // 2, 520
    shadow = Image.new("RGBA", (sw + 120, shot.height + 120), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle((60, 60, sw + 60, shot.height + 60), 80, fill=(0, 0, 0, 110))
    shadow = shadow.filter(ImageFilter.GaussianBlur(28))
    canvas.paste(shadow, (x - 60, y - 40), shadow)
    frame = Image.new("RGBA", (sw + 24, shot.height + 24), (0, 0, 0, 0))
    ImageDraw.Draw(frame).rounded_rectangle((0, 0, sw + 23, shot.height + 23), 82, fill=(18, 24, 30, 255))
    canvas.paste(frame, (x - 12, y - 12), frame)
    canvas.paste(shot, (x, y), shot)
    path = os.path.join(OUT, f"appstore_{n}.png")
    canvas.save(path)
    return path


if __name__ == "__main__":
    for i, (name, a, b) in enumerate(SHOTS, 1):
        if os.path.exists(os.path.join(RAW, name + ".png")):
            print(make(name, a, b, i))
