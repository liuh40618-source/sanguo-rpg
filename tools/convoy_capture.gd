extends Node
## 粮道截图：治政面板里的粮道条目 + 发车选护送面板 + 途中 HUD 进度 + 被劫提示。
## 必须真实渲染运行（不要加 --headless），否则 root.get_texture() 为空。

const MainScene = preload("res://scenes/main.tscn")
const OUT_DIR := "res://shots"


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

	Game.gold = 520
	Game.econ = Econ.make()
	Game.econ["season"] = 1
	Game.econ["year"] = 2
	Game.econ["food"] = 96
	Game.econ["morale"] = 71
	Game.econ["troops"] = 88
	Game.econ["farmland"] = 3
	Game.econ["wall"] = 1

	var world: World = main.world
	world.load_map("village", Vector2i(13, 9), 0)
	world.cooldown = 99.0
	for i in 6:
		await get_tree().process_frame
	Game.ui.show_gold(true)
	Game.ui.set_quest("目标：治政——经营桃园村，攒粮养兵")
	await get_tree().create_timer(0.3).timeout

	# 1) 治政面板：粮道条目待发
	Game.busy = true
	Game.ui.govern()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_save("15_convoy_panel.png")

	# 2) 粮车途中：HUD 显示进度（先关掉治政面板，避免面板遮住画面）
	for c in Game.ui.root.get_children():
		if c is Panel and absf(c.position.x - 14.0) < 2.0:
			c.queue_free()
	await get_tree().process_frame
	Game.econ["convoy"] = "moving"
	Game.econ["convoy_progress"] = 36
	Game.econ["convoy_escort"] = 3
	Game.econ["convoy_cargo"] = 34
	Game.ui.set_quest("目标：粮车在途——继续行走推进粮道")
	Game.ui._hud_key = ""
	Game.ui.tick_hud()
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	_save("16_convoy_hud.png")

	# 3) 粮车运达后清点
	Game.econ["convoy"] = "arrived"
	Game.econ["convoy_progress"] = Econ.CONVOY_ROUTE
	Game.econ["convoy_cargo"] = 34
	Game.ui._hud_key = ""
	Game.ui.tick_hud()
	Game.ui.set_quest("目标：粮车已归村——去治政清点入库")
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	_save("17_convoy_arrived.png")

	print("CONVOY_CAPTURE_OK")
	get_tree().quit(0)


func _remove_title_choice_panel() -> void:
	for c in Game.ui.root.get_children():
		if c is Panel and absf(c.position.x - 122.0) < 2.0 and absf(c.position.y - 84.0) < 2.0:
			c.queue_free()


func _save(name: String) -> void:
	var img: Image = get_tree().root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(OUT_DIR + "/" + name)
	var err: int = img.save_png(path)
	print("SCREENSHOT: %s %dx%d err=%d" % [path, img.get_width(), img.get_height(), err])
