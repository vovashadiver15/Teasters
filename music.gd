extends Button

# Path to your track — replace with your own.
const MUSIC_PATH := "res://Break-Desert-Vel-main-sound.ogg"

var music_player: AudioStreamPlayer

func _ready() -> void:
	pressed.connect(_on_pressed)

	# Create the player once when the scene starts.
	music_player = AudioStreamPlayer.new()
	add_child(music_player)
	if stream_ok():
		music_player.volume_db = -6
	else:
		print("Error: could not load music at path: ", MUSIC_PATH)

func stream_ok() -> bool:
	var stream = load(MUSIC_PATH)
	if stream:
		music_player.stream = stream
		return true
	return false

func _on_pressed() -> void:
	music_player.play()
