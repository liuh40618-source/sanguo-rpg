extends Node
## 验证优化后的键位映射与菜单长按重复。

var failed: bool = false


func _ready() -> void:
	await _verify()
	_finish()


func _verify() -> void:
	var expected: Dictionary = {
		"up": [KEY_UP, KEY_W],
		"down": [KEY_DOWN, KEY_S],
		"left": [KEY_LEFT, KEY_A],
		"right": [KEY_RIGHT, KEY_D],
		"confirm": [KEY_Z, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_J],
		"cancel": [KEY_X, KEY_ESCAPE, KEY_BACKSPACE, KEY_K],
		"page_up": [KEY_Q, KEY_PAGEUP],
		"page_down": [KEY_E, KEY_PAGEDOWN],
		"menu": [KEY_M, KEY_TAB],
	}
	for action in expected.keys():
		if not InputMap.has_action(action):
			_fail("缺少动作 %s" % action)
			continue
		var codes: Array = []
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				codes.append(int(ev.physical_keycode))
		for key in expected[action]:
			if not codes.has(int(key)):
				_fail("动作 %s 缺少键码 %d" % [action, int(key)])

	Game.clear_nav()
	Input.action_press("right")
	if not Game.nav_pressed("right"):
		_fail("首次按下没有触发导航")
	await get_tree().process_frame
	await get_tree().process_frame
	if Game.nav_pressed("right"):
		_fail("刚按下就重复，缺少停顿")
	await get_tree().create_timer(0.32).timeout
	if not Game.nav_pressed("right"):
		_fail("长按后没有连续滚动")
	Input.action_release("right")
	await get_tree().process_frame
	if Game.nav_pressed("right"):
		_fail("松开后仍在滚动")
	Game.clear_nav()
	print("KEYBOARD_OK: 9 actions mapped, nav repeat press/pause/hold/release OK")


func _fail(msg: String) -> void:
	failed = true
	push_error(msg)


func _finish() -> void:
	if failed:
		print("KEYBOARD_VERIFY: FAIL")
	else:
		print("KEYBOARD_VERIFY: PASS")
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(1 if failed else 0)
