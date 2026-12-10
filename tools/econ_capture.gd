extends Node
## 治政界面截图：村庄中打开治政面板 + 季节结算提示。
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

	# 给一份像样的中期存档状态，面板更有信息量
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
	world.load_map("village", Vector2i(8, 9), 0)
	world.cooldown = 99.0
	for i in 6:
		await get_tree().process_frame
	Game.ui.show_gold(true)
	Game.ui.set_quest("目标：治政——经营桃园村，攒粮养兵")
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	_save("13_econ_hud.png")

	# 治政面板（协程挂起等输入，正好截图）
	Game.busy = true
	Game.ui.govern()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_save("14_econ_panel.png")

	print("ECON_CAPTURE_OK")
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
