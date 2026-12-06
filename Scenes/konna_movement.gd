extends "res://Scenes/player_movement.gd"

const FOLLOW_DISTANCE := 78.0

@export var target_path: NodePath

@onready var target := get_node_or_null(target_path) as Node2D if not target_path.is_empty() else null


func get_move_velocity(delta: float) -> Vector2:
	if not is_instance_valid(target):
		return Vector2.ZERO

	# shortcut: direct pursuit suits the open scene, add pathfinding for corridors with obstacles.
	var offset := target.global_position - global_position
	var remaining := maxf(offset.length() - FOLLOW_DISTANCE, 0.0)
	return offset.normalized() * minf(move_speed, remaining / delta)
