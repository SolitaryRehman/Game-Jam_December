extends Node

enum Step { INACTIVE, BANDAGE, PRAYER, OFFICE, CODE, EXAMS, PIN, LOCK, CUTTER, FENCE, LADDER, ENDING }
enum Challenge { NONE, HEAL, PICK, CUT }

const Map := preload("res://Scenes/school.gd")
const Checkpoint := preload("res://Scenes/checkpoint.gd")
const HORIZONTAL := preload("res://Assets/ladder/ladder horizontal.png")
const VERTICAL := preload("res://Assets/ladder/ladder vertical.png")
const GOOD := preload("res://Assets/Endings/good ending.jpg")
const BAD := preload("res://Assets/Endings/bad ending.jpg")
const DEATH := preload("res://Assets/Endings/death ending.jpg")
const GOOD_ENDING_LINES := [
	[Rect2(42, 68, 715, 159), "After running away from the school with your exam papers, you try to forget about the woman and whatever happened that night inside the school."],
	[Rect2(523, 292, 714, 132), "You top your grade and actually start studying for a change. Life feels good... a little too good..."],
]
const BAD_ENDING_BOX := Rect2(0, 495, 699, 184)
const BAD_ENDING_LINES := [
	[BAD_ENDING_BOX, "You fall to your knees after the woman slits your throat. As the life slowly drains from you, the last thing you feel is your corpse being dragged out of the school. There is nothing you could have done to stop the woman."],
]
const FALL_ENDING_LINES := [
	[BAD_ENDING_BOX, "You hit the ground with the exam papers still in your hand. As the pages scatter across the alley, footsteps stop beside you. The last thing you feel is someone dragging you into the dark."],
]
const SANITY_ENDING_LINES := [
	[Rect2(74, 117, 677, 136), "You lie there, mindless, while the school bell rings in the dark. It rings once more, and something inside your head answers in your voice."],
]
const HEALTH_ENDING_LINES := [
	[Rect2(74, 117, 677, 136), "The floor feels warm where you’re lying. Your heartbeat goes quiet, but the footsteps don’t. They stop just close enough for you to hear her kneel."],
]
const SCARED := preload("res://Assets/Player/scared.png")
const OFFICE_NAME := "TEACHER'S OFFICE"
const LOUNGE := "TEACHER'S LOUNGE"
const INFIRMARY := "INFIRMARY"
const CLASSROOM := "CLASSROOM 2"
const STORAGE := "STORAGE ROOM"
const GATE := "MAIN GATE"
const FENCE := "ROOFTOP EDGE"
const HEAL_CENTER := Vector2(486, 333)
const PICK_CENTER := Vector2(761, 328)
const HEAL_RADIUS := 98.0
const PICK_WIDTH := 0.34
const MIN_PICK_WIDTH := 0.075
const BANDAGE_SOUNDS := [
	preload("res://Assets/sounds/bandage sound 1.mp3"),
	preload("res://Assets/sounds/bandage sound 2.mp3"),
	preload("res://Assets/sounds/bandage sound 3.mp3"),
]
const LOCK_PICK_SOUND := preload("res://Assets/sounds/lock pick.mp3")
const WIRE_CUT_SOUND := preload("res://Assets/sounds/wire cutter.mp3")
const LADDER_PLACE_SOUND := preload("res://Assets/sounds/ladder placement clank.mp3")
const FLOOR_DELAY := 8.0
const BANDAGE_SPOTS := {
	INFIRMARY: Rect2(216, 385, 72, 50),
	"BATHROOM": Rect2(740, 413, 72, 50),
	"CLASSROOM 1": Rect2(516, 397, 72, 50),
	"CLASSROOM 3": Rect2(352, 344, 72, 50),
	"CLASSROOM 4": Rect2(650, 407, 72, 50),
}

var opening
var game
var hud
var step := Step.INACTIVE
var challenge := Challenge.NONE
var office_unlocked := false
var knows_code := false
var has_exams := false
var passcode := ""
var digits := ""
var pickup := ""
var bandage_stock := 0
var bandage_rooms: Dictionary = {}
var items: Dictionary = {}
var panel: PanelContainer
var panel_content: VBoxContainer
var keypad_display: Label
var room_button: Button
var ladder := Sprite2D.new()
var vertical_art: AtlasTexture
var horizontal_art: AtlasTexture
var route_marks := Node2D.new()
var ladder_position := Vector2(Map.WIDTH - Map.WING_MIDPOINT, 447)
var ladder_floor := 2
var carrying := false
var ladder_placed := false
var ladder_vertical := true
var fence_inspected := false
var carry_direction := Vector2.DOWN
var respawn_left := 0.0
var hit_cooldown := 0.0
var damage_pending := false
var lock_angle := 0.0
var lock_width := PICK_WIDTH
var lock_target := 0.0
var clockwise := true
var laps_left := 0
var rotation := 0.0
var reverse_rotation := 0.0
var mouse_angle := NAN
var held := false
var idle_turn := 0.0
var rotation_time := 0.0
var ending_texture: Texture2D


func prepare(owner_story) -> void:
	opening = owner_story
	game = opening.game
	hud = opening.hud
	game.school.add_child(route_marks)
	route_marks.draw.connect(_draw_routes)
	game.characters.add_child(ladder)
	ladder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vertical_art = _crop_ladder(VERTICAL)
	horizontal_art = _crop_ladder(HORIZONTAL)
	ladder.hide()
	opening.marks.draw.connect(_draw_challenge)
	_add_item("bandage", 2, "BANDAGE", "Use the bandages", _use_bandage)
	_add_item("file", 3, "FILE", "Read the passcode file", _read_file)
	_add_item("exams", 0, "EXAMS", "View the exam papers", _view_document.bind("EXAMS", "EXAM PAPERS"))
	_add_item("pin", 5, "PIN", "Pick the main gate lock", _use_pin)
	_add_item("cutter", 4, "CUTTER", "Cut the rooftop fence", _use_cutter)


func begin() -> void:
	step = Step.BANDAGE
	passcode = str(randi_range(1000, 9999))
	game.school.story_routes = true
	_roll_bandage_rooms()


func _roll_bandage_rooms() -> void:
	bandage_rooms.clear()
	for title: String in BANDAGE_SPOTS:
		var chance := 0.8 if title == "BATHROOM" else 0.4
		bandage_rooms[title] = title == INFIRMARY or randf() < chance


func checkpoint_data() -> Dictionary:
	var inventory: Array[String] = []
	for id: String in items:
		if items[id].get_meta(&"owned", false):
			inventory.append(id)
	return {
		"inventory": inventory,
		"passcode": passcode,
		"bandage_stock": bandage_stock,
		"bandage_rooms": bandage_rooms.duplicate(),
		"ladder_position": ladder_position,
		"ladder_floor": ladder_floor,
		"ladder_vertical": ladder_vertical,
		"ladder_flip": Vector2i(int(ladder.flip_h), int(ladder.flip_v)),
	}


func restore_checkpoint(data: Dictionary) -> void:
	var point: int = data["point"]
	match point:
		Checkpoint.Point.INFIRMARY:
			step = Step.BANDAGE if opening.stage == opening.Stage.TREAT_INJURY else Step.PRAYER
		Checkpoint.Point.KEYPAD:
			step = Step.CODE
		Checkpoint.Point.EXAMS:
			step = Step.EXAMS
		Checkpoint.Point.GATE:
			step = Step.CUTTER
		Checkpoint.Point.FENCE:
			step = Step.LADDER
	game.school.story_routes = true
	office_unlocked = point >= Checkpoint.Point.KEYPAD
	knows_code = point >= Checkpoint.Point.EXAMS
	has_exams = "exams" in data["inventory"]
	passcode = data["passcode"]
	bandage_stock = clampi(int(data.get("bandage_stock", int("bandage" in data["inventory"]))), 0, BANDAGE_SPOTS.size())
	var saved_rooms: Variant = data.get("bandage_rooms")
	if saved_rooms is Dictionary and not saved_rooms.is_empty():
		bandage_rooms = saved_rooms.duplicate()
	else:
		_roll_bandage_rooms()
		bandage_rooms[INFIRMARY] = step == Step.BANDAGE
	if step == Step.BANDAGE and bandage_stock == 0:
		bandage_rooms[INFIRMARY] = true
	ladder_position = data.get("ladder_position", ladder_position)
	ladder_floor = data.get("ladder_floor", ladder_floor)
	ladder_vertical = data.get("ladder_vertical", ladder_vertical)
	var flip: Vector2i = data.get("ladder_flip", Vector2i.ZERO)
	ladder.flip_h = bool(flip.x)
	ladder.flip_v = bool(flip.y)
	fence_inspected = point == Checkpoint.Point.FENCE
	for id: String in items:
		items[id].set_meta(&"owned", id != "file" and id in data["inventory"])
	if point >= Checkpoint.Point.GATE:
		items["pin"].set_meta(&"owned", false)
	_refresh_items()
	route_marks.queue_redraw()


func room_left() -> void:
	pickup = ""
	_clear_room_button()
	if step == Step.INACTIVE or step == Step.ENDING or respawn_left > 0:
		return
	if not game.konna.visible:
		_spawn_konna()
	game.konna.reset_patrol()
	hit_cooldown = 0.8


func floor_changed() -> void:
	interrupt_room_activity()
	opening.pursuit_delay = 0.0
	if opening.room_pursuit:
		game.konna.hide()
		game.konna.set_physics_process(false)
	opening.room_pursuit = false
	if step == Step.INACTIVE or step == Step.ENDING:
		return
	game.konna.hide()
	game.konna.set_physics_process(false)
	respawn_left = FLOOR_DELAY
	_update_ladder()
	route_marks.queue_redraw()


func konna_moves() -> bool:
	return step > Step.INACTIVE and step < Step.ENDING and game.konna.visible and respawn_left <= 0


func _spawn_konna() -> void:
	var exits: Array[Dictionary] = game.school.portals.filter(func(portal: Dictionary) -> bool: return portal.has("floor"))
	var stairs: Dictionary = exits.pick_random()
	var center: Vector2 = stairs["bounds"].get_center()
	game.konna.global_position = game.school.to_global(Vector2(center.x, 255))
	game.konna.velocity = Vector2.ZERO
	game.konna.reset_physics_interpolation()
	game.konna.facing = Vector2.DOWN
	game.konna.reset_patrol()
	game.konna.show()
	game.konna.set_physics_process(not hud.in_room and not hud.transitioning and not game.exiting_room)


func allow_door(title: String) -> bool:
	match title:
		OFFICE_NAME:
			if step >= Step.OFFICE:
				if not office_unlocked:
					office_unlocked = true
					opening.has_key = false
					opening._refresh_items()
					opening._notice("Used the teacher's office key.")
				return true
			opening._notice("You need to steady yourself first.")
			return false
		LOUNGE:
			if step >= Step.CODE:
				return true
		CLASSROOM:
			if step >= Step.PIN:
				return true
		STORAGE:
			if step >= Step.CUTTER:
				return true
		_:
			return true
	opening._notice("The room is not accessible yet.")
	return false


func allow_portal(title: String) -> bool:
	if title == GATE:
		return has_exams
	return title != FENCE or step in [Step.CUTTER, Step.FENCE]


func room_entered(title: String) -> void:
	interrupt_room_activity()
	pickup = ""
	if bandage_rooms.get(title, false):
		_spot("bandage", BANDAGE_SPOTS[title], "Pick up the bandages")
	match title:
		OFFICE_NAME:
			if step == Step.OFFICE:
				step = Step.CODE
				game.save_checkpoint(Checkpoint.Point.KEYPAD)
			if step == Step.CODE:
				_make_room_button("KEYPAD", Rect2(599, 380, 154, 48), _show_keypad)
				opening._notice("The exam papers are behind a keypad.")
		LOUNGE:
			if step == Step.CODE and not knows_code:
				_spot("file", Rect2(616, 290, 76, 53), "Pick up the passcode file")
		CLASSROOM:
			if step == Step.PIN:
				_spot("pin", Rect2(585, 407, 66, 46), "Pick up the black hair pin")
		STORAGE:
			if step == Step.CUTTER:
				_spot("cutter", Rect2(668, 377, 78, 52), "Pick up the cutter")
		GATE:
			if step == Step.EXAMS:
				step = Step.PIN
			opening._notice("The main gate is bolted from outside." if step >= Step.CUTTER else "The main gate is locked. Find a way to unlock the main gate.")
			if step == Step.LOCK:
				_make_room_button("PICK LOCK", Rect2(669, 420, 170, 48), _use_pin)
		FENCE:
			fence_inspected = true
			if step == Step.CUTTER:
				opening._notice("There might be a way out past this fence.")
			elif step == Step.FENCE:
				_make_room_button("CUT FENCE", Rect2(669, 420, 170, 48), _use_cutter)
			else:
				opening._notice("The fence is cut. Find a way to get down safely.")


func _spot(kind: String, rect: Rect2, hint: String) -> void:
	pickup = kind
	opening._show_hotspot(rect, hint, kind.to_upper())


func take_pickup() -> void:
	match pickup:
		"bandage":
			bandage_rooms[opening.current_room] = false
			bandage_stock += 1
			_pick_up("bandage", "Select the bandages to treat the injury.")
		"file":
			knows_code = true
			_pick_up("file", "Read the file to see the keypad code.")
		"pin":
			step = Step.LOCK
			_pick_up("pin", "Take the hair pin to the main gate.")
		"cutter":
			step = Step.FENCE
			_pick_up("cutter", "The cutter might get through a barrier.")
	pickup = ""


func blocks_exit() -> bool:
	return challenge != Challenge.NONE or is_instance_valid(panel)


func objective() -> String:
	match step:
		Step.BANDAGE: return "Use the bandages from your inventory in a room."
		Step.PRAYER: return "Find something to steady your mind."
		Step.OFFICE: return "Unlock the teacher's office."
		Step.CODE:
			return "Enter the code and take the exam papers." if knows_code else "Find the passcode in one of the first-floor rooms."
		Step.EXAMS: return "Find a way out of the school."
		Step.PIN: return "Find a way to unlock the main gate."
		Step.LOCK: return "Use the hair pin at the main gate."
		Step.CUTTER: return "Find a way to cut the fence." if fence_inspected else "Find another way to escape."
		Step.FENCE: return "Use the cutter on the fence." if fence_inspected else "Find another way to escape."
		Step.LADDER: return "Climb down the ladder to escape." if ladder_placed else "Find a way to get down from the fence."
	return "Escape from the school."


func _pick_up(item: String, notice: String) -> void:
	items[item].set_meta(&"owned", true)
	opening._open_inventory()
	_refresh_items()
	opening._notice(notice)


func _remove_item(item: String) -> void:
	items[item].set_meta(&"owned", false)
	_refresh_items()


func _add_item(id: String, slot: int, label: String, tip: String, action := Callable()) -> void:
	var button := Button.new()
	opening._add_item(button, slot, label, tip)
	button.set_meta(&"owned", false)
	items[id] = button
	if action.is_valid():
		button.pressed.connect(action)


func _refresh_items() -> void:
	var bandage: Button = items["bandage"]
	bandage.set_meta(&"owned", bandage_stock > 0)
	bandage.text = "×%d" % bandage_stock if bandage_stock > 1 else ""
	for button: Button in items.values():
		button.visible = button.get_meta(&"owned", false)
	opening._pack_inventory.call_deferred()


func _read_file() -> void:
	if items["file"].get_meta(&"owned", false):
		_view_document("FILE", "STAFF FILE", "Teacher's office keypad\n" + passcode)


func _view_document(art: String, title: String, caption := "") -> void:
	if opening.blocks_room_exit() or hud.transitioning or opening.cinematic:
		return
	_open_panel(Rect2(265, 136, 443, 380), title)
	var mount := PanelContainer.new()
	mount.add_theme_stylebox_override("panel", opening._solid_box(Color("#eeeae0"), Color("#2a2928")))
	panel_content.add_child(mount)
	var illustration := TextureRect.new()
	illustration.custom_minimum_size.y = 220
	illustration.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	illustration.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	illustration.texture = opening.ITEM_ART[art]
	mount.add_child(illustration)
	if not caption.is_empty():
		var detail := Label.new()
		detail.text = caption
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		panel_content.add_child(detail)
	_panel_button(panel_content, "CLOSE", _close_panel)


func _show_keypad() -> void:
	if step != Step.CODE or opening.blocks_room_exit() or hud.transitioning:
		return
	digits = ""
	_open_panel(Rect2(333, 129, 306, 415), "KEYPAD")
	keypad_display = Label.new()
	keypad_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keypad_display.add_theme_font_size_override("font_size", 27)
	keypad_display.text = "— — — —"
	panel_content.add_child(keypad_display)
	var keys := GridContainer.new()
	keys.columns = 3
	panel_content.add_child(keys)
	for number in [1, 2, 3, 4, 5, 6, 7, 8, 9]:
		_panel_button(keys, str(number), _digit.bind(str(number)))
	_panel_button(keys, "CLEAR", _digit.bind(""))
	_panel_button(keys, "0", _digit.bind("0"))
	_panel_button(keys, "ENTER", _check_code)
	_panel_button(panel_content, "CLOSE", _close_panel)


func _digit(value: String) -> void:
	if value.is_empty():
		digits = ""
	elif digits.length() < 4:
		digits += value
	keypad_display.text = digits if not digits.is_empty() else "— — — —"


func _check_code() -> void:
	if not knows_code or digits != passcode:
		digits = ""
		keypad_display.text = "Incorrect"
		return
	_close_panel()
	_clear_room_button()
	opening.hotspot.hide()
	_remove_item("file")
	has_exams = true
	step = Step.EXAMS
	_pick_up("exams", "Exam papers collected. Try the main gate.")
	game.save_checkpoint(Checkpoint.Point.EXAMS)


func _open_panel(rect: Rect2, title: String) -> void:
	panel = PanelContainer.new()
	opening.add_child(panel)
	panel.position = rect.position
	panel.size = rect.size
	var style: StyleBoxFlat = opening._solid_box(Color("#171717"), Color.WHITE)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", style)
	panel_content = VBoxContainer.new()
	panel_content.add_theme_constant_override("separation", 10)
	panel.add_child(panel_content)
	var heading := Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel_content.add_child(heading)
	hud._refresh_return()


func _panel_button(container: Container, label: String, action: Callable) -> void:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size.y = 38
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opening._style_button(button)
	container.add_child(button)
	button.pressed.connect(action)


func _close_panel() -> void:
	panel.hide()
	panel.queue_free()
	panel = null
	keypad_display = null
	hud._refresh_return()


func _make_room_button(label: String, rect: Rect2, action: Callable) -> void:
	_clear_room_button()
	room_button = Button.new()
	opening.add_child(room_button)
	room_button.position = rect.position
	room_button.size = rect.size
	room_button.text = label
	opening._style_button(room_button)
	room_button.pressed.connect(action)


func _clear_room_button() -> void:
	if is_instance_valid(room_button):
		room_button.hide()
		room_button.queue_free()
		room_button = null


func _use_bandage() -> void:
	var indoors: bool = opening.is_recovery_room()
	if bandage_stock > 0 and indoors and opening.stage != opening.Stage.PRAYING:
		if _start_challenge(Challenge.HEAL, 20):
			clockwise = randf() >= 0.5
			laps_left = randi_range(1, 3)
			_rotation_prompt()
	elif bandage_stock > 0 and not indoors:
		opening._notice("You can only use bandages in a room.")


func _use_pin() -> void:
	if step == Step.LOCK and opening.current_room == GATE:
		if _start_challenge(Challenge.PICK, 0):
			lock_angle = 0.0
			lock_width = lerpf(PICK_WIDTH, 0.29, opening.stress())
			lock_target = randf_range(1.0, TAU - 0.5)
			opening.instructions.text = "Press SPACE as the pointer crosses the bold mark."
	elif step == Step.LOCK:
		opening._notice("Use the hair pin at the main gate.")


func _use_cutter() -> void:
	if step == Step.FENCE and opening.current_room == FENCE:
		if _start_challenge(Challenge.CUT, 0):
			opening.instructions.text = "Tap SPACE repeatedly to cut the fence."
	elif step == Step.FENCE:
		opening._notice("The cutter might get through a barrier.")


func _start_challenge(kind: Challenge, initial: float) -> bool:
	var first_treatment: bool = kind == Challenge.HEAL and opening.stage == opening.Stage.TREAT_INJURY
	if blocks_exit() or hud.transitioning or (opening.blocks_room_exit() and not first_treatment):
		return false
	challenge = kind
	if is_instance_valid(room_button):
		room_button.hide()
	opening.status.hide()
	opening.meter.value = initial
	opening.meter.show()
	opening.instructions.show()
	hud._refresh_return()
	return true


func _rotation_prompt() -> void:
	var direction := "CLOCKWISE" if clockwise else "COUNTERCLOCKWISE"
	opening.instructions.text = "Hold left mouse and circle %s." % direction


func _rotation_motion(point: Vector2) -> void:
	var offset := point - HEAL_CENTER
	if absf(offset.length() - HEAL_RADIUS) > 32.0:
		mouse_angle = NAN
		return
	var angle := offset.angle()
	if is_nan(mouse_angle):
		mouse_angle = angle
		return
	var traveled := wrapf(angle - mouse_angle, -PI, PI)
	mouse_angle = angle
	if absf(traveled) > PI / 2.0:
		return
	if absf(traveled) > 0.01:
		idle_turn = 0.0
	traveled *= 1.0 if clockwise else -1.0
	if traveled < 0.0:
		reverse_rotation -= traveled
		if reverse_rotation >= PI / 2.0:
			reverse_rotation = 0.0
			rotation = maxf(0, rotation - PI / 2.0)
			_score(-7)
		return
	reverse_rotation = maxf(0, reverse_rotation - traveled)
	rotation += traveled
	if rotation >= TAU - 0.025:
		rotation = 0
		rotation_time = 0.0
		laps_left -= 1
		game.play_minigame_sound(BANDAGE_SOUNDS.pick_random())
		_score(lerpf(9.0, 7.0, opening.stress()))
		if challenge == Challenge.HEAL and laps_left <= 0:
			clockwise = not clockwise
			laps_left = randi_range(1, 3)
			reverse_rotation = 0.0
			_rotation_prompt()


func _score(points: float) -> void:
	opening.meter.value += points
	if opening.meter.value < 100:
		return
	var finished := challenge
	challenge = Challenge.NONE
	held = false
	opening.meter.hide()
	opening.instructions.hide()
	opening.marks.queue_redraw()
	_clear_room_button()
	match finished:
		Challenge.HEAL:
			bandage_stock -= 1
			_refresh_items()
			opening.health().value += 65
			opening._notice("The bleeding has stopped.")
			if step == Step.BANDAGE:
				opening._portrait(SCARED)
				step = Step.PRAYER
				opening.finish_infirmary_treatment()
			else:
				opening.refresh_condition_portrait()
		Challenge.PICK:
			step = Step.CUTTER
			_remove_item("pin")
			opening._notice("The lock opened, but the gate is bolted from outside. Find another way to escape.")
			game.save_checkpoint(Checkpoint.Point.GATE)
		Challenge.CUT:
			step = Step.LADDER
			route_marks.queue_redraw()
			opening._notice("The fence is open. It’s too far to jump.")
			game.save_checkpoint(Checkpoint.Point.FENCE)
	hud._refresh_return()


func _input(event: InputEvent) -> void:
	if step == Step.INACTIVE or not hud.visible or get_tree().paused:
		return
	if challenge == Challenge.HEAL:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and absf((event.position - HEAL_CENTER).length() - HEAL_RADIUS) > 32.0:
				return
			held = event.pressed
			mouse_angle = (event.position - HEAL_CENTER).angle() if held else NAN
			idle_turn = 0.0
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseMotion and held:
			_rotation_motion(event.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE and challenge in [Challenge.PICK, Challenge.CUT]:
			get_viewport().set_input_as_handled()
			if challenge == Challenge.PICK:
				game.play_minigame_sound(LOCK_PICK_SOUND)
				var correct := absf(wrapf(lock_angle - lock_target, -PI, PI)) <= lock_width
				lock_width = clampf(lock_width * (0.7 if correct else 1.15), MIN_PICK_WIDTH, PI - 0.1)
				_score(lerpf(25.0, 20.0, opening.stress()) if correct else -lerpf(25.0, 30.0, opening.stress()))
			else:
				game.play_minigame_sound(WIRE_CUT_SOUND)
				_score(lerpf(2.8, 2.2, opening.stress()))
		elif is_instance_valid(panel) and is_instance_valid(keypad_display):
			if event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
				_check_code()
			elif event.keycode == KEY_BACKSPACE:
				digits = digits.left(-1)
				keypad_display.text = digits
			elif event.keycode >= KEY_0 and event.keycode <= KEY_9:
				_digit(str(event.keycode - KEY_0))
			else:
				return
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		held = false
		mouse_angle = NAN


func _process(delta: float) -> void:
	if step == Step.INACTIVE or step == Step.ENDING:
		return
	if challenge == Challenge.PICK:
		lock_angle = fposmod(lock_angle + delta * lerpf(4.5, 5.8, opening.stress()), TAU)
	elif challenge == Challenge.CUT:
		opening.meter.value -= lerpf(5.0, 7.0, opening.stress()) * delta
	elif challenge == Challenge.HEAL:
		opening.meter.value -= lerpf(1.0, 3.0, opening.stress()) * delta
		if held:
			idle_turn += delta
			rotation_time += delta
			if idle_turn >= 0.75 or rotation_time >= 3.0:
				idle_turn = 0
				rotation = 0
				rotation_time = 0.0
				_score(-7)
	if challenge != Challenge.NONE:
		opening.marks.queue_redraw()
	if respawn_left > 0.0:
		respawn_left = maxf(respawn_left - delta, 0.0)
		if respawn_left == 0.0:
			_spawn_konna()


func _physics_process(delta: float) -> void:
	var opening_chase: bool = opening.stage == opening.Stage.FIND_INFIRMARY
	if (step == Step.INACTIVE and not opening_chase and not opening.room_pursuit) or step == Step.ENDING or hud.in_room or hud.transitioning or opening.cinematic or game.exiting_room:
		return
	hit_cooldown = maxf(0, hit_cooldown - delta)
	if (opening_chase or ((konna_moves() or opening.room_pursuit) and game.konna.chasing)) and game.konna.visible and hit_cooldown == 0.0 and not damage_pending:
		var distance: float = game.konna.global_position.distance_to(game.player.global_position)
		if distance <= 136.0:
			apply_konna_damage()
	if opening.health().value <= 0 or opening.sanity().value <= 0:
		_end(false)
		return
	if step == Step.LADDER and game.school.current_floor == 2 and Input.is_action_pressed(&"move_down"):
		var local: Vector2 = game.school.to_local(game.player.global_position)
		if absf(local.x - Map.ROOF_FENCE.x) < 75 and local.y >= Map.HEIGHT - 66:
			if carrying:
				opening._notice("Press E to place the ladder first.")
			else:
				_end(ladder_placed, not ladder_placed)


func apply_konna_damage(play_slash := true) -> void:
	if play_slash:
		damage_pending = true
		game.slash_audio.play()
		await get_tree().create_timer(game.slash_audio.stream.get_length(), false).timeout
		damage_pending = false
		if step == Step.ENDING:
			return
	hit_cooldown = 0.85
	opening.health().value -= 16
	opening.sanity().value -= 20
	opening.refresh_condition_portrait()
	game.damage_audio.play()
	opening._notice("Konna caught you. Run!")
	if play_slash and (opening.health().value <= 0 or opening.sanity().value <= 0):
		_end(false)


func interrupt_room_activity() -> void:
	if is_instance_valid(panel):
		_close_panel()
	if challenge == Challenge.NONE:
		return
	challenge = Challenge.NONE
	held = false
	rotation = 0.0
	reverse_rotation = 0.0
	rotation_time = 0.0
	mouse_angle = NAN
	if is_instance_valid(room_button):
		room_button.show()


func hall_interact() -> bool:
	if step < Step.CUTTER or step >= Step.ENDING:
		return false
	var point: Vector2 = game.school.to_local(game.player.global_position)
	var floor_index: int = game.school.current_floor
	var near_fence := floor_index == 2 and point.distance_to(Map.ROOF_FENCE) <= 155.0
	if carrying:
		carrying = false
		game.player.speed_multiplier = 1.0
		ladder_floor = floor_index
		if near_fence and step == Step.LADDER:
			ladder_placed = true
			ladder_position = Map.ROOF_FENCE
			ladder_vertical = true
			ladder.flip_h = false
			ladder.flip_v = false
			game.play_minigame_sound(LADDER_PLACE_SOUND)
			opening._notice("Ladder placed. Walk down to escape.")
		else:
			ladder_position = point
		_update_ladder()
		return true
	if step >= Step.FENCE and not ladder_placed and floor_index == ladder_floor and point.distance_to(ladder_position) <= 83.0:
		carrying = true
		game.player.speed_multiplier = 0.5
		opening._notice("Carrying the ladder. Press E to put it down.")
		_update_ladder()
		return true
	if not near_fence:
		return false
	if step in [Step.CUTTER, Step.FENCE]:
		for portal: Dictionary in game.school.portals:
			if portal["title"] == FENCE:
				game._activate_portal(portal, floor_index)
				return true
	opening._notice("Walk down to escape." if ladder_placed else "Find a way to get down safely.")
	return true


func _update_ladder() -> void:
	ladder.visible = step in [Step.FENCE, Step.LADDER] and (carrying or game.school.current_floor == ladder_floor)
	if not ladder.visible:
		return
	if carrying:
		var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if not movement.is_zero_approx():
			carry_direction = movement.normalized()
			ladder_vertical = not is_zero_approx(movement.y)
			ladder.flip_h = movement.x < 0.0
			ladder.flip_v = movement.y < 0.0
		ladder.global_position = game.player.global_position - carry_direction * 110.0
	else:
		ladder.global_position = game.school.to_global(ladder_position)
	ladder.texture = vertical_art if ladder_vertical else horizontal_art
	var image_size := ladder.texture.get_size()
	ladder.scale = Vector2.ONE * (178.0 / maxf(image_size.x, image_size.y))


func _crop_ladder(texture: Texture2D) -> AtlasTexture:
	var crop := AtlasTexture.new()
	crop.atlas = texture
	crop.region = Rect2(texture.get_image().get_used_rect())
	return crop


func _end(safe: bool, fell: bool = false) -> void:
	if step == Step.ENDING:
		return
	step = Step.ENDING
	interrupt_room_activity()
	game.first_chase_audio.stop()
	ending_texture = GOOD if safe else BAD if has_exams else DEATH
	game._set_character_movement(false)
	ladder.hide()
	opening.status.hide()
	route_marks.queue_redraw()
	await hud.transition_to(_show_ending.bind(fell))


func _show_ending(fell: bool) -> void:
	opening.picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	opening.picture.modulate.a = 1.0
	opening._cinematic(ending_texture, Rect2(0, 0, 1280, 720))
	var lines := HEALTH_ENDING_LINES
	match ending_texture:
		GOOD:
			lines = GOOD_ENDING_LINES
		BAD:
			lines = FALL_ENDING_LINES if fell else BAD_ENDING_LINES
		DEATH:
			if opening.health().value > 0.0 and opening.sanity().value <= 0.0:
				lines = SANITY_ENDING_LINES
	opening.show_dialogue(lines, hud._quit_to_main_menu, "MAIN MENU")
	opening.retry_checkpoint.visible = (
		ending_texture != GOOD
		and hud.retry_checkpoint_requested.has_connections()
		and not Checkpoint.read().is_empty()
	)


func _draw_routes() -> void:
	if step == Step.ENDING or not has_exams:
		return
	var floor_index: int = game.school.current_floor
	if floor_index == 0:
		route_marks.draw_rect(Rect2(Map.MAIN_GATE + Vector2(-69, 29), Vector2(138, 12)), Color("#dedede"))
	elif floor_index == 2:
		var center := Map.ROOF_FENCE + Vector2(0, 61)
		if step < Step.LADDER:
			for index in range(-4, 5):
				var point := center + Vector2(index * 16, -20)
				route_marks.draw_line(point, point + Vector2(0, 36), Color("#dedede"), 4)
			route_marks.draw_line(center + Vector2(-70, -14), center + Vector2(70, -14), Color.WHITE, 4)
		else:
			for side in [-1, 1]:
				var bracket := center + Vector2(side * 66, 0)
				route_marks.draw_line(bracket + Vector2(0, -18), bracket + Vector2(0, 12), Color.WHITE, 5)


func _draw_challenge() -> void:
	if challenge not in [Challenge.HEAL, Challenge.PICK]:
		return
	var center := HEAL_CENTER if challenge == Challenge.HEAL else PICK_CENTER
	var radius := HEAL_RADIUS if challenge == Challenge.HEAL else 105.0
	opening.marks.draw_circle(center, radius + 16, Color(0, 0, 0, 0.83), true, -1, true)
	opening.marks.draw_arc(center, radius, 0, TAU, 80, Color("#e6e1d2"), 3, true)
	if challenge == Challenge.PICK:
		opening.marks.draw_arc(center, radius, lock_target - lock_width, lock_target + lock_width, 24, Color.WHITE, 9, true)
		var direction := Vector2.from_angle(lock_angle)
		opening.marks.draw_line(center + direction * (radius - 24), center + direction * (radius + 12), Color("#ff3441"), 6, true)
	else:
		var start := -PI / 2.0
		var end := start + (maxf(rotation, 0.04) if clockwise else -maxf(rotation, 0.04))
		opening.marks.draw_arc(center, radius, start, end, 70, Color("#e3d188"), 8, true)
		var arrow := Vector2.from_angle(start + (0.75 if clockwise else -0.75))
		var along := arrow.rotated(PI / 2.0) * (1 if clockwise else -1)
		var tip := center + arrow * radius
		opening.marks.draw_colored_polygon(PackedVector2Array([tip + along * 14, tip - along * 8 + arrow * 8, tip - along * 8 - arrow * 8]), Color.WHITE)
