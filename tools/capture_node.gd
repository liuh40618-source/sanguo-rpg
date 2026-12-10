extends Node
## 临时验证场景：真实渲染下跑主场景并保存标题、村庄、战斗截图。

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
	await get_tree().create_timer(1.0).timeout
	Game.ui.fade_rect.color = Color(0, 0, 0, 0)
	_remove_title_choice_panel()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_save("01_title.png")

	# 直接进入世界，不走标题菜单/开场对话，避免截图被菜单遮挡。
	Game.new_game()
	main._enter_world()
	_remove_title_choice_panel()
	Game.ui.dlg_panel.visible = false
	Game.busy = false
	Game.ui.fade_rect.color = Color(0, 0, 0, 0)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_save("02_village.png")

	# 结义引导：石台标记与任务提示。
	Game.set_flag("quest")
	Game.set_flag("zf")
	Game.set_flag("gy")
	main.world.player.place(Vector2i(10, 16))
	Game.px = 10
	Game.py = 16
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_save("07_guide.png")
	Game.flags.clear()

	# 把镜头放到 NPC 附近，检查触屏控件避让。
	main.world.player.place(Vector2i(15, 9))
	Game.px = 15
	Game.py = 9
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	_save("04_npc_avoid.png")

	var foe: Dictionary = DB.make_unit("yt_soldier", 5, false)
	Game.battle.enemies = [foe]
	Game.battle.e_i = 0
	Game.battle.p_i = 0
	Game.battle.opts = {"wild": true, "title": "黄巾贼"}
	Game.battle.battle_round = 0
	Game.battle.romance = false
	for lab in Game.battle.romance_labels.values():
		lab.visible = false
	Game.battle.root.visible = true
	Game.busy = true
	Game.battle._show_enemy(foe)
	Game.battle._show_player(Game.party[0])
	Game.battle._refresh_boxes(false)
	Game.battle._refresh_header()
	Game.battle.msg_label.text = " 野外遭遇了 %s！" % foe["name"]
	Game.battle._grid(["战斗", "队伍", "道具", "撤退"], 2, Vector2(162, 6), Vector2(76, 20), false)
	await get_tree().create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	_save("03_battle.png")
	Game.battle._clear_cmd()

	# 中毒状态在战斗 HUD 上的可读性。
	Game.party = [DB.make_unit("liubei", 9, true)]
	var boss: Dictionary = DB.make_unit("boss_lvbu", 12, false)
	boss["status"]["poison"] = 3
	Game.battle.enemies = [boss]
	Game.battle.e_i = 0
	Game.battle.p_i = 0
	Game.battle.opts = {"trainer": true, "title": "吕布"}
	Game.battle.battle_round = 0
	Game.battle._show_enemy(boss)
	Game.battle._show_player(Game.party[0])
	Game.battle._refresh_boxes(false)
	Game.battle._refresh_header()
	Game.battle.msg_label.text = " 吕布中毒了！剩余 3 回合。"
	Game.battle._grid(["战斗", "队伍", "道具", "撤退"], 2, Vector2(162, 6), Vector2(76, 20), false)
	await get_tree().create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	_save("06_poison_battle.png")
	Game.battle._clear_cmd()

	# 第二章地图与触屏避让。
	Game.new_game()
	Game.set_flag("chapter2")
	Game.map_id = "alliance"
	Game.px = 12
	Game.py = 12
	Game.pdir = 3
	Game.battle.root.visible = false
	if main.world != null:
		main.world.queue_free()
	main._enter_world()
	Game.ui.dlg_panel.visible = false
	Game.busy = false
	Game.ui.fade_rect.color = Color(0, 0, 0, 0)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_save("05_alliance.png")

	print("RUN_OK")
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
