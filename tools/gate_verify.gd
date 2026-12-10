extends Node
## 章节门控与剧情扩展验证：地图尺寸、关东门、一次性剧情点、粮道闭环条件。

var failed: bool = false


func _ready() -> void:
	await _verify()
	_finish()


func _verify() -> void:
	# 1) 地图确实扩大了
	var expect := {"village": [40, 30], "field": [52, 40], "camp": [36, 30], "alliance": [40, 30]}
	for id in expect:
		var m: Dictionary = Maps.ALL[id]
		var w: int = String(m["rows"][0]).length()
		var h: int = int(m["rows"].size())
		if w < int(expect[id][0]) or h < int(expect[id][1]):
			_fail("%s 地图过小: %dx%d" % [id, w, h])
	_ok("MAP_SIZE village=%dx%d field=%dx%d camp=%dx%d alliance=%dx%d" % [
		_tiles("village")[0], _tiles("village")[1], _tiles("field")[0], _tiles("field")[1],
		_tiles("camp")[0], _tiles("camp")[1], _tiles("alliance")[0], _tiles("alliance")[1]])

	# 2) 关东门实体与门事件
	var camp: Dictionary = Maps.ALL["camp"]
	var gate_prop := false
	for p in camp["props"]:
		if String(p["img"]) == "chapter_gate":
			gate_prop = true
	if not gate_prop:
		_fail("黄巾大营缺少关东门实体")
	var gate_ev: Dictionary = {}
	for e in camp["events"]:
		if String(e.get("action", "")) == "chapter_gate":
			gate_ev = e
	if gate_ev.is_empty():
		_fail("黄巾大营缺少 chapter_gate 门事件")
	_ok("GATE_ENTITY 位置 (%d,%d)，素材已挂接" % [
		int(gate_ev.get("x", -1)), int(gate_ev.get("y", -1))])

	# 3) 一次性剧情点齐全且都有文本
	var total_story := 0
	for id in Maps.ALL:
		for e in Maps.ALL[id]["events"]:
			if String(e.get("type", "")) != "story":
				continue
			total_story += 1
			var sid: String = String(e.get("id", ""))
			if sid == "" or not DB.TEXT.has(sid):
				_fail("剧情点 %s 缺少文本" % sid)
	if total_story < 7:
		_fail("剧情点不足 7 个，实际 %d" % total_story)
	for key in ["v_refugee", "v_grain", "f_refugee", "f_camp_ruin", "c_altar", "c_supply", "a_lords",
			 "gate_locked", "gate_partial", "gate_open", "convoy_goal_done", "convoy_reward",
			 "grain_officer", "envoy", "elder_gate_ready"]:
		if not DB.TEXT.has(key):
			_fail("缺少剧情文本 " + key)
	_ok("STORY_POINTS 一次性剧情点 %d 个，文本齐全" % total_story)

	# 4) 关东门四种条件分支
	var e: Dictionary = Econ.make()
	if Econ.can_open_gate(e, true, false)["ok"]:
		_fail("粮道未达标却可开门")
	e["convoy_done"] = Econ.CONVOY_GOAL
	if Econ.can_open_gate(e, false, false)["ok"]:
		_fail("张角未诛却可开门")
	if Econ.can_open_gate(e, true, true)["ok"]:
		_fail("已进第二章却还能开门")
	if not Econ.can_open_gate(e, true, false)["ok"]:
		_fail("条件齐全却无法开门")
	e["convoy_done"] = 1
	var partial: Dictionary = Econ.can_open_gate(e, true, false)
	if String(partial["why"]) != "partial" or int(partial["done"]) != 1:
		_fail("粮道部分完成的提示数据错误")
	_ok("GATE_COND 四分支 OK（locked/partial/ready/already）")

	# 5) 第一章通关不再自动跳章
	var main_src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	var ending_body: String = _between(main_src, "func play_ending()", "func play_chapter2_ending()")
	if ending_body.contains("_start_chapter2"):
		_fail("play_ending 仍在自动跳转第二章")
	if not ending_body.contains("_enter_world"):
		_fail("play_ending 未回到大营世界")
	_ok("CHAPTER_FLOW 第一章通关回大营，不再自动跳章")

	# 6) 世界层挂接门与剧情点
	var world_src: String = FileAccess.get_file_as_string("res://scripts/world.gd")
	if not world_src.contains("\"chapter_gate\":") or not world_src.contains("_chapter_gate"):
		_fail("world 层未挂接关东门")
	if not world_src.contains("\"story\":") or not world_src.contains("_story_point"):
		_fail("world 层未挂接剧情点")
	_ok("WORLD_HOOK 门与剧情点已挂接")

	# 7) 存档兼容：旧存档缺 convoy_done 时不能误判达标
	var old: Dictionary = Econ.normalize({"food": 50})
	if Econ.convoy_goal_done(old) or Econ.can_open_gate(old, true, false)["ok"]:
		_fail("旧存档缺粮道字段却满足开门条件")
	_ok("GATE_SAVE 旧存档不会误开门")


func _tiles(id: String) -> Array:
	var rows: Array = Maps.ALL[id]["rows"]
	return [String(rows[0]).length(), rows.size()]


func _between(s: String, a: String, b: String) -> String:
	var i: int = s.find(a)
	var j: int = s.find(b, i + 1)
	if i < 0 or j < 0:
		return ""
	return s.substr(i, j - i)


func _ok(msg: String) -> void:
	print(msg)


func _fail(msg: String) -> void:
	failed = true
	print("GATE_FAIL: " + msg)


func _finish() -> void:
	if failed:
		print("GATE_VERIFY: FAIL")
		get_tree().quit(1)
	else:
		print("GATE_VERIFY: PASS")
		get_tree().quit(0)
