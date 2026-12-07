extends Control

signal resume_requested
signal new_game_requested
signal main_menu_requested

@export var pause_menu := false

@onready var title: Label = $Center/Panel/Content/Title
@onready var options: VBoxContainer = $Center/Panel/Content/Options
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
	_set_fullscreen(get_window().mode != Window.MODE_FULLSCREEN)


func _show_page(page: VBoxContainer, page_title: String) -> void:
	title.text = page_title
	options.hide()
	settings.visible = page == settings
	controls.visible = page == controls
	back.show()
	fullscreen.set_pressed_no_signal(get_window().mode == Window.MODE_FULLSCREEN)
	if settings.visible:
		fullscreen.grab_focus()
	else:
		back.grab_focus()


func _set_fullscreen(enabled: bool) -> void:
	var window := get_window()
	if enabled and window.mode != Window.MODE_FULLSCREEN:
		window.set_meta(&"windowed_mode", window.mode)
		window.mode = Window.MODE_FULLSCREEN
	elif not enabled and window.mode == Window.MODE_FULLSCREEN:
		window.mode = window.get_meta(&"windowed_mode", Window.MODE_WINDOWED)
	fullscreen.set_pressed_no_signal(enabled)


func _quit() -> void:
	if pause_menu:
		main_menu_requested.emit()
	else:
		get_tree().quit()
