extends Node
## 新版战斗 HUD 的指令卡布局与输入回归。无头场景运行：
## godot --headless --path . tools/battle_ui_verify_scene.tscn

var failed: bool = false
var battle: Battle = null


func _ready() -> void:
	battle = Battle.new()
	add_child(battle)
	battle.root.visible = true
	await get_tree().process_frame

	# 2x2 主指令：右移一格后确认，应返回 1，且四张卡都在右侧指令区内。
	_press_right_and_confirm()
	var pick: int = await battle._grid(["战斗", "队伍", "道具", "撤退"], 2, Vector2(162, 6), Vector2(76, 20), false)
	if pick != 1:
		_fail("主指令右移确认应返回 1，实际 %d" % pick)
	var cards: Array = _cards()
	if cards.size() != 4:
		_fail("主指令卡数量应为 4，实际 %d" % cards.size())
	for c in cards:
		_check_inside(c, "主指令")
	_ok("BATTLE_UI_GRID 主指令 2x2 卡片布局与右移确认 OK")

	# 3 列换人：确认第一项，应返回 0，且第三张卡不越界。
	_press_confirm()
	var pick3: int = await battle._grid(["刘备", "关羽", "张飞"], 3, Vector2(162, 16), Vector2(52, 20), true)
	if pick3 != 0:
		_fail("3 列换人确认应返回 0，实际 %d" % pick3)
	var cards3: Array = _cards()
	if cards3.size() != 3:
		_fail("3 列换人卡数量应为 3，实际 %d" % cards3.size())
	for c in cards3:
		_check_inside(c, "换人")
	_ok("BATTLE_UI_GRID 3 列换人卡片布局与确认 OK")

	# 普通战与演义战的 HUD 刷新不应报错。
	Game.party = [DB.make_unit("liubei", 3, true)]
	battle.enemies = [DB.make_unit("yt_soldier", 4, false)]
	battle.e_i = 0
	battle.p_i = 0
	battle.opts = {"wild": true, "title": "黄巾贼"}
	battle.romance = false
	battle.battle_round = 0
	battle._show_enemy(battle.enemies[0])
	battle._show_player(Game.party[0])
	battle._refresh_boxes(false)
	battle._refresh_header()
	if not battle.battle_header.text.contains("黄巾贼") or not battle.battle_header.text.contains("第1回合"):
		_fail("普通战标题栏内容错误: %s" % battle.battle_header.text)
	_ok("BATTLE_UI_HUD 普通战标题/战报卡刷新 OK")

	battle.romance = true
	battle.romance_stage = "hulao"
	battle.romance_advisor = ""
	battle.romance_relation = 0
	battle.ally_morale = 62
	battle.foe_morale = 85
	battle.siege_ready = false
	Game.econ = Econ.make()
	battle._refresh_romance()
	var supply: Label = battle.romance_labels["supply"]
	if not supply.text.contains("粮") or not supply.text.contains("合围"):
		_fail("演义战粮草/决战状态缺失: %s" % supply.text)
	if not (battle.romance_labels["ally_bar"] as Control).visible:
		_fail("演义战士气条未显示")
	_ok("BATTLE_UI_HUD 演义战士气/粮草/决战状态 OK")

	if failed:
		print("BATTLE_UI_VERIFY: FAIL")
		get_tree().quit(1)
	else:
		print("BATTLE_UI_VERIFY: PASS")
		get_tree().quit(0)


func _press_right_and_confirm() -> void:
	await get_tree().process_frame
	Input.action_press("right")
	await get_tree().process_frame
	Input.action_release("right")
	await get_tree().process_frame
	Input.action_press("confirm")
	await get_tree().process_frame
	Input.action_release("confirm")


func _press_confirm() -> void:
	await get_tree().process_frame
	Input.action_press("confirm")
	await get_tree().process_frame
	Input.action_release("confirm")


func _cards() -> Array:
	var out: Array = []
	for c in battle.cmd_box.get_children():
		if c is Panel:
			out.append(c)
	return out


func _check_inside(c: Control, tag: String) -> void:
	if c.position.x < 158.0 or c.position.x + c.size.x > 316.0:
		_fail("%s卡片横向越界: x=%.1f w=%.1f" % [tag, c.position.x, c.size.x])
	if c.position.y < 4.0 or c.position.y + c.size.y > 44.0:
		_fail("%s卡片纵向越界: y=%.1f h=%.1f" % [tag, c.position.y, c.size.y])


func _ok(msg: String) -> void:
	print(msg)


func _fail(msg: String) -> void:
	failed = true
	print("BATTLE_UI_FAIL: " + msg)
