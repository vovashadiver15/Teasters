extends Control

## Arena picker. Only LAVA is open in this build; the rest are locked.

signal location_chosen(index: int)

const LOCATIONS := [
	{"name": "LAVA", "index": 5, "enabled": true},
	{"name": "DESERT", "index": 0, "enabled": false},
	{"name": "FOREST", "index": 1, "enabled": false},
	{"name": "RUINS", "index": 2, "enabled": false},
	{"name": "LAB", "index": 3, "enabled": false},
	{"name": "DOJO", "index": 4, "enabled": false},
]

const ACCENT := Color(0.25, 0.78, 1.0)

var selected := 0
var cards: Array[Button] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ch: Dictionary = game_state.get_character_by_id(game_state.pending_character_id)
	if ch.is_empty():
		ch = game_state.selected_character
	if ch.is_empty():
		ch = game_state.get_character_by_id("hore")
	$Panel/Margin/VBox/Header/Title.text = "SELECT ARENA"
	var grid: GridContainer = $Panel/Margin/VBox/Grid
	for i in range(LOCATIONS.size()):
		var loc: Dictionary = LOCATIONS[i]
		var b := Button.new()
		b.custom_minimum_size = Vector2(208, 100)
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_ALL
		var label := str(loc.name)
		if not bool(loc.enabled):
			label += "\nLOCKED"
		b.text = label
		b.disabled = not bool(loc.enabled)
		b.pressed.connect(_select.bind(i))
		grid.add_child(b)
		cards.append(b)
		if bool(loc.enabled):
			selected = i
			b.button_pressed = true
			b.add_theme_color_override("font_color", ACCENT)
			b.add_theme_font_size_override("font_size", 20)
		else:
			b.add_theme_font_size_override("font_size", 15)

	$Panel/Margin/VBox/Buttons/Play.text = "FIGHT AS " + str(ch.get("name", "FIGHTER"))
	$Panel/Margin/VBox/Buttons/Play.pressed.connect(_play)
	$Panel/Margin/VBox/Buttons/Cancel.pressed.connect(_close)
	$Panel/Margin/VBox/Header/Close.pressed.connect(_close)

	if cards.size() > 0:
		$Panel/Margin/VBox/Buttons/Play.grab_focus()

	if "--auto-play" in OS.get_cmdline_user_args():
		await get_tree().create_timer(0.4).timeout
		_play()


func _select(i: int) -> void:
	if not bool(LOCATIONS[i].enabled):
		return
	selected = i
	for k in range(cards.size()):
		cards[k].button_pressed = (k == i)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B:
		_close()
		get_viewport().set_input_as_handled()


func _play() -> void:
	if not bool(LOCATIONS[selected].enabled):
		return
	location_chosen.emit(int(LOCATIONS[selected].index))
	queue_free()


func _close() -> void:
	queue_free()
