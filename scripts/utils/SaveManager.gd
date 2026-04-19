extends RefCounted

# Save slot definitions
const SLOT_MANUAL_1 = 1
const SLOT_MANUAL_2 = 2
const SLOT_MANUAL_3 = 3
const SLOT_AUTO = 99

# Save file path template (Godot user:// directory)
const SAVE_PATH_TEMPLATE = "user://saves/slot_%d.save"

# Metadata class for UI display
class SaveMeta:
	var slot: int
	var timestamp: String
	var playtime_seconds: float
	var scene_id: String
	var recent_text: String
	var variables_snapshot: Dictionary
	
	func _init(s: int, t: String, pt: float, sid: String, rt: String, vs: Dictionary):
		slot = s
		timestamp = t
		playtime_seconds = pt
		scene_id = sid
		recent_text = rt
		variables_snapshot = vs

# Save game progress (async via thread)
static func save_game(slot: int, scene_id: String, variables: Dictionary, recent_text: String, playtime: float) -> void:
	var thread = Thread.new()
	thread.start(_save_thread.bind(slot, scene_id, variables, recent_text, playtime))

static func _save_thread(slot: int, scene_id: String, variables: Dictionary, recent_text: String, playtime: float) -> void:
	var save_path = SAVE_PATH_TEMPLATE % slot
	
	# Ensure save directory exists
	var err = DirAccess.make_dir_recursive_absolute("user://saves")
	if err != OK:
		push_error("[SaveManager] Failed to create save directory: %d" % err)
		return
	
	# Build save data structure
	var save_data = {
		"version": "1.0",
		"timestamp": Time.get_datetime_string_from_system(),
		"playtime_seconds": playtime,
		"scene_id": scene_id,
		"variables": variables,
		"recent_text": recent_text.substr(0, min(100, recent_text.length()))
	}
	
	# Write to file (JSON format for easy debugging)
	var file = FileAccess.open(save_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(save_data, "  "))
		file.close()
		print("[SaveManager] Saved slot %d: %s" % [slot, save_path])
	else:
		push_error("[SaveManager] Failed to open save file for writing: %s" % save_path)

# Load game progress (async callback pattern)
static func load_game(slot: int, on_success: Callable, on_fail: Callable) -> void:
	var save_path = SAVE_PATH_TEMPLATE % slot
	
	if not FileAccess.file_exists(save_path):
		on_fail.call("Save file not found: %s" % save_path)
		return
	
	var thread = Thread.new()
	thread.start(_load_thread.bind(slot, on_success, on_fail))

static func _load_thread(slot: int, on_success: Callable, on_fail: Callable) -> void:
	var save_path = SAVE_PATH_TEMPLATE % slot
	var file = FileAccess.open(save_path, FileAccess.READ)
	
	if not file:
		on_fail.call("Failed to open save file for reading")
		return
	
	var json = JSON.new()
	var parse_error = json.parse(file.get_as_text())
	file.close()
	
	if parse_error != OK:
		on_fail.call("JSON parse error in save file: %d" % parse_error)
		return
	
	var data = json.data
	on_success.call(data)

# Get save metadata for UI (synchronous, for menu display)
static func get_save_meta(slot: int) -> SaveMeta:
	var save_path = SAVE_PATH_TEMPLATE % slot
	
	if not FileAccess.file_exists(save_path):
		return null
	
	var file = FileAccess.open(save_path, FileAccess.READ)
	var json = JSON.new()
	json.parse(file.get_as_text())
	file.close()
	
	var data = json.data
	return SaveMeta.new(
		slot,
		data.get("timestamp", ""),
		data.get("playtime_seconds", 0.0),
		data.get("scene_id", ""),
		data.get("recent_text", ""),
		data.get("variables", {})
	)

# Delete a save slot
static func delete_save(slot: int) -> bool:
	var save_path = SAVE_PATH_TEMPLATE % slot
	if FileAccess.file_exists(save_path):
		return DirAccess.remove_absolute(save_path) == OK
	return false

# List all existing save slots
static func list_saves() -> Array:
	var saves = []
	for slot in [SLOT_MANUAL_1, SLOT_MANUAL_2, SLOT_MANUAL_3, SLOT_AUTO]:
		var meta = get_save_meta(slot)
		if meta:
			saves.append(meta)
	return saves
