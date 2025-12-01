# player.gd
extends Node2D

@export var speed: float = 420.0   # pixels per second
var vibrate := false
var vibration_strength := 2.0  # adjust intensity
var is_dead := false
var can_move := true
var is_flying_to_earth := false

var curve_start := Vector2.ZERO
var curve_control := Vector2.ZERO
var curve_end := Vector2.ZERO
var curve_t := 0.0

@export var curve_speed := 0.5
@export var shrink_speed := 1.3

func _ready() -> void:
	$AnimatedSprite2D.play("fly")
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
		# END	
	if is_flying_to_earth:
		curve_t += delta * curve_speed
		curve_t = clamp(curve_t, 0.0, 1.0)

		global_position = bezier(
			curve_start,
			curve_control,
			curve_end,
			curve_t
		)

		# Shrink while flying
		var scale_value :float= lerp(1.0, 0.0, curve_t)
		scale = Vector2(scale_value, scale_value)

		# Finish
		if curve_t >= 1.0:
			is_flying_to_earth = false
			queue_free()
			#get_parent().show_win_screen()
		return
		
	if not can_move:
		return
	if get_tree().paused:
		return
	if is_dead:
		return
	# Read input from arrow keys or WASD
	var input_x := Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
	var input_y := Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")

	var direction := Vector2(input_x, input_y).normalized()
	position += direction * speed * delta

	# Keep player inside the screen
	var sprite:= $AnimatedSprite2D
	# Get current frame texture size
	var tex :Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var tex_w := tex.get_width()
	var tex_h := tex.get_height()

	var half_w: float = tex_w / 2.0
	var half_h: float = tex_h / 2.0

	var vrect := get_viewport_rect()
	position.x = clamp(position.x, half_w, vrect.size.x - half_w)
	position.y = clamp(position.y, half_h, vrect.size.y - half_h)

	# --- Tilt effect ---
	var tilt_amount := lerp_angle(sprite.rotation, -input_x * 0.25, delta * 5.0)
	sprite.rotation = tilt_amount
	
	if vibrate:
		sprite.position = Vector2(
			randf_range(-vibration_strength, vibration_strength),
			randf_range(-vibration_strength, vibration_strength)
		)
	else:
		sprite.position = Vector2.ZERO



# Called by the BlackHole to pull the player toward the hole
func apply_blackhole_force(hole_pos: Vector2, strength: float, delta: float) -> void:
	var dir: Vector2 = hole_pos - global_position
	var dist: float = dir.length()

	# Pull decreases with distance
	var pull: Vector2 = dir.normalized() * (strength / pow(dist, 0.7)) * delta

	# Apply pull movement
	global_position += pull

	# Debug print (to confirm position changes)
	#print("Player pulled by", pull, "new pos:", global_position)

	# If too close → game over
	if dist < 130.0:
		get_parent().game_over()

func set_danger(active: bool, anim_speed := 1.0):
	var anim := $AnimatedSprite2D
	if is_dead:
		return
	if active:
		anim.animation = "danger"
		anim.speed_scale = anim_speed
	else:
		anim.animation = "fly"
		anim.speed_scale = 1.0

func explode():

	$AnimatedSprite2D.position = Vector2.ZERO  # stop movement
	set_process(false)       # stop input/movement logic

	$AnimatedSprite2D.play("boom")
	#await get_tree().create_timer(1.0).timeout
	# Wait for the animation to finish before game over
	await $AnimatedSprite2D.animation_finished
	print("it works!")
	get_parent().game_over()


func start_flying_to_earth(earth: Area2D):
	print("🚀 START FLYING TO EARTH")
	can_move = false
	is_flying_to_earth = true
	curve_t = 0.0

	curve_start = global_position
	curve_end = earth.global_position

	# Create a nice upward arc
	var mid = (curve_start + curve_end) * 0.5
	curve_control = mid + Vector2(0, -200)  # increase -200 for bigger curve

	$AnimatedSprite2D.play("fly")
	
func bezier(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	return (1 - t) * (1 - t) * a + \
		   2 * (1 - t) * t * b + \
		   t * t * c
