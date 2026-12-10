extends Node
## 验证移动端触屏控件：固定布局、动作注入、十字键移动、A/B 按钮。
## 不加载主场景，避免标题菜单抢走 confirm 输入。

var failed: bool = false
var screen_scale: float = 1.0
var baseline: Dictionary = {}


func _ready() -> void:
	if not TouchControls.enabled:
		_fail("TouchControls 未启用；请用 -- --force-touch 运行")
		_finish()
		return

	var win_w: int = DisplayServer.window_get_size().x
	screen_scale = float(win_w) / 320.0 if win_w > 0 else 1.0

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
	Game.map_id = "village"
	world.load_map("village", Vector2i(Game.px, Game.py), Game.pdir)

	# 建筑碰撞与安全站位。
	if not world.solid.has(Vector2i(5, 4)):
		_fail("房屋主体没有阻挡")
	if not world.solid.has(Vector2i(2, 2)):
		_fail("屋顶左侧屋檐没有阻挡")
	if not world.events.has(Vector2i(5, 6)):
		_fail("房屋门事件缺失")
	for npc in world.npcs.values():
		if world.solid.has(npc.tile):
			_fail("NPC %s 站在建筑阻挡格上" % npc.data.get("id", "?"))

	baseline = _snapshot()
	_check_fixed_layout("初始")

	# 战斗态：位置、大小、透明度都不应变化。
	Game.battle.root.visible = true
	Game.busy = true
	await get_tree().process_frame
	await get_tree().process_frame
	_check_layout_unchanged("战斗")
	await _check_button("confirm", Vector2(302, 42), 6)
	await _check_button("cancel", Vector2(270, 42), 7)

	# 探索态：再次确认没有跳位。
	Game.battle.root.visible = false
	Game.busy = false
	await get_tree().process_frame
	await get_tree().process_frame
	_check_layout_unchanged("探索")
	await _check_button("confirm", Vector2(302, 42), 0)
	await _check_button("cancel", Vector2(270, 42), 1)
	Game.busy = false
	await get_tree().process_frame

	var moved: bool = false
	var dirs := [
		{"action": "right", "pos": Vector2(72, 84), "axis": "x", "index": 2},
		{"action": "down", "pos": Vector2(44, 112), "axis": "y", "index": 3},
		{"action": "left", "pos": Vector2(16, 84), "axis": "x", "index": 4},
		{"action": "up", "pos": Vector2(44, 56), "axis": "y", "index": 5},
	]
	for d in dirs:
		var before: int = Game.px if d["axis"] == "x" else Game.py
		_touch(d["pos"], true, d["index"])
		await get_tree().process_frame
		await get_tree().process_frame
		if not Input.is_action_pressed(d["action"]):
			_fail("触屏 %s 未触发动作" % d["action"])
		await get_tree().create_timer(0.45).timeout
		_touch(d["pos"], false, d["index"])
		await get_tree().process_frame
		await get_tree().process_frame
		if Input.is_action_pressed(d["action"]):
			_fail("触屏 %s 松开后仍被按住" % d["action"])
		var after: int = Game.px if d["axis"] == "x" else Game.py
		if after != before:
			moved = true
			print("MOVE_OK: %s %d -> %d" % [d["action"], before, after])
			break
	if not moved:
		_fail("四个方向都没能移动角色")

	# 再次进入战斗态，确认布局依旧固定。
	Game.battle.root.visible = true
	Game.busy = true
	await get_tree().process_frame
	await get_tree().process_frame
	_check_layout_unchanged("战斗复测")

	_finish()


func _snapshot() -> Dictionary:
	var result := {}
	for action in TouchControls.button_rects.keys():
		result[action] = TouchControls.button_rects[action]
	return result


func _check_fixed_layout(tag: String) -> void:
	var expected_pos := {
		"up": Vector2(32, 44),
		"left": Vector2(4, 72),
		"right": Vector2(60, 72),
		"down": Vector2(32, 100),
		"cancel": Vector2(256, 28),
		"confirm": Vector2(288, 28),
	}
	var expected_size := {
		"up": Vector2(24, 24),
		"left": Vector2(24, 24),
		"right": Vector2(24, 24),
		"down": Vector2(24, 24),
		"cancel": Vector2(28, 28),
		"confirm": Vector2(28, 28),
	}
	for action in expected_pos.keys():
		var rect: Rect2 = TouchControls.button_rects.get(action, Rect2())
		if rect.position != expected_pos[action]:
			_fail("%s %s 位置错误：%s" % [tag, action, str(rect.position)])
		if rect.size != expected_size[action]:
			_fail("%s %s 尺寸错误：%s" % [tag, action, str(rect.size)])
	# 间隔固定为 4px：A/B 横向；十字键横纵向。
	if not is_equal_approx(expected_pos["confirm"].x - (expected_pos["cancel"].x + 28.0), 4.0):
		_fail("A/B 间隔不是 4px")
	if not is_equal_approx(expected_pos["down"].y - (expected_pos["up"].y + 24.0), 32.0):
		_fail("十字键纵向间距错误")
	if not is_equal_approx(expected_pos["right"].x - (expected_pos["left"].x + 24.0), 32.0):
		_fail("十字键横向间距错误")
	print("FIXED_LAYOUT_OK: %s A=%s B=%s" % [tag, str(TouchControls.button_rects["confirm"].position), str(TouchControls.button_rects["cancel"].position)])


func _check_layout_unchanged(tag: String) -> void:
	var now := _snapshot()
	for action in baseline.keys():
		if not now.has(action):
			_fail("%s 缺少按钮 %s" % [tag, action])
			continue
		if now[action] != baseline[action]:
			_fail("%s 按钮 %s 发生跳位：%s -> %s" % [tag, action, str(baseline[action]), str(now[action])])
	if not is_equal_approx(TouchControls.root.modulate.a, 1.0):
		_fail("%s 透明度发生变化：%f" % [tag, TouchControls.root.modulate.a])
	print("LAYOUT_OK: %s 固定不变" % tag)


func _check_button(action: String, pos: Vector2, index: int) -> void:
	_touch(pos, true, index)
	await get_tree().process_frame
	await get_tree().process_frame
	if not Input.is_action_pressed(action):
		_fail("按钮 %s 未触发动作" % action)
	_touch(pos, false, index)
	await get_tree().process_frame
	await get_tree().process_frame
	if Input.is_action_pressed(action):
		_fail("按钮 %s 松开后仍被按住" % action)


func _touch(pos: Vector2, pressed: bool, index: int) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos * screen_scale
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _fail(msg: String) -> void:
	failed = true
	push_error(msg)


func _finish() -> void:
	if failed:
		print("TOUCH_VERIFY: FAIL")
	else:
		print("TOUCH_VERIFY: PASS")
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(1 if failed else 0)
