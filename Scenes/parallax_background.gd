extends ParallaxBackground

@export var scroll_speed: float = 30.0  # small speed = slow scrolling

func _process(delta):
	scroll_offset.x += scroll_speed * delta
