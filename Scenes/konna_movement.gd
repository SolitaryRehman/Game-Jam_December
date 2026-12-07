extends "res://Scenes/player_movement.gd"

const FOLLOW_DISTANCE := 78.0
const DETECTION_RANGE := 850.0
const LOSE_RANGE := 1650.0
const VISION_DOT := 0.67
const PATROL_SPEED := 280.0
const CHASE_SPEED := 540.0

@export var target_path: NodePath

@onready var target := get_node_or_null(target_path) as Node2D if not target_path.is_empty() else null

var school: Node2D
var patrol_enabled := false
var chasing := false
var facing := Vector2.DOWN
var patrol_destination := Vector2.INF


func reset_patrol() -> void:
	patrol_enabled = true
	chasing = false
	patrol_destination = Vector2.INF


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var motion := get_real_velocity()
	if not motion.is_zero_approx():
		facing = motion.normalized()


func sees_target() -> bool:
	var offset: Vector2 = target.global_position - global_position
	if offset.length_squared() > DETECTION_RANGE * DETECTION_RANGE or facing.dot(offset.normalized()) < VISION_DOT:
		return false
	var ray := PhysicsRayQueryParameters2D.create(global_position, target.global_position, 1)
	ray.exclude = [get_rid(), target.get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func get_move_velocity(delta: float) -> Vector2:
	if not is_instance_valid(target):
		return Vector2.ZERO

	var destination := target.global_position
	var speed := move_speed
	var follow_distance := FOLLOW_DISTANCE
	if patrol_enabled:
		if chasing and global_position.distance_to(destination) > LOSE_RANGE:
			reset_patrol()
		if not chasing:
			chasing = sees_target()
		speed = CHASE_SPEED if chasing else PATROL_SPEED
		follow_distance = FOLLOW_DISTANCE if chasing else 0.0
		if not chasing:
			if not patrol_destination.is_finite() or global_position.distance_to(patrol_destination) < 35.0:
				patrol_destination = school.to_global(school.random_patrol_point())
			destination = patrol_destination
	if is_instance_valid(school):
		var waypoint: Vector2 = school.chase_waypoint(school.to_local(global_position), school.to_local(destination))
		destination = school.to_global(waypoint)
	var offset := destination - global_position
	var stop_distance := follow_distance if destination.is_equal_approx(target.global_position) else 0.0
	var remaining := maxf(offset.length() - stop_distance, 0.0)
	if remaining > 0.0:
		facing = offset.normalized()
	return offset.normalized() * minf(speed, remaining / delta)
