extends Node2D

const DOOR_EXIT_SPEED := 235.0
const DOOR_EXIT_SECONDS := 0.55
const HallwayCamera := preload("res://Scenes/hallway_camera.gd")
const Checkpoint := preload("res://Scenes/checkpoint.gd")
const SchoolLayout := preload("res://Scenes/school.gd")
const RUNNING := preload("res://Assets/sounds/running sound.mp3")
const LADDER_WALK := preload("res://Assets/sounds/walking sound.mp3")
const FIRST_CHASE := preload("res://Assets/sounds/horror chase scene 1.mp3")
const SLASH_SOUND := preload("res://Assets/sounds/slash sound.mp3")
const DAMAGE_SOUND := preload("res://Assets/sounds/take damage.mp3")

@onready var characters: Node2D = $Playfield/Hallway/Characters
@onready var player: CharacterBody2D = $Playfield/Hallway/Characters/CharacterBody2D
@onready var player_hitbox: CollisionShape2D = player.get_node("CollisionShape2D")
@onready var konna: CharacterBody2D = characters.get_node("Konna")
@onready var camera: HallwayCamera = player.get_node("HallwayCamera")
@onready var school = $Playfield/Hallway/School
@onready var room_view = $RoomView
@onready var story = $RoomView/OpeningStory

var room_landing: Vector2
var room_door: CharacterBody2D
var exiting_room := false
var depth_sprites: Array[Node2D] = []
var frame_bottoms: Dictionary[Texture2D, float] = {}
var elapsed_time := 0.0
var running_audio: AudioStreamPlayer
var ladder_audio: AudioStreamPlayer
var first_chase_audio := AudioStreamPlayer.new()
var minigame_audio := AudioStreamPlayer.new()
var slash_audio := AudioStreamPlayer.new()
var damage_audio := AudioStreamPlayer.new()


func _ready() -> void:
	running_audio = _footstep_track(RUNNING)
	ladder_audio = _footstep_track(LADDER_WALK)
	first_chase_audio.stream = FIRST_CHASE
	first_chase_audio.bus = &"Music"
	for effect in [minigame_audio, slash_audio, damage_audio]:
		effect.bus = &"SFX"
	add_child(first_chase_audio)
	add_child(minigame_audio)
	slash_audio.stream = SLASH_SOUND
	damage_audio.stream = DAMAGE_SOUND
	add_child(slash_audio)
	add_child(damage_audio)
	konna.school = school
	story.prepare(self)
	camera.school = school
	player.set_collision_mask_value(school.DOOR_COLLISION_LAYER, true)
	school.portal_entered.connect(_on_portal_entered)
	room_view.return_requested.connect(_return_to_floor)
	_update_floor_label()
	camera.snap_to_player()


func _footstep_track(source: AudioStreamMP3) -> AudioStreamPlayer:
	var track := AudioStreamPlayer.new()
	track.bus = &"SFX"
	var loop := source.duplicate() as AudioStreamMP3
	loop.loop = true
	track.stream = loop
	add_child(track)
	return track


func _update_footstep(track: AudioStreamPlayer, moving: bool) -> void:
	if moving:
		if track.stream_paused:
			track.stream_paused = false
		elif not track.playing:
			track.play()
	elif track.playing:
		track.stream_paused = true


func play_minigame_sound(sound: AudioStreamMP3) -> void:
	minigame_audio.stream = sound
	minigame_audio.play()


func save_checkpoint(point: Checkpoint.Point) -> void:
	var data: Dictionary = story.checkpoint_data()
	data["point"] = point
	data["elapsed_time"] = elapsed_time
	var result := Checkpoint.write(data)
	if result == OK:
		room_view.show_save_feedback()
	else:
		push_warning("Could not save checkpoint: " + error_string(result))
		story._notice("Checkpoint could not be saved.")


func restore_checkpoint(data: Dictionary) -> void:
	story.restore_checkpoint(data)
	elapsed_time = float(data.get("elapsed_time", 0.0))
	room_view.update_time(int(elapsed_time))
	if data["point"] == Checkpoint.Point.HALLWAY:
		_set_character_movement(true)
		return

	var destination: Array = Checkpoint.ROOMS[data["point"]]
	school.show_floor(destination[0])
	_update_floor_label()
	for portal: Dictionary in school.portals:
		if portal["title"] != destination[1]:
			continue
		room_landing = portal["landing"]
		room_door = portal.get("door") as CharacterBody2D
		if is_instance_valid(room_door):
			room_door.restore_open_pose()
		_place_player(room_landing)
		_set_character_movement(false)
		_show_room(portal)
		room_view._refresh_return()
		return


func _unhandled_key_input(event: InputEvent) -> void:
	if not room_view.in_room and not room_view.transitioning and not story.cinematic and not exiting_room and event.is_action_pressed(&"interact"):
		if story.escape.hall_interact():
			get_viewport().set_input_as_handled()
			return
		var room: Dictionary = school.nearby_room(player)
		if not room.is_empty() and story.allow_door(room["title"]):
			room["door"].open()


func _physics_process(delta: float) -> void:
	if room_view.in_room or room_view.transitioning or story.cinematic or exiting_room:
		return
	var requested_velocity: Vector2 = player.get_move_velocity(delta)
	if not requested_velocity.is_zero_approx():
		for door: CharacterBody2D in school.doors:
			door.try_enter(player, player_hitbox, requested_velocity)


func _process(delta: float) -> void:
	var moving: bool = not story.cinematic and not room_view.transitioning and not room_view.in_room and player.is_physics_processing() and player.get_real_velocity().length_squared() > 1.0
	_update_footstep(running_audio, moving and not story.escape.carrying)
	_update_footstep(ladder_audio, moving and story.escape.carrying)
	if story.cinematic:
		return
	elapsed_time += delta
	room_view.update_time(int(elapsed_time))
	room_view.get_node("HUD/Objective").text = story.objective()
	if room_view.in_room:
		return
	story.escape._update_ladder()
	depth_sprites.sort_custom(_draws_before)
	for index in depth_sprites.size():
		depth_sprites[index].z_index = index + 1


func _draws_before(a: Node2D, b: Node2D) -> bool:
	var bottom_a := _draw_depth(a)
	var bottom_b := _draw_depth(b)
	if bottom_a == bottom_b:
		return a.get_instance_id() < b.get_instance_id()
	return bottom_a < bottom_b


func _draw_depth(sprite: Node2D) -> float:
	if sprite == story.escape.ladder:
		var vertical_offset := sprite.global_position.y - player.global_position.y
		return _sprite_bottom(player.sprite) + vertical_offset
	return _sprite_bottom(sprite as AnimatedSprite2D)


func _sprite_bottom(sprite: AnimatedSprite2D) -> float:
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if not frame_bottoms.has(texture):
		var image := texture.get_image()
		frame_bottoms[texture] = image.get_used_rect().end.y
	var center_offset := texture.get_height() * 0.5 if sprite.centered else 0.0
	return sprite.to_global(Vector2(0.0, sprite.offset.y + frame_bottoms[texture] - center_offset)).y


func _on_portal_entered(body: Node2D, portal: Dictionary, source_floor: int) -> void:
	if body == player and not (school.story_routes and portal["title"] == "ROOFTOP EDGE"):
		_activate_portal.call_deferred(portal, source_floor)


func _activate_portal(portal: Dictionary, source_floor: int) -> void:
	if room_view.in_room or room_view.transitioning or story.cinematic or exiting_room or source_floor != school.current_floor:
		return

	if portal.has("floor"):
		if not story.allow_stairs(portal["floor"]):
			return
		# Rebuilt floor triggers can report an old overlap just after a teleport.
		var stair_bounds: Rect2 = portal["bounds"]
		if school.to_local(player.global_position).y > stair_bounds.end.y + 40.0:
			return
		var landing: Vector2 = portal["landing"]
		school.show_floor(portal["floor"])
		_place_player(landing)
		story.escape.floor_changed()
		if not story.active:
			konna.global_position = player.global_position + Vector2(0, 190)
		konna.velocity = Vector2.ZERO
		konna.reset_physics_interpolation()
		_update_floor_label()
		return

	if school.story_routes and not story.escape.allow_portal(portal["title"]):
		return
	var followed: bool = (
		konna.visible and konna.is_physics_processing()
		and konna.global_position.distance_to(player.global_position) <= 485.0
		and konna.detects_target(false)
	)
	room_landing = portal["landing"]
	room_door = portal.get("door") as CharacterBody2D
	_set_character_movement(false)
	await room_view.transition_to(_show_room.bind(portal, followed))


func _show_room(portal: Dictionary, followed := false) -> void:
	room_view.show_room(load(portal["image"]) as Texture2D, portal["title"], "")
	story.room_entered(portal["title"], followed)


func _return_to_floor() -> void:
	if not room_view.in_room or room_view.transitioning or not story.allow_room_exit():
		return
	var ambush: bool = story.ambush_pending()
	await room_view.transition_to(_reveal_hallway)
	if not is_instance_valid(room_door):
		if ambush:
			await story.play_ambush()
		else:
			_set_character_movement(true)
		return

	exiting_room = true
	player.add_collision_exception_with(konna)
	player.doorway_velocity = room_door.hallway_direction * DOOR_EXIT_SPEED
	player.set_physics_process(true)

	var walk_seconds := DOOR_EXIT_SECONDS
	if ambush:
		var hallway_center: Vector2 = school.to_global(Vector2(SchoolLayout.WING_MIDPOINT, 0.0))
		walk_seconds = maxf(0.0, hallway_center.x - player.global_position.x) / DOOR_EXIT_SPEED
	await get_tree().create_timer(walk_seconds, false, true).timeout
	player.doorway_velocity = Vector2.ZERO
	player.remove_collision_exception_with(konna)
	room_door.close()
	room_door = null
	if ambush:
		player.sprite.stop()
		_set_character_movement(false)
		await story.play_ambush()
	konna.set_physics_process(story.konna_moves())
	exiting_room = false


func _reveal_hallway() -> void:
	story.room_left()
	var landing := room_landing
	if is_instance_valid(room_door):
		var hitbox_offset := player_hitbox.global_position - player.global_position
		landing = school.to_local(room_door.exit_position() - hitbox_offset)
	_place_player(landing)
	room_view.show_hallway()


func _place_player(landing: Vector2) -> void:
	player.global_position = school.to_global(landing)
	player.velocity = Vector2.ZERO
	player.force_update_transform()
	player.reset_physics_interpolation()
	camera.snap_to_player()


func _set_character_movement(enabled: bool) -> void:
	player.set_physics_process(enabled)
	konna.set_physics_process(enabled and story.konna_moves())


func _update_floor_label() -> void:
	room_view.set_floor_title(school.FLOOR_NAMES[school.current_floor])
	depth_sprites.assign([player.sprite, konna.sprite, story.escape.ladder])
	for door: CharacterBody2D in school.doors:
		depth_sprites.append(door.sprite)
	for sprite in depth_sprites:
		sprite.z_as_relative = false
