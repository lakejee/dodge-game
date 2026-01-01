extends Area2D

signal hit_player

@export var fall_speed: float = 250.0


func _process(delta: float) -> void:
	global_position.y += fall_speed * delta

	if global_position.y > get_viewport_rect().size.y + 50:
		queue_free()


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		hit_player.emit()
