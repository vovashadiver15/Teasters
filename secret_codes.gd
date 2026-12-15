extends Control

func _ready() -> void:
	$Center/VBox/CodeInput.text_submitted.connect(_on_submit)
	$Center/VBox/SubmitButton.pressed.connect(_on_submit_button)
	$Center/VBox/BackButton.pressed.connect(_on_back)
	$Center/VBox/BackButton.text = "BACK TO FIGHTERS"
	$Center/VBox/Title.text = "SECRET CODES"
	$Center/VBox/Hint.text = "Enter the secret code to unlock a hidden fighter. The code is two names and a hyphen."
	$Center/VBox/SubmitButton.text = "UNLOCK"

	if game_state.fore_unlocked:
		$Center/VBox/StatusLabel.text = "FORE IS ALREADY UNLOCKED. Return to the roster and pick him."
		$Center/VBox/SubmitButton.disabled = true
		$Center/VBox/CodeInput.editable = false

	$Center/VBox/CodeInput.grab_focus()

	for a in OS.get_cmdline_user_args():
		if a.begins_with("--code="):
			$Center/VBox/CodeInput.text = a.substr(7)
			_try_submit()


func _on_submit(_text: String) -> void:
	_try_submit()


func _on_submit_button() -> void:
	_try_submit()


func _try_submit() -> void:
	var code: String = $Center/VBox/CodeInput.text
	if game_state.try_unlock_fore(code):
		$Center/VBox/StatusLabel.text = "CODE ACCEPTED. FORE IS UNLOCKED."
		$Center/VBox/StatusLabel.add_theme_color_override("font_color", Color(0.55, 0.95, 0.6))
		$Center/VBox/SubmitButton.disabled = true
		$Center/VBox/CodeInput.editable = false
	else:
		$Center/VBox/StatusLabel.text = "WRONG CODE. TRY AGAIN."
		$Center/VBox/StatusLabel.add_theme_color_override("font_color", Color(0.95, 0.45, 0.4))
		$Center/VBox/CodeInput.select_all()


func _on_back() -> void:
	get_tree().change_scene_to_file("res://player.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B:
		_on_back()
		get_viewport().set_input_as_handled()
