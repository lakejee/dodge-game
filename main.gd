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

var score: int = 0
var score_tween: Tween
var is_game_over := false
var game_over_tween: Tween

# Difficulty tuning
const MIN_SPAWN_TIME := 0.20  # floor
const SPAWN_DECAY_PER_POINT := 0.01  # seconds reduced per score point


func _ready() -> void:
	spawn_timer.timeout.connect(_spawn_enemy)
	score_timer.timeout.connect(_on_score_tick)

	var size := get_viewport_rect().size
	player.global_position = Vector2(size.x * 0.5, size.y * 0.85)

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

	# Show final score + instructions
	game_over_label.text = "GAME OVER\nScore: %d\nPress R to restart" % score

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


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		_restart()


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
