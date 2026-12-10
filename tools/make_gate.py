#!/usr/bin/env python3
"""生成章节关门素材（32x32，像素风，底边对齐）。
用法：python tools/make_gate.py
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "assets", "props", "chapter_gate.png")

W = H = 32
img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(img)

# 门洞阴影
d.rectangle([5, 10, 26, 31], fill=(18, 10, 12, 255))
# 两侧门柱（暗红砖）
d.rectangle([2, 8, 6, 31], fill=(112, 38, 34, 255))
d.rectangle([25, 8, 29, 31], fill=(112, 38, 34, 255))
d.rectangle([3, 8, 4, 31], fill=(150, 54, 44, 255))
d.rectangle([27, 8, 28, 31], fill=(150, 54, 44, 255))
# 门楣
d.rectangle([1, 3, 30, 9], fill=(86, 26, 28, 255))
d.rectangle([2, 4, 29, 6], fill=(168, 62, 48, 255))
d.rectangle([2, 7, 29, 8], fill=(58, 18, 20, 255))
# 门扇
d.rectangle([7, 10, 15, 31], fill=(126, 44, 38, 255))
d.rectangle([16, 10, 24, 31], fill=(108, 34, 32, 255))
d.rectangle([7, 10, 7, 31], fill=(162, 64, 50, 255))
d.rectangle([24, 10, 24, 31], fill=(78, 24, 24, 255))
# 中缝
d.rectangle([15, 10, 16, 31], fill=(24, 10, 12, 255))
# 门钉
for y in (13, 19, 25):
    for x in (10, 13, 18, 21):
        d.rectangle([x, y, x + 1, y + 1], fill=(228, 182, 74, 255))
# 门环
d.ellipse([12, 19, 14, 22], outline=(232, 194, 92, 255))
d.ellipse([18, 19, 20, 22], outline=(232, 194, 92, 255))
# 门额横匾
d.rectangle([9, 1, 22, 4], fill=(38, 22, 16, 255))
d.rectangle([10, 2, 21, 3], fill=(218, 172, 70, 255))
for x in (11, 14, 17, 20):
    d.rectangle([x, 2, x, 3], fill=(96, 52, 18, 255))
# 门槛
d.rectangle([1, 30, 30, 31], fill=(64, 48, 40, 255))

img.save(OUT)
print("gate:", OUT, img.size)
