extends CanvasLayer

signal return_requested

const PAPER := Color("#f7f6f1")
const INK := Color("#141414")
const MUTED_PAPER := Color("#cccac2")

var in_room := false
var floor_title := ""
var last_second := -1
var windowed_mode := Window.MODE_WINDOWED

@onready var art: TextureRect = $HUD/Art
@onready var room_title: Label = $HUD/RoomTitle
@onready var timer: Label = $HUD/Time
@onready var message: Label = $HUD/Message
@onready var files: Button = $HUD/Files
@onready var inventory: Button = $HUD/Inventory
@onready var pause_button: Button = $HUD/Pause
@onready var return_button: Button = $HUD/Return
@onready var slots: GridContainer = $HUD/Slots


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
	for button: Button in [files, inventory, pause_button, return_button, $HUD/Hide, $HUD/Pray]:
		button.add_theme_stylebox_override("normal", paper_panel)
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", hover)
		button.add_theme_stylebox_override("disabled", paper_panel)
		button.add_theme_stylebox_override("focus", focus)
	for bar: ProgressBar in [$HUD/SanityBar, $HUD/HealthBar]:
		bar.add_theme_stylebox_override("fill", _hatched_fill())

	files.pressed.connect(_toggle_slots.bind(files))
	inventory.pressed.connect(_toggle_slots.bind(inventory))
	pause_button.pressed.connect(_toggle_pause)
	return_button.pressed.connect(return_requested.emit)
	show_hallway()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_F11 and event.pressed and not event.echo:
		var window := get_window()
		if window.mode == Window.MODE_FULLSCREEN:
			window.mode = windowed_mode
		else:
			windowed_mode = window.mode
			window.mode = Window.MODE_FULLSCREEN
		get_viewport().set_input_as_handled()


func set_floor_title(title: String) -> void:
	floor_title = title
	if not in_room:
		room_title.text = title


func update_time(seconds: int) -> void:
	if seconds != last_second:
		last_second = seconds
		timer.text = "TIME  %02d:%02d" % [floori(seconds / 60.0), seconds % 60]


func show_room(texture: Texture2D, title: String, description: String) -> void:
	in_room = true
	art.texture = texture
	art.show()
	room_title.text = title
	message.text = description
	message.visible = not description.is_empty()
	return_button.disabled = get_tree().paused
	return_button.tooltip_text = "Return to the hallway"


func show_hallway() -> void:
	in_room = false
	art.hide()
	message.hide()
	room_title.text = floor_title
	return_button.disabled = true
	return_button.tooltip_text = "Move with WASD or the arrow keys. Press E near a door."


func _toggle_slots(tab: Button) -> void:
	var other := inventory if tab == files else files
	other.set_pressed_no_signal(false)
	slots.visible = tab.button_pressed


func _toggle_pause() -> void:
	var paused := not get_tree().paused
	get_tree().paused = paused
	pause_button.text = "RESUME" if paused else "PAUSE"
	return_button.disabled = paused or not in_room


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
