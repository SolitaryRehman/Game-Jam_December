extends Node2D

signal portal_entered(body: Node2D, portal: Dictionary, source_floor: int)

const FLOOR_TILE := preload("res://Assets/Tiles/floor.png")
const LOCKER_TILE := preload("res://Assets/Tiles/locker floor.png")
const FLOOR_NAMES: Array[String] = ["GROUND FLOOR", "FIRST FLOOR", "ROOFTOP"]
const WING_WIDTH := 420
const WIDTH := 2400
const COURTYARD_END := 1180
const HEIGHT := 1600
const STAIR_Y := 105.0
const LANDING_Y := 225.0
const CROSS_HALL_Y := 1360.0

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
	Rect2(-14, HEIGHT - 14, WIDTH + 28, 28),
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
		["PRINCIPAL'S OFFICE", "principal.jpg", Vector2(LEFT_OUTSIDE, 520), Vector2.RIGHT],
		["CLASSROOM 1", "Class.jpg", Vector2(LEFT_INSIDE, 775), Vector2.LEFT],
		["CLASSROOM 2", "Class.jpg", Vector2(RIGHT_INSIDE, 775), Vector2.RIGHT],
		["LIBRARY", "lib.jpg", Vector2(RIGHT_OUTSIDE, 520), Vector2.LEFT],
		["LOCKER HALL", "LOVKER.jpg", Vector2(1080, 1480), Vector2.UP],
		["MAIN GATE", "outside.jpg", Vector2(1470, 1480), Vector2.UP],
	], [
		["TEACHER'S OFFICE", "teachroom.jpg", Vector2(LEFT_OUTSIDE, 520), Vector2.RIGHT],
		["CLASSROOM 3", "Class.jpg", Vector2(LEFT_INSIDE, 775), Vector2.LEFT],
		["CLASSROOM 4", "Class.jpg", Vector2(RIGHT_INSIDE, 775), Vector2.RIGHT],
		["INFIRMARY", "inf.jpg", Vector2(RIGHT_OUTSIDE, 520), Vector2.LEFT],
		["BATHROOM", "BTHROOM.jpg", Vector2(745, 1300), Vector2.DOWN],
		["COMMON ROOM", "Class.jpg", Vector2(1200, 1300), Vector2.DOWN],
		["TEACHER'S LOUNGE", "teachroom.jpg", Vector2(1655, 1300), Vector2.DOWN],
	], [
		["STORAGE", "roof.jpg", Vector2(LEFT_OUTSIDE, 520), Vector2.RIGHT],
		["ROOFTOP EDGE", "roof.jpg", Vector2(1200, 1480), Vector2.UP],
	],
]

var current_floor: int = 0
var portals: Array[Dictionary] = []
var entrances: Node2D


func _ready() -> void:
	var boundary := StaticBody2D.new()
	boundary.name = "Walls"
	add_child(boundary)
	for wall: Rect2 in WALLS + [CROSS_WALL]:
		boundary.add_child(_rectangle(wall))
	show_floor(0)


func show_floor(floor_index: int) -> void:
	current_floor = floor_index
	portals.clear()
	if entrances:
		remove_child(entrances)
		entrances.queue_free()
	entrances = Node2D.new()
	entrances.name = "Entrances"
	add_child(entrances)

	for room: Array in ROOMS[floor_index]:
		var center: Vector2 = room[2]
		var inward: Vector2 = room[3]
		var size := Vector2(108, 156) if inward.x != 0 else Vector2(172, 84)
		_add_portal({
			"title": room[0],
			"image": "res://Assets/Backgrounds/" + room[1],
			"bounds": Rect2(center - size / 2.0, size),
			"landing": center + inward * 160.0 - Vector2(0, 48),
		})

	for wing_start in [0, WIDTH - WING_WIDTH]:
		if floor_index > 0:
			_add_stair(wing_start, -1)
		if floor_index < FLOOR_NAMES.size() - 1:
			_add_stair(wing_start, 1)
	queue_redraw()


func _add_stair(wing_start: int, change: int) -> void:
	var up := change > 0
	var x := wing_start + (313 if up else 107)
	var arrival_x := wing_start + (107 if up else 313)
	var destination := FLOOR_NAMES[current_floor + change].trim_suffix(" FLOOR")
	_add_portal({
		"title": ("UP  /  " if up else "DOWN  /  ") + destination,
		"floor": current_floor + change,
		"bounds": Rect2(x - 82, STAIR_Y - 54, 164, 108),
		"landing": Vector2(arrival_x, LANDING_Y),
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
	var from_wing := _upper_wing(from)
	var to_wing := _upper_wing(to)
	if from_wing == to_wing:
		return to
	if from_wing != 0:
		return Vector2(210 if from_wing < 0 else 2190, CROSS_HALL_Y + 25)
	if to_wing == 0 or (to_wing < 0 and from.x < 300) or (to_wing > 0 and from.x > 2100):
		return to
	return Vector2(210 if to_wing < 0 else 2190, CROSS_HALL_Y + 25)


func _upper_wing(point: Vector2) -> int:
	if point.y >= CROSS_HALL_Y:
		return 0
	if point.x < WING_WIDTH:
		return -1
	if point.x > WIDTH - WING_WIDTH:
		return 1
	return 0


func _draw() -> void:
	draw_rect(Rect2(-1600, -1000, WIDTH + 3200, HEIGHT + 2000), Color("#0d0d0d"))
	for section: Rect2 in FLOOR_SECTIONS:
		draw_texture_rect(FLOOR_TILE, section, true, Color("#737373"))
	if current_floor == 0:
		draw_texture_rect(LOCKER_TILE, Rect2(880, 1236, 770, 350), true, Color("#919191"))

	for wall: Rect2 in WALLS:
		_draw_wall(wall)
	_draw_cross_wall()
	for portal: Dictionary in portals:
		_draw_portal(portal)


func _draw_wall(wall: Rect2) -> void:
	draw_rect(wall, Color("#151515"))
	draw_rect(wall.grow(-3), Color("#bdbdbd"), false, 2.0)
	draw_rect(wall.grow(-8), Color("#5e5e5e"), false, 3.0)


func _draw_cross_wall() -> void:
	draw_rect(CROSS_WALL, Color("#242424"))
	draw_rect(Rect2(CROSS_WALL.position + Vector2(0, 2), Vector2(CROSS_WALL.size.x, 9)), Color("#d6d6d6"))
	draw_rect(Rect2(CROSS_WALL.position + Vector2(5, 12), Vector2(CROSS_WALL.size.x - 10, 48)), Color("#505050"))
	for x in range(int(CROSS_WALL.position.x) + 10, int(CROSS_WALL.end.x) - 24, 36):
		draw_rect(Rect2(x, CROSS_WALL.position.y + 15, 30, 40), Color("#6b6b6b"), false, 2.0)
	draw_line(Vector2(CROSS_WALL.position.x, CROSS_WALL.end.y - 5), Vector2(CROSS_WALL.end.x, CROSS_WALL.end.y - 5), Color("#d6d6d6"), 4.0)


func _draw_portal(portal: Dictionary) -> void:
	var bounds: Rect2 = portal["bounds"]
	var stairs := portal.has("floor")
	var plate := bounds if stairs else Rect2(bounds.get_center() - Vector2(48, 42), Vector2(96, 84))
	draw_rect(plate, Color("#171717"))
	draw_rect(plate, Color("#f2f2f2"), false, 3.0)
	if stairs:
		for y in range(int(plate.position.y) + 14, int(plate.end.y) - 10, 14):
			draw_line(Vector2(plate.position.x + 12, y), Vector2(plate.end.x - 12, y), Color("#a5a5a5"), 3.0)
	else:
		draw_rect(plate.grow(-9), Color("#6c6c6c"), false, 2.0)
		draw_circle(plate.get_center() + Vector2(26, 0), 4.0, Color.WHITE)

	var font := ThemeDB.fallback_font
	var title: String = portal["title"]
	var font_size := 19
	var text_size := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var label_y := plate.position.y + 25 if stairs else plate.end.y + 30
	var text_position := Vector2(clampf(plate.get_center().x - text_size.x / 2.0, 18, WIDTH - text_size.x - 18), label_y)
	draw_rect(Rect2(text_position + Vector2(-7, -22), Vector2(text_size.x + 14, 28)), Color("#141414"))
	draw_string(font, text_position, title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
