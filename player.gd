extends CharacterBody2D

@export var max_speed: float = 300.0
@export var acceleration: float = 1800.0  # How fast we reach max speed
@export var friction: float = 2400.0       # How fast we stop (higher = snappier)


func _physics_process(delta: float) -> void:
	var dir := Vector2.ZERO
	dir.x = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
	dir.y = Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	dir = dir.normalized()

	if dir != Vector2.ZERO:
		# Accelerate toward input direction
		velocity = velocity.move_toward(dir * max_speed, acceleration * delta)
	else:
		# Apply friction when no input
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

	move_and_slide()

	var size := get_viewport_rect().size
	var half := 32.0
	global_position.x = clamp(global_position.x, half, size.x - half)
	global_position.y = clamp(global_position.y, half, size.y - half)
