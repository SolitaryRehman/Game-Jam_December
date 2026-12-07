extends CharacterBody2D

signal entered(body: Node2D)

const ART_SCALE := 2.05
const HORIZONTAL_FRAME_LIFT: Array[float] = [0.0, -4.0, -6.0, -8.0]
const VERTICAL_OPEN_PANEL_FOOT := Vector2(0, 55)
const LINTEL_SHADER := preload("res://Scenes/door_lintel.gdshader")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var vertical_shape: CollisionShape2D = $CollisionShape2D
@onready var horizontal_shape: CollisionShape2D = $CollisionShape2D2
@onready var blocker: CollisionShape2D = $CollisionShape2D3

var approach: Area2D
var threshold: Area2D
var vertical: bool
var opened := false


func configure(inward: Vector2) -> void:
	vertical = inward.x != 0.0
	var detector := vertical_shape if vertical else horizontal_shape
	sprite.animation = &"vertical opening" if vertical else &"horizontal opening"
	sprite.frame = 0
	sprite.flip_h = inward == Vector2.LEFT
	sprite.scale = Vector2.ONE * ART_SCALE
	sprite.position = -inward * (36.0 if vertical else 93.0 if inward == Vector2.DOWN else 29.0)
	sprite.frame_changed.connect(_on_frame_changed)
	sprite.animation_finished.connect(_finish_opening)

	var size: Vector2 = detector.shape.size
	var detector_offset := detector.position * ART_SCALE
	if sprite.flip_h:
		detector_offset.x *= -1.0
	var approach_inset := 12.0 if vertical else 27.0
	approach = _make_area(size * ART_SCALE, detector_offset + inward * approach_inset)

	var closed_shape := blocker.shape.duplicate() as RectangleShape2D
	closed_shape.size *= ART_SCALE
	blocker.shape = closed_shape
	blocker.rotation = inward.angle() - PI / 2.0
	# Seat the blocker at the doorway, with the entry sensor on the room side.
	if vertical:
		blocker.position = -inward * 44.0
	else:
		blocker.position = sprite.position + blocker.position * ART_SCALE
	var threshold_size := Vector2(8, closed_shape.size.x) if vertical else Vector2(closed_shape.size.x, 8)
	threshold = _make_area(threshold_size, -inward * 54.0)
	threshold.body_entered.connect(_cross_threshold)


func clip_behind_lintel(world_y: float) -> void:
	var lintel_clip := ShaderMaterial.new()
	lintel_clip.shader = LINTEL_SHADER
	lintel_clip.set_shader_parameter("lintel_y", world_y)
	sprite.material = lintel_clip


func _on_frame_changed() -> void:
	var vertical_open := vertical and sprite.frame == sprite.sprite_frames.get_frame_count(sprite.animation) - 1
	if vertical_open:
		# The open panel sits across the wall at the bottom of the sprite, clear of the threshold.
		blocker.set_deferred("rotation", 0.0)
		blocker.set_deferred("position", sprite.position + VERTICAL_OPEN_PANEL_FOOT)
	blocker.set_deferred("disabled", sprite.frame != 0 and not vertical_open)
	if not vertical:
		# The painted panel grows downward across the frames, so pin its bottom to the sill.
		sprite.offset.y = HORIZONTAL_FRAME_LIFT[mini(sprite.frame, HORIZONTAL_FRAME_LIFT.size() - 1)]


func can_open(body: Node2D) -> bool:
	return not opened and not sprite.is_playing() and approach.overlaps_body(body)


func open() -> void:
	sprite.play()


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


func _finish_opening() -> void:
	opened = true
	for body in threshold.get_overlapping_bodies():
		_cross_threshold(body)


func _cross_threshold(body: Node2D) -> void:
	if opened:
		entered.emit(body)
