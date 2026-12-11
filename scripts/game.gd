extends Node
## 全局状态（autoload "Game"）：队伍、背包、旗标、存档、输入映射、通用工具。

const SAVE_PATH := "user://savegame.json"

var party: Array = []
var inventory: Dictionary = {}
var gold: int = 0
var flags: Dictionary = {}
# 玩家对历史事件的选择与长期后果；独立于普通剧情旗标，随存档持久化。
var history_choices: Dictionary = {}
var history_consequences: Dictionary = {}
var map_id: String = "village"
var px: int = 13
var py: int = 9
var pdir: int = 0
var steps: int = 0
var play_time: float = 0.0

var busy: bool = false          # 剧情/菜单/战斗期间锁住世界输入
var ui = null                   # UI (CanvasLayer)
var battle = null               # Battle (CanvasLayer)
var main = null                 # Main (Node)
var font: Font = null
var ui_theme: Theme = null

# ------------------------------------------------------------ 治政（经营层）
# 粮草：养兵与出征消耗；民心：影响产出、征兵上限与兵变风险；
# 兵力：出征时的可战之兵，战斗结束后按胜负损耗。
var econ: Dictionary = {}
# 军师关系：0-100，演义关的计谋效果随关系值提升，战后累积。
var advisors: Dictionary = {}
# 纯经营策略模式进度（阶段、战役、疆域）。
var strategy: Dictionary = {}

const NAV_DELAY := 0.26
const NAV_INTERVAL := 0.075
var _nav_start: Dictionary = {}
var _nav_repeat: Dictionary = {}


func _ready() -> void:
	_setup_input()
	_setup_theme()
	econ = Econ.make()
	advisors = {}
	strategy = {}


func _process(delta: float) -> void:
	play_time += delta


# ------------------------------------------------------------ 输入
func _add_action(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func _setup_input() -> void:
	_add_action("up", [KEY_UP, KEY_W])
	_add_action("down", [KEY_DOWN, KEY_S])
	_add_action("left", [KEY_LEFT, KEY_A])
	_add_action("right", [KEY_RIGHT, KEY_D])
	_add_action("confirm", [KEY_Z, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_J])
	_add_action("cancel", [KEY_X, KEY_ESCAPE, KEY_BACKSPACE, KEY_K])
	_add_action("page_up", [KEY_Q, KEY_PAGEUP])
	_add_action("page_down", [KEY_E, KEY_PAGEDOWN])
	_add_action("menu", [KEY_M, KEY_TAB])


func nav_pressed(action: String) -> bool:
	## 菜单导航用：首次按下立即触发，按住 0.26 秒后匀速重复。
	if Input.is_action_just_pressed(action):
		_nav_start[action] = Time.get_ticks_usec()
		_nav_repeat[action] = false
		return true
	if not Input.is_action_pressed(action):
		_nav_start.erase(action)
		_nav_repeat.erase(action)
		return false
	if not _nav_start.has(action):
		return false
	var elapsed: float = float(Time.get_ticks_usec() - int(_nav_start[action])) / 1000000.0
	if not bool(_nav_repeat.get(action, false)):
		if elapsed >= NAV_DELAY:
			_nav_repeat[action] = true
			_nav_start[action] = Time.get_ticks_usec()
			return true
		return false
	if elapsed >= NAV_INTERVAL:
		_nav_start[action] = Time.get_ticks_usec()
		return true
	return false


func clear_nav() -> void:
	_nav_start.clear()
	_nav_repeat.clear()


func wait_confirm() -> void:
	## 先等一帧，避免把触发本次等待的那次按键重复计入。
	await get_tree().process_frame
	while not Input.is_action_just_pressed("confirm"):
		await get_tree().process_frame


func wait_frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func wait_secs(t: float) -> void:
	await get_tree().create_timer(t).timeout


# ------------------------------------------------------------ 字体与主题
func _setup_theme() -> void:
	ui_theme = Theme.new()
	if ResourceLoader.exists("res://assets/fonts/game.otf"):
		font = load("res://assets/fonts/game.otf")
		ui_theme.default_font = font
	ui_theme.default_font_size = 12


# ------------------------------------------------------------ 新游戏 / 存档
func new_game() -> void:
	party = [DB.make_unit("liubei", 3, true)]
	inventory = {"wine": 3}
	gold = 50
	flags = {}
	history_choices = {}
	history_consequences = {}
	econ = Econ.make()
	advisors = {}
	strategy = {}
	map_id = "village"
	px = 13
	py = 9
	pdir = 0
	steps = 0
	play_time = 0.0


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> bool:
	var data := {
		"party": party, "inventory": inventory, "gold": gold, "flags": flags,
		"history_choices": history_choices, "history_consequences": history_consequences,
		"map_id": map_id, "px": px, "py": py, "pdir": pdir, "steps": steps, "play_time": play_time,
		"econ": econ, "advisors": advisors, "strategy": strategy,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	return true


func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = _fix(parsed)
	party = d.get("party", [])
	for u in party:
		if not u.has("stg"):
			u["stg"] = {"atk": 0, "def": 0}
		if not u.has("status"):
			u["status"] = {}
	inventory = d.get("inventory", {})
	gold = int(d.get("gold", 0))
	flags = d.get("flags", {})
	history_choices = d.get("history_choices", {})
	history_consequences = d.get("history_consequences", {})
	map_id = String(d.get("map_id", "village"))
	px = int(d.get("px", 13))
	py = int(d.get("py", 9))
	pdir = int(d.get("pdir", 0))
	steps = int(d.get("steps", 0))
	play_time = float(d.get("play_time", 0.0))
	econ = Econ.normalize(d.get("econ", {}))
	advisors = d.get("advisors", {})
	for k in advisors.keys():
		advisors[k] = clampi(int(advisors[k]), 0, 100)
	strategy = d.get("strategy", {})
	if typeof(strategy) != TYPE_DICTIONARY:
		strategy = {}
	if party.is_empty():
		return false
	return true


func _fix(v):
	## JSON 里所有数字都会变成 float，这里把整数值还原为 int。
	match typeof(v):
		TYPE_FLOAT:
			if v == floorf(v):
				return int(v)
			return v
		TYPE_DICTIONARY:
			var d := {}
			for k in v:
				d[k] = _fix(v[k])
			return d
		TYPE_ARRAY:
			var a := []
			for e in v:
				a.append(_fix(e))
			return a
	return v


func fmt_time() -> String:
	var s := int(play_time)
	return "%d:%02d:%02d" % [s / 3600, (s % 3600) / 60, s % 60]


# ------------------------------------------------------------ 旗标 / 背包
func has_flag(k: String) -> bool:
	return bool(flags.get(k, false))


func set_flag(k: String, v: bool = true) -> void:
	flags[k] = v


func record_history_choice(event_id: String, choice_id: String, consequences: Dictionary = {}) -> bool:
	## 每个历史事件只记录首次选择，避免重复触发时覆盖既有因果。
	if event_id == "" or choice_id == "" or history_choices.has(event_id):
		return false
	history_choices[event_id] = choice_id
	for key in consequences:
		history_consequences[String(key)] = consequences[key]
	return true


func history_choice(event_id: String) -> String:
	return String(history_choices.get(event_id, ""))


func has_history_consequence(key: String) -> bool:
	return bool(history_consequences.get(key, false))


func advisor_relation(id: String) -> int:
	return clampi(int(advisors.get(id, 0)), 0, 100)


func add_relation(id: String, n: int) -> void:
	if id == "":
		return
	advisors[id] = clampi(advisor_relation(id) + n, 0, 100)


func add_item(id: String, n: int = 1) -> void:
	inventory[id] = int(inventory.get(id, 0)) + n


func remove_item(id: String, n: int = 1) -> void:
	var c := int(inventory.get(id, 0)) - n
	if c <= 0:
		inventory.erase(id)
	else:
		inventory[id] = c


func item_count(id: String) -> int:
	return int(inventory.get(id, 0))


# ------------------------------------------------------------ 队伍
func add_hero(id: String, level: int) -> void:
	for u in party:
		if u["id"] == id:
			return
	party.append(DB.make_unit(id, level, true))


func first_alive() -> int:
	for i in party.size():
		if int(party[i]["hp"]) > 0:
			return i
	return -1


func any_alive() -> bool:
	return first_alive() >= 0


func restore_pp(u: Dictionary) -> void:
	for s in u["skills"]:
		s["pp"] = int(DB.SKILLS[s["id"]]["pp"])


func reset_stages(u: Dictionary) -> void:
	u["stg"] = {"atk": 0, "def": 0}
	u["status"] = {}


func heal_party() -> void:
	for u in party:
		u["hp"] = u["maxhp"]
		restore_pp(u)
		reset_stages(u)


func revive_party_after_defeat() -> void:
	for u in party:
		u["hp"] = maxi(1, int(u["maxhp"]) / 2) if int(u["hp"]) <= 0 else int(u["hp"])
		reset_stages(u)
	gold = int(gold * 0.8)


# ------------------------------------------------------------ 经验与升级
func add_exp(u: Dictionary, amount: int) -> Array:
	## 返回要显示的消息列表。已倒下的武将不获得经验。
	var msgs: Array = []
	if int(u["hp"]) <= 0 or amount <= 0:
		return msgs
	u["exp"] = int(u["exp"]) + amount
	while int(u["exp"]) >= DB.exp_need(int(u["level"])):
		u["exp"] = int(u["exp"]) - DB.exp_need(int(u["level"]))
		var old_hp := int(u["maxhp"])
		var old_atk := int(u["atk"])
		var old_def := int(u["def"])
		var old_spd := int(u["spd"])
		u["level"] = int(u["level"]) + 1
		DB.recalc(u)
		u["hp"] = mini(int(u["maxhp"]), int(u["hp"]) + int(u["maxhp"]) - old_hp)
		msgs.append("%s 升到了 Lv%d！" % [u["name"], u["level"]])
		msgs.append("体力+%d 攻击+%d 防御+%d 速度+%d" % [
			int(u["maxhp"]) - old_hp, int(u["atk"]) - old_atk, int(u["def"]) - old_def, int(u["spd"]) - old_spd])
		if u["hero"]:
			var learn: Array = DB.HEROES[u["id"]]["learn"].get(int(u["level"]), [])
			for sid in learn:
				_learn_skill(u, sid, msgs)
	return msgs


func _learn_skill(u: Dictionary, sid: String, msgs: Array) -> void:
	for s in u["skills"]:
		if s["id"] == sid:
			return
	var entry := {"id": sid, "pp": int(DB.SKILLS[sid]["pp"])}
	if u["skills"].size() < 4:
		u["skills"].append(entry)
		msgs.append("%s 学会了「%s」！" % [u["name"], DB.SKILLS[sid]["name"]])
		return
	# 技能已满：替换威力最低的一个
	var worst := 0
	var worst_v := 9999
	for i in u["skills"].size():
		var sk: Dictionary = DB.SKILLS[u["skills"][i]["id"]]
		var v: int = int(sk["power"]) if (sk["kind"] == "dmg" or sk["kind"] == "dmg_poison") else 30
		if v < worst_v:
			worst_v = v
			worst = i
	var old_name: String = DB.SKILLS[u["skills"][worst]["id"]]["name"]
	u["skills"][worst] = entry
	msgs.append("%s 忘记了「%s」，学会了「%s」！" % [u["name"], old_name, DB.SKILLS[sid]["name"]])


# ------------------------------------------------------------ 道具使用（菜单与战斗共用）
func can_use_item(item_id: String, u: Dictionary) -> bool:
	var it: Dictionary = DB.ITEMS[item_id]
	var alive := int(u["hp"]) > 0
	match it["kind"]:
		"heal":
			return alive and int(u["hp"]) < int(u["maxhp"])
		"revive":
			return not alive
		"pp":
			if not alive:
				return false
			for s in u["skills"]:
				if int(s["pp"]) < int(DB.SKILLS[s["id"]]["pp"]):
					return true
			return false
		"stat", "exp":
			return alive
	return false


func apply_item(item_id: String, u: Dictionary) -> Array:
	## 假定 can_use_item 已为 true；返回消息列表。
	var it: Dictionary = DB.ITEMS[item_id]
	var msgs: Array = []
	match it["kind"]:
		"heal":
			var before := int(u["hp"])
			u["hp"] = mini(int(u["maxhp"]), before + int(it["value"]))
			msgs.append("%s 回复了 %d 点体力。" % [u["name"], int(u["hp"]) - before])
		"revive":
			u["hp"] = maxi(1, int(u["maxhp"]) * int(it["value"]) / 100)
			msgs.append("%s 复活了！" % u["name"])
		"pp":
			restore_pp(u)
			msgs.append("%s 的技能次数全部恢复了。" % u["name"])
		"stat":
			var st: String = it["stat"]
			u["bonus"][st] = int(u["bonus"][st]) + int(it["value"])
			DB.recalc(u)
			msgs.append("%s 的%s永久提升了 %d！" % [u["name"], {"atk": "攻击", "def": "防御", "spd": "速度"}[st], int(it["value"])])
		"exp":
			msgs.append("%s 读了兵书，获得 %d 点经验。" % [u["name"], int(it["value"])])
			msgs.append_array(add_exp(u, int(it["value"])))
	return msgs
