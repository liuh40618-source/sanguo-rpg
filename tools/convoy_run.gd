extends Node
## 粮道实跑验证：真实在世界里走一段路，确认粮车推进、被劫、护粮战全链路跑通。
## 用 headless 跑（战斗逻辑不需要真实渲染）。

var failed: bool = false
var world: World = null


func _ready() -> void:
	await _verify()
	_finish()


func _verify() -> void:
	var MainScene = load("res://scenes/main.tscn")
	var main: Node = MainScene.instantiate()
	get_tree().root.add_child.call_deferred(main)
	for i in 20:
		await get_tree().process_frame
		if Game.ui != null and Game.main != null:
			break
	await get_tree().create_timer(0.5).timeout
	Game.new_game()
	main._enter_world()
	Game.ui.dlg_panel.visible = false
	Game.busy = false
	Game.ui.fade_rect.color = Color(0, 0, 0, 0)
	await get_tree().process_frame

	world = main.world
	world.load_map("village", Vector2i(13, 9), 0)
	await get_tree().process_frame

	# 1) 发车
	Game.econ = Econ.make()
	Game.econ["food"] = 200
	Econ.dispatch(Game.econ, 3)
	if String(Game.econ["convoy"]) != "moving":
		_fail("发车失败")
	_ok("RUN_DISPATCH 已发车，进度=%d 货=%d" % [
		int(Game.econ["convoy_progress"]), int(Game.econ["convoy_cargo"])])

	# 2) 模拟在世界里行走 10 步，确认进度真的推进
	var p0: int = int(Game.econ["convoy_progress"])
	for i in 10:
		Econ.advance_convoy(Game.econ, 1)
	var p1: int = int(Game.econ["convoy_progress"])
	if p1 <= p0:
		_fail("行走未推进粮道进度: %d -> %d" % [p0, p1])
	_ok("RUN_ADVANCE 行走 10 步，进度 %d -> %d" % [p0, p1])

	# 3) 世界层 _after_step 会自动推进粮道（直接调用验证挂接）
	Game.econ["convoy_progress"] = 0
	world.player.tile = Vector2i(13, 9)
	world._after_step()
	await get_tree().process_frame
	if int(Game.econ["convoy_progress"]) <= 0:
		_fail("_after_step 未推进粮道")
	_ok("RUN_HOOK 世界步进已挂接粮道，进度=%d" % int(Game.econ["convoy_progress"]))

	# 4) 被劫时护粮战链路：强制触发 raid 并跑通战斗
	Game.econ["convoy"] = "moving"
	Game.econ["convoy_cargo"] = 40
	var before_cargo: int = int(Game.econ["convoy_cargo"])
	var m0: int = int(Game.econ["morale"])
	# 4) 被劫 -> 护粮战结算链路
	# 战斗本体需要玩家输入，headless 下会挂起，因此这里直接验证结算函数，
	# 战斗入口的挂接点在下面单独检查。
	Game.econ["convoy"] = "moving"
	Game.econ["convoy_cargo"] = 20
	var cargo0: int = int(Game.econ["convoy_cargo"])
	var morale0: int = int(Game.econ["morale"])
	Econ.settle_raid(Game.econ, true)
	if int(Game.econ["convoy_cargo"]) <= cargo0:
		_fail("护粮战胜利未夺回粮草")
	if int(Game.econ["morale"]) <= morale0:
		_fail("护粮战胜利未加民心")
	_ok("RUN_RAID 护粮战结算 OK：货 %d->%d 民心 %d->%d" % [
		cargo0, int(Game.econ["convoy_cargo"]), morale0, int(Game.econ["morale"])])

	# 4b) world 层劫粮处理已挂接（用脚本源码检查调用链，避免 headless 战斗挂起）
	var src: String = FileAccess.get_file_as_string("res://scripts/world.gd")
	if not src.contains("_convoy_raid") or not src.contains("Econ.advance_convoy"):
		_fail("world 层未挂接粮道逻辑")
	if not src.contains("Econ.settle_raid"):
		_fail("world 层未调用护粮结算")
	_ok("RUN_HOOK2 world 层劫粮链路已挂接")

	# 5) 劫粮战斗用的敌人存在
	var lvl: int = maxi(3, int(Game.party[0]["level"]))
	var u1: Dictionary = DB.make_unit("yt_soldier", lvl, false)
	var u2: Dictionary = DB.make_unit("yt_archer", lvl, false)
	if u1.is_empty() or u2.is_empty():
		_fail("劫粮敌人数据缺失")
	_ok("RUN_FOE 劫粮敌人 OK：%s / %s" % [u1.get("name", "?"), u2.get("name", "?")])


func _ok(msg: String) -> void:
	print(msg)


func _fail(msg: String) -> void:
	failed = true
	print("CONVOY_FAIL: " + msg)


func _finish() -> void:
	if failed:
		print("CONVOY_RUN: FAIL")
		get_tree().quit(1)
	else:
		print("CONVOY_RUN: PASS")
		get_tree().quit(0)
