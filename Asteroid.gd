extends Area2D

@export var asteroid_type : String
@export var size : String   # "small", "medium", "big"

# Gameplay parameters set depending on size
var speed := 0.0
var pull_multiplier := 1.0

func _ready():
	match size:
		"small":
			speed = 300
			pull_multiplier = 1.5
		"medium":
			speed = 200
			pull_multiplier = 1.0
		"big":
			speed = 130
			pull_multiplier = 0.6

	add_to_group("pullables")
