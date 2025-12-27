extends Node2D

@export var enemy_scene: PackedScene
var is_game_over := false

@onready var spawn_timer: Timer = $Game/SpawnTimer
@onready var game: Node2D = $Game
@onready var player: CharacterBody2D = $Game/Player


func _ready() -> void:
	spawn_timer.timeout.connect(_spawn_enemy)

	var size := get_viewport_rect().size
	player.global_position = Vector2(size.x * 0.5, size.y * 0.85)


func _spawn_enemy() -> void:
	if enemy_scene == null:
		return

	var enemy := enemy_scene.instantiate() as Area2D
	game.add_child(enemy)

	var w := get_viewport_rect().size.x
	var half := 16.0
	enemy.global_position = Vector2(randf_range(half, w - half), -30.0)
	(enemy as Node).hit_player.connect(_game_over)


func _game_over() -> void:
	if is_game_over:
		return
	is_game_over = true
	spawn_timer.stop()
	get_tree().paused = true


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		_restart()


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
