extends RefCounted
class_name SaveManager

const SAVE_PATH := "user://project61_save_v1.json"
const SCHEMA_VERSION := 2

static func write_snapshot(snapshot: Dictionary) -> bool:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(snapshot, "\t"))
	file.close()
	return true

static func read_snapshot() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return {}
	if parsed.get("schema_version", -1) == 1:
		var positions: Dictionary = parsed.get("positions", {})
		parsed["routines"] = {
			"past": {"position": positions.get("past", [130, 420]), "waypoint_index": 1, "wait_remaining": 0.0},
			"present": {"position": positions.get("present", [110, 420]), "waypoint_index": 1, "wait_remaining": 0.0}}
		parsed["schema_version"] = SCHEMA_VERSION
	if parsed.get("schema_version", -1) != SCHEMA_VERSION:
		return {}
	return parsed
