extends Node
## 演义样板战真渲染截图：战斗指令/计谋面板/合围剧情。
## 必须真实渲染（不加 --headless），否则 root.get_texture() 为空。

const OUT_DIR := "res://shots"


func _ready() -> void:
	var out_abs: String = ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(out_abs)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	for i in 20:
		await get_tree().process_frame
		if Game.ui != null and Game.main != null:
			break
	await get_tree().create_timer(0.8).timeout

	Game.new_game()
	Game.add_hero("guanyu", 8)
	Game.add_hero("zhangfei", 8)
	Game.econ = Econ.make()
	Game.econ["food"] = 48
	Game.econ["troops"] = 180
	main._enter_world()
	_remove_title_panel()
	Game.ui.dlg_panel.visible = false
	Game.busy = true
	Game.ui.fade_rect.color = Color(0, 0, 0, 0)
	await get_tree().process_frame
	await get_tree().process_frame

	var battle: Battle = Game.battle
	var foe: Dictionary = DB.make_unit("boss_lvbu", 12, false)
	battle.enemies = [foe]
	battle.e_i = 0
	battle.p_i = 0
	battle.participated = {0: true}
	battle.opts = {"trainer": true, "boss": true, "title": "吕布", "mode": "romance"}
	battle.romance = true
	var start: Dictionary = Econ.romance_start(Game.econ)
	battle.ally_morale = int(start["morale"])
	battle.foe_morale = 85
	battle.siege_ready = false
	battle.battle_round = 0
	battle.root.visible = true
	battle._show_enemy(foe)
	battle._show_player(Game.party[0])
	battle._refresh_boxes(false)
	battle._refresh_romance()
	battle._refresh_header()
	battle.msg_label.visible = true
	battle.msg_label.text = " 刘备 要怎么做？"
	battle._clear_cmd()
	battle._grid(["挑战", "计谋", "鼓舞", "暂退"], 2, Vector2(162, 6), Vector2(76, 20), false)
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_save("29_romance_command.png")

	# 计谋菜单：三计与粮草消耗同屏。
	battle._clear_cmd()
	battle._choose_tactic()
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_save("30_romance_tactic.png")

	# 合围剧情：回到盟军大营地图播放对白。
	battle._clear_cmd()
	for c in battle.cmd_box.get_parent().get_children():
		if c is Label and c != battle.msg_label and c != battle.battle_header:
			c.queue_free()
	battle.battle_header.visible = true
	battle.root.visible = false
	battle.romance = false
	for lab in battle.romance_labels.values():
		lab.visible = false
	Game.ui.say(DB.TEXT["romance_siege"])
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	_save("31_romance_siege.png")

	print("RUN_OK")
	get_tree().quit(0)


func _remove_title_panel() -> void:
	for c in Game.ui.root.get_children():
		if c is Panel and absf(c.position.x - 122.0) < 2.0 and absf(c.position.y - 84.0) < 2.0:
			c.queue_free()


func _save(name: String) -> void:
	var img: Image = get_tree().root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(OUT_DIR + "/" + name)
	var err: int = img.save_png(path)
	print("SCREENSHOT: %s %dx%d err=%d" % [path, img.get_width(), img.get_height(), err])
