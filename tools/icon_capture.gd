extends Node
## 图标接入效果截图：战斗技能菜单 + 队伍状态面板。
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
	Game.ui.fade_rect.color = Color(0, 0, 0, 0)

	# 直接进入世界并切到战斗，避免标题菜单遮挡。
	Game.new_game()
	main._enter_world()
	_remove_title_choice_panel()
	Game.ui.dlg_panel.visible = false
	Game.busy = false
	Game.ui.fade_rect.color = Color(0, 0, 0, 0)
	await get_tree().process_frame
	await get_tree().process_frame

	# 队伍：刘备 11 级（技能最多），保证技能菜单有 4 个条目。
	Game.party = [DB.make_unit("liubei", 11, true)]
	Game.add_hero("guanyu", 12)
	Game.add_hero("zhangfei", 10)
	var foe: Dictionary = DB.make_unit("boss_zhang", 12, false)
	var battle = Game.battle
	battle.enemies = [foe]
	battle.e_i = 0
	battle.p_i = 0
	battle.opts = {"trainer": true, "title": "张角"}
	battle.root.visible = true
	Game.busy = true
	battle._show_enemy(foe)
	battle._show_player(Game.party[0])
	battle._refresh_boxes(false)
	battle.msg_label.text = "刘备 要怎么做？"

	# 启动技能菜单（协程会挂起等待输入，正好用于截图）。
	battle._choose_skill()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	_save("08_skill_icons.png")

	# 状态面板：同一批技能图标在队伍面板中的显示。
	battle.root.visible = false
	Game.busy = true
	Game.ui.show_status(0)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	_save("09_status_icons.png")

	print("ICON_CAPTURE_OK")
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
