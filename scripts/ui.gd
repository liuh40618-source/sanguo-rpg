class_name UI
extends CanvasLayer
## 对话框、选项菜单、商店、队伍/道具/状态菜单、淡入淡出。全部用代码搭建。
## 所有"等待玩家"的函数都是协程，调用时请 await。

const SW := 320
const SH := 180
const COL_TEXT := Color(0.96, 0.95, 0.9)
const COL_DIM := Color(0.62, 0.65, 0.75)
const COL_GOLD := Color(1.0, 0.85, 0.35)
const COL_RED := Color(1.0, 0.45, 0.4)

var root: Control
var dlg_panel: Panel
var dlg_label: Label
var dlg_arrow: Label
var fade_rect: ColorRect
var toast_panel: Panel
var toast_label: Label
var gold_panel: Panel
var gold_label: Label
var quest_panel: Panel
var quest_label: Label
var quest_text: String = ""
var _hud_resident: bool = false
var _hud_key: String = ""


# ------------------------------------------------------------ 构建
static func panel_style(bg: Color = Color(0.05, 0.07, 0.15, 0.95), border: Color = Color(0.86, 0.78, 0.5)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	return sb


static func make_panel(pos: Vector2, size: Vector2, bg: Color = Color(0.05, 0.07, 0.15, 0.95)) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = size
	p.add_theme_stylebox_override("panel", panel_style(bg))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func make_label(text: String, pos: Vector2, size_px: int = 12, color: Color = COL_TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func make_bar(pos: Vector2, w: int, h: int = 4) -> Control:
	var bar := Control.new()
	bar.position = pos
	bar.size = Vector2(w, h)
	var back := ColorRect.new()
	back.color = Color(0.12, 0.12, 0.16)
	back.size = Vector2(w, h)
	bar.add_child(back)
	var fill := ColorRect.new()
	fill.name = "fill"
	fill.color = Color(0.3, 0.85, 0.4)
	fill.position = Vector2(1, 1)
	fill.size = Vector2(w - 2, h - 2)
	bar.add_child(fill)
	bar.set_meta("w", w)
	return bar


static func set_bar(bar: Control, ratio: float) -> void:
	ratio = clampf(ratio, 0.0, 1.0)
	var fill: ColorRect = bar.get_node("fill")
	var w: int = bar.get_meta("w")
	fill.size.x = maxf(0.0, (w - 2) * ratio)
	if ratio > 0.5:
		fill.color = Color(0.3, 0.85, 0.4)
	elif ratio > 0.2:
		fill.color = Color(0.95, 0.8, 0.25)
	else:
		fill.color = Color(0.9, 0.3, 0.25)


func _ready() -> void:
	layer = 30
	root = Control.new()
	root.theme = Game.ui_theme
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	dlg_panel = make_panel(Vector2(6, 124), Vector2(308, 52))
	dlg_panel.visible = false
	root.add_child(dlg_panel)
	dlg_label = make_label("", Vector2(8, 4))
	dlg_label.size = Vector2(292, 44)
	dlg_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	dlg_label.add_theme_constant_override("line_separation", 2)
	dlg_panel.add_child(dlg_label)
	dlg_arrow = make_label("▼", Vector2(292, 36), 10, COL_GOLD)
	dlg_arrow.visible = false
	dlg_panel.add_child(dlg_arrow)
	var tw := create_tween().set_loops()
	tw.tween_property(dlg_arrow, "modulate:a", 0.15, 0.45)
	tw.tween_property(dlg_arrow, "modulate:a", 1.0, 0.45)

	toast_panel = make_panel(Vector2(60, 24), Vector2(200, 22))
	toast_panel.visible = false
	root.add_child(toast_panel)
	toast_label = make_label("", Vector2(8, 3))
	toast_label.size = Vector2(184, 16)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_panel.add_child(toast_label)

	gold_panel = make_panel(Vector2(6, 6), Vector2(186, 20))
	gold_panel.visible = false
	root.add_child(gold_panel)
	gold_label = make_label("", Vector2(6, 2), 11, COL_GOLD)
	gold_label.size = Vector2(176, 16)
	gold_panel.add_child(gold_label)

	quest_panel = make_panel(Vector2(4, 4), Vector2(312, 18), Color(0.04, 0.05, 0.11, 0.94))
	quest_panel.visible = false
	root.add_child(quest_panel)
	quest_label = make_label("", Vector2(6, 1), 11, COL_GOLD)
	quest_label.size = Vector2(300, 15)
	quest_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	quest_label.add_theme_constant_override("outline_size", 2)
	quest_panel.add_child(quest_label)

	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.size = Vector2(SW, SH)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.z_index = 100
	root.add_child(fade_rect)


# ------------------------------------------------------------ 淡入淡出 / 提示
func fade_to(alpha: float, t: float = 0.3, color: Color = Color(0, 0, 0)) -> void:
	fade_rect.color = Color(color.r, color.g, color.b, fade_rect.color.a)
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", alpha, t)
	await tw.finished


func toast(text: String, secs: float = 1.4) -> void:
	toast_label.text = text
	toast_panel.visible = true
	await Game.wait_secs(secs)
	toast_panel.visible = false


func show_gold(on: bool) -> void:
	gold_panel.visible = on
	_hud_resident = on
	_refresh_gold()
	# 资源栏常驻时，任务提示下移，避免互相遮挡。
	if quest_panel != null:
		quest_panel.position = Vector2(4, 28) if on else Vector2(4, 4)
		quest_panel.visible = quest_text != ""


## 顶部资源栏文本：金币 / 粮草 / 兵力，粮车在途时追加进度。
func _refresh_gold() -> void:
	var e: Dictionary = Game.econ
	if e.is_empty():
		gold_label.text = "金 %d" % Game.gold
		return
	gold_label.text = "金 %d　粮 %d　兵 %d" % [Game.gold, int(e.get("food", 0)), int(e.get("troops", 0))]
	match String(e.get("convoy", "idle")):
		"moving":
			var pct: int = int(round(100.0 * float(e.get("convoy_progress", 0)) / float(Econ.CONVOY_ROUTE)))
			gold_label.text += "　粮车%d%%" % pct
		"arrived":
			gold_label.text += "　粮车已归"


## 每帧轻量刷新（只在数值变化时改文本，避免频繁重排）。
func tick_hud() -> void:
	if not _hud_resident:
		return
	var e: Dictionary = Game.econ
	var key := "%d|%d|%d|%d|%s" % [
		Game.gold, int(e.get("food", 0)), int(e.get("troops", 0)),
		int(e.get("convoy_progress", 0)), String(e.get("convoy", "idle"))]
	if key != _hud_key:
		_hud_key = key
		_refresh_gold()


func set_quest(text: String) -> void:
	quest_text = text
	if quest_label == null:
		return
	quest_label.text = text
	if quest_panel != null:
		quest_panel.visible = text != ""


# ------------------------------------------------------------ 对话
func say(pages) -> void:
	if typeof(pages) == TYPE_STRING:
		pages = [pages]
	dlg_panel.visible = true
	for page in pages:
		var txt: String = str(page)
		dlg_label.text = txt
		dlg_label.visible_characters = 0
		dlg_arrow.visible = false
		var n := txt.length()
		var shown := 0.0
		while shown < n:
			await get_tree().process_frame
			shown += 48.0 * get_process_delta_time()
			if Input.is_action_just_pressed("confirm"):
				shown = n
			dlg_label.visible_characters = int(shown)
		dlg_label.visible_characters = -1
		dlg_arrow.visible = true
		await Game.wait_confirm()
		dlg_arrow.visible = false
	dlg_panel.visible = false


func ask(text: String, options: Array = ["是", "否"]) -> int:
	## 显示一句话并给出选项，返回选项序号；按取消返回最后一项。
	dlg_panel.visible = true
	dlg_label.text = text
	dlg_label.visible_characters = -1
	dlg_arrow.visible = false
	var idx: int = await choose(options, options.size() - 1, Vector2(-1, -1))
	dlg_panel.visible = false
	return idx


# ------------------------------------------------------------ 选项菜单
func choose(options: Array, cancel_index: int = -2, pos: Vector2 = Vector2(-1, -1), on_move: Callable = Callable()) -> int:
	## 返回选中序号；cancel_index == -2 表示不可取消，否则按取消键返回该值。
	var n := options.size()
	var maxlen := 0
	for o in options:
		maxlen = maxi(maxlen, str(o).length())
	var w := maxlen * 12 + 28
	var h := n * 16 + 10
	var p := pos
	if p.x < 0:
		p = Vector2(SW - w - 8, maxf(4.0, 120.0 - h))
	var panel := make_panel(p, Vector2(w, h))
	root.add_child(panel)
	var cursor := make_label("▶", Vector2(5, 5), 10, COL_GOLD)
	panel.add_child(cursor)
	for i in n:
		panel.add_child(make_label(str(options[i]), Vector2(18, 4 + i * 16)))
	var idx := 0
	cursor.position.y = 6.0
	if on_move.is_valid():
		on_move.call(idx)
	var result := -1
	Game.clear_nav()
	while true:
		await get_tree().process_frame
		var moved := false
		if Game.nav_pressed("down"):
			idx = (idx + 1) % n
			moved = true
		elif Game.nav_pressed("up"):
			idx = (idx - 1 + n) % n
			moved = true
		elif Game.nav_pressed("page_down"):
			idx = (idx + 3) % n
			moved = true
		elif Game.nav_pressed("page_up"):
			idx = (idx - 3 + n) % n
			moved = true
		elif Input.is_action_just_pressed("confirm"):
			result = idx
			break
		elif Input.is_action_just_pressed("cancel") and cancel_index != -2:
			result = cancel_index
			break
		if moved:
			cursor.position.y = 6.0 + idx * 16
			if on_move.is_valid():
				on_move.call(idx)
	Game.clear_nav()
	panel.queue_free()
	return result


# ------------------------------------------------------------ 道具说明卡
var _card: Panel = null
var _card_icon: TextureRect = null
var _card_label: Label = null

func _open_card() -> void:
	if _card != null:
		return
	_card = make_panel(Vector2(6, 34), Vector2(150, 58))
	root.add_child(_card)
	_card_icon = TextureRect.new()
	_card_icon.position = Vector2(8, 8)
	_card_icon.size = Vector2(32, 32)
	_card_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card.add_child(_card_icon)
	_card_label = make_label("", Vector2(46, 6))
	_card_label.size = Vector2(98, 48)
	_card_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_card.add_child(_card_label)


func _close_card() -> void:
	if _card != null:
		_card.queue_free()
		_card = null


func _show_card(item_id: String, extra: String = "") -> void:
	_open_card()
	var it: Dictionary = DB.ITEMS[item_id]
	var path := "res://assets/icons/%s.png" % it["icon"]
	if ResourceLoader.exists(path):
		_card_icon.texture = load(path)
	_card_label.text = "%s\n%s%s" % [it["name"], it["desc"], extra]


# ------------------------------------------------------------ 商店
func shop() -> void:
	show_gold(true)
	_open_card()
	var leaving := false
	while not leaving:
		var opts: Array = []
		for id in DB.SHOP_STOCK:
			opts.append("%s  %d金" % [DB.ITEMS[id]["name"], DB.ITEMS[id]["price"]])
		opts.append("离开")
		var on_move := func(i: int) -> void:
			if i < DB.SHOP_STOCK.size():
				_show_card(DB.SHOP_STOCK[i], "\n持有:%d" % Game.item_count(DB.SHOP_STOCK[i]))
			else:
				_card_label.text = "欢迎下次再来。"
				_card_icon.texture = null
		var pick: int = await choose(opts, opts.size() - 1, Vector2(170, 4), on_move)
		if pick >= DB.SHOP_STOCK.size():
			leaving = true
		else:
			var id: String = DB.SHOP_STOCK[pick]
			var price: int = int(DB.ITEMS[id]["price"])
			if Game.gold >= price:
				Game.gold -= price
				Game.add_item(id, 1)
				_hud_key = ""
				_refresh_gold()
				await toast("买下了 %s" % DB.ITEMS[id]["name"], 0.8)
			else:
				await toast("金币不够。", 0.8)
	_close_card()
	show_gold(false)


# ------------------------------------------------------------ 队伍选择（战斗内外共用）
func pick_party_member(prompt: String = "", allow_cancel: bool = true, filter: Callable = Callable()) -> int:
	## 返回队伍序号；取消返回 -1。filter(u)->bool 为 false 的成员以灰字显示且不可选。
	var opts: Array = []
	for u in Game.party:
		opts.append("%s Lv%d  %d/%d" % [u["name"], u["level"], u["hp"], u["maxhp"]])
	while true:
		var i: int = await choose(opts, -1 if allow_cancel else -2, Vector2(150, 30))
		if i < 0:
			return -1
		if filter.is_valid() and not filter.call(Game.party[i]):
			await toast("不能选择这位武将。", 0.8)
			continue
		return i
	return -1


# ------------------------------------------------------------ 状态面板
func show_status(index: int) -> void:
	var i := index
	var panel := make_panel(Vector2(8, 6), Vector2(304, 168))
	root.add_child(panel)
	var labels: Array = []
	var running := true
	while running:
		for l in labels:
			l.queue_free()
		labels.clear()
		var u: Dictionary = Game.party[i]
		_sl(panel, labels, "%s  Lv%d  [%s]" % [u["name"], u["level"], u["type"]], Vector2(10, 6), COL_GOLD)
		_sl(panel, labels, "体力 %d/%d" % [u["hp"], u["maxhp"]], Vector2(10, 24))
		_sl(panel, labels, "经验 %d/%d" % [u["exp"], DB.exp_need(int(u["level"]))], Vector2(10, 40))
		var st: Dictionary = u.get("status", {})
		var poison: int = int(st.get("poison", 0))
		if poison > 0:
			_sl(panel, labels, "状态：中毒（剩余 %d 回合）" % poison, Vector2(150, 40), COL_RED)
		_sl(panel, labels, "攻击 %d   防御 %d   速度 %d" % [u["atk"], u["def"], u["spd"]], Vector2(10, 56))
		_sl(panel, labels, "—— 技能 ——", Vector2(10, 78), COL_DIM)
		for k in u["skills"].size():
			var s: Dictionary = u["skills"][k]
			var sk: Dictionary = DB.SKILLS[s["id"]]
			var desc := ""
			if sk["kind"] == "dmg" or sk["kind"] == "dmg_poison":
				desc = "威力%d%s" % [sk["power"], "·毒" if sk["kind"] == "dmg_poison" else ""]
			elif sk["kind"] == "heal":
				desc = "回复"
			elif sk["kind"] == "buff":
				desc = "强化"
			else:
				desc = "削弱"
			var tex: Texture2D = Icons.skill_tex(String(s["id"]))
			if tex != null:
				var ic := TextureRect.new()
				ic.texture = tex
				ic.position = Vector2(10, 95 + k * 15)
				ic.size = Vector2(10, 10)
				ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ic.stretch_mode = TextureRect.STRETCH_SCALE
				ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				ic.modulate = COL_GOLD
				panel.add_child(ic)
				labels.append(ic)
			_sl(panel, labels, "%s [%s] %s  %d/%d" % [sk["name"], sk["type"], desc, s["pp"], sk["pp"]], Vector2(27, 94 + k * 15))
		_sl(panel, labels, "◀ ▶/A D 切换武将    取消：返回", Vector2(10, 152), COL_DIM)
		# 简单的 HP 条
		var bar := make_bar(Vector2(200, 28), 90, 6)
		panel.add_child(bar)
		labels.append(bar)
		set_bar(bar, float(u["hp"]) / float(u["maxhp"]))
		while true:
			await get_tree().process_frame
			if Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("confirm"):
				running = false
				break
			if Game.nav_pressed("left"):
				i = (i - 1 + Game.party.size()) % Game.party.size()
				break
			if Game.nav_pressed("right"):
				i = (i + 1) % Game.party.size()
				break
	panel.queue_free()


# ------------------------------------------------------------ 暂停菜单
# ------------------------------------------------------------ 治政（经营层）
## 桃园村治政面板：查看仓廪、开垦农田、征兵、赈济、修城、推进一季。
func govern() -> void:
	while true:
		var pick: int = await _govern_panel()
		match pick:
			0:
				await _govern_farm()
			1:
				await _govern_recruit()
			2:
				await _govern_relief()
			3:
				await _govern_wall()
			4:
				var lines: Array = Econ.advance_season(Game.econ)
				Game.save_game()
				await say(lines)
			5:
				await _govern_convoy()
			_:
				return


## 带状态栏的治政菜单，返回选中项。
func _govern_panel() -> int:
	var e: Dictionary = Game.econ
	var food_g: int = Econ.food_delta(e)
	var tax_g: int = Econ.tax_delta(e)
	var opts: Array = [
		"开垦农田　Lv%d→Lv%d　%d金" % [int(e["farmland"]), mini(Econ.MAX_FARMLAND, int(e["farmland"]) + 1), Econ.farm_cost(e)],
		"征兵 10 人　%d金" % (Econ.RECRUIT_COST * 10),
		"赈济民心　40金（+12）",
		"修筑城墙　Lv%d→Lv%d　200金" % [int(e["wall"]), mini(Econ.MAX_WALL, int(e["wall"]) + 1)],
		"结束本季（%+d金 / %+d粮）" % [tax_g, food_g],
		"粮道（%s）" % Econ.convoy_status(e),
		"离开",
	]
	var n: int = opts.size()
	var maxlen := 0
	for o in opts:
		maxlen = maxi(maxlen, str(o).length())
	var w: float = maxf(maxlen * 12 + 34, 208)
	# 下移到 y=28，避免与菜单期间显示的资源栏（y=6..26）重叠。
	var h: float = n * 16 + 40
	var panel := make_panel(Vector2(14, 28), Vector2(w, h))
	root.add_child(panel)

	# 标题：季节与年份
	var title := make_label(Econ.season_name(e), Vector2(10, 5), 12, COL_GOLD)
	panel.add_child(title)
	# 状态行：粮草 / 民心 / 兵力
	var stat := make_label(
		"粮 %d（%+d）　民心 %d　兵 %d/%d" % [
			int(e["food"]), food_g, int(e["morale"]), int(e["troops"]), Econ.troop_cap(e)
		],
		Vector2(10, 21), 11, COL_DIM)
	panel.add_child(stat)

	var cursor := make_label("▶", Vector2(5, 40), 10, COL_GOLD)
	panel.add_child(cursor)
	for i in n:
		var col := COL_TEXT
		if i == 0 and not Econ.can_upgrade_farm(e):
			col = COL_DIM
		panel.add_child(make_label(str(opts[i]), Vector2(18, 39 + i * 16), 12, col))

	var idx := 0
	cursor.position.y = 41.0
	Game.clear_nav()
	while true:
		await get_tree().process_frame
		var moved := false
		if Game.nav_pressed("down"):
			idx = (idx + 1) % n
			moved = true
		elif Game.nav_pressed("up"):
			idx = (idx - 1 + n) % n
			moved = true
		elif Game.nav_pressed("page_down"):
			idx = (idx + 3) % n
			moved = true
		elif Game.nav_pressed("page_up"):
			idx = (idx - 3 + n) % n
			moved = true
		elif Input.is_action_just_pressed("confirm"):
			break
		elif Input.is_action_just_pressed("cancel"):
			idx = n - 1
			break
		if moved:
			cursor.position.y = 41.0 + idx * 16
	Game.clear_nav()
	panel.queue_free()
	return idx


func _govern_farm() -> void:
	var e: Dictionary = Game.econ
	if int(e["farmland"]) >= Econ.MAX_FARMLAND:
		await toast("农田已开到极限。")
		return
	var cost: int = Econ.farm_cost(e)
	if Game.gold < cost:
		await toast("金币不足（需 %d）。" % cost)
		return
	var yes: int = await ask("开垦农田需要 %d 金，继续吗？" % cost, ["开垦", "算了"])
	if yes != 0:
		return
	Game.gold -= cost
	e["farmland"] = int(e["farmland"]) + 1
	Game.save_game()
	await toast("农田升到 Lv%d，每季产粮提高。" % int(e["farmland"]))


func _govern_recruit() -> void:
	var e: Dictionary = Game.econ
	var cap: int = Econ.troop_cap(e)
	if int(e["troops"]) >= cap:
		await toast("兵力已达上限（%d），先开垦农田。" % cap)
		return
	var room: int = mini(10, cap - int(e["troops"]))
	var cost: int = Econ.RECRUIT_COST * room
	if Game.gold < cost:
		await toast("金币不足（需 %d）。" % cost)
		return
	var yes: int = await ask("征募 %d 人需 %d 金，继续吗？" % [room, cost], ["征兵", "算了"])
	if yes != 0:
		return
	Game.gold -= cost
	e["troops"] = int(e["troops"]) + room
	e["morale"] = maxi(0, int(e["morale"]) - 2)
	Game.save_game()
	await toast("募得 %d 人，兵力 %d。" % [room, int(e["troops"])])


func _govern_relief() -> void:
	var e: Dictionary = Game.econ
	if int(e["morale"]) >= 100:
		await toast("民心已满。")
		return
	if Game.gold < 40:
		await toast("金币不足（需 40）。")
		return
	var yes: int = await ask("开仓赈济需要 40 金，继续吗？", ["赈济", "算了"])
	if yes != 0:
		return
	Game.gold -= 40
	e["morale"] = mini(100, int(e["morale"]) + 12)
	Game.save_game()
	await toast("百姓称颂，民心 +12。")


func _govern_wall() -> void:
	var e: Dictionary = Game.econ
	if int(e["wall"]) >= Econ.MAX_WALL:
		await toast("城墙已修到最高。")
		return
	if Game.gold < 200:
		await toast("金币不足（需 200）。")
		return
	var yes: int = await ask("修筑城墙需要 200 金，继续吗？", ["修筑", "算了"])
	if yes != 0:
		return
	Game.gold -= 200
	e["wall"] = int(e["wall"]) + 1
	Game.save_game()
	await toast("城墙升到 Lv%d，兵变与战损降低。" % int(e["wall"]))


# ------------------------------------------------------------ 粮道（运粮护送）
## 粮道面板：发车、定护送兵数、清点入库。
func _govern_convoy() -> void:
	var e: Dictionary = Game.econ
	var st: String = String(e.get("convoy", "idle"))
	if st == "arrived":
		var lines: Array = Econ.settle_convoy(e)
		Game.save_game()
		await say(DB.TEXT["convoy_settle"])
		await say(lines)
		return
	if st == "moving":
		await say([
			"粮车正在路上：\n" + Econ.convoy_status(e),
			"（继续在野外行走会推进粮车；被劫时会自动开战）",
		])
		return
	# 未发车：选护送兵数
	var chk: Dictionary = Econ.can_dispatch(e)
	if not chk["ok"]:
		await toast(String(chk["why"]))
		return
	var opts: Array = []
	for i in range(0, Econ.CONVOY_MAX_ESCORT + 1):
		var risk: int = int(round(Econ.raid_risk({"convoy_escort": i}) * 100.0))
		var cost: int = i * Econ.CONVOY_ESCORT_COST
		opts.append("护送 %d 人（%d金，风险 %d%%）" % [i, cost, risk])
	opts.append("离开")
	var pick: int = await choose(opts, opts.size() - 1, Vector2(20, 40))
	if pick < 0 or pick >= Econ.CONVOY_MAX_ESCORT + 1:
		return
	var esc: int = pick
	var cost: int = esc * Econ.CONVOY_ESCORT_COST
	if Game.gold < cost:
		await toast("金币不足（需 %d）。" % cost)
		return
	Game.gold -= cost
	var lines: Array = Econ.dispatch(e, esc)
	Game.save_game()
	# 发车剧情：按护送人数分档，点出这一趟的风险与兄弟的态度。
	var send_key: String = "convoy_send_none"
	if esc >= 4:
		send_key = "convoy_send_many"
	elif esc >= 1:
		send_key = "convoy_send_few"
	await say(DB.TEXT[send_key])
	await say(lines)


func pause_menu() -> String:
	## 返回 "title" 表示回标题，其余返回 ""。
	## 左上角资源栏只在菜单打开期间出现。
	show_gold(true)
	while true:
		var pick: int = await choose(["队伍", "道具", "演义关", "治政", "存档", "回到标题", "关闭"], 6, Vector2(236, 6))
		match pick:
			0:
				var i: int = await pick_party_member("", true)
				if i >= 0:
					await show_status(i)
			1:
				await _items_menu()
			2:
				await _romance_stages()
			3:
				await govern()
			4:
				if Game.save_game():
					await toast("已存档。")
				else:
					await toast("存档失败。")
			5:
				var yes: int = await ask("回到标题？未保存的进度会丢失。", ["回到标题", "取消"])
				if yes == 0:
					show_gold(false)
					return "title"
			_:
				show_gold(false)
				return ""
	return ""


func _romance_stages() -> void:
	## 演义关选择：虎牢关 / 官渡 / 赤壁。独立战斗，不改主线地图。
	var ids: Array = DB.ROMANCE_STAGES.keys()
	var opts: Array = []
	for id in ids:
		var d: Dictionary = DB.ROMANCE_STAGES[id]
		var advisor: String = String(d.get("advisor", ""))
		var tail: String = "军师 %s 关系 %d" % [DB.ADVISORS.get(advisor, "无"), Game.advisor_relation(advisor)] if advisor != "" else "三英轮战"
		opts.append("%s｜%s" % [d["name"], tail])
	opts.append("返回")
	var pick: int = await choose(opts, ids.size(), Vector2(8, 8))
	if pick < 0 or pick >= ids.size():
		return
	var id2: String = String(ids[pick])
	var stage: Dictionary = DB.ROMANCE_STAGES[id2]
	await say(DB.TEXT[String(stage["hint"])])
	if Game.first_alive() < 0:
		Game.heal_party()
	var foe: Dictionary = DB.make_unit(String(stage["foe"][0]), int(stage["foe"][1]), false)
	var res: String = await Game.battle.run([foe], {
		"trainer": true, "boss": true, "mode": "romance", "stage": id2, "title": String(stage["name"]),
	})
	var settle: Array = Econ.settle_romance(Game.econ, res == "win", int(Game.battle.ally_morale))
	if res == "win":
		var gain: int = 0
		if id2 == "guandu":
			gain = 12
		elif id2 == "chibi":
			gain = 15
		Game.add_relation(String(stage.get("advisor", "")), gain)
		await say(DB.TEXT[String(stage["win"])])
		if gain > 0:
			await say("军师 %s 关系 +%d（当前 %d）" % [
				DB.ADVISORS.get(String(stage["advisor"]), "军师"), gain,
				Game.advisor_relation(String(stage["advisor"]))])
	else:
		Game.heal_party()
		await say("演义关失利，退军整备。")
	await say(settle)


func _items_menu() -> void:
	_open_card()
	var done := false
	while not done:
		var ids: Array = []
		var opts: Array = []
		for id in DB.ITEMS.keys():
			if Game.item_count(id) > 0:
				ids.append(id)
				opts.append("%s ×%d" % [DB.ITEMS[id]["name"], Game.item_count(id)])
		if ids.is_empty():
			_close_card()
			await toast("背包是空的。")
			return
		opts.append("返回")
		var on_move := func(i: int) -> void:
			if i < ids.size():
				_show_card(ids[i])
			else:
				_card_label.text = ""
				_card_icon.texture = null
		var pick: int = await choose(opts, opts.size() - 1, Vector2(170, 4), on_move)
		if pick >= ids.size():
			done = true
		else:
			var item_id: String = ids[pick]
			var ok_filter := func(u: Dictionary) -> bool:
				return Game.can_use_item(item_id, u)
			_close_card()
			var who: int = await pick_party_member("", true, ok_filter)
			if who >= 0:
				var msgs: Array = Game.apply_item(item_id, Game.party[who])
				Game.remove_item(item_id, 1)
				await say(msgs)
			_open_card()
	_close_card()


func _sl(panel: Panel, labels: Array, text: String, pos: Vector2, color: Color = COL_TEXT) -> void:
	var lab := make_label(text, pos, 12, color)
	panel.add_child(lab)
	labels.append(lab)
