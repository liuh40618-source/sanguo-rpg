# -*- coding: utf-8 -*-
"""从 simplepixelart 镜像批量下载 Nikoichu 1-bit Pixel Icons (CC0 1.0)。
原素材：https://nikoichu.itch.io/pixel-icons
镜像站点：https://simplepixelart.com（仅用于取回原作者 CC0 素材的 16x16 原图）
输出：assets/nikoichu/<slug>.png（16x16 RGBA）+ index.json
"""
import json
import os
import re
import subprocess
import sys
import time

BASE = "https://simplepixelart.com"
CDN = "https://touch.ninosaur.com/coloring/files/art-original/%s.png"
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "nikoichu")
COLLS = [
    "nikoichu-rpg-icons", "nikoichu-map-marker-icons", "nikoichu-warfare-icons",
    "nikoichu-tools-and-crafting-icons", "nikoichu-travel-icons",
    "nikoichu-weather-and-nature-icons", "nikoichu-food-and-drink-icons",
    "nikoichu-hats-and-headwear-icons", "nikoichu-media-and-audio-icons",
    "nikoichu-miscellaneous-icons", "nikoichu-emoji-faces-icons",
    "nikoichu-board-game-icons", "nikoichu-sports-icons",
    "nikoichu-alchemy-symbols-icons", "nikoichu-cosmetics-and-bath-icons",
    "nikoichu-arrows-and-media-controls-icons",
]
SLUG_RE = re.compile(r"art-original/([a-z0-9-]+)\.png")


def curl(url: str, binary: bool = False, timeout: int = 25):
    cmd = ["curl", "-sS", "--max-time", str(timeout)]
    if binary:
        cmd.append("-L")
    cmd.append(url)
    r = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if r.returncode != 0:
        return None
    return r.stdout if binary else r.stdout.decode("utf-8", "replace")


def main() -> int:
    os.makedirs(OUT, exist_ok=True)
    cache = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".nikoichu_slugs.json")
    seen = {}
    if os.path.exists(cache):
        with open(cache, encoding="utf-8") as f:
            seen = json.load(f)
        print("slugs from cache:", len(seen), flush=True)
    else:
        for coll in COLLS:
            html = curl("%s/collections/%s" % (BASE, coll)) or ""
            slugs = sorted(set(SLUG_RE.findall(html)))
            print("%-42s %d" % (coll, len(slugs)), flush=True)
            for s in slugs:
                seen[s] = coll
        with open(cache, "w", encoding="utf-8") as f:
            json.dump(seen, f, ensure_ascii=False, indent=2)
    print("total unique:", len(seen), flush=True)

    from PIL import Image
    import io
    from concurrent.futures import ThreadPoolExecutor

    todo = [s for s in sorted(seen) if not os.path.exists(os.path.join(OUT, s + ".png"))]
    print("need download:", len(todo), flush=True)
    lock = __import__("threading").Lock()
    fail = []
    done = [0]

    def one(slug: str) -> None:
        path = os.path.join(OUT, slug + ".png")
        data = curl(CDN % slug, binary=True, timeout=30)
        with lock:
            done[0] += 1
            if done[0] % 50 == 0:
                print("downloaded %d/%d" % (done[0], len(todo)), flush=True)
        if not data:
            fail.append(slug)
            return
        try:
            im = Image.open(io.BytesIO(data))
            if im.size != (16, 16):
                fail.append(slug + ":size=%s" % (im.size,))
                return
            im.convert("RGBA").save(path)
        except Exception as e:
            fail.append(slug + ":" + str(e))

    with ThreadPoolExecutor(max_workers=16) as ex:
        list(ex.map(one, todo))

    ok = sum(1 for s in seen if os.path.exists(os.path.join(OUT, s + ".png")))

    index = {"source": "https://nikoichu.itch.io/pixel-icons",
             "license": "CC0 1.0", "size": "16x16",
             "icons": {s: c for s, c in sorted(seen.items()) if os.path.exists(os.path.join(OUT, s + ".png"))}}
    with open(os.path.join(OUT, "index.json"), "w", encoding="utf-8") as f:
        json.dump(index, f, ensure_ascii=False, indent=2)
    print("OK=%d FAIL=%d" % (ok, len(fail)), flush=True)
    if fail:
        print("failures:", fail[:20], flush=True)
    return 0 if ok > 300 else 1


if __name__ == "__main__":
    sys.exit(main())
