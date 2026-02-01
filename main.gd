extends Node2D

@export var enemy_scene: PackedScene

@onready var game: Node2D = $Game
@onready var spawn_timer: Timer = $Game/SpawnTimer
@onready var score_timer: Timer = $Game/ScoreTimer

@onready var score_panel: Control = $UI/HUD/ScorePanel
@onready var score_label: Label = $UI/HUD/ScorePanel/MarginContainer/ScoreLabel
@onready var game_over_panel: Control = $UI/HUD/GameOverPanel
@onready var game_over_label: Label = $UI/HUD/GameOverPanel/MarginContainer/GameOverLabel
@onready var player: CharacterBody2D = $Game/Player
@onready var camera: Camera2D = $Game/Camera2D

var score: int = 0
var high_score: int = 0
var score_tween: Tween
var is_game_over := false
var game_over_tween: Tween
var shake_tween: Tween

# Difficulty tuning
const MIN_SPAWN_TIME := 0.20  # floor
const SPAWN_DECAY_PER_POINT := 0.01  # seconds reduced per score point

# Screen shake
const SHAKE_INTENSITY := 12.0
const SHAKE_DURATION := 0.3

# Save file
const SAVE_PATH := "user://highscore.save"


func _ready() -> void:
	spawn_timer.timeout.connect(_spawn_enemy)
	score_timer.timeout.connect(_on_score_tick)

	var size := get_viewport_rect().size
	player.global_position = Vector2(size.x * 0.5, size.y * 0.85)

	_load_high_score()
	_update_score_ui()
	game_over_panel.visible = false
	game_over_panel.modulate.a = 0.0


func _spawn_enemy() -> void:
	if is_game_over or enemy_scene == null:
		return

	var enemy := enemy_scene.instantiate() as Area2D
	game.add_child(enemy)

	var w := get_viewport_rect().size.x
	var half_enemy := 16.0  # enemy is 32x32
	enemy.global_position = Vector2(randf_range(half_enemy, w - half_enemy), -30.0)

	(enemy as Node).hit_player.connect(_game_over)


func _on_score_tick() -> void:
	if is_game_over:
		return

	score += 1
	_update_score_ui()
	_pop_score_panel()
	_ramp_difficulty()


func _ramp_difficulty() -> void:
	# Reduce spawn interval as score increases, but clamp to a minimum
	var new_wait := spawn_timer.wait_time - SPAWN_DECAY_PER_POINT
	spawn_timer.wait_time = max(MIN_SPAWN_TIME, new_wait)


func _update_score_ui() -> void:
	score_label.text = "Score: %d" % score


func _pop_score_panel() -> void:
	# Kill any in-flight tween so repeated ticks don't stack weirdly
	if score_tween and score_tween.is_running():
		score_tween.kill()

	# Reset to a known baseline first
	score_panel.scale = Vector2.ONE

	score_tween = create_tween()
	score_tween.set_trans(Tween.TRANS_QUAD)
	score_tween.set_ease(Tween.EASE_OUT)

	# Pop up fast
	score_tween.tween_property(score_panel, "scale", Vector2(1.05, 1.05), 0.05)

	# Return to normal a bit slower
	(
		score_tween
		. tween_property(score_panel, "scale", Vector2.ONE, 0.08)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_OUT)
	)


func _game_over() -> void:
	if is_game_over:
		return

	is_game_over = true
	spawn_timer.stop()
	score_timer.stop()

	# Check for new high score
	var is_new_high := score > high_score
	if is_new_high:
		high_score = score
		_save_high_score()

	# Show final score + instructions
	var high_score_text := "NEW HIGH SCORE!" if is_new_high else "Best: %d" % high_score
	game_over_label.text = "GAME OVER\nScore: %d\n%s\n\nPress R to restart" % [score, high_score_text]

	# Screen shake!
	_shake_camera()

	# Make it visible and fade in
	game_over_panel.visible = true
	game_over_panel.modulate.a = 0.0

	if game_over_tween and game_over_tween.is_running():
		game_over_tween.kill()

	game_over_tween = create_tween()
	game_over_tween.set_trans(Tween.TRANS_QUAD)
	game_over_tween.set_ease(Tween.EASE_OUT)
	game_over_tween.tween_property(game_over_panel, "modulate:a", 1.0, 0.25)

	# Pause freezes Game. Main still receives input.
	get_tree().paused = true


func _shake_camera() -> void:
	if shake_tween and shake_tween.is_running():
		shake_tween.kill()

	# Shake runs while paused
	shake_tween = create_tween()
	shake_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)

	var shake_count := 8
	var time_per_shake := SHAKE_DURATION / shake_count

	for i in range(shake_count):
		var intensity: float = SHAKE_INTENSITY * (1.0 - float(i) / shake_count)
		var offset := Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * intensity
		shake_tween.tween_property(camera, "offset", offset, time_per_shake)

	# Return to center
	shake_tween.tween_property(camera, "offset", Vector2.ZERO, time_per_shake)


func _load_high_score() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if file:
			high_score = file.get_32()
			file.close()


func _save_high_score() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_32(high_score)
		file.close()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		_restart()


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
