extends Node2D

@export var base_speed: float = 0.0
var rotation_speed :float= 0.0
var base_velocity := Vector2.LEFT
var pull_velocity := Vector2.ZERO
var is_being_pulled := false
var vibrate := false
var vibration_strength := 2.0  # adjust intensity
@export var asteroid_type : String
@export var size : String   # "small", "medium", "big"

# Gameplay parameters set depending on size

var pull_multiplier := 1.0
func _process(delta: float) -> void:
	var sprite:= $Sprite2D
	if get_tree().paused:
		return
	base_speed = get_parent().obstacle_speed
	
	rotation_speed = randf_range(-2.5, 2.5)
	
	if is_being_pulled:
		position += pull_velocity * delta
	else:
		position += base_velocity * base_speed * delta

	# --- TUMBLING (ALWAYS SPINS) ---
	rotation += rotation_speed * delta
	
	# Delete when off screen (x < -width)
	if position.x < -100:
		queue_free()
		
	if vibrate:
		sprite.position = Vector2(
			randf_range(-vibration_strength, vibration_strength),
			randf_range(-vibration_strength, vibration_strength)
		)
	else:
		sprite.position = Vector2.ZERO

func _ready():
	match size:
		"small":
			base_speed = 150
			pull_multiplier = 1.5
		"medium":
			base_speed = 100
			pull_multiplier = 1.0
		"big":
			base_speed = 50
			pull_multiplier = 0.6

	add_to_group("pullables")

# Called by the BlackHole to pull obstacles toward the hole
func apply_blackhole_force(hole_pos: Vector2, strength: float, delta: float) -> void:
	#print("Pulled:", name)
	is_being_pulled = true
	var dir: Vector2 = (hole_pos - global_position)
	var dist: float = dir.length()
	dist = max(dist, 40.0)  # safety clamp to avoid infinite force

	var force := strength / pow(dist, 0.7)
	pull_velocity = dir.normalized() * force * delta

	# Spin faster when being sucked
	rotation_speed *= 1.05
	# If very close to the center, remove the obstacle
	if dist < 120.0:
		queue_free()
		return
	
	position += pull_velocity
func release_from_blackhole():
	is_being_pulled = false
	pull_velocity = Vector2.ZERO

func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	queue_free()
	
