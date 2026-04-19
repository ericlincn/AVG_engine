extends Node

var designSize:Vector2 = Vector2(ProjectSettings.get_setting("display/window/size/viewport_width"), ProjectSettings.get_setting("display/window/size/viewport_height"))

var viewportSize:Vector2 = Vector2.ZERO

# 全局loader
var loader:QueueLoader = null

# 音效tags
var soundTags:Array

var transitionPattern:String = "res://res/shader_images/squares.png"

var game_node:Node = self

signal playerDataChange(data:SaveResource)
var data_applied:bool = true
var _player_data:SaveResource = SaveResource.new()
var playerData:SaveResource:
	get:
		return _player_data
	set(data):
		_player_data = data
		playerDataChange.emit(_player_data)

var auto_play:bool = false

# 角色名字，描述数据
var roles:Array

# ================= Phase 1: Global Variable System =================
# Store game flags and values (e.g., love=50, has_key=true, energy_full=false)
var game_variables: Dictionary = {}

# Signal emitted when a variable changes (optional, for UI updates like love meter)
signal variable_changed(name: String, value: Variant)

func set_var(name: String, value: Variant) -> void:
	"""Set a global game variable and emit change signal"""
	game_variables[name] = value
	variable_changed.emit(name, value)
	# Debug print (can be commented out in release)
	# print("[Global] Var set: %s = %s" % [name, value])

func get_var(name: String, default: Variant = null) -> Variant:
	"""Get a global game variable, return default if not exists"""
	return game_variables.get(name, default)

func has_var(name: String) -> bool:
	"""Check if a variable exists in the global store"""
	return game_variables.has(name)

func debug_print_vars() -> void:
	"""Print all current variables to console (for debugging)"""
	print("[Global] Current Variables:")
	if game_variables.is_empty():
		print("  (empty)")
	else:
		for key in game_variables:
			print("  - %s: %s" % [key, game_variables[key]])

func add_var(name: String, value: int) -> void:
	"""Add a numeric value to an existing variable (for energy, affection, etc.)"""
	var current = game_variables.get(name, 0)
	if typeof(current) != TYPE_INT and typeof(current) != TYPE_FLOAT:
		push_warning("[Global] add_var: variable '%s' is not numeric, resetting to 0" % name)
		current = 0
	game_variables[name] = current + value
	variable_changed.emit(name, game_variables[name])

func reset_variables() -> void:
	"""Clear all game variables (use when starting new game or loading save)"""
	game_variables.clear()
	print("[Global] Variables reset")

# ================= Phase 2: Save System Integration =================
var _playtime_seconds: float = 0.0
var _recent_dialogue: String = ""

func _process(delta: float) -> void:
	# Track playtime (only when game is actively running)
	_playtime_seconds += delta

func update_recent_text(text: String) -> void:
	"""Update recent dialogue text for save preview"""
	_recent_dialogue = text

func request_save(slot: int) -> void:
	"""Request save game (called by UI buttons)"""
	var current_scene = SceneRouter.getValue() if SceneRouter else "unknown"
	SaveManager.save_game(
		slot,
		current_scene,
		game_variables.duplicate(true),  # Deep copy to prevent reference issues
		_recent_dialogue,
		_playtime_seconds
	)

func request_load(slot: int) -> void:
	"""Request load game (called by UI buttons)"""
	SaveManager.load_game(
		slot,
		_on_save_loaded,
		_on_save_failed
	)

func _on_save_loaded(data: Dictionary) -> void:
	"""Handle successful save load"""
	# 1. Restore variables
	reset_variables()
	for key in data.get("variables", {}):
		game_variables[key] = data.variables[key]
	
	# 2. Restore playtime
	_playtime_seconds = data.get("playtime_seconds", 0.0)
	
	# 3. Jump to saved scene
	var target_scene = data.get("scene_id", "")
	if target_scene != "unknown" and SceneRouter:
		SceneRouter.setSceneId(target_scene)
	
	# 4. Notify UI of data change
	playerDataChange.emit(_player_data)
	print("[Global] Save loaded: slot %d, scene %s" % [data.get("slot", -1), target_scene])

func _on_save_failed(error: String) -> void:
	"""Handle save load failure"""
	push_warning("[Global] Load failed: %s" % error)
	# Optional: trigger UI error toast here

func get_save_info(slot: int) -> SaveManager.SaveMeta:
	"""Get save metadata for UI display"""
	return SaveManager.get_save_meta(slot)

func request_auto_save() -> void:
	"""Trigger auto-save to dedicated slot (SLOT_AUTO)"""
	request_save(SaveManager.SLOT_AUTO)

# ================= Phase 3: UX Enhancements =================
# Skip mode flag (for fast-forwarding dialogue)
var is_skip_mode: bool = false

# Reference to current dialogue processor (set by SceneManager)
var dialogue_processor: Object = null

func enable_skip_mode(enabled: bool) -> void:
	"""Toggle skip mode for dialogue fast-forward"""
	is_skip_mode = enabled
	SettingsManager.toggle_skip(enabled)
	if enabled:
		print("[Global] Skip mode ENABLED")
	else:
		print("[Global] Skip mode DISABLED")

func toggle_skip_mode() -> void:
	"""Toggle skip mode on/off"""
	enable_skip_mode(not is_skip_mode)

func should_skip_typewriter() -> bool:
	"""Check if typewriter animation should be skipped"""
	return is_skip_mode

func get_text_display_delay() -> float:
	"""Get current text display delay based on settings"""
	return SettingsManager.text_speed

func get_auto_advance_delay() -> float:
	"""Get auto-advance delay based on settings"""
	return SettingsManager.auto_delay

func add_to_history(speaker: String, text: String, scene_id: String, node_id: String, tags: Array = []) -> void:
	"""Add dialogue to history buffer (Backlog)"""
	HistoryManager.add_entry(speaker, text, scene_id, node_id, tags)

func get_history(count: int = -1) -> Array:
	"""Get recent history entries for Backlog UI"""
	return HistoryManager.get_history(count)

func clear_history() -> void:
	"""Clear dialogue history (new game)"""
	HistoryManager.clear()
