extends Node2D

@onready var characters: Node2D = $Characters
@onready var player: CharacterBody2D = $Characters/CharacterBody2D
@onready var konna = $Characters/Konna
@onready var camera: Camera2D = $Characters/CharacterBody2D/HallwayCamera
@onready var school = $School
@onready var room_view = $RoomView
@onready var floor_name: Label = $HallwayHUD/FloorName

var room_landing: Vector2


func _ready() -> void:
	konna.school = school
	player.set_collision_mask_value(school.DOOR_COLLISION_LAYER, true)
	school.portal_entered.connect(_on_portal_entered)
	room_view.return_requested.connect(_return_to_floor)
	_update_floor_label()
	camera.reset_smoothing()


func _unhandled_key_input(event: InputEvent) -> void:
	if not room_view.visible and event.is_action_pressed(&"interact"):
		school.open_nearby_door(player)


func _on_portal_entered(body: Node2D, portal: Dictionary, source_floor: int) -> void:
	if body == player:
		_activate_portal.call_deferred(portal, source_floor)


func _activate_portal(portal: Dictionary, source_floor: int) -> void:
	if room_view.visible or source_floor != school.current_floor:
		return

	if portal.has("floor"):
		# Rebuilt floor triggers can report an old overlap just after a teleport.
		var stair_bounds: Rect2 = portal["bounds"]
		if school.to_local(player.global_position).y > stair_bounds.end.y + 40.0:
			return
		var landing: Vector2 = portal["landing"]
		_place_player(landing)
		konna.global_position = player.global_position + Vector2(0, 190)
		konna.velocity = Vector2.ZERO
		konna.reset_physics_interpolation()
		school.show_floor(portal["floor"])
		_update_floor_label()
		return

	room_landing = portal["landing"]
	_set_character_movement(false)
	room_view.show_room(load(portal["image"]) as Texture2D, portal["title"], "")


func _return_to_floor() -> void:
	_place_player(room_landing)
	room_view.hide()
	_set_character_movement(true)


func _place_player(landing: Vector2) -> void:
	player.global_position = school.to_global(landing)
	player.velocity = Vector2.ZERO
	player.force_update_transform()
	player.reset_physics_interpolation()
	camera.reset_smoothing()


func _set_character_movement(enabled: bool) -> void:
	for character: Node in characters.get_children():
		character.set_physics_process(enabled)


func _update_floor_label() -> void:
	floor_name.text = school.FLOOR_NAMES[school.current_floor]
