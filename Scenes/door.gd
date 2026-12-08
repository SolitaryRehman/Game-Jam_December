extends CharacterBody2D

signal entered(body: Node2D)

const ART_SCALE := 2.05
const HORIZONTAL_FRAME_LIFT: Array[float] = [0.0, -4.0, -6.0, -8.0]
const VERTICAL_OPEN_PANEL_FOOT := Vector2(0, 55)
const LINTEL_SHADER := preload("res://Scenes/door_lintel.gdshader")
const OPEN_SOUND := preload("res://Assets/sounds/door open.mp3")
const CLOSE_SOUND := preload("res://Assets/sounds/door close.mp3")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var vertical_shape: CollisionShape2D = $CollisionShape2D
@onready var horizontal_shape: CollisionShape2D = $CollisionShape2D2
@onready var blocker: CollisionShape2D = $CollisionShape2D3

var approach: Area2D
var threshold: RectangleShape2D
var hallway_direction: Vector2
var opened := false
var door_audio: AudioStreamPlayer


func configure(inward: Vector2) -> void:
	hallway_direction = inward
	var vertical := inward.x != 0.0
	var detector := vertical_shape if vertical else horizontal_shape
	sprite.animation = &"vertical opening" if vertical else &"horizontal opening"
	sprite.frame = 0
	sprite.flip_h = inward == Vector2.LEFT
	sprite.scale = Vector2.ONE * ART_SCALE
	sprite.position = -inward * (36.0 if vertical else 93.0 if inward == Vector2.DOWN else 29.0)
	sprite.frame_changed.connect(_on_frame_changed)
	sprite.animation_finished.connect(_finish_animation)

	var size: Vector2 = detector.shape.size
	var detector_offset := detector.position * ART_SCALE
	if sprite.flip_h:
		detector_offset.x *= -1.0
	var approach_inset := -5.0 if vertical else 27.0
	approach = _make_area(size * ART_SCALE, detector_offset + inward * approach_inset)

	blocker.disabled = true
	var doorway_width: float = blocker.shape.size.x * ART_SCALE
	if vertical:
		var panel_shape := blocker.shape.duplicate() as RectangleShape2D
		panel_shape.size *= ART_SCALE
		blocker.shape = panel_shape
		blocker.position = sprite.position + VERTICAL_OPEN_PANEL_FOOT
	threshold = RectangleShape2D.new()
	threshold.size = Vector2(8, doorway_width) if vertical else Vector2(doorway_width, 8)


func clip_behind_lintel(world_y: float) -> void:
	var lintel_clip := ShaderMaterial.new()
	lintel_clip.shader = LINTEL_SHADER
	lintel_clip.set_shader_parameter("lintel_y", world_y)
	sprite.material = lintel_clip


func _on_frame_changed() -> void:
	if hallway_direction.x != 0.0:
		var panel_open := sprite.frame == sprite.sprite_frames.get_frame_count(sprite.animation) - 1
		blocker.set_deferred("disabled", not panel_open)
	else:
		# The painted panel grows downward across the frames, so pin its bottom to the sill.
		sprite.offset.y = HORIZONTAL_FRAME_LIFT[mini(sprite.frame, HORIZONTAL_FRAME_LIFT.size() - 1)]


func can_open(body: Node2D) -> bool:
	return not opened and not sprite.is_playing() and approach.overlaps_body(body)


func open() -> void:
	sprite.play()
	_play_door_sound(OPEN_SOUND)


func restore_open_pose() -> void:
	sprite.frame = sprite.sprite_frames.get_frame_count(sprite.animation) - 1
	opened = true


func close() -> void:
	opened = false
	sprite.play_backwards()
	_play_door_sound(CLOSE_SOUND)


func _play_door_sound(sound: AudioStreamMP3) -> void:
	if not is_instance_valid(door_audio):
		door_audio = AudioStreamPlayer.new()
		door_audio.bus = &"SFX"
		add_child(door_audio)
	door_audio.stream = sound
	door_audio.play()


func exit_position() -> Vector2:
	# Start on the hallway side of the wall so the player can walk out under physics.
	return to_global(-hallway_direction * 40.0)


func try_enter(body: Node2D, hitbox: CollisionShape2D, requested_velocity: Vector2) -> void:
	if not opened or requested_velocity.dot(hallway_direction) >= 0.0:
		return
	var entry_transform := global_transform.translated_local(-hallway_direction * 54.0)
	if threshold.collide(entry_transform, hitbox.shape, hitbox.global_transform):
		entered.emit(body)


func _make_area(size: Vector2, center: Vector2) -> Area2D:
	var area := Area2D.new()
	area.collision_layer = 0
	area.monitorable = false
	var shape := RectangleShape2D.new()
	shape.size = size
	var collision := CollisionShape2D.new()
	collision.position = center
	collision.shape = shape
	area.add_child(collision)
	add_child(area)
	return area


func _finish_animation() -> void:
	opened = sprite.frame != 0
