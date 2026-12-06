extends Node2D

const ROOMS := {
	&"North": [preload("res://Assets/Backgrounds/LOVKER.jpg"), "LOCKERS", "The locker doors are shut."],
	&"East": [preload("res://Assets/Backgrounds/Class.jpg"), "CLASSROOM", "The desks are empty."],
	&"South": [preload("res://Assets/Backgrounds/lib.jpg"), "LIBRARY", "Rows of shelves disappear into the dark."],
	&"West": [preload("res://Assets/Backgrounds/teachroom.jpg"), "TEACHER'S ROOM", "The room is quiet."],
}

@onready var characters: Node2D = $Characters
@onready var player: CharacterBody2D = $Characters/CharacterBody2D
@onready var room_view = $RoomView


func _ready() -> void:
	for exit: Area2D in $LockerFloor/Exits.get_children():
		exit.body_entered.connect(_on_exit_entered.bind(exit.name))
	room_view.return_requested.connect(_return_to_floor)


func _on_exit_entered(body: Node2D, exit_name: StringName) -> void:
	if body == player:
		_open_room.call_deferred(exit_name)


func _open_room(exit_name: StringName) -> void:
	if room_view.visible:
		return

	var room: Array = ROOMS[exit_name]
	_set_character_movement(false)
	room_view.show_room(room[0], room[1], room[2])


func _return_to_floor() -> void:
	# Bring the player back inside the floor so the same line can be entered again.
	player.position = player.position.clamp(Vector2(220, 145), Vector2(1060, 505))
	room_view.hide()
	_set_character_movement(true)


func _set_character_movement(enabled: bool) -> void:
	for character: Node in characters.get_children():
		character.set_physics_process(enabled)
