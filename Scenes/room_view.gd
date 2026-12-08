extends CanvasLayer

signal return_requested
signal main_menu_requested
signal retry_checkpoint_requested

const PAPER := Color("#f7f6f1")
const INK := Color("#141414")
const MUTED_PAPER := Color("#cccac2")
const FADE_SECONDS := 0.33
const FADE_BLACK_HOLD := 0.04
const Menu := preload("res://Scenes/menu.gd")

var in_room := false
var transitioning: bool:
	get:
		return fade_overlay.visible
var floor_title := ""
var last_second := -1
var save_tween: Tween

@onready var art: TextureRect = $HUD/Art
@onready var room_title: Label = $HUD/RoomTitle
@onready var timer: Label = $HUD/Time
@onready var message: Label = $HUD/Message
@onready var pause_button: Button = $HUD/Pause
@onready var return_button: Button = $HUD/Return
@onready var slots: GridContainer = $HUD/Slots
@onready var save_feedback: Label = $HUD/SaveFeedback
@onready var fade_overlay: ColorRect = $RoomFade
@onready var pause_menu: Menu = $PauseMenu


func _ready() -> void:
	var paper_panel := _rough_box(PAPER, PAPER)
	var frame := _rough_box(PAPER, Color.TRANSPARENT)
	var ink_frame := _rough_box(INK, Color.TRANSPARENT)
	var hover := _rough_box(PAPER, MUTED_PAPER)
	var focus := _rough_box(INK, Color.TRANSPARENT)
	for panel: Panel in [$HUD/Storage, $HUD/Character, $HUD/TitlePlate]:
		panel.add_theme_stylebox_override("panel", paper_panel)
	$HUD/ArtFrame.add_theme_stylebox_override("panel", frame)
	for panel: Panel in [$HUD/StorageOutline, $HUD/CharacterOutline]:
		panel.add_theme_stylebox_override("panel", ink_frame)
	for slot: Panel in slots.get_children():
		slot.add_theme_stylebox_override("panel", ink_frame)
	for button: Button in [pause_button, return_button]:
		button.add_theme_stylebox_override("normal", paper_panel)
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", hover)
		button.add_theme_stylebox_override("disabled", paper_panel)
		button.add_theme_stylebox_override("focus", focus)
	for bar: ProgressBar in [$HUD/SanityBar, $HUD/HealthBar]:
		bar.add_theme_stylebox_override("fill", _hatched_fill())

	$HUD/Objective.add_theme_stylebox_override("normal", paper_panel)
	pause_button.pressed.connect(_pause_game)
	pause_menu.resume_requested.connect(resume_game)
	pause_menu.main_menu_requested.connect(_quit_to_main_menu)
	return_button.pressed.connect(return_requested.emit)
	show_hallway()


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		if pause_menu.visible:
			pause_menu.go_back()
		else:
			_pause_game()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_F11:
		pause_menu.toggle_fullscreen()
		get_viewport().set_input_as_handled()


func set_floor_title(title: String) -> void:
	floor_title = title
	if not in_room:
		room_title.text = title


func update_time(seconds: int) -> void:
	if seconds != last_second:
		last_second = seconds
		timer.text = "TIME  %02d:%02d" % [floori(seconds / 60.0), seconds % 60]


func show_save_feedback() -> void:
	if save_tween:
		save_tween.kill()
	save_feedback.modulate.a = 1.0
	save_feedback.show()
	save_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	for _pulse in 4:
		save_tween.tween_interval(0.25)
		save_tween.tween_property(save_feedback, "modulate:a", 0.0, 0.0)
		save_tween.tween_interval(0.25)
		save_tween.tween_property(save_feedback, "modulate:a", 1.0, 0.0)
	save_tween.tween_callback(save_feedback.hide)


func show_room(texture: Texture2D, title: String, description: String) -> void:
	in_room = true
	art.texture = texture
	art.show()
	room_title.text = title
	message.text = description
	message.visible = not description.is_empty()
	return_button.show()
	return_button.disabled = get_tree().paused or transitioning
	return_button.tooltip_text = "Return to the hallway"


func show_hallway() -> void:
	in_room = false
	art.hide()
	message.hide()
	room_title.text = floor_title
	return_button.hide()
	return_button.disabled = true
	return_button.tooltip_text = "Move with WASD or the arrow keys. Press E near a door."


func transition_to(show_destination: Callable) -> void:
	fade_overlay.show()
	return_button.disabled = true
	var fade := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	fade.tween_property(fade_overlay, "modulate:a", 1.0, FADE_SECONDS)
	fade.tween_callback(show_destination)
	fade.tween_interval(FADE_BLACK_HOLD)
	fade.tween_property(fade_overlay, "modulate:a", 0.0, FADE_SECONDS)
	await fade.finished
	fade_overlay.hide()
	_refresh_return()


func _pause_game() -> void:
	get_tree().paused = true
	for button in [pause_button, return_button]:
		button.disabled = true
	pause_menu.open()


func resume_game() -> void:
	pause_menu.hide()
	get_tree().paused = false
	pause_button.disabled = false
	_refresh_return()


func _refresh_return() -> void:
	return_button.disabled = not in_room or transitioning or $OpeningStory.blocks_room_exit()


func _quit_to_main_menu() -> void:
	pause_menu.hide()
	if main_menu_requested.has_connections():
		main_menu_requested.emit()
	else:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://Scenes/main.tscn")


func _hatched_fill() -> StyleBoxTexture:
	var pixels := Image.create_empty(12, 12, false, Image.FORMAT_RGBA8)
	for y in 12:
		for x in 12:
			pixels.set_pixel(x, y, INK if (x + y * 2) % 6 < 3 else PAPER)
	var style := StyleBoxTexture.new()
	style.texture = ImageTexture.create_from_image(pixels)
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return style


func _rough_box(edge: Color, fill: Color) -> StyleBoxTexture:
	var pixels := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	pixels.fill(fill)
	for y in 32:
		for x in 32:
			var depth := mini(mini(x, 31 - x), mini(y, 31 - y))
			var grain := (x * 19 + y * 31 + x * y * 7) % 17
			if depth == 0:
				pixels.set_pixel(x, y, edge if grain < 7 else Color.TRANSPARENT)
			elif depth == 1:
				pixels.set_pixel(x, y, edge if grain < 14 else Color.TRANSPARENT)
			elif depth == 2 and grain < 12:
				pixels.set_pixel(x, y, edge)

	var style := StyleBoxTexture.new()
	style.texture = ImageTexture.create_from_image(pixels)
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, 3.0)
	return style
