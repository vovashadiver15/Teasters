extends Control

func _ready() -> void:
	var char_data: Dictionary = game_state.selected_character
	if char_data.is_empty():
		get_tree().change_scene_to_file("res://Character_select.tscn")
		return

	$Header/CharLabel.text = "Character: %s — %s" % [char_data.get("name", ""), char_data.get("tagline", "")]
	$Header/InfoLabel.text = char_data.get("description", "")

	var grid: GridContainer = $MarginContainer/LocationGrid
	var idx := 0
	for loc in game_state.Locations.values():
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(280, 110)
		var loc_index: int = loc
		btn.text = str(game_state.LOCATION_NAMES.get(loc_index, "Unknown"))
		btn.pressed.connect(_on_loc_pressed.bind(idx))
		grid.add_child(btn)
		idx += 1

	$Header/BackButton.pressed.connect(_on_back)


func _on_loc_pressed(loc_index: int) -> void:
	game_state.selected_character["selected_location"] = loc_index
	game_state.save_game()
	get_tree().change_scene_to_file("res://Battle.tscn")


func _on_back() -> void:
	get_tree().change_scene_to_file("res://Character_select.tscn")
