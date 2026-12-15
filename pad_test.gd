extends Control

## Live gamepad diagnostics. Shows exactly what Godot receives.

var info: Label
var big: Label
var buttons: Label
var axes: Label
var raw: Label
var last: Label
var hint: Label
var back_btn: Button
var local_last := ""

const BTN_NAMES := [
	["A", JOY_BUTTON_A],
	["B", JOY_BUTTON_B],
	["X", JOY_BUTTON_X],
	["Y", JOY_BUTTON_Y],
	["LB", JOY_BUTTON_LEFT_SHOULDER],
	["RB", JOY_BUTTON_RIGHT_SHOULDER],
	["Back", JOY_BUTTON_BACK],
	["Start", JOY_BUTTON_START],
	["D-Up", JOY_BUTTON_DPAD_UP],
	["D-Down", JOY_BUTTON_DPAD_DOWN],
	["D-Left", JOY_BUTTON_DPAD_LEFT],
	["D-Right", JOY_BUTTON_DPAD_RIGHT],
]


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.035, 0.06, 1)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var title := Label.new()
	title.text = "GAMEPAD TEST"
	title.position = Vector2(0, 28)
	title.size = Vector2(1152, 52)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color(0.92, 0.95, 1))
	add_child(title)

	info = Label.new()
	info.position = Vector2(80, 100)
	info.size = Vector2(992, 100)
	info.add_theme_font_size_override("font_size", 18)
	info.add_theme_color_override("font_color", Color(0.75, 0.82, 0.95))
	add_child(info)

	buttons = Label.new()
	buttons.position = Vector2(80, 250)
	buttons.size = Vector2(992, 40)
	buttons.add_theme_font_size_override("font_size", 20)
	buttons.add_theme_color_override("font_color", Color(0.9, 0.95, 1))
	add_child(buttons)

	big = Label.new()
	big.position = Vector2(80, 176)
	big.size = Vector2(992, 52)
	big.add_theme_font_size_override("font_size", 34)
	big.text = "INPUT: NONE"
	big.add_theme_color_override("font_color", Color(0.55, 0.6, 0.7))
	add_child(big)

	axes = Label.new()
	axes.position = Vector2(80, 350)
	axes.size = Vector2(992, 30)
	axes.add_theme_font_size_override("font_size", 18)
	axes.add_theme_color_override("font_color", Color(0.65, 0.85, 1))
	add_child(axes)

	raw = Label.new()
	raw.position = Vector2(80, 392)
	raw.size = Vector2(992, 30)
	raw.add_theme_font_size_override("font_size", 14)
	raw.add_theme_color_override("font_color", Color(0.55, 0.62, 0.75))
	add_child(raw)

	last = Label.new()
	last.position = Vector2(80, 470)
	last.size = Vector2(992, 48)
	last.add_theme_font_size_override("font_size", 18)
	last.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	add_child(last)

	hint = Label.new()
	hint.position = Vector2(80, 520)
	hint.size = Vector2(992, 70)
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.6, 0.68, 0.8))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = "Press any button or move the stick. If nothing changes here, the game window is not receiving the pad: click the game window, close Steam completely (tray → Exit) or disable Steam Input for Xbox controllers, then reopen the game. Xbox 360 pad (VID_045E/PID_028E) is detected by Windows."
	var out: Array = []
	OS.execute("tasklist", [], out, true)
	var proc_text := str(out[0]).to_lower() if not out.is_empty() else ""
	if "steam.exe" in proc_text:
		hint.text += "\nSTEAM IS RUNNING: Steam Input can swallow the controller. Fully exit Steam and relaunch the game."
	add_child(hint)

	back_btn = Button.new()
	back_btn.text = "BACK"
	back_btn.position = Vector2(476, 596)
	back_btn.size = Vector2(200, 40)
	back_btn.pressed.connect(_back)
	add_child(back_btn)
	back_btn.grab_focus()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		local_last = "BUTTON %d %s  device=%d" % [event.button_index,
			"DOWN" if event.pressed else "UP", event.device]
	elif event is InputEventJoypadMotion:
		local_last = "AXIS %d = %.3f  device=%d" % [event.axis, event.axis_value, event.device]


func _process(_delta: float) -> void:
	var ids := game_state.pad_ids()
	if ids.is_empty():
		info.text = "CONNECTED PAD IDS: none (Godot)\nBRIDGE: %s\nWINDOW ACTIVE: %s" % [
			"YES" if game_state.bridge_connected else "NO",
			"YES" if get_window().has_focus() else "NO — CLICK THE GAME WINDOW"]
		info.add_theme_color_override("font_color", Color(1.0, 0.65, 0.25))
	else:
		var names: Array = []
		for id in ids:
			names.append("%d: %s" % [int(id), str(Input.get_joy_name(int(id)))])
		info.text = "CONNECTED PAD IDS: %s\nNAME: %s\nWINDOW ACTIVE: %s   BRIDGE: %s   PACKET: %d" % [
			str(ids), " | ".join(names),
			"YES" if get_window().has_focus() else "NO — CLICK THE GAME WINDOW",
			"YES" if game_state.bridge_connected else "NO",
			game_state.bridge_packet]
		info.add_theme_color_override("font_color", Color(0.55, 0.95, 0.65))

	var parts: Array = []
	var pressed_names: Array = []
	for item in BTN_NAMES:
		var on := game_state.pad_down(int(item[1]))
		parts.append("%s %s" % [str(item[0]), "■" if on else "□"])
		if on:
			pressed_names.append(str(item[0]))
	buttons.text = "   ".join(parts)
	if pressed_names.is_empty():
		big.text = "INPUT: NONE — press A, B, X, Y, L2"
		big.add_theme_color_override("font_color", Color(0.55, 0.6, 0.7))
	else:
		big.text = "INPUT: " + " + ".join(pressed_names)
		big.add_theme_color_override("font_color", Color(0.35, 1.0, 0.55))

	var ax_parts: Array = []
	for a in range(8):
		ax_parts.append("AX%d %+.2f" % [a, game_state.pad_axis(a)])
	axes.text = "   ".join(ax_parts)

	var raw_parts: Array = []
	for b in range(16):
		raw_parts.append("B%d%s" % [b, "■" if game_state.pad_down(b) else "□"])
	raw.text = "RAW: " + " ".join(raw_parts)

	last.text = "LAST EVENT: " + (local_last if local_last != "" else game_state.last_pad_event)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B:
		_back()
		get_viewport().set_input_as_handled()


func _back() -> void:
	get_tree().change_scene_to_file("res://player.tscn")
