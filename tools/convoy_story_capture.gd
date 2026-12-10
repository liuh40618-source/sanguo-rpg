extends Node
## 粮道剧情截图：发车对白、途中三段、被劫、运达清点。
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

	Game.gold = 500
	Game.econ = Econ.make()
	Game.econ["food"] = 120
	Game.econ["morale"] = 72
	var world: World = main.world
	world.load_map("village", Vector2i(29, 14), 0)
	world.cooldown = 99.0
	Game.ui.show_gold(false)
	Game.ui.set_quest("目标：找粮官发车")
	await get_tree().create_timer(0.3).timeout

	# 1) 发车对白（满护送档）
	Game.ui.say(DB.TEXT["convoy_send_many"])
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	_save("25_story_send.png")

	# 2) 第一趟途中第一段
	Game.ui.say(DB.TEXT["convoy_beat_1_first"])
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	_save("26_story_road.png")

	# 3) 被劫对白
	Game.ui.say(DB.TEXT["convoy_raid_intro"])
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	_save("27_story_raid.png")

	# 4) 运达对白
	Game.ui.say(DB.TEXT["convoy_arrive_first"])
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	_save("28_story_arrive.png")

	print("CONVOY_STORY_CAPTURE_OK")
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
