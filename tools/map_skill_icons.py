# -*- coding: utf-8 -*-
"""把 Nikoichu CC0 图标映射到 DB.SKILLS 的每个技能，输出 db.gd 用的 SKILL_ICONS 常量。
规则：优先按技能语义关键词匹配，其次按兵种/技能类型回退。
"""
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKILLS_FILE = os.path.join(ROOT, "scripts", "db.gd")
INDEX_FILE = os.path.join(ROOT, "assets", "nikoichu", "index.json")

# 语义关键词 -> 优先图标 slug 片段（按优先级）
SEMANTIC = {
    "twin_swords": ["broadsword", "curved-sword", "jeweled-sword"],
    "benevolence": ["heart-with-pulse", "heart-with-feather"],
    "inspire": ["wind-flag", "bullhorn", "speaker-horn"],
    "sharp_shot": ["bow-and-arrow", "arrow"],
    "blade_storm": ["curved-sword", "broadsword", "dagger"],
    "king_wrath": ["royal-crown", "jeweled-sword"],
    "green_dragon": ["jeweled-sword", "spear", "broadsword"],
    "awe": ["angry-skull", "spiked-mace"],
    "pass_five": ["spear", "broadsword", "curved-sword"],
    "flood": ["water-symbol", "orb-staff", "crystal-ball"],
    "war_saint": ["jeweled-sword", "broadsword", "war-hammer"],
    "serpent_spear": ["spear", "hooked-staff"],
    "roar": ["bullhorn", "angry-skull"],
    "thunder_charge": ["bolt", "war-hammer", "spear"],
    "peerless": ["royal-crown", "war-hammer", "battle-axe"],
    "yan_roar": ["bullhorn", "angry-skull"],
    "slash": ["short-sword", "broadsword"],
    "frenzy": ["battle-axe", "spiked-mace", "curved-sword"],
    "arrow": ["arrow", "bow-and-arrow"],
    "volley": ["bow-and-arrow", "arrow"],
    "charge": ["spear", "kite-shield"],
    "trample": ["war-hammer", "battle-axe"],
    "yellow_charm": ["scroll-with-marker", "crystal-ball"],
    "thunder_charm": ["bolt", "star-wand"],
    "water_charm": ["water-symbol", "bottle-with-cross"],
    "hex": ["skull-and-crossbones", "angry-skull"],
    "sky_yellow": ["wind-flag", "royal-crown", "star-medal"],
    "struggle": ["dagger", "short-sword"],
    "heaven_dead": ["skull-and-crossbones", "angry-skull"],
    "poison_arrow": ["arrow", "bottle-with-cross"],
    "fire_raid": ["fire-symbol", "campfire"],
    "thunder_slash": ["bolt", "curved-sword"],
}
TYPE_FALLBACK = {
    "步": ["broadsword", "short-sword", "curved-sword", "battle-axe"],
    "骑": ["spear", "jeweled-sword", "war-hammer"],
    "弓": ["bow-and-arrow", "arrow", "dart"],
    "谋": ["crystal-ball", "star-wand", "orb-staff"],
    "无": ["star-wand", "heart", "crown"],
}
KIND_FALLBACK = {
    "heal": ["heart", "potion", "gift-box"],
    "buff": ["up-arrow", "flag", "shield"],
    "debuff": ["down-arrow", "skull"],
    "dmg_poison": ["potion", "skull", "arrow"],
}


def parse_skills() -> list:
    src = open(SKILLS_FILE, encoding="utf-8").read()
    block = re.search(r"const SKILLS := \{(.*?)\n\}", src, re.S).group(1)
    out = []
    for m in re.finditer(r'"([a-z_]+)":\s*\{([^}]*)\}', block):
        sid, body = m.group(1), m.group(2)
        t = re.search(r'"type":\s*"([^"]+)"', body)
        k = re.search(r'"kind":\s*"([^"]+)"', body)
        out.append((sid, t.group(1) if t else "无", k.group(1) if k else "dmg"))
    return out


def main() -> int:
    idx = json.load(open(INDEX_FILE, encoding="utf-8"))["icons"]
    slugs = list(idx.keys())
    skills = parse_skills()

    def pick(keys: list) -> str:
        for key in keys:
            for s in slugs:
                if key in s:
                    return s
        return ""

    mapping = {}
    for sid, typ, kind in skills:
        icon = pick(SEMANTIC.get(sid, []))
        if not icon and kind in KIND_FALLBACK:
            icon = pick(KIND_FALLBACK[kind])
        if not icon:
            icon = pick(TYPE_FALLBACK.get(typ, []))
        if not icon:
            icon = pick(["sword", "arrow", "staff", "ball", "star"])
        mapping[sid] = icon

    lines = ["", "# ---------------------------------------------------------------- 技能图标"]
    lines.append("# 素材：Nikoichu 1-bit Pixel Icons (CC0 1.0) https://nikoichu.itch.io/pixel-icons")
    lines.append("# 由 tools/map_skill_icons.py 自动生成，请勿手动编辑。")
    lines.append("const SKILL_ICONS := {")
    for sid in sorted(mapping):
        lines.append('\t"%s": "%s",' % (sid, mapping[sid]))
    lines.append("}")
    text = "\n".join(lines) + "\n"
    marker = "# ---------------------------------------------------------------- 技能图标"
    src = open(SKILLS_FILE, encoding="utf-8").read()
    if marker in src:
        head = src.split(marker)[0].rstrip() + "\n"
    else:
        head = src.rstrip() + "\n"
    with open(SKILLS_FILE, "w", encoding="utf-8") as f:
        f.write(head + text)
    print("skills:", len(skills), "mapped:", sum(1 for v in mapping.values() if v), "->", SKILLS_FILE)
    for sid, icon in sorted(mapping.items()):
        print("%-18s %s" % (sid, icon or "!! MISSING"))
    return 0 if all(mapping.values()) else 1


if __name__ == "__main__":
    raise SystemExit(main())
