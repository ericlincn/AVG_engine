# HistoryManager.gd
# Handles dialogue history (Backlog) for AVGEngine
# Phase 3.1: 历史记录系统

extends RefCounted

# History entry structure
class HistoryEntry:
	var speaker: String
	var text: String
	var timestamp: float
	var scene_id: String
	var node_id: String
	var tags: Array  # Store <slot> tags for reference, but don't re-trigger effects
	
	func _init(spk: String, txt: String, ts: float, sid: String, nid: String, tg: Array):
		speaker = spk
		text = txt
		timestamp = ts
		scene_id = sid
		node_id = nid
		tags = tg

# Configuration
const MAX_HISTORY_ENTRIES = 200  # Keep last 200 entries

# Internal storage
var _history: Array[HistoryEntry] = []
var _is_replaying: bool = false  # True when viewing backlog, prevents effect re-trigger

# Add a new dialogue entry to history
static func add_entry(speaker: String, text: String, scene_id: String, node_id: String, tags: Array = []) -> void:
	var entry = HistoryEntry.new(
		speaker,
		text,
		Time.get_unix_time_from_system(),
		scene_id,
		node_id,
		tags.duplicate(true)
	)
	_history.append(entry)
	
	# Trim if exceeding max
	if _history.size() > MAX_HISTORY_ENTRIES:
		_history.pop_front()

# Get history entries (for UI display)
static func get_history(count: int = -1) -> Array[HistoryEntry]:
	if count < 0 or count >= _history.size():
		return _history.duplicate()
	return _history.slice(-count)

# Clear history (new game)
static func clear() -> void:
	_history.clear()

# Check if currently replaying history (to skip effects)
static func is_replaying() -> bool:
	return _is_replaying

# Set replay mode (called by Backlog UI)
static func set_replaying(active: bool) -> void:
	_is_replaying = active

# Get entry by index (for scrolling)
static func get_entry(index: int) -> HistoryEntry:
	if index < 0 or index >= _history.size():
		return null
	return _history[index]

# Get total entry count
static func get_count() -> int:
	return _history.size()
