class_name Econ
extends RefCounted
## 治政（经营层）：粮草、民心、兵力、农田等级与季节推进。
##
## 设计目标：在保留探索与回合制战斗的前提下，叠一层「经营桃园村」的决策循环。
##   · 每季（默认 90 步）结算一次：按农田等级产出粮草，按民心产出税收。
##   · 粮草不足会掉民心；民心过低有兵变风险（扣兵力）。
##   · 民心、兵力、粮草都会影响出征：兵力决定可战之力，粮草够才能远征。
##
## 所有数值都写进 Game.econ，随存档保存；旧存档缺少字段时用 make() 补齐。

const SEASON_NAMES := ["春", "夏", "秋", "冬"]
const STEPS_PER_SEASON := 90
const MAX_FARMLAND := 5
const MAX_WALL := 3

# 开垦一级农田的花费（金币）
const FARM_COST := [0, 120, 220, 360, 540]
# 每级农田每季产粮
const FARM_YIELD := [0, 18, 32, 50, 72, 98]
# 每级城墙降低的兵变与战损
const WALL_BONUS := [0.0, 0.08, 0.16, 0.24]
# 征兵单价（金币/人）与每级农田的征兵上限
const RECRUIT_COST := 12
const TROOP_CAP := [0, 60, 110, 170, 240, 320]
# 每名士兵每季消耗粮草
const UPKEEP_PER_TROOP := 0.12

# ---------------------------------------------------------------- 粮道
## 粮道：村里往北线前线运粮的车队。走完全程需要 CONVOY_ROUTE 步，
## 每步都有被黄巾劫掠的风险；派兵护送能压低风险，但护送兵也要吃粮。
const CONVOY_ROUTE := 60          # 全程步数（约 2/3 季）
const CONVOY_CARGO := 40          # 每趟运粮量（到站后入仓）
const CONVOY_COST := 15           # 发车时先垫付的粮草（作为路上的口粮）
const CONVOY_ESCORT_COST := 10    # 每名护送兵的征兵开销（金币）
const CONVOY_MAX_ESCORT := 5
const CONVOY_RAID_BASE := 0.16    # 无护送时的每步被劫概率
const CONVOY_ESCORT_CUT := 0.032  # 每名护送兵降低的概率
const CONVOY_RAID_LOSS := 0.35    # 被劫时损失的粮草比例
const CONVOY_GOAL := 2            # 出关军令：需运达的趟数
## 途中剧情节点（进度步数），对应 DB.TEXT 的 convoy_beat_1..3。
const CONVOY_MILESTONES := [12, 30, 48]

# ================================================================ 演义战（虎牢关样板）
const ROMANCE_RALLY_FOOD := 6       # 鼓舞三军：每次消耗粮草
const ROMANCE_TACTIC_FOOD := {
	"fire": 8, "divide": 6, "feint": 5,
	"raid": 10, "defect": 6, "east_wind": 12, "fire_ship": 14, "chain": 10,
}


static func make() -> Dictionary:
	return {
		"season": 0,          # 0..3 -> 春夏秋冬
		"year": 1,
		"steps_in_season": 0,
		"food": 60,
		"morale": 60,         # 0..100
		"troops": 30,
		"farmland": 1,        # 0..MAX_FARMLAND
		"wall": 0,            # 0..MAX_WALL
		"harvests": 0,        # 累计丰收次数，用于成就与提示
		# 粮道：状态 idle(未发车) / moving(途中) / arrived(已入仓待报告)
		"convoy": "idle",
		"convoy_progress": 0, # 0..CONVOY_ROUTE
		"convoy_escort": 0,   # 0..CONVOY_MAX_ESCORT
		"convoy_raids": 0,    # 被劫次数
		"convoy_done": 0,     # 成功运达次数
		"convoy_cargo": 0,    # 本趟剩余粮草（被劫会扣）
		"convoy_beat": 0,     # 本趟已触发的剧情节点数（0..CONVOY_MILESTONES.size()）
	}


## 补齐缺失字段，兼容旧存档。
static func normalize(d: Dictionary) -> Dictionary:
	var base := make()
	if typeof(d) != TYPE_DICTIONARY:
		return base
	for k in base:
		if d.has(k):
			if typeof(base[k]) == TYPE_STRING:
				d[k] = String(d[k])
			else:
				d[k] = int(d[k])
		else:
			d[k] = base[k]
	d["morale"] = clampi(int(d["morale"]), 0, 100)
	d["farmland"] = clampi(int(d["farmland"]), 0, MAX_FARMLAND)
	d["wall"] = clampi(int(d["wall"]), 0, MAX_WALL)
	d["troops"] = maxi(0, int(d["troops"]))
	d["food"] = maxi(0, int(d["food"]))
	# 粮道
	if not String(d["convoy"]) in ["idle", "moving", "arrived"]:
		d["convoy"] = "idle"
	d["convoy_progress"] = clampi(int(d["convoy_progress"]), 0, CONVOY_ROUTE)
	d["convoy_escort"] = clampi(int(d["convoy_escort"]), 0, CONVOY_MAX_ESCORT)
	d["convoy_raids"] = maxi(0, int(d["convoy_raids"]))
	d["convoy_done"] = maxi(0, int(d["convoy_done"]))
	d["convoy_cargo"] = clampi(int(d["convoy_cargo"]), 0, CONVOY_CARGO)
	d["convoy_beat"] = clampi(int(d["convoy_beat"]), 0, CONVOY_MILESTONES.size())
	return d


static func season_name(d: Dictionary) -> String:
	var s: int = clampi(int(d.get("season", 0)), 0, 3)
	return "%d年 %s季" % [int(d.get("year", 1)), SEASON_NAMES[s]]


## 本季预计产粮（扣掉养兵消耗）。
static func food_delta(d: Dictionary) -> int:
	var f: int = int(d.get("farmland", 0))
	var yield_: int = FARM_YIELD[clampi(f, 0, MAX_FARMLAND)]
	var morale_mult: float = 0.6 + float(d.get("morale", 60)) / 100.0 * 0.8
	var up: int = int(round(float(d.get("troops", 0)) * UPKEEP_PER_TROOP))
	return int(round(yield_ * morale_mult)) - up


## 本季预计税收（民心越高越多）。
static func tax_delta(d: Dictionary) -> int:
	var f: int = int(d.get("farmland", 0))
	var morale_mult: float = 0.5 + float(d.get("morale", 60)) / 100.0
	return int(round((8.0 + f * 7.0) * morale_mult))


static func troop_cap(d: Dictionary) -> int:
	var f: int = int(d.get("farmland", 0))
	return TROOP_CAP[clampi(f, 0, MAX_FARMLAND)]


static func can_upgrade_farm(d: Dictionary) -> bool:
	var f: int = int(d.get("farmland", 0))
	return f < MAX_FARMLAND and Game.gold >= FARM_COST[f]


static func farm_cost(d: Dictionary) -> int:
	var f: int = int(d.get("farmland", 0))
	return 0 if f >= MAX_FARMLAND else FARM_COST[f]


## 推进一季：结算产出、消耗、民心波动，返回提示文本列表。
static func advance_season(d: Dictionary) -> Array:
	var lines: Array = []
	var food_gain := food_delta(d)
	var tax := tax_delta(d)
	d["food"] = maxi(0, int(d["food"]) + food_gain)
	Game.gold += tax
	d["season"] = (int(d["season"]) + 1) % 4
	if int(d["season"]) == 0:
		d["year"] = int(d["year"]) + 1
	d["steps_in_season"] = 0

	lines.append("%s 到了。" % season_name(d))
	if food_gain >= 0:
		lines.append("农田收成：粮草 +%d" % food_gain)
	else:
		lines.append("养兵耗粮：粮草 %d" % food_gain)
	lines.append("集市税收：金币 +%d" % tax)

	# 粮草见底 -> 民心下滑
	if int(d["food"]) <= 0:
		d["morale"] = maxi(0, int(d["morale"]) - 12)
		lines.append("粮草告罄，民心动摇（-12）！")
	elif food_gain > 0 and int(d["morale"]) < 80:
		d["morale"] = mini(100, int(d["morale"]) + 4)
		lines.append("仓廪渐实，民心稍安（+4）。")

	# 冬季额外消耗
	if int(d["season"]) == 3:
		d["food"] = maxi(0, int(d["food"]) - 10)
		lines.append("入冬御寒，额外消耗粮草 10。")

	# 兵变判定：民心过低且无城墙保护
	if int(d["morale"]) < 25 and int(d["troops"]) > 0:
		var risk: float = 0.35 * (1.0 - WALL_BONUS[clampi(int(d["wall"]), 0, MAX_WALL)])
		if randf() < risk:
			var lost: int = maxi(1, int(round(float(d["troops"]) * 0.15)))
			d["troops"] = maxi(0, int(d["troops"]) - lost)
			lines.append("军中哗变！逃兵 %d 人。" % lost)

	d["harvests"] = int(d["harvests"]) + (1 if food_gain > 0 else 0)
	return lines


## 累计步数，返回本帧是否跨季。
static func add_steps(d: Dictionary, n: int) -> bool:
	d["steps_in_season"] = int(d.get("steps_in_season", 0)) + n
	if int(d["steps_in_season"]) >= STEPS_PER_SEASON:
		return true
	return false


## 出征前的粮草与兵力检查。
static func can_march(d: Dictionary) -> Dictionary:
	var need_food := 20
	if int(d.get("food", 0)) < need_food:
		return {"ok": false, "why": "粮草不足（需 %d，现有 %d）" % [need_food, int(d.get("food", 0))]}
	if int(d.get("troops", 0)) < 10:
		return {"ok": false, "why": "兵力不足（至少 10 人）"}
	return {"ok": true, "why": ""}


## 战斗结束后结算兵力与民心。
static func settle_battle(d: Dictionary, won: bool) -> Array:
	var lines: Array = []
	var wall_mult: float = 1.0 - WALL_BONUS[clampi(int(d.get("wall", 0)), 0, MAX_WALL)]
	if won:
		var gain: int = int(round(8.0 * (0.6 + float(d.get("morale", 60)) / 100.0)))
		d["morale"] = mini(100, int(d.get("morale", 60)) + gain)
		lines.append("凯旋而归，民心 +%d。" % gain)
	else:
		var lost: int = maxi(2, int(round(float(d.get("troops", 0)) * 0.18 * wall_mult)))
		d["troops"] = maxi(0, int(d["troops"]) - lost)
		d["morale"] = maxi(0, int(d.get("morale", 60)) - 8)
		lines.append("败退：折兵 %d，民心 -8。" % lost)
	return lines


# ================================================================ 粮道
## 当前每步被劫概率（护送越多越低）。
static func raid_risk(d: Dictionary) -> float:
	var esc: int = clampi(int(d.get("convoy_escort", 0)), 0, CONVOY_MAX_ESCORT)
	return maxf(0.02, CONVOY_RAID_BASE - CONVOY_ESCORT_CUT * esc)


## 能否发车。返回 {"ok":bool, "why":String}
static func can_dispatch(d: Dictionary) -> Dictionary:
	if String(d.get("convoy", "idle")) == "moving":
		return {"ok": false, "why": "粮车已在途中"}
	if String(d.get("convoy", "idle")) == "arrived":
		return {"ok": false, "why": "粮车刚回村，先清点入库"}
	if int(d.get("food", 0)) < CONVOY_COST:
		return {"ok": false, "why": "粮草不足（需垫付 %d，现有 %d）" % [CONVOY_COST, int(d.get("food", 0))]}
	return {"ok": true, "why": ""}


## 发车：扣垫付粮草，初始化粮车状态。
static func dispatch(d: Dictionary, escort: int) -> Array:
	var lines: Array = []
	var esc: int = clampi(escort, 0, CONVOY_MAX_ESCORT)
	d["food"] = maxi(0, int(d.get("food", 0)) - CONVOY_COST)
	d["convoy"] = "moving"
	d["convoy_progress"] = 0
	d["convoy_escort"] = esc
	d["convoy_cargo"] = CONVOY_CARGO
	d["convoy_beat"] = 0
	lines.append("粮车已出村，运粮 %d（垫付 %d），护送 %d 人。" % [CONVOY_CARGO, CONVOY_COST, esc])
	if esc == 0:
		lines.append("无人护送，黄巾随时可能下手。")
	return lines


## 每走一步推进粮道。返回事件列表：
##   [] 无事
##   [{"type":"raid","cargo":本次损失,"pct":剩余比例}]
##   [{"type":"arrived","cargo":运达粮草}]
static func advance_convoy(d: Dictionary, steps: int = 1) -> Array:
	if String(d.get("convoy", "idle")) != "moving":
		return []
	var out: Array = []
	for i in steps:
		d["convoy_progress"] = mini(CONVOY_ROUTE, int(d.get("convoy_progress", 0)) + 1)
		# 途中剧情节点：到达指定进度时触发一次。
		var beat: int = int(d.get("convoy_beat", 0))
		if beat < CONVOY_MILESTONES.size() and int(d["convoy_progress"]) >= int(CONVOY_MILESTONES[beat]):
			out.append({"type": "beat", "index": beat})
			d["convoy_beat"] = beat + 1
		# 被劫判定：进度越深越危险（深入黄巾腹地）
		var depth: float = 0.6 + 0.8 * float(d.get("convoy_progress", 0)) / float(CONVOY_ROUTE)
		if randf() < raid_risk(d) * depth:
			var loss: int = maxi(1, int(round(float(d.get("convoy_cargo", 0)) * CONVOY_RAID_LOSS)))
			d["convoy_cargo"] = maxi(0, int(d.get("convoy_cargo", 0)) - loss)
			d["convoy_raids"] = int(d.get("convoy_raids", 0)) + 1
			out.append({"type": "raid", "cargo": loss, "left": int(d["convoy_cargo"])})
			# 被劫会打击民心
			d["morale"] = maxi(0, int(d.get("morale", 60)) - 3)
			if int(d["convoy_cargo"]) <= 0:
				d["convoy"] = "idle"
				d["convoy_escort"] = 0
				d["convoy_progress"] = 0
				out.append({"type": "lost"})
				return out
		if int(d["convoy_progress"]) >= CONVOY_ROUTE:
			var arrived: int = int(d.get("convoy_cargo", 0))
			d["food"] = int(d.get("food", 0)) + arrived
			d["convoy"] = "arrived"
			d["convoy_done"] = int(d.get("convoy_done", 0)) + 1
			out.append({"type": "arrived", "cargo": arrived})
			return out
	return out


## 清点入库：把"arrived"状态收回，护送兵归队。
static func settle_convoy(d: Dictionary) -> Array:
	var lines: Array = []
	if String(d.get("convoy", "idle")) == "arrived":
		lines.append("粮车归队，%d 护送兵回到营中。" % int(d.get("convoy_escort", 0)))
		d["convoy"] = "idle"
		d["convoy_escort"] = 0
		d["convoy_progress"] = 0
		d["convoy_cargo"] = 0
		d["convoy_beat"] = 0
	return lines


## 劫粮战斗的结果结算：胜则夺回部分粮草并加民心，败则粮车被劫一空。
static func settle_raid(d: Dictionary, won: bool) -> Array:
	var lines: Array = []
	if won:
		var back: int = mini(CONVOY_CARGO, int(d.get("convoy_cargo", 0)) + 12)
		d["convoy_cargo"] = back
		d["morale"] = mini(100, int(d.get("morale", 60)) + 5)
		lines.append("击退劫匪，夺回粮草 12，民心 +5。")
	else:
		d["convoy_cargo"] = maxi(0, int(round(float(d.get("convoy_cargo", 0)) * 0.4)))
		d["morale"] = maxi(0, int(d.get("morale", 60)) - 5)
		lines.append("护粮失利，粮草大损，民心 -5。")
		if int(d["convoy_cargo"]) <= 0:
			d["convoy"] = "idle"
			d["convoy_escort"] = 0
			d["convoy_progress"] = 0
			lines.append("粮车被劫掠一空。")
	return lines


## 粮道状态的一行摘要，用于 HUD 与治政面板。
## 是否满足出关军令（运粮达标）。
static func convoy_goal_done(d: Dictionary) -> bool:
	return int(d.get("convoy_done", 0)) >= CONVOY_GOAL


## 关东门开启条件：已进第二章 / 张角未诛 / 运粮不足 / 可开。
static func can_open_gate(d: Dictionary, cleared: bool, chapter2: bool) -> Dictionary:
	if chapter2:
		return {"ok": false, "why": "already"}
	if not cleared:
		return {"ok": false, "why": "locked"}
	if not convoy_goal_done(d):
		return {"ok": false, "why": "partial", "done": int(d.get("convoy_done", 0))}
	return {"ok": true, "why": ""}


## 演义战开场：兵力决定初始士气，粮草决定后继调度是否撑得住。
## 这是「治政 → 战斗」的桥：经营不是开门钥匙，而是直接进战场。
static func romance_start(d: Dictionary) -> Dictionary:
	var troops: int = clampi(int(d.get("troops", 0)), 0, 320)
	var food: int = maxi(0, int(d.get("food", 0)))
	return {
		"morale": clampi(35 + troops / 6, 35, 80),
		"foe_morale": 85,
		"food": food,
		"troops": troops,
	}


## 演义战调度：扣粮草。返回 {"ok":bool, "why":String}
static func spend_supply(d: Dictionary, food: int) -> Dictionary:
	var need: int = maxi(0, food)
	var have: int = maxi(0, int(d.get("food", 0)))
	if have < need:
		return {"ok": false, "why": "粮草不足（需 %d，现有 %d）" % [need, have]}
	d["food"] = have - need
	return {"ok": true, "why": ""}


## 演义战结算：胜则缴粮振民，败则折兵。士气越高战果越好。
static func settle_romance(d: Dictionary, won: bool, morale: int) -> Array:
	var lines: Array = []
	var m: int = clampi(morale, 0, 100)
	if won:
		var grain: int = clampi(m / 4, 5, 30)
		var cheer: int = clampi(m / 10, 5, 15)
		d["food"] = maxi(0, int(d.get("food", 0))) + grain
		d["morale"] = mini(100, int(d.get("morale", 60)) + cheer)
		lines.append("虎牢大捷：缴获粮草 %d，民心 +%d。" % [grain, cheer])
	else:
		var wall_mult: float = 1.0 - WALL_BONUS[clampi(int(d.get("wall", 0)), 0, MAX_WALL)]
		var lost: int = maxi(4, int(round(float(d.get("troops", 0)) * 0.22 * wall_mult)))
		d["troops"] = maxi(0, int(d.get("troops", 0)) - lost)
		d["morale"] = maxi(0, int(d.get("morale", 60)) - 12)
		lines.append("虎牢失利：折兵 %d，民心 -12。" % lost)
	return lines


static func convoy_status(d: Dictionary) -> String:
	var done: int = int(d.get("convoy_done", 0))
	match String(d.get("convoy", "idle")):
		"moving":
			var pct: int = int(round(100.0 * float(d.get("convoy_progress", 0)) / float(CONVOY_ROUTE)))
			return "粮车 %d%%　余粮 %d　护送 %d　风险 %d%%（%d/%d趟）" % [
				pct, int(d.get("convoy_cargo", 0)), int(d.get("convoy_escort", 0)),
				int(round(raid_risk(d) * 100.0)), done, CONVOY_GOAL]
		"arrived":
			return "粮车已归（+%d 粮），待清点（%d/%d趟）" % [int(d.get("convoy_cargo", 0)), done, CONVOY_GOAL]
		_:
			return "粮车待发（已运 %d/%d 趟，需 %d 垫付）" % [done, CONVOY_GOAL, CONVOY_COST]
