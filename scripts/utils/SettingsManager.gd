# SettingsManager.gd
# Manages game configuration (text speed, volume, etc.)
# Phase 3.2: 设置与配置系统

extends RefCounted

# Configuration file path
const CONFIG_PATH = "user://settings.cfg"

# Default settings
const DEFAULT_TEXT_SPEED = 0.05  # seconds per character
const DEFAULT_AUTO_DELAY = 2.0   # seconds before auto-advance
const DEFAULT_VOLUME_BGM = 0.8
const DEFAULT_VOLUME_SE = 1.0
const DEFAULT_VOLUME_VOICE = 1.0

# Current settings (loaded from config or defaults)
static var text_speed: float = DEFAULT_TEXT_SPEED
static var auto_delay: float = DEFAULT_AUTO_DELAY
static var volume_bgm: float = DEFAULT_VOLUME_BGM
static var volume_se: float = DEFAULT_VOLUME_SE
static var volume_voice: float = DEFAULT_VOLUME_VOICE
static var is_skip_enabled: bool = false  # Whether skip mode is currently active

# Load settings from file
static func load() -> void:
	if not FileAccess.file_exists(CONFIG_PATH):
		# Use defaults if no config file
		_apply_to_audio()
		return
	
	var config = ConfigFile.new()
	var err = config.load(CONFIG_PATH)
	if err != OK:
		push_warning("[SettingsManager] Failed to load config: %d" % err)
		_apply_to_audio()
		return
	
	# Load values with fallback to defaults
	text_speed = config.get_value("game", "text_speed", DEFAULT_TEXT_SPEED)
	auto_delay = config.get_value("game", "auto_delay", DEFAULT_AUTO_DELAY)
	volume_bgm = config.get_value("audio", "bgm", DEFAULT_VOLUME_BGM)
	volume_se = config.get_value("audio", "se", DEFAULT_VOLUME_SE)
	volume_voice = config.get_value("audio", "voice", DEFAULT_VOLUME_VOICE)
	
	_apply_to_audio()

# Save settings to file
static func save() -> void:
	var config = ConfigFile.new()
	
	# Game settings
	config.set_value("game", "text_speed", text_speed)
	config.set_value("game", "auto_delay", auto_delay)
	
	# Audio settings
	config.set_value("audio", "bgm", volume_bgm)
	config.set_value("audio", "se", volume_se)
	config.set_value("audio", "voice", volume_voice)
	
	# Save to file
	var err = config.save(CONFIG_PATH)
	if err != OK:
		push_error("[SettingsManager] Failed to save config: %d" % err)

# Apply audio settings to actual audio buses
static func _apply_to_audio() -> void:
	# Note: Adjust bus indices based on your project's audio bus setup
	var bgm_bus = AudioServer.get_bus_index("BGM")
	var se_bus = AudioServer.get_bus_index("SFX")
	var voice_bus = AudioServer.get_bus_index("Voice")
	
	if bgm_bus >= 0:
		AudioServer.set_bus_volume_db(bgm_bus, linear_to_db(volume_bgm))
	if se_bus >= 0:
		AudioServer.set_bus_volume_db(se_bus, linear_to_db(volume_se))
	if voice_bus >= 0:
		AudioServer.set_bus_volume_db(voice_bus, linear_to_db(volume_voice))

# Update text speed (called by UI slider)
static func set_text_speed(value: float) -> void:
	text_speed = value
	save()

# Update auto delay (called by UI slider)
static func set_auto_delay(value: float) -> void:
	auto_delay = value
	save()

# Update BGM volume (called by UI slider)
static func set_volume_bgm(value: float) -> void:
	volume_bgm = clamp(value, 0.0, 1.0)
	_apply_to_audio()
	save()

# Update SE volume (called by UI slider)
static func set_volume_se(value: float) -> void:
	volume_se = clamp(value, 0.0, 1.0)
	_apply_to_audio()
	save()

# Update Voice volume (called by UI slider)
static func set_volume_voice(value: float) -> void:
	volume_voice = clamp(value, 0.0, 1.0)
	_apply_to_audio()
	save()

# Toggle skip mode
static func toggle_skip(active: bool) -> void:
	is_skip_enabled = active

# Reset all settings to defaults
static func reset_to_defaults() -> void:
	text_speed = DEFAULT_TEXT_SPEED
	auto_delay = DEFAULT_AUTO_DELAY
	volume_bgm = DEFAULT_VOLUME_BGM
	volume_se = DEFAULT_VOLUME_SE
	volume_voice = DEFAULT_VOLUME_VOICE
	_apply_to_audio()
	save()

# Get all settings as dictionary (for UI initialization)
static func get_all() -> Dictionary:
	return {
		"text_speed": text_speed,
		"auto_delay": auto_delay,
		"volume_bgm": volume_bgm,
		"volume_se": volume_se,
		"volume_voice": volume_voice,
		"is_skip_enabled": is_skip_enabled
	}
