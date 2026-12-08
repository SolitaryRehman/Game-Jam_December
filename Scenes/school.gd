extends Node2D

signal portal_entered(body: Node2D, portal: Dictionary, source_floor: int)

const FLOOR_TILE := preload("res://Assets/Tiles/floor.png")
const LOCKER_TILE := preload("res://Assets/Tiles/locker floor.png")
const ROOF_TILE := preload("res://Assets/Tiles/roof floor.png")
const STAIR_TILE := preload("res://Assets/Tiles/stairs.png")
const WALL_TILE := preload("res://Assets/Tiles/wall.png")
const DOOR := preload("res://Scenes/door.tscn")
const DOOR_COLLISION_LAYER := 2
const FLOOR_NAMES: Array[String] = ["GROUND FLOOR", "FIRST FLOOR", "ROOFTOP"]
const WING_WIDTH := 600
const WIDTH := 3429
const COURTYARD_END := 1686
const DOOR_FRAME_TOP := COURTYARD_END - 24.0
const HEIGHT := 2286
const LOCKER_HALL := Rect2(1257, HEIGHT, 1100, 320)
const ENTRANCE := Rect2(LOCKER_HALL.position.x + 190, LOCKER_HALL.end.y, 720, 170)
const MAIN_GATE := Vector2(1807, ENTRANCE.end.y - 60)
const ROOF_FENCE := Vector2(WIDTH / 2.0, HEIGHT - 110)
const GROUND_FRONT := [
	Vector2(0, HEIGHT), LOCKER_HALL.position,
	Vector2(LOCKER_HALL.position.x, LOCKER_HALL.end.y), ENTRANCE.position,
	Vector2(ENTRANCE.position.x, ENTRANCE.end.y), ENTRANCE.end,
	Vector2(ENTRANCE.end.x, ENTRANCE.position.y), LOCKER_HALL.end,
	Vector2(LOCKER_HALL.end.x, HEIGHT), Vector2(WIDTH, HEIGHT),
]
const STAIR_Y := 105.0
const STAIR_WIDTH := 112.0
const LANDING_Y := 225.0
const CROSS_HALL_Y := COURTYARD_END + 180.0
const WING_MIDPOINT := WING_WIDTH / 2.0
const UPPER_WALL_DOOR_Y := COURTYARD_END + 120.0

const FLOOR_SECTIONS := [
	Rect2(0, 0, WING_WIDTH, COURTYARD_END),
	Rect2(WIDTH - WING_WIDTH, 0, WING_WIDTH, COURTYARD_END),
	Rect2(0, COURTYARD_END, WIDTH, HEIGHT - COURTYARD_END),
]
const WALLS := [
	Rect2(-14, -14, 28, HEIGHT + 28),
	Rect2(WIDTH - 14, -14, 28, HEIGHT + 28),
	Rect2(-14, -14, WING_WIDTH + 28, 28),
	Rect2(WIDTH - WING_WIDTH - 14, -14, WING_WIDTH + 28, 28),
	Rect2(WING_WIDTH - 14, -14, 28, COURTYARD_END + 28),
	Rect2(WIDTH - WING_WIDTH - 14, -14, 28, COURTYARD_END + 28),
]
const CROSS_WALL := Rect2(WING_WIDTH - 14, COURTYARD_END - 18, WIDTH - 2 * WING_WIDTH + 28, 72)
const LEFT_OUTSIDE := 76
const LEFT_INSIDE := WING_WIDTH - 76
const RIGHT_OUTSIDE := WIDTH - 76
const RIGHT_INSIDE := WIDTH - WING_WIDTH + 76

# Each entrance has a title, still image, trigger center, and direction into the hallway.
const ROOMS := [
	[
		["PRINCIPAL'S OFFICE", "principal.jpg", Vector2(LEFT_OUTSIDE, 743), Vector2.RIGHT],
		["CLASSROOM 1", "Class.jpg", Vector2(LEFT_INSIDE, 1107), Vector2.LEFT],
		["CLASSROOM 2", "class2.jpg", Vector2(RIGHT_INSIDE, 1107), Vector2.RIGHT],
		["INFIRMARY", "inf.jpg", Vector2(RIGHT_OUTSIDE, 743), Vector2.LEFT],
	], [
		["TEACHER'S OFFICE", "teacher office.jpg", Vector2(LEFT_OUTSIDE, 743), Vector2.RIGHT],
		["CLASSROOM 3", "Class.jpg", Vector2(LEFT_INSIDE, 1107), Vector2.LEFT],
		["CLASSROOM 4", "class2.jpg", Vector2(RIGHT_INSIDE, 1107), Vector2.RIGHT],
		["LIBRARY", "lib.jpg", Vector2(RIGHT_OUTSIDE, 743), Vector2.LEFT],
		["BATHROOM", "BTHROOM.jpg", Vector2(1064, UPPER_WALL_DOOR_Y), Vector2.DOWN],
		["STORAGE ROOM", "storage room.jpg", Vector2(WIDTH / 2.0, UPPER_WALL_DOOR_Y), Vector2.DOWN],
		["TEACHER'S LOUNGE", "teachroom.jpg", Vector2(2364, UPPER_WALL_DOOR_Y), Vector2.DOWN],
	], [],
]

var current_floor: int = 0
var portals: Array[Dictionary] = []
var doors: Array[CharacterBody2D] = []
var entrances: Node2D
var floor_layer: Node2D
var front_walls: Array[Rect2] = []
var story_routes := false


func _ready() -> void:
	# Keep the tiled floor in world-sized pixels while the school geometry scales.
	floor_layer = Node2D.new()
	floor_layer.top_level = true
	floor_layer.z_as_relative = false
	floor_layer.z_index = z_index - 1
	add_child(floor_layer)
	floor_layer.global_transform = Transform2D(global_rotation, global_position)
	floor_layer.draw.connect(_draw_floor)

	var boundary := StaticBody2D.new()
	boundary.name = "Walls"
	add_child(boundary)
	for wall: Rect2 in WALLS + [CROSS_WALL]:
		boundary.add_child(_rectangle(wall))
	show_floor(0)


func show_floor(floor_index: int) -> void:
	current_floor = floor_index
	portals.clear()
	doors.clear()
	if entrances:
		remove_child(entrances)
		entrances.queue_free()
	entrances = Node2D.new()
	entrances.name = "Entrances"
	add_child(entrances)
	front_walls.clear()
	var front := GROUND_FRONT if floor_index == 0 else [Vector2(0, HEIGHT), Vector2(WIDTH, HEIGHT)]
	var boundary := StaticBody2D.new()
	boundary.name = "FrontWalls"
	entrances.add_child(boundary)
	for index in range(1, front.size()):
		var wall := Rect2(front[index - 1], front[index] - front[index - 1]).abs().grow(14.0)
		front_walls.append(wall)
		boundary.add_child(_rectangle(wall))

	var feet_offset := Vector2(0, 48.0 / global_scale.y)
	for room: Array in ROOMS[floor_index]:
		var center: Vector2 = room[2]
		var inward: Vector2 = room[3]
		var size := Vector2(108, 156) if inward.x != 0 else Vector2(172, 84)
		var portal := {
			"title": room[0],
			"image": "res://Assets/Backgrounds/" + room[1],
			"bounds": Rect2(center - size / 2.0, size),
			"landing": center + inward * 160.0 - feet_offset,
		}
		var door := DOOR.instantiate() as CharacterBody2D
		door.position = center
		door.collision_layer = 0
		door.set_collision_layer_value(DOOR_COLLISION_LAYER, true)
		door.collision_mask = 0
		entrances.add_child(door)
		door.configure(inward)
		if inward == Vector2.DOWN:
			door.clip_behind_lintel(to_global(Vector2(center.x, DOOR_FRAME_TOP)).y)
		portal["door"] = door
		portals.append(portal)
		door.entered.connect(_on_body_entered.bind(portal, current_floor))
		doors.append(door)

	if floor_index == 0 and story_routes:
		_add_portal({
			"title": "MAIN GATE",
			"image": "res://Assets/Backgrounds/lock.jpg",
			"bounds": Rect2(MAIN_GATE - Vector2(93, 35), Vector2(186, 70)),
			"landing": MAIN_GATE - Vector2(0, 130),
		})
	if floor_index == 2:
		_add_portal({
			"title": "ROOFTOP EDGE",
			"image": "res://Assets/Backgrounds/roof.jpg",
			"bounds": Rect2(WIDTH / 2.0 - 86, HEIGHT - 162, 172, 84),
			"landing": Vector2(WIDTH / 2.0, HEIGHT - 280) - feet_offset,
		})

	for wing_start in [0, WIDTH - WING_WIDTH]:
		if floor_index > 0:
			_add_stair(wing_start, -1)
		if floor_index < FLOOR_NAMES.size() - 1:
			_add_stair(wing_start, 1)
	floor_layer.queue_redraw()
	queue_redraw()


func random_patrol_point() -> Vector2:
	match randi_range(0, 2):
		0:
			return Vector2(randf_range(160, WING_WIDTH - 160), randf_range(265, COURTYARD_END - 100))
		1:
			return Vector2(randf_range(WIDTH - WING_WIDTH + 160, WIDTH - 160), randf_range(265, COURTYARD_END - 100))
		_:
			return Vector2(randf_range(200, WIDTH - 200), randf_range(CROSS_HALL_Y, HEIGHT - 130))


func nearby_room(body: Node2D) -> Dictionary:
	var nearest: Dictionary
	var best_distance := INF
	for portal in portals:
		var door := portal.get("door") as CharacterBody2D
		if door == null:
			continue
		var distance := body.global_position.distance_squared_to(door.global_position)
		if distance < best_distance and door.can_open(body):
			nearest = portal
			best_distance = distance
	return nearest


func _add_stair(wing_start: int, change: int) -> void:
	var up := change > 0
	var wing_center := wing_start + WING_MIDPOINT
	var lane_offset := 147.0 if up else -147.0
	var destination := FLOOR_NAMES[current_floor + change].trim_suffix(" FLOOR")
	_add_portal({
		"title": ("UP  /  " if up else "DOWN  /  ") + destination,
		"floor": current_floor + change,
		"bounds": Rect2(wing_center + lane_offset - STAIR_WIDTH / 2.0, STAIR_Y - 54, STAIR_WIDTH, 108),
		"landing": Vector2(wing_center - lane_offset, LANDING_Y),
	})


func _add_portal(portal: Dictionary) -> void:
	portals.append(portal)
	var area := Area2D.new()
	area.collision_layer = 0
	area.monitorable = false
	area.add_child(_rectangle(portal["bounds"]))
	area.body_entered.connect(_on_body_entered.bind(portal, current_floor))
	entrances.add_child(area)


func _rectangle(rect: Rect2) -> CollisionShape2D:
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collision := CollisionShape2D.new()
	collision.position = rect.get_center()
	collision.shape = shape
	return collision


func _on_body_entered(body: Node2D, portal: Dictionary, source_floor: int) -> void:
	portal_entered.emit(body, portal, source_floor)


func chase_waypoint(from: Vector2, to: Vector2) -> Vector2:
	if current_floor == 0:
		if from.y >= ENTRANCE.position.y and to.y < ENTRANCE.position.y:
			return Vector2(MAIN_GATE.x, ENTRANCE.position.y - 85)
		if from.y >= HEIGHT and to.y < HEIGHT:
			return Vector2(MAIN_GATE.x, HEIGHT - 100)
		if to.y >= ENTRANCE.position.y and from.y >= HEIGHT and from.y < ENTRANCE.position.y and absf(from.x - MAIN_GATE.x) > 260:
			return Vector2(MAIN_GATE.x, ENTRANCE.position.y - 85)
		if to.y >= HEIGHT and from.y >= CROSS_HALL_Y and from.y < HEIGHT and absf(from.x - MAIN_GATE.x) > 390:
			return Vector2(MAIN_GATE.x, HEIGHT - 100)
	var from_wing := _upper_wing(from)
	var to_wing := _upper_wing(to)
	if from_wing == to_wing:
		return to
	if from_wing != 0:
		return Vector2(WING_MIDPOINT if from_wing < 0 else WIDTH - WING_MIDPOINT, CROSS_HALL_Y + 25)
	if to_wing == 0 or (to_wing < 0 and from.x < WING_WIDTH - 120) or (to_wing > 0 and from.x > WIDTH - WING_WIDTH + 120):
		return to
	return Vector2(WING_MIDPOINT if to_wing < 0 else WIDTH - WING_MIDPOINT, CROSS_HALL_Y + 25)


func _upper_wing(point: Vector2) -> int:
	if point.y >= CROSS_HALL_Y:
		return 0
	if point.x < WING_WIDTH:
		return -1
	if point.x > WIDTH - WING_WIDTH:
		return 1
	return 0


func _draw_floor() -> void:
	var tile_scale := global_scale
	var backdrop := Rect2(Vector2(-1600, -1000) * tile_scale, Vector2(WIDTH + 3200, HEIGHT + 2000) * tile_scale)
	floor_layer.draw_rect(backdrop, Color("#0d0d0d"))
	var tile := ROOF_TILE if current_floor == 2 else FLOOR_TILE
	for section: Rect2 in FLOOR_SECTIONS:
		floor_layer.draw_texture_rect(tile, Rect2(section.position * tile_scale, section.size * tile_scale), true, Color("#737373"))
	if current_floor == 0:
		var locker := LOCKER_HALL.grow_individual(0, 90, 0, 0)
		for section: Rect2 in [locker, ENTRANCE]:
			floor_layer.draw_texture_rect(LOCKER_TILE, Rect2(section.position * tile_scale, section.size * tile_scale), true, Color("#919191"))


func _draw() -> void:
	for wall: Rect2 in WALLS:
		_draw_wall(wall)
	for wall in front_walls:
		_draw_wall(wall)
	_draw_cross_wall()
	for portal: Dictionary in portals:
		_draw_portal(portal)


func _draw_wall(wall: Rect2) -> void:
	draw_rect(wall, Color("#151515"))
	draw_rect(wall.grow(-3), Color("#bdbdbd"), false, 2.0)
	draw_rect(wall.grow(-8), Color("#5e5e5e"), false, 3.0)


func _draw_cross_wall() -> void:
	_draw_wall_face(CROSS_WALL.position.x, CROSS_WALL.end.x)
	if current_floor == 1:
		for room: Array in ROOMS[1]:
			if room[3] == Vector2.DOWN:
				_draw_door_frame(room[2].x)


func _draw_door_frame(x: float) -> void:
	var top := DOOR_FRAME_TOP
	var bottom := CROSS_WALL.end.y + 21.0
	var height := bottom - top
	draw_rect(Rect2(x - 34, top, 68, height), Color("#141414"))
	draw_rect(Rect2(x - 36, top, 10, height), Color("#535353"))
	draw_rect(Rect2(x + 27, top, 9, height), Color("#535353"))
	draw_rect(Rect2(x - 36, top, 72, 5), Color("#787878"))


func _draw_wall_face(left: float, right: float) -> void:
	var top := CROSS_WALL.position.y - 20.0
	var foot := CROSS_WALL.end.y + 16.0
	draw_rect(Rect2(left + 8, foot, right - left, 15), Color(0.0, 0.0, 0.0, 0.45))
	draw_colored_polygon(PackedVector2Array([
		Vector2(left + 8, top - 15), Vector2(right + 8, top - 15),
		Vector2(right, top), Vector2(left, top),
	]), Color("#b6b6b6"))
	draw_line(Vector2(left, top), Vector2(right, top), Color("#ededed"), 3.0)
	var source := Rect2(Vector2(13, 13), WALL_TILE.get_size() - Vector2(26, 26))
	for x in range(int(left), int(right), 260):
		var width := minf(260, right - x)
		var crop := Rect2(source.position, Vector2(source.size.x * width / 260.0, source.size.y))
		draw_texture_rect_region(WALL_TILE, Rect2(x, top + 2, width, foot - top - 2), crop, Color("#b8b8b8"))
	draw_line(Vector2(left, foot), Vector2(right, foot), Color("#212121"), 5.0)


func _draw_portal(portal: Dictionary) -> void:
	if story_routes and portal["title"] in ["ROOFTOP EDGE", "MAIN GATE"]:
		return
	var bounds: Rect2 = portal["bounds"]
	var stairs := portal.has("floor")
	if stairs:
		_draw_stairs(bounds, portal["floor"] > current_floor)
	elif not portal.has("door"):
		draw_rect(bounds, Color("#171717"))
		draw_rect(bounds, Color("#f2f2f2"), false, 3.0)

	var font := ThemeDB.fallback_font
	var title: String = portal["title"]
	var font_size := 14 if stairs else 19
	var text_size := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var label_y := bounds.end.y + (36.0 if stairs else 24.0)
	var text_position := Vector2(clampf(bounds.get_center().x - text_size.x / 2.0, 18, WIDTH - text_size.x - 18), label_y)
	if stairs:
		draw_string(font, text_position + Vector2(1, 1), title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#141414"))
		draw_string(font, text_position, title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#eeeeee"))
		return
	draw_rect(Rect2(text_position + Vector2(-7, -22), Vector2(text_size.x + 14, 28)), Color("#141414"))
	draw_string(font, text_position, title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)


func _draw_stairs(bounds: Rect2, up: bool) -> void:
	var top := WALLS[2].end.y
	var bottom := bounds.end.y + 6.0
	var flight := Rect2(bounds.position.x, top, bounds.size.x, bottom - top)
	var steps := flight.grow_individual(-5, 0, -5, 0)
	var source := Rect2(Vector2(8, 0), STAIR_TILE.get_size() - Vector2(16, 0))
	draw_rect(flight, Color("#3b3b3b"))
	draw_texture_rect_region(STAIR_TILE, steps, source, Color("#828282"))
	var shade := Color(0.0, 0.0, 0.0, 0.48)
	var clear := Color(0.0, 0.0, 0.0, 0.0)
	var top_shade := clear if up else shade
	var bottom_shade := shade if up else clear
	draw_polygon(PackedVector2Array([
		steps.position, Vector2(steps.end.x, steps.position.y),
		steps.end, Vector2(steps.position.x, steps.end.y),
	]), PackedColorArray([top_shade, top_shade, bottom_shade, bottom_shade]))
	var threshold := Rect2(flight.position.x, bottom, flight.size.x, 7)
	draw_rect(threshold, Color("#494949"))
	draw_line(threshold.position + Vector2(0, 1), Vector2(threshold.end.x, bottom + 1), Color("#777777"), 2)
