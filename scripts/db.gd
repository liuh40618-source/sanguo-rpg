class_name DB
extends RefCounted
## 静态数据：武将、敌人、技能、道具、文本。想改数值/剧情，主要改这个文件。

# ---------------------------------------------------------------- 兵种克制
# 步克骑、骑克弓、弓克步。谋/无不克制。
const BEATS := {"步": "骑", "骑": "弓", "弓": "步"}

static func type_mult(att_type: String, def_type: String) -> float:
	if BEATS.get(att_type, "") == def_type:
		return 1.5
	if BEATS.get(def_type, "") == att_type:
		return 0.67
	return 1.0

# ---------------------------------------------------------------- 技能
# kind: dmg 伤害 / dmg_poison 伤害并中毒 / heal 自身回复(amount=比例) / buff 自身属性提升 / debuff 降低对手属性
const SKILLS := {
	"twin_swords": {"name": "双股剑", "type": "步", "power": 40, "acc": 100, "pp": 25, "kind": "dmg"},
	"benevolence": {"name": "仁德", "type": "无", "power": 0, "acc": 100, "pp": 6, "kind": "heal", "amount": 0.4},
	"inspire": {"name": "鼓舞", "type": "无", "power": 0, "acc": 100, "pp": 8, "kind": "buff", "stat": "atk", "amount": 1},
	"sharp_shot": {"name": "神射", "type": "弓", "power": 50, "acc": 95, "pp": 15, "kind": "dmg"},
	"blade_storm": {"name": "剑刃风暴", "type": "步", "power": 70, "acc": 90, "pp": 10, "kind": "dmg"},
	"king_wrath": {"name": "王者之怒", "type": "无", "power": 90, "acc": 90, "pp": 5, "kind": "dmg"},

	"green_dragon": {"name": "青龙斩", "type": "骑", "power": 45, "acc": 100, "pp": 25, "kind": "dmg"},
	"awe": {"name": "威震", "type": "无", "power": 0, "acc": 100, "pp": 10, "kind": "debuff", "stat": "def", "amount": 1},
	"pass_five": {"name": "过关斩将", "type": "骑", "power": 62, "acc": 95, "pp": 12, "kind": "dmg"},
	"flood": {"name": "水淹七军", "type": "谋", "power": 70, "acc": 90, "pp": 8, "kind": "dmg"},
	"war_saint": {"name": "武圣之怒", "type": "骑", "power": 92, "acc": 90, "pp": 5, "kind": "dmg"},

	"serpent_spear": {"name": "丈八蛇矛", "type": "步", "power": 45, "acc": 100, "pp": 25, "kind": "dmg"},
	"roar": {"name": "怒吼", "type": "无", "power": 0, "acc": 100, "pp": 10, "kind": "debuff", "stat": "atk", "amount": 1},
	"thunder_charge": {"name": "长坂雷霆", "type": "步", "power": 62, "acc": 95, "pp": 12, "kind": "dmg"},
	"peerless": {"name": "万夫莫敌", "type": "无", "power": 75, "acc": 90, "pp": 8, "kind": "dmg"},
	"yan_roar": {"name": "燕人咆哮", "type": "步", "power": 92, "acc": 90, "pp": 5, "kind": "dmg"},

	"slash": {"name": "劈砍", "type": "步", "power": 40, "acc": 100, "pp": 25, "kind": "dmg"},
	"frenzy": {"name": "乱舞", "type": "步", "power": 55, "acc": 90, "pp": 15, "kind": "dmg"},
	"arrow": {"name": "放箭", "type": "弓", "power": 40, "acc": 100, "pp": 25, "kind": "dmg"},
	"volley": {"name": "连射", "type": "弓", "power": 55, "acc": 90, "pp": 15, "kind": "dmg"},
	"charge": {"name": "冲撞", "type": "骑", "power": 45, "acc": 100, "pp": 25, "kind": "dmg"},
	"trample": {"name": "践踏", "type": "骑", "power": 60, "acc": 90, "pp": 15, "kind": "dmg"},
	"yellow_charm": {"name": "黄天符", "type": "谋", "power": 45, "acc": 95, "pp": 15, "kind": "dmg"},
	"thunder_charm": {"name": "雷符", "type": "谋", "power": 58, "acc": 95, "pp": 12, "kind": "dmg"},
	"water_charm": {"name": "符水", "type": "无", "power": 0, "acc": 100, "pp": 3, "kind": "heal", "amount": 0.35},
	"hex": {"name": "妖术", "type": "无", "power": 0, "acc": 100, "pp": 8, "kind": "debuff", "stat": "def", "amount": 1},
	"sky_yellow": {"name": "黄天当立", "type": "无", "power": 0, "acc": 100, "pp": 4, "kind": "buff", "stat": "atk", "amount": 1},
	"struggle": {"name": "挣扎", "type": "无", "power": 35, "acc": 100, "pp": 1, "kind": "dmg"},
	"heaven_dead": {"name": "苍天已死", "type": "谋", "power": 85, "acc": 90, "pp": 8, "kind": "dmg"},

	# 第二章：状态异常
	"poison_arrow": {"name": "毒矢", "type": "弓", "power": 34, "acc": 95, "pp": 12, "kind": "dmg_poison"},
	"fire_raid": {"name": "火计", "type": "谋", "power": 44, "acc": 95, "pp": 12, "kind": "dmg_poison"},
	"thunder_slash": {"name": "雷霆斩", "type": "骑", "power": 72, "acc": 90, "pp": 10, "kind": "dmg"},
}

# ---------------------------------------------------------------- 武将（可入队）
# sheet/idx: SuperRetroWorld 角色表文件名与角色序号（0-7）
const HEROES := {
	"liubei": {
		"name": "刘备", "type": "步", "hp": 32, "atk": 8, "def": 7, "spd": 8,
		"g_hp": 5.6, "g_atk": 2.1, "g_def": 1.8, "g_spd": 1.4,
		"sheet": "character_1_8", "idx": 0,
		"learn": {1: ["twin_swords", "benevolence"], 3: ["inspire"], 5: ["sharp_shot"], 8: ["blade_storm"], 9: ["fire_raid"], 11: ["king_wrath"]},
	},
	"guanyu": {
		"name": "关羽", "type": "骑", "hp": 36, "atk": 9, "def": 7, "spd": 9,
		"g_hp": 6.0, "g_atk": 2.3, "g_def": 1.7, "g_spd": 1.5,
		"sheet": "character_9_16", "idx": 7,
		"learn": {1: ["green_dragon", "awe"], 4: ["pass_five"], 7: ["flood"], 10: ["war_saint"], 12: ["thunder_slash"]},
	},
	"zhangfei": {
		"name": "张飞", "type": "步", "hp": 40, "atk": 9, "def": 8, "spd": 6,
		"g_hp": 6.4, "g_atk": 2.2, "g_def": 2.0, "g_spd": 1.1,
		"sheet": "character_1_8", "idx": 7,
		"learn": {1: ["serpent_spear", "roar"], 4: ["thunder_charge"], 7: ["peerless"], 10: ["yan_roar"]},
	},
}

# ---------------------------------------------------------------- 敌人
# mob: assets/mobs/<mob>.png (4 帧 32x32)；scale: 战斗中放大倍数；exp: 基础经验；gold: 基础金币
const ENEMIES := {
	"yt_soldier": {"name": "黄巾贼", "type": "步", "hp": 20, "atk": 7, "def": 6, "spd": 6,
		"g_hp": 4.2, "g_atk": 1.7, "g_def": 1.4, "g_spd": 1.1, "mob": "orc", "scale": 3, "exp": 40, "gold": 6,
		"learn": {1: ["slash"], 5: ["frenzy"]}},
	"yt_archer": {"name": "黄巾弓手", "type": "弓", "hp": 17, "atk": 8, "def": 5, "spd": 8,
		"g_hp": 3.6, "g_atk": 1.9, "g_def": 1.2, "g_spd": 1.3, "mob": "orc_rogue", "scale": 3, "exp": 42, "gold": 7,
		"learn": {1: ["arrow"], 4: ["volley"]}},
	"yt_rider": {"name": "黄巾骑兵", "type": "骑", "hp": 22, "atk": 8, "def": 6, "spd": 9,
		"g_hp": 4.2, "g_atk": 1.8, "g_def": 1.4, "g_spd": 1.4, "mob": "orc_warrior", "scale": 3, "exp": 46, "gold": 8,
		"learn": {1: ["charge"], 5: ["trample"]}},
	"yt_mage": {"name": "黄巾妖道", "type": "谋", "hp": 18, "atk": 8, "def": 5, "spd": 7,
		"g_hp": 3.8, "g_atk": 1.9, "g_def": 1.2, "g_spd": 1.2, "mob": "orc_shaman", "scale": 3, "exp": 50, "gold": 9,
		"learn": {1: ["yellow_charm", "water_charm"], 4: ["hex"], 6: ["thunder_charm"]}},
	"ghost_soldier": {"name": "冤魂卒", "type": "步", "hp": 24, "atk": 8, "def": 8, "spd": 5,
		"g_hp": 4.6, "g_atk": 1.8, "g_def": 1.6, "g_spd": 1.0, "mob": "skel_warrior", "scale": 3, "exp": 52, "gold": 10,
		"learn": {1: ["slash", "frenzy"]}},
	"ghost_archer": {"name": "冤魂射手", "type": "弓", "hp": 20, "atk": 9, "def": 6, "spd": 8,
		"g_hp": 4.0, "g_atk": 2.0, "g_def": 1.3, "g_spd": 1.3, "mob": "skel_rogue", "scale": 3, "exp": 52, "gold": 10,
		"learn": {1: ["arrow", "volley"]}},
	"ghost_mage": {"name": "冤魂术士", "type": "谋", "hp": 20, "atk": 9, "def": 6, "spd": 7,
		"g_hp": 4.0, "g_atk": 2.0, "g_def": 1.3, "g_spd": 1.2, "mob": "skel_mage", "scale": 3, "exp": 56, "gold": 11,
		"learn": {1: ["yellow_charm", "hex"], 5: ["thunder_charm"]}},
	"boss_cheng": {"name": "程远志", "type": "步", "hp": 34, "atk": 10, "def": 8, "spd": 8,
		"g_hp": 6.5, "g_atk": 2.2, "g_def": 1.8, "g_spd": 1.3, "mob": "orc_warrior", "scale": 3.4, "exp": 90, "gold": 60,
		"learn": {1: ["slash", "frenzy", "sky_yellow"], 6: ["trample"]}},
	"boss_zhang": {"name": "张角", "type": "谋", "hp": 38, "atk": 11, "def": 8, "spd": 9,
		"g_hp": 7.0, "g_atk": 2.4, "g_def": 1.8, "g_spd": 1.3, "mob": "skel_mage", "scale": 3.4, "exp": 160, "gold": 200,
		"learn": {1: ["thunder_charm", "water_charm", "hex"], 6: ["sky_yellow"], 8: ["heaven_dead"]}},
	"allied_archer": {"name": "董卓弓手", "type": "弓", "hp": 26, "atk": 10, "def": 7, "spd": 9,
		"g_hp": 4.4, "g_atk": 2.0, "g_def": 1.5, "g_spd": 1.3, "mob": "orc_rogue", "scale": 3, "exp": 80, "gold": 24,
		"learn": {1: ["arrow", "poison_arrow"], 6: ["volley"]}},
	"allied_rider": {"name": "西凉铁骑", "type": "骑", "hp": 30, "atk": 11, "def": 9, "spd": 10,
		"g_hp": 4.8, "g_atk": 2.1, "g_def": 1.7, "g_spd": 1.4, "mob": "orc_warrior", "scale": 3, "exp": 90, "gold": 28,
		"learn": {1: ["charge", "trample"], 7: ["frenzy"]}},
	"boss_lvbu": {"name": "吕布", "type": "骑", "hp": 52, "atk": 14, "def": 11, "spd": 12,
		"g_hp": 8.0, "g_atk": 2.8, "g_def": 2.2, "g_spd": 1.6, "mob": "orc_warrior", "scale": 3.6, "exp": 260, "gold": 400,
		"learn": {1: ["charge", "thunder_slash", "frenzy"], 10: ["sky_yellow"]}},
	"boss_cao": {"name": "曹操", "type": "谋", "hp": 50, "atk": 13, "def": 10, "spd": 11,
		"g_hp": 7.6, "g_atk": 2.6, "g_def": 2.0, "g_spd": 1.5, "mob": "orc_shaman", "scale": 3.6, "exp": 300, "gold": 500,
		"learn": {1: ["yellow_charm", "thunder_charm", "hex"], 10: ["sky_yellow"]}},
}

# ---------------------------------------------------------------- 演义关
# 每关一个军师、一套专属计谋。关系值越高，计谋效果越强（1.0 → 1.5 倍）。
const ROMANCE_TACTICS := {
	"fire": {"name": "火攻", "foe_morale": -18, "ally_morale": 0, "dmg_div": 8, "atk_step": 0, "def_step": 0},
	"divide": {"name": "离间", "foe_morale": -22, "ally_morale": 0, "dmg_div": 0, "atk_step": -2, "def_step": 0},
	"feint": {"name": "疑兵", "foe_morale": -12, "ally_morale": 20, "dmg_div": 0, "atk_step": 0, "def_step": 0},
	"raid": {"name": "夜袭乌巢", "foe_morale": -24, "ally_morale": 0, "dmg_div": 6, "atk_step": 0, "def_step": 0},
	"defect": {"name": "许攸来投", "foe_morale": -18, "ally_morale": 8, "dmg_div": 0, "atk_step": -2, "def_step": 0},
	"east_wind": {"name": "借东风", "foe_morale": -16, "ally_morale": 16, "dmg_div": 0, "atk_step": 0, "def_step": 0},
	"fire_ship": {"name": "火烧连环", "foe_morale": -30, "ally_morale": 0, "dmg_div": 4, "atk_step": 0, "def_step": 0},
	"chain": {"name": "连环计", "foe_morale": -14, "ally_morale": 0, "dmg_div": 0, "atk_step": 0, "def_step": -2},
}

const ROMANCE_STAGES := {
	"hulao": {"name": "虎牢关", "foe": ["boss_lvbu", 12], "advisor": "", "tactics": ["fire", "divide", "feint"],
		"finale": "合围", "finale_text": "romance_siege", "finale_join": 3, "finale_round": 3,
		"hint": "romance_hint", "intro": "romance_intro", "win": "lvbu_win"},
	"guandu": {"name": "官渡", "foe": ["boss_cao", 14], "advisor": "xuyou", "tactics": ["raid", "defect", "fire"],
		"finale": "决战", "finale_text": "romance_guandu_finale", "finale_join": 2, "finale_round": 2,
		"hint": "romance_guandu_hint", "intro": "romance_guandu_intro", "win": "romance_guandu_win"},
	"chibi": {"name": "赤壁", "foe": ["boss_cao", 18], "advisor": "zhuge", "tactics": ["east_wind", "fire_ship", "chain"],
		"finale": "总攻", "finale_text": "romance_chibi_finale", "finale_join": 2, "finale_round": 2,
		"hint": "romance_chibi_hint", "intro": "romance_chibi_intro", "win": "romance_chibi_win"},
}

const ADVISORS := {
	"xuyou": "许攸",
	"zhuge": "诸葛亮",
}

# ---------------------------------------------------------------- 道具
# kind: heal 回复体力 / revive 复活 / pp 恢复技能 / stat 永久提升 / exp 经验
const ITEMS := {
	"wine": {"name": "浊酒", "icon": "ale_mug", "price": 15, "kind": "heal", "value": 30, "desc": "回复30点体力"},
	"charm": {"name": "还魂符", "icon": "crystal_pendant", "price": 90, "kind": "revive", "value": 50, "desc": "复活武将，回复一半体力"},
	"ration": {"name": "兵粮", "icon": "amethyst", "price": 35, "kind": "pp", "value": 0, "desc": "恢复一名武将全部技能次数"},
	"axe": {"name": "铁斧", "icon": "battle_axe", "price": 160, "kind": "stat", "stat": "atk", "value": 2, "desc": "攻击永久+2"},
	"armor": {"name": "皮甲", "icon": "assassin_armor", "price": 140, "kind": "stat", "stat": "def", "value": 2, "desc": "防御永久+2"},
	"boots": {"name": "快靴", "icon": "fur_boots", "price": 140, "kind": "stat", "stat": "spd", "value": 2, "desc": "速度永久+2"},
	"book": {"name": "兵书", "icon": "grimoire", "price": 120, "kind": "exp", "value": 60, "desc": "武将获得60点经验"},
}
const SHOP_STOCK := ["wine", "charm", "ration", "axe", "armor", "boots", "book"]

# ---------------------------------------------------------------- 升级曲线
static func exp_need(level: int) -> int:
	return 24 + int(3.5 * level * level)

# ---------------------------------------------------------------- 构造战斗单位
static func make_unit(def_id: String, level: int, hero: bool) -> Dictionary:
	var d: Dictionary = HEROES[def_id] if hero else ENEMIES[def_id]
	var u := {
		"id": def_id, "name": d["name"], "type": d["type"], "hero": hero,
		"level": level, "exp": 0, "bonus": {"atk": 0, "def": 0, "spd": 0, "hp": 0},
		"skills": [], "stg": {"atk": 0, "def": 0}, "status": {},
	}
	_recalc(u)
	u["hp"] = u["maxhp"]
	# 技能：取 <=level 学到的，最多保留最后 4 个
	var ids: Array = []
	var lvls: Array = d["learn"].keys()
	lvls.sort()
	for l in lvls:
		if int(l) <= level:
			for sid in d["learn"][l]:
				ids.append(sid)
	while ids.size() > 4:
		ids.pop_front()
	for sid in ids:
		u["skills"].append({"id": sid, "pp": SKILLS[sid]["pp"]})
	return u

static func _recalc(u: Dictionary) -> void:
	var d: Dictionary = HEROES[u["id"]] if u["hero"] else ENEMIES[u["id"]]
	var lv: int = u["level"]
	var b: Dictionary = u["bonus"]
	u["maxhp"] = d["hp"] + floori(d["g_hp"] * (lv - 1)) + int(b["hp"])
	u["atk"] = d["atk"] + floori(d["g_atk"] * (lv - 1)) + int(b["atk"])
	u["def"] = d["def"] + floori(d["g_def"] * (lv - 1)) + int(b["def"])
	u["spd"] = d["spd"] + floori(d["g_spd"] * (lv - 1)) + int(b["spd"])

static func recalc(u: Dictionary) -> void:
	_recalc(u)

# 敌人升级经验与金币
static func exp_yield(u: Dictionary, trainer: bool) -> int:
	var d: Dictionary = ENEMIES[u["id"]]
	var v: float = float(d["exp"]) * float(u["level"]) / 5.0
	return int(v * (1.5 if trainer else 1.0))

static func gold_yield(u: Dictionary) -> int:
	var d: Dictionary = ENEMIES[u["id"]]
	return int(d["gold"]) + int(u["level"]) * 2

# ---------------------------------------------------------------- 文本
const TEXT := {
	"intro": [
		"东汉末年，天下大乱。\n黄巾贼四起，百姓流离失所。",
		"涿县桃园村中，\n一位织席贩履的汉室宗亲，听闻了榜文……",
	],
	"elder_1": [
		"村长：玄德来了。黄巾贼就在北面的野地里扎营，\n他们的首领是妖道张角。",
		"村长：官军指望不上，咱们得自己组义兵。\n村里有两位壮士，一个杀猪的，一个推车的。",
		"村长：去找东边肉铺的张翼德，\n还有村口那位红脸大汉吧。",
		"（任务：召集张飞、关羽）",
	],
	"elder_2": ["村长：张翼德和那位红脸壮士，\n你找到了吗？先去召集他们吧。"],
	"elder_3": [
		"村长：二位壮士都愿随你。\n村南桃园（地图左下）里有座石台，正好结义。",
		"村长：从村中主路往南走，进桃园后一直往左，\n就能看到发光的石台。结拜之后，从北门北上讨贼。",
	],
	"elder_4": ["村长：此去北上，务必保重。\n北边野地有草丛，黄巾贼常藏身其中。"],
	"elder_5": [
		"村长：张角已灭，天下暂安……\n玄德，你们才是真英雄。",
		"村长：只是关东又乱了。要出关，得先备足两趟粮。\n去治政里发车吧。",
	],
	"elder_gate_ready": [
		"村长：两趟粮都运到了，好！\n关东门那边这就放行。",
		"村长：门在黄巾大营中央，张角原来站的地方再往南几步。",
	],

	"elder_convoy": [
		"村长：村西的粮道，是前线唯一的补给线。",
		"村长：派人押车走一趟，被劫了也别慌——\n护送的人越多，遇上黄巾的机会越小。",
		"村长：张角虽死，关东门还要验粮。\n运满两趟，才算对得起前线的兵。",
	],

	"zf_need_quest": ["张飞：俺在卖肉，没空闲聊。\n村长不是找你吗？先去看看。"],
	"zf_offer": [
		"张飞：俺姓张名飞，字翼德，在这涿县卖酒屠猪。\n你就是要组义兵的刘玄德？",
		"张飞：黄巾贼祸害百姓，俺早就想砍几个了！\n带上俺吧！",
	],
	"zf_joined": ["张飞：大哥，什么时候出发？\n（张飞已加入队伍）"],
	"zf_after": ["张飞：俺这丈八蛇矛，早就饥渴难耐了！"],

	"gy_need_quest": ["红脸大汉：……\n（他闭目养神，似乎不愿被打扰）"],
	"gy_offer": [
		"红脸大汉：在下关羽，字云长，河东解良人。\n因杀了恶霸，流落至此。",
		"关羽：听说你要组义兵？\n空口无凭，且让关某看看你们的本事！",
	],
	"gy_win": [
		"关羽：好身手！仁义之师，关某愿追随左右！\n（关羽已加入队伍）",
	],
	"gy_lose": ["关羽：还差些火候。\n歇息片刻，再来切磋吧。"],
	"gy_after": ["关羽：大哥，青龙偃月刀，随时待命。"],

	"oath_need": ["桃园中立着一座石台。\n看来结义之前，需要先集齐兄弟。"],
	"oath": [
		"三人在桃园中摆下香案，对天跪拜。",
		"刘备：念刘备、关羽、张飞，虽然异姓，既结为兄弟，\n则同心协力，救困扶危。",
		"关羽、张飞：上报国家，下安黎庶！\n不求同年同月同日生，但愿同年同月同日死！",
		"皇天后土，实鉴此心，背义忘恩，天人共戮！",
		"（桃园结义完成，获得了村民的馈赠：浊酒×3，还魂符×1，兵粮×2，200金）",
		"（北边的村口，现在可以通行了）",
	],
	"oath_done": ["石台上的香火仍在燃烧。\n三位义兄弟的誓言，回荡在桃园中。"],

	"gate_deny": ["守门乡勇：北面全是黄巾贼，\n你们人手不齐，我不能放行。\n（去桃园结义后再来吧）"],
	"gate_ok": ["守门乡勇：义士，保重！"],

	"shop_greet": "药铺掌柜：客官需要些什么？",
	"healer": [
		"军医：我给大家疗伤吧。\n……好了，各位恢复如初！",
	],
	"villager_1": ["村民：北边的野地里，\n深色草丛里藏着黄巾贼，遇到了别慌。"],
	"villager_2": ["村民：兵种有相克：\n步兵克骑兵，骑兵克弓兵，弓兵克步兵。"],
	"villager_3": ["村民：药铺的兵书能让武将大涨经验，\n不过价钱可不便宜。"],
	"villager_4": ["村民：听说野地的山口有个程远志，\n是黄巾的先锋，很凶悍。"],

	"field_sign": ["【黄巾野】\n往北是山口，黄巾大营就在山后。"],
	"camp_sign": ["【黄巾大营】\n帐中便是张角。"],
	"bonfire": ["篝火正旺，大家围坐歇息。\n……体力和技能次数都恢复了！"],

	# ------------------------------------------------------------ 一次性剧情点
	"v_refugee": [
		"流民：我家在城北，田地被黄巾占了，只能逃到桃园来。",
		"流民：听说官军要打黄巾，可没有粮，谁肯卖命啊……",
		"（刘备默默记下了这句话）",
	],
	"v_grain": [
		"粮官：村西这条粮道，通向山后的前线。",
		"粮官：一趟趟运粮看着平常，可前线守不守得住，全靠它。",
		"粮官：想发粮车，去治政里找『粮道』。多派几个护送兵，风险小些。",
	],
	"f_refugee": [
		"流民：前面的山路被黄巾封了，我们不敢再走。",
		"流民：大贤良师说要分田地、有饭吃……可我们连种子都没了。",
		"刘备：乱世之中，最苦的终究是百姓。",
	],
	"f_camp_ruin": [
		"【废弃营寨】",
		"帐幕烧成焦土，地上散落着几袋没来得及运走的粮。",
		"张飞：这些贼寇连自己的粮都护不住，还敢称什么黄天！",
		"（搜出 60 金与 2 份兵粮）",
	],
	"c_altar": [
		"【太平道祭坛】",
		"祭坛上摆着符水与黄巾，墙上画着『苍天已死』四个大字。",
		"关羽：装神弄鬼，蛊惑人心。此等妖术，不破何待？",
	],
	"c_supply": [
		"【黄巾辎重营】",
		"一车车粮草堆在帐外，都是从前线各村搜刮来的。",
		"张飞：把这些粮食夺回来，还给百姓！",
	],
	"a_lords": [
		"【诸侯帐外】",
		"盟军大帐外，各路诸侯三三两两，有人按兵不动，有人高声谈笑。",
		"刘备：诸公皆怀利器，唯独我等只有一腔血气。",
		"关羽：兄长不必妄自菲薄，阵前便见分晓。",
	],
	"grain_officer": [
		"粮官：这批粮是陶谦大人拨的，命我押送前线。",
		"粮官：可黄巾游骑专抢粮车，光靠车夫可不行。",
	],
	"envoy": [
		"诸侯使者：刘玄德，袁盟主有令——谁斩了吕布，谁便是盟军先锋。",
		"刘备：官位事小，国贼事大。",
	],

	# ------------------------------------------------------------ 关东门 / 粮道闭环
	"gate_locked": [
		"【关东门】",
		"张角已败，通往关东的门却仍落着铁锁。",
		"守门老卒：妖道虽死，洛阳又乱了。盟军在关东等粮等得急。",
		"守门老卒：军令在此——张角已诛，还须运粮两趟，前线有了存粮才放诸位出关。",
	],
	"gate_partial": [
		"守门老卒：张角是败了，可粮车只回来 %d 趟，还差 %d 趟。",
		"守门老卒：去治政里发车，走满一趟再回来。",
	],
	"gate_open": [
		"守门老卒：两趟粮草都已入库，张角也诛了。",
		"老卒解开铁锁，推开沉重的门扇。门外的风吹进来，带着尘土与远方战鼓的气味。",
		"刘备：关东诸侯已在酸枣结盟。走吧，兄弟。",
		"张飞：哈哈！正好让俺试试这把蛇矛！",
	],
	"convoy_goal_done": [
		"【粮道告成】",
		"第二趟粮车稳稳入库，仓廪充实，民心大振。",
		"（关东门的军令已经满足，去黄巾大营中央的铁门吧）",
	],
	"convoy_reward": "朝廷闻讯，赏下 300 金。",

	# ------------------------------------------------------------ 粮道剧情线
	## 发车：按护送人数分三档，由粮官与兄弟的反应点出风险。
	"convoy_send_none": [
		"粮官：这批粮绕不过黄巾野。一个护送都不带……",
		"张飞：俺留在村里看家？车夫一个人可对付不了劫匪。",
		"刘备：既然发了车，我们便沿路照看。走吧。",
	],
	"convoy_send_few": [
		"粮官：几位护着车走，小的心里踏实多了。",
		"关羽：人少走得快，只是遇上劫匪得速战速决。",
		"刘备：粮是百姓一粒粒种出来的，丢不得。",
	],
	"convoy_send_many": [
		"粮官：护送如此周全，黄巾贼不敢近前了。",
		"张飞：哈哈，正好一路走一路找黄巾出气！",
		"刘备：稳当些也好。粮到前线，才算不负百姓。",
	],

	## 途中三段：第一趟（初上路，陌生与警惕）
	"convoy_beat_1_first": [
		"【粮道 · 出村】",
		"车夫：刘使君，这条路俺走过三回，从没像今天这么怕。",
		"刘备：怕就对了。黄巾最会挑松懈的时候下手。",
	],
	"convoy_beat_2_first": [
		"【粮道 · 山路】",
		"关羽：前面林子里有马蹄印，还是新的。",
		"张飞：黄巾游骑在探咱们的底！加快脚步！",
		"（粮车转入山道，树影在车板上摇晃）",
	],
	"convoy_beat_3_first": [
		"【粮道 · 前线在望】",
		"远处传来号角声，前线的旗帜隐约可见。",
		"车夫：快到了！再撑一程，弟兄们就有饭吃了！",
		"刘备：看见那面旗，就不觉得累了。",
	],

	## 途中三段：第二趟（熟路，但劫匪学乖了）
	"convoy_beat_1_second": [
		"【粮道 · 再上路】",
		"粮官：上一趟的粮还没入库，这一趟又装好了。",
		"张飞：打仗打的就是粮！多跑几趟俺也不累。",
	],
	"convoy_beat_2_second": [
		"【粮道 · 伏击】",
		"关羽：黄巾学乖了，这回埋伏在坡上。",
		"刘备：粮车先行，我们断后。",
	],
	"convoy_beat_3_second": [
		"【粮道 · 最后一段】",
		"车夫：这批送到，关东门就该放行了？",
		"刘备：两趟粮入仓，军令便算满足了。",
	],

	## 被劫：战斗前后
	"convoy_raid_intro": [
		"路旁草丛里窜出一队黄巾流寇，围住了粮车！",
		"黄巾头目：识相的把粮留下，饶你们一条活路！",
		"张飞：呔！俺正愁没处找你们！",
	],
	"convoy_raid_win": [
		"黄巾头目：好……好汉饶命！",
		"关羽：这批粮是百姓的活命钱，你也敢动？",
		"流寇抱头鼠窜，粮车重新上路。",
	],
	"convoy_raid_lose": [
		"黄巾头目：哈哈哈，粮留下，人滚！",
		"车夫：对不住……俺拼死也没护住……",
		"刘备：粮丢了再想办法，人活着才有机会。",
	],
	"convoy_lost_all": [
		"粮车被劫掠一空，车夫空手逃回村中报信。",
		"村长：唉……这一趟白走了。将士们知道，心里凉啊。",
		"（民心 -3）",
	],

	## 运达与清点
	"convoy_arrive_first": [
		"【前线粮台】",
		"军士：粮到了！弟兄们终于有饭吃了！",
		"军士：多谢刘使君，你们真是雪中送炭！",
	],
	"convoy_arrive_second": [
		"【前线粮台】",
		"军士：又是你们？这已是第二趟了！",
		"刘备：百姓肯饿着肚子支援，这仗才打得下去。",
	],
	"convoy_settle": [
		"粮官：粮草如数入库，账目一笔不差。",
		"粮官：这一趟趟走下来，前线守得住，关东门也快开了。",
	],

	"sentry_win": ["黄巾哨兵：可恶……我们大帅不会放过你们的！"],
	"sentry_after": ["黄巾哨兵：别打了，我再也不当贼了……"],
	"cheng_intro": ["程远志：哪来的毛头小子，也敢闯我黄巾山口？\n让你们尝尝苍天的厉害！"],
	"cheng_win": ["程远志：可恶……大贤良师，救我……"],
	"zhang_intro": [
		"张角：苍天已死，黄天当立！\n岁在甲子，天下大吉！",
		"刘备：妖言惑众，祸乱百姓。\n今日便替天行道！",
		"张角：不自量力……让你们见识太平道的法术！",
	],
	"zhang_win": [
		"张角：这……就是天命吗……",
		"黄巾大营土崩瓦解，百姓们奔走相告。",
	],
	"ending": [
		"张角一败，黄巾之乱渐渐平息。\n涿县的百姓重新点起了炊烟。",
		"刘备、关羽、张飞三兄弟的名字，\n传遍了天下。",
		"这只是乱世的开端。\n后来的故事，还有很长很长……",
	],

	"chapter2_intro": [
		"【第二章 · 讨伐董卓】",
		"黄巾虽平，洛阳却陷入大乱。\n董卓废立天子，焚烧宫室，诸侯联军于酸枣结盟。",
		"刘备率关、张二弟赶赴盟军大营。\n营外西凉铁骑列阵，帐中传来吕布的笑声。",
	],
	"lvbu_intro": [
		"吕布：关东诸侯，也不过如此。\n谁敢与我温侯一战？",
		"关羽：三弟且退，看我斩他！",
		"张飞：呔！三姓家奴，燕人张翼德在此！",
	],
	"lvbu_win": [
		"吕布：我……竟败于桃园三兄弟之手……",
		"董卓大势已去，盟军旗帜重新插上营门。\n乱世第一场大胜，至此落定。",
	],
	# 演义样板战「三英战吕布」：开场、计谋说明、合围高潮。
	"romance_intro": [
		"【虎牢关 · 演义样板】",
		"吕布：关东诸侯，竟无人敢上前一步？",
		"关羽：三弟且退，看我斩他！",
		"张飞：呔！三姓家奴，燕人张翼德在此！",
	],
	"romance_hint": [
		"虎牢关下，十八路诸侯按兵不动。",
		"刘备：二弟三弟，此战不可只凭血气。",
		"粮草足则能鼓舞三军、施展计谋；兵马多则我军士气振。",
		"先削吕布军士气，三兄弟轮流出阵，士气低迷时再合围。",
	],
	"romance_tactic_fire": ["军中火箭齐发，烧得吕布军阵脚大乱。"],
	"romance_tactic_divide": ["刘备遣人入吕布军中，散布董卓猜忌之谣。"],
	"romance_tactic_feint": ["张飞虚张旗帜，关羽绕营擂鼓，疑兵四起。"],
	"romance_siege": [
		"刘备：二弟三弟，一齐上！",
		"关羽、张飞：得令！",
		"三人大战吕布，方天画戟渐渐被两柄刀矛夹住。",
	],
	"chapter2_ending": [
		"【第二章 · 完】",
		"温侯败走，董卓集团土崩瓦解。\n三兄弟的声名，震动天下。",
		"但诸侯各怀心思，真正的大乱，才刚刚开始……",
	],

	# 演义关：官渡
	"romance_guandu_hint": [
		"【演义关 · 官渡】",
		"袁绍大军压境，曹操粮草将尽。\n许攸夜奔曹营，献计袭乌巢。",
		"军师许攸随军：关系越深，计谋越是凌厉。",
		"夜袭乌巢断其粮，许攸来投乱其心。",
	],
	"romance_guandu_intro": [
		"曹操：袁本初拥兵十万，粮草偏在乌巢。",
		"许攸：曹公若听我一计，今夜便可扭转乾坤。",
	],
	"romance_tactic_raid": ["夜袭乌巢，火光映河北岸。"],
	"romance_tactic_defect": ["许攸旧友在袁营，一封书信乱其军心。"],
	"romance_guandu_finale": [
		"许攸：粮道已断，此时不击，更待何时！",
		"曹军全线压上，袁绍大军顷刻崩溃。",
	],
	"romance_guandu_win": [
		"乌巢火起，袁军粮尽自溃。",
		"曹操：此役若非军师，我危矣。",
	],

	# 演义关：赤壁
	"romance_chibi_hint": [
		"【演义关 · 赤壁】",
		"曹公连环战船，东南风起。\n诸葛亮登坛借风，周郎欲火攻。",
		"军师诸葛亮随军：关系越深，风火之计越猛。",
		"先借东风，再锁连环，最后一炬照江红。",
	],
	"romance_chibi_intro": [
		"诸葛亮：欲破连环船，须借东风。",
		"曹操：铁索连舟，任他火攻亦无奈何！",
	],
	"romance_tactic_east_wind": ["诸葛亮披发仗剑，东南风骤起。"],
	"romance_tactic_fire_ship": ["火龙船乘风直入，曹营舟船尽赤。"],
	"romance_tactic_chain": ["庞统献连环计，曹军大船已被铁索锁死。"],
	"romance_chibi_finale": [
		"诸葛亮：东南风起，可以出击！",
		"火船齐发，曹军连环战船化作一片火海。",
	],
	"romance_chibi_win": [
		"赤壁火光十里，曹公败走华容道。",
		"诸葛亮：天时地利，皆助汉室。",
	],
}

# ---------------------------------------------------------------- 技能图标
# 素材：Nikoichu 1-bit Pixel Icons (CC0 1.0) https://nikoichu.itch.io/pixel-icons
# 由 tools/map_skill_icons.py 自动生成，请勿手动编辑。
const SKILL_ICONS := {
	"arrow": "arrow-1-bit-icon",
	"awe": "angry-skull-1-bit-icon",
	"benevolence": "heart-with-pulse-1-bit-icon",
	"blade_storm": "curved-sword-1-bit-icon",
	"charge": "spear-1-bit-icon",
	"fire_raid": "fire-symbol-1-bit-icon",
	"flood": "water-symbol-1-bit-icon",
	"frenzy": "battle-axe-1-bit-icon",
	"green_dragon": "jeweled-sword-1-bit-icon",
	"heaven_dead": "skull-and-crossbones-1-bit-icon",
	"hex": "skull-and-crossbones-1-bit-icon",
	"inspire": "wind-flag-1-bit-icon",
	"king_wrath": "royal-crown-1-bit-icon",
	"pass_five": "spear-1-bit-icon",
	"peerless": "royal-crown-1-bit-icon",
	"poison_arrow": "arrow-1-bit-icon",
	"roar": "bullhorn-1-bit-icon",
	"serpent_spear": "spear-1-bit-icon",
	"sharp_shot": "bow-and-arrow-1-bit-icon",
	"sky_yellow": "wind-flag-1-bit-icon",
	"slash": "short-sword-1-bit-icon",
	"struggle": "dagger-1-bit-icon",
	"thunder_charge": "bolt-1-bit-icon",
	"thunder_charm": "bolt-1-bit-icon",
	"thunder_slash": "bolt-1-bit-icon",
	"trample": "war-hammer-1-bit-icon",
	"twin_swords": "broadsword-1-bit-icon",
	"volley": "bow-and-arrow-1-bit-icon",
	"war_saint": "jeweled-sword-1-bit-icon",
	"water_charm": "water-symbol-1-bit-icon",
	"yan_roar": "bullhorn-1-bit-icon",
	"yellow_charm": "scroll-with-marker-1-bit-icon",
}
