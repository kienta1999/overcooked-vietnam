"""Add the sticker outline and write 256 px icons.  Usage: outline_icons.py <raw_dir> <out_dir> [preview.png]"""
import glob
import os
import sys

import numpy as np
from PIL import Image

BIG, SIZE = 512, 256
WHITE_R, DARK_R = 17, 25  # in BIG pixels
DARK = (66, 36, 22)


def dilate(a, r):
    pad = np.pad(a, r)
    out = a.copy()
    h, w = a.shape
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            d = (dx * dx + dy * dy) ** 0.5
            if d > r + 0.5 or d < r - 2.5 and (dx % 3 or dy % 3):
                continue
            k = min(1.0, r + 0.5 - d)
            np.maximum(out, pad[r + dy:r + dy + h, r + dx:r + dx + w] * k, out=out)
    return out


def sticker(path):
    im = Image.open(path).convert("RGBA")
    box = im.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
    im = im.crop(box)
    inner = BIG - 2 * (DARK_R + 3)
    k = inner / max(im.size)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    canvas = Image.new("RGBA", (BIG, BIG))
    canvas.paste(im, ((BIG - im.width) // 2, (BIG - im.height) // 2))
    alpha = np.asarray(canvas.getchannel("A"), dtype=np.float32) / 255
    solid = np.clip(alpha * 12, 0, 1)  # glass counts as solid too
    out = Image.new("RGBA", (BIG, BIG))
    for r, col in ((DARK_R, DARK), (WHITE_R, (255, 252, 244))):
        layer = Image.new("RGBA", (BIG, BIG), col + (0,))
        layer.putalpha(Image.fromarray((dilate(solid, r) * 255).astype(np.uint8)))
        out = Image.alpha_composite(out, layer)
    out = Image.alpha_composite(out, canvas)
    return out.resize((SIZE, SIZE), Image.LANCZOS)


def main():
    raw, dest = sys.argv[1], sys.argv[2]
    os.makedirs(dest, exist_ok=True)
    icons = []
    for path in sorted(glob.glob(os.path.join(raw, "*.png"))):
        icon = sticker(path)
        icon.save(os.path.join(dest, os.path.basename(path)), optimize=True)
        icons.append(icon)
    if len(sys.argv) > 3:
        cols = 8
        rows = (len(icons) + cols - 1) // cols
        small = 48
        sheet = Image.new("RGBA", (cols * 200, rows * 200 + 2 * (small + 10) * 3), (110, 84, 66, 255))
        for i, ic in enumerate(icons):
            sheet.alpha_composite(ic.resize((192, 192), Image.LANCZOS), ((i % cols) * 200 + 4, (i // cols) * 200 + 4))
        for band, bg in enumerate(((244, 232, 208, 255), (50, 40, 36, 255))):
            y0 = rows * 200 + band * (small + 10) * 3
            sheet.paste(bg, (0, y0, cols * 200, y0 + (small + 10) * 3))
            for i, ic in enumerate(icons):
                sheet.alpha_composite(ic.resize((small, small), Image.LANCZOS), (8 + (i % 28) * 56, y0 + 6 + (i // 28) * 58))
        sheet.save(sys.argv[3])
    print("icons:", len(icons))


if __name__ == "__main__":
    main()
