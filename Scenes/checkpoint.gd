extends RefCounted

enum Point { HALLWAY = 1, KEY = 2, INFIRMARY = 3, KEYPAD = 4, EXAMS = 5, GATE = 6, FENCE = 7 }

const SAVE_PATH := "user://checkpoint.cfg"
const VERSION := 1
const ROOMS := {
	Point.KEY: [0, "PRINCIPAL'S OFFICE"],
	Point.INFIRMARY: [0, "INFIRMARY"],
	Point.KEYPAD: [1, "TEACHER'S OFFICE"],
	Point.EXAMS: [1, "TEACHER'S OFFICE"],
	Point.GATE: [0, "MAIN GATE"],
	Point.FENCE: [2, "ROOFTOP EDGE"],
}


static func read() -> Dictionary:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK or config.get_value("game", "version", 0) != VERSION:
		return {}
	var data: Variant = config.get_value("game", "checkpoint", {})
	if not data is Dictionary:
		return {}
	var point: Variant = data.get("point")
	if point != Point.HALLWAY and not ROOMS.has(point):
		return {}
	for field in ["health", "sanity"]:
		var value: Variant = data.get(field)
		if not (value is float or value is int) or not is_finite(float(value)) or value <= 0 or value > 100:
			return {}
	if not data.get("inventory") is Array or not data.get("passcode", "") is String:
		return {}
	if point >= Point.INFIRMARY and (data.get("passcode", "").length() != 4 or not data["passcode"].is_valid_int()):
		return {}
	return data


static func write(data: Dictionary) -> Error:
	var config := ConfigFile.new()
	config.set_value("game", "version", VERSION)
	config.set_value("game", "checkpoint", data)
	var temporary := SAVE_PATH + ".tmp"
	var result := config.save(temporary)
	if result != OK:
		return result
	return DirAccess.rename_absolute(temporary, SAVE_PATH)
