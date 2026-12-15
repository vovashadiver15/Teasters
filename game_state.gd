extends Node

## Central game state: roster, unlocks, save data and input bindings.

const SAVE_PATH := "user://teasters_save.cfg"
const FORE_CODE := "Hore-Fore"

enum Locations { DESERT, FOREST, RUINS, LAB, DOJO, VOLCANO }

const LOCATION_NAMES := {
	Locations.DESERT: "Desert Ruins",
	Locations.FOREST: "Silent Forest",
	Locations.RUINS: "Ancient Ruins",
	Locations.LAB: "Laboratory",
	Locations.DOJO: "Hidden Dojo",
	Locations.VOLCANO: "Volcano Core",
}

const LOCATION_COLORS := {
	Locations.DESERT: Color(0.82, 0.71, 0.5),
	Locations.FOREST: Color(0.25, 0.45, 0.25),
	Locations.RUINS: Color(0.5, 0.47, 0.4),
	Locations.LAB: Color(0.4, 0.45, 0.55),
	Locations.DOJO: Color(0.5, 0.38, 0.5),
	Locations.VOLCANO: Color(0.55, 0.25, 0.18),
}

const CHARACTERS := [
	{
		"id": "hore",
		"name": "HORE",
		"tagline": "Living shadow",
		"description": "A man made of living shadow. Yellow cloak, white eyes, no mercy. Awakening burns the cloak away.",
		"unlocked": true,
		"accent": Color(1.0, 0.77, 0.16),
		"moves": [
			{"name": "Shadow Burst", "input": "X + A", "desc": "Umbral projectile"},
			{"name": "Rising Dark", "input": "X + Y", "desc": "Launcher"},
			{"name": "Shadow Step", "input": "F, F + X", "desc": "Dash strike"},
			{"name": "SUPER: Kingdom of Darkness", "input": "X + A + Y", "desc": "Six-hit shadow"},
		],
	},
	{
		"id": "sekai",
		"name": "SEKAI",
		"tagline": "Battle android",
		"description": "A white combat android with a monitor face. Rocket fists, laser core, zero doubt. Awakening overclocks the frame.",
		"unlocked": true,
		"accent": Color(0.30, 0.72, 1.0),
		"moves": [
			{"name": "Rocket Fist", "input": "X + A", "desc": "Rocket projectile"},
			{"name": "Rocket Upper", "input": "X + Y", "desc": "Launcher"},
			{"name": "Boost Dash", "input": "F, F + X", "desc": "Armored dash"},
			{"name": "SUPER: Annihilation", "input": "X + A + Y", "desc": "Core laser"},
		],
	},
	{
		"id": "kinda",
		"name": "KINDA",
		"tagline": "Blind ninja",
		"description": "A blind ninja in a blue suit. Melee only: no projectiles, no excuses. Sometimes he simply falls over. Awakening removes the blindfold.",
		"unlocked": true,
		"accent": Color(0.86, 0.30, 0.28),
		"moves": [
			{"name": "Silent Step", "input": "X + A", "desc": "Teleport slash"},
			{"name": "Palm of Silence", "input": "X + Y", "desc": "Launcher"},
			{"name": "Vanish Step", "input": "F, F + X", "desc": "Dash strike"},
			{"name": "SUPER: Blind Fury", "input": "X + A + Y", "desc": "Melee flurry"},
		],
	},
	{
		"id": "bleth",
		"name": "BLETH",
		"tagline": "Knife lizard",
		"description": "A nimble green lizard with a knife and a long tail. Flips over danger. Awakening sheds the scales and wakes the venom.",
		"unlocked": true,
		"accent": Color(0.86, 0.82, 0.30),
		"moves": [
			{"name": "Acid Ball", "input": "X + A", "desc": "Rolling venom ball"},
			{"name": "Tail Whip", "input": "X + Y", "desc": "Launcher"},
			{"name": "Tail Slide", "input": "A + B", "desc": "Low slide"},
			{"name": "SUPER: Chameleon Rage", "input": "X + A + Y", "desc": "Blade flurry"},
		],
	},
	{
		"id": "wolkai",
		"name": "WOLKAI",
		"tagline": "Wolf inside",
		"description": "A young hunter with a wolf under his skin. Awakening turns him into the beast: faster, lower, angrier.",
		"unlocked": true,
		"accent": Color(0.84, 0.66, 0.38),
		"moves": [
			{"name": "Wolf Spirit", "input": "X + A", "desc": "Spirit projectile"},
			{"name": "Claw Rise", "input": "X + Y", "desc": "Launcher"},
			{"name": "Beast Dash", "input": "F, F + X", "desc": "Dash strike"},
			{"name": "SUPER: Moon Howl", "input": "X + A + Y", "desc": "Six-hit maul"},
		],
	},
	{
		"id": "fore",
		"name": "FORE",
		"tagline": "SECRET",
		"description": "A secret fighter who throws his own body parts and stops time. The code is the only key.",
		"unlocked": false,
		"accent": Color(0.77, 0.47, 0.96),
		"moves": [
			{"name": "Hand Boomerang", "input": "X + A", "desc": "Flying hand"},
			{"name": "Flying Knee", "input": "X + Y", "desc": "Launcher"},
			{"name": "Leg Missile", "input": "F, F + X", "desc": "Dash strike"},
			{"name": "SUPER: Stop Time", "input": "X + A + Y", "desc": "Freeze the arena"},
		],
	},
]

const FIGHT_DATA := {
	"hore": {"hp": 100, "color": Color(0.08, 0.08, 0.12), "accent": Color(1.0, 0.77, 0.16), "glow": Color(1, 1, 1)},
	"sekai": {"hp": 105, "color": Color(0.9, 0.92, 0.96), "accent": Color(0.3, 0.72, 1.0), "glow": Color(0.5, 0.85, 1.0)},
	"kinda": {"hp": 95, "color": Color(0.11, 0.15, 0.28), "accent": Color(0.86, 0.30, 0.28), "glow": Color(0.45, 0.9, 1.0)},
	"bleth": {"hp": 88, "color": Color(0.24, 0.5, 0.3), "accent": Color(0.86, 0.82, 0.3), "glow": Color(0.6, 0.95, 0.5)},
	"wolkai": {"hp": 100, "color": Color(0.7, 0.53, 0.36), "accent": Color(0.84, 0.66, 0.38), "glow": Color(0.7, 0.9, 0.6)},
	"fore": {"hp": 115, "color": Color(0.5, 0.35, 0.6), "accent": Color(0.77, 0.47, 0.96), "glow": Color(0.8, 0.6, 1.0)},
}

var selected_character: Dictionary = {}
var pending_character_id := ""
var fore_unlocked := false
var selected_location_name := ""
var pad_revision := 0
var pad_event_buttons := {}
var pad_event_axes := {}
var last_pad_event := ""
var focus_layer: CanvasLayer
var focus_overlay: Control
var bridge_pid := -1
var bridge_connected := false
var bridge_buttons := {}
var bridge_axes := {}
var bridge_packet := 0
var bridge_timer := 0.0


func _ready() -> void:
	_setup_input()
	load_game()
	if not Input.joy_connection_changed.is_connected(_on_joy_changed):
		Input.joy_connection_changed.connect(_on_joy_changed)
	call_deferred("_focus_window")
	call_deferred("_build_focus_overlay")
	call_deferred("_start_bridge")


func _process(delta: float) -> void:
	bridge_timer -= delta
	if bridge_timer <= 0.0:
		bridge_timer = 0.033
		_read_bridge()


func _start_bridge() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if "--safe" in OS.get_cmdline_user_args():
		return
	var code := FileAccess.get_file_as_string("res://pad_bridge.py")
	if code == "":
		return
	var script_path := "user://pad_bridge.py"
	var f := FileAccess.open(script_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(code)
	f.close()
	var out_path := "user://teasters_pad.json"
	var abs_out := ProjectSettings.globalize_path(out_path)
	if FileAccess.file_exists(out_path):
		DirAccess.remove_absolute(abs_out)
	bridge_pid = OS.create_process("pythonw", [
		ProjectSettings.globalize_path(script_path), abs_out, str(OS.get_process_id())])
	if bridge_pid <= 0:
		bridge_pid = OS.create_process("python", [
			ProjectSettings.globalize_path(script_path), abs_out, str(OS.get_process_id())])
	if bridge_pid <= 0:
		bridge_pid = OS.create_process("py", [
			ProjectSettings.globalize_path(script_path), abs_out, str(OS.get_process_id())])


func _read_bridge() -> void:
	var path := "user://teasters_pad.json"
	if not FileAccess.file_exists(path):
		bridge_connected = false
		return
	var now := int(Time.get_unix_time_from_system())
	var modified := int(FileAccess.get_modified_time(path))
	if modified > 0 and now - modified > 2:
		bridge_connected = false
		return
	var txt := FileAccess.get_file_as_string(path)
	if txt.strip_edges() == "":
		return
	var data = JSON.parse_string(txt)
	if data is Dictionary:
		bridge_connected = bool(data.get("connected", false))
		bridge_buttons = data.get("buttons", {})
		bridge_axes = data.get("axes", {})
		bridge_packet = int(data.get("packet", 0))
		if bridge_connected and is_instance_valid(focus_overlay):
			focus_overlay.visible = false


func _exit_tree() -> void:
	if bridge_pid > 0:
		OS.kill(bridge_pid)


func _focus_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if "--safe" in OS.get_cmdline_user_args():
		return
	var code := FileAccess.get_file_as_string("res://focus_helper.py")
	if code != "":
		var path := "user://focus_helper.py"
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f != null:
			f.store_string(code)
			f.close()
			var focus_pid := OS.create_process("python", [ProjectSettings.globalize_path(path),
				str(OS.get_process_id())])
			if focus_pid <= 0:
				OS.create_process("py", [ProjectSettings.globalize_path(path),
					str(OS.get_process_id())])
	for i in range(8):
		var w := get_window()
		if w != null:
			w.always_on_top = true
			w.grab_focus()
			if w.has_method("request_attention"):
				w.request_attention()
		if DisplayServer.has_method("window_move_to_foreground"):
			DisplayServer.window_move_to_foreground()
		await get_tree().create_timer(0.2).timeout
		if get_window() != null and get_window().has_focus():
			get_window().always_on_top = false
			break


func _build_focus_overlay() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if "--safe" in OS.get_cmdline_user_args():
		return
	focus_layer = CanvasLayer.new()
	focus_layer.layer = 200
	add_child(focus_layer)
	focus_overlay = Control.new()
	focus_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	focus_layer.add_child(focus_overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_overlay.add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(286, 176)
	panel.size = Vector2(580, 280)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.12, 0.98)
	sb.set_corner_radius_all(16)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.4, 0.7, 1.0, 0.9)
	panel.add_theme_stylebox_override("panel", sb)
	focus_overlay.add_child(panel)

	var box := VBoxContainer.new()
	box.position = Vector2(26, 22)
	box.size = Vector2(528, 236)
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var title := Label.new()
	title.text = "CLICK TO ACTIVATE THE GAMEPAD"
	title.add_theme_font_size_override("font_size", 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var text := Label.new()
	text.text = "Windows sends controller input only to the active window. Click the game window, then the pad works."
	text.add_theme_font_size_override("font_size", 15)
	text.add_theme_color_override("font_color", Color(0.75, 0.82, 0.95))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(text)

	var b := Button.new()
	b.text = "ACTIVATE"
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(_activate_window)
	box.add_child(b)

	focus_overlay.visible = false
	focus_overlay.gui_input.connect(_on_focus_overlay_input)
	get_window().focus_entered.connect(_on_focus_in)
	get_window().focus_exited.connect(_on_focus_out)
	await get_tree().create_timer(1.2).timeout
	if pad_connected() and not bridge_connected and get_window() != null and not get_window().has_focus():
		focus_overlay.visible = true


func _on_focus_overlay_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_activate_window()


func _activate_window() -> void:
	if get_window() != null:
		get_window().grab_focus()
	if DisplayServer.has_method("window_move_to_foreground"):
		DisplayServer.window_move_to_foreground()
	if is_instance_valid(focus_overlay):
		focus_overlay.visible = false


func _on_focus_in() -> void:
	if is_instance_valid(focus_overlay):
		focus_overlay.visible = false


func _on_focus_out() -> void:
	pad_event_buttons.clear()
	pad_event_axes.clear()
	if is_instance_valid(focus_overlay) and pad_connected() and not bridge_connected:
		focus_overlay.visible = true


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		pad_event_buttons[event.button_index] = event.pressed
		last_pad_event = "BTN %d %s dev %d" % [event.button_index,
			"DOWN" if event.pressed else "UP", event.device]
	elif event is InputEventJoypadMotion:
		pad_event_axes[event.axis] = event.axis_value
		last_pad_event = "AXIS %d = %.2f dev %d" % [event.axis, event.axis_value, event.device]


func _on_joy_changed(_device: int, _connected: bool) -> void:
	pad_revision += 1


func _setup_input() -> void:
	var keys := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"punch": [KEY_J],
		"kick": [KEY_K],
		"heavy": [KEY_L],
		"high": [KEY_I],
		"parry": [KEY_Q],
		"unveil": [KEY_U],
		"move_list": [KEY_TAB],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_set_deadzone(action, 0.18)
		for key in keys[action]:
			_add_key(action, key)

	var pad := {
		"move_left": [JOY_BUTTON_DPAD_LEFT],
		"move_right": [JOY_BUTTON_DPAD_RIGHT],
		"move_up": [JOY_BUTTON_DPAD_UP],
		"move_down": [JOY_BUTTON_DPAD_DOWN],
		"punch": [JOY_BUTTON_A],
		"kick": [JOY_BUTTON_B],
		"heavy": [JOY_BUTTON_X],
		"high": [JOY_BUTTON_Y],
		"parry": [JOY_BUTTON_RIGHT_SHOULDER],
		"guard": [JOY_BUTTON_LEFT_SHOULDER],
		"move_list": [JOY_BUTTON_BACK],
	}
	for action in pad:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for b in pad[action]:
			_add_joy_button(action, b)

	_add_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)
	_add_joy_axis("ui_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis("ui_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis("ui_up", JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis("ui_down", JOY_AXIS_LEFT_Y, 1.0)

	_add_joy_button("ui_accept", JOY_BUTTON_A)


func _add_key(action: String, key: int) -> void:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey and ev.physical_keycode == key:
			return
	var e := InputEventKey.new()
	e.physical_keycode = key
	InputMap.action_add_event(action, e)


func _add_joy_button(action: String, button: int) -> void:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and ev.button_index == button:
			return
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.device = -1
	InputMap.action_add_event(action, e)


func _add_joy_axis(action: String, axis: int, value: float) -> void:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadMotion and ev.axis == axis and sign(ev.axis_value) == sign(value):
			return
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	e.device = -1
	InputMap.action_add_event(action, e)


func normalize_id(raw: String) -> String:
	var key := raw.strip_edges().to_lower()
	match key:
		"kendai", "kinda":
			return "kinda"
		"blef", "bleth":
			return "bleth"
		"wulkai", "wolkai", "wolf":
			return "wolkai"
		"shadow", "hore":
			return "hore"
		"robot", "sekai":
			return "sekai"
		"fore":
			return "fore"
	return key


func get_character_by_id(char_id: String) -> Dictionary:
	var key := normalize_id(char_id)
	for c in CHARACTERS:
		if c["id"] == key:
			return c
	return {}


func is_char_unlocked(char_dict: Dictionary) -> bool:
	if char_dict.get("id", "") == "fore":
		return fore_unlocked
	return bool(char_dict.get("unlocked", true))


func get_random_opponent(exclude_id: String) -> Dictionary:
	var pool: Array = []
	for c in CHARACTERS:
		if c["id"] != exclude_id and is_char_unlocked(c):
			pool.append(c)
	if pool.is_empty():
		return get_character_by_id("hore")
	return pool[randi() % pool.size()]


func get_fight_data(char_id: String) -> Dictionary:
	return FIGHT_DATA.get(normalize_id(char_id), {"hp": 100, "color": Color.GRAY, "accent": Color.WHITE, "glow": Color.WHITE})


func try_unlock_fore(code: String) -> bool:
	var norm := code.strip_edges().to_lower().replace(" ", "").replace("_", "-")
	if norm == "hore-fore" or norm == "fore-hore":
		fore_unlocked = true
		save_game()
		return true
	return false


func unlock_fore_by_button() -> void:
	fore_unlocked = true
	save_game()


func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "fore_unlocked", fore_unlocked)
	if not selected_character.is_empty():
		cfg.set_value("selection", "character_id", str(selected_character.get("id", "")))
	cfg.save(SAVE_PATH)


func load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	fore_unlocked = bool(cfg.get_value("progress", "fore_unlocked", false))
	var char_id: String = str(cfg.get_value("selection", "character_id", ""))
	if char_id != "":
		var cand := get_character_by_id(char_id)
		if not cand.is_empty() and is_char_unlocked(cand):
			selected_character = cand


func reset_save() -> void:
	var cfg := ConfigFile.new()
	cfg.save(SAVE_PATH)


# ---------------------------------------------------------------- gamepad ----
func pad_ids() -> Array:
	return Input.get_connected_joypads()


func pad_connected() -> bool:
	return not pad_ids().is_empty() or bridge_connected


func pad_label() -> String:
	var ids := pad_ids()
	if ids.is_empty():
		if bridge_connected:
			return "PAD: XINPUT BRIDGE"
		return "NO GAMEPAD DETECTED"
	var id: int = int(ids[0])
	return "PAD: " + str(Input.get_joy_name(id)).to_upper()


func pad_status() -> String:
	if not pad_connected():
		return "NO GAMEPAD DETECTED"
	var base := pad_label()
	if bridge_connected:
		return base + " · DIRECT"
	var w := get_window()
	if w != null and w.has_focus():
		return base + " · ACTIVE"
	return base + " · CLICK GAME WINDOW"


func pad_axis(axis: int) -> float:
	for id in pad_ids():
		var v := Input.get_joy_axis(int(id), axis)
		if absf(v) > 0.18:
			return v
	var ev := float(pad_event_axes.get(axis, 0.0))
	if absf(ev) > 0.18:
		return ev
	if bridge_connected:
		return float(bridge_axes.get(str(axis), 0.0))
	return 0.0


func pad_down(button: int) -> bool:
	for id in pad_ids():
		if Input.is_joy_button_pressed(int(id), button):
			return true
	if bool(pad_event_buttons.get(button, false)):
		return true
	if bridge_connected:
		return bool(bridge_buttons.get(str(button), false))
	return false


func pad_trigger(side: int) -> float:
	var v := pad_axis(side)
	if v > 0.35:
		return v
	# PS1/PS2 adapters often report L2/R2 as plain buttons 6/7.
	var btn := 6 if side == JOY_AXIS_TRIGGER_LEFT else 7
	var ps_like := false
	for id in pad_ids():
		var nm := str(Input.get_joy_name(int(id))).to_lower()
		if nm.contains("ps1") or nm.contains("ps2") or nm.contains("playstation"):
			ps_like = true
			if Input.is_joy_button_pressed(int(id), btn):
				return 1.0
	if ps_like and bool(pad_event_buttons.get(btn, false)):
		return 1.0
	return 0.0


func pad_hat_x() -> float:
	var v := pad_axis(JOY_AXIS_LEFT_X)
	if absf(v) > 0.35:
		return v
	var h := pad_axis(6)
	if absf(h) > 0.35:
		return h
	return 0.0


func pad_hat_y() -> float:
	var v := pad_axis(JOY_AXIS_LEFT_Y)
	if absf(v) > 0.35:
		return v
	var h := pad_axis(7)
	if absf(h) > 0.35:
		return h
	return 0.0
