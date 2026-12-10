extends Node
## 演义样板战「三英战吕布」验证：士气/粮草/兵力联动、合围触发、
## 剧情文本、地图入口，以及普通战斗骨架不被破坏。

var failed: bool = false


func _ready() -> void:
	await _verify()
	_finish()


func _verify() -> void:
	# 1) 剧情文本齐全
	for key in ["romance_intro", "romance_hint", "romance_tactic_fire",
				"romance_tactic_divide", "romance_tactic_feint", "romance_siege", "lvbu_win"]:
		if not DB.TEXT.has(key):
			_fail("缺少演义剧情文本 %s" % key)
	_ok("ROMANCE_TEXT 开场/引导/三计/合围/胜利文本齐全")

	# 2) 兵力决定开场士气（经营成果直接进战场）
	var low: Dictionary = Econ.romance_start({"troops": 0, "food": 0})
	var mid: Dictionary = Econ.romance_start({"troops": 160, "food": 0})
	var high: Dictionary = Econ.romance_start({"troops": 320, "food": 0})
	if int(low["morale"]) != 35 or int(high["morale"]) != 80:
		_fail("兵力上下限士气错误: %d / %d" % [int(low["morale"]), int(high["morale"])])
	if int(mid["morale"]) <= int(low["morale"]) or int(mid["morale"]) >= int(high["morale"]):
		_fail("兵力与士气没有正相关")
	if int(high["foe_morale"]) != 85:
		_fail("吕布军初始士气错误")
	_ok("ROMANCE_MORALE 兵力 0/160/320 → 士气 %d/%d/%d" % [
		int(low["morale"]), int(mid["morale"]), int(high["morale"])])

	# 3) 计谋/鼓舞扣粮草；粮草不足不能白嫖
	var e: Dictionary = Econ.make()
	e["food"] = 20
	var ok_spend: Dictionary = Econ.spend_supply(e, int(Econ.ROMANCE_TACTIC_FOOD["fire"]))
	if not bool(ok_spend["ok"]) or int(e["food"]) != 12:
		_fail("火攻没有正确扣 8 粮，余粮=%d" % int(e["food"]))
	var bad_spend: Dictionary = Econ.spend_supply(e, 30)
	if bool(bad_spend["ok"]) or int(e["food"]) != 12:
		_fail("粮草不足却允许调度")
	_ok("ROMANCE_SUPPLY 计谋扣粮 OK，不足时拦截 OK")

	# 4) 胜负结算：胜缴粮振民，败折兵，士气影响战果
	var win_e: Dictionary = Econ.make()
	win_e["food"] = 30
	var lines_win: Array = Econ.settle_romance(win_e, true, 80)
	if int(win_e["food"]) <= 30 or lines_win.is_empty():
		_fail("演义胜利未缴获粮草")
	var lose_e: Dictionary = Econ.make()
	lose_e["troops"] = 100
	var lines_lose: Array = Econ.settle_romance(lose_e, false, 30)
	if int(lose_e["troops"]) >= 100 or lines_lose.is_empty():
		_fail("演义失败未折兵")
	_ok("ROMANCE_SETTLE %s / %s" % [String(lines_win[0]), String(lines_lose[0])])

	# 5) 地图入口：吕布单挑，带 romance 模式
	var boss: Dictionary = {}
	for n in Maps.ALL["alliance"]["npcs"]:
		if String(n.get("id", "")) == "a_boss":
			boss = n
	if boss.is_empty():
		_fail("alliance 缺少 a_boss")
	else:
		var tr: Dictionary = boss.get("trainer", {})
		if String(tr.get("mode", "")) != "romance":
			_fail("吕布战没有挂接 romance 模式")
		var team: Array = tr.get("team", [])
		if team.size() != 1 or String(team[0][0]) != "boss_lvbu":
			_fail("三英战吕布应为单场吕布，实际 %s" % str(team))
	_ok("ROMANCE_ENTRY 盟军大营 a_boss → mode=romance，单场 boss_lvbu")

	# 6) 战斗脚本：新模式分支存在，旧模式菜单保留
	var src: String = FileAccess.get_file_as_string("res://scripts/battle.gd")
	for token in ["romance", "_romance_choose", "_choose_tactic", "_do_siege",
				  "_check_romance_outcome", "ROMANCE_TACTIC_FOOD", "ally_morale"]:
		if not src.contains(token):
			_fail("battle.gd 缺少 %s" % token)
	if not src.contains("[\"战斗\", \"队伍\", \"道具\", \"撤退\"]"):
		_fail("普通战斗主菜单被破坏")
	if not src.contains("[\"挑战\", \"计谋\", \"鼓舞\""):
		_fail("演义战指令菜单不存在")
	_ok("ROMANCE_BATTLE 新分支存在，普通战斗菜单保留")

	# 7) 世界层挂接与结算
	var world_src: String = FileAccess.get_file_as_string("res://scripts/world.gd")
	if not world_src.contains("opts[\"mode\"] = \"romance\"") or not world_src.contains("settle_romance"):
		_fail("world 层未挂接演义模式或结算")
	_ok("ROMANCE_WORLD 开场引导 + 演义结算已挂接")

	# 8) 实例化战斗层，确认 UI 与合围条件在真实节点上成立
	var battle := Battle.new()
	add_child(battle)
	await get_tree().process_frame
	if battle.root == null or not battle.romance_labels.has("ally"):
		_fail("演义战 UI 未构建")
	else:
		battle.romance = true
		Game.econ = Econ.make()
		Game.econ["food"] = 40
		Game.econ["troops"] = 160
		battle.ally_morale = int(Econ.romance_start(Game.econ)["morale"])
		battle.foe_morale = 85
		battle._refresh_romance()
		var lab: Label = battle.romance_labels["ally"]
		if not lab.visible or not lab.text.contains("我军士气"):
			_fail("士气条未显示: %s" % lab.text)
		var supply: Label = battle.romance_labels["supply"]
		if not supply.text.contains("粮 40") or not supply.text.contains("兵 160"):
			_fail("粮草/兵力条未反映治政数据: %s" % supply.text)

		Game.party = [
			DB.make_unit("liubei", 8, true),
			DB.make_unit("guanyu", 8, true),
			DB.make_unit("zhangfei", 8, true),
		]
		battle.participated = {0: true, 1: true, 2: true}
		battle.romance_round = 3
		battle.siege_ready = false
		if battle._romance_join_count() != 3:
			_fail("三英出阵计数错误")
		await battle._update_siege()
		if not battle.siege_ready:
			_fail("三英齐出且第 3 回合后仍无法合围")

		# 真跑一次计谋 → 合围 → 士气崩溃的结算链（不进入需要玩家输入的 run()）。
		battle.enemies = [DB.make_unit("boss_lvbu", 12, false)]
		battle.e_i = 0
		Game.econ["food"] = 30
		var foe_before: int = int(battle.enemies[0]["hp"])
		await battle._do_tactic("fire")
		if int(Game.econ["food"]) != 22 or battle.foe_morale != 67:
			_fail("火攻未正确扣粮/削士气: 粮=%d 士气=%d" % [int(Game.econ["food"]), battle.foe_morale])
		if int(battle.enemies[0]["hp"]) >= foe_before:
			_fail("火攻没有造成伤害")
		battle.foe_morale = 20
		await battle._do_siege()
		if battle.foe_morale != 0:
			_fail("合围未把吕布军士气打崩: %d" % battle.foe_morale)
		var outcome: String = await battle._check_romance_outcome()
		if outcome != "win":
			_fail("士气崩溃后未判胜: %s" % outcome)
		battle.romance = false
		battle.queue_free()
	_ok("ROMANCE_UI 士气/粮兵条显示，三英合围条件可达")
	_ok("ROMANCE_RUN 火攻扣粮削士气 → 合围打崩 → 判胜，链路打通")


func _ok(msg: String) -> void:
	print(msg)


func _fail(msg: String) -> void:
	failed = true
	print("ROMANCE_FAIL: " + msg)


func _finish() -> void:
	if failed:
		print("ROMANCE_VERIFY: FAIL")
		get_tree().quit(1)
	else:
		print("ROMANCE_VERIFY: PASS")
		get_tree().quit(0)
