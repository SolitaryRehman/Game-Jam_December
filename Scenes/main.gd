extends Node

const GAME_SCENE := preload("res://Scenes/game.tscn")
const Game := preload("res://Scenes/game.gd")
const Menu := preload("res://Scenes/menu.gd")
const Checkpoint := preload("res://Scenes/checkpoint.gd")
const WIND := preload("res://Assets/sounds/wind sound.mp3")
const LURKER := preload("res://Assets/sounds/lurker music.mp3")
const LURKER_RANGE := 1050.0

@onready var menu: Menu = $Menu
var game: Game
var wind: AudioStreamPlayer
var lurker: AudioStreamPlayer
var wind_gain := 1.0
var lurker_gain := 0.0


func _ready() -> void:
	wind = _loop(WIND, 0.0)
	lurker = _loop(LURKER, -80.0)
	menu.restore_display_settings()
	menu.resume_requested.connect(_continue_game)
	menu.new_game_requested.connect(_new_game)
	menu.open(not Checkpoint.read().is_empty())


func _loop(source: AudioStreamMP3, initial_volume: float) -> AudioStreamPlayer:
	var track := AudioStreamPlayer.new()
	var stream := source.duplicate() as AudioStreamMP3
	stream.loop = true
	track.stream = stream
	track.volume_db = initial_volume
	add_child(track)
	track.play()
	return track


func _process(delta: float) -> void:
	var first_chase_playing := is_instance_valid(game) and game.first_chase_audio.playing
	wind.stream_paused = first_chase_playing
	lurker.stream_paused = first_chase_playing
	if first_chase_playing:
		return
	var proximity := 0.0
	if is_instance_valid(game) and game.story.breathing_encounter_active():
		proximity = 1.0
	elif is_instance_valid(game) and game.story.active and game.konna.visible and not game.room_view.in_room and not game.story.cinematic:
		var distance := game.player.global_position.distance_to(game.konna.global_position)
		proximity = clampf(1.0 - distance / LURKER_RANGE, 0.0, 1.0)
	wind_gain = move_toward(wind_gain, 0.0 if proximity > 0.0 else 1.0, delta * 3.5)
	lurker_gain = move_toward(lurker_gain, proximity, delta * 3.5)
	wind.volume_db = linear_to_db(maxf(wind_gain * 0.65, 0.0001))
	lurker.volume_db = linear_to_db(maxf(lurker_gain * 0.8, 0.0001))


func _new_game() -> void:
	_create_game()
	game.story.begin()


func _continue_game() -> void:
	var data := Checkpoint.read()
	if data.is_empty():
		menu.open(false)
		return
	_create_game()
	game.restore_checkpoint(data)


func _create_game() -> void:
	game = GAME_SCENE.instantiate()
	add_child(game)
	game.room_view.main_menu_requested.connect(_show_main_menu)
	menu.hide()
	game.room_view.resume_game()


func _show_main_menu() -> void:
	game.hide()
	game.room_view.hide()
	game.queue_free()
	game = null
	get_tree().paused = false
	menu.open(not Checkpoint.read().is_empty())
