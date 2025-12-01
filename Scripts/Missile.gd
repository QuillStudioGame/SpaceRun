extends Area2D

@export var speed := 260.0
var target :Area2D= null
var direction := Vector2.ZERO
#var curve_strength := 0.0
@export var min_scale := 0.2
var dif:= 0

func setup(player):
	$AnimatedSprite2D.play("rotate")
	target = player
	if not target:
		return
	direction = (target.global_position - global_position).normalized()
	look_at(target.global_position)

func _process(delta):
	if direction == Vector2.ZERO:
		return

	position += direction * speed * delta
	
	# If off screen → delete it
	var screen_rect = get_viewport_rect()
	if position.x < -50 or position.x > screen_rect.size.x + 50 \
	or position.y < -50 or position.y > screen_rect.size.y + 50:
		queue_free()
# Scale missile based on distance from the player
	if target:

		var dist = global_position.distance_to(target.global_position)
		var max_dist = get_viewport_rect().size.length()

		# missile becomes between 1.0x and 2.0x size

		var t = clamp(dist / max_dist, 0.0, 1.0)
		var start_scale := 0.1

		var eased_t = pow(t, 0.75)
		if dif == 0:
			var scale_value = lerp(1.0, start_scale, eased_t)
			scale = scale.lerp(Vector2(scale_value, scale_value), delta * 8.0)
		else:
			var scale_value = lerp(start_scale,1.0,  eased_t)
			scale = scale.lerp(Vector2(scale_value, scale_value), delta * 8.0)
		
func _on_area_entered(area):
	if area.is_in_group("player"):
		area.explode()
		queue_free()


func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	#print("this is working ")
	if get_parent().game_win and not get_parent().is_game_over:
		get_parent().game_won()
