#!/usr/bin/env python3
"""Rough balance simulation of the battle rules in scripts/battle.gd (not used by the game)."""
import re, random, os, statistics
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "scripts", "db.gd"), encoding="utf-8").read()
def grab(name):
    i = src.index("const %s := " % name) + len("const %s := " % name)
    depth = 0
    for j in range(i, len(src)):
        if src[j] == "{": depth += 1
        elif src[j] == "}":
            depth -= 1
            if depth == 0: return eval(src[i:j + 1])
SK, HE, EN = grab("SKILLS"), grab("HEROES"), grab("ENEMIES")
BEATS = {"步": "骑", "骑": "弓", "弓": "步"}
def tm(a, d):
    if BEATS.get(a) == d: return 1.5
    if BEATS.get(d) == a: return 0.67
    return 1.0
def need(l): return 24 + int(3.5 * l * l)
def mk(id_, lv, hero):
    d = (HE if hero else EN)[id_]
    u = dict(id=id_, name=d["name"], type=d["type"], level=lv, exp=0, hero=hero, stg=dict(atk=0, de=0), bonus=0)
    recalc(u); u["hp"] = u["maxhp"]
    ids = []
    for l in sorted(d["learn"]):
        if l <= lv: ids += d["learn"][l]
    ids = ids[-4:]
    u["sk"] = [[s, SK[s]["pp"]] for s in ids]
    return u
def recalc(u):
    d = (HE if u["hero"] else EN)[u["id"]]; lv = u["level"]
    u["maxhp"] = d["hp"] + int(d["g_hp"] * (lv - 1)); u["atk"] = d["atk"] + int(d["g_atk"] * (lv - 1))
    u["def"] = d["def"] + int(d["g_def"] * (lv - 1)); u["spd"] = d["spd"] + int(d["g_spd"] * (lv - 1))
def sm(s): return (2 + s) / 2 if s >= 0 else 2 / (2 - s)
def dmg(a, d, sk):
    A = a["atk"] * sm(a["stg"]["atk"]); D = max(1, d["def"] * sm(d["stg"]["de"]))
    base = (2 * a["level"] / 5 + 2) * sk["power"] * A / D / 30 + 2
    return max(1, int(base * tm(sk["type"], d["type"]) * (1.2 if sk["type"] == a["type"] else 1) * (1.5 if random.random() < .0625 else 1) * random.uniform(.88, 1)))
def act(a, d, entry, log=None):
    sk = SK[entry[0]]
    if entry[0] != "struggle": entry[1] -= 1
    if random.randint(1, 100) > sk["acc"]: return
    if sk["kind"] == "dmg": d["hp"] = max(0, d["hp"] - dmg(a, d, sk))
    elif sk["kind"] == "heal": a["hp"] = min(a["maxhp"], a["hp"] + int(a["maxhp"] * sk["amount"]))
    elif sk["kind"] == "buff": a["stg"]["atk"] = min(3, a["stg"]["atk"] + 1)
    elif sk["kind"] == "debuff":
        k = "atk" if sk["stat"] == "atk" else "de"; d["stg"][k] = max(-3, d["stg"][k] - 1)
def pick(u, foe, smart):
    best, bw = None, -1; ws = []
    for e in u["sk"]:
        if e[1] <= 0: ws.append(0); continue
        sk = SK[e[0]]; w = 0
        if sk["kind"] == "dmg": w = sk["power"] * tm(sk["type"], foe["type"])
        elif sk["kind"] == "heal": w = 90 if u["hp"] / u["maxhp"] < .4 else 0
        elif sk["kind"] == "buff": w = 25 if u["stg"]["atk"] < 1 else 0
        elif sk["kind"] == "debuff": w = 25
        ws.append(w)
    if sum(ws) <= 0: return ["struggle", 1]
    if smart:
        # player policy: strongest effective move, heal when low
        return u["sk"][ws.index(max(ws))]
    r = random.random() * sum(ws)
    for i, w in enumerate(ws):
        r -= w
        if r <= 0 and w > 0: return u["sk"][i]
    return u["sk"][0]
def fight(party, foes, trainer):
    for u in party: u["stg"] = dict(atk=0, de=0)
    pi = next(i for i, u in enumerate(party) if u["hp"] > 0); ei = 0; gold = 0; turns = 0
    while True:
        turns += 1
        if turns > 300: return False, 0
        p, e = party[pi], foes[ei]
        pe, ee = pick(p, e, True), pick(e, p, False)
        order = ["p", "e"] if (p["spd"] > e["spd"] or (p["spd"] == e["spd"] and random.random() < .5)) else ["e", "p"]
        for s in order:
            if party[pi] is not p or foes[ei] is not e or p["hp"] <= 0 or e["hp"] <= 0: continue
            if s == "p": act(p, e, pe)
            else: act(e, p, ee)
            if e["hp"] <= 0:
                amt = int(EN[e["id"]]["exp"] * e["level"] / 5 * (1.5 if trainer else 1)); gold += EN[e["id"]]["gold"] + 2 * e["level"]
                for i, u in enumerate(party):
                    if u["hp"] > 0: grant(u, amt if i == pi else amt // 2 or 1)
                ei += 1
                if ei >= len(foes): return True, gold * (2 if trainer else 1)
                break
            if p["hp"] <= 0:
                alive = [i for i, u in enumerate(party) if u["hp"] > 0]
                if not alive: return False, 0
                pi = alive[0]; break
def grant(u, amt):
    u["exp"] += amt
    while u["exp"] >= need(u["level"]):
        u["exp"] -= need(u["level"]); old = u["maxhp"]; u["level"] += 1; recalc(u); u["hp"] = min(u["maxhp"], u["hp"] + u["maxhp"] - old)
        for sid in HE[u["id"]]["learn"].get(u["level"], []):
            if len(u["sk"]) < 4: u["sk"].append([sid, SK[sid]["pp"]])
            else:
                w = min(range(4), key=lambda i: SK[u["sk"][i][0]]["power"] if SK[u["sk"][i][0]]["kind"] == "dmg" else 30); u["sk"][w] = [sid, SK[sid]["pp"]]
def heal(party):
    for u in party:
        u["hp"] = u["maxhp"]
        for e in u["sk"]: e[1] = SK[e[0]]["pp"]
def run_game(seed, verbose=False):
    random.seed(seed)
    P = [mk("liubei", 3, True)]
    log = {}
    def fights(n, table, trainer=False, rest_every=4):
        wins = 0
        for k in range(n):
            tot = sum(t[3] for t in table); r = random.randint(1, tot)
            for t in table:
                r -= t[3]
                if r <= 0: break
            foe = [mk(t[0], random.randint(t[1], t[2]), False)]
            ok, g = fight(P, foe, False)
            if not ok: return False
            if (k + 1) % rest_every == 0 or min(u["hp"] / u["maxhp"] for u in P) < 0.35: heal(P)
        return True
    # village duel with guanyu (Lv4 hero as enemy) – friendly; assume win
    # fight 2-3 chests-level wilds first
    stage_ok = []
    if not fights(2, [["yt_soldier", 3, 4, 1]]): return "wild0", P
    heal(P)
    lv0 = P[0]["level"]
    P.append(mk("guanyu", max(3, P[0]["level"]), True)); P.append(mk("zhangfei", max(3, P[0]["level"]), True))
    heal(P)
    field = [["yt_soldier", 3, 5, 40], ["yt_archer", 3, 5, 25], ["yt_rider", 4, 6, 25], ["yt_mage", 4, 6, 10]]
    if not fights(8, field): return "field-wild", P
    heal(P)
    ok, _ = fight(P, [mk("yt_soldier", 4, False), mk("yt_archer", 4, False)], True)
    if not ok: return "sentry1", P
    ok, _ = fight(P, [mk("yt_rider", 5, False), mk("yt_mage", 5, False)], True)
    if not ok: return "sentry2", P
    if not fights(4, field): return "field-wild2", P
    heal(P)
    lvl_before_boss = [u["level"] for u in P]
    ok, _ = fight(P, [mk("yt_soldier", 6, False), mk("boss_cheng", 7, False)], True)
    if not ok: return "boss1", P
    heal(P)
    camp = [["yt_soldier", 6, 8, 20], ["yt_rider", 6, 8, 15], ["ghost_soldier", 6, 8, 20], ["ghost_archer", 6, 8, 15], ["ghost_mage", 7, 9, 15], ["yt_mage", 6, 8, 15]]
    if not fights(4, camp): return "camp-wild", P
    heal(P)
    ok, _ = fight(P, [mk("ghost_soldier", 7, False), mk("ghost_archer", 7, False)], True)
    if not ok: return "camp-s1", P
    ok, _ = fight(P, [mk("yt_mage", 7, False), mk("ghost_mage", 8, False)], True)
    if not ok: return "camp-s2", P
    heal(P)
    lv_final = [u["level"] for u in P]
    ok, _ = fight(P, [mk("yt_mage", 8, False), mk("boss_zhang", 10, False)], True)
    if not ok: return "boss_final (levels %s)" % lv_final, P
    return "CLEAR levels=%s boss1_pre=%s" % (lv_final, lvl_before_boss), P
if __name__ == "__main__":
    res = {}
    n = 300
    for s in range(n):
        r, _ = run_game(s)
        key = r.split(" ")[0] if not r.startswith("CLEAR") else "CLEAR"
        res[key] = res.get(key, 0) + 1
    print(res)
    for s in range(3): print(run_game(s)[0])
