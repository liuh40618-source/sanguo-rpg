extends Node
## 验证 Nikoichu CC0 技能图标接入：文件完整性、映射覆盖、纹理可加载、UI 不崩溃。

var failed: bool = false


func _ready() -> void:
	await _verify()
	_finish()


func _verify() -> void:
	# 1) 素材目录与索引
	var dir := DirAccess.open("res://assets/nikoichu")
	if dir == null:
		_fail("缺少 assets/nikoichu 目录")
		return
	var png_count: int = 0
	for f in dir.get_files():
		if f.ends_with(".png"):
			png_count += 1
	if png_count < 380:
		_fail("图标数量不足：%d" % png_count)
	print("ICON_FILES: %d" % png_count)

	# 2) 映射覆盖全部技能
	var skill_total: int = DB.SKILLS.size()
	var mapped: int = 0
	var missing: Array = []
	for sid in DB.SKILLS.keys():
		if not DB.SKILL_ICONS.has(sid):
			missing.append(sid)
			continue
		if String(DB.SKILL_ICONS[sid]) == "":
			missing.append(sid)
			continue
		mapped += 1
	if not missing.is_empty():
		_fail("技能缺少图标映射：%s" % str(missing))
	print("ICON_MAP: %d/%d" % [mapped, skill_total])

	# 3) 每个映射的纹理必须真实可加载
	var bad: Array = []
	for sid in DB.SKILL_ICONS.keys():
		var slug := String(DB.SKILL_ICONS[sid])
		var path := "res://assets/nikoichu/%s.png" % slug
		if not ResourceLoader.exists(path):
			bad.append(sid)
			continue
		var tex: Texture2D = Icons.skill_tex(sid)
		if tex == null:
			bad.append(sid)
			continue
		if tex.get_width() != 16 or tex.get_height() != 16:
			bad.append("%s:%dx%d" % [sid, tex.get_width(), tex.get_height()])
	if not bad.is_empty():
		_fail("图标纹理异常：%s" % str(bad))
	print("ICON_TEX: all 16x16 loadable")

	# 4) 缺图时必须安全返回 null，不能抛错
	if Icons.get_tex("this-icon-does-not-exist") != null:
		_fail("缺失图标应返回 null")
	if Icons.skill_tex("no_such_skill") != null:
		_fail("未知技能应返回 null")

	# 5) 实际构建 UI：状态面板与战斗技能菜单要能挂上图标
	Game.new_game()
	Game.add_hero("guanyu", 9)
	Game.add_hero("zhangfei", 9)
	var ui := UI.new()
	var battle := Battle.new()
	get_tree().root.add_child.call_deferred(ui)
	get_tree().root.add_child.call_deferred(battle)
	await get_tree().process_frame
	await get_tree().process_frame
	Game.ui = ui
	Game.battle = battle
	ui.show_gold(true)
	ui.set_quest("测试任务")
	if ui.quest_label == null:
		_fail("任务提示未初始化")
	ui.show_gold(false)
	# 状态面板挂图标：直接调用内部方法验证控件树不报错
	ui._open_card()
	ui._close_card()
	if battle.root == null:
		_fail("战斗 UI 未初始化")

	# 6) 图标控件构造
	var tr := Icons.make_icon("broadsword-1-bit-icon", 16)
	if tr.texture == null:
		_fail("make_icon 未能加载纹理")
	if tr.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST:
		_fail("图标未使用最近邻采样，放大后会糊")
	tr.queue_free()
	print("ICON_UI: controls built OK")


func _fail(msg: String) -> void:
	failed = true
	push_error(msg)


func _finish() -> void:
	if failed:
		print("ICON_VERIFY: FAIL")
	else:
		print("ICON_VERIFY: PASS")
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(1 if failed else 0)
