extends Control

signal resume_requested
signal new_game_requested
signal main_menu_requested

const DISPLAY_SETTINGS := "user://display.cfg"
const EMBEDDED_HINT := "Godot controls the embedded window. Choose Stretch to Fit in Game Window Options. For fullscreen, turn off Embed Game on Next Play and restart the game."
const ART_BUTTONS := [
	Rect2(828, 68, 288, 50),
	Rect2(858, 194, 215, 53),
	Rect2(828, 310, 217, 51),
	Rect2(953, 406, 155, 45),
	Rect2(839, 500, 212, 43),
]

@export var pause_menu := false
@export var menu_art: Texture2D

@onready var title: Label = $Center/Panel/Content/Title
@onready var options: Control = $Center/Panel/Content/Options
@onready var settings: VBoxContainer = $Center/Panel/Content/Settings
@onready var controls: VBoxContainer = $Center/Panel/Content/Controls
@onready var back: Button = $Center/Panel/Content/Back
@onready var primary: Button = $Center/Panel/Content/Options/Primary
@onready var new_game: Button = $Center/Panel/Content/Options/NewGame
@onready var fullscreen: CheckButton = $Center/Panel/Content/Settings/Fullscreen


func _ready() -> void:
	primary.text = "Resume" if pause_menu else "Continue"
	new_game.visible = not pause_menu
	var quit_button: Button = $Center/Panel/Content/Options/Quit
	quit_button.text = "Quit to Main Menu" if pause_menu else "Quit Game"
	if not pause_menu:
		$Shade.color = Color("#101011")

	primary.pressed.connect(resume_requested.emit)
	new_game.pressed.connect(new_game_requested.emit)
	$Center/Panel/Content/Options/Settings.pressed.connect(_show_page.bind(settings, "Settings"))
	$Center/Panel/Content/Options/Controls.pressed.connect(_show_page.bind(controls, "Controls"))
	back.pressed.connect(show_options)
	quit_button.pressed.connect(_quit)
	fullscreen.toggled.connect(_set_fullscreen)
	fullscreen.tooltip_text = EMBEDDED_HINT if OS.has_feature("embedded") else ""
	if menu_art:
		_place_buttons_on_art()


func _place_buttons_on_art() -> void:
	var illustration: AspectRatioContainer = $Illustration
	var artwork: TextureRect = $Illustration/Art
	var image_size := menu_art.get_size()
	illustration.ratio = image_size.aspect()
	artwork.texture = menu_art
	var painted_options: Control = $Illustration/Art/Options
	var buttons := options.get_children()
	var transparent := StyleBoxEmpty.new()
	var highlight := StyleBoxFlat.new()
	highlight.bg_color = Color(0.0, 0.0, 0.0, 0.1)
	for index in buttons.size():
		var button: Button = buttons[index]
		var rect: Rect2 = ART_BUTTONS[index]
		button.reparent(painted_options, false)
		button.custom_minimum_size = Vector2.ZERO
		button.set_anchor_and_offset(SIDE_RIGHT, rect.end.x / image_size.x, 0.0)
		button.set_anchor_and_offset(SIDE_BOTTOM, rect.end.y / image_size.y, 0.0)
		button.set_anchor_and_offset(SIDE_LEFT, rect.position.x / image_size.x, 0.0)
		button.set_anchor_and_offset(SIDE_TOP, rect.position.y / image_size.y, 0.0)
		button.add_theme_font_size_override("font_size", 24)
		button.add_theme_stylebox_override("normal", transparent)
		button.add_theme_stylebox_override("disabled", transparent)
		button.add_theme_stylebox_override("hover", highlight)
		button.add_theme_stylebox_override("pressed", highlight)
	options = painted_options
	illustration.show()


func _input(event: InputEvent) -> void:
	if pause_menu or not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F11:
		toggle_fullscreen()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_ESCAPE and not options.visible:
		show_options()
		get_viewport().set_input_as_handled()


func open(can_continue: bool = true) -> void:
	primary.disabled = not can_continue
	show()
	show_options()


func show_options() -> void:
	title.text = "Paused" if pause_menu else "December Game Jam"
	$Center.visible = menu_art == null
	settings.hide()
	controls.hide()
	back.hide()
	options.show()
	if primary.disabled:
		new_game.grab_focus()
	else:
		primary.grab_focus()


func go_back() -> void:
	if options.visible:
		resume_requested.emit()
	else:
		show_options()


func toggle_fullscreen() -> void:
	_set_fullscreen(not _fullscreen_enabled())


func restore_display_settings() -> void:
	var config := ConfigFile.new()
	if config.load(DISPLAY_SETTINGS) == OK:
		var enabled := bool(config.get_value("display", "fullscreen", false))
		get_window().set_meta(&"fullscreen_preference", enabled)
		_apply_fullscreen(enabled)


func _show_page(page: VBoxContainer, page_title: String) -> void:
	title.text = page_title
	$Center.show()
	options.hide()
	settings.visible = page == settings
	controls.visible = page == controls
	back.show()
	fullscreen.set_pressed_no_signal(_fullscreen_enabled())
	if settings.visible:
		fullscreen.grab_focus()
	else:
		back.grab_focus()


func _set_fullscreen(enabled: bool) -> void:
	get_window().set_meta(&"fullscreen_preference", enabled)
	_apply_fullscreen(enabled)
	fullscreen.set_pressed_no_signal(enabled)
	var config := ConfigFile.new()
	config.load(DISPLAY_SETTINGS)
	config.set_value("display", "fullscreen", enabled)
	var result := config.save(DISPLAY_SETTINGS)
	if result != OK:
		push_warning("Could not save fullscreen preference: " + error_string(result))


func _fullscreen_enabled() -> bool:
	var window := get_window()
	if OS.has_feature("embedded"):
		return window.get_meta(&"fullscreen_preference", false)
	return window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN


func _apply_fullscreen(enabled: bool) -> void:
	if OS.has_feature("embedded"):
		return
	var window := get_window()
	var currently_fullscreen := _fullscreen_enabled()
	if enabled and not currently_fullscreen:
		window.set_meta(&"windowed_mode", window.mode)
		window.mode = Window.MODE_FULLSCREEN
	elif not enabled and currently_fullscreen:
		window.mode = window.get_meta(&"windowed_mode", Window.MODE_WINDOWED)


func _quit() -> void:
	if pause_menu:
		main_menu_requested.emit()
	else:
		get_tree().quit()
