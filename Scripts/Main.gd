extends Node2D

@onready var player = $Player
@onready var ui = $UI
@onready var title_label = $UI/GameOverMenu/TitleLabel
@onready var score_label = $UI/GameOverMenu/ScoreLabel
@onready var best_label = $UI/GameOverMenu/BestLabel
@onready var restart_label = $UI/GameOverMenu/RestartLabel
@onready var score_label_hud = $UI/HUD/HBoxContainer/ScoreLabelHUD
@onready var best_label_hud = $UI/HUD/HBoxContainer/BestLabelHUD
@onready var pause_label = $UI/PauseLabel

@onready var gom = $UI/GameOverMenu
@onready var overlay = $UI/Overlay

@onready var gwm = $UI/GameWinMenu
@onready var title_label2 = $UI/GameWinMenu/TitleLabel
@onready var score_label2 = $UI/GameWinMenu/ScoreLabel
@onready var best_label2 = $UI/GameWinMenu/BestLabel
@onready var restart_label2 = $UI/GameWinMenu/RestartLabel

#@export var obstacle_scene: PackedScene
@export var spawn_interval: float = 1.5

@export var black_hole_scene: PackedScene
@export var black_hole_interval: float = 10.0  # seconds between spawns

var difficulty_level: int = 1
var obstacle_speed: float = 200.0   # base speed
var bh_strength: float = 2000.0   # base speed

var black_hole_timer := 0.0
var black_hole_count := 0
var game_win := false

var timer := 0.0
var score: float = 0.0
var score_timer := 0.0
var score_interval := 2.0  # increase every 10 seconds
var score_increment := 5   # add 10 points each time
var is_game_over := false
var best_score: float = 0.0

var is_paused: bool = false
var asteroid_scenes = []
var nb: int =0

var EarthScene :PackedScene= preload("res://Scenes/Earth.tscn")
var earth_instance :Area2D= null
var earth_event_triggered := false

func _ready() -> void:
	asteroid_scenes = [
		preload("res://Asteroids/asteroid1/small.tscn"),
		preload("res://Asteroids/asteroid1/medium.tscn"),
		preload("res://Asteroids/asteroid1/big.tscn"),
		preload("res://Asteroids/asteroid2/small.tscn"),
		preload("res://Asteroids/asteroid2/medium.tscn"),
		preload("res://Asteroids/asteroid2/big.tscn"),
		preload("res://Asteroids/asteroid3/small.tscn"),
		preload("res://Asteroids/asteroid3/medium.tscn"),
		preload("res://Asteroids/asteroid3/big.tscn")
	]
	player.area_entered.connect(_on_player_hit)
	best_score = load_best_score()
	# Allow this node (Main) to keep processing when the game is paused
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	if is_game_over or game_win:
		if Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_select"):
			get_tree().paused = false
			get_tree().reload_current_scene()
		return
	# Pause game
	if Input.is_action_just_pressed("pause_game"):
		toggle_pause()

	if is_paused or is_game_over:
		return

	# Update score
	# Update discrete score
	score_timer += delta
	if score_timer >= score_interval:
		score_timer -= score_interval   # reset timer (keeps leftover delta)
		score += score_increment        # add 10 points

	if score > best_score:
		# Save best score
		best_score = score
		save_best_score(best_score)

	# Update on-screen HUD
	score_label_hud.text = "Score: " + str(int(score))
	best_label_hud.text = "Best: " + str(int(best_score))

	# Spawn obstacles
	if not earth_event_triggered:
		timer += delta
		if timer >= spawn_interval:
			timer = 0.0
			spawn_obstacle()
		# Black hole spawning
		black_hole_timer += delta
		if black_hole_timer >= black_hole_interval:
			black_hole_timer = 0.0
			spawn_black_hole()

func spawn_obstacle():
	var asteroid_scene = asteroid_scenes.pick_random()
	if asteroid_scene == null:
		print("no asteroid")
		return

	var asteroid = asteroid_scene.instantiate()
	add_child(asteroid)

	var vrect = get_viewport_rect()
	var asteroid_height :=50
	# Correct sprite name + correct size
	var sprite :Sprite2D= asteroid.get_node_or_null("Sprite2D")
	if sprite:
		asteroid_height = sprite.texture.get_height()  
		

	# Spawn fully outside the right side (not inside the screen)
	asteroid.global_position = Vector2(
		vrect.size.x + asteroid_height,
		randf_range(50, vrect.size.y - 50)
	)

func spawn_black_hole() -> void:
	var bh = black_hole_scene.instantiate()
	var vrect = get_viewport_rect()
	bh.position = Vector2(
		randf_range(vrect.size.x * 0.3, vrect.size.x * 0.9),
		randf_range(vrect.size.y * 0.2, vrect.size.y * 0.8)
		)
	add_child(bh)
	
func _on_player_hit(area: Area2D) -> void:
	print("PLAYER HIT BY:", area.name)
	if is_game_over:
		return
	if area.is_in_group("obstacle"):
		#game_over()
		if player.is_dead:
			print("player is dead")
			return

		player.is_dead = true
		player.explode()
		area.queue_free()

func game_over() -> void:
	is_game_over = true
	get_tree().paused = true
	for node in get_children():
		if node.name.begins_with("BlackHole") or node.is_in_group("blackhole"):
			if "is_frozen" in node:
				node.is_frozen = true


	# Show UI
	#ui.visible = true
	overlay.visible = true
	gom.visible = true
	score_label_hud.visible = false
	best_label_hud.visible = false
	score_label.text = "Score: " + str(int(score))
	best_label.text = "Best: " + str(int(best_score))
	restart_label.text = "Press Enter to Restart"

# --- Save / Load best score ---

func save_best_score(value: float) -> void:
	var save_data = {"best": value}
	#print("saved:", save_data)
	var file = FileAccess.open("user://savegame.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(save_data))
	file.close()

func load_best_score() -> float:
	if not FileAccess.file_exists("user://savegame.json"):
		return 0.0
	var file = FileAccess.open("user://savegame.json", FileAccess.READ)
	var content = file.get_as_text()
	#print("loaded:", content)
	file.close()
	var data = JSON.parse_string(content)
	if typeof(data) == TYPE_DICTIONARY and data.has("best"):
		return data["best"]
	return 0.0

func toggle_pause() -> void:
	is_paused = !is_paused
	get_tree().paused = is_paused

	if is_paused:
		#print("⏸️ Game paused")
		show_pause_ui()
	else:
		#print("▶️ Game resumed")
		hide_pause_ui()

func show_pause_ui():
	pause_label.visible = true

func hide_pause_ui():
	pause_label.visible = false

func increase_difficulty():
	difficulty_level += 1

	# Increase obstacle number
	spawn_interval *= 0.9
	spawn_interval = max(0.25, spawn_interval)

	# Increase obstacle speed
	obstacle_speed += 50.0

	# Increase future black hole pull strength
	bh_strength += 1000.0

func start_earth_event():
	earth_instance = EarthScene.instantiate()
	add_child(earth_instance)

	# Initial off-screen position
	var vrect = get_viewport_rect()
	earth_instance.position = Vector2(vrect.size.x * 0.5, -300)

	earth_instance.activate()

func game_won():
	print("earth_instance:", earth_instance)
	print("Player:", player)
	if not is_game_over:
		player.start_flying_to_earth(earth_instance)
		
		overlay.visible = true
		gwm.visible = true
		score_label_hud.visible = false
		best_label_hud.visible = false
		score_label2.text = "Score: " + str(int(score))
		#best_label2.text = "Best: " + str(int(best_score))
		restart_label2.text = "Press Enter to Restart"
