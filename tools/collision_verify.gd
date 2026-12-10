extends Node
## 验证四张地图的树木、建筑、屋檐、道具、宝箱、NPC 阻挡。

var failed: bool = false


func _ready() -> void:
	await _verify()
	_finish()


func _verify() -> void:
	Game.new_game()
	var ui := UI.new()
	var world := World.new()
	get_tree().root.add_child.call_deferred(ui)
	get_tree().root.add_child.call_deferred(world)
	await get_tree().process_frame
	await get_tree().process_frame
	Game.ui = ui

	for id in Maps.ALL.keys():
		var m: Dictionary = Maps.ALL[id]
		world.load_map(String(id), Vector2i(int(m["start"][0]), int(m["start"][1])), 0)

		var solid_chars: int = 0
		for y in world.rows:
			var row: String = world.map_rows[y]
			for x in world.cols:
				var ch: String = row.substr(x, 1)
				if World.SOLID_CHARS.contains(ch):
					solid_chars += 1
					var t := Vector2i(x, y)
					if not world.solid.has(t):
						_fail("%s: 地形 %s (%d,%d) 未标记为阻挡" % [id, ch, x, y])
					if not world._blocked(t):
						_fail("%s: 地形 %s (%d,%d) 仍可通行" % [id, ch, x, y])

		for h in m["houses"]:
			var tex: Texture2D = load("res://assets/buildings/%s.png" % h["img"])
			var bw: int = maxi(1, int(round((tex.get_width() - 16) / 16.0)))
			var bh: int = maxi(1, int(round((tex.get_height() - 16) / 16.0)))
			for yy in range(int(h["ty"]), int(h["ty"]) + bh):
				for xx in range(int(h["tx"]), int(h["tx"]) + bw):
					if not world.solid.has(Vector2i(xx, yy)):
						_fail("%s: 建筑主体 (%d,%d) 未阻挡" % [id, xx, yy])
			for yy in range(int(h["ty"]), mini(int(h["ty"]) + 2, int(h["ty"]) + bh)):
				for xx in [int(h["tx"]) - 1, int(h["tx"]) + bw]:
					var t := Vector2i(xx, yy)
					if not world.events.has(t) and not world.solid.has(t):
						_fail("%s: 屋檐 (%d,%d) 未阻挡" % [id, xx, yy])
			for dx in [int(h["w"]) / 2 - 1, int(h["w"]) / 2]:
				if not world.events.has(Vector2i(int(h["tx"]) + dx, int(h["ty"]) + bh - 1)):
					_fail("%s: 建筑门事件缺失" % id)

		for p in m["props"]:
			if not world.solid.has(Vector2i(int(p["x"]), int(p["y"]))):
				_fail("%s: 道具 (%s,%s) 未阻挡" % [id, p["x"], p["y"]])
		for c in m["chests"]:
			if not world.solid.has(Vector2i(int(c["x"]), int(c["y"]))):
				_fail("%s: 宝箱 (%s,%s) 未阻挡" % [id, c["x"], c["y"]])
		for npc in world.npcs.values():
			if not world._blocked(npc.tile):
				_fail("%s: NPC %s 所在格未阻挡" % [id, npc.data.get("id", "?")])

		var start := Vector2i(int(m["start"][0]), int(m["start"][1]))
		if world._blocked(start):
			_fail("%s: 出生点被阻挡" % id)
		print("COLLISION_OK: %s terrain=%d houses=%d props=%d chests=%d npcs=%d" % [
			id, solid_chars, m["houses"].size(), m["props"].size(), m["chests"].size(), world.npcs.size()])


func _fail(msg: String) -> void:
	failed = true
	push_error(msg)


func _finish() -> void:
	if failed:
		print("COLLISION_VERIFY: FAIL")
	else:
		print("COLLISION_VERIFY: PASS")
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(1 if failed else 0)
