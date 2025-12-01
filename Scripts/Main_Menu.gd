extends Control

func _ready():
	$CenterContainer/VBoxContainer/PlayButton.pressed.connect(_on_play_pressed)
	$CenterContainer/VBoxContainer/QuitButton.pressed.connect(_on_quit_pressed)


func _on_play_pressed():
	# Replace "Main.tscn" with your actual game scene path
	get_tree().change_scene_to_file("res://Scenes/Main.tscn")


func _on_quit_pressed():
	get_tree().quit()
