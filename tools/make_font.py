#!/usr/bin/env python3
"""Subset Noto Sans CJK SC (SIL OFL) to only the characters used by the game scripts.
Usage: python3 tools/make_font.py [path/to/NotoSansCJK-Medium.ttc]
"""
import sys, os, glob
from fontTools.ttLib import TTCollection
from fontTools import subset

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
src = sys.argv[1] if len(sys.argv) > 1 else "/usr/share/fonts/opentype/noto/NotoSansCJK-Medium.ttc"
chars = set(chr(c) for c in range(32, 127))
# 扫描范围要覆盖 tools/：验证脚本与截图脚本里的提示文案也会显示到屏幕上，
# 只扫 scripts/ 会漏字（如"货"字只在 econ_verify.gd 里出现）。
for pat in ("scripts/*.gd", "tools/*.gd", "scenes/*.tscn"):
    for p in glob.glob(os.path.join(ROOT, pat)):
        chars |= set(open(p, encoding="utf-8").read())
chars -= set("\n\r\t")
ttc = TTCollection(src)
font = None
for f in ttc.fonts:
    name = f["name"].getDebugName(1) or ""
    if "SC" in name or "YaHei" in name or "SimHei" in name:
        font = f; break
if font is None:
    # 兜底：取集合里的第一个字体（Windows 的 msyh.ttc 等不带 SC 字样）
    font = ttc.fonts[0] if ttc.fonts else None
assert font is not None, "no usable face in " + src
opts = subset.Options(); opts.layout_features = ["*"]; opts.notdef_outline = True
sub = subset.Subsetter(opts); sub.populate(text="".join(sorted(chars))); sub.subset(font)
out = os.path.join(ROOT, "assets", "fonts", "game.otf")
os.makedirs(os.path.dirname(out), exist_ok=True)
font.save(out)
cmap = font.getBestCmap()
missing = [c for c in chars if ord(c) not in cmap]
print("glyphs:", len(cmap), "size KB:", os.path.getsize(out) // 1024, "missing:", "".join(missing))
