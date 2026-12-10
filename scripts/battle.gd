class_name Battle
extends CanvasLayer
## 回合制战斗。寻常遭遇沿用经典 1v1 骨架；options.mode="romance" 时切换为
## 演义样板战「三英战吕布」：士气、粮草、合围。用 await 顺序写流程：run() 返回 "win" / "lose" / "run"。

const SW := 320
const SH := 180
const ENEMY_FEET := Vector2(250, 88)
const PLAYER_FEET := Vector2(130, 126)

var root: Control
var enemy_sprite: Sprite2D
var player_sprite: Sprite2D
var msg_label: Label
var cmd_box: Control
var battle_header: Label
var e_name: Label
var e_tag: Label
var e_hp: Label
var e_bar: Control
var p_name: Label
var p_tag: Label
var p_hp: Label
var p_bar: Control
var p_exp: Control

var enemies: Array = []
var e_i: int = 0
var p_i: int = 0
var opts: Dictionary = {}
var participated: Dictionary = {}
var total_gold: int = 0
var mob_tex: Texture2D = null
var anim_t: float = 0.0
var battle_round: int = 0

# ---- 演义样板战（虎牢关）----
# 士气条与粮草条挂在战场空处，不挤占下方指令框。
var romance: bool = false
var ally_morale: int = 60
var foe_morale: int = 85
var romance_round: int = 0
var siege_ready: bool = false
var rally_used: int = 0
var tactic_used: int = 0
var romance_labels: Dictionary = {}
var romance_stage: String = "hulao"
var romance_advisor: String = ""
var romance_relation: int = 0


func _ready() -> void:
	layer = 20
	root = Control.new()
	root.theme = Game.ui_theme
	root.visible = false
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 暮色战场：三段天幕、远山剪影、草地与站台，替代原来的纯色背景。
	var sky_top := ColorRect.new()
	sky_top.color = Color(0.10, 0.14, 0.28)
	sky_top.size = Vector2(SW, 44)
	root.add_child(sky_top)
	var sky_mid := ColorRect.new()
	sky_mid.color = Color(0.36, 0.29, 0.42)
	sky_mid.position = Vector2(0, 40)
	sky_mid.size = Vector2(SW, 26)
	root.add_child(sky_mid)
	var sky_low := ColorRect.new()
	sky_low.color = Color(0.76, 0.44, 0.34)
	sky_low.position = Vector2(0, 60)
	sky_low.size = Vector2(SW, 18)
	root.add_child(sky_low)
	var sun := ColorRect.new()
	sun.position = Vector2(246, 18)
	sun.size = Vector2(22, 12)
	sun.color = Color(1.0, 0.86, 0.55, 0.9)
	root.add_child(sun)
	root.add_child(_ridge([Vector2(0, 66), Vector2(38, 48), Vector2(76, 66), Vector2(118, 44), Vector2(160, 66), Vector2(208, 50), Vector2(260, 66), Vector2(320, 52), Vector2(320, 78), Vector2(0, 78)], Color(0.18, 0.20, 0.30)))
	root.add_child(_ridge([Vector2(0, 74), Vector2(54, 60), Vector2(108, 74), Vector2(168, 58), Vector2(230, 74), Vector2(286, 62), Vector2(320, 72), Vector2(320, 84), Vector2(0, 84)], Color(0.13, 0.26, 0.25)))
	var grass := TextureRect.new()
	var at := AtlasTexture.new()
	at.atlas = load("res://assets/tiles/floors.png")
	at.region = Rect2(32, 160, 16, 16)
	grass.texture = at
	grass.stretch_mode = TextureRect.STRETCH_TILE
	grass.position = Vector2(0, 72)
	grass.size = Vector2(SW, 60)
	root.add_child(grass)
	var soil := ColorRect.new()
	soil.position = Vector2(0, 126)
	soil.size = Vector2(SW, 6)
	soil.color = Color(0.16, 0.12, 0.10, 0.65)
	root.add_child(soil)
	root.add_child(_platform(Vector2(250, 88), 48, 10, Color(0.10, 0.16, 0.12, 0.92)))
	root.add_child(_platform(Vector2(130, 124), 48, 10, Color(0.10, 0.16, 0.12, 0.92)))

	enemy_sprite = Sprite2D.new()
	enemy_sprite.centered = false
	enemy_sprite.region_enabled = true
	root.add_child(enemy_sprite)
	player_sprite = Sprite2D.new()
	player_sprite.centered = false
	player_sprite.region_enabled = true
	root.add_child(player_sprite)

	# 敌方战报卡：名字、兵种/状态、体力数值与血条。
	var ep := UI.make_panel(Vector2(6, 6), Vector2(136, 48), Color(0.04, 0.06, 0.12, 0.94))
	root.add_child(ep)
	var e_acc := ColorRect.new()
	e_acc.size = Vector2(136, 2)
	e_acc.color = UI.COL_GOLD
	ep.add_child(e_acc)
	e_name = UI.make_label("", Vector2(6, 3), 11, Color(1.0, 0.9, 0.65))
	ep.add_child(e_name)
	e_hp = UI.make_label("", Vector2(88, 4), 9, UI.COL_DIM)
	ep.add_child(e_hp)
	e_tag = UI.make_label("", Vector2(6, 16), 9, Color(0.75, 0.82, 0.9))
	ep.add_child(e_tag)
	e_bar = UI.make_bar(Vector2(6, 28), 124, 7)
	ep.add_child(e_bar)

	# 我方战报卡：体力、经验双条，演义士气另附。
	var pp := UI.make_panel(Vector2(168, 84), Vector2(148, 48), Color(0.04, 0.06, 0.12, 0.94))
	root.add_child(pp)
	var p_acc := ColorRect.new()
	p_acc.size = Vector2(148, 2)
	p_acc.color = UI.COL_GOLD
	pp.add_child(p_acc)
	p_name = UI.make_label("", Vector2(6, 3), 11, Color(1.0, 0.9, 0.65))
	pp.add_child(p_name)
	p_hp = UI.make_label("", Vector2(96, 4), 9, UI.COL_DIM)
	pp.add_child(p_hp)
	p_tag = UI.make_label("", Vector2(6, 15), 9, Color(0.75, 0.82, 0.9))
	pp.add_child(p_tag)
	p_bar = UI.make_bar(Vector2(6, 26), 136, 6)
	pp.add_child(p_bar)
	p_exp = UI.make_bar(Vector2(6, 34), 136, 3)
	pp.add_child(p_exp)
	(p_exp.get_node("fill") as ColorRect).color = Color(0.4, 0.6, 1.0)

	# 底部指挥台：左侧战报，右侧指令卡区，两区互不遮挡。
	var cp := UI.make_panel(Vector2(0, 132), Vector2(SW, 48), Color(0.03, 0.05, 0.11, 0.97))
	root.add_child(cp)
	var cp_top := ColorRect.new()
	cp_top.size = Vector2(SW, 1)
	cp_top.color = UI.COL_GOLD
	cp.add_child(cp_top)
	var lp := UI.make_panel(Vector2(4, 4), Vector2(150, 40), Color(0.06, 0.08, 0.14, 0.95))
	cp.add_child(lp)
	# 关卡名与回合数放在战报栏顶部，避免压住敌将立绘。
	battle_header = UI.make_label("", Vector2(4, 1), 8, UI.COL_GOLD)
	lp.add_child(battle_header)
	msg_label = UI.make_label("", Vector2(4, 11), 10, UI.COL_TEXT)
	msg_label.size = Vector2(142, 27)
	msg_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	lp.add_child(msg_label)
	var rp := UI.make_panel(Vector2(158, 4), Vector2(158, 40), Color(0.06, 0.08, 0.14, 0.95))
	cp.add_child(rp)
	cmd_box = Control.new()
	cmd_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cp.add_child(cmd_box)

	# 演义战专用：左侧窄栏放士气双条与粮草/兵力/决战提示，避开双方立绘。
	var mb := UI.make_panel(Vector2(4, 56), Vector2(86, 32), Color(0.04, 0.06, 0.12, 0.90))
	root.add_child(mb)
	var ally_tag := UI.make_label("我军士气", Vector2(4, 1), 8, UI.COL_GOLD)
	mb.add_child(ally_tag)
	var ally_bar := UI.make_bar(Vector2(4, 11), 78, 4)
	mb.add_child(ally_bar)
	var foe_tag := UI.make_label("敌军士气", Vector2(4, 16), 8, Color(1.0, 0.72, 0.62))
	mb.add_child(foe_tag)
	var foe_bar := UI.make_bar(Vector2(4, 26), 78, 4)
	mb.add_child(foe_bar)
	var supply_bg := UI.make_panel(Vector2(4, 88), Vector2(86, 44), Color(0.04, 0.06, 0.12, 0.90))
	root.add_child(supply_bg)
	var supply_lab := UI.make_label("", Vector2(3, 2), 7, UI.COL_DIM)
	supply_lab.size = Vector2(80, 40)
	supply_lab.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	supply_bg.add_child(supply_lab)
	romance_labels = {
		"ally": ally_tag, "foe": foe_tag, "supply": supply_lab, "supply_bg": supply_bg,
		"morale_bg": mb, "ally_bar": ally_bar, "foe_bar": foe_bar,
	}
	for lab in romance_labels.values():
		lab.visible = false


func _ridge(points: Array, color: Color) -> Polygon2D:
	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	for v in points:
		pts.append(v)
	poly.polygon = pts
	poly.color = color
	return poly


func _platform(center: Vector2, rx: float, ry: float, color: Color = Color(0.25, 0.5, 0.3, 0.9)) -> Polygon2D:
	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	poly.polygon = pts
	poly.color = color
	return poly


func _process(delta: float) -> void:
	if not root.visible:
		return
	anim_t += delta
	if mob_tex != null and enemy_sprite.region_enabled and enemy_sprite.get_meta("mob", false):
		var f := int(anim_t * 5.0) % 4
		enemy_sprite.region_rect = Rect2(f * 32, 0, 32, 32)


# ------------------------------------------------------------ 精灵
func _show_enemy(u: Dictionary) -> void:
	var sc: float = 3.0
	if u["hero"]:
		var d: Dictionary = DB.HEROES[u["id"]]
		enemy_sprite.texture = load("res://assets/chars/%s.png" % d["sheet"])
		var x0: int = (int(d["idx"]) % 4) * 48
		var y0: int = floori(int(d["idx"]) / 4.0) * 80
		enemy_sprite.region_rect = Rect2(x0 + 16, y0, 16, 20)
		enemy_sprite.offset = Vector2(-8, -20)
		enemy_sprite.set_meta("mob", false)
		enemy_sprite.flip_h = false
		sc = 4.0
	else:
		var d2: Dictionary = DB.ENEMIES[u["id"]]
		mob_tex = load("res://assets/mobs/%s.png" % d2["mob"])
		enemy_sprite.texture = mob_tex
		enemy_sprite.region_rect = Rect2(0, 0, 32, 32)
		enemy_sprite.offset = Vector2(-16, -32)
		enemy_sprite.set_meta("mob", true)
		enemy_sprite.flip_h = true
		# 战场高度只有 132px，限制怪物放大倍数，避免头顶被屏幕裁掉。
		sc = minf(float(d2["scale"]), 2.6)
	enemy_sprite.scale = Vector2(sc, sc)
	enemy_sprite.position = ENEMY_FEET
	enemy_sprite.modulate = Color(1, 1, 1, 1)
	enemy_sprite.visible = true


func _show_player(u: Dictionary) -> void:
	var d: Dictionary = DB.HEROES[u["id"]]
	player_sprite.texture = load("res://assets/chars/%s.png" % d["sheet"])
	var x0: int = (int(d["idx"]) % 4) * 48
	var y0: int = floori(int(d["idx"]) / 4.0) * 80
	player_sprite.region_rect = Rect2(x0 + 16, y0 + 60, 16, 20)   # 第 4 行 = 背面
	player_sprite.offset = Vector2(-8, -20)
	player_sprite.scale = Vector2(4, 4)
	player_sprite.position = PLAYER_FEET
	player_sprite.modulate = Color(1, 1, 1, 1)
	player_sprite.visible = true


func _enemy() -> Dictionary:
	return enemies[e_i]


func _player() -> Dictionary:
	return Game.party[p_i]


func _refresh_boxes(animate: bool = true) -> void:
	var e := _enemy()
	var e_st: Dictionary = e.get("status", {})
	var e_poison: int = int(e_st.get("poison", 0))
	e_name.text = " %s Lv%d" % [e["name"], e["level"]]
	e_tag.text = " [%s]%s" % [e["type"], "  中毒" if e_poison > 0 else ""]
	e_hp.text = " %d/%d" % [e["hp"], e["maxhp"]]
	_set_bar(e_bar, float(e["hp"]) / float(e["maxhp"]), animate)
	var p := _player()
	var p_st: Dictionary = p.get("status", {})
	var p_poison: int = int(p_st.get("poison", 0))
	p_name.text = " %s Lv%d" % [p["name"], p["level"]]
	p_tag.text = " [%s]%s" % [p["type"], "  中毒" if p_poison > 0 else ""]
	p_hp.text = " %d/%d" % [p["hp"], p["maxhp"]]
	_set_bar(p_bar, float(p["hp"]) / float(p["maxhp"]), animate)
	UI.set_bar(p_exp, float(p["exp"]) / float(DB.exp_need(int(p["level"]))))


func _refresh_header() -> void:
	var title: String = String(opts.get("title", "遭遇"))
	if romance:
		title = String(DB.ROMANCE_STAGES[romance_stage].get("name", "演义战"))
	var rnd: int = romance_round + 1 if romance else battle_round + 1
	battle_header.text = " %s  ·  第%d回合" % [title, rnd]


func _set_bar(bar: Control, ratio: float, animate: bool) -> void:
	if not animate:
		UI.set_bar(bar, ratio)
		bar.set_meta("ratio", ratio)
		return
	var from: float = float(bar.get_meta("ratio", ratio))
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: UI.set_bar(bar, v), from, ratio, 0.45)
	bar.set_meta("ratio", ratio)


# ------------------------------------------------------------ 演义战状态显示
func _refresh_romance() -> void:
	if not romance:
		return
	var al: Label = romance_labels["ally"]
	var fl: Label = romance_labels["foe"]
	var sl: Label = romance_labels["supply"]
	al.text = " 我军士气 %d" % ally_morale
	al.add_theme_color_override("font_color", UI.COL_GOLD if ally_morale >= 35 else Color(1.0, 0.4, 0.35))
	var foe_name: String = "敌军"
	if not enemies.is_empty():
		foe_name = String(_enemy()["name"])
	fl.text = " %s军士气 %d" % [foe_name, foe_morale]
	fl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.62) if foe_morale >= 35 else Color(0.55, 0.95, 0.6))
	var stage: Dictionary = DB.ROMANCE_STAGES.get(romance_stage, DB.ROMANCE_STAGES["hulao"])
	var finale: String = String(stage.get("finale", "合围"))
	var rel_txt: String = ""
	if romance_advisor != "":
		rel_txt = " %s关系%d" % [String(DB.ADVISORS.get(romance_advisor, "军师")), romance_relation]
	var txt: String = " 粮 %d  兵 %d\n %s·%s" % [
		int(Game.econ.get("food", 0)), int(Game.econ.get("troops", 0)),
		finale, "就绪" if siege_ready else "未成"]
	if rel_txt != "":
		txt += "\n" + rel_txt
	sl.text = txt
	var ab: Control = romance_labels["ally_bar"]
	var fb: Control = romance_labels["foe_bar"]
	UI.set_bar(ab, float(ally_morale) / 100.0)
	UI.set_bar(fb, float(foe_morale) / 100.0)
	(ab.get_node("fill") as ColorRect).color = Color(1.0, 0.82, 0.35)
	(fb.get_node("fill") as ColorRect).color = Color(0.95, 0.45, 0.42)
	for lab in romance_labels.values():
		lab.visible = true


func _romance_join_count() -> int:
	var n := 0
	for i in mini(3, Game.party.size()):
		if participated.has(i) and int(Game.party[i]["hp"]) > 0:
			n += 1
	return n


func _update_siege() -> void:
	if not romance or siege_ready:
		return
	var stage: Dictionary = DB.ROMANCE_STAGES.get(romance_stage, DB.ROMANCE_STAGES["hulao"])
	var need_join: int = int(stage.get("finale_join", 3))
	var need_round: int = int(stage.get("finale_round", 3))
	if _romance_join_count() >= need_join and romance_round >= need_round:
		siege_ready = true
		await _msg("%s时机已至——可以发动%s了！" % [
			DB.ROMANCE_STAGES[romance_stage]["name"], String(stage.get("finale", "合围"))], 1.0)
		_refresh_romance()


# ------------------------------------------------------------ 消息 / 菜单
func _msg(text: String, secs: float = 1.0) -> void:
	_clear_cmd()
	msg_label.visible = true
	msg_label.text = " " + text
	var t := 0.0
	await get_tree().process_frame
	while t < secs:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 0.3 and Input.is_action_just_pressed("confirm"):
			break


func _msgs(list: Array, secs: float = 1.0) -> void:
	for m in list:
		await _msg(str(m), secs)


func _clear_cmd() -> void:
	for c in cmd_box.get_children():
		c.queue_free()


func _style_cards(cards: Array, selected: int) -> void:
	for i in cards.size():
		var card: Panel = cards[i]
		var on: bool = i == selected
		var bg: Color = Color(0.20, 0.17, 0.09, 0.98) if on else Color(0.05, 0.07, 0.13, 0.95)
		var border: Color = UI.COL_GOLD if on else Color(0.32, 0.36, 0.46)
		card.add_theme_stylebox_override("panel", UI.panel_style(bg, border))


func _grid(labels: Array, cols: int, origin: Vector2, cell: Vector2, cancel_ok: bool, on_move: Callable = Callable()) -> int:
	_clear_cmd()
	var n: int = labels.size()
	var rows: int = maxi(1, ceili(float(n) / float(cols)))
	# 指令区可用高度固定，按行数压缩卡距，避免最后一排掉出屏幕。
	var avail: float = 44.0 - origin.y
	var spacing: float = minf(cell.y, avail / float(rows))
	if spacing < 11.0:
		spacing = 11.0
	var card_h: float = spacing - 2.0
	var fs: int = 11
	if cols >= 3:
		fs = 9
	elif spacing < 16.0:
		fs = 8
	elif spacing < 19.0:
		fs = 9
	var cards: Array = []
	for i in n:
		var pos: Vector2 = origin + Vector2((i % cols) * cell.x, floori(i / float(cols)) * spacing)
		var card := Panel.new()
		card.position = pos
		card.size = Vector2(cell.x - 4.0, card_h)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cmd_box.add_child(card)
		cards.append(card)
		var lab := UI.make_label(" " + str(labels[i]), pos + Vector2(7, 0), fs, UI.COL_TEXT)
		cmd_box.add_child(lab)
	var idx := 0
	_style_cards(cards, idx)
	if on_move.is_valid():
		on_move.call(idx)
	var result := -2
	Game.clear_nav()
	while result == -2:
		await get_tree().process_frame
		var moved := false
		if Game.nav_pressed("left") and idx % cols > 0:
			idx -= 1
			moved = true
		elif Game.nav_pressed("right") and idx % cols < cols - 1 and idx + 1 < n:
			idx += 1
			moved = true
		elif Game.nav_pressed("up") and idx - cols >= 0:
			idx -= cols
			moved = true
		elif Game.nav_pressed("down") and idx + cols < n:
			idx += cols
			moved = true
		elif Game.nav_pressed("page_up") and idx - cols * 2 >= 0:
			idx -= cols * 2
			moved = true
		elif Game.nav_pressed("page_down") and idx + cols * 2 < n:
			idx += cols * 2
			moved = true
		elif Input.is_action_just_pressed("confirm"):
			result = idx
		elif Input.is_action_just_pressed("cancel") and cancel_ok:
			result = -1
		if moved:
			_style_cards(cards, idx)
			if on_move.is_valid():
				on_move.call(idx)
	Game.clear_nav()
	return result


# ------------------------------------------------------------ 主流程
func run(foes: Array, options: Dictionary) -> String:
	enemies = foes
	opts = options
	e_i = 0
	total_gold = 0
	battle_round = 0
	romance = String(opts.get("mode", "")) == "romance"
	if romance:
		romance_stage = String(opts.get("stage", "hulao"))
		if not DB.ROMANCE_STAGES.has(romance_stage):
			romance_stage = "hulao"
		var stage_def: Dictionary = DB.ROMANCE_STAGES[romance_stage]
		romance_advisor = String(stage_def.get("advisor", ""))
		romance_relation = Game.advisor_relation(romance_advisor)
		var start: Dictionary = Econ.romance_start(Game.econ)
		ally_morale = int(start["morale"])
		foe_morale = int(start["foe_morale"])
		romance_round = 0
		siege_ready = false
		rally_used = 0
		tactic_used = 0
		_refresh_romance()
	var wild: bool = opts.get("wild", false)
	for u in Game.party:
		Game.reset_stages(u)
	p_i = Game.first_alive()
	participated = {p_i: true}

	await Game.ui.fade_to(1.0, 0.25, Color(1, 1, 1))
	root.visible = true
	_show_enemy(_enemy())
	_show_player(_player())
	_refresh_boxes(false)
	_refresh_header()
	_clear_cmd()
	msg_label.text = ""
	await Game.ui.fade_to(0.0, 0.25)
	if wild:
		await _msg("野外遭遇了 %s！" % _enemy()["name"])
	elif opts.get("friendly", false):
		await _msg("%s 要与你切磋！" % opts.get("title", "对手"))
	else:
		await _msg("%s 的 %s 出阵了！" % [opts.get("title", "敌将"), _enemy()["name"]])
	if romance:
		var intro_key: String = String(DB.ROMANCE_STAGES[romance_stage].get("intro", "romance_intro"))
		await _msgs(DB.TEXT.get(intro_key, DB.TEXT["romance_intro"]), 1.0)
	await _msg("上吧，%s！" % _player()["name"], 0.7)

	var result := ""
	while result == "":
		var act: Dictionary = await _player_choose()
		var outcome: String = await _resolve_turn(act)
		if outcome != "":
			result = outcome

	# 收尾
	if result == "win" and not opts.get("friendly", false) and total_gold > 0:
		Game.gold += total_gold
		await _msg("缴获了 %d 金！" % total_gold)
	await Game.ui.fade_to(1.0, 0.25)
	root.visible = false
	_clear_cmd()
	for lab in romance_labels.values():
		lab.visible = false
	romance = false
	for u in Game.party:
		Game.reset_stages(u)
	await Game.ui.fade_to(0.0, 0.25)
	return result


func _player_choose() -> Dictionary:
	if romance:
		return await _romance_choose()
	while true:
		msg_label.visible = true
		msg_label.text = " %s 要怎么做？" % _player()["name"]
		var main_pick: int = await _grid(["战斗", "队伍", "道具", "撤退"], 2, Vector2(162, 6), Vector2(76, 20), false)
		msg_label.visible = true
		match main_pick:
			0:
				var act := await _choose_skill()
				if not act.is_empty():
					return act
			1:
				var sw: int = await _choose_switch(true)
				if sw >= 0:
					return {"kind": "switch", "i": sw}
			2:
				var it := await _choose_item()
				if not it.is_empty():
					return it
			3:
				if opts.get("wild", false):
					return {"kind": "run"}
				await _msg("现在不能撤退！", 0.8)
	return {}


# ------------------------------------------------------------ 演义战指令
func _romance_choose() -> Dictionary:
	while true:
		msg_label.visible = true
		msg_label.text = " %s 要怎么做？" % _player()["name"]
		var stage: Dictionary = DB.ROMANCE_STAGES.get(romance_stage, DB.ROMANCE_STAGES["hulao"])
		var finale: String = String(stage.get("finale", "合围"))
		var labels: Array = ["挑战", "计谋", "鼓舞", finale if siege_ready else "暂退"]
		var pick: int = await _grid(labels, 2, Vector2(162, 6), Vector2(76, 20), false)
		msg_label.visible = true
		match pick:
			0:
				var act: Dictionary = await _choose_skill()
				if not act.is_empty():
					act["kind"] = "duel"
					return act
			1:
				var tac: Dictionary = await _choose_tactic()
				if not tac.is_empty():
					return tac
			2:
				return {"kind": "rally"}
			3:
				if siege_ready:
					return {"kind": "siege"}
				return {"kind": "run"}
	return {}


func _choose_tactic() -> Dictionary:
	msg_label.visible = false
	var stage: Dictionary = DB.ROMANCE_STAGES.get(romance_stage, DB.ROMANCE_STAGES["hulao"])
	var ids: Array = stage.get("tactics", [])
	var names: Array = []
	for id in ids:
		names.append(String(DB.ROMANCE_TACTICS[id]["name"]))
	var detail := UI.make_label("", Vector2(8, 6), 7, UI.COL_DIM)
	detail.size = Vector2(136, 34)
	detail.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	var on_move := func(i: int) -> void:
		var key: String = "romance_tactic_" + String(ids[i])
		var desc: String = String(DB.TEXT[key][0]) if DB.TEXT.has(key) else ""
		detail.text = " %s\n 耗粮 %d" % [desc, int(Econ.ROMANCE_TACTIC_FOOD[ids[i]])]
	var pick: int = await _grid_with_detail(names, detail, on_move)
	if pick < 0:
		return {}
	return {"kind": "tactic", "id": String(ids[pick])}


func _do_tactic(id: String) -> void:
	if not DB.ROMANCE_TACTICS.has(id) or not Econ.ROMANCE_TACTIC_FOOD.has(id):
		return
	var spent: Dictionary = Econ.spend_supply(Game.econ, int(Econ.ROMANCE_TACTIC_FOOD[id]))
	if not bool(spent["ok"]):
		await _msg(String(spent["why"]), 0.9)
		return
	tactic_used += 1
	var t: Dictionary = DB.ROMANCE_TACTICS[id]
	# 军师关系 0→1.0 倍，100→1.5 倍。
	var mult: float = 1.0 + float(romance_relation) / 200.0
	var fm: int = int(round(float(t.get("foe_morale", 0)) * mult))
	var am: int = int(round(float(t.get("ally_morale", 0)) * mult))
	if fm < 0:
		foe_morale = maxi(0, foe_morale + fm)
	elif fm > 0:
		foe_morale = mini(100, foe_morale + fm)
	if am < 0:
		ally_morale = maxi(0, ally_morale + am)
	elif am > 0:
		ally_morale = mini(100, ally_morale + am)
	var dmg: int = 0
	var div: int = int(t.get("dmg_div", 0))
	if div > 0:
		dmg = maxi(4, int(_enemy()["maxhp"]) / div)
		_enemy()["hp"] = maxi(0, int(_enemy()["hp"]) - dmg)
		await _shake(enemy_sprite)
		_refresh_boxes(true)
	var atk_step: int = int(t.get("atk_step", 0))
	if atk_step != 0:
		_enemy()["stg"]["atk"] = clampi(int(_enemy()["stg"]["atk"]) + atk_step, -3, 3)
	var def_step: int = int(t.get("def_step", 0))
	if def_step != 0:
		_enemy()["stg"]["def"] = clampi(int(_enemy()["stg"]["def"]) + def_step, -3, 3)
	var key: String = "romance_tactic_" + id
	if DB.TEXT.has(key):
		await _msgs(DB.TEXT[key], 0.9)
	var bits: Array = []
	if dmg > 0:
		bits.append("体力 -%d" % dmg)
	bits.append("敌军士气 %d" % fm)
	if am != 0:
		bits.append("我军士气 %+d" % am)
	await _msg("%s！%s。" % [String(t["name"]), "，".join(bits)], 0.9)
	_refresh_romance()


func _do_siege() -> void:
	var stage: Dictionary = DB.ROMANCE_STAGES.get(romance_stage, DB.ROMANCE_STAGES["hulao"])
	var finale: String = String(stage.get("finale", "合围"))
	var final_key: String = String(stage.get("finale_text", "romance_siege"))
	await _msgs(DB.TEXT.get(final_key, DB.TEXT["romance_siege"]), 1.0)
	var mult: float = 1.0 + float(romance_relation) / 200.0
	var dmg: int = maxi(8, int(round(float(_enemy()["maxhp"]) / 3.0 * mult)))
	_enemy()["hp"] = maxi(0, int(_enemy()["hp"]) - dmg)
	foe_morale = maxi(0, foe_morale - int(round(35.0 * mult)))
	ally_morale = mini(100, ally_morale + 10)
	await _shake(enemy_sprite)
	_refresh_boxes(true)
	_refresh_romance()
	await _msg("%s！敌军体力 -%d，士气大溃。" % [finale, dmg], 1.0)
	siege_ready = false
	_refresh_romance()


func _check_romance_outcome() -> String:
	if not romance:
		return ""
	if foe_morale <= 0:
		await _msg("%s军心已溃，拨马退走！" % _enemy()["name"], 1.0)
		return "win"
	if ally_morale <= 0:
		await _msg("我军士气尽失，阵型溃散！", 1.0)
		return "lose"
	return ""


func _choose_skill() -> Dictionary:
	var u := _player()
	var usable := false
	for s in u["skills"]:
		if int(s["pp"]) > 0:
			usable = true
	if not usable:
		await _msg("没有可用的技能了！只能拼死一搏。", 0.9)
		return {"kind": "skill", "entry": {"id": "struggle", "pp": 1}}
	msg_label.visible = false
	var names: Array = []
	for s in u["skills"]:
		names.append(DB.SKILLS[s["id"]]["name"])
	var detail := UI.make_label("", Vector2(10, 6), 8, UI.COL_DIM)
	detail.size = Vector2(110, 34)
	detail.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	var icon_box := TextureRect.new()
	icon_box.position = Vector2(124, 9)
	icon_box.size = Vector2(16, 16)
	icon_box.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_box.stretch_mode = TextureRect.STRETCH_SCALE
	icon_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_box.modulate = UI.COL_GOLD
	var on_move := func(i: int) -> void:
		var s: Dictionary = u["skills"][i]
		var sk: Dictionary = DB.SKILLS[s["id"]]
		var kind_txt: String = ""
		if sk["kind"] == "dmg" or sk["kind"] == "dmg_poison":
			kind_txt = "威力%d%s" % [int(sk["power"]), "·毒" if sk["kind"] == "dmg_poison" else ""]
		else:
			kind_txt = {"heal": "回复", "buff": "强化", "debuff": "削弱"}[sk["kind"]]
		detail.text = " [%s] %s\n 次数 %d/%d" % [sk["type"], kind_txt, s["pp"], sk["pp"]]
		icon_box.texture = Icons.skill_tex(String(s["id"]))
		icon_box.visible = icon_box.texture != null
	var pick: int = await _grid_with_detail(names, detail, on_move, icon_box)
	if pick < 0:
		return {}
	var entry: Dictionary = u["skills"][pick]
	if int(entry["pp"]) <= 0:
		await _msg("这个技能的次数用完了！", 0.8)
		return {}
	return {"kind": "skill", "entry": entry}


func _grid_with_detail(names: Array, detail: Label, on_move: Callable, icon: Control = null) -> int:
	# 详情占用左侧战报栏，先隐藏关卡标题，避免文字叠在一起。
	battle_header.visible = false
	var holder: Control = cmd_box.get_parent()
	holder.add_child(detail)
	if icon != null:
		holder.add_child(icon)
	var pick: int = await _grid(names, 2, Vector2(162, 6), Vector2(76, 20), true, on_move)
	detail.queue_free()
	if icon != null:
		icon.queue_free()
	battle_header.visible = true
	return pick


func _choose_switch(cancel_ok: bool) -> int:
	_clear_cmd()
	msg_label.visible = false
	var opts_list: Array = []
	for i in Game.party.size():
		var u: Dictionary = Game.party[i]
		var tag: String = "" if int(u["hp"]) > 0 else "·倒"
		opts_list.append("%s%s" % [u["name"], tag])
	while true:
		var pick: int = await _grid(opts_list, 3, Vector2(162, 16), Vector2(52, 20), cancel_ok)
		if pick < 0:
			return -1
		if int(Game.party[pick]["hp"]) <= 0:
			await _msg("%s 已经倒下了！" % Game.party[pick]["name"], 0.8)
			msg_label.visible = false
			continue
		if pick == p_i:
			await _msg("%s 已经在场上了！" % Game.party[pick]["name"], 0.8)
			msg_label.visible = false
			continue
		return pick
	return -1


func _choose_item() -> Dictionary:
	var ids: Array = []
	var names: Array = []
	for id in DB.ITEMS.keys():
		var k: String = DB.ITEMS[id]["kind"]
		if Game.item_count(id) > 0 and (k == "heal" or k == "revive" or k == "pp"):
			ids.append(id)
			names.append("%s×%d" % [DB.ITEMS[id]["name"], Game.item_count(id)])
	if ids.is_empty():
		await _msg("没有可以在战斗中使用的道具。", 0.9)
		return {}
	msg_label.visible = false
	var pick: int = await _grid(names, 2, Vector2(162, 6), Vector2(76, 20), true)
	if pick < 0:
		return {}
	var item_id: String = ids[pick]
	# 选择对象
	var labels: Array = []
	for u in Game.party:
		var tag: String = "·倒" if int(u["hp"]) <= 0 else ""
		labels.append("%s%s" % [u["name"], tag])
	while true:
		var who: int = await _grid(labels, 3, Vector2(162, 16), Vector2(52, 20), true)
		if who < 0:
			return {}
		if Game.can_use_item(item_id, Game.party[who]):
			return {"kind": "item", "id": item_id, "who": who}
		await _msg("用在这位武将身上没有效果。", 0.8)
	return {}


# ------------------------------------------------------------ 回合结算
func _resolve_turn(act: Dictionary) -> String:
	var p_unit := _player()
	var e_unit := _enemy()
	var p_idx := p_i
	var e_idx := e_i
	var e_entry := _enemy_choose(e_unit)
	var p_first := true
	battle_round += 1
	_refresh_header()
	if romance:
		romance_round += 1
		_refresh_header()
		# 计谋与合围是主动发难，先手；士气崩了则敌军抢先。
		p_first = act["kind"] in ["tactic", "siege"] or ally_morale >= 35
	if act["kind"] == "skill" or act["kind"] == "duel":
		if int(e_unit["spd"]) > int(p_unit["spd"]):
			p_first = false
		elif int(e_unit["spd"]) == int(p_unit["spd"]):
			p_first = randf() < 0.5
	var order: Array = ["p", "e"] if p_first else ["e", "p"]
	for side in order:
		var res := ""
		if side == "p":
			if p_i != p_idx and act["kind"] != "switch":
				continue
			if int(p_unit["hp"]) <= 0 and act["kind"] != "item":
				continue
			res = await _do_player_action(act)
			if res == "ran":
				return "run"
		else:
			if e_i != e_idx or int(e_unit["hp"]) <= 0:
				continue
			await _do_skill(e_unit, _player(), e_entry, false)
			if romance:
				ally_morale = maxi(0, ally_morale - 5)
				foe_morale = mini(100, foe_morale + 4)
				_refresh_romance()
		var outcome: String = await _check_romance_outcome()
		if outcome != "":
			return outcome
		outcome = await _check_faint()
		if outcome != "":
			return outcome
	var status_outcome: String = await _tick_status()
	if status_outcome != "":
		return status_outcome
	await _update_siege()
	return ""


func _do_player_action(act: Dictionary) -> String:
	match act["kind"]:
		"skill":
			await _do_skill(_player(), _enemy(), act["entry"], true)
		"duel":
			await _do_skill(_player(), _enemy(), act["entry"], true)
			ally_morale = mini(100, ally_morale + 6)
			foe_morale = maxi(0, foe_morale - 8)
			_refresh_romance()
			await _msg("单挑得手！我军士气 +6，吕布军士气 -8。", 0.8)
		"tactic":
			await _do_tactic(String(act["id"]))
		"rally":
			var spent: Dictionary = Econ.spend_supply(Game.econ, Econ.ROMANCE_RALLY_FOOD)
			if not bool(spent["ok"]):
				await _msg(String(spent["why"]), 0.9)
			else:
				rally_used += 1
				ally_morale = mini(100, ally_morale + 18)
				var u: Dictionary = _player()
				var heal: int = maxi(1, int(u["maxhp"]) / 8)
				u["hp"] = mini(int(u["maxhp"]), int(u["hp"]) + heal)
				_refresh_boxes(true)
				_refresh_romance()
				await _msg("粮草犒军！士气 +18，%s 体力 +%d。" % [u["name"], heal], 0.9)
		"siege":
			await _do_siege()
		"switch":
			var old_name: String = _player()["name"]
			await _msg("%s，回来吧！" % old_name, 0.6)
			Game.reset_stages(_player())
			p_i = int(act["i"])
			participated[p_i] = true
			_show_player(_player())
			_refresh_boxes(false)
			await _msg("上吧，%s！" % _player()["name"], 0.7)
		"item":
			var u: Dictionary = Game.party[int(act["who"])]
			var msgs: Array = Game.apply_item(act["id"], u)
			Game.remove_item(act["id"], 1)
			_refresh_boxes(true)
			await _msgs(msgs, 0.9)
		"run":
			var chance := clampi(50 + (int(_player()["spd"]) - int(_enemy()["spd"])) * 5, 25, 95)
			if randi_range(1, 100) <= chance:
				await _msg("成功脱离了战斗！", 0.9)
				return "ran"
			await _msg("没能逃掉！", 0.8)
	return ""


func _enemy_choose(u: Dictionary) -> Dictionary:
	var weights: Array = []
	var total := 0.0
	var foe := _player()
	for i in u["skills"].size():
		var s: Dictionary = u["skills"][i]
		var w := 0.0
		if int(s["pp"]) > 0:
			var sk: Dictionary = DB.SKILLS[s["id"]]
			match sk["kind"]:
				"dmg":
					w = float(sk["power"]) * DB.type_mult(sk["type"], foe["type"])
				"dmg_poison":
					w = float(sk["power"]) * DB.type_mult(sk["type"], foe["type"]) * 0.9
				"heal":
					w = 90.0 if float(u["hp"]) / float(u["maxhp"]) < 0.4 else 0.0
				"buff":
					w = 25.0 if int(u["stg"][sk["stat"]]) < 1 else 0.0
				"debuff":
					w = 25.0 if int(foe["stg"][sk["stat"]]) > -1 else 0.0
		weights.append(w)
		total += w
	if total <= 0.0:
		return {"id": "struggle", "pp": 1}
	var r := randf() * total
	for i in weights.size():
		r -= float(weights[i])
		if r <= 0.0 and float(weights[i]) > 0.0:
			return u["skills"][i]
	return u["skills"][0]


func _stage_mult(stage: int) -> float:
	return (2.0 + stage) / 2.0 if stage >= 0 else 2.0 / (2.0 - stage)


func _do_skill(att: Dictionary, dfn: Dictionary, entry: Dictionary, att_is_player: bool) -> void:
	var sk: Dictionary = DB.SKILLS[entry["id"]]
	if entry["id"] != "struggle":
		entry["pp"] = maxi(0, int(entry["pp"]) - 1)
	await _msg("%s 使出了「%s」！" % [att["name"], sk["name"]], 0.8)
	if randi_range(1, 100) > int(sk["acc"]):
		await _msg("但是没有命中！", 0.7)
		return
	if sk["kind"] == "dmg" or sk["kind"] == "dmg_poison":
		var a: float = float(att["atk"]) * _stage_mult(int(att["stg"]["atk"]))
		var d: float = maxf(1.0, float(dfn["def"]) * _stage_mult(int(dfn["stg"]["def"])))
		var base: float = (2.0 * float(att["level"]) / 5.0 + 2.0) * float(sk["power"]) * a / d / 30.0 + 2.0
		var eff := DB.type_mult(sk["type"], dfn["type"])
		var stab := 1.2 if sk["type"] == att["type"] else 1.0
		var crit := randf() < 0.0625
		var dmg := maxi(1, int(base * eff * stab * (1.5 if crit else 1.0) * randf_range(0.88, 1.0)))
		if romance:
			# 士气低则出手乏力：经营层的兵力/粮草经由士气直接影响战果。
			var m: int = ally_morale if att_is_player else foe_morale
			var factor: float = 0.7 + 0.5 * float(m) / 100.0
			dmg = maxi(1, int(float(dmg) * factor))
		var target_sprite: Sprite2D = enemy_sprite if att_is_player else player_sprite
		await _shake(target_sprite)
		dfn["hp"] = maxi(0, int(dfn["hp"]) - dmg)
		_refresh_boxes(true)
		if crit:
			await _msg("会心一击！", 0.6)
		if eff > 1.0:
			await _msg("兵种克制，效果拔群！", 0.8)
		elif eff < 1.0:
			await _msg("兵种被克制，效果不佳……", 0.8)
		else:
			await Game.wait_secs(0.25)
		if sk["kind"] == "dmg_poison" and int(dfn["hp"]) > 0:
			var st: Dictionary = dfn.get("status", {})
			st["poison"] = maxi(3, int(st.get("poison", 0)))
			dfn["status"] = st
			_refresh_boxes(false)
			await _msg("%s 中毒了！" % dfn["name"], 0.7)
		return
	match sk["kind"]:
		"heal":
			var heal := int(float(att["maxhp"]) * float(sk["amount"]))
			var before := int(att["hp"])
			att["hp"] = mini(int(att["maxhp"]), before + heal)
			_refresh_boxes(true)
			await _msg("%s 回复了 %d 点体力！" % [att["name"], int(att["hp"]) - before], 0.8)
		"buff":
			var st: String = sk["stat"]
			att["stg"][st] = mini(3, int(att["stg"][st]) + int(sk["amount"]))
			await _msg("%s 的%s提高了！" % [att["name"], "攻击" if st == "atk" else "防御"], 0.8)
		"debuff":
			var st2: String = sk["stat"]
			dfn["stg"][st2] = maxi(-3, int(dfn["stg"][st2]) - int(sk["amount"]))
			await _msg("%s 的%s降低了！" % [dfn["name"], "攻击" if st2 == "atk" else "防御"], 0.8)


func _tick_status() -> String:
	var p_idx: int = p_i
	# 敌方回合末结算中毒。
	var e: Dictionary = _enemy()
	var e_st: Dictionary = e.get("status", {})
	var e_turns: int = int(e_st.get("poison", 0))
	if e_turns > 0 and int(e["hp"]) > 0:
		var e_dmg: int = maxi(1, int(e["maxhp"]) / 10)
		e["hp"] = maxi(0, int(e["hp"]) - e_dmg)
		e_turns -= 1
		if e_turns <= 0:
			e_st.erase("poison")
		else:
			e_st["poison"] = e_turns
		e["status"] = e_st
		_refresh_boxes(false)
		await _msg("%s 受到毒伤，损失 %d 点体力！" % [e["name"], e_dmg], 0.7)
	var outcome: String = await _check_faint()
	if outcome != "":
		return outcome
	# 我方回合末结算中毒；如果刚因倒下换人，则跳过新上场的武将。
	if p_i != p_idx or int(_player()["hp"]) <= 0:
		return ""
	var p: Dictionary = _player()
	var p_st: Dictionary = p.get("status", {})
	var p_turns: int = int(p_st.get("poison", 0))
	if p_turns > 0:
		var p_dmg: int = maxi(1, int(p["maxhp"]) / 10)
		p["hp"] = maxi(0, int(p["hp"]) - p_dmg)
		p_turns -= 1
		if p_turns <= 0:
			p_st.erase("poison")
		else:
			p_st["poison"] = p_turns
		p["status"] = p_st
		_refresh_boxes(false)
		await _msg("%s 受到毒伤，损失 %d 点体力！" % [p["name"], p_dmg], 0.7)
	outcome = await _check_faint()
	return outcome


func _shake(s: Sprite2D) -> void:
	var origin := s.position
	var tw := create_tween()
	for i in 3:
		tw.tween_property(s, "position", origin + Vector2(5, 0), 0.04)
		tw.tween_property(s, "position", origin + Vector2(-5, 0), 0.04)
	tw.tween_property(s, "position", origin, 0.04)
	await tw.finished


func _faint_anim(s: Sprite2D) -> void:
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "modulate:a", 0.0, 0.4)
	tw.tween_property(s, "position:y", s.position.y + 14, 0.4)
	await tw.finished


# ------------------------------------------------------------ 倒下 / 经验 / 换人
func _check_faint() -> String:
	var e := _enemy()
	if int(e["hp"]) <= 0:
		await _faint_anim(enemy_sprite)
		await _msg("%s 倒下了！" % e["name"], 0.9)
		await _reward(e)
		if e_i + 1 >= enemies.size():
			return "win"
		e_i += 1
		participated = {p_i: true}
		_show_enemy(_enemy())
		enemy_sprite.position = ENEMY_FEET + Vector2(120, 0)
		var tw := create_tween()
		tw.tween_property(enemy_sprite, "position", ENEMY_FEET, 0.35)
		await tw.finished
		_refresh_boxes(false)
		await _msg("%s 的 %s 出阵了！" % [opts.get("title", "敌将"), _enemy()["name"]], 0.9)
		return ""
	var p := _player()
	if int(p["hp"]) <= 0:
		await _faint_anim(player_sprite)
		await _msg("%s 倒下了……" % p["name"], 0.9)
		if not Game.any_alive():
			await _msg("全军覆没了……", 1.0)
			return "lose"
		var pick: int = await _choose_switch(false)
		p_i = pick
		participated[p_i] = true
		_show_player(_player())
		_refresh_boxes(false)
		await _msg("上吧，%s！" % _player()["name"], 0.7)
	return ""


func _reward(foe: Dictionary) -> void:
	var friendly: bool = opts.get("friendly", false)
	var trainer: bool = opts.get("trainer", false)
	var amount := 0
	if friendly:
		amount = 60
	else:
		amount = DB.exp_yield(foe, trainer)
		total_gold += DB.gold_yield(foe) * (2 if trainer else 1)
	for i in Game.party.size():
		var u: Dictionary = Game.party[i]
		if int(u["hp"]) <= 0:
			continue
		var share := amount if participated.has(i) else maxi(1, amount / 2)
		var msgs := Game.add_exp(u, share)
		if i == p_i or participated.has(i):
			await _msg("%s 获得了 %d 点经验！" % [u["name"], share], 0.8)
		await _msgs(msgs, 1.0)
	_refresh_boxes(false)
