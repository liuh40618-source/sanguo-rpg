extends Node
## 入口：标题画面 -> 游戏世界 -> 结局 -> 回到标题。

var world: World = null
var title_layer: CanvasLayer = null


func _ready() -> void:
	Game.main = self
	Game.ui = UI.new()
	add_child(Game.ui)
	Game.battle = Battle.new()
	add_child(Game.battle)
	await get_tree().process_frame
	Game.ui.fade_rect.color = Color(0, 0, 0, 1)
	await Game.ui.fade_to(0.0, 0.3)
	# RPG 主流程：标题 -> 走格子探索 -> 对话 / 遇敌 -> 回合战斗。
	# 治政、粮道、章节门控、演义关继续作为叠加层留在世界与战斗里。
	to_title()


# ------------------------------------------------------------ 标题
func _build_title() -> void:
	_clear_title()
	title_layer = CanvasLayer.new()
	title_layer.layer = 5
	add_child(title_layer)
	var root := Control.new()
	root.theme = Game.ui_theme
	title_layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bands := [[0, 70, Color(0.16, 0.12, 0.28)], [70, 50, Color(0.5, 0.28, 0.36)], [120, 40, Color(0.92, 0.55, 0.34)]]
	for b in bands:
		var r := ColorRect.new()
		r.position = Vector2(0, b[0])
		r.size = Vector2(320, b[1])
		r.color = b[2]
		root.add_child(r)
	var sun := ColorRect.new()
	sun.position = Vector2(140, 100)
	sun.size = Vector2(40, 20)
	sun.color = Color(1.0, 0.85, 0.5)
	root.add_child(sun)
	var grass := TextureRect.new()
	var at := AtlasTexture.new()
	at.atlas = load("res://assets/tiles/floors.png")
	at.region = Rect2(32, 160, 16, 16)
	grass.texture = at
	grass.stretch_mode = TextureRect.STRETCH_TILE
	grass.position = Vector2(0, 150)
	grass.size = Vector2(320, 30)
	root.add_child(grass)
	var title := UI.make_label("三国结义", Vector2(0, 14), 34, Color(1.0, 0.88, 0.45))
	title.size = Vector2(320, 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color(0.25, 0.08, 0.05))
	title.add_theme_constant_override("outline_size", 4)
	root.add_child(title)
	var sub := UI.make_label("—— 黄 巾 之 乱 ——", Vector2(0, 58), 12, Color(0.95, 0.9, 0.8))
	sub.size = Vector2(320, 16)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(sub)
	# 三兄弟立绘
	var xs := [112, 156, 200]
	var heroes := ["liubei", "guanyu", "zhangfei"]
	for i in 3:
		var d: Dictionary = DB.HEROES[heroes[i]]
		var s := Sprite2D.new()
		s.texture = load("res://assets/chars/%s.png" % d["sheet"])
		s.region_enabled = true
		var x0: int = (int(d["idx"]) % 4) * 48
		var y0: int = floori(int(d["idx"]) / 4.0) * 80
		s.region_rect = Rect2(x0 + 16, y0, 16, 20)
		s.centered = false
		s.offset = Vector2(-8, -20)
		s.scale = Vector2(2, 2)
		s.position = Vector2(xs[i] + 8, 156)
		root.add_child(s)
	var hint := UI.make_label("方向键/WASD 移动　Z/空格 确认　X 取消　M 菜单", Vector2(0, 166), 9, Color(0.1, 0.12, 0.1))
	hint.size = Vector2(320, 14)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(hint)


func _clear_title() -> void:
	if title_layer != null:
		title_layer.queue_free()
		title_layer = null


func to_title() -> void:
	if Game.ui != null:
		Game.ui.set_quest("")
		Game.ui.show_gold(false)
	if world != null:
		world.queue_free()
		world = null
	Game.busy = true
	_build_title()
	await Game.ui.fade_to(0.0, 0.4)
	var skip_privacy: bool = OS.get_cmdline_user_args().has("--skip-privacy")
	if not skip_privacy and not _privacy_accepted():
		await _show_compliance()
	while true:
		var pick: int = await Game.ui.choose(["新游戏", "继续", "退出"], -2, Vector2(122, 84))
		if pick == 0:
			await _start_new()
			return
		elif pick == 1:
			if Game.load_game():
				await _start_loaded()
				return
			await Game.ui.toast("没有找到存档。")
		else:
			get_tree().quit()
			return


# ------------------------------------------------------------ 隐私与适龄提示
const PRIVACY_FLAG := "user://privacy_accepted_v1.txt"


func _privacy_accepted() -> bool:
	return FileAccess.file_exists(PRIVACY_FLAG)


func _mark_privacy_accepted() -> void:
	var f := FileAccess.open(PRIVACY_FLAG, FileAccess.WRITE)
	if f != null:
		f.store_string("1")
		f.close()


func _show_compliance() -> void:
	await Game.ui.say([
		"隐私政策与适龄提示\n《三国结义》是单机离线游戏，不联网，不收集或上传个人信息，不含内购。",
		"适龄提示：12+。未成年人请在监护人指导下游戏，单次连续游玩不宜超过 60 分钟，注意休息。",
		"点击继续即表示你已阅读并同意本隐私政策与健康提示。",
	])
	_mark_privacy_accepted()


func _enter_world() -> void:
	_clear_title()
	world = World.new()
	add_child(world)
	world.load_map(Game.map_id, Vector2i(Game.px, Game.py), Game.pdir)
	# 左上角资源栏默认隐藏，只在打开菜单/商店时显示。
	Game.ui.show_gold(false)


func _start_new() -> void:
	await Game.ui.fade_to(1.0, 0.4)
	Game.new_game()
	_enter_world()
	await Game.ui.fade_to(0.0, 0.5)
	await Game.ui.say(DB.TEXT["intro"])
	await Game.wait_frames(2)
	Game.busy = false


func _start_loaded() -> void:
	await Game.ui.fade_to(1.0, 0.4)
	_enter_world()
	await Game.ui.fade_to(0.0, 0.5)
	await Game.wait_frames(2)
	Game.busy = false


# ------------------------------------------------------------ 结局与章节衔接
func play_ending() -> void:
	Game.busy = true
	Game.set_flag("cleared")
	Game.save_game()
	await _show_final_screen("ending", "—— 三国结义 · 完 ——")
	# 第一章不再自动跳章：回到大营，运粮两趟后自己开铁门进第二章。
	Game.busy = true
	await Game.ui.fade_to(1.0, 0.4)
	_enter_world()
	Game.ui.set_quest("目标：运粮两趟，再开黄巾大营中央的关东门")
	await Game.ui.fade_to(0.0, 0.5)
	await Game.ui.say(DB.TEXT["gate_locked"])
	await Game.wait_frames(2)
	Game.busy = false


func play_chapter2_ending() -> void:
	Game.busy = true
	Game.set_flag("all_clear")
	Game.save_game()
	await _show_final_screen("chapter2_ending", "—— 三国结义 · 第二章 完 ——")
	to_title()


func _show_final_screen(text_id: String, header: String) -> void:
	Game.ui.set_quest("")
	await Game.ui.fade_to(1.0, 0.8)
	if world != null:
		world.queue_free()
		world = null
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	var root := Control.new()
	root.theme = Game.ui_theme
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.08)
	bg.size = Vector2(320, 180)
	root.add_child(bg)
	await Game.ui.fade_to(0.0, 0.6)
	await Game.ui.say(DB.TEXT[text_id])
	var lines := "%s\n\n通关时间  %s\n行走步数  %d\n" % [header, Game.fmt_time(), Game.steps]
	for u in Game.party:
		lines += "%s  Lv%d\n" % [u["name"], u["level"]]
	var lab := UI.make_label(lines, Vector2(0, 22), 12, Color(1.0, 0.92, 0.6))
	lab.size = Vector2(320, 130)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(lab)
	var tip := UI.make_label("按确认键继续", Vector2(0, 160), 10, UI.COL_DIM)
	tip.size = Vector2(320, 14)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(tip)
	await Game.wait_confirm()
	await Game.ui.fade_to(1.0, 0.5)
	layer.queue_free()


func _start_chapter2() -> void:
	Game.set_flag("chapter2")
	Game.map_id = "alliance"
	Game.px = 12
	Game.py = 15
	Game.pdir = 3
	Game.heal_party()
	Game.save_game()
	await Game.ui.fade_to(0.0, 0.4)
	await Game.ui.say(DB.TEXT["chapter2_intro"])
	await Game.ui.fade_to(1.0, 0.4)
	_enter_world()
	await Game.ui.fade_to(0.0, 0.5)
	await Game.wait_frames(2)
	Game.busy = false
