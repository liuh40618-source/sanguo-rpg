#!/usr/bin/env python3
"""Generate scripts/maps.gd (+ optional preview PNGs, + reachability checks).

    python3 tools/gen_maps.py            # writes scripts/maps.gd, runs checks
    python3 tools/gen_maps.py --preview  # also writes tools/preview_<map>.png

The ASCII legend (must match scripts/world.gd):
  .  grass            =  stone path       -  dirt path        "  tall grass (encounters)
  *  grass + flowers  F  brick floor      T  forest tree (solid)  t  lone tree (solid)
  p  peach tree (solid)  W  palisade wall (solid)  #  invisible wall
"""
import json, os, sys, random
from collections import deque

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
DOWN, LEFT, RIGHT, UP = 0, 1, 2, 3
SOLID = set("TtpW#")


def new(w, h, ch="."):
    return [[ch] * w for _ in range(h)]

def rect(g, x0, y0, x1, y1, ch):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if 0 <= y < len(g) and 0 <= x < len(g[0]):
                g[y][x] = ch

def border(g, ch="T", t=2):
    h, w = len(g), len(g[0])
    rect(g, 0, 0, w - 1, t - 1, ch); rect(g, 0, h - t, w - 1, h - 1, ch)
    rect(g, 0, 0, t - 1, h - 1, ch); rect(g, w - t, 0, w - 1, h - 1, ch)

def scatter(g, ch, n, rng, only=(".",), avoid=None):
    h, w = len(g), len(g[0]); tries = 0; placed = 0
    while placed < n and tries < n * 50:
        tries += 1
        x, y = rng.randrange(w), rng.randrange(h)
        if g[y][x] in only and not (avoid and avoid(x, y)):
            g[y][x] = ch; placed += 1

def patch(g, cx, cy, rx, ry, ch, rng, only=(".", "*")):
    for y in range(cy - ry, cy + ry + 1):
        for x in range(cx - rx, cx + rx + 1):
            if not (0 <= y < len(g) and 0 <= x < len(g[0])): continue
            d = ((x - cx) / (rx + 0.5)) ** 2 + ((y - cy) / (ry + 0.5)) ** 2
            if d <= 1.0 and g[y][x] in only and rng.random() < 0.9:
                g[y][x] = ch


# ------------------------------------------------------------------ 桃园村
def build_village():
    rng = random.Random(11)
    W, H = 40, 30
    g = new(W, H)
    border(g, "T", 1)
    # 北门缺口 (13,14)
    g[0][13] = "="; g[0][14] = "="
    # 路（原核心区域坐标保持不变，向东/南扩展）
    rect(g, 13, 1, 14, 14, "=")          # 南北主路
    rect(g, 5, 11, 21, 12, "=")          # 东西主路
    rect(g, 5, 7, 6, 10, "=")            # 到村长宅
    rect(g, 20, 7, 21, 10, "=")          # 到药铺
    rect(g, 13, 14, 24, 14, "=")         # 到民居
    rect(g, 9, 16, 13, 16, "=")          # 到桃园
    # 扩展区：东侧粮道、南侧竹径
    rect(g, 21, 11, 36, 11, "=")
    rect(g, 31, 11, 31, 23, "=")
    rect(g, 13, 14, 14, 27, "=")
    rect(g, 5, 24, 14, 24, "=")
    rect(g, 5, 20, 5, 24, "=")
    # 桃园 (x3..9, y14..18)
    rect(g, 3, 14, 9, 18, "p")
    rect(g, 4, 14, 8, 18, ".")           # 留出完整空地，避免桃树树冠遮住石台
    for x, y in [(3, 15), (3, 16), (3, 17), (9, 15), (9, 16), (9, 17)]:
        g[y][x] = "."                    # 只保留四角桃树，石台区域完全敞开
    for x in range(4, 9):
        g[19][x] = "."                   # 去掉石台正后方的树林，避免下层树冠遮挡
    rect(g, 9, 16, 9, 16, "=")
    rect(g, 4, 15, 8, 17, "F")           # 5x3 石台，结义区域一眼可见
    # 花与树（扩展区加密，避免大地图显得空）
    scatter(g, "*", 48, rng, only=(".",))
    scatter(g, "t", 10, rng, only=(".",),
            avoid=lambda x, y: (11 <= y <= 13 and x >= 21) or (x == 31) or (x == 14 and y >= 14) or (y == 24))
    for (x, y) in [(2, 9), (11, 8), (16, 3), (17, 17), (25, 16), (3, 11), (26, 6), (10, 3),
                   (35, 5), (37, 16), (22, 26), (33, 26), (9, 27), (20, 20)]:
        if g[y][x] in ".*": g[y][x] = "t"
    houses = [
        {"img": "house_l_teal", "tx": 3, "ty": 2, "w": 6, "action": "elder_house"},
        {"img": "house_s_brown", "tx": 19, "ty": 2, "w": 4, "action": "shop"},
        {"img": "house_s_teal", "tx": 22, "ty": 9, "w": 4, "action": "villager_house"},
    ]
    npcs = [
        {"id": "elder", "kind": "elder", "sheet": "character_17_24", "idx": 3, "x": 8, "y": 8, "dir": LEFT},
        {"id": "zhangfei", "kind": "zhangfei", "sheet": "character_1_8", "idx": 7, "x": 17, "y": 9, "dir": LEFT},
        {"id": "guanyu", "kind": "guanyu", "sheet": "character_9_16", "idx": 7, "x": 9, "y": 13, "dir": RIGHT},
        {"id": "shopkeeper", "kind": "shopkeeper", "sheet": "character_25_32", "idx": 0, "x": 18, "y": 8, "dir": RIGHT},
        {"id": "healer", "kind": "healer", "sheet": "character_9_16", "idx": 3, "x": 19, "y": 17, "dir": DOWN},
        {"id": "guard", "kind": "guard", "sheet": "character_9_16", "idx": 0, "x": 15, "y": 2, "dir": LEFT},
        {"id": "vil1", "kind": "villager_1", "sheet": "character_25_32", "idx": 4, "x": 10, "y": 9, "dir": DOWN},
        {"id": "vil2", "kind": "villager_2", "sheet": "character_25_32", "idx": 5, "x": 16, "y": 12, "dir": LEFT},
        {"id": "vil3", "kind": "villager_3", "sheet": "character_17_24", "idx": 1, "x": 23, "y": 16, "dir": LEFT},
        {"id": "vil4", "kind": "villager_4", "sheet": "character_17_24", "idx": 5, "x": 12, "y": 6, "dir": RIGHT},
        {"id": "grain_officer", "kind": "grain_officer", "sheet": "character_25_32", "idx": 2, "x": 29, "y": 14, "dir": DOWN},
    ]
    props = [
        {"img": "altar", "x": 6, "y": 16, "frames": 1, "fw": 48, "fh": 48},
        {"img": "sunnyside_crate", "x": 34, "y": 15, "frames": 1, "fw": 32, "fh": 32},
        {"img": "sunnyside_pot_jar", "x": 34, "y": 19, "frames": 1, "fw": 32, "fh": 32},
    ]
    events = [
        {"type": "warp", "x": 13, "y": 0, "to": "field", "tx": 17, "ty": 24, "dir": UP, "need": "oath", "deny": "gate_deny"},
        {"type": "warp", "x": 14, "y": 0, "to": "field", "tx": 17, "ty": 24, "dir": UP, "need": "oath", "deny": "gate_deny"},
        {"type": "altar", "x": 6, "y": 16},
        {"type": "story", "id": "v_refugee", "x": 8, "y": 23},
        {"type": "story", "id": "v_grain", "x": 35, "y": 21},
    ]
    return {"id": "village", "name": "桃园村", "start": [13, 9], "rows": ["".join(r) for r in g],
            "houses": houses, "npcs": npcs,
            "chests": [
                {"id": "v_c1", "x": 32, "y": 22, "item": "ration", "n": 1, "gold": 20},
                {"id": "v_c2", "x": 8, "y": 26, "item": "wine", "n": 1, "gold": 0},
            ],
            "props": props, "events": events, "enc": [], "enc_rate": 0.0}


# ------------------------------------------------------------------ 黄巾野
def build_field():
    rng = random.Random(23)
    W, H = 52, 40
    g = new(W, H)
    border(g, "T", 2)
    g[39][17] = g[39][18] = g[38][17] = g[38][18] = "-"
    g[0][17] = g[1][17] = "-"
    g[2][16] = g[2][18] = "T"; g[3][16] = g[3][18] = "T"
    # 主路：南入口 -> 山口（南端下移到新边界）
    rect(g, 17, 14, 18, 39, "-")
    rect(g, 17, 6, 18, 14, "-")
    rect(g, 17, 2, 17, 5, "-")
    # 横向岔路
    rect(g, 6, 15, 17, 15, "-")
    rect(g, 17, 10, 29, 10, "-")
    rect(g, 6, 8, 6, 15, "-")
    rect(g, 29, 5, 29, 10, "-")
    # 扩展区岔路：东南山道、西南流民营
    rect(g, 17, 32, 40, 32, "-")
    rect(g, 8, 32, 17, 32, "-")
    rect(g, 40, 20, 40, 32, "-")
    rect(g, 29, 10, 29, 20, "-")
    # 山口两侧的树墙 (y=3..5，只留 x=17)
    for y in range(3, 6):
        for x in range(2, 50):
            if x != 17 and g[y][x] in ".*": g[y][x] = "T"
    # 草丛
    for (cx, cy, rx, ry) in [(8, 19, 4, 3), (27, 19, 4, 3), (10, 11, 3, 2), (26, 7, 4, 2),
                             (22, 14, 2, 1), (12, 21, 2, 1), (38, 28, 4, 3), (12, 35, 4, 3), (30, 36, 3, 2)]:
        patch(g, cx, cy, rx, ry, '"', rng)
    scatter(g, "*", 70, rng)
    scatter(g, "t", 24, rng, avoid=lambda x, y: abs(x - 17) <= 2 or y < 7 or y == 32 or x == 40)
    chests = [
        {"id": "f_c1", "x": 4, "y": 21, "item": "wine", "n": 2, "gold": 0},
        {"id": "f_c2", "x": 31, "y": 8, "item": "ration", "n": 1, "gold": 30},
        {"id": "f_c3", "x": 7, "y": 7, "item": "armor", "n": 1, "gold": 0},
        {"id": "f_c4", "x": 44, "y": 35, "item": "charm", "n": 1, "gold": 80},
        {"id": "f_c5", "x": 10, "y": 35, "item": "wine", "n": 2, "gold": 0},
    ]
    npcs = [
        {"id": "f_s1", "kind": "trainer", "name": "黄巾哨兵", "sheet": "character_9_16", "idx": 4, "x": 13, "y": 15, "dir": RIGHT,
         "trainer": {"team": [["yt_soldier", 4], ["yt_archer", 4]], "sight": 4, "intro": "黄巾哨兵：站住！这里是黄天的地盘！"}},
        {"id": "f_s2", "kind": "trainer", "name": "黄巾哨兵", "sheet": "character_9_16", "idx": 4, "x": 23, "y": 10, "dir": LEFT,
         "trainer": {"team": [["yt_rider", 5], ["yt_mage", 5]], "sight": 4, "intro": "黄巾哨兵：官军的探子？拿下！"}},
        {"id": "f_boss", "kind": "boss1", "name": "程远志", "sheet": "character_17_24", "idx": 7, "x": 17, "y": 3, "dir": DOWN,
         "trainer": {"team": [["yt_soldier", 6], ["boss_cheng", 7]], "sight": 3, "intro": "cheng_intro", "boss": True, "vanish": True}},
        {"id": "f_s3", "kind": "trainer", "name": "黄巾游骑", "sheet": "character_9_16", "idx": 4, "x": 36, "y": 32, "dir": LEFT,
         "trainer": {"team": [["yt_rider", 7], ["yt_archer", 7]], "sight": 4, "intro": "黄巾游骑：这一带的粮道，已经归黄天管了！"}},
    ]
    props = [
        {"img": "bonfire", "x": 15, "y": 22, "frames": 4, "fw": 32, "fh": 32},
        {"img": "bonfire", "x": 20, "y": 8, "frames": 4, "fw": 32, "fh": 32},
        # Sunnyside 矿石装饰（CC0），山道两侧的矿脉露头
        {"img": "sunnyside_ore_blue", "x": 2, "y": 6, "frames": 1, "fw": 32, "fh": 32},
        {"img": "sunnyside_ore_stone", "x": 33, "y": 6, "frames": 1, "fw": 32, "fh": 32},
        {"img": "sunnyside_ore_orange", "x": 2, "y": 11, "frames": 1, "fw": 32, "fh": 32},
        {"img": "sunnyside_ore_blue_small", "x": 33, "y": 13, "frames": 1, "fw": 32, "fh": 32},
        {"img": "sunnyside_ore_stone_small", "x": 2, "y": 16, "frames": 1, "fw": 32, "fh": 32},
        {"img": "sunnyside_ore_orange_small", "x": 33, "y": 20, "frames": 1, "fw": 32, "fh": 32},
        {"img": "bonfire", "x": 40, "y": 30, "frames": 4, "fw": 32, "fh": 32},
        {"img": "sunnyside_ore_blue", "x": 46, "y": 12, "frames": 1, "fw": 32, "fh": 32},
        {"img": "sunnyside_ore_stone_small", "x": 46, "y": 24, "frames": 1, "fw": 32, "fh": 32},
        {"img": "sunnyside_ore_orange", "x": 4, "y": 30, "frames": 1, "fw": 32, "fh": 32},
    ]
    events = [
        {"type": "warp", "x": 17, "y": 39, "to": "village", "tx": 13, "ty": 2, "dir": DOWN},
        {"type": "warp", "x": 18, "y": 39, "to": "village", "tx": 14, "ty": 2, "dir": DOWN},
        {"type": "warp", "x": 17, "y": 0, "to": "camp", "tx": 11, "ty": 18, "dir": UP},
        {"type": "bonfire", "x": 15, "y": 22},
        {"type": "bonfire", "x": 20, "y": 8},
        {"type": "bonfire", "x": 40, "y": 30},
        {"type": "story", "id": "f_refugee", "x": 12, "y": 34},
        {"type": "story", "id": "f_camp_ruin", "x": 34, "y": 34},
    ]
    enc = [["yt_soldier", 3, 5, 40], ["yt_archer", 3, 5, 25], ["yt_rider", 4, 6, 25], ["yt_mage", 4, 6, 10]]
    return {"id": "field", "name": "黄巾野", "start": [17, 22], "rows": ["".join(r) for r in g],
            "houses": [], "npcs": npcs, "chests": chests, "props": props, "events": events,
            "enc": enc, "enc_rate": 0.13}


# ------------------------------------------------------------------ 黄巾大营
def build_camp():
    rng = random.Random(37)
    W, H = 36, 30
    g = new(W, H)
    border(g, "T", 1)
    rect(g, 0, 0, W - 1, 1, "W")
    g[29][11] = g[29][12] = "-"
    # 营门栅栏墙（向东扩展）
    rect(g, 1, 7, 7, 7, "W"); rect(g, 16, 7, 34, 7, "W")
    rect(g, 8, 7, 15, 7, "F")
    # 中央空地
    rect(g, 6, 8, 17, 12, "F")
    rect(g, 11, 2, 12, 29, "-")
    rect(g, 3, 13, 9, 17, ".")
    # 扩展区：东侧校场与辎重道
    rect(g, 12, 24, 28, 24, "-")
    rect(g, 28, 10, 28, 24, "-")
    rect(g, 18, 16, 28, 16, "-")
    for (cx, cy, rx, ry) in [(5, 15, 2, 2), (18, 15, 2, 2), (4, 10, 1, 1), (19, 10, 1, 1),
                             (32, 20, 2, 2), (24, 27, 2, 1)]:
        patch(g, cx, cy, rx, ry, '"', rng)
    rect(g, 11, 8, 12, 12, "-")
    scatter(g, "*", 26, rng)
    for (x, y) in [(2, 9), (21, 9), (2, 17), (21, 17), (33, 9), (33, 17), (33, 25), (18, 26)]:
        g[y][x] = "t"
    houses = [{"img": "house_l_teal", "tx": 9, "ty": 2, "w": 6, "action": "tent"}]
    chests = [
        {"id": "c_c1", "x": 3, "y": 9, "item": "charm", "n": 1, "gold": 0},
        {"id": "c_c2", "x": 20, "y": 9, "item": "axe", "n": 1, "gold": 50},
        {"id": "c_c3", "x": 30, "y": 26, "item": "book", "n": 1, "gold": 0},
    ]
    npcs = [
        {"id": "c_s1", "kind": "trainer", "name": "黄巾亲兵", "sheet": "character_9_16", "idx": 4, "x": 8, "y": 14, "dir": RIGHT,
         "trainer": {"team": [["ghost_soldier", 7], ["ghost_archer", 7]], "sight": 3, "intro": "黄巾亲兵：擅闯大营，格杀勿论！"}},
        {"id": "c_s2", "kind": "trainer", "name": "黄巾亲兵", "sheet": "character_9_16", "idx": 4, "x": 15, "y": 10, "dir": LEFT,
         "trainer": {"team": [["yt_mage", 7], ["ghost_mage", 8]], "sight": 3, "intro": "黄巾亲兵：大贤良师在此，岂容你放肆！"}},
        {"id": "c_boss", "kind": "boss_final", "name": "张角", "sheet": "character_25_32", "idx": 6, "x": 11, "y": 8, "dir": DOWN,
         "trainer": {"team": [["yt_mage", 8], ["boss_zhang", 10]], "sight": 2, "intro": "zhang_intro", "boss": True}},
        {"id": "c_s3", "kind": "trainer", "name": "黄巾辎重兵", "sheet": "character_9_16", "idx": 4, "x": 28, "y": 20, "dir": LEFT,
         "trainer": {"team": [["ghost_soldier", 8], ["yt_mage", 8]], "sight": 3, "intro": "黄巾辎重兵：这些粮都是我们的！"}},
    ]
    props = [
        {"img": "bonfire", "x": 9, "y": 18, "frames": 4, "fw": 32, "fh": 32},
        # Sunnyside 矿石装饰（CC0），黄巾大营边缘的矿石堆
        {"img": "sunnyside_ore_orange", "x": 2, "y": 3, "frames": 1, "fw": 32, "fh": 32},
        {"img": "sunnyside_ore_stone", "x": 21, "y": 3, "frames": 1, "fw": 32, "fh": 32},
        {"img": "sunnyside_ore_blue", "x": 2, "y": 12, "frames": 1, "fw": 32, "fh": 32},
        {"img": "sunnyside_ore_orange_small", "x": 21, "y": 12, "frames": 1, "fw": 32, "fh": 32},
        {"img": "sunnyside_ore_stone", "x": 32, "y": 12, "frames": 1, "fw": 32, "fh": 32},
        {"img": "sunnyside_ore_orange", "x": 24, "y": 22, "frames": 1, "fw": 32, "fh": 32},
        {"img": "bonfire", "x": 26, "y": 18, "frames": 4, "fw": 32, "fh": 32},
        # 章节关门：张角身后的中央空地，打通第一章的出口
        {"img": "chapter_gate", "x": 11, "y": 12, "frames": 1, "fw": 32, "fh": 32},
    ]
    events = [
        {"type": "warp", "x": 11, "y": 29, "to": "field", "tx": 17, "ty": 2, "dir": DOWN},
        {"type": "warp", "x": 12, "y": 29, "to": "field", "tx": 17, "ty": 2, "dir": DOWN},
        {"type": "bonfire", "x": 9, "y": 18},
        {"type": "bonfire", "x": 26, "y": 18},
        {"type": "door", "x": 11, "y": 12, "action": "chapter_gate"},
        {"type": "story", "id": "c_altar", "x": 26, "y": 14},
        {"type": "story", "id": "c_supply", "x": 26, "y": 22},
    ]
    enc = [["yt_soldier", 6, 8, 20], ["yt_rider", 6, 8, 15], ["ghost_soldier", 6, 8, 20],
           ["ghost_archer", 6, 8, 15], ["ghost_mage", 7, 9, 15], ["yt_mage", 6, 8, 15]]
    return {"id": "camp", "name": "黄巾大营", "start": [11, 17], "rows": ["".join(r) for r in g],
            "houses": houses, "npcs": npcs, "chests": chests, "props": props, "events": events,
            "enc": enc, "enc_rate": 0.14}


# ------------------------------------------------------------------ 盟军大营（第二章）
def build_alliance():
    rng = random.Random(41)
    W, H = 40, 30
    g = new(W, H)
    border(g, "T", 1)
    # 南门与南北主路（南端下移到新边界）
    g[29][12] = g[29][13] = "-"
    rect(g, 12, 6, 13, 29, "-")
    rect(g, 6, 10, 20, 10, "-")
    rect(g, 6, 6, 6, 15, "-")
    rect(g, 20, 6, 20, 15, "-")
    # 扩展区：东侧诸侯营
    rect(g, 13, 22, 30, 22, "-")
    rect(g, 30, 10, 30, 22, "-")
    rect(g, 26, 16, 30, 16, "-")
    # 营门栅栏
    rect(g, 1, 7, 10, 7, "W"); rect(g, 15, 7, 38, 7, "W")
    rect(g, 11, 7, 14, 7, "F")
    # 中央校场
    rect(g, 9, 8, 17, 13, "F")
    patch(g, 4, 13, 2, 2, '"', rng)
    patch(g, 22, 12, 2, 2, '"', rng)
    patch(g, 34, 24, 2, 2, '"', rng)
    scatter(g, "*", 22, rng)
    for (x, y) in [(3, 9), (22, 9), (3, 15), (22, 15), (35, 9), (35, 17), (35, 25), (24, 26)]:
        g[y][x] = "t"
    houses = [{"img": "house_l_teal", "tx": 9, "ty": 2, "w": 6, "action": "alliance_tent"}]
    chests = [
        {"id": "a_c1", "x": 3, "y": 11, "item": "charm", "n": 1, "gold": 0},
        {"id": "a_c2", "x": 22, "y": 14, "item": "ration", "n": 2, "gold": 60},
        {"id": "a_c3", "x": 32, "y": 26, "item": "book", "n": 1, "gold": 0},
    ]
    npcs = [
        {"id": "a_s1", "kind": "trainer", "name": "董卓亲兵", "sheet": "character_9_16", "idx": 4, "x": 7, "y": 12, "dir": RIGHT,
         "trainer": {"team": [["allied_archer", 9], ["allied_rider", 9]], "sight": 3, "intro": "董卓亲兵：盟军走狗，纳命来！"}},
        {"id": "a_boss", "kind": "boss_chapter2", "name": "吕布", "sheet": "character_25_32", "idx": 7, "x": 12, "y": 9, "dir": DOWN,
         "trainer": {"team": [["boss_lvbu", 12]], "sight": 2, "intro": "lvbu_intro", "boss": True, "vanish": True, "mode": "romance"}},
        {"id": "a_envoy", "kind": "envoy", "sheet": "character_17_24", "idx": 3, "x": 30, "y": 18, "dir": UP},
    ]
    props = [
        {"img": "bonfire", "x": 9, "y": 15, "frames": 4, "fw": 32, "fh": 32},
        {"img": "bonfire", "x": 30, "y": 14, "frames": 4, "fw": 32, "fh": 32},
    ]
    events = [
        {"type": "warp", "x": 12, "y": 29, "to": "village", "tx": 13, "ty": 2, "dir": DOWN},
        {"type": "warp", "x": 13, "y": 29, "to": "village", "tx": 14, "ty": 2, "dir": DOWN},
        {"type": "bonfire", "x": 9, "y": 15},
        {"type": "bonfire", "x": 30, "y": 14},
        {"type": "story", "id": "a_lords", "x": 28, "y": 16},
    ]
    enc = [["allied_archer", 8, 10, 50], ["allied_rider", 8, 10, 50]]
    return {"id": "alliance", "name": "盟军大营", "start": [12, 15], "rows": ["".join(r) for r in g],
            "houses": houses, "npcs": npcs, "chests": chests, "props": props, "events": events,
            "enc": enc, "enc_rate": 0.10}


# ------------------------------------------------------------------ 检查
def solid_tiles(m):
    s = set()
    for y, row in enumerate(m["rows"]):
        for x, ch in enumerate(row):
            if ch in SOLID: s.add((x, y))
    doors = set()
    for h in m["houses"]:
        for yy in range(h["ty"], h["ty"] + 5):
            for xx in range(h["tx"], h["tx"] + h["w"]):
                s.add((xx, yy))
        for dx in (h["w"] // 2 - 1, h["w"] // 2):
            doors.add((h["tx"] + dx, h["ty"] + 4))
    for p in m["props"]:
        s.add((p["x"], p["y"]))
    for c in m["chests"]:
        s.add((c["x"], c["y"]))
    for n in m["npcs"]:
        if n.get("trainer", {}).get("vanish"):
            continue  # bosses that disappear after defeat do not block reachability
        s.add((n["x"], n["y"]))
    # the altar tile counts as solid too
    for e in m["events"]:
        if e["type"] == "altar": s.add((e["x"], e["y"]))
    return s, doors

def check(m):
    W, H = len(m["rows"][0]), len(m["rows"])
    assert all(len(r) == W for r in m["rows"]), m["id"] + ": ragged rows"
    s, doors = solid_tiles(m)
    warps = {(e["x"], e["y"]) for e in m["events"] if e["type"] == "warp"}
    start = tuple(m["start"]); assert start not in s, m["id"] + ": start blocked"
    seen = {start}; q = deque([start])
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if 0 <= n[0] < W and 0 <= n[1] < H and n not in seen and n not in s:
                seen.add(n); q.append(n)
    def reach_adjacent(p):
        return any((p[0] + dx, p[1] + dy) in seen for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
    problems = []
    for n in m["npcs"]:
        if not reach_adjacent((n["x"], n["y"])): problems.append("npc " + n["id"])
    for c in m["chests"]:
        if not reach_adjacent((c["x"], c["y"])): problems.append("chest " + c["id"])
    for h in m["houses"]:
        for dx in (h["w"] // 2 - 1, h["w"] // 2):
            if (h["tx"] + dx, h["ty"] + 5) not in seen: problems.append("door-front %s" % h["img"])
    for e in m["events"]:
        if e["type"] in ("warp",) and (e["x"], e["y"]) not in seen and not reach_adjacent((e["x"], e["y"])):
            problems.append("warp %s,%s" % (e["x"], e["y"]))
        if e["type"] in ("altar", "bonfire", "story") and not reach_adjacent((e["x"], e["y"])):
            problems.append("event %s @%d,%d" % (e["type"], e["x"], e["y"]))
        if e["type"] == "door" and not reach_adjacent((e["x"], e["y"])):
            problems.append("door @%d,%d" % (e["x"], e["y"]))
        if e["type"] == "story" and not e.get("id"):
            problems.append("story without id")
        if e["type"] == "warp":
            if not (0 <= e["x"] < W and 0 <= e["y"] < H): problems.append("warp out of range")
    # trainers: sight must not start out of range, etc.
    for n in m["npcs"]:
        if "trainer" in n and (n["x"], n["y"]) in warps: problems.append("trainer on warp")
    return problems


def build_all():
    return {"village": build_village(), "field": build_field(), "camp": build_camp(), "alliance": build_alliance()}


def write_gd(maps):
    body = json.dumps(maps, ensure_ascii=False, indent=1)
    out = ("class_name Maps\nextends RefCounted\n"
           "## 由 tools/gen_maps.py 生成，请勿手改（改 gen_maps.py 后重新运行）。\n\n"
           "const ALL := " + body + "\n")
    with open(os.path.join(ROOT, "scripts", "maps.gd"), "w", encoding="utf-8") as f:
        f.write(out)


# ------------------------------------------------------------------ 预览
def preview(maps):
    from PIL import Image
    A = os.path.join(ROOT, "assets")
    def L(p): return Image.open(os.path.join(A, p)).convert("RGBA")
    floors, veg = L("tiles/floors.png"), L("tiles/veg.png")
    def tile(im, c, r): return im.crop((c * 16, r * 16, c * 16 + 16, r * 16 + 16))
    def hsh(x, y): return ((x * 73856093) ^ (y * 19349663)) % 100
    treeimg = {k: L("props/tree_%s.png" % k) for k in ["green", "yellow", "orange", "gold"]}
    smalltree = {k: L("props/tree_small_%s.png" % k) for k in ["green", "yellow", "orange", "gold"]}
    sheets = {}
    def sheet(n):
        if n not in sheets: sheets[n] = L("chars/%s.png" % n)
        return sheets[n]
    for m in maps.values():
        W, H = len(m["rows"][0]), len(m["rows"])
        img = Image.new("RGBA", (W * 16, H * 16), (0, 0, 0, 255))
        sprites = []
        for y, row in enumerate(m["rows"]):
            for x, ch in enumerate(row):
                h = hsh(x, y)
                if ch in ('.', '*', 'T', 't', 'p', '"', '#'):
                    c, r = (2, 10) if h < 70 else (1, 10) if h < 82 else (3, 10) if h < 92 else (1, 11)
                    if ch == '"': c, r = 3, 11
                elif ch == '=': c, r = (7, 10) if h < 70 else (6, 10) if h < 85 else (8, 10)
                elif ch == '-': c, r = (12, 10) if h < 70 else (11, 10) if h < 85 else (13, 10)
                elif ch == 'F': c, r = (16, 1) if h < 60 else (17, 2) if h < 85 else (16, 2)
                elif ch == 'W': c, r = (12, 13), None
                else: c, r = 2, 10
                if ch == 'W':
                    img.alpha_composite(L("tiles/walls.png").crop((12 * 16, 13 * 16, 12 * 16 + 16, 13 * 16 + 16)), (x * 16, y * 16))
                else:
                    img.alpha_composite(tile(floors, c, r), (x * 16, y * 16))
                if ch == '"':
                    img.alpha_composite(tile(veg, 5 if h < 50 else 6, 11), (x * 16, y * 16))
                if ch == '*':
                    fr = [(3, 23), (3, 24), (3, 25), (3, 26)][h % 4]
                    if h % 3 != 0: img.alpha_composite(tile(veg, *fr), (x * 16, y * 16))
                if ch == 'T' and (x + y) % 2 == 0:
                    k = ["green", "green", "green", "yellow"][h % 4]
                    sprites.append((y * 16 + 16, treeimg[k], x * 16 + 8 - 24, y * 16 + 16 - 94))
                if ch == 't':
                    k = ["green", "yellow", "green", "gold"][h % 4]
                    sprites.append((y * 16 + 16, smalltree[k], x * 16 + 8 - 16, y * 16 + 16 - 60))
                if ch == 'p':
                    sprites.append((y * 16 + 16, smalltree["orange"], x * 16 + 8 - 16, y * 16 + 16 - 60))
        for hs in m["houses"]:
            im = L("buildings/%s.png" % hs["img"])
            sprites.append(((hs["ty"] + 5) * 16, im, hs["tx"] * 16 - 8, (hs["ty"] + 5) * 16 - 88))
        for p in m["props"]:
            im = L("props/bonfire.png").crop((0, 0, p["fw"], p["fh"]))
            sprites.append((p["y"] * 16 + 16, im, p["x"] * 16 + 8 - p["fw"] // 2, p["y"] * 16 + 16 - p["fh"] + 4))
        for c in m["chests"]:
            im = L("chars/free_chests.png").crop((0, 0, 18, 32))
            sprites.append((c["y"] * 16 + 16, im, c["x"] * 16 + 8 - 9, c["y"] * 16 + 16 - 32))
        for n in m["npcs"]:
            sh = sheet(n["sheet"]); b = n["idx"] % 4; g_ = n["idx"] // 4
            fr = sh.crop((b * 48 + 16, g_ * 80 + n["dir"] * 20, b * 48 + 32, g_ * 80 + n["dir"] * 20 + 20))
            sprites.append((n["y"] * 16 + 16, fr, n["x"] * 16, n["y"] * 16 - 2))
        sx, sy = m["start"]
        sh = sheet("character_1_8"); fr = sh.crop((16, 0, 32, 20))
        sprites.append((sy * 16 + 16, fr, sx * 16, sy * 16 - 2))
        for (yy, im, px, py) in sorted(sprites, key=lambda s: s[0]):
            img.alpha_composite(im, (px, py)) if px >= 0 and py >= 0 and px + im.width <= img.width and py + im.height <= img.height else _clip(img, im, px, py)
        img = img.resize((W * 32, H * 32), Image.NEAREST)
        outp = os.path.join(ROOT, "tools", "preview_%s.png" % m["id"]); img.save(outp); print("preview", outp)

def _clip(img, im, px, py):
    from PIL import Image
    tmp = Image.new("RGBA", img.size, (0, 0, 0, 0)); tmp.paste(im, (px, py)); img.alpha_composite(tmp)


if __name__ == "__main__":
    maps = build_all()
    bad = False
    for k, m in maps.items():
        pr = check(m)
        print(k, "OK" if not pr else "PROBLEMS: %s" % pr)
        bad = bad or bool(pr)
    write_gd(maps)
    if "--preview" in sys.argv: preview(maps)
    sys.exit(1 if bad else 0)
