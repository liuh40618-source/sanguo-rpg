extends Node
## 章节扩展截图：关东门、扩大后的四张地图、剧情对话。
## 必须真实渲染运行（不要加 --headless）。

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

	Game.gold = 620
	Game.econ = Econ.make()
	Game.econ["food"] = 108
	Game.econ["morale"] = 74
	Game.econ["troops"] = 96
	Game.econ["farmland"] = 3
	Game.econ["wall"] = 1
	Game.econ["convoy_done"] = 1
	Game.set_flag("quest")
	Game.set_flag("zf")
	Game.set_flag("gy")
	Game.set_flag("oath")
	Game.set_flag("cleared")

	var world: World = main.world

	# 1) 关东门：玩家站在门前
	world.load_map("camp", Vector2i(10, 12), 2)
	world.cooldown = 99.0
	Game.ui.set_quest("目标：运粮 1/2 趟（治政→粮道发车）")
	Game.ui.show_gold(true)
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_save("18_chapter_gate.png")

	# 2) 黄巾野扩大后的东南新区
	world.load_map("field", Vector2i(30, 32), 3)
	world.cooldown = 99.0
	Game.ui.set_quest("目标：运粮 1/2 趟——山路两侧的废弃营寨")
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_save("19_field_expanded.png")

	# 3) 桃园村扩大后的东侧粮道
	world.load_map("village", Vector2i(31, 15), 0)
	world.cooldown = 99.0
	Game.ui.set_quest("目标：找粮官打听粮道")
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_save("20_village_expanded.png")

	# 4) 盟军大营扩大后的东侧诸侯营
	world.load_map("alliance", Vector2i(28, 20), 3)
	world.cooldown = 99.0
	Game.ui.set_quest("目标：击败吕布")
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_save("21_alliance_expanded.png")

	# 5) 剧情对话：关东门未达标提示
	Game.ui.say([
		String(DB.TEXT["gate_partial"][0]) % [1, 1],
		DB.TEXT["gate_partial"][1],
	])
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	_save("22_story_dialog.png")

	print("CHAPTER_CAPTURE_OK")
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
