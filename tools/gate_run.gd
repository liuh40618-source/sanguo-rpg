extends Node
## 关东门真实链路验证：模拟确认键走完对话，确认能从第一章切到第二章。
## headless 下用 Input.action_press 推进 say()，不需要玩家输入。

const MainScene = preload("res://scenes/main.tscn")

var failed: bool = false
var auto_confirm: bool = false
var main: Node = null


func _ready() -> void:
	_auto_confirm_loop()
	await _verify()
	_finish()


func _auto_confirm_loop() -> void:
	while true:
		if auto_confirm:
			Input.action_press("confirm")
			await get_tree().process_frame
			Input.action_release("confirm")
		await get_tree().process_frame


func _verify() -> void:
	main = MainScene.instantiate()
	get_tree().root.add_child.call_deferred(main)
	for i in 30:
		await get_tree().process_frame
		if Game.ui != null and Game.main != null:
			break

	# 阶段 1：自动确认通过标题菜单和开场对白，真正进入游戏世界。
	auto_confirm = true
	for i in 180:
		await get_tree().process_frame
		if not Game.busy and main.world != null and Game.ui.dlg_panel.visible == false:
			break
	auto_confirm = false
	Input.action_release("confirm")
	await get_tree().process_frame
	if main.world == null:
		_fail("未能进入游戏世界")
		return
	_ok("GATE_RUN 已进入游戏世界，map=%s" % Game.map_id)

	# 阶段 2：第一章通关 + 粮道达标，站到门前。
	Game.set_flag("cleared")
	Game.econ["convoy_done"] = Econ.CONVOY_GOAL
	var world: World = main.world
	world.load_map("camp", Vector2i(10, 12), 2)
	world.cooldown = 99.0
	Game.busy = false
	await get_tree().process_frame

	auto_confirm = true
	await world._chapter_gate()
	await get_tree().process_frame
	auto_confirm = false
	Input.action_release("confirm")
	await get_tree().process_frame

	if not Game.has_flag("chapter2"):
		_fail("开门后未设置 chapter2 旗标")
	if Game.map_id != "alliance":
		_fail("开门后未切到盟军大营，实际 " + Game.map_id)
	var new_world: World = main.world
	if new_world == null or not new_world.npcs.has("a_boss"):
		_fail("第二章地图未生成吕布")
	_ok("GATE_RUN 开门成功，切到 %s，吕布=%s，出生点=(%d,%d)" % [
		Game.map_id, str(new_world != null and new_world.npcs.has("a_boss")),
		Game.px, Game.py])

	# 阶段 3：已进第二章再开门，应被拦截且不换图。
	var map_before: String = Game.map_id
	auto_confirm = true
	await main.world._chapter_gate()
	await get_tree().process_frame
	auto_confirm = false
	Input.action_release("confirm")
	if Game.map_id != map_before:
		_fail("第二章重复开门却换了地图")
	_ok("GATE_RUN_REPEAT 重复开门被拦截")


func _ok(msg: String) -> void:
	print(msg)


func _fail(msg: String) -> void:
	failed = true
	print("GATE_FAIL: " + msg)


func _finish() -> void:
	auto_confirm = false
	Input.action_release("confirm")
	if failed:
		print("GATE_RUN: FAIL")
		get_tree().quit(1)
	else:
		print("GATE_RUN: PASS")
		get_tree().quit(0)
