extends Control

enum Stage {
	FREE_PLAY, OUTSIDE, LOCKERS, FIND_OFFICE, FIND_KEY, KEY_TAKEN, AMBUSH,
	FIND_LIBRARY, FIND_BEADS, READY_TO_PRAY, PRAYING, NEED_HIDE, WAITING,
	HIDING, EYE_STILL, SAFE_TO_LEAVE, COMPLETE,
}

const OUTSIDE := preload("res://Assets/Backgrounds/outside.jpg")
const LOCKERS := preload("res://Assets/Backgrounds/LOVKER.jpg")
const KONNA := preload("res://Assets/Konna/konna 1 head.png")
const NORMAL := preload("res://Assets/Player/normal.png")
const INJURED := preload("res://Assets/Player/injured.png")
const PRAYING := preload("res://Assets/Player/praying.png")
const LIBRARY := preload("res://Assets/Backgrounds/lib.jpg")
const EMPTY_HIDE := preload("res://Assets/hiding/empty hiding.jpg")
const START_HIDE := preload("res://Assets/hiding/start hiding.jpg")
const FULL_HIDE := preload("res://Assets/hiding/full hiding.jpg")
const EYE := preload("res://Assets/hiding/eye for hiding.png")
const EscapeStory := preload("res://Scenes/escape_story.gd")
const Checkpoint := preload("res://Scenes/checkpoint.gd")

const ITEM_ART := {
	"KEY": preload("res://Assets/Items/key.png"),
	"BEADS": preload("res://Assets/Items/prayer beads.png"),
	"BANDAGE": preload("res://Assets/Items/bandages.png"),
	"PIN": preload("res://Assets/Items/hair pin.png"),
	"CUTTER": preload("res://Assets/Items/cutter.png"),
}

var item_icons: Dictionary = {}
var item_outlines: Dictionary = {}
var hotspot_item := ""

const ARROW_KEYS := [KEY_UP, KEY_RIGHT, KEY_DOWN, KEY_LEFT]
const TARGET := Vector2(486, 501)
const HIT_RADIUS := 35.0
const ARROW_SPEED := 355.0
const AMBUSH_DIALOGUE := "Do i look pretty to you?"
const AMBUSH_TEXT_SECONDS := 1.5
const EYE_CENTER := Vector2(487, 285)
const RED := Color("#ff333d")
const PRINCIPAL := "PRINCIPAL'S OFFICE"
const TEACHER := "TEACHER'S OFFICE"
const LIBRARY_NAME := "LIBRARY"

var game
var escape: EscapeStory
var stage := Stage.FREE_PLAY
var active: bool:
	get:
		return stage != Stage.FREE_PLAY
var cinematic: bool:
	get:
		return backdrop.visible
var current_room := ""
var has_key := false
var has_beads := false
var prayer_previous_stage: Stage
var prayer_previous_portrait: Texture2D
var inventory_buttons: Array[Button] = []
var arrow := -1
var arrow_x := 0.0
var arrow_delay := 0.0
var slash_progress := -1.0
var status_time := 0.0
var blink_time := 0.0
var jitter_time := 0.0

@onready var hud = get_parent()
@onready var backdrop := ColorRect.new()
@onready var picture := TextureRect.new()
@onready var dialogue := Label.new()
@onready var next := Button.new()
@onready var hotspot := Button.new()
@onready var status := Label.new()
@onready var warning := Label.new()
@onready var instructions := Label.new()
@onready var meter := ProgressBar.new()
@onready var eye := TextureRect.new()
@onready var marks := Node2D.new()
@onready var key_item := Button.new()
@onready var bead_item := Button.new()


func prepare(scene: Node2D) -> void:
	game = scene
	theme = hud.get_node("HUD").theme
	_place(backdrop, Rect2(0, 0, 1280, 720))
	backdrop.color = Color.BLACK
	_place(picture, Rect2(0, 0, 1280, 720))
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(marks)
	marks.draw.connect(_draw_marks)
	_place(dialogue, Rect2(645, 298, 520, 100))
	_label(dialogue, 29)
	dialogue.add_theme_stylebox_override("normal", _solid_box(Color("#131313"), Color.WHITE))
	_place(next, Rect2(1059, 628, 182, 54))
	_style_button(next)
	next.text = "NEXT"
	next.pressed.connect(_advance_intro)
	_place(hotspot, Rect2())
	hotspot.flat = true
	hotspot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hotspot.pressed.connect(_use_hotspot)
	hotspot.visibility_changed.connect(marks.queue_redraw)
	_place(status, Rect2(981, 643, 268, 48))
	_label(status, 14)
	status.add_theme_stylebox_override("normal", _solid_box(Color("#151515"), Color("#5c5c5c")))
	_place(warning, Rect2(23, 66, 927, 54))
	_label(warning, 26)
	warning.add_theme_color_override("font_color", RED)
	warning.text = "she is coming, HIDE"
	_place(instructions, Rect2(615, 72, 318, 82))
	_label(instructions, 16)
	instructions.add_theme_stylebox_override("normal", _solid_box(Color("#151515"), Color("#5c5c5c")))
	_place(meter, Rect2(306, 595, 360, 20))
	meter.show_percentage = false
	meter.step = 0.0
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.add_theme_stylebox_override("background", _solid_box(Color("#111111"), Color.WHITE))
	meter.add_theme_stylebox_override("fill", _solid_box(Color("#f3efe5"), Color.WHITE))
	_place(eye, Rect2(0, 0, 62, 60))
	eye.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var iris := AtlasTexture.new()
	iris.atlas = EYE
	iris.region = Rect2(EYE.get_image().get_used_rect())
	eye.texture = iris
	_prepare_item_art()
	_add_item(key_item, 0, "KEY", "Teacher's office key")
	_add_item(bead_item, 1, "BEADS", "Use prayer beads")
	bead_item.pressed.connect(_start_prayer)
	escape = EscapeStory.new()
	add_child(escape)
	escape.prepare(self)


func begin() -> void:
	stage = Stage.OUTSIDE
	game._set_character_movement(false)
	_hide_konna()
	_cinematic(OUTSIDE, Rect2(0, 0, 1280, 720))
	next.show()
	next.grab_focus()


func checkpoint_data() -> Dictionary:
	var data: Dictionary = escape.checkpoint_data()
	var inventory: Array = data["inventory"]
	if has_key:
		inventory.append("key")
	if has_beads:
		inventory.append("beads")
	data["health"] = health().value
	data["sanity"] = sanity().value
	return data


func restore_checkpoint(data: Dictionary) -> void:
	var point: int = data["point"]
	if point == Checkpoint.Point.HALLWAY:
		stage = Stage.FIND_OFFICE
	elif point == Checkpoint.Point.KEY:
		stage = Stage.KEY_TAKEN
	else:
		stage = Stage.COMPLETE
		escape.restore_checkpoint(data)
		_portrait(INJURED if point == Checkpoint.Point.LIBRARY else EscapeStory.SCARED)
	has_key = "key" in data["inventory"]
	has_beads = "beads" in data["inventory"]
	health().value = data["health"]
	sanity().value = data["sanity"]
	_hide_konna()
	_refresh_items()


func _hide_konna() -> void:
	game.konna.hide()
	game.konna.collision_layer = 0
	game.konna.add_collision_exception_with(game.player)


func allow_door(title: String) -> bool:
	if stage == Stage.COMPLETE:
		return escape.allow_door(title)
	if stage == Stage.FREE_PLAY:
		return true
	if title == TEACHER:
		if not has_key:
			if stage == Stage.FIND_OFFICE:
				stage = Stage.FIND_KEY
			_notice("The door is locked. You need a key.")
			return false
	if title == PRINCIPAL and stage in [Stage.FIND_KEY, Stage.KEY_TAKEN]:
		return true
	if title == LIBRARY_NAME and stage in [Stage.FIND_LIBRARY, Stage.READY_TO_PRAY, Stage.NEED_HIDE]:
		return true
	if stage in [Stage.READY_TO_PRAY, Stage.NEED_HIDE] and title != TEACHER:
		return true
	_notice("The room is not accessible yet.")
	return false


func allow_stairs(destination: int) -> bool:
	if destination < 2 and stage in [Stage.READY_TO_PRAY, Stage.NEED_HIDE]:
		return true
	if stage in [Stage.FREE_PLAY, Stage.COMPLETE] or (destination < 2 and stage < Stage.AMBUSH):
		return true
	_notice("Reach the library first." if stage == Stage.FIND_LIBRARY else "This route is not accessible yet.")
	return false


func objective() -> String:
	match stage:
		Stage.FIND_OFFICE: return "Check the teacher's office upstairs."
		Stage.FIND_KEY: return "Search for a key."
		Stage.KEY_TAKEN: return "Leave the principal's office."
		Stage.FIND_LIBRARY: return "Find somewhere safe."
		Stage.FIND_BEADS: return "Search the library."
		Stage.READY_TO_PRAY, Stage.PRAYING: return "Use the prayer beads from your inventory in a room."
		Stage.NEED_HIDE: return "Find somewhere to hide."
		Stage.WAITING, Stage.HIDING, Stage.EYE_STILL: return "Stay hidden."
		Stage.SAFE_TO_LEAVE: return "Leave the hiding spot."
		Stage.COMPLETE: return escape.objective()
	return "Explore the school."


func konna_moves() -> bool:
	return stage in [Stage.FREE_PLAY, Stage.FIND_LIBRARY] or escape.konna_moves()


func breathing_encounter_active() -> bool:
	return stage in [Stage.WAITING, Stage.HIDING, Stage.EYE_STILL]


func room_entered(title: String) -> void:
	current_room = title
	status.hide()
	if title == PRINCIPAL and stage == Stage.FIND_KEY:
		_show_hotspot(Rect2(754, 168, 58, 46), "Pick up the key", "KEY")
	elif title == LIBRARY_NAME and stage == Stage.FIND_LIBRARY:
		game.first_chase_audio.stop()
		stage = Stage.FIND_BEADS
		game.konna.hide()
		_show_hotspot(Rect2(808, 386, 69, 50), "Pick up the prayer beads", "BEADS")
	elif title == LIBRARY_NAME and stage == Stage.NEED_HIDE:
		_show_hiding_prompt()
	elif stage == Stage.COMPLETE:
		escape.room_entered(title)


func room_left() -> void:
	current_room = ""
	hotspot.hide()
	warning.hide()
	status.hide()
	if stage == Stage.COMPLETE:
		escape.room_left()


func blocks_room_exit() -> bool:
	return stage == Stage.PRAYING or (current_room == LIBRARY_NAME and stage in [Stage.FIND_BEADS, Stage.NEED_HIDE, Stage.WAITING, Stage.HIDING, Stage.EYE_STILL, Stage.SAFE_TO_LEAVE]) or escape.blocks_exit()


func allow_room_exit() -> bool:
	return not blocks_room_exit()


func ambush_pending() -> bool:
	return stage == Stage.KEY_TAKEN and current_room == PRINCIPAL


func play_ambush() -> void:
	stage = Stage.AMBUSH
	await hud.transition_to(_stage_ambush)
	await get_tree().create_timer(1.5 - hud.FADE_SECONDS - hud.FADE_BLACK_HOLD, false).timeout
	game.first_chase_audio.play()
	var reveal := create_tween()
	reveal.tween_property(picture, "modulate:a", 1.0, 2.0)
	await reveal.finished
	await get_tree().create_timer(1.5, false).timeout
	dialogue.show()
	var words := AMBUSH_DIALOGUE.split(" ")
	var text_reveal := create_tween()
	var character_count := 0
	for index in words.size():
		character_count += words[index].length()
		var delay := 0.0 if index == 0 else AMBUSH_TEXT_SECONDS / (words.size() - 1)
		text_reveal.tween_callback(dialogue.set_visible_characters.bind(character_count)).set_delay(delay)
		character_count += 1
	await text_reveal.finished
	await get_tree().create_timer(3.0, false).timeout
	picture.hide()
	dialogue.hide()
	slash_progress = 0.0
	var swipe := create_tween()
	swipe.tween_property(self, "slash_progress", 1.0, 0.36)
	await swipe.finished
	slash_progress = -1.0
	marks.queue_redraw()
	health().value = 35
	sanity().value = 24
	_portrait(INJURED)
	stage = Stage.FIND_LIBRARY
	game.konna.global_position = game.player.global_position + Vector2(26, -310)
	game.konna.reset_physics_interpolation()
	game.konna.show()
	await hud.transition_to(backdrop.hide)
	game._set_character_movement(true)
	_notice("Run to the library.")


func health() -> ProgressBar:
	return hud.get_node("HUD/HealthBar")


func sanity() -> ProgressBar:
	return hud.get_node("HUD/SanityBar")


func stress() -> float:
	return 1.0 - clampf(sanity().value / 100.0, 0.0, 1.0)


func _advance_intro() -> void:
	if stage == Stage.OUTSIDE:
		stage = Stage.LOCKERS
		picture.texture = LOCKERS
	elif stage == Stage.LOCKERS:
		stage = Stage.FIND_OFFICE
		next.hide()
		picture.hide()
		backdrop.hide()
		game._set_character_movement(true)
		game.save_checkpoint(Checkpoint.Point.HALLWAY)
	elif escape.step == EscapeStory.Step.ENDING:
		hud._quit_to_main_menu()


func _stage_ambush() -> void:
	_cinematic(KONNA, Rect2(108, 37, 465, 649))
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.modulate.a = 0.0
	dialogue.text = AMBUSH_DIALOGUE
	dialogue.visible_characters = 0
	dialogue.hide()


func _cinematic(texture: Texture2D, area: Rect2) -> void:
	backdrop.show()
	picture.texture = texture
	picture.position = area.position
	picture.size = area.size
	picture.show()


func _use_hotspot() -> void:
	if hud.transitioning:
		return
	hotspot.hide()
	match stage:
		Stage.FIND_KEY:
			has_key = true
			stage = Stage.KEY_TAKEN
			_open_inventory()
			_notice("Picked up the teacher's office key.")
			game.save_checkpoint(Checkpoint.Point.KEY)
		Stage.FIND_BEADS:
			has_beads = true
			stage = Stage.READY_TO_PRAY
			_open_inventory()
			_notice("Select the beads to pray.")
		Stage.NEED_HIDE:
			_start_hiding()
		Stage.SAFE_TO_LEAVE:
			_leave_hiding()
		Stage.COMPLETE:
			escape.take_pickup()
	hud._refresh_return()


func _start_prayer() -> void:
	if not has_beads or current_room.is_empty() or hud.transitioning or escape.blocks_exit() or stage not in [Stage.READY_TO_PRAY, Stage.COMPLETE]:
		if has_beads and current_room.is_empty():
			_notice("You can only pray in a room.")
		return
	prayer_previous_stage = stage
	prayer_previous_portrait = hud.get_node("HUD/Portrait").texture
	stage = Stage.PRAYING
	hud._refresh_return()
	status.hide()
	_portrait(PRAYING)
	meter.value = 20
	meter.show()
	instructions.text = "Press the matching arrow inside the circle."
	instructions.show()
	arrow = -1
	arrow_delay = 0.18


func _prayer_result(correct: bool) -> void:
	meter.value += lerpf(5.0, 3.5, stress()) if correct else -lerpf(7.0, 9.0, stress())
	arrow = -1
	arrow_delay = 0.17
	if meter.value < 100:
		return
	sanity().value += 55
	hud.get_node("HUD/Portrait").texture = prayer_previous_portrait
	meter.hide()
	instructions.hide()
	stage = Stage.NEED_HIDE if prayer_previous_stage == Stage.READY_TO_PRAY else prayer_previous_stage
	marks.queue_redraw()
	if stage == Stage.NEED_HIDE and current_room == LIBRARY_NAME:
		_show_hiding_prompt()
	hud._refresh_return()


func _start_hiding() -> void:
	if stage != Stage.NEED_HIDE:
		return
	stage = Stage.WAITING
	hotspot.hide()
	warning.hide()
	hud.art.texture = EMPTY_HIDE
	await get_tree().create_timer(1.0, false).timeout
	hud.art.texture = START_HIDE
	var resting_offset: Vector2 = hud.offset
	var shake := create_tween()
	shake.tween_property(hud, "offset", resting_offset + Vector2(5, -2), 0.035)
	shake.tween_property(hud, "offset", resting_offset + Vector2(-4, 2), 0.045)
	shake.tween_property(hud, "offset", resting_offset, 0.06)
	instructions.text = "Mash SPACE quickly to stay hidden."
	instructions.show()
	meter.value = 0
	meter.show()
	await get_tree().create_timer(1.0, false).timeout
	stage = Stage.HIDING
	eye.position = EYE_CENTER - eye.size * 0.5
	eye.show()


func _finish_hiding() -> void:
	stage = Stage.EYE_STILL
	eye.position = EYE_CENTER - eye.size * 0.5
	instructions.hide()
	await get_tree().create_timer(0.35, false).timeout
	eye.hide()
	hud.art.texture = FULL_HIDE
	await get_tree().create_timer(0.45, false).timeout
	hud.art.texture = EMPTY_HIDE
	meter.hide()
	stage = Stage.SAFE_TO_LEAVE
	_show_hotspot(Rect2(340, 448, 290, 62), "Leave the hiding spot")
	_style_button(hotspot)
	hotspot.flat = false
	hotspot.text = "LEAVE HIDING"


func _leave_hiding() -> void:
	stage = Stage.COMPLETE
	escape.begin()
	hud.art.texture = LIBRARY
	hud._refresh_return()
	_notice("She left. You can leave the library.")
	game.save_checkpoint(Checkpoint.Point.LIBRARY)


func _input(event: InputEvent) -> void:
	if not hud.visible or get_tree().paused or not event is InputEventKey or not event.pressed:
		return
	if stage == Stage.PRAYING and event.keycode in ARROW_KEYS:
		get_viewport().set_input_as_handled()
		if not event.echo and arrow >= 0:
			_prayer_result(event.keycode == ARROW_KEYS[arrow] and absf(arrow_x - TARGET.x) <= HIT_RADIUS)
	elif stage == Stage.HIDING and event.keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		if not event.echo:
			meter.value += lerpf(3.5, 2.5, stress())
			if meter.value >= 100:
				_finish_hiding()


func _process(delta: float) -> void:
	if status.visible:
		status_time -= delta
		if status_time <= 0.0:
			status.hide()
	if stage == Stage.PRAYING:
		if arrow >= 0:
			arrow_x -= ARROW_SPEED * lerpf(1.0, 1.18, stress()) * delta
			if arrow_x < TARGET.x - HIT_RADIUS:
				_prayer_result(false)
		else:
			arrow_delay -= delta
			if arrow_delay <= 0.0:
				arrow = randi_range(0, ARROW_KEYS.size() - 1)
				arrow_x = 810.0
	if stage == Stage.HIDING:
		meter.value -= lerpf(3.0, 5.5, stress()) * delta
		jitter_time += delta * 45.0
		var jitter := Vector2(sin(jitter_time * 2.6), cos(jitter_time * 1.7))
		eye.position = EYE_CENTER - eye.size * 0.5 + jitter * 17.0 * (1.0 - meter.value / 100.0)
	if hotspot.visible or stage in [Stage.PRAYING, Stage.AMBUSH]:
		blink_time += delta
		marks.queue_redraw()


func _draw_marks() -> void:
	var pulse := 0.35 + 0.65 * absf(sin(blink_time * 4.5))
	var white := Color(1, 1, 1, pulse)
	if hotspot.visible and hotspot.flat:
		var center := hotspot.get_rect().get_center()
		if item_icons.has(hotspot_item):
			var bounds := hotspot.get_rect().grow(-5.0)
			var icon: Texture2D = item_icons[hotspot_item]
			var image_size := icon.get_size()
			var fitted := image_size * minf(bounds.size.x / image_size.x, bounds.size.y / image_size.y)
			var area := Rect2(center - fitted * 0.5, fitted)
			for index in 8:
				var offset := Vector2.from_angle(index * TAU / 8.0) * 2.0
				marks.draw_texture_rect(item_outlines[hotspot_item], Rect2(area.position + offset, area.size), false, white)
			marks.draw_texture_rect(icon, area, false)
		elif stage == Stage.NEED_HIDE:
			marks.draw_rect(hotspot.get_rect(), white, false, 3.0)
		elif stage == Stage.COMPLETE:
			escape.draw_pickup(center, white)
	if stage == Stage.PRAYING:
		marks.draw_rect(Rect2(271, 446, 584, 107), Color(0, 0, 0, 0.84))
		marks.draw_arc(TARGET, HIT_RADIUS, 0, TAU, 48, Color("#e3d188"), 4.0, true)
		if arrow >= 0:
			var points := PackedVector2Array()
			for corner in [Vector2(0, -25), Vector2(20, -3), Vector2(8, -3), Vector2(8, 20), Vector2(-8, 20), Vector2(-8, -3), Vector2(-20, -3)]:
				points.append(Vector2(arrow_x, TARGET.y) + corner.rotated(arrow * PI / 2.0))
			marks.draw_colored_polygon(points, Color.WHITE)
	if slash_progress >= 0.0:
		var sweep := PackedVector2Array()
		var reach := minf(slash_progress * 1.75, 1.0)
		if reach > 0.0:
			for index in 24:
				var s := index / 23.0
				var t := reach * s
				sweep.append(Vector2(228 + 825 * t, 556 - 452 * t - 152 * sin(t * PI) - 16 * sin(s * PI)))
			for index in range(22, 0, -1):
				var s := index / 23.0
				var t := reach * s
				sweep.append(Vector2(228 + 825 * t, 556 - 452 * t - 152 * sin(t * PI) + 66 * sin(s * PI)))
			marks.draw_colored_polygon(sweep, Color(RED, 1.0 - smoothstep(0.62, 1.0, slash_progress)))


func _show_hotspot(rect: Rect2, tooltip: String, item := "") -> void:
	hotspot_item = item
	hotspot.position = rect.position
	hotspot.size = rect.size
	hotspot.tooltip_text = tooltip
	hotspot.flat = true
	hotspot.text = ""
	hotspot.show()


func _show_hiding_prompt() -> void:
	warning.show()
	_show_hotspot(Rect2(243, 150, 222, 218), "Hide behind the bookshelves")


func _open_inventory() -> void:
	_refresh_items()
	escape._refresh_items()


func _refresh_items() -> void:
	key_item.visible = has_key
	bead_item.visible = has_beads
	_pack_inventory.call_deferred()


func _pack_inventory() -> void:
	var index := 0
	for button in inventory_buttons:
		if not button.visible:
			continue
		var slot: Control = hud.slots.get_child(index)
		if button.get_parent() != slot:
			button.reparent(slot, false)
			button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		index += 1


func _portrait(texture: Texture2D) -> void:
	var crop := AtlasTexture.new()
	crop.atlas = texture
	crop.region = Rect2(108, 14, 209, 505)
	hud.get_node("HUD/Portrait").texture = crop


func _notice(text: String) -> void:
	status.text = text
	status_time = 3.2
	status.show()


func _prepare_item_art() -> void:
	for name: String in ITEM_ART:
		var image: Image = ITEM_ART[name].get_image()
		image.convert(Image.FORMAT_RGBA8)
		var source_size := Vector2(image.get_size())
		source_size *= 256.0 / maxf(source_size.x, source_size.y)
		image.resize(maxi(1, roundi(source_size.x)), maxi(1, roundi(source_size.y)), Image.INTERPOLATE_LANCZOS)
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x, y).a < 0.06:
					image.set_pixel(x, y, Color.TRANSPARENT)
		image = image.get_region(image.get_used_rect())
		var size := Vector2(image.get_size())
		size *= 96.0 / maxf(size.x, size.y)
		image.resize(maxi(1, roundi(size.x)), maxi(1, roundi(size.y)), Image.INTERPOLATE_LANCZOS)
		item_icons[name] = ImageTexture.create_from_image(image)
		for y in image.get_height():
			for x in image.get_width():
				image.set_pixel(x, y, Color(1, 1, 1, image.get_pixel(x, y).a))
		item_outlines[name] = ImageTexture.create_from_image(image)


func _add_item(button: Button, _slot: int, text: String, tooltip: String) -> void:
	hud.slots.get_child(0).add_child(button)
	inventory_buttons.append(button)
	button.focus_mode = Control.FOCUS_NONE
	button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.text = text
	if item_icons.has(text):
		button.icon = item_icons[text]
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.text = ""
	button.tooltip_text = tooltip
	button.add_theme_font_size_override("font_size", 12)
	_style_button(button)
	button.hide()


func _place(control: Control, rect: Rect2) -> void:
	add_child(control)
	control.position = rect.position
	control.size = rect.size
	control.hide()


func _label(label: Label, font_size: int) -> void:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)


func _style_button(button: Button) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, _solid_box(Color("#eeeae0"), Color("#2a2928")))


func _solid_box(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	return style
