class_name InteractionManager
extends Node

## Handles interactive story elements (click to gather energy, swipe, etc.)
## Emits signals when interaction succeeds or fails.

signal interaction_complete(next_scene_id: String)
signal interaction_failed(fallback_scene_id: String)
signal interaction_progress(current: int, target: int)

# Current interaction state
var _is_active: bool = false
var _target_value: int = 100
var _current_value: int = 0
var _increment: int = 10
var _on_complete: String = ""
var _on_fail: String = ""
var _timeout: float = 0.0
var _timeout_timer: Timer = null

# UI references (set by the scene that uses this)
var _energy_bar: ProgressBar = null
var _interaction_ui: Control = null


func start(config: Dictionary, ui_root: Node) -> void:
	"""
	Start a new interaction based on JSON config.
	
	config expected keys:
	- target_value: int (required)
	- click_increment: int (default: 10)
	- ui_element: String (name of the energy bar node)
	- on_complete: String (scene ID to jump to on success)
	- on_fail: String (scene ID to jump to on failure/timeout)
	- timeout: float (seconds, 0 = no timeout)
	"""
	if _is_active:
		push_warning("[InteractionManager] Already active, ignoring new start")
		return
	
	_is_active = true
	_target_value = config.get("target_value", 100)
	_increment = config.get("click_increment", 10)
	_on_complete = config.get("on_complete", "")
	_on_fail = config.get("on_fail", "")
	_timeout = config.get("timeout", 0.0)
	_current_value = 0
	
	# Find UI elements
	var ui_element_name = config.get("ui_element", "EnergyBar")
	_energy_bar = ui_root.get_node_or_null(ui_element_name) as ProgressBar
	_interaction_ui = ui_root.get_node_or_null("InteractionUI") as Control
	
	if _energy_bar:
		_energy_bar.max_value = _target_value
		_energy_bar.value = 0
		_energy_bar.visible = true
	
	if _interaction_ui:
		_interaction_ui.visible = true
	
	# Setup timeout if specified
	if _timeout > 0:
		_timeout_timer = Timer.new()
		_timeout_timer.wait_time = _timeout
		_timeout_timer.one_shot = true
		_timeout_timer.timeout.connect(_on_timeout)
		add_child(_timeout_timer)
		_timeout_timer.start()
	
	# Connect input (scenes should also call handle_input() manually if needed)
	# For click-based: connect to viewport or specific area
	emit_signal("interaction_progress", 0, _target_value)
	print("[InteractionManager] Started: target=%d, increment=%d" % [_target_value, _increment])


func handle_click() -> void:
	"""Call this when player clicks/taps during interaction"""
	if not _is_active:
		return
	
	_current_value = min(_current_value + _increment, _target_value)
	
	if _energy_bar:
		_energy_bar.value = _current_value
	
	emit_signal("interaction_progress", _current_value, _target_value)
	
	# Check if target reached
	if _current_value >= _target_value:
		_complete()


func handle_swipe(delta: Vector2) -> void:
	"""Call this when player swipes; delta magnitude affects increment"""
	if not _is_active:
		return
	
	# Scale increment by swipe distance (clamp to reasonable range)
	var swipe_power = min(delta.length() / 10.0, 3.0)  # 1x to 3x multiplier
	var actual_increment = int(_increment * swipe_power)
	
	_current_value = min(_current_value + actual_increment, _target_value)
	
	if _energy_bar:
		_energy_bar.value = _current_value
	
	emit_signal("interaction_progress", _current_value, _target_value)
	
	if _current_value >= _target_value:
		_complete()


func _complete() -> void:
	"""Internal: handle successful completion"""
	if not _is_active:
		return
	
	_is_active = false
	
	# Cancel timeout
	if _timeout_timer:
		_timeout_timer.stop()
		_timeout_timer.queue_free()
		_timeout_timer = null
	
	# Hide UI
	if _energy_bar:
		_energy_bar.visible = false
	if _interaction_ui:
		_interaction_ui.visible = false
	
	print("[InteractionManager] Complete! Jumping to: %s" % _on_complete)
	interaction_complete.emit(_on_complete)


func _on_timeout() -> void:
	"""Internal: handle timeout failure"""
	if not _is_active:
		return
	
	_is_active = false
	
	if _energy_bar:
		_energy_bar.visible = false
	if _interaction_ui:
		_interaction_ui.visible = false
	
	print("[InteractionManager] Timeout! Fallback to: %s" % _on_fail)
	interaction_failed.emit(_on_fail)


func cancel() -> void:
	"""Manually cancel the interaction (e.g., scene change)"""
	if not _is_active:
		return
	
	_is_active = false
	
	if _timeout_timer:
		_timeout_timer.stop()
		_timeout_timer.queue_free()
		_timeout_timer = null
	
	if _energy_bar:
		_energy_bar.visible = false
	if _interaction_ui:
		_interaction_ui.visible = false
	
	_current_value = 0
	print("[InteractionManager] Cancelled")


func get_current_value() -> int:
	return _current_value


func is_active() -> bool:
	return _is_active


# Helper: Create a minimal config from simple JSON node
static func config_from_node(node_data: Dictionary) -> Dictionary:
	"""
	Convert a story node with method='interaction' into InteractionManager config.
	"""
	return {
		"target_value": node_data.get("target_value", 100),
		"click_increment": node_data.get("click_increment", 10),
		"ui_element": node_data.get("ui_element", "EnergyBar"),
		"on_complete": node_data.get("on_complete", ""),
		"on_fail": node_data.get("on_fail", ""),
		"timeout": node_data.get("timeout", 0.0),
	}
