extends Node
## 矿石装饰截图：黄巾野与黄巾大营的 Sunnyside 矿石实际渲染效果。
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

	# 黄巾野：站到左上角矿石旁 (2,6)
	await _shoot_at(main, "field", Vector2i(4, 6), "10_ore_field.png")
	# 黄巾大营：站到左侧矿石旁 (2,12)
	await _shoot_at(main, "camp", Vector2i(4, 12), "11_ore_camp.png")

	print("ORE_CAPTURE_OK")
	get_tree().quit(0)


func _shoot_at(main: Node, map_id: String, tile: Vector2i, name: String) -> void:
	var world: World = main.world
	world.load_map(map_id, tile, 1)
	Game.busy = false
	Game.ui.dlg_panel.visible = false
	Game.ui.fade_rect.color = Color(0, 0, 0, 0)
	world.cooldown = 99.0
	for i in 6:
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	_save(name)


func _remove_title_choice_panel() -> void:
	for c in Game.ui.root.get_children():
		if c is Panel and absf(c.position.x - 122.0) < 2.0 and absf(c.position.y - 84.0) < 2.0:
			c.queue_free()


func _save(name: String) -> void:
	var img: Image = get_tree().root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(OUT_DIR + "/" + name)
	var err: int = img.save_png(path)
	print("SCREENSHOT: %s %dx%d err=%d" % [path, img.get_width(), img.get_height(), err])
