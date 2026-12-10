extends Node
## 演义关扩展真渲染截图：关卡选择、官渡、赤壁指令与计谋面板。
## 必须真实渲染（不加 --headless）。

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
	Game.add_hero("guanyu", 10)
	Game.add_hero("zhangfei", 10)
	Game.econ = Econ.make()
	Game.econ["food"] = 90
	Game.econ["troops"] = 180
	Game.advisors = {"xuyou": 12, "zhuge": 45}
	main._enter_world()
	_remove_title_panel()
	Game.ui.dlg_panel.visible = false
	Game.busy = true
	Game.ui.fade_rect.color = Color(0, 0, 0, 0)
	await get_tree().process_frame
	await get_tree().process_frame

	# 1) 演义关选择菜单（暂停菜单第三项）。
	Game.ui._romance_stages()
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	_save("32_stage_select.png")
	for c in Game.ui.root.get_children():
		if c is Panel and c != Game.ui.dlg_panel:
			c.queue_free()

	# 2) 官渡：许攸关系 12，指令与军师关系同屏。
	_setup_battle("guandu", "boss_cao", 14)
	Game.battle._grid(["挑战", "计谋", "鼓舞", "决战"], 2, Vector2(178, 8), Vector2(66, 18), false)
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_save("33_guandu_battle.png")

	# 3) 赤壁：诸葛亮关系 45，计谋面板显示三条吴蜀计。
	_setup_battle("chibi", "boss_cao", 18)
	Game.battle.msg_label.text = "刘备 要怎么做？"
	Game.battle._clear_cmd()
	Game.battle._grid(["挑战", "计谋", "鼓舞", "总攻"], 2, Vector2(178, 8), Vector2(66, 18), false)
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	_save("34_chibi_battle.png")
	Game.battle._clear_cmd()
	Game.battle._choose_tactic()
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	_save("35_chibi_tactic.png")

	Game.battle._clear_cmd()
	Game.battle.root.visible = false
	Game.battle.romance = false
	print("RUN_OK")
	get_tree().quit(0)


func _setup_battle(stage_id: String, foe_id: String, level: int) -> void:
	var battle: Battle = Game.battle
	var foe: Dictionary = DB.make_unit(foe_id, level, false)
	var stage: Dictionary = DB.ROMANCE_STAGES[stage_id]
	battle.enemies = [foe]
	battle.e_i = 0
	battle.p_i = 0
	battle.participated = {0: true, 1: true}
	battle.opts = {"trainer": true, "boss": true, "mode": "romance", "stage": stage_id, "title": stage["name"]}
	battle.romance = true
	battle.romance_stage = stage_id
	battle.romance_advisor = String(stage.get("advisor", ""))
	battle.romance_relation = Game.advisor_relation(battle.romance_advisor)
	battle.ally_morale = 62
	battle.foe_morale = 85
	battle.siege_ready = false
	battle.root.visible = true
	battle._show_enemy(foe)
	battle._show_player(Game.party[0])
	battle._refresh_boxes(false)
	battle._refresh_romance()
	battle.msg_label.visible = true
	battle.msg_label.text = "刘备 要怎么做？"


func _remove_title_panel() -> void:
	for c in Game.ui.root.get_children():
		if c is Panel and absf(c.position.x - 122.0) < 2.0 and absf(c.position.y - 84.0) < 2.0:
			c.queue_free()


func _save(name: String) -> void:
	var img: Image = get_tree().root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(OUT_DIR + "/" + name)
	var err: int = img.save_png(path)
	print("SCREENSHOT: %s %dx%d err=%d" % [path, img.get_width(), img.get_height(), err])
