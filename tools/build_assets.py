#!/usr/bin/env python3
"""Copy/compose game assets from the three source packs into res://assets.
Usage: python3 tools/build_assets.py <PixelCrawler_dir> <SuperRetroWorld_dir> <icons_dir>
"""
import sys, os, shutil
from PIL import Image, ImageDraw

PC, SRW, ICONS = sys.argv[1], sys.argv[2], sys.argv[3]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
ENV = os.path.join(PC, "Environment")
def out(*p):
    path = os.path.join(OUT, *p); os.makedirs(os.path.dirname(path), exist_ok=True); return path
def rgba(p): return Image.open(p).convert("RGBA")

# --- tiles
shutil.copy(os.path.join(ENV, "Tilesets", "Floors_Tiles.png"), out("tiles", "floors.png"))
shutil.copy(os.path.join(ENV, "Props", "Static", "Vegetation.png"), out("tiles", "veg.png"))
shutil.copy(os.path.join(ENV, "Structures", "Buildings", "Walls.png"), out("tiles", "walls.png"))

# --- trees (big 48x96 from Size_03, small 32x62 from Size_02)
t3 = rgba(os.path.join(ENV, "Props", "Static", "Trees", "Model_01", "Size_03.png"))
t2 = rgba(os.path.join(ENV, "Props", "Static", "Trees", "Model_01", "Size_02.png"))
for name, (x, y) in {"green": (0, 0), "yellow": (48, 0), "orange": (0, 96), "gold": (48, 96)}.items():
    t3.crop((x, y, x + 48, y + 96)).save(out("props", f"tree_{name}.png"))
for name, (x, y) in {"green": (32, 2), "orange": (32, 66), "yellow": (96, 2), "gold": (96, 66)}.items():
    t2.crop((x, y, x + 32, y + 62)).save(out("props", f"tree_small_{name}.png"))

# --- buildings: roof panel + plaster wall + door => one PNG per house
roofs = rgba(os.path.join(ENV, "Structures", "Buildings", "Roofs.png"))
walls = rgba(os.path.join(ENV, "Structures", "Buildings", "Walls.png"))
bprops = rgba(os.path.join(ENV, "Structures", "Buildings", "Props.png"))
ROOF = {"brown": (32, 160, 64, 48), "teal": (160, 160, 64, 48)}
def crop(im, r): return im.crop((r[0], r[1], r[0] + r[2], r[1] + r[3]))
def make_house(roof_key, wall_x0, tiles_w, name, door=True, window=True):
    roof = crop(roofs, ROOF[roof_key])                      # 64x48
    wall_src = (wall_x0, 176, 96, 64)                       # trim + 3 rows
    seg = crop(walls, wall_src)
    W = tiles_w * 16
    H = 48 + 40
    img = Image.new("RGBA", (W + 16, H + 8), (0, 0, 0, 0))
    ox = 8
    # wall: tile big plaster segments (32px) left to right
    wall_img = Image.new("RGBA", (W, 48), (0, 0, 0, 0))
    big = seg.crop((0, 16, 32, 64))
    x = 0
    while x < W:
        wall_img.alpha_composite(big, (x, 0)); x += 32
    img.alpha_composite(wall_img, (ox, 48 - 8))
    # roof: left cap + repeated middle + right cap (no seams)
    RW = W + 16
    roof_img = Image.new("RGBA", (RW, 48), (0, 0, 0, 0))
    left, right, mid = roof.crop((0, 0, 12, 48)), roof.crop((52, 0, 64, 48)), roof.crop((16, 0, 48, 48))
    roof_img.alpha_composite(left, (0, 0))
    x = 12
    while x < RW - 12:
        piece = mid.crop((0, 0, min(32, RW - 12 - x), 48))
        roof_img.alpha_composite(piece, (x, 0)); x += 32
    roof_img.alpha_composite(right, (RW - 12, 0))
    img.alpha_composite(roof_img, (0, 0))
    # door
    if door:
        d = bprops.crop((101, 29, 123, 64))
        img.alpha_composite(d, (ox + (W // 2) - 11, H - d.height + 8 - 8 + 0))
    img.save(out("buildings", f"{name}.png"))
make_house("brown", 384, 4, "house_s_brown")
make_house("teal", 384, 4, "house_s_teal")
make_house("brown", 384, 6, "house_l_brown")
make_house("teal", 384, 6, "house_l_teal")

# --- characters (SuperRetroWorld): copy sheets
srw = os.path.join(SRW, "sprite")
for n in ["character_1-8", "character_9-16", "character_17-24", "character_25-32", "free_chests", "free_campfire"]:
    shutil.copy(os.path.join(srw, n + ".png"), out("chars", n.replace("-", "_") + ".png"))

# --- mobs (Pixel Crawler idle sheets, 32x32 x 4)
mobs = os.path.join(PC, "Entities", "Mobs")
mob_map = {
    "orc": "Orc Crew/Orc", "orc_rogue": "Orc Crew/Orc - Rogue", "orc_shaman": "Orc Crew/Orc - Shaman",
    "orc_warrior": "Orc Crew/Orc - Warrior", "skel": "Skeleton Crew/Skeleton - Base",
    "skel_mage": "Skeleton Crew/Skeleton - Mage", "skel_rogue": "Skeleton Crew/Skeleton - Rogue",
    "skel_warrior": "Skeleton Crew/Skeleton - Warrior",
}
for k, v in mob_map.items():
    shutil.copy(os.path.join(mobs, v, "Idle", "Idle-Sheet.png"), out("mobs", k + ".png"))

# --- bonfire (campfire/healing spot)
shutil.copy(os.path.join(ENV, "Structures", "Stations", "Bonfire", "Bonfire_01-Sheet.png"), out("props", "bonfire.png"))

# --- oath altar (procedural stone platform, no external license)
altar = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
a = ImageDraw.Draw(altar)
a.ellipse((3, 25, 28, 30), fill=(0, 0, 0, 70))
a.rectangle((5, 21, 26, 27), fill=(88, 90, 102, 255), outline=(35, 36, 44, 255))
a.rectangle((7, 23, 24, 26), fill=(128, 130, 143, 255))
a.rectangle((4, 17, 27, 22), fill=(150, 152, 165, 255), outline=(45, 46, 56, 255))
a.rectangle((6, 18, 25, 20), fill=(185, 187, 198, 255))
a.rectangle((12, 18, 19, 25), fill=(150, 35, 35, 255))
a.rectangle((13, 19, 18, 24), fill=(205, 60, 55, 255))
a.line((13, 22, 18, 22), fill=(255, 180, 120, 255))
for x in (13, 16, 19):
    a.line((x, 6, x, 17), fill=(120, 80, 45, 255))
    a.point((x, 6), fill=(255, 140, 40, 255))
for x, y, alpha in ((14, 4, 140), (17, 3, 110), (20, 5, 90)):
    a.point((x, y), fill=(230, 230, 230, alpha))
altar = altar.resize((48, 48), Image.NEAREST)
altar.save(out("props", "altar.png"))

# --- item icons: shrink 256 -> 32
icon_names = {
    "ale_mug": "food", "crystal_pendant": "amulets", "amethyst": "gems", "battle_axe": "axes",
    "assassin_armor": "armor", "fur_boots": "boots", "grimoire": "books", "golden_gauntlets": "gloves",
    "crossbow": "bows", "jeweled_dagger": "daggers", "spiked_club": "clubs", "flail": "hammers",
}
for n, cat in icon_names.items():
    im = rgba(os.path.join(ICONS, "icons", "256", cat, n + ".png")).resize((32, 32), Image.LANCZOS)
    im.save(out("icons", n + ".png"))
print("assets built ->", os.path.abspath(OUT))
