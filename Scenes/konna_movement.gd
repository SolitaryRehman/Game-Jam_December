extends "res://Scenes/player_movement.gd"

const FOLLOW_DISTANCE := 78.0
const DETECTION_RANGE := 850.0
const HEARING_RADIUS := 134.0
const VISION_DOT := 0.67
const PATROL_SPEED := 280.0
const CHASE_SPEED := 540.0
const SEARCH_SECONDS := 3.0
const SEARCH_TRAVEL_LIMIT := 7.0
const ARRIVAL_DISTANCE := 35.0

@export var target_path: NodePath

@onready var target := get_node_or_null(target_path) as CharacterBody2D if not target_path.is_empty() else null

var school: Node2D
var patrol_enabled := false
var chasing := false
var facing := Vector2.DOWN
var patrol_destination := Vector2.INF
var patrol_pause := 0.0
var last_known_position := Vector2.INF
var search_time := 0.0
var look_time := 0.0


func reset_patrol() -> void:
	patrol_enabled = true
	chasing = false
	patrol_destination = Vector2.INF
	patrol_pause = 0.0
	last_known_position = Vector2.INF
	search_time = 0.0
	look_time = 0.0


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var motion := get_real_velocity()
	if not motion.is_zero_approx():
		facing = motion.normalized()


func detects_target(allow_hearing := true) -> bool:
	var offset: Vector2 = target.global_position - global_position
	var heard := allow_hearing and to_local(target.global_position).length_squared() <= HEARING_RADIUS * HEARING_RADIUS and target.get_real_velocity().length_squared() > 1.0
	var seen := offset.length_squared() <= DETECTION_RANGE * DETECTION_RANGE and ((allow_hearing and chasing) or facing.dot(offset.normalized()) >= VISION_DOT)
	if not heard and not seen:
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
		destination = _patrol_or_search(delta)
		if not destination.is_finite():
			return Vector2.ZERO
		speed = CHASE_SPEED if chasing or last_known_position.is_finite() else PATROL_SPEED
		follow_distance = FOLLOW_DISTANCE if chasing else 0.0
	if is_instance_valid(school):
		var waypoint: Vector2 = school.chase_waypoint(school.to_local(global_position), school.to_local(destination))
		destination = school.to_global(waypoint)
	var offset := destination - global_position
	var stop_distance := follow_distance if destination.is_equal_approx(target.global_position) else 0.0
	var remaining := maxf(offset.length() - stop_distance, 0.0)
	return offset.normalized() * minf(speed, remaining / delta)


func _patrol_or_search(delta: float) -> Vector2:
	chasing = detects_target()
	if chasing:
		last_known_position = target.global_position
		search_time = SEARCH_TRAVEL_LIMIT
		look_time = SEARCH_SECONDS
		return last_known_position

	if last_known_position.is_finite():
		search_time -= delta
		if global_position.distance_to(last_known_position) > ARRIVAL_DISTANCE and search_time > 0.0:
			return last_known_position
		look_time -= delta
		if look_time > 0.0:
			_look_around(delta)
			return Vector2.INF
		reset_patrol()

	if patrol_destination.is_finite() and global_position.distance_to(patrol_destination) <= ARRIVAL_DISTANCE:
		patrol_destination = Vector2.INF
		patrol_pause = 0.55
	if patrol_pause > 0.0:
		patrol_pause -= delta
		_look_around(delta)
		return Vector2.INF
	if not patrol_destination.is_finite():
		patrol_destination = school.to_global(school.random_patrol_point())
	return patrol_destination


func _look_around(delta: float) -> void:
	facing = facing.rotated(delta * 2.4)
	if absf(facing.y) >= absf(facing.x):
		sprite.animation = animation_prefix + ("_back" if facing.y < 0 else "_front")
	else:
		sprite.animation = animation_prefix + ("_left" if facing.x < 0 else "_right")
