extends Node

const GAME_SCENE := preload("res://Scenes/game.tscn")
const Game := preload("res://Scenes/game.gd")
const Menu := preload("res://Scenes/menu.gd")

@onready var menu: Menu = $Menu
var game: Game


func _ready() -> void:
	menu.restore_display_settings()
	menu.resume_requested.connect(_resume_game)
	menu.new_game_requested.connect(_new_game)
	menu.open(false)


func _new_game() -> void:
	if is_instance_valid(game):
		remove_child(game)
		game.queue_free()
	game = GAME_SCENE.instantiate()
	add_child(game)
	game.room_view.main_menu_requested.connect(_show_main_menu)
	_resume_game()
	game.story.begin()


func _resume_game() -> void:
	if not is_instance_valid(game):
		return
	menu.hide()
	game.show()
	game.room_view.show()
	game.room_view.resume_game()


func _show_main_menu() -> void:
	game.hide()
	game.room_view.hide()
	menu.open()
