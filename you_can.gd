extends Control

func _ready() -> void:
	$ICan.pressed.connect(_on_can)
	$Back.pressed.connect(_on_back)
	$Menu.pressed.connect(_on_menu)
	if game_state.fore_unlocked:
		$Status.text = "FORE IS ALREADY UNLOCKED. The second key is already turned."
		$Status.add_theme_color_override("font_color", Color(0.55, 0.95, 0.6))
		$ICan.text = "FORE UNLOCKED"
		$ICan.disabled = true
		$Back.grab_focus()
	else:
		$ICan.grab_focus()
	for a in OS.get_cmdline_user_args():
		if a == "--press":
			_on_can.call_deferred()


func _on_can() -> void:
	game_state.unlock_fore_by_button()
	$Status.text = "FORE UNLOCKED. He is waiting on the roster."
	$Status.add_theme_color_override("font_color", Color(0.55, 0.95, 0.6))
	$ICan.text = "FORE UNLOCKED"
	$ICan.disabled = true
	$Back.grab_focus()
	var tw := create_tween()
	tw.tween_property($ICan, "scale", Vector2(1.08, 1.08), 0.1)
	tw.tween_property($ICan, "scale", Vector2.ONE, 0.14)


func _on_back() -> void:
	get_tree().change_scene_to_file("res://player.tscn")


func _on_menu() -> void:
	get_tree().change_scene_to_file("res://MainMenu.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B:
		_on_back()
		get_viewport().set_input_as_handled()
