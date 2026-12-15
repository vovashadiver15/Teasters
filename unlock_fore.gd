extends Button

func _ready() -> void:
	pressed.connect(_on_pressed)
	if game_state.fore_unlocked:
		text = "FORE IS UNLOCKED"

func _on_pressed() -> void:
	if game_state.try_unlock_fore(game_state.FORE_CODE):
		text = "FORE IS UNLOCKED"
	else:
		text = "FORE IS UNLOCKED"