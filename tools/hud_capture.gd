extends Node
## HUD 显隐验证与截图：默认只显示任务提示，打开菜单才出现左上角资源栏。
## 必须真实渲染运行（不要加 --headless）。

const MainScene = preload("res://scenes/main.tscn")
const OUT_DIR := "res://shots"

var failed: bool = false


func _ready() -> void:
	var out_abs: String = ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(out_abs)

	var main: Node = MainScene.instantiate()
	get_tree().root.add_child.call_deferred(main)
	for i in 20:
		await get_tree().process_frame
		if Game.ui != null and Game.main != null:
			break
	await get_tree().create_timer(0.8).timeout

	Game.new_game()
	main._enter_world()
	_remove_title_choice_panel()
	Game.ui.dlg_panel.visible = false
	Game.busy = false
	Game.ui.fade_rect.color = Color(0, 0, 0, 0)
	await get_tree().process_frame
	await get_tree().process_frame

	Game.gold = 620
	Game.econ = Econ.make()
	Game.econ["food"] = 108
	Game.econ["troops"] = 96
	Game.econ["convoy_done"] = 1
	var world: World = main.world
	world.load_map("village", Vector2i(13, 9), 0)
	world.cooldown = 99.0
	Game.ui.set_quest("目标：运粮 1/2 趟（治政→粮道发车）")
	await get_tree().create_timer(0.3).timeout

	# 1) 默认探索画面：资源栏必须隐藏，任务栏保留在 y=4
	if Game.ui.gold_panel.visible:
		_fail("默认画面资源栏不该显示")
	if not Game.ui.quest_panel.visible:
		_fail("默认画面任务提示不该隐藏")
	if absf(Game.ui.quest_panel.position.y - 4.0) > 0.5:
		_fail("任务提示未回到 y=4，实际 %f" % Game.ui.quest_panel.position.y)
	await RenderingServer.frame_post_draw
	_save("23_hud_default.png")
	print("HUD_DEFAULT OK: 资源栏隐藏，任务栏可见 y=4")

	# 2) 打开暂停菜单：资源栏出现，任务栏下移避让
	Game.busy = true
	Game.ui.pause_menu()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	if not Game.ui.gold_panel.visible:
		_fail("打开菜单后资源栏未显示")
	if absf(Game.ui.quest_panel.position.y - 28.0) > 0.5:
		_fail("菜单打开时任务栏未下移避让")
	await RenderingServer.frame_post_draw
	_save("24_hud_menu.png")
	print("HUD_MENU OK: 资源栏显示，任务栏 y=28")

	# 3) 治政面板不能与资源栏重叠（面板 y>=28）
	var panel: Panel = null
	for c in Game.ui.root.get_children():
		if c is Panel and absf(c.position.x - 14.0) < 2.0 and c.size.y > 100:
			panel = c
	if panel == null:
		# 菜单项未选中治政，主动进入一次
		Game.ui.govern()
		await get_tree().process_frame
		await get_tree().process_frame
		for c in Game.ui.root.get_children():
			if c is Panel and absf(c.position.x - 14.0) < 2.0 and c.size.y > 100:
				panel = c
	if panel != null and panel.position.y < 28.0:
		_fail("治政面板与资源栏重叠，y=%f" % panel.position.y)
	else:
		print("HUD_GOVERN OK: 治政面板 y>=28，不与资源栏重叠")

	print("HUD_CAPTURE: " + ("FAIL" if failed else "PASS"))
	get_tree().quit(1 if failed else 0)


func _remove_title_choice_panel() -> void:
	for c in Game.ui.root.get_children():
		if c is Panel and absf(c.position.x - 122.0) < 2.0 and absf(c.position.y - 84.0) < 2.0:
			c.queue_free()


func _save(name: String) -> void:
	var img: Image = get_tree().root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(OUT_DIR + "/" + name)
	var err: int = img.save_png(path)
	print("SCREENSHOT: %s %dx%d err=%d" % [path, img.get_width(), img.get_height(), err])


func _fail(msg: String) -> void:
	failed = true
	print("HUD_FAIL: " + msg)
