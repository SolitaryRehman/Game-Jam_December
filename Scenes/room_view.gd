extends CanvasLayer

signal return_requested

const PAPER := Color("#f1eee5")
const INK := Color("#141313")
const MUTED_PAPER := Color("#cac5b7")

@onready var art: TextureRect = $HUD/Art
@onready var room_title: Label = $HUD/RoomTitle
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
	var focus := _rough_box(Color("#8c2729"), Color.TRANSPARENT)
	for panel: Panel in [$HUD/Storage, $HUD/Character, $HUD/TitlePlate]:
		panel.add_theme_stylebox_override("panel", paper_panel)
	for panel: Panel in [$HUD/ArtFrame, $HUD/MessageFrame]:
		panel.add_theme_stylebox_override("panel", frame)
	for panel: Panel in [$HUD/StorageOutline, $HUD/CharacterOutline]:
		panel.add_theme_stylebox_override("panel", ink_frame)
	for slot: Panel in slots.get_children():
		slot.add_theme_stylebox_override("panel", ink_frame)
	for button: Button in [files, inventory, pause_button, return_button]:
		button.add_theme_stylebox_override("normal", paper_panel)
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", hover)
		button.add_theme_stylebox_override("disabled", hover)
		button.add_theme_stylebox_override("focus", focus)

	files.pressed.connect(_toggle_slots.bind(files))
	inventory.pressed.connect(_toggle_slots.bind(inventory))
	pause_button.pressed.connect(_toggle_pause)
	return_button.pressed.connect(return_requested.emit)


func show_room(texture: Texture2D, title: String, description: String) -> void:
	art.texture = texture
	room_title.text = title
	message.text = description
	files.set_pressed_no_signal(false)
	inventory.set_pressed_no_signal(false)
	slots.hide()
	show()


func _toggle_slots(tab: Button) -> void:
	var other := inventory if tab == files else files
	other.set_pressed_no_signal(false)
	slots.visible = tab.button_pressed


func _toggle_pause() -> void:
	var paused := not get_tree().paused
	get_tree().paused = paused
	pause_button.text = "RESUME" if paused else "PAUSE"
	return_button.disabled = paused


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
