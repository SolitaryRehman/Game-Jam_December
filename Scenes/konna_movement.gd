extends "res://Scenes/player_movement.gd"

const FOLLOW_DISTANCE := 78.0

@export var target_path: NodePath

@onready var target := get_node_or_null(target_path) as Node2D if not target_path.is_empty() else null

var school: Node2D


func get_move_velocity(delta: float) -> Vector2:
	if not is_instance_valid(target):
		return Vector2.ZERO

	var destination := target.global_position
	if is_instance_valid(school):
		var waypoint: Vector2 = school.chase_waypoint(school.to_local(global_position), school.to_local(destination))
		destination = school.to_global(waypoint)
	var offset := destination - global_position
	var stop_distance := FOLLOW_DISTANCE if destination.is_equal_approx(target.global_position) else 0.0
	var remaining := maxf(offset.length() - stop_distance, 0.0)
	return offset.normalized() * minf(move_speed, remaining / delta)
