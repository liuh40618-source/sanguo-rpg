extends CanvasLayer
## 移动端触屏控件：十字键移动、A 确认、B 取消。
## 直接处理屏幕触摸坐标并注入 Input 动作，原有输入逻辑无需改动。
## 固定布局：位置、大小、间距在创建后不再变化，不随探索/战斗/对话切换。
## 桌面端默认隐藏；用 -- --force-touch 可在桌面强制显示。

const SW := 320
const SH := 180

const DPAD_SIZE := Vector2(24, 24)
const AB_SIZE := Vector2(28, 28)

# 十字键：4px 间隔；A/B：4px 间隔。
# 十字键占 y=44..124，避开顶部状态栏与底部对话框（y=124 起）。
const FIXED_LAYOUT := {
	"up": Vector2(32, 44),
	"left": Vector2(4, 72),
	"right": Vector2(60, 72),
	"down": Vector2(32, 100),
	"cancel": Vector2(256, 28),
	"confirm": Vector2(288, 28),
}

var root: Control = null
var enabled: bool = false

var held: Dictionary = {}
var pointer_actions: Dictionary = {}
var button_rects: Dictionary = {}
var button_panels: Dictionary = {}


func _ready() -> void:
	layer = 35
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	enabled = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or OS.get_cmdline_user_args().has("--force-touch")
	root.visible = enabled
	root.modulate = Color(1, 1, 1, 1)
	if not enabled:
		return

	_make_button("up", "▲", FIXED_LAYOUT["up"], DPAD_SIZE)
	_make_button("down", "▼", FIXED_LAYOUT["down"], DPAD_SIZE)
	_make_button("left", "◀", FIXED_LAYOUT["left"], DPAD_SIZE)
	_make_button("right", "▶", FIXED_LAYOUT["right"], DPAD_SIZE)
	_make_button("confirm", "A", FIXED_LAYOUT["confirm"], AB_SIZE)
	_make_button("cancel", "B", FIXED_LAYOUT["cancel"], AB_SIZE)


func _make_button(action: String, text: String, pos: Vector2, size: Vector2) -> void:
	button_rects[action] = Rect2(pos, size)

	var panel := Panel.new()
	panel.position = pos
	panel.size = size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.06, 0.14, 0.78)
	sb.border_color = Color(0.90, 0.78, 0.45, 0.95)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", sb)

	var label := Label.new()
	label.text = text
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)

	root.add_child(panel)
	button_panels[action] = panel


func _input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event
		_handle_pointer(t.index, t.position, t.pressed)
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		_handle_drag(d.index, d.position)


func _handle_pointer(id: int, pos: Vector2, pressed: bool) -> void:
	if pressed:
		var action: String = _action_at(pos)
		if action != "":
			pointer_actions[id] = action
			_hold(action)
		else:
			pointer_actions[id] = ""
		return

	var held_action: String = pointer_actions.get(id, "")
	pointer_actions.erase(id)
	if held_action != "":
		_release(held_action)
	elif id > 0:
		_pulse("cancel")
	else:
		_pulse("confirm")


func _handle_drag(id: int, pos: Vector2) -> void:
	var action: String = pointer_actions.get(id, "")
	if action == "":
		return
	var rect: Rect2 = button_rects.get(action, Rect2())
	if rect != Rect2() and not rect.has_point(pos):
		_release(action)
		pointer_actions[id] = ""


func _action_at(pos: Vector2) -> String:
	for action in button_rects.keys():
		var rect: Rect2 = button_rects[action]
		if rect.has_point(pos):
			return action
	return ""


func _hold(action: String) -> void:
	if held.has(action):
		return
	held[action] = true
	Input.action_press(action)
	_set_button_pressed(action, true)


func _release(action: String) -> void:
	if not held.has(action):
		return
	held.erase(action)
	Input.action_release(action)
	_set_button_pressed(action, false)


func _pulse(action: String) -> void:
	Input.action_press(action)
	await get_tree().process_frame
	Input.action_release(action)


func _set_button_pressed(action: String, on: bool) -> void:
	var panel: Panel = button_panels.get(action, null)
	if panel == null:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.35, 0.24, 0.12, 0.95) if on else Color(0.04, 0.06, 0.14, 0.78)
	sb.border_color = Color(1.0, 0.92, 0.65, 1.0) if on else Color(0.90, 0.78, 0.45, 0.95)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", sb)


## 模式切换：纯策略界面只需要 A/B，不再显示十字移动键。
func set_mode(mode: String) -> void:
	if not enabled:
		return
	var show_dpad: bool = mode != "ab"
	for action in ["up", "down", "left", "right"]:
		var p: Panel = button_panels.get(action, null)
		if p != null:
			p.visible = show_dpad
	for action in ["confirm", "cancel"]:
		var p2: Panel = button_panels.get(action, null)
		if p2 != null:
			p2.visible = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and enabled:
		for action in held.keys():
			Input.action_release(action)
		held.clear()
		pointer_actions.clear()
