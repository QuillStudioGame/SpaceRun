extends Label

func _ready():
	blink()

func blink():
	var tween = create_tween().set_loops()  # boucle infinie
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	tween.tween_property(self, "modulate:a", 1.0, 0.5)
