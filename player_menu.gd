extends Control

## Fighter select. Builds the roster from game_state, works with mouse,
## keyboard and a gamepad (direct polling as a fallback).

const SELECT_SCENE := preload("res://SelectLocations.tscn")
const CARD_W := 172
const CARD_H := 300
const CARD_Y := 104
const CARD_GAP := 8
const ROW_X := 40

var current := 0
var zone := 0
var cards: Array[TextureRect] = []
var card_ids: Array[String] = []
var buttons: Array[Button] = []
var button_ids: Array[String] = []
var sel_frame: Panel
var info_name: Label
var info_tag: Label
var info_desc: Label
var info_moves: Label
var pad_label: Label
var subtitle: Label
var popup: Control = null
var pad_prev := {}
var pad_pulse := 0.0
var pad_l_prev := false
var pad_r_prev := false
var pad_u_prev := false
var pad_d_prev := false
var pad_a_prev := false
var pad_b_prev := false
var pad_repeat := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	var sel_id := str(game_state.selected_character.get("id", ""))
	var sel_idx := card_ids.find(sel_id)
	if sel_idx >= 0:
		current = sel_idx
	_refresh(true)
	_update_pad_label()
	if "--show-locations" in OS.get_cmdline_user_args():
		game_state.pending_character_id = card_ids[current]
		_open_locations.call_deferred()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--auto-fight="):
			game_state.pending_character_id = game_state.normalize_id(a.substr(13))
			_open_locations.call_deferred()


func _build() -> void:
	var title := Label.new()
	title.text = "CHOOSE YOUR FIGHTER"
	title.position = Vector2(0, 14)
	title.size = Vector2(1152, 46)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	add_child(title)

	subtitle = Label.new()
	subtitle.text = "Five fighters are open. The sixth is a secret — two keys hide in this game."
	subtitle.position = Vector2(0, 60)
	subtitle.size = Vector2(1152, 24)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", Color(0.58, 0.66, 0.8))
	add_child(subtitle)

	card_ids = []
	for c in game_state.CHARACTERS:
		card_ids.append(str(c["id"]))

	var total := card_ids.size() * CARD_W + (card_ids.size() - 1) * CARD_GAP
	var x0 := int((1152 - total) * 0.5)
	for i in range(card_ids.size()):
		var cid := card_ids[i]
		var ch: Dictionary = game_state.get_character_by_id(cid)
		var tex: Texture2D = load(_card_path(cid, ch)) as Texture2D
		var card := TextureRect.new()
		card.texture = tex
		card.size = Vector2(CARD_W, CARD_H)
		card.position = Vector2(x0 + i * (CARD_W + CARD_GAP), CARD_Y)
		card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.pivot_offset = Vector2(CARD_W * 0.5, CARD_H * 0.5)
		card.mouse_entered.connect(_select.bind(i, false))
		card.gui_input.connect(_on_card_input.bind(i))
		add_child(card)
		cards.append(card)

	sel_frame = Panel.new()
	sel_frame.size = Vector2(CARD_W + 8, CARD_H + 8)
	sel_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.set_border_width_all(3)
	sb.border_color = Color(1, 0.8, 0.25, 0.95)
	sb.set_corner_radius_all(14)
	sel_frame.add_theme_stylebox_override("panel", sb)
	add_child(sel_frame)

	var panel := PanelContainer.new()
	panel.position = Vector2(ROW_X, 410)
	panel.size = Vector2(total, 128)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.04, 0.06, 0.1, 0.92)
	psb.set_corner_radius_all(12)
	psb.set_border_width_all(1)
	psb.border_color = Color(0.25, 0.3, 0.4, 0.8)
	panel.add_theme_stylebox_override("panel", psb)
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	margin.add_child(box)

	info_name = Label.new()
	info_name.add_theme_font_size_override("font_size", 22)
	box.add_child(info_name)
	info_tag = Label.new()
	info_tag.add_theme_font_size_override("font_size", 13)
	box.add_child(info_tag)
	info_desc = Label.new()
	info_desc.add_theme_font_size_override("font_size", 12)
	info_desc.add_theme_color_override("font_color", Color(0.72, 0.77, 0.86))
	info_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_desc.custom_minimum_size = Vector2(total - 40, 32)
	box.add_child(info_desc)
	info_moves = Label.new()
	info_moves.add_theme_font_size_override("font_size", 11)
	info_moves.add_theme_color_override("font_color", Color(0.55, 0.63, 0.76))
	info_moves.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_moves.custom_minimum_size = Vector2(total - 40, 26)
	box.add_child(info_moves)

	button_ids = ["codes", "padtest", "back"]
	var labels := ["SECRET CODES", "PAD TEST", "BACK"]
	var widths := [220, 140, 130]
	var xs := [ROW_X, ROW_X + 232, ROW_X + total - 130]
	for i in range(button_ids.size()):
		var b := Button.new()
		b.text = labels[i]
		b.size = Vector2(widths[i], 44)
		b.position = Vector2(xs[i], 548)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", Color(0.9, 0.94, 1.0))
		var nb := StyleBoxFlat.new()
		nb.bg_color = Color(0.05, 0.08, 0.14, 0.9)
		nb.set_corner_radius_all(9)
		nb.set_border_width_all(1)
		nb.border_color = Color(0.28, 0.45, 0.7, 0.65)
		var hb := nb.duplicate() as StyleBoxFlat
		hb.bg_color = Color(0.09, 0.15, 0.25, 0.95)
		hb.border_color = Color(0.4, 0.7, 1.0, 0.95)
		b.add_theme_stylebox_override("normal", nb)
		b.add_theme_stylebox_override("hover", hb)
		b.add_theme_stylebox_override("pressed", hb)
		b.pressed.connect(_on_button.bind(i))
		add_child(b)
		buttons.append(b)

	var hint := Label.new()
	hint.text = "← → choose   ↑ ↓ menu   Enter / A fight   Esc / B back\nIn battle: J jab · K kick · L mid · I high · Q parry · Shift+Space awaken · Tab move list\nCOMBOS: X+A special · X+Y launcher · A+B slide · B+Y counter · X+A+Y super"
	hint.position = Vector2(ROW_X, 588)
	hint.size = Vector2(760, 56)
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color(0.45, 0.52, 0.64))
	add_child(hint)

	pad_label = Label.new()
	pad_label.position = Vector2(770, 604)
	pad_label.size = Vector2(342, 24)
	pad_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pad_label.add_theme_font_size_override("font_size", 13)
	add_child(pad_label)


func _card_path(cid: String, ch: Dictionary) -> String:
	if cid == "fore" and not game_state.is_char_unlocked(ch):
		return "res://asset/sprite/ui/fore_locked_card_v.png"
	return "res://asset/sprite/ui/%s_card_v.png" % cid


func _refresh(force: bool = false) -> void:
	if is_instance_valid(subtitle):
		if game_state.fore_unlocked:
			subtitle.text = "All six fighters are open. The secret is in the roster."
			subtitle.add_theme_color_override("font_color", Color(0.65, 0.85, 1.0))
		else:
			subtitle.text = "Five fighters are open. The sixth is a secret — two keys hide in this game."
			subtitle.add_theme_color_override("font_color", Color(0.58, 0.66, 0.8))
	for i in range(cards.size()):
		var cid := card_ids[i]
		var ch: Dictionary = game_state.get_character_by_id(cid)
		var tex: Texture2D = load(_card_path(cid, ch)) as Texture2D
		if cards[i].texture != tex or force:
			cards[i].texture = tex
		var selected := i == current and zone == 0
		var tw := create_tween()
		tw.tween_property(cards[i], "scale", Vector2(1.05, 1.05) if selected else Vector2.ONE, 0.12)
		cards[i].modulate = Color(1, 1, 1, 1) if selected or zone == 1 else Color(0.82, 0.85, 0.92, 1)

	var ch: Dictionary = game_state.get_character_by_id(card_ids[current])
	var accent: Color = ch.get("accent", Color.WHITE)
	info_name.text = str(ch.get("name", "?"))
	info_name.add_theme_color_override("font_color", accent)
	info_tag.text = str(ch.get("tagline", ""))
	info_tag.add_theme_color_override("font_color", accent)
	var locked := not game_state.is_char_unlocked(ch)
	if locked:
		info_desc.text = "SECRET FIGHTER. Enter the code in SECRET CODES to open him."
		info_moves.text = "Locked. The code is hidden in the game."
	else:
		info_desc.text = str(ch.get("description", ""))
		var parts: Array = []
		var moves: Array = ch.get("moves", [])
		for m in moves:
			parts.append("%s %s" % [str(m["name"]), str(m["input"])])
		info_moves.text = "   ·   ".join(parts)

	sel_frame.visible = zone == 0
	sel_frame.position = cards[current].position + Vector2(-4, -4)
	sel_frame.add_theme_stylebox_override("panel", _frame_style(accent))

	for i in range(buttons.size()):
		var on := zone == 1 and i == _button_index
		buttons[i].modulate = Color(1, 1, 1, 1) if on else Color(0.75, 0.79, 0.88, 1)


var _button_index := 0


func _frame_style(accent: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.set_border_width_all(3)
	sb.border_color = accent
	sb.set_corner_radius_all(14)
	return sb


func _select(i: int, activate: bool) -> void:
	if i < 0 or i >= cards.size():
		return
	current = i
	zone = 0
	_refresh()
	if activate:
		_activate_card()


func _on_card_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select(i, true)
		accept_event()


func _activate_card() -> void:
	var ch: Dictionary = game_state.get_character_by_id(card_ids[current])
	if not game_state.is_char_unlocked(ch):
		get_tree().change_scene_to_file("res://SecretCodes.tscn")
		return
	game_state.pending_character_id = card_ids[current]
	_open_locations()


func _open_locations() -> void:
	if is_instance_valid(popup):
		return
	popup = SELECT_SCENE.instantiate()
	add_child(popup)
	popup.location_chosen.connect(_on_location_chosen)


func _on_location_chosen(_index: int) -> void:
	var ch: Dictionary = game_state.get_character_by_id(game_state.pending_character_id)
	if ch.is_empty():
		ch = game_state.get_character_by_id("hore")
	game_state.selected_character = ch.duplicate(true)
	game_state.selected_location_name = "Lava"
	game_state.save_game()
	get_tree().change_scene_to_file("res://Battle.tscn")


func _on_button(i: int) -> void:
	_button_index = i
	zone = 1
	match button_ids[i]:
		"codes":
			get_tree().change_scene_to_file("res://SecretCodes.tscn")
		"padtest":
			get_tree().change_scene_to_file("res://PadTest.tscn")
		"back":
			get_tree().change_scene_to_file("res://Mode select.tscn")


func _back() -> void:
	get_tree().change_scene_to_file("res://Mode select.tscn")


func _unhandled_input(event: InputEvent) -> void:
	# The gamepad is polled directly in _process. Handling its events here as
	# well would move the selection twice per press (every other fighter bug).
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		return
	if event.is_action_pressed("ui_left"):
		_move(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right"):
		_move(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_up"):
		zone = 0
		_refresh()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_down"):
		zone = 1
		_refresh()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		_activate()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		_back()
		get_viewport().set_input_as_handled()


func _move(delta: int) -> void:
	if zone == 0:
		current = (current + delta + cards.size()) % cards.size()
		_refresh()
	else:
		_button_index = (_button_index + delta + buttons.size()) % buttons.size()
		_refresh()


func _activate() -> void:
	if zone == 0:
		_activate_card()
	else:
		_on_button(_button_index)


func _process(delta: float) -> void:
	# Direct gamepad fallback: works even if the InputMap is unavailable.
	if not game_state.pad_connected():
		_update_pad_label()
		return
	var l := game_state.pad_down(JOY_BUTTON_DPAD_LEFT) or game_state.pad_hat_x() < -0.5
	var r := game_state.pad_down(JOY_BUTTON_DPAD_RIGHT) or game_state.pad_hat_x() > 0.5
	var u := game_state.pad_down(JOY_BUTTON_DPAD_UP) or game_state.pad_hat_y() < -0.5
	var d := game_state.pad_down(JOY_BUTTON_DPAD_DOWN) or game_state.pad_hat_y() > 0.5
	var a := game_state.pad_down(JOY_BUTTON_A)
	var b := game_state.pad_down(JOY_BUTTON_B)
	pad_repeat = maxf(0.0, pad_repeat - delta)
	if l and not pad_l_prev:
		_move(-1)
		pad_repeat = 0.24
	elif r and not pad_r_prev:
		_move(1)
		pad_repeat = 0.24
	elif u and not pad_u_prev:
		zone = 0
		_refresh()
		pad_repeat = 0.24
	elif d and not pad_d_prev:
		zone = 1
		_refresh()
		pad_repeat = 0.24
	elif (l or r) and pad_repeat <= 0.0:
		_move(-1 if l else 1)
		pad_repeat = 0.18
	pad_l_prev = l
	pad_r_prev = r
	pad_u_prev = u
	pad_d_prev = d
	if a and not pad_a_prev:
		_activate()
	if b and not pad_b_prev:
		_back()
	pad_a_prev = a
	pad_b_prev = b
	_update_pad_label()


func _update_pad_label() -> void:
	if not is_instance_valid(pad_label):
		return
	if game_state.pad_connected():
		pad_label.text = "● " + game_state.pad_status()
		if game_state.bridge_connected or game_state.get_window().has_focus():
			pad_label.add_theme_color_override("font_color", Color(0.4, 0.9, 0.55))
		else:
			pad_label.add_theme_color_override("font_color", Color(1.0, 0.65, 0.25))
	else:
		pad_label.text = "○ NO GAMEPAD DETECTED"
		pad_label.add_theme_color_override("font_color", Color(0.95, 0.45, 0.4))
