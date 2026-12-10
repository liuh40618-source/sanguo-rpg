# -*- coding: utf-8 -*-
"""生成 Nikoichu 图标总览图，便于人工核查素材质量与映射效果。
输出：shots/nikoichu_sheet.png（按 24 列排布，每格 16x16 放大 2 倍并标注 slug 前若干字）
"""
import json
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ICON_DIR = os.path.join(ROOT, "assets", "nikoichu")
OUT = os.path.join(ROOT, "shots", "nikoichu_sheet.png")
SCALE = 2
CELL = 16 * SCALE
PAD = 4
COLS = 24


def main() -> int:
    slugs = sorted(f[:-4] for f in os.listdir(ICON_DIR) if f.endswith(".png"))
    if not slugs:
        print("no icons")
        return 1
    rows = (len(slugs) + COLS - 1) // COLS
    w = COLS * (CELL + PAD) + PAD
    h = rows * (CELL + PAD) + PAD
    sheet = Image.new("RGBA", (w, h), (24, 26, 36, 255))
    draw = ImageDraw.Draw(sheet)
    for i, slug in enumerate(slugs):
        im = Image.open(os.path.join(ICON_DIR, slug + ".png")).convert("RGBA")
        im = im.resize((CELL, CELL), Image.NEAREST)
        x = PAD + (i % COLS) * (CELL + PAD)
        y = PAD + (i // COLS) * (CELL + PAD)
        sheet.alpha_composite(im, (x, y))
        draw.rectangle([x - 1, y - 1, x + CELL, y + CELL], outline=(70, 78, 100, 255))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    sheet.save(OUT)
    print("icons:", len(slugs), "->", OUT, sheet.size)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
