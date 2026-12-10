extends Node
## 验证第二章地图、Boss 流程入口，以及 dmg_poison 中毒结算闭环。

var failed: bool = false


func _ready() -> void:
	await _verify()
	_finish()


func _verify() -> void:
	if not Maps.ALL.has("alliance"):
		_fail("缺少 alliance 地图")
		return
	var alliance: Dictionary = Maps.ALL["alliance"]
	if String(alliance.get("name", "")) != "盟军大营":
		_fail("第二章地图名称错误")
	var boss_ok: bool = false
	for n in alliance.get("npcs", []):
		if String(n.get("id", "")) == "a_boss" and String(n.get("kind", "")) == "boss_chapter2":
			boss_ok = true
	if not boss_ok:
		_fail("第二章地图缺少吕布 Boss")
	for key in ["chapter2_intro", "lvbu_intro", "lvbu_win", "chapter2_ending"]:
		if not DB.TEXT.has(key):
			_fail("缺少文本 %s" % key)
	for sid in ["poison_arrow", "fire_raid", "thunder_slash"]:
		if not DB.SKILLS.has(sid):
			_fail("缺少技能 %s" % sid)
	for eid in ["allied_archer", "allied_rider", "boss_lvbu"]:
		if not DB.ENEMIES.has(eid):
			_fail("缺少敌人 %s" % eid)

	var archer: Dictionary = DB.make_unit("allied_archer", 9, false)
	var archer_has_poison: bool = false
	for s in archer["skills"]:
		if String(s["id"]) == "poison_arrow":
			archer_has_poison = true
	if not archer_has_poison:
		_fail("董卓弓手没有学到毒矢")
	if not archer.has("status"):
		_fail("战斗单位缺少 status 字段")

	var main_script := load("res://scripts/main.gd") as Script
	var methods: Array = []
	if main_script != null:
		for m in main_script.get_script_method_list():
			methods.append(String(m["name"]))
	if not methods.has("play_chapter2_ending"):
		_fail("Main 缺少第二章结局入口")

	Game.new_game()
	var ui := UI.new()
	var battle := Battle.new()
	var world := World.new()
	get_tree().root.add_child.call_deferred(ui)
	get_tree().root.add_child.call_deferred(battle)
	get_tree().root.add_child.call_deferred(world)
	await get_tree().process_frame
	await get_tree().process_frame
	Game.ui = ui
	Game.battle = battle

	# 结义引导：集齐兄弟后石台标记出现，结义完成后消失。
	world.load_map("village", Vector2i(13, 9), 0)
	Game.set_flag("quest")
	Game.set_flag("zf")
	Game.set_flag("gy")
	await get_tree().process_frame
	await get_tree().process_frame
	if world.quest_marker == null:
		_fail("桃园村没有生成结义石台标记")
	elif not world.quest_marker.visible:
		_fail("集齐兄弟后结义石台标记未显示")
	if not String(Game.ui.quest_label.text).contains("结义"):
		_fail("任务提示没有指向结义")
	Game.set_flag("oath")
	await get_tree().process_frame
	await get_tree().process_frame
	if world.quest_marker != null and world.quest_marker.visible:
		_fail("结义完成后石台标记没有隐藏")
	Game.flags.clear()

	world.load_map("alliance", Vector2i(12, 15), 3)
	if not world.npcs.has("a_boss"):
		_fail("盟军大营没有生成吕布")
	if world.solid.has(Vector2i(12, 15)):
		_fail("第二章出生点被阻挡")
	for npc in world.npcs.values():
		if world.solid.has(npc.tile):
			_fail("第二章 NPC %s 站在阻挡格上" % String(npc.data.get("id", "?")))
	print("MAP_OK: alliance %dx%d boss=%s" % [world.cols, world.rows, str(world.npcs.has("a_boss"))])

	# 毒矢命中后必须造成伤害并挂上中毒；考虑 95% 命中，最多重试 5 次。
	var hero: Dictionary = DB.make_unit("liubei", 9, true)
	var foe: Dictionary = DB.make_unit("boss_lvbu", 20, false)
	Game.party = [hero]
	battle.enemies = [foe]
	battle.e_i = 0
	battle.p_i = 0
	battle.opts = {"wild": true}
	battle.root.visible = true
	var tries: int = 0
	while int(foe["status"].get("poison", 0)) <= 0 and tries < 5:
		await battle._do_skill(hero, foe, {"id": "poison_arrow", "pp": 12}, true)
		tries += 1
	if int(foe["status"].get("poison", 0)) <= 0:
		_fail("毒矢未能施加中毒")
		return
	var hp_after_hit: int = int(foe["hp"])
	var turns_after_hit: int = int(foe["status"].get("poison", 0))
	await battle._tick_status()
	if int(foe["hp"]) >= hp_after_hit:
		_fail("回合末没有结算毒伤")
	if int(foe["status"].get("poison", 0)) != turns_after_hit - 1:
		_fail("中毒回合数没有递减")
	print("POISON_OK: hp %d -> %d, turns %d -> %d" % [
		hp_after_hit, int(foe["hp"]), turns_after_hit, int(foe["status"].get("poison", 0))])

	hero["status"]["poison"] = 2
	Game.reset_stages(hero)
	if int(hero["status"].get("poison", 0)) != 0:
		_fail("reset_stages 没有清除中毒")


func _fail(msg: String) -> void:
	failed = true
	push_error(msg)


func _finish() -> void:
	if failed:
		print("STORY_VERIFY: FAIL")
	else:
		print("STORY_VERIFY: PASS")
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(1 if failed else 0)
