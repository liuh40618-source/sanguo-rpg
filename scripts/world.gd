class_name World
extends Node2D
## 探索场景：地图、玩家移动、NPC、宝箱、传送点、遇敌、剧情事件。

const T := 16
const DIRS := [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]  # 下 左 右 上
const OPPOSITE := [3, 2, 1, 0]
const SOLID_CHARS := "TtpW#"

var map: Dictionary = {}
var map_id: String = ""
var map_rows: Array = []
var cols: int = 0
var rows: int = 0
var solid: Dictionary = {}      # Vector2i -> true
var events: Dictionary = {}     # Vector2i -> Dictionary
var npcs: Dictionary = {}       # id -> Actor
var chests: Dictionary = {}     # Vector2i -> {"data":..., "sprite":...}
var anim_props: Array = []      # [{"sprite", "frames", "fw", "fh"}]
var ground: Ground
var ents: Node2D
var player: Actor
var cam: Camera2D
var moving: bool = false
var step_parity: bool = false
var steps_since_enc: int = 0
var cooldown: float = 0.0
var anim_t: float = 0.0
var quest_marker: Control = null
var altar_glow: Polygon2D = null


# ------------------------------------------------------------ 载入地图
func load_map(id: String, spawn: Vector2i, dir: int) -> void:
	for c in get_children():
		c.queue_free()
	solid.clear()
	events.clear()
	npcs.clear()
	chests.clear()
	anim_props.clear()
	quest_marker = null
	altar_glow = null
	map_id = id
	map = Maps.ALL[id]
	map_rows = map["rows"]
	rows = map_rows.size()
	cols = String(map_rows[0]).length()
	Game.map_id = id

	ground = Ground.new()
	ground.rows = map_rows
	ground.floors = load("res://assets/tiles/floors.png")
	ground.veg = load("res://assets/tiles/veg.png")
	ground.walls = load("res://assets/tiles/walls.png")
	ground.z_index = -10
	add_child(ground)

	ents = Node2D.new()
	ents.y_sort_enabled = true
	add_child(ents)

	_build_terrain_sprites()
	_build_houses()
	_build_props()
	_build_guide()
	_build_chests()
	_build_npcs()
	for e in map["events"]:
		events[Vector2i(int(e["x"]), int(e["y"]))] = e

	player = Actor.new()
	player.setup("character_1_8", 0)
	ents.add_child(player)
	player.place(spawn)
	player.set_dir(dir)
	cam = Camera2D.new()
	cam.position = Vector2(0, -8)
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = cols * T
	cam.limit_bottom = rows * T
	player.add_child(cam)
	cam.make_current()
	Game.px = spawn.x
	Game.py = spawn.y
	Game.pdir = dir
	steps_since_enc = 0
	moving = false


func _tex(path: String) -> Texture2D:
	return load(path)


func _sprite_at(path: String, pos: Vector2, offset: Vector2, z: int = 0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(path)
	s.centered = false
	s.offset = offset
	s.position = pos
	s.z_index = z
	ents.add_child(s)
	return s


func _build_guide() -> void:
	if map_id != "village":
		return
	quest_marker = Panel.new()
	quest_marker.position = Actor.tile_pos(Vector2i(6, 16)) + Vector2(-36, -62)
	quest_marker.size = Vector2(80, 18)
	quest_marker.z_index = 50
	quest_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_marker.add_theme_stylebox_override("panel", UI.panel_style(Color(0.04, 0.05, 0.11, 0.94), Color(1.0, 0.85, 0.35)))
	var marker_label := UI.make_label("▼ 结义石台", Vector2(4, 0), 11, UI.COL_GOLD)
	marker_label.theme = Game.ui_theme
	marker_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	marker_label.add_theme_constant_override("outline_size", 2)
	quest_marker.add_child(marker_label)
	quest_marker.visible = false
	ents.add_child(quest_marker)

	altar_glow = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(Vector2(cos(a) * 22.0, sin(a) * 8.0))
	altar_glow.polygon = pts
	altar_glow.color = Color(1.0, 0.85, 0.35, 0.26)
	altar_glow.position = Actor.tile_pos(Vector2i(6, 16)) + Vector2(0, 6)
	altar_glow.z_index = 2
	altar_glow.visible = false
	ents.add_child(altar_glow)


func _update_guide() -> void:
	if Game.ui != null:
		Game.ui.set_quest(_quest_text())
	if quest_marker == null:
		return
	var in_battle: bool = Game.battle != null and Game.battle.root != null and Game.battle.root.visible
	quest_marker.visible = not in_battle and Game.has_flag("quest") and Game.has_flag("zf") and Game.has_flag("gy") and not Game.has_flag("oath")
	if quest_marker.visible:
		quest_marker.modulate.a = 0.55 + 0.45 * sin(anim_t * 4.0)
	if altar_glow != null:
		altar_glow.visible = quest_marker != null and quest_marker.visible
		if altar_glow.visible:
			altar_glow.modulate.a = 0.7 + 0.3 * sin(anim_t * 3.0)


func _quest_text() -> String:
	if Game.has_flag("all_clear"):
		return ""
	var in_battle: bool = Game.battle != null and Game.battle.root != null and Game.battle.root.visible
	var in_dialog: bool = Game.ui != null and Game.ui.dlg_panel != null and Game.ui.dlg_panel.visible
	if in_battle or in_dialog:
		return ""
	if Game.has_flag("chapter2"):
		if Game.has_flag("def_a_boss"):
			return ""
		return "目标：击败吕布（盟军大营中央）"
	if Game.has_flag("cleared"):
		if String(Game.econ.get("convoy", "idle")) == "moving":
			var pct: int = int(round(100.0 * float(Game.econ.get("convoy_progress", 0)) / float(Econ.CONVOY_ROUTE)))
			return "粮车行进 %d%%　运粮 %d/%d 趟（余粮 %d）" % [
				pct, int(Game.econ.get("convoy_done", 0)), Econ.CONVOY_GOAL,
				int(Game.econ.get("convoy_cargo", 0))]
		if String(Game.econ.get("convoy", "idle")) == "arrived":
			return "粮车已归村，去治政清点（%d/%d 趟）" % [
				int(Game.econ.get("convoy_done", 0)), Econ.CONVOY_GOAL]
		if not Econ.convoy_goal_done(Game.econ):
			return "目标：运粮 %d/%d 趟（治政→粮道发车）" % [
				int(Game.econ.get("convoy_done", 0)), Econ.CONVOY_GOAL]
		return "目标：去黄巾大营中央，开关东门"
	if not Game.has_flag("quest"):
		return "目标：找村长接任务（村中左侧）"
	if not (Game.has_flag("zf") and Game.has_flag("gy")):
		var parts: Array = []
		if not Game.has_flag("zf"):
			parts.append("张飞（村东肉铺）")
		if not Game.has_flag("gy"):
			parts.append("关羽（村北村口）")
		return "目标：召集 " + "、".join(parts)
	if not Game.has_flag("oath"):
		return "目标：去村南桃园石台结义（地图左下，标记 ▼）"
	if not Game.has_flag("def_c_boss"):
		return "目标：从北门北上讨贼"
	return "目标：进入黄巾大营，击败张角"


func _build_terrain_sprites() -> void:
	for y in rows:
		var row: String = map_rows[y]
		for x in cols:
			var ch := row.substr(x, 1)
			if SOLID_CHARS.contains(ch):
				solid[Vector2i(x, y)] = true
			var hv := Ground.hsh(x, y)
			var base := Vector2(x * T + 8, y * T + 16)
			if ch == "T" and (x + y) % 2 == 0:
				var k: String = ["green", "green", "green", "yellow"][hv % 4]
				# 地图下沿的树放到角色后面，避免树冠遮住玩家
				var z := -1 if y >= rows - 2 else 0
				_sprite_at("res://assets/props/tree_%s.png" % k, base, Vector2(-24, -94), z)
			elif ch == "t":
				var k2: String = ["green", "yellow", "green", "gold"][hv % 4]
				_sprite_at("res://assets/props/tree_small_%s.png" % k2, base, Vector2(-16, -60))
			elif ch == "p":
				_sprite_at("res://assets/props/tree_small_orange.png", base, Vector2(-16, -60))


func _build_houses() -> void:
	for h in map["houses"]:
		var tx: int = int(h["tx"])
		var ty: int = int(h["ty"])
		var w: int = int(h["w"])
		var tex: Texture2D = _tex("res://assets/buildings/%s.png" % h["img"])
		# 素材本体是 w 列、5 行；屋顶左右各多出半格。
		var body_w: int = maxi(1, int(round((tex.get_width() - 16) / 16.0)))
		var body_h: int = maxi(1, int(round((tex.get_height() - 16) / 16.0)))
		for yy in range(ty, ty + body_h):
			for xx in range(tx, tx + body_w):
				solid[Vector2i(xx, yy)] = true
		# 屋檐两侧也挡住上半部分，避免从屋顶边角穿进建筑。
		for yy in range(ty, mini(ty + 2, ty + body_h)):
			var left := Vector2i(tx - 1, yy)
			var right := Vector2i(tx + body_w, yy)
			if not events.has(left):
				solid[left] = true
			if not events.has(right):
				solid[right] = true
		var pos := Vector2(tx * T + w * 8, (ty + body_h) * T)
		_sprite_at("res://assets/buildings/%s.png" % h["img"], pos, Vector2(-(w * 8 + 8), -88))
		var door_y: int = ty + body_h - 1
		for dx in [w / 2 - 1, w / 2]:
			events[Vector2i(tx + dx, door_y)] = {"type": "door", "action": h["action"]}


func _build_props() -> void:
	for p in map["props"]:
		var t := Vector2i(int(p["x"]), int(p["y"]))
		solid[t] = true
		var fw: int = int(p["fw"])
		var fh: int = int(p["fh"])
		var s := _sprite_at("res://assets/props/%s.png" % p["img"], Actor.tile_pos(t), Vector2(-fw / 2.0, -(fh - 4)))
		s.region_enabled = true
		s.region_rect = Rect2(0, 0, fw, fh)
		anim_props.append({"sprite": s, "frames": int(p["frames"]), "fw": fw, "fh": fh})


func _build_chests() -> void:
	for c in map["chests"]:
		var t := Vector2i(int(c["x"]), int(c["y"]))
		solid[t] = true
		var s := _sprite_at("res://assets/chars/free_chests.png", Actor.tile_pos(t), Vector2(-9, -31))
		s.region_enabled = true
		_set_chest_frame(s, Game.has_flag("chest_" + String(c["id"])))
		chests[t] = {"data": c, "sprite": s}


func _set_chest_frame(s: Sprite2D, opened: bool) -> void:
	s.region_rect = Rect2(0, 96 if opened else 0, 18, 32)


func _build_npcs() -> void:
	for n in map["npcs"]:
		var id: String = n["id"]
		if id == "zhangfei" and Game.has_flag("zf"):
			continue
		if id == "guanyu" and Game.has_flag("gy"):
			continue
		var tr: Dictionary = n.get("trainer", {})
		if tr.get("vanish", false) and Game.has_flag("def_" + id):
			continue
		var a := Actor.new()
		a.setup(n["sheet"], int(n["idx"]))
		ents.add_child(a)
		a.place(Vector2i(int(n["x"]), int(n["y"])))
		a.set_dir(int(n["dir"]))
		a.data = n
		npcs[id] = a


# ------------------------------------------------------------ 每帧
func _process(delta: float) -> void:
	anim_t += delta
	if Game.ui != null:
		Game.ui.tick_hud()
	_update_guide()
	var f := int(anim_t * 6.0)
	for ap in anim_props:
		ap["sprite"].region_rect = Rect2((f % int(ap["frames"])) * int(ap["fw"]), 0, int(ap["fw"]), int(ap["fh"]))
	if cooldown > 0.0:
		cooldown -= delta
		return
	if Game.busy or moving:
		return
	if Input.is_action_pressed("up"):
		_try_move(3)
	elif Input.is_action_pressed("down"):
		_try_move(0)
	elif Input.is_action_pressed("left"):
		_try_move(1)
	elif Input.is_action_pressed("right"):
		_try_move(2)
	elif Input.is_action_just_pressed("confirm"):
		_interact()
	elif Input.is_action_just_pressed("menu") or Input.is_action_just_pressed("cancel"):
		_open_menu()


func _unlock() -> void:
	await Game.wait_frames(2)
	cooldown = 0.2
	Game.busy = false


func _npc_at(t: Vector2i) -> Actor:
	for id in npcs:
		var a: Actor = npcs[id]
		if a.tile == t:
			return a
	return null


func _blocked(t: Vector2i) -> bool:
	if t.x < 0 or t.y < 0 or t.x >= cols or t.y >= rows:
		return true
	if solid.has(t) or chests.has(t):
		return true
	return _npc_at(t) != null


func _warp_ok(ev: Dictionary) -> bool:
	var need: String = ev.get("need", "")
	return need == "" or Game.has_flag(need)


# ------------------------------------------------------------ 移动
func _try_move(dir: int) -> void:
	var d: Vector2i = DIRS[dir]
	player.set_dir(dir)
	var target := player.tile + d
	var ev = events.get(target)
	if ev != null and ev["type"] == "warp" and not _warp_ok(ev):
		Game.busy = true
		await Game.ui.say(DB.TEXT[ev["deny"]])
		await _unlock()
		return
	if _blocked(target):
		if ev != null and ev["type"] == "door":
			Game.busy = true
			await _run_event(ev)
			await _unlock()
		return
	moving = true
	step_parity = not step_parity
	player.set_frame(0 if step_parity else 2)
	var tw := create_tween()
	tw.tween_property(player, "position", Actor.tile_pos(target), 0.16)
	await tw.finished
	player.tile = target
	player.set_frame(1)
	moving = false
	await _after_step()


func _after_step() -> void:
	Game.px = player.tile.x
	Game.py = player.tile.y
	Game.pdir = player.dir
	Game.steps += 1
	# 治政：累计步数，跨季时自动结算一次产出。
	if Econ.add_steps(Game.econ, 1):
		var lines: Array = Econ.advance_season(Game.econ)
		Game.save_game()
		Game.busy = true
		await Game.ui.say(lines)
		await _unlock()
		return
	# 粮道：每走一步推进粮车，被劫则拉进护粮战。
	if String(Game.econ.get("convoy", "idle")) == "moving":
		var evs: Array = Econ.advance_convoy(Game.econ, 1)
		if not evs.is_empty():
			Game.busy = true
			await _convoy_events(evs)
			await _unlock()
			return
	var ev = events.get(player.tile)
	if ev != null and ev["type"] == "warp":
		Game.busy = true
		await _change_map(ev["to"], Vector2i(int(ev["tx"]), int(ev["ty"])), int(ev["dir"]))
		await _unlock()
		return
	var tr := _check_sight()
	if tr != null:
		Game.busy = true
		await _trainer_challenge(tr)
		return
	var ch := String(map_rows[player.tile.y]).substr(player.tile.x, 1)
	if ch == "\"" and map["enc"].size() > 0:
		steps_since_enc += 1
		if steps_since_enc >= 3 and randf() < float(map["enc_rate"]):
			steps_since_enc = 0
			Game.busy = true
			await _wild_battle()


func _change_map(id: String, tile: Vector2i, dir: int) -> void:
	await Game.ui.fade_to(1.0, 0.25)
	load_map(id, tile, dir)
	await Game.ui.fade_to(0.0, 0.25)
	Game.save_game()


# ------------------------------------------------------------ 战斗入口
func _pick_enc() -> Array:
	var total := 0
	for e in map["enc"]:
		total += int(e[3])
	var r := randi_range(1, total)
	for e in map["enc"]:
		r -= int(e[3])
		if r <= 0:
			return e
	return map["enc"][0]


func _wild_battle() -> void:
	var e: Array = _pick_enc()
	var unit := DB.make_unit(e[0], randi_range(int(e[1]), int(e[2])), false)
	var res: String = await Game.battle.run([unit], {"wild": true})
	if res == "lose":
		await _defeat()
		return
	await _unlock()


func _defeat() -> void:
	await Game.ui.say(["刘备军败退了……", "（金币减少了两成，众人在桃园村被军医救起）"])
	Game.gold = int(Game.gold * 0.8)
	Game.heal_party()
	await _change_map("village", Vector2i(13, 9), 0)
	await _unlock()


# ------------------------------------------------------------ 粮道（运粮护送）
## 处理一步之内发生的粮道事件：被劫 -> 拉进护粮战；运达 -> 提示入仓。
func _convoy_events(evs: Array) -> void:
	for e in evs:
		match String(e.get("type", "")):
			"beat":
				await _convoy_beat(int(e.get("index", 0)))
			"raid":
				await _convoy_raid(int(e.get("cargo", 0)), int(e.get("left", 0)))
			"lost":
				await Game.ui.say(DB.TEXT["convoy_lost_all"])
			"arrived":
				var trip: int = int(Game.econ.get("convoy_done", 0))
				var arrived_lines: Array = DB.TEXT["convoy_arrive_second" if trip >= Econ.CONVOY_GOAL else "convoy_arrive_first"]
				await Game.ui.say(arrived_lines)
				await Game.ui.say("粮车抵达前线，%d 粮已入仓。\n回村清点即可再发下一趟。" % int(e.get("cargo", 0)))
				# 军令达标：运满两趟即可出关，给一次性提示与奖励。
				if Econ.convoy_goal_done(Game.econ) and not Game.has_flag("convoy_goal"):
					Game.set_flag("convoy_goal")
					Game.gold += 300
					await Game.ui.say(DB.TEXT["convoy_goal_done"])
					await Game.ui.say(DB.TEXT["convoy_reward"])
	Game.save_game()


## 途中剧情节点：按当前趟数选第一趟/第二趟台词。
func _convoy_beat(index: int) -> void:
	if index < 0 or index >= Econ.CONVOY_MILESTONES.size():
		return
	var trip: int = int(Game.econ.get("convoy_done", 0))
	var suffix: String = "second" if trip >= 1 else "first"
	var key: String = "convoy_beat_%d_%s" % [index + 1, suffix]
	if DB.TEXT.has(key):
		await Game.ui.say(DB.TEXT[key])


## 护粮战：与劫粮的黄巾流寇交手，胜负决定粮草去向。
func _convoy_raid(lost: int, left: int) -> void:
	await Game.ui.say(DB.TEXT["convoy_raid_intro"])
	if left <= 0:
		return
	await Game.ui.say("（本趟已被抢走 %d 粮，还剩 %d）" % [lost, left])
	var lvl: int = maxi(3, int(Game.party[0]["level"]))
	var foes: Array = [
		DB.make_unit("yt_soldier", lvl, false),
		DB.make_unit("yt_archer", lvl, false),
	]
	var res: String = await Game.battle.run(foes, {"trainer": true, "title": "黄巾流寇"})
	var lines: Array = Econ.settle_raid(Game.econ, res == "win")
	await Game.ui.say(DB.TEXT["convoy_raid_win" if res == "win" else "convoy_raid_lose"])
	await Game.ui.say(lines)
	if res == "lose":
		Game.heal_party()
		await Game.ui.say("（众人退到路旁整顿，粮车暂且保住了一部分）")


func _check_sight() -> Actor:
	for id in npcs:
		var a: Actor = npcs[id]
		if not a.data.has("trainer") or Game.has_flag("def_" + id):
			continue
		var sight: int = int(a.data["trainer"]["sight"])
		var d: Vector2i = DIRS[a.dir]
		for k in range(1, sight + 1):
			var t := a.tile + d * k
			if t == player.tile:
				return a
			if solid.has(t) or t.x < 0 or t.y < 0 or t.x >= cols or t.y >= rows or _npc_at(t) != null:
				break
	return null


func _trainer_challenge(npc: Actor) -> void:
	var mark := Label.new()
	mark.text = "!"
	mark.add_theme_font_size_override("font_size", 12)
	mark.add_theme_color_override("font_color", Color(1, 0.3, 0.25))
	mark.position = Vector2(-3, -34)
	npc.add_child(mark)
	await Game.wait_secs(0.55)
	mark.queue_free()
	var d: Vector2i = DIRS[npc.dir]
	while absi(npc.tile.x - player.tile.x) + absi(npc.tile.y - player.tile.y) > 1:
		npc.tile += d
		var tw := create_tween()
		tw.tween_property(npc, "position", Actor.tile_pos(npc.tile), 0.14)
		await tw.finished
	player.set_dir(OPPOSITE[npc.dir])
	await _trainer_battle(npc)


func _trainer_battle(npc: Actor) -> void:
	var t: Dictionary = npc.data["trainer"]
	var intro: String = t["intro"]
	var romance: bool = String(t.get("mode", "")) == "romance"
	if romance:
		intro = "romance_hint"
	await Game.ui.say(DB.TEXT[intro] if DB.TEXT.has(intro) else [intro])
	var enemies: Array = []
	for e in t["team"]:
		enemies.append(DB.make_unit(e[0], int(e[1]), false))
	var opts: Dictionary = {"trainer": true, "boss": bool(t.get("boss", false)), "title": npc.data.get("name", "")}
	if romance:
		opts["mode"] = "romance"
	var res: String = await Game.battle.run(enemies, opts)
	# 治政：寻常战按胜负结算；演义战按士气结算，粮草与兵力直接参战。
	var settle: Array = []
	if romance:
		settle = Econ.settle_romance(Game.econ, res == "win", int(Game.battle.ally_morale))
	else:
		settle = Econ.settle_battle(Game.econ, res == "win")
	if res == "lose":
		await _defeat()
		return
	if res != "win":
		await _unlock()
		return
	Game.set_flag("def_" + String(npc.data["id"]))
	if not settle.is_empty():
		await Game.ui.say(settle)
	match npc.data["kind"]:
		"boss1":
			await Game.ui.say(DB.TEXT["cheng_win"])
			npcs.erase(npc.data["id"])
			npc.queue_free()
		"boss_final":
			await Game.ui.say(DB.TEXT["zhang_win"])
			Game.main.play_ending()
			return
		"boss_chapter2":
			await Game.ui.say(DB.TEXT["lvbu_win"])
			npcs.erase(npc.data["id"])
			npc.queue_free()
			Game.main.play_chapter2_ending()
			return
		_:
			await Game.ui.say(DB.TEXT["sentry_win"])
	await _unlock()


# ------------------------------------------------------------ 互动
func _interact() -> void:
	var target: Vector2i = player.tile + DIRS[player.dir]
	var npc := _npc_at(target)
	if npc != null:
		Game.busy = true
		npc.set_dir(OPPOSITE[player.dir])
		await _talk(npc)
		return
	if chests.has(target):
		Game.busy = true
		await _open_chest(target)
		await _unlock()
		return
	var ev = events.get(target)
	if ev != null and ev["type"] != "warp":
		Game.busy = true
		await _run_event(ev)
		await _unlock()


func _open_menu() -> void:
	Game.busy = true
	var r: String = await Game.ui.pause_menu()
	if r == "title":
		Game.main.to_title()
		return
	await _unlock()


func _open_chest(t: Vector2i) -> void:
	var c: Dictionary = chests[t]["data"]
	var key := "chest_" + String(c["id"])
	if Game.has_flag(key):
		await Game.ui.say("箱子是空的。")
		return
	Game.set_flag(key)
	_set_chest_frame(chests[t]["sprite"], true)
	var parts: Array = []
	if String(c["item"]) != "":
		Game.add_item(c["item"], int(c["n"]))
		parts.append("%s×%d" % [DB.ITEMS[c["item"]]["name"], int(c["n"])])
	if int(c["gold"]) > 0:
		Game.gold += int(c["gold"])
		parts.append("%d金" % int(c["gold"]))
	await Game.ui.say("打开了宝箱！\n获得：" + "、".join(parts))


func _join_level() -> int:
	return maxi(3, int(Game.party[0]["level"]))


func _talk(npc: Actor) -> void:
	var kind: String = npc.data["kind"]
	match kind:
		"elder":
			if not Game.has_flag("quest"):
				await Game.ui.say(DB.TEXT["elder_1"])
				Game.set_flag("quest")
			elif not (Game.has_flag("zf") and Game.has_flag("gy")):
				await Game.ui.say(DB.TEXT["elder_2"])
			elif not Game.has_flag("oath"):
				await Game.ui.say(DB.TEXT["elder_3"])
			elif not Game.has_flag("def_c_boss"):
				await Game.ui.say(DB.TEXT["elder_4"])
			elif Econ.convoy_goal_done(Game.econ):
				await Game.ui.say(DB.TEXT["elder_gate_ready"])
			else:
				await Game.ui.say(DB.TEXT["elder_5"])
			# 治政入口：接完任务后村长可代管村务。
			if Game.has_flag("quest"):
				var pick: int = await Game.ui.ask("要过问村中政务吗？", ["治政", "不必"])
				if pick == 0:
					await Game.ui.govern()
				else:
					await Game.ui.say(DB.TEXT["elder_convoy"])
		"zhangfei":
			if not Game.has_flag("quest"):
				await Game.ui.say(DB.TEXT["zf_need_quest"])
			else:
				await Game.ui.say(DB.TEXT["zf_offer"])
				Game.add_hero("zhangfei", _join_level())
				Game.set_flag("zf")
				await Game.ui.say(DB.TEXT["zf_joined"])
				npcs.erase("zhangfei")
				npc.queue_free()
		"guanyu":
			await _talk_guanyu(npc)
		"shopkeeper":
			await Game.ui.say(DB.TEXT["shop_greet"])
			await Game.ui.shop()
		"healer":
			await Game.ui.say(DB.TEXT["healer"])
			Game.heal_party()
		"grain_officer":
			await Game.ui.say(DB.TEXT["grain_officer"])
		"envoy":
			await Game.ui.say(DB.TEXT["envoy"])
		"guard":
			await Game.ui.say(DB.TEXT["gate_ok"] if Game.has_flag("oath") else DB.TEXT["gate_deny"])
		"trainer", "boss1", "boss_final", "boss_chapter2":
			if Game.has_flag("def_" + String(npc.data["id"])):
				await Game.ui.say(DB.TEXT["sentry_after"])
			else:
				await _trainer_battle(npc)
				return
		_:
			if DB.TEXT.has(kind):
				await Game.ui.say(DB.TEXT[kind])
	await _unlock()


func _talk_guanyu(npc: Actor) -> void:
	if not Game.has_flag("quest"):
		await Game.ui.say(DB.TEXT["gy_need_quest"])
		return
	await Game.ui.say(DB.TEXT["gy_offer"])
	var pick: int = await Game.ui.ask("与关羽切磋吗？", ["切磋", "再等等"])
	if pick != 0:
		return
	var lvl := maxi(4, int(Game.party[0]["level"]))
	var foe := DB.make_unit("guanyu", lvl, true)
	var res: String = await Game.battle.run([foe], {"friendly": true, "title": "关羽"})
	if res == "win":
		await Game.ui.say(DB.TEXT["gy_win"])
		Game.add_hero("guanyu", _join_level())
		Game.set_flag("gy")
		npcs.erase("guanyu")
		npc.queue_free()
	else:
		Game.heal_party()
		await Game.ui.say(DB.TEXT["gy_lose"])


func _run_event(ev: Dictionary) -> void:
	match ev["type"]:
		"door":
			match ev["action"]:
				"shop":
					await Game.ui.say(DB.TEXT["shop_greet"])
					await Game.ui.shop()
				"elder_house":
					await Game.ui.say("村长的家。门口晾着几张草席。")
				"villager_house":
					await Game.ui.say("门锁着，主人似乎不在家。")
				"tent":
					await Game.ui.say("大帐的门帘紧闭，里面传来阴森的诵经声……")
				"alliance_tent":
					await Game.ui.say("盟军大帐。帐外传来吕布的笑声，众诸侯无人敢应战。")
				"chapter_gate":
					await _chapter_gate()
		"story":
			await _story_point(String(ev.get("id", "")))
		"altar":
			if Game.has_flag("oath"):
				await Game.ui.say(DB.TEXT["oath_done"])
			elif Game.has_flag("zf") and Game.has_flag("gy"):
				await Game.ui.say(DB.TEXT["oath"])
				Game.set_flag("oath")
				Game.add_item("wine", 3)
				Game.add_item("charm", 1)
				Game.add_item("ration", 2)
				Game.gold += 200
				Game.heal_party()
			else:
				await Game.ui.say(DB.TEXT["oath_need"])
		"bonfire":
			await Game.ui.say(DB.TEXT["bonfire"])
			Game.heal_party()
			Game.save_game()


# ------------------------------------------------------------ 剧情点 / 章节门
## 一次性剧情点：旗标去重，部分点位附奖励。
func _story_point(id: String) -> void:
	if id == "" or Game.has_flag(id):
		return
	if not DB.TEXT.has(id):
		return
	Game.set_flag(id)
	await Game.ui.say(DB.TEXT[id])
	# 第一条可追踪因果链：早期救助百姓的选择，会在后续野外章节得到回应。
	if id == "v_refugee" and Game.history_choice("refugees") == "":
		var pick: int = await Game.ui.ask("流民已无粮度日。你打算如何做？", ["拿出10金赈济", "保留军资"])
		if pick == 0 and Game.gold >= 10:
			Game.gold -= 10
			Game.record_history_choice("refugees", "relief", {"refugees_helped": true})
			await Game.ui.say("刘备：先让老弱妇孺吃上一口饭。\n（花费10金，流民记住了这份恩情。）")
		elif pick == 0:
			Game.record_history_choice("refugees", "relief_unaffordable")
			await Game.ui.say("眼下军资不足，刘备只能记下此事，待日后再寻机会。")
		else:
			Game.record_history_choice("refugees", "reserve")
			await Game.ui.say("刘备：前路尚有战事，眼下只能先保留军资。")
	if id == "f_refugee" and Game.has_history_consequence("refugees_helped"):
		await Game.ui.say("流民：恩公！我们一直记着你的救命之恩。\n前面有一处遗落的粮袋，请收下，留作行军之用。")
		Game.add_item("ration", 1)
		await Game.ui.say("（获得兵粮×1）")
	if id == "f_camp_ruin":
		Game.gold += 60
		Game.add_item("ration", 2)
		await Game.ui.say("（获得了 60 金与兵粮×2）")
	Game.save_game()


## 关东门：第一章出口。需击败张角且运粮达标。
func _chapter_gate() -> void:
	var chk: Dictionary = Econ.can_open_gate(
		Game.econ, Game.has_flag("cleared"), Game.has_flag("chapter2"))
	match String(chk["why"]):
		"already":
			await Game.ui.say(DB.TEXT["gate_ok"])
			return
		"locked":
			await Game.ui.say(DB.TEXT["gate_locked"])
			return
		"partial":
			var done: int = int(chk.get("done", 0))
			await Game.ui.say([
				String(DB.TEXT["gate_partial"][0]) % [done, Econ.CONVOY_GOAL - done],
				DB.TEXT["gate_partial"][1],
			])
			return
	await Game.ui.say(DB.TEXT["gate_open"])
	Game.set_flag("chapter2")
	if Game.main != null:
		await Game.main._start_chapter2()
