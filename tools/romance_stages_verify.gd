extends Node
## 演义关扩展验证：三关配置、军师关系存档、专属计谋效果与解锁条件。

var failed: bool = false


func _ready() -> void:
	await _verify()
	_finish()


func _verify() -> void:
	# 1) 三关配置齐全
	for id in ["hulao", "guandu", "chibi"]:
		if not DB.ROMANCE_STAGES.has(id):
			_fail("缺少演义关 %s" % id)
			continue
		var d: Dictionary = DB.ROMANCE_STAGES[id]
		for k in ["name", "foe", "tactics", "hint", "intro", "win", "finale", "finale_text", "finale_join", "finale_round"]:
			if not d.has(k):
				_fail("演义关 %s 缺字段 %s" % [id, k])
		for key in [String(d["hint"]), String(d["intro"]), String(d["win"]), String(d["finale_text"])]:
			if not DB.TEXT.has(key):
				_fail("演义关 %s 缺文本 %s" % [id, key])
		for tid in d["tactics"]:
			if not DB.ROMANCE_TACTICS.has(String(tid)) or not Econ.ROMANCE_TACTIC_FOOD.has(String(tid)):
				_fail("演义关 %s 的计谋 %s 未定义" % [id, String(tid)])
		if not DB.ENEMIES.has(String(d["foe"][0])):
			_fail("演义关 %s 的敌将未定义" % id)
	_ok("STAGE_CONFIG 虎牢关/官渡/赤壁三关配置、文本、计谋、敌将齐全")

	# 2) 军师数据在 DB 与 Game 里贯通
	for aid in ["xuyou", "zhuge"]:
		if not DB.ADVISORS.has(aid):
			_fail("缺少军师 %s" % aid)
	Game.advisors = {}
	Game.add_relation("xuyou", 12)
	Game.add_relation("zhuge", 200)
	if Game.advisor_relation("xuyou") != 12 or Game.advisor_relation("zhuge") != 100:
		_fail("军师关系上限或累加错误")
	_ok("STAGE_RELATION 许攸 +12、诸葛亮封顶 100")

	# 3) 菜单入口与存档字段
	var ui_src: String = FileAccess.get_file_as_string("res://scripts/ui.gd")
	if not ui_src.contains("演义关") or not ui_src.contains("_romance_stages"):
		_fail("暂停菜单未挂接演义关入口")
	var game_src: String = FileAccess.get_file_as_string("res://scripts/game.gd")
	if not game_src.contains("\"advisors\": advisors") or not game_src.contains("func add_relation"):
		_fail("军师关系未挂接存档")
	_ok("STAGE_HOOK 暂停菜单入口 + 军师关系存档已挂接")

	# 4) 实例化战斗：官渡计谋按军师关系加成，2 人 2 回合解锁决战
	var battle := Battle.new()
	add_child(battle)
	await get_tree().process_frame
	battle.romance = true
	battle.romance_stage = "guandu"
	battle.romance_advisor = "xuyou"
	battle.romance_relation = Game.advisor_relation("xuyou")
	battle.foe_morale = 85
	battle.ally_morale = 60
	battle.enemies = [DB.make_unit("boss_cao", 14, false)]
	battle.e_i = 0
	Game.party = [
		DB.make_unit("liubei", 10, true),
		DB.make_unit("guanyu", 10, true),
	]
	Game.econ = Econ.make()
	Game.econ["food"] = 40
	battle._refresh_romance()
	var supply: Label = battle.romance_labels["supply"]
	if not supply.text.contains("许攸关系12") or not supply.text.contains("决战"):
		_fail("军师关系/决战名未显示在状态栏: %s" % supply.text)
	await battle._do_tactic("raid")
	if int(Game.econ["food"]) != 30:
		_fail("夜袭乌巢未扣 10 粮，余粮=%d" % int(Game.econ["food"]))
	# 关系 12 → 倍率 1.06，-24 取整后为 -25。
	if battle.foe_morale != 60:
		_fail("军师关系加成后士气错误: %d" % battle.foe_morale)
	_ok("STAGE_TACTIC 夜袭乌巢扣 10 粮，许攸关系 12 加成为 -25 士气")

	battle.participated = {0: true, 1: true}
	battle.romance_round = 2
	battle.siege_ready = false
	await battle._update_siege()
	if not battle.siege_ready:
		_fail("官渡 2 人 2 回合未解锁决战")
	_ok("STAGE_FINALE 官渡 2 人 2 回合解锁决战")
	battle.romance = false
	battle.queue_free()


func _ok(msg: String) -> void:
	print(msg)


func _fail(msg: String) -> void:
	failed = true
	print("STAGE_FAIL: " + msg)


func _finish() -> void:
	if failed:
		print("STAGE_VERIFY: FAIL")
		get_tree().quit(1)
	else:
		print("STAGE_VERIFY: PASS")
		get_tree().quit(0)
