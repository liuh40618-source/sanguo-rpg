extends Node
## 实际走到桃园石台并触发结义，抓取流程截图。

const OUT_DIR := "res://shots/oath"

var failed: bool = false


func _ready() -> void:
	var out_abs: String = ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(out_abs)

	var ui := UI.new()
	var battle := Battle.new()
	var world := World.new()
	get_tree().root.add_child.call_deferred(ui)
	get_tree().root.add_child.call_deferred(battle)
	get_tree().root.add_child.call_deferred(world)
	for i in 30:
		await get_tree().process_frame
		if Game.ui != null and Game.battle != null:
			break
	Game.ui = ui
	Game.battle = battle
	Game.new_game()
	Game.ui.fade_rect.color = Color(0, 0, 0, 0)
	Game.ui.dlg_panel.visible = false

	# 模拟已经完成前置任务，直接站在石台右侧面朝石台。
	Game.set_flag("quest")
	Game.set_flag("zf")
	Game.set_flag("gy")
	world.load_map("village", Vector2i(7, 16), 1)
	await get_tree().process_frame
	await get_tree().process_frame
	world.player.place(Vector2i(7, 16))
	world.player.set_dir(1)
	Game.px = 7
	Game.py = 16
	Game.pdir = 1
	Game.busy = false
	Game.ui.fade_rect.color = Color(0, 0, 0, 0)
	await _wait(0.4)
	_save("01_ready.png")

	# 触发真实结义事件。
	world._interact()
	await _wait(1.4)
	_save("02_dialog.png")

	for i in 14:
		await _tap_confirm()
		if i == 4:
			await _wait(0.3)
			_save("03_dialog_mid.png")
		elif i == 7:
			await _wait(0.3)
			_save("04_reward.png")

	await _wait(0.6)
	_save("05_after.png")
	if not Game.has_flag("oath"):
		failed = true
		push_error("结义完成后 oath 旗标未设置")
	print("OATH_FLAG:", Game.has_flag("oath"), " gold=", Game.gold)
	print("OATH_CAPTURE:", "FAIL" if failed else "OK")
	get_tree().quit(1 if failed else 0)


func _tap_confirm() -> void:
	await _wait(0.05)
	var down := InputEventKey.new()
	down.physical_keycode = KEY_Z
	down.keycode = KEY_Z
	down.pressed = true
	Input.parse_input_event(down)
	await get_tree().process_frame
	await get_tree().process_frame
	var up := InputEventKey.new()
	up.physical_keycode = KEY_Z
	up.keycode = KEY_Z
	up.pressed = false
	Input.parse_input_event(up)
	await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _remove_title_choice_panel() -> void:
	for c in Game.ui.root.get_children():
		if c is Panel and absf(c.position.x - 122.0) < 2.0 and absf(c.position.y - 84.0) < 2.0:
			c.queue_free()


func _save(name: String) -> void:
	var img: Image = get_tree().root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(OUT_DIR + "/" + name)
	var err: int = img.save_png(path)
	print("OATH_SHOT: %s %dx%d err=%d" % [path, img.get_width(), img.get_height(), err])
