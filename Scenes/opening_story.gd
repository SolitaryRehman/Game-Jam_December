extends Control

enum Stage {
	FREE_PLAY, OUTSIDE, LOCKERS, FIND_OFFICE, FIND_KEY, KEY_TAKEN, AMBUSH,
	FIND_INFIRMARY, TREAT_INJURY, NEED_HIDE, FIND_LIBRARY, FIND_BEADS, READY_TO_PRAY, PRAYING, WAITING,
	HIDING, EYE_STILL, SAFE_TO_LEAVE, COMPLETE, HIDE_CAUGHT,
}

const OUTSIDE := preload("res://Assets/Backgrounds/outside.jpg")
const LOCKERS := preload("res://Assets/Backgrounds/LOVKER.jpg")
const OUTSIDE_LINES := [
	[Rect2(38, 46, 700, 154), "Dead leaves crunch under your boots as you make your way above the steps to your school. It’s pretty late into the night and you’re here for one thing and one thing alone, your exam papers."],
	[Rect2(517, 277, 724, 168), "You’d spent all your time away bedrotting and now you’re scared your parents will kick you out of the house if you fail. And since you can’t study, your only hope is to find the exams papers."],
	[Rect2(38, 496, 708, 130), "The doors of your school inch closer. You make your way into the building, fully determined to not get kicked out after tomorrow."],
]
const LOCKER_LINES := [
	[Rect2(40, 478, 645, 108), "If I remember correctly the papers should be in Mr Yamada’s locker...."],
	[Rect2(580, 105, 660, 135), "Hmmmmmmm, I think it was on the first floor somewhere. Better get to finding it before morning gets too close."],
]
const LOCKED_OFFICE_LINES := [
	[Rect2(140, 454, 675, 137), "Shit... uhh what do I do what do I do!!? Wait there should be a spare key for the teacher’s in the principal’s office! I still have a chance!"],
]
const AMBUSH_DIALOGUE_RECT := Rect2(645, 298, 520, 100)
const DIALOGUE_WORD_INTERVAL := 0.14
const KONNA := preload("res://Assets/Konna/konna 1 head.png")
const KONNA_BACKDROP := Color("#202020")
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
	"FILE": preload("res://Assets/Items/passcode file.png"),
	"EXAMS": preload("res://Assets/Items/exam paper.png"),
}

var item_icons: Dictionary = {}
var item_outlines: Dictionary = {}
var hotspot_item := ""

const ARROW_KEYS := [KEY_UP, KEY_RIGHT, KEY_DOWN, KEY_LEFT]
const PRAYER_HIT_SOUND := preload("res://Assets/sounds/prayer bead click.mp3")
const PRAYER_MISS_SOUND := preload("res://Assets/sounds/prayer miss.mp3")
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
const HIDE_SPOTS := {
	PRINCIPAL: Rect2(107, 365, 162, 143),
	"CLASSROOM 1": Rect2(651, 321, 172, 151),
	"CLASSROOM 2": Rect2(117, 356, 166, 146),
	LIBRARY_NAME: Rect2(243, 150, 222, 218),
	TEACHER: Rect2(151, 268, 174, 155),
	"CLASSROOM 3": Rect2(485, 341, 151, 161),
	"CLASSROOM 4": Rect2(384, 323, 155, 160),
	"INFIRMARY": Rect2(679, 280, 154, 172),
	"BATHROOM": Rect2(466, 189, 153, 191),
	"STORAGE ROOM": Rect2(180, 304, 156, 149),
	"TEACHER'S LOUNGE": Rect2(632, 277, 177, 151),
	"MAIN GATE": Rect2(104, 247, 157, 155),
	"ROOFTOP EDGE": Rect2(274, 255, 170, 155),
}
const ROOM_LIMIT := 60.0
const HIDE_DEADLINE := 5.0

var game
var escape: EscapeStory
var stage := Stage.FREE_PLAY
var active: bool:
	get:
		return stage != Stage.FREE_PLAY
var cinematic: bool:
	get:
		return backdrop.visible or (stage == Stage.FIND_KEY and next.visible)
var dialogue_lines: Array
var dialogue_index := 0
var dialogue_done: Callable
var dialogue_done_text := ""
var dialogue_reveal: Tween
var current_room := ""
var has_key := false
var has_beads := false
var first_prayer_normal := false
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
var room_time := 0.0
var hide_countdown := 0.0
var room_intrusion_used := false
var stage_before_hiding: Stage
var art_before_hiding: Texture2D
var pickup_was_visible := false
var saved_pickup_rect := Rect2()
var saved_pickup_tooltip := ""
var saved_pickup_item := ""
var pursuit_delay := 0.0
var pursuit_floor := -1
var pursuit_position := Vector2.ZERO
var room_pursuit := false

@onready var hud = get_parent()
@onready var backdrop := ColorRect.new()
@onready var picture := TextureRect.new()
@onready var dialogue := Label.new()
@onready var next := Button.new()
@onready var retry_checkpoint := Button.new()
@onready var hotspot := Button.new()
@onready var hide_spot := Button.new()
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
	_place(dialogue, AMBUSH_DIALOGUE_RECT)
	_label(dialogue, 29)
	dialogue.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	var dialogue_box := _solid_box(Color("#131313"), Color.WHITE)
	dialogue_box.content_margin_left = 18
	dialogue_box.content_margin_right = 18
	dialogue_box.content_margin_top = 12
	dialogue_box.content_margin_bottom = 12
	dialogue.add_theme_stylebox_override("normal", dialogue_box)
	_place(next, Rect2(1059, 628, 182, 54))
	_style_button(next)
	next.text = "NEXT"
	next.pressed.connect(_advance_dialogue)
	_place(retry_checkpoint, Rect2(796, 628, 250, 54))
	_style_button(retry_checkpoint)
	retry_checkpoint.text = "RETRY CHECKPOINT"
	retry_checkpoint.pressed.connect(hud.retry_checkpoint_requested.emit)
	_place(hotspot, Rect2())
	hotspot.flat = true
	hotspot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hotspot.pressed.connect(_use_hotspot)
	hotspot.visibility_changed.connect(marks.queue_redraw)
	_place(hide_spot, Rect2())
	hide_spot.flat = true
	hide_spot.tooltip_text = "Hide here"
	hide_spot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hide_spot.pressed.connect(_start_hiding)
	hide_spot.visibility_changed.connect(marks.queue_redraw)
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
	show_dialogue(OUTSIDE_LINES, _show_locker_intro)


func checkpoint_data() -> Dictionary:
	var data: Dictionary = escape.checkpoint_data()
	var inventory: Array = data["inventory"]
	if has_key:
		inventory.append("key")
	if has_beads:
		inventory.append("beads")
	data["health"] = health().value
	data["sanity"] = sanity().value
	data["first_prayer_normal"] = first_prayer_normal
	return data


func restore_checkpoint(data: Dictionary) -> void:
	var point: int = data["point"]
	has_key = "key" in data["inventory"]
	has_beads = "beads" in data["inventory"]
	if point == Checkpoint.Point.HALLWAY:
		stage = Stage.FIND_OFFICE
	elif point == Checkpoint.Point.KEY:
		stage = Stage.KEY_TAKEN
	else:
		stage = Stage.COMPLETE
		if point == Checkpoint.Point.INFIRMARY:
			# Older saves at this point completed the library before treating the injury.
			stage = Stage.TREAT_INJURY if has_beads else Stage.FIND_LIBRARY
			has_beads = false
		escape.restore_checkpoint(data)
		if stage != Stage.COMPLETE:
			_portrait(INJURED if stage == Stage.TREAT_INJURY else EscapeStory.SCARED)
	health().value = data["health"]
	sanity().value = data["sanity"]
	first_prayer_normal = data.get("first_prayer_normal", false) == true
	refresh_condition_portrait(false)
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
			status.hide()
			game._set_character_movement(false)
			show_dialogue(LOCKED_OFFICE_LINES, game._set_character_movement.bind(true))
			return false
	if title == PRINCIPAL and stage in [Stage.FIND_KEY, Stage.KEY_TAKEN]:
		return true
	if title == EscapeStory.INFIRMARY and stage in [Stage.FIND_INFIRMARY, Stage.TREAT_INJURY, Stage.NEED_HIDE, Stage.FIND_LIBRARY]:
		return true
	if title == LIBRARY_NAME and stage in [Stage.FIND_LIBRARY, Stage.FIND_BEADS]:
		return true
	if stage == Stage.READY_TO_PRAY:
		return escape.allow_door(title)
	_notice("The room is not accessible yet.")
	return false


func allow_stairs(destination: int) -> bool:
	if destination < 2 and stage in [Stage.FIND_LIBRARY, Stage.FIND_BEADS, Stage.READY_TO_PRAY]:
		return true
	if stage in [Stage.FREE_PLAY, Stage.COMPLETE] or (destination < 2 and stage < Stage.AMBUSH):
		return true
	_notice("Treat your injury first." if stage == Stage.FIND_INFIRMARY else "This route is not accessible yet.")
	return false


func objective() -> String:
	match stage:
		Stage.FIND_OFFICE: return "Check the teacher's office upstairs."
		Stage.FIND_KEY: return "Search for a key."
		Stage.KEY_TAKEN: return "Leave the principal's office."
		Stage.FIND_INFIRMARY: return "Find somewhere to treat the wound."
		Stage.TREAT_INJURY:
			return "Use the bandages from your inventory." if escape.bandage_stock > 0 else "Look for something to stop the bleeding."
		Stage.FIND_LIBRARY: return "Find something to steady your mind."
		Stage.FIND_BEADS: return "Search the library."
		Stage.READY_TO_PRAY: return "Use the prayer beads from your inventory in a room."
		Stage.PRAYING: return "Steady your mind."
		Stage.NEED_HIDE: return "Find somewhere to hide."
		Stage.WAITING, Stage.HIDING, Stage.EYE_STILL: return "Stay hidden."
		Stage.SAFE_TO_LEAVE: return "Leave the hiding spot."
		Stage.COMPLETE: return escape.objective()
	return "Explore the school."


func konna_moves() -> bool:
	return stage in [Stage.FREE_PLAY, Stage.FIND_INFIRMARY] or (room_pursuit and game.konna.visible) or escape.konna_moves()


func breathing_encounter_active() -> bool:
	return stage in [Stage.WAITING, Stage.HIDING, Stage.EYE_STILL]


func room_entered(title: String, followed := false) -> void:
	current_room = title
	room_time = 0.0
	room_intrusion_used = false
	status.hide()
	if title == PRINCIPAL and stage == Stage.FIND_KEY:
		_show_hotspot(Rect2(754, 168, 58, 46), "Pick up the key", "KEY")
	elif title == EscapeStory.INFIRMARY and stage == Stage.FIND_INFIRMARY:
		game.first_chase_audio.stop()
		game.konna.hide()
		stage = Stage.TREAT_INJURY
		escape.begin()
		escape.room_entered(title)
	elif title == EscapeStory.INFIRMARY and stage == Stage.NEED_HIDE:
		_show_hiding_prompt()
	elif title == LIBRARY_NAME and stage in [Stage.FIND_LIBRARY, Stage.FIND_BEADS]:
		stage = Stage.FIND_BEADS
		_show_hotspot(Rect2(808, 386, 69, 50), "Pick up the prayer beads", "BEADS")
	elif stage in [Stage.TREAT_INJURY, Stage.FIND_LIBRARY, Stage.READY_TO_PRAY, Stage.COMPLETE]:
		escape.room_entered(title)
	if followed and stage != Stage.TREAT_INJURY:
		_show_hiding_prompt()


func room_left() -> void:
	current_room = ""
	hide_spot.hide()
	hide_countdown = 0.0
	hotspot.hide()
	warning.hide()
	status.hide()
	if escape.step >= EscapeStory.Step.PRAYER and pursuit_delay <= 0.0:
		escape.room_left()


func blocks_room_exit() -> bool:
	return stage in [Stage.TREAT_INJURY, Stage.NEED_HIDE, Stage.FIND_BEADS, Stage.PRAYING, Stage.WAITING, Stage.HIDING, Stage.EYE_STILL, Stage.SAFE_TO_LEAVE, Stage.HIDE_CAUGHT] or escape.blocks_exit()


func allow_room_exit() -> bool:
	return not blocks_room_exit()


func ambush_pending() -> bool:
	return stage == Stage.KEY_TAKEN and current_room == PRINCIPAL


func play_ambush() -> void:
	stage = Stage.AMBUSH
	await hud.transition_to(_stage_ambush)
	await get_tree().create_timer(1.5 - hud.FADE_SECONDS - hud.FADE_BLACK_HOLD, false).timeout
	game.first_chase_audio.play()
	await _reveal_ambush(2.0)
	await get_tree().create_timer(1.5, false).timeout
	await _reveal_dialogue(AMBUSH_DIALOGUE)
	await get_tree().create_timer(3.0, false).timeout
	await _play_slash()
	health().value = 35
	sanity().value = 24
	game.damage_audio.play()
	_portrait(INJURED)
	stage = Stage.FIND_INFIRMARY
	game.konna.global_position = game.player.global_position + Vector2(26, -310)
	game.konna.reset_physics_interpolation()
	game.konna.show()
	await hud.transition_to(backdrop.hide)
	game._set_character_movement(true)
	_notice("Run to the infirmary.")


func _reveal_ambush(seconds: float) -> void:
	var reveal := create_tween().set_parallel(true)
	reveal.tween_property(backdrop, "color", KONNA_BACKDROP, seconds)
	reveal.tween_property(picture, "modulate:a", 1.0, seconds)
	await reveal.finished


func _reveal_dialogue(line: String) -> void:
	dialogue.add_theme_font_size_override("font_size", 29)
	await _reveal_words(line, AMBUSH_DIALOGUE_RECT, AMBUSH_TEXT_SECONDS / maxi(1, line.split(" ").size() - 1)).finished


func _reveal_words(line: String, area: Rect2, interval: float) -> Tween:
	dialogue.text = line
	dialogue.visible_characters = 0
	dialogue.position = area.position
	dialogue.size = area.size
	dialogue.show()
	var words := line.split(" ")
	var text_reveal := create_tween()
	var character_count := 0
	for index in words.size():
		character_count += words[index].length()
		var delay := 0.0 if index == 0 else interval
		text_reveal.tween_callback(dialogue.set_visible_characters.bind(character_count)).set_delay(delay)
		character_count += 1
	return text_reveal


func _play_slash() -> void:
	picture.hide()
	dialogue.hide()
	backdrop.color = Color.BLACK
	game.slash_audio.play()
	slash_progress = 0.0
	var swipe := create_tween()
	swipe.tween_property(self, "slash_progress", 1.0, 0.36)
	swipe.tween_interval(maxf(0.0, game.slash_audio.stream.get_length() - 0.36))
	await swipe.finished
	slash_progress = -1.0
	marks.queue_redraw()


func health() -> ProgressBar:
	return hud.get_node("HUD/HealthBar")


func sanity() -> ProgressBar:
	return hud.get_node("HUD/SanityBar")


func stress() -> float:
	return 1.0 - clampf(sanity().value / 100.0, 0.0, 1.0)


func show_dialogue(lines: Array, done: Callable, done_text: String = "NEXT") -> void:
	dialogue_lines = lines
	dialogue_index = 0
	dialogue_done = done
	dialogue_done_text = done_text
	dialogue.add_theme_font_size_override("font_size", 22)
	_show_dialogue_line()
	next.show()
	next.grab_focus()


func _show_dialogue_line() -> void:
	var entry: Array = dialogue_lines[dialogue_index]
	next.text = "NEXT"
	dialogue_reveal = _reveal_words(entry[1], entry[0], DIALOGUE_WORD_INTERVAL)
	dialogue_reveal.finished.connect(_finish_dialogue_line)


func _finish_dialogue_line() -> void:
	dialogue.visible_characters = -1
	if dialogue_index == dialogue_lines.size() - 1:
		next.text = dialogue_done_text


func _advance_dialogue() -> void:
	if dialogue_reveal.is_running():
		dialogue_reveal.kill()
		_finish_dialogue_line()
		return
	dialogue_index += 1
	if dialogue_index < dialogue_lines.size():
		_show_dialogue_line()
		return
	next.hide()
	dialogue.hide()
	dialogue_done.call()


func _show_locker_intro() -> void:
	stage = Stage.LOCKERS
	picture.texture = LOCKERS
	show_dialogue(LOCKER_LINES, _finish_intro)


func _finish_intro() -> void:
	stage = Stage.FIND_OFFICE
	picture.hide()
	backdrop.hide()
	game._set_character_movement(true)
	game.save_checkpoint(Checkpoint.Point.HALLWAY)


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
		Stage.SAFE_TO_LEAVE:
			_leave_hiding()
		Stage.TREAT_INJURY, Stage.READY_TO_PRAY, Stage.COMPLETE:
			escape.take_pickup()
	hud._refresh_return()


func is_recovery_room() -> bool:
	return current_room not in ["", EscapeStory.GATE, EscapeStory.FENCE]


func _start_prayer() -> void:
	var indoors := is_recovery_room()
	if not has_beads or not indoors or hud.transitioning or escape.blocks_exit() or stage not in [Stage.READY_TO_PRAY, Stage.COMPLETE]:
		if has_beads and not indoors:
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
	game.play_minigame_sound(PRAYER_HIT_SOUND if correct else PRAYER_MISS_SOUND)
	meter.value += lerpf(5.0, 3.5, stress()) if correct else -lerpf(7.0, 9.0, stress())
	arrow = -1
	arrow_delay = 0.17
	if meter.value < 100:
		return
	sanity().value += 55
	hud.get_node("HUD/Portrait").texture = prayer_previous_portrait
	meter.hide()
	instructions.hide()
	stage = prayer_previous_stage
	if stage == Stage.READY_TO_PRAY:
		stage = Stage.COMPLETE
		escape.step = EscapeStory.Step.OFFICE
		first_prayer_normal = true
		refresh_condition_portrait(false)
	else:
		refresh_condition_portrait()
	marks.queue_redraw()
	hud._refresh_return()


func finish_infirmary_treatment() -> void:
	stage = Stage.NEED_HIDE
	_show_hiding_prompt()


func _start_hiding() -> void:
	if not hide_spot.visible or hud.transitioning:
		return
	_prepare_hiding()
	stage = Stage.WAITING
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
	meter.value = 15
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
	game.play_minigame_sound(preload("res://Assets/sounds/door close.mp3"))
	meter.hide()
	stage = Stage.SAFE_TO_LEAVE
	_show_hotspot(Rect2(340, 448, 290, 62), "Leave the hiding spot")
	_style_button(hotspot)
	hotspot.flat = false
	hotspot.text = "LEAVE HIDING"


func _leave_hiding() -> void:
	var first_infirmary_hide := stage_before_hiding == Stage.NEED_HIDE and current_room == EscapeStory.INFIRMARY
	stage = Stage.FIND_LIBRARY if first_infirmary_hide else stage_before_hiding
	hud.art.texture = art_before_hiding
	if is_instance_valid(escape.room_button):
		escape.room_button.show()
	if pickup_was_visible:
		_show_hotspot(saved_pickup_rect, saved_pickup_tooltip, saved_pickup_item)
	if first_infirmary_hide:
		game.save_checkpoint(Checkpoint.Point.INFIRMARY)
	hud._refresh_return()
	_notice("She left. It's safe to come out.")


func _prepare_hiding() -> void:
	if stage == Stage.PRAYING:
		stage = prayer_previous_stage
		hud.get_node("HUD/Portrait").texture = prayer_previous_portrait
	escape.interrupt_room_activity()
	if is_instance_valid(escape.room_button):
		escape.room_button.hide()
	stage_before_hiding = stage
	art_before_hiding = hud.art.texture
	pickup_was_visible = hotspot.visible
	saved_pickup_rect = hotspot.get_rect()
	saved_pickup_tooltip = hotspot.tooltip_text
	saved_pickup_item = hotspot_item
	hotspot.hide()
	hide_spot.hide()
	warning.hide()
	meter.hide()
	instructions.hide()
	marks.queue_redraw()


func _fail_hiding() -> void:
	if hide_spot.visible:
		_prepare_hiding()
	stage = Stage.HIDE_CAUGHT
	meter.hide()
	instructions.hide()
	eye.hide()
	if stage_before_hiding == Stage.KEY_TAKEN and current_room == PRINCIPAL:
		stage = Stage.KEY_TAKEN
		await game._return_to_floor()
		return
	hud._refresh_return()
	await hud.transition_to(_stage_ambush)
	await _reveal_ambush(0.7)
	await _reveal_dialogue("You think you can hide from me?")
	await get_tree().create_timer(1.0, false).timeout
	await _play_slash()
	escape.apply_konna_damage(false)
	if health().value <= 0.0 or sanity().value <= 0.0:
		await escape._end(false)
		return

	pursuit_delay = 2.0
	pursuit_floor = game.school.current_floor
	game.konna.hide()
	game.konna.set_physics_process(false)
	escape.respawn_left = 0.0
	stage = stage_before_hiding
	refresh_condition_portrait()
	game._reveal_hallway()
	pursuit_position = game.player.global_position
	if is_instance_valid(game.room_door):
		var outside: Vector2 = pursuit_position + game.room_door.hallway_direction * 155.0
		game._place_player(game.school.to_local(outside))
		game.room_door.close()
		game.room_door = null
	await hud.transition_to(backdrop.hide)
	game.player.set_physics_process(true)
	_notice("Run!")


func _update_room_intrusion(delta: float) -> void:
	if hud.transitioning or cinematic:
		return
	if pursuit_delay > 0.0:
		pursuit_delay = maxf(pursuit_delay - delta, 0.0)
		if pursuit_delay == 0.0 and game.school.current_floor == pursuit_floor:
			room_pursuit = true
			game.konna.global_position = pursuit_position
			game.konna.reset_physics_interpolation()
			game.konna.reset_patrol()
			game.konna.chasing = true
			game.konna.show()
			game.konna.set_physics_process(not hud.in_room)
			escape.hit_cooldown = 0.85
	if hide_spot.visible:
		hide_countdown -= delta
		if hide_countdown <= 0.0:
			_fail_hiding()
	elif hud.in_room and active and stage != Stage.TREAT_INJURY and not room_intrusion_used:
		room_time += delta
		if room_time >= ROOM_LIMIT:
			_show_hiding_prompt()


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
	_update_room_intrusion(delta)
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
		if meter.value <= 0.0:
			_fail_hiding()
		jitter_time += delta * 45.0
		var jitter := Vector2(sin(jitter_time * 2.6), cos(jitter_time * 1.7))
		eye.position = EYE_CENTER - eye.size * 0.5 + jitter * 17.0 * (1.0 - meter.value / 100.0)
	if hotspot.visible or hide_spot.visible or stage in [Stage.PRAYING, Stage.AMBUSH, Stage.HIDE_CAUGHT]:
		blink_time += delta
		marks.queue_redraw()


func _draw_marks() -> void:
	var pulse := 0.35 + 0.65 * absf(sin(blink_time * 4.5))
	var white := Color(1, 1, 1, pulse)
	if hide_spot.visible:
		marks.draw_rect(hide_spot.get_rect(), white, false, 3.0)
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
	if room_intrusion_used:
		return
	room_intrusion_used = true
	hide_countdown = HIDE_DEADLINE
	var spot: Rect2 = HIDE_SPOTS[current_room]
	hide_spot.position = spot.position
	hide_spot.size = spot.size
	hide_spot.show()
	warning.show()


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


func refresh_condition_portrait(stats_changed: bool = true) -> void:
	if stage != Stage.COMPLETE:
		return
	if stats_changed:
		first_prayer_normal = false
	var health_bar := health()
	var sanity_bar := sanity()
	if first_prayer_normal or (health_bar.value == health_bar.max_value and sanity_bar.value == sanity_bar.max_value):
		_portrait(NORMAL)
	elif sanity_bar.value < health_bar.value:
		_portrait(EscapeStory.SCARED)
	else:
		_portrait(INJURED)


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
