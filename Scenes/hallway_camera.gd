extends Camera2D

const SchoolLayout := preload("res://Scenes/school.gd")
const FOLLOW_OFFSET := Vector2(0, -48)
const CORNER_SPEED := 1800.0
const CORNER_LOOKAHEAD := 0.3
const CAMERA_ACCELERATION := 6500.0
const CROSS_HALL := 2

@export var follow_rate := 4.8

@onready var player: CharacterBody2D = get_parent()

var school: Node2D
var active_hall: int
var follow_velocity := Vector2.ZERO


func snap_to_player() -> void:
	follow_velocity = Vector2.ZERO
	var player_point := school.to_local(player.global_position)
	active_hall = _hall_at(player_point)
	var destination := school.to_local(player.global_position + FOLLOW_OFFSET)
	global_position = school.to_global(_clamp_to(destination, _camera_bounds(_half_view())[active_hall]))
	force_update_scroll()


func _process(delta: float) -> void:
	if not is_instance_valid(school):
		return
	var half_view := _half_view()
	var halls := _camera_bounds(half_view)
	var player_point := school.to_local(player.global_position)
	var motion := player.get_real_velocity()
	var projected_point := school.to_local(player.global_position + motion * CORNER_LOOKAHEAD)
	var target_hall := _hall_at(projected_point)
	if target_hall == CROSS_HALL and player_point.y < SchoolLayout.COURTYARD_END + half_view.y:
		if motion.x < 0.0 and projected_point.x < SchoolLayout.WING_WIDTH:
			target_hall = 0
		elif motion.x > 0.0 and projected_point.x > SchoolLayout.WIDTH - SchoolLayout.WING_WIDTH:
			target_hall = 1
	var destination := school.to_local(player.global_position + FOLLOW_OFFSET)
	var center := _clamp_to(school.to_local(global_position), halls[active_hall])
	var target := _clamp_to(destination, halls[active_hall])
	var next_hall := active_hall
	var junction := Rect2()
	var scale_factor := school.global_scale.x

	if active_hall != target_hall:
		# Switch halls only where the entire viewport fits in both.
		next_hall = target_hall if halls[active_hall].intersects(halls[target_hall]) else CROSS_HALL
		junction = halls[active_hall].intersection(halls[next_hall])
		var crossing := _clamp_to(destination, junction.grow(-2.0 / scale_factor))
		var visible_center := Rect2(player_point - half_view, half_view * 2.0)
		target = _clamp_to(crossing, visible_center)

	var desired_velocity := (target - center) * follow_rate * scale_factor
	if junction.has_area():
		desired_velocity = (2.0 * desired_velocity).limit_length(CORNER_SPEED)
	follow_velocity = follow_velocity.move_toward(desired_velocity, CAMERA_ACCELERATION * delta)
	center = _clamp_to(center + follow_velocity * delta / scale_factor, halls[active_hall])
	if junction.has_area() and center.is_equal_approx(_clamp_to(center, junction)):
		active_hall = next_hall
	global_position = school.to_global(center)
	force_update_scroll()


func _half_view() -> Vector2:
	return get_viewport_rect().size / zoom * 0.5 / school.global_scale


func _camera_bounds(half_view: Vector2) -> Array[Rect2]:
	var margin := half_view + Vector2.ONE / school.global_scale
	var halls: Array[Rect2] = [
		Rect2(0, 0, SchoolLayout.WING_WIDTH, SchoolLayout.HEIGHT),
		Rect2(SchoolLayout.WIDTH - SchoolLayout.WING_WIDTH, 0, SchoolLayout.WING_WIDTH, SchoolLayout.HEIGHT),
		Rect2(0, SchoolLayout.COURTYARD_END, SchoolLayout.WIDTH, SchoolLayout.HEIGHT - SchoolLayout.COURTYARD_END),
	]
	for index in halls.size():
		halls[index] = halls[index].grow_individual(-margin.x, -margin.y, -margin.x, -margin.y)
	return halls


func _hall_at(point: Vector2) -> int:
	if point.y < SchoolLayout.COURTYARD_END:
		if point.x < SchoolLayout.WING_WIDTH:
			return 0
		if point.x > SchoolLayout.WIDTH - SchoolLayout.WING_WIDTH:
			return 1
	return CROSS_HALL


func _clamp_to(point: Vector2, bounds: Rect2) -> Vector2:
	return point.clamp(bounds.position, bounds.end)
