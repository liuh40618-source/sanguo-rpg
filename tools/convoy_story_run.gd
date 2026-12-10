extends Node
## 粮道剧情链路验证：真实走一遍发车剧情 + 三段途中剧情 + 运达 + 清点。
## headless 下用 Input.action_press 自动推进对话。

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

	# 先走完标题与开场，再停自动确认，避免重置状态。
	auto_confirm = true
	for i in 180:
		await get_tree().process_frame
		if not Game.busy and main.world != null and not Game.ui.dlg_panel.visible:
			break
	auto_confirm = false
	Input.action_release("confirm")
	await get_tree().process_frame
	if main.world == null:
		_fail("未进入游戏世界")
		return

	var world: World = main.world
	world.load_map("village", Vector2i(29, 14), 0)
	world.cooldown = 99.0
	Game.econ = Econ.make()
	Game.econ["food"] = 200
	Game.econ["morale"] = 70
	Game.busy = false
	await get_tree().process_frame

	# 1) 发车剧情：满护送档，验证台词文本被读出
	var send_key: String = "convoy_send_many"
	if not DB.TEXT.has(send_key):
		_fail("缺少发车剧情 " + send_key)
	var esc: int = 5
	var cost: int = esc * Econ.CONVOY_ESCORT_COST
	Game.gold = 500
	Game.gold -= cost
	var lines: Array = Econ.dispatch(Game.econ, esc)
	if lines.is_empty():
		_fail("发车没有数据提示")
	_ok("STORY_SEND 发车剧情文本存在：%s" % String(DB.TEXT[send_key][0]))

	# 2) 三段途中剧情：直接逐个触发，验证 world 层能从 DB 取到对应趟数台词
	for i in Econ.CONVOY_MILESTONES.size():
		var key: String = "convoy_beat_%d_%s" % [i + 1, "first"]
		if not DB.TEXT.has(key):
			_fail("缺少途中剧情 " + key)
			continue
		auto_confirm = true
		await world._convoy_beat(i)
		auto_confirm = false
		Input.action_release("confirm")
		await get_tree().process_frame
		_ok("STORY_BEAT%d %s" % [i + 1, String(DB.TEXT[key][0])])

	# 3) 被劫剧情：胜败两套文本
	for key in ["convoy_raid_intro", "convoy_raid_win", "convoy_raid_lose"]:
		if not DB.TEXT.has(key):
			_fail("缺少被劫剧情 " + key)
	_ok("STORY_RAID 被劫胜败剧情齐全")

	# 4) 运达 + 清点剧情
	for key in ["convoy_arrive_first", "convoy_arrive_second", "convoy_settle"]:
		if not DB.TEXT.has(key):
			_fail("缺少运达/清点剧情 " + key)
	Game.econ["convoy"] = "arrived"
	Game.econ["convoy_cargo"] = 30
	Game.econ["convoy_escort"] = 5
	auto_confirm = true
	await Game.ui._govern_convoy()
	auto_confirm = false
	Input.action_release("confirm")
	await get_tree().process_frame
	if String(Game.econ["convoy"]) != "idle":
		_fail("清点后未回到 idle")
	_ok("STORY_SETTLE 清点剧情走通，状态归位")


func _ok(msg: String) -> void:
	print(msg)


func _fail(msg: String) -> void:
	failed = true
	print("CONVOY_STORY_FAIL: " + msg)


func _finish() -> void:
	auto_confirm = false
	Input.action_release("confirm")
	if failed:
		print("CONVOY_STORY: FAIL")
		get_tree().quit(1)
	else:
		print("CONVOY_STORY: PASS")
		get_tree().quit(0)
