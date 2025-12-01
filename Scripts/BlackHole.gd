extends Node2D

@export var lifetime: float = 5.0
@export var pull_strength: float = 2000.0
@export var radius: float = 600.0

var time_alive: float = 0.0
var rotation_speed: float = 0.0
var is_frozen: bool = false

func _ready() -> void:
	rotation_speed = randf_range(-1.0, 1.0)
	get_tree().create_timer(0.1).timeout.connect(func(): get_viewport().canvas_transform.origin = Vector2(0, 0))

func _process(delta: float) -> void:
	if get_parent().is_game_over:
		return
	if get_tree().paused:
		return   # stop pulling immediately
	if is_frozen:
		return
	time_alive += delta
	rotation += rotation_speed * delta

	# 🫀 Breathing effect
	var pulse_speed = 3.0          # how fast it breathes
	var pulse_amplitude = 0.2      # how much it grows/shrinks
	var pulse = 1.0 + sin(time_alive * pulse_speed) * pulse_amplitude
	scale = Vector2.ONE * pulse
	if $Sprite2D:
		$Sprite2D.modulate.a = 0.7 + 0.3 * abs(sin(time_alive * pulse_speed * 0.5))

	# Pull everything toward the black hole
	pull_everything(delta)

	# Remove itself after lifetime expires
	if time_alive > lifetime:
		get_parent().increase_difficulty()
		
		# Disable vibration for everyone
		for t in get_tree().get_nodes_in_group("pullables"):
			#if t.has_method("vibrate"):
			t.vibrate = false
			if t.has_method("release_from_blackhole"):
				t.release_from_blackhole()
	
		var player = get_parent().get_node("Player")
		player.set_danger(false)
		queue_free()
		get_parent().black_hole_count += 1
		print("black hole nb: ",get_parent().black_hole_count)
		
	if get_parent().black_hole_count >= 10 and not get_parent().earth_event_triggered:
		get_parent().earth_event_triggered = true
		get_parent().start_earth_event()


func pull_everything(delta: float) -> void:
	var main = get_parent()
	var t = clamp(time_alive / lifetime, 0.0, 1.0)
	pull_strength = get_parent().bh_strength
	var effective_strength = pull_strength * lerp(0.5, 2.5, t)
	
	if not main:
		return
	#Pull player
	if main.has_node("Player"):
		var player = main.get_node("Player")

		if player and player.has_method("apply_blackhole_force"):
			player.apply_blackhole_force(global_position, effective_strength, delta)
			# Enable vibration
			#if player.has_method("set_vibration"):
				# choose strength based on distance or fixed
				#var dist = player.global_position.distance_to(global_position)
				#var strength = clamp(150.0 / max(dist, 10.0), 1.0, 8.0)
				#player.set_vibration(true, strength)
			player.vibrate = true
			# distance between black hole and player
			var dist = (global_position - player.global_position).length()

			# Normalize distance to 0..1
			var danger_factor :float= clamp(1.0 - dist / 600.0, 0.0, 1.0)

			# Speed up animation as we get closer (1x → 3x)
			var speed :float= 1.0 + danger_factor * 2.0

			player.set_danger(true, speed)

				
	# Pull all obstacles
	for child in main.get_children():
		if child.is_in_group("obstacle") and child.has_method("apply_blackhole_force"):
			effective_strength = effective_strength * child.pull_multiplier
			child.apply_blackhole_force(global_position, effective_strength, delta)
			child.vibrate = true
