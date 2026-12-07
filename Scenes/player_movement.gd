extends CharacterBody2D

@export var move_speed: float = 720.0
@export var animation_prefix: String = "walk"

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var doorway_velocity := Vector2.ZERO
var speed_multiplier := 1.0


func _physics_process(delta: float) -> void:
	var requested_velocity := get_move_velocity(delta)
	velocity = requested_velocity
	move_and_slide()

	if get_position_delta().length_squared() < 0.0001:
		sprite.stop()
	elif absf(requested_velocity.y) >= absf(requested_velocity.x):
		sprite.play(animation_prefix + ("_back" if requested_velocity.y < 0.0 else "_front"))
	else:
		sprite.play(animation_prefix + ("_left" if requested_velocity.x < 0.0 else "_right"))


func get_move_velocity(_delta: float) -> Vector2:
	if not doorway_velocity.is_zero_approx():
		return doorway_velocity
	return Input.get_vector("move_left", "move_right", "move_up", "move_down") * move_speed * speed_multiplier
