extends Node2D

@export var slide_speed := 80.0
@export var stop_y := 100.0
@export var fire_interval := 1.8
@export var missile_scene: PackedScene

var difficulty := 0
var burst_mode := false
var missile_speed := 260.0
var time_since_start := 0.0
var next_upgrade_time := 6.0   # upgrade difficulty every 6 seconds

var active := false
var arrived := false

func activate():
	active = true
	$Timer.start(fire_interval)

func _process(delta):
	if active and not arrived:
		position.y += slide_speed * delta
		if position.y >= stop_y:
			arrived = true
			#$Timer.start(fire_interval)
	
	time_since_start += delta
	if not active:
		return
	if time_since_start >= next_upgrade_time:
		time_since_start = 0
		next_upgrade_time = randf_range(5.0, 9.0) # randomize upgrade time
		upgrade_difficulty()
		
func upgrade_difficulty():
	difficulty += 1
	print("⚠ Difficulty increased to: ", difficulty)
	missile_speed += 20
	if difficulty >= 5 and not burst_mode :
		burst_mode = true
	if difficulty >= 10:
		# winner
		active = false
		get_parent().game_win = true
		#if $VisibleOnScreenNotifier2D.is_on_screen():
			#get_parent().game_won()
		
func _on_Timer_timeout():
	#print("Timer tick")
	if not active:
		return
	if arrived:
		#print("Earth arrived → firing missile")
		#fire_missile()
		if burst_mode:
			fire_burst()
		else:
			fire_missile()

func fire_missile():
	#print("Trying to fire a missile...")
	if missile_scene == null:
		#print("⚠ No missile scene assigned!")
		return
	var player = get_tree().get_first_node_in_group("player")
	var missile = missile_scene.instantiate()
	missile.scale = Vector2(0.1, 0.1)   # start tiny
	missile.dif=0
	missile.speed = missile_speed
	get_parent().add_child(missile)

	# Spawn from Earth's center (or adjust if needed)
	missile.global_position = global_position
	missile.setup(player)
	
func fire_burst():
	# Tell missile which player to chase
	var player = get_tree().get_first_node_in_group("player")

	if player:
		#missile.setup(player)
		print("🚀 Missile launched!")
			# Spawn 3 missiles
		_spawn_missile(player,0.0)     # center → straight
		_spawn_missile(player,deg_to_rad(-10))    # left curve
		_spawn_missile(player,deg_to_rad(10))     # right curve
	else:
		print("⚠ No player found to target")
		return

func _spawn_missile(player, angle_offset):
	var m = missile_scene.instantiate()
	m.scale = Vector2(0.1, 0.1)   # start tiny
	m.dif = 1
	m.speed = missile_speed
	#var player = get_tree().get_first_node_in_group("player")
	get_tree().current_scene.add_child(m)

	m.global_position = global_position
	   # Compute direction toward player
	var base_angle = (player.global_position - global_position).angle()
	var final_angle = base_angle + angle_offset

	# Rotate Earth → Player direction by ±10°
	var offset_direction = Vector2.RIGHT.rotated(final_angle)

	# Give missile a fake offset target position
	var fake_target_pos = global_position + offset_direction

	# Create a fake target Area2D the missile can follow
	var temp_target := Area2D.new()
	get_tree().current_scene.add_child(temp_target)
	temp_target.global_position = fake_target_pos

	# Setup missile with this one-shot target
	m.setup(temp_target)

	# Delete fake target after missile disappears
	m.tree_exited.connect(func():
		temp_target.queue_free()
	)
