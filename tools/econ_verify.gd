extends Node
## 治政（经营层）验证：数值、季节推进、存档兼容、界面构建。

var failed: bool = false


func _ready() -> void:
	await _verify()
	_finish()


func _verify() -> void:
	Game.new_game()

	# 1) 初始状态完整
	var e: Dictionary = Game.econ
	for k in ["season", "year", "steps_in_season", "food", "morale", "troops", "farmland", "wall", "harvests"]:
		if not e.has(k):
			_fail("econ 缺少字段: " + k)
	_ok("ECON_INIT food=%d morale=%d troops=%d farm=%d" % [
		int(e["food"]), int(e["morale"]), int(e["troops"]), int(e["farmland"])])

	# 2) 旧存档兼容：空字典应被补齐为默认值
	var norm: Dictionary = Econ.normalize({})
	if int(norm["farmland"]) < 1 or int(norm["morale"]) <= 0:
		_fail("normalize 未补齐默认值")
	_ok("ECON_NORMALIZE 旧存档补齐 OK")

	# 3) 农田升级提升产粮
	var before: int = Econ.food_delta(e)
	e["farmland"] = 4
	var after: int = Econ.food_delta(e)
	if after <= before:
		_fail("农田升级未提升产粮: %d -> %d" % [before, after])
	_ok("ECON_FARM 产粮 %d -> %d" % [before, after])

	# 4) 民心影响产出
	e["morale"] = 100
	var high: int = Econ.food_delta(e)
	e["morale"] = 10
	var low: int = Econ.food_delta(e)
	if high <= low:
		_fail("民心未影响产粮: 高%d 低%d" % [high, low])
	_ok("ECON_MORALE 高民心 %d > 低民心 %d" % [high, low])

	# 5) 征兵上限随农田提升
	e["farmland"] = 1
	var cap1: int = Econ.troop_cap(e)
	e["farmland"] = 4
	var cap4: int = Econ.troop_cap(e)
	if cap4 <= cap1:
		_fail("农田未提升征兵上限")
	_ok("ECON_CAP Lv1=%d Lv4=%d" % [cap1, cap4])

	# 6) 季节推进：四季循环 + 年份递增
	Game.econ = Econ.make()
	var s0: int = int(Game.econ["season"])
	var y0: int = int(Game.econ["year"])
	for i in 4:
		Econ.advance_season(Game.econ)
	if int(Game.econ["season"]) != s0:
		_fail("四季未循环回起点")
	if int(Game.econ["year"]) != y0 + 1:
		_fail("年份未递增: %d -> %d" % [y0, int(Game.econ["year"])])
	_ok("ECON_SEASON 四季循环 OK，年份 %d -> %d" % [y0, int(Game.econ["year"])])

	# 7) 产出真的进入金币与粮草
	Game.gold = 0
	Game.econ = Econ.make()
	Game.econ["farmland"] = 3
	Game.econ["morale"] = 80
	var gold_before: int = Game.gold
	var food_before: int = int(Game.econ["food"])
	Econ.advance_season(Game.econ)
	if Game.gold <= gold_before:
		_fail("季节结算未增加金币")
	if int(Game.econ["food"]) == food_before and Econ.food_delta(Game.econ) != 0:
		_fail("季节结算未改变粮草")
	_ok("ECON_YIELD 金 %d->%d 粮 %d->%d" % [
		gold_before, Game.gold, food_before, int(Game.econ["food"])])

	# 8) 步数累计触发跨季
	Game.econ = Econ.make()
	var crossed := false
	for i in Econ.STEPS_PER_SEASON + 2:
		if Econ.add_steps(Game.econ, 1):
			crossed = true
			break
	if not crossed:
		_fail("步数累计未触发跨季")
	_ok("ECON_STEPS 每 %d 步跨季 OK" % Econ.STEPS_PER_SEASON)

	# 9) 粮草耗尽会掉民心
	Game.econ = Econ.make()
	Game.econ["food"] = 0
	Game.econ["troops"] = 300
	Game.econ["farmland"] = 0
	Game.econ["morale"] = 60
	Econ.advance_season(Game.econ)
	if int(Game.econ["morale"]) >= 60:
		_fail("粮草耗尽未掉民心")
	_ok("ECON_HUNGER 断粮掉民心 OK（%d）" % int(Game.econ["morale"]))

	# 10) 出征门槛
	Game.econ = Econ.make()
	Game.econ["food"] = 0
	if Econ.can_march(Game.econ)["ok"]:
		_fail("粮草为 0 仍可出征")
	Game.econ["food"] = 100
	Game.econ["troops"] = 2
	if Econ.can_march(Game.econ)["ok"]:
		_fail("兵力不足仍可出征")
	Game.econ["troops"] = 50
	if not Econ.can_march(Game.econ)["ok"]:
		_fail("粮草兵力充足却无法出征")
	_ok("ECON_MARCH 出征门槛 OK")

	# 11) 战斗结算：胜加民心，败扣兵力
	Game.econ = Econ.make()
	var m0: int = int(Game.econ["morale"])
	Econ.settle_battle(Game.econ, true)
	if int(Game.econ["morale"]) <= m0:
		_fail("战胜未提升民心")
	Game.econ = Econ.make()
	var t0: int = int(Game.econ["troops"])
	Econ.settle_battle(Game.econ, false)
	if int(Game.econ["troops"]) >= t0:
		_fail("战败未损耗兵力")
	_ok("ECON_BATTLE 胜加民心 / 败折兵 OK")

	# 12) 存档往返：econ 完整保留
	Game.econ = Econ.make()
	Game.econ["food"] = 77
	Game.econ["morale"] = 42
	Game.econ["farmland"] = 3
	Game.econ["wall"] = 2
	Game.econ["season"] = 2
	Game.save_game()
	Game.econ = {}
	Game.load_game()
	if int(Game.econ["food"]) != 77 or int(Game.econ["morale"]) != 42:
		_fail("存档往返后 econ 数值丢失")
	if int(Game.econ["farmland"]) != 3 or int(Game.econ["wall"]) != 2:
		_fail("存档往返后建筑等级丢失")
	_ok("ECON_SAVE 存档往返 OK 粮=%d 民心=%d 农田=%d 城墙=%d" % [
		int(Game.econ["food"]), int(Game.econ["morale"]),
		int(Game.econ["farmland"]), int(Game.econ["wall"])])

	# 13) 季节名可读
	var nm: String = Econ.season_name(Game.econ)
	if nm == "" or not nm.contains("年"):
		_fail("季节名异常: " + nm)
	_ok("ECON_NAME " + nm)

	# 14) 治政面板可构建（不崩溃）
	var ui := UI.new()
	get_tree().root.add_child.call_deferred(ui)
	await get_tree().process_frame
	await get_tree().process_frame
	Game.ui = ui
	if ui.root == null:
		_fail("UI 未初始化")
	_ok("ECON_UI 界面构建 OK")

	await _verify_convoy()


# ------------------------------------------------------------ 粮道
func _verify_convoy() -> void:
	# 15) 初始粮道状态
	Game.econ = Econ.make()
	var e: Dictionary = Game.econ
	if String(e.get("convoy", "")) != "idle":
		_fail("粮道初始状态应为 idle，实际 " + String(e.get("convoy", "")))
	for k in ["convoy", "convoy_progress", "convoy_escort", "convoy_raids", "convoy_done", "convoy_cargo"]:
		if not e.has(k):
			_fail("econ 缺少粮道字段: " + k)
	_ok("CONVOY_INIT 状态=%s 全程=%d 步 运量=%d" % [
		String(e["convoy"]), Econ.CONVOY_ROUTE, Econ.CONVOY_CARGO])

	# 16) 旧存档补齐粮道字段
	var norm: Dictionary = Econ.normalize({"food": 50, "troops": 20})
	if String(norm.get("convoy", "")) != "idle" or int(norm.get("convoy_progress", -1)) != 0:
		_fail("旧存档未补齐粮道字段")
	_ok("CONVOY_NORMALIZE 旧存档补齐粮道 OK")

	# 17) 护送降低被劫概率
	var r0: float = Econ.raid_risk({"convoy_escort": 0})
	var r5: float = Econ.raid_risk({"convoy_escort": Econ.CONVOY_MAX_ESCORT})
	if r5 >= r0:
		_fail("护送未降低风险: %.3f -> %.3f" % [r0, r5])
	_ok("CONVOY_RISK 无护送 %.0f%% > 满护送 %.0f%%" % [r0 * 100.0, r5 * 100.0])

	# 18) 发车扣粮并进入途中
	Game.econ = Econ.make()
	Game.econ["food"] = 100
	var f0: int = int(Game.econ["food"])
	var lines: Array = Econ.dispatch(Game.econ, 3)
	if String(Game.econ["convoy"]) != "moving":
		_fail("发车后未进入 moving")
	if int(Game.econ["food"]) != f0 - Econ.CONVOY_COST:
		_fail("发车未扣垫付粮草: %d -> %d" % [f0, int(Game.econ["food"])])
	if int(Game.econ["convoy_cargo"]) != Econ.CONVOY_CARGO:
		_fail("发车未装载粮草")
	_ok("CONVOY_DISPATCH 扣粮 %d 载货 %d 护送 %d" % [
		Econ.CONVOY_COST, int(Game.econ["convoy_cargo"]), int(Game.econ["convoy_escort"])])

	# 19) 途中不能重复发车
	if Econ.can_dispatch(Game.econ)["ok"]:
		_fail("粮车途中仍可重复发车")
	_ok("CONVOY_GUARD 途中禁止重复发车 OK")

	# 20) 走完全程必定到达并入仓
	Game.econ = Econ.make()
	Game.econ["food"] = 200
	Game.econ["convoy_escort"] = Econ.CONVOY_MAX_ESCORT
	Econ.dispatch(Game.econ, Econ.CONVOY_MAX_ESCORT)
	var arrived_cargo := -1
	var food_before: int = int(Game.econ["food"])
	for i in Econ.CONVOY_ROUTE + 5:
		var evs: Array = Econ.advance_convoy(Game.econ, 1)
		for ev in evs:
			if String(ev.get("type", "")) == "arrived":
				arrived_cargo = int(ev.get("cargo", -1))
		if String(Game.econ["convoy"]) != "moving":
			break
	if arrived_cargo <= 0:
		_fail("粮车未走完全程或运量为 0（cargo=%d）" % arrived_cargo)
	if int(Game.econ["food"]) <= food_before:
		_fail("粮车到达后粮草未增加")
	if int(Game.econ["convoy_done"]) != 1:
		_fail("运达次数未累计")
	_ok("CONVOY_ARRIVE 运达 %d 粮，粮 %d->%d，累计 %d 趟" % [
		arrived_cargo, food_before, int(Game.econ["food"]), int(Game.econ["convoy_done"])])

	# 21) 清点入库回到 idle
	var s_lines: Array = Econ.settle_convoy(Game.econ)
	if String(Game.econ["convoy"]) != "idle":
		_fail("清点后未回到 idle")
	if int(Game.econ["convoy_escort"]) != 0:
		_fail("清点后护送兵未归队")
	_ok("CONVOY_SETTLE 清点归队 OK（%s）" % String(s_lines[0] if s_lines.size() > 0 else ""))

	# 22) 无护送时被劫：多次模拟必定出现劫掠
	var raids := 0
	for trial in 20:
		Game.econ = Econ.make()
		Game.econ["food"] = 200
		Econ.dispatch(Game.econ, 0)
		for i in Econ.CONVOY_ROUTE:
			for ev in Econ.advance_convoy(Game.econ, 1):
				if String(ev.get("type", "")) == "raid":
					raids += 1
			if String(Game.econ["convoy"]) != "moving":
				break
	if raids == 0:
		_fail("无护送 20 趟全程零劫掠，概率异常")
	_ok("CONVOY_RAID 无护送 20 趟共被劫 %d 次" % raids)

	# 23) 护粮战结算：胜夺回粮草，败大损
	Game.econ = Econ.make()
	Game.econ["convoy"] = "moving"
	Game.econ["convoy_cargo"] = 20
	var m0: int = int(Game.econ["morale"])
	Econ.settle_raid(Game.econ, true)
	if int(Game.econ["convoy_cargo"]) <= 20:
		_fail("护粮胜利未夺回粮草")
	if int(Game.econ["morale"]) <= m0:
		_fail("护粮胜利未加民心")
	Game.econ = Econ.make()
	Game.econ["convoy"] = "moving"
	Game.econ["convoy_cargo"] = 20
	Econ.settle_raid(Game.econ, false)
	if int(Game.econ["convoy_cargo"]) >= 20:
		_fail("护粮失败未损失粮草")
	_ok("CONVOY_BATTLE 胜夺粮+民心 / 败大损 OK")

	# 24) 粮道状态可写入存档
	Game.econ = Econ.make()
	Game.econ["convoy"] = "moving"
	Game.econ["convoy_progress"] = 33
	Game.econ["convoy_escort"] = 4
	Game.econ["convoy_cargo"] = 27
	Game.save_game()
	Game.econ = {}
	Game.load_game()
	if String(Game.econ["convoy"]) != "moving" or int(Game.econ["convoy_progress"]) != 33:
		_fail("存档往返后粮道状态丢失")
	if int(Game.econ["convoy_escort"]) != 4 or int(Game.econ["convoy_cargo"]) != 27:
		_fail("存档往返后护送/货量丢失")
	_ok("CONVOY_SAVE 存档往返 OK 进度=%d 护送=%d 货=%d" % [
		int(Game.econ["convoy_progress"]), int(Game.econ["convoy_escort"]),
		int(Game.econ["convoy_cargo"])])

	# 25) 状态摘要可读
	var st: String = Econ.convoy_status(Game.econ)
	if not st.contains("粮车"):
		_fail("粮道状态摘要异常: " + st)
	_ok("CONVOY_STATUS " + st)

	# 26) 途中剧情节点：三段各触发一次，不重复
	Game.econ = Econ.make()
	Game.econ["food"] = 200
	Game.econ["convoy_escort"] = Econ.CONVOY_MAX_ESCORT
	Econ.dispatch(Game.econ, Econ.CONVOY_MAX_ESCORT)
	var beats: Array = []
	var beat_events: int = 0
	for i in Econ.CONVOY_ROUTE + 5:
		for ev in Econ.advance_convoy(Game.econ, 1):
			if String(ev.get("type", "")) == "beat":
				beat_events += 1
				beats.append(int(ev.get("index", -1)))
		if String(Game.econ["convoy"]) != "moving":
			break
	if beat_events != Econ.CONVOY_MILESTONES.size():
		_fail("途中剧情节点数量不对: %d，期望 %d" % [beat_events, Econ.CONVOY_MILESTONES.size()])
	if beats != [0, 1, 2]:
		_fail("途中剧情节点顺序/索引异常: " + str(beats))
	_ok("CONVOY_BEAT 途中剧情 %d 段按序触发: %s" % [beat_events, str(beats)])

	# 27) 剧情文本齐全（两趟各三段 + 发车三档 + 被劫胜败 + 运达清点）
	var story_keys: Array = [
		"convoy_send_none", "convoy_send_few", "convoy_send_many",
		"convoy_raid_intro", "convoy_raid_win", "convoy_raid_lose", "convoy_lost_all",
		"convoy_arrive_first", "convoy_arrive_second", "convoy_settle",
	]
	for trip in ["first", "second"]:
		for i in Econ.CONVOY_MILESTONES.size():
			story_keys.append("convoy_beat_%d_%s" % [i + 1, trip])
	for key in story_keys:
		if not DB.TEXT.has(key):
			_fail("缺少粮道剧情文本 " + key)
	_ok("CONVOY_STORY 粮道剧情文本 %d 组齐全" % story_keys.size())

	# 28) 清点后剧情节点计数归零，可复用于下一趟
	Game.econ["convoy"] = "arrived"
	Game.econ["convoy_beat"] = 2
	Econ.settle_convoy(Game.econ)
	if int(Game.econ["convoy_beat"]) != 0:
		_fail("清点后剧情节点未归零")
	_ok("CONVOY_BEAT_RESET 清点后节点归零 OK")


func _ok(msg: String) -> void:
	print(msg)


func _fail(msg: String) -> void:
	failed = true
	print("ECON_FAIL: " + msg)


func _finish() -> void:
	if failed:
		print("ECON_VERIFY: FAIL")
		get_tree().quit(1)
	else:
		print("ECON_VERIFY: PASS")
		get_tree().quit(0)
