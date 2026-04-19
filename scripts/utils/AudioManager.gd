# AudioManager.gd
# Wrapper for MP3Player with fade effects and SettingsManager integration
# Phase 3.4: 音频管理优化

extends Node

# Reference to the underlying MP3Player (from daftlib)
var _mp3_player: Node = null

# Fade duration in seconds
const DEFAULT_FADE_DURATION: float = 1.0

func _ready() -> void:
	# Find MP3Player in the scene tree
	_mp3_player = get_node_or_null("/root/MP3Player")
	if not _mp3_player:
		push_warning("[AudioManager] MP3Player not found, audio features may be limited")
	
	# Apply initial volume settings
	_apply_settings()

# Apply current SettingsManager values to audio buses
func _apply_settings() -> void:
	if not _mp3_player:
		return
	
	# Apply BGM volume
	var bgm_bus = AudioServer.get_bus_index(_mp3_player.MUSIC if _mp3_player.has_constant("MUSIC") else "Music")
	if bgm_bus >= 0:
		AudioServer.set_bus_volume_db(bgm_bus, linear_to_db(SettingsManager.volume_bgm))
	
	# Apply SE volume
	var se_bus = AudioServer.get_bus_index(_mp3_player.SOUND if _mp3_player.has_constant("SOUND") else "FX")
	if se_bus >= 0:
		AudioServer.set_bus_volume_db(se_bus, linear_to_db(SettingsManager.volume_se))

# Play music with optional fade-in
func play_music(id: String, stream: AudioStreamMP3 = null, fade_in: bool = true) -> void:
	if not _mp3_player:
		return
	
	# Stop current music with fade-out if requested
	if fade_in:
		fade_out_music()
	else:
		_mp3_player.stopMusic()
	
	# Small delay before playing new music (allows fade-out to complete)
	await get_tree().create_timer(0.1).timeout
	
	# Play new music
	_mp3_player.playMusic(id, stream)
	
	# Fade in if requested
	if fade_in:
		await _fade_in_bus(_mp3_player.MUSIC if _mp3_player.has_constant("MUSIC") else "Music")

# Play sound effect (no fade needed for SE typically)
func play_sound(id: String, stream: AudioStreamMP3 = null) -> void:
	if not _mp3_player:
		return
	_mp3_player.playSound(id, stream)

# Fade out and stop music
func fade_out_music(duration: float = DEFAULT_FADE_DURATION) -> void:
	if not _mp3_player or not _mp3_player._currentMusicPlayer:
		return
	await _fade_out_player(_mp3_player._currentMusicPlayer, duration)
	_mp3_player.stopMusic()

# Fade in a specific audio bus
func _fade_in_bus(bus_name: String, duration: float = DEFAULT_FADE_DURATION) -> void:
	var bus_idx = AudioServer.get_bus_index(bus_name)
	if bus_idx < 0:
		return
	
	# Start from muted
	var start_vol = -70.0
	AudioServer.set_bus_volume_db(bus_idx, start_vol)
	
	# Get target volume from settings
	var target_vol: float
	if bus_name == (_mp3_player.MUSIC if _mp3_player else "Music"):
		target_vol = linear_to_db(SettingsManager.volume_bgm)
	elif bus_name == (_mp3_player.SOUND if _mp3_player else "FX"):
		target_vol = linear_to_db(SettingsManager.volume_se)
	else:
		target_vol = 0.0
	
	# Tween the volume
	var tween = create_tween()
	tween.tween_method(
		func(vol): AudioServer.set_bus_volume_db(bus_idx, vol),
		start_vol,
		target_vol,
		duration
	).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	await tween.finished

# Fade out a specific AudioStreamPlayer
func _fade_out_player(player: AudioStreamPlayer, duration: float = DEFAULT_FADE_DURATION) -> void:
	if not player or not player.playing:
		return
	
	var start_vol = player.volume_db
	var tween = create_tween()
	tween.tween_property(player, "volume_db", -70.0, duration)
	await tween.finished

# Smooth transition: fade out current, fade in new
func cross_fade_music(new_id: String, new_stream: AudioStreamMP3 = null, duration: float = DEFAULT_FADE_DURATION) -> void:
	if not _mp3_player:
		return
	
	# Fade out current
	await _fade_out_music_bus(duration)
	
	# Play new (starts muted)
	var bus_name = _mp3_player.MUSIC if _mp3_player.has_constant("MUSIC") else "Music"
	var bus_idx = AudioServer.get_bus_index(bus_name)
	var original_vol = AudioServer.get_bus_volume_db(bus_idx)
	AudioServer.set_bus_volume_db(bus_idx, -70.0)
	
	_mp3_player.playMusic(new_id, new_stream)
	
	# Fade in new
	await _fade_in_bus(bus_name, duration)
	
	# Restore original volume setting
	AudioServer.set_bus_volume_db(bus_idx, original_vol)

# Helper: fade out the music bus specifically
func _fade_out_music_bus(duration: float = DEFAULT_FADE_DURATION) -> void:
	var bus_name = _mp3_player.MUSIC if _mp3_player and _mp3_player.has_constant("MUSIC") else "Music"
	var bus_idx = AudioServer.get_bus_index(bus_name)
	if bus_idx < 0:
		return
	
	var current_vol = AudioServer.get_bus_volume_db(bus_idx)
	var tween = create_tween()
	tween.tween_method(
		func(vol): AudioServer.set_bus_volume_db(bus_idx, vol),
		current_vol,
		-70.0,
		duration
	).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	await tween.finished

# Update volume for a specific bus type
func set_volume(bus_type: String, volume: float) -> void:
	# volume is 0.0-1.0 linear scale
	var bus_name: String
	match bus_type.to_lower():
		"bgm", "music":
			bus_name = _mp3_player.MUSIC if _mp3_player and _mp3_player.has_constant("MUSIC") else "Music"
			SettingsManager.volume_bgm = volume
		"se", "sfx", "sound":
			bus_name = _mp3_player.SOUND if _mp3_player and _mp3_player.has_constant("SOUND") else "FX"
			SettingsManager.volume_se = volume
		"voice":
			bus_name = "Voice"  # Assuming separate voice bus
			SettingsManager.volume_voice = volume
		_:
			return
	
	var bus_idx = AudioServer.get_bus_index(bus_name)
	if bus_idx >= 0:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(volume))
		SettingsManager.save()

# Stop all audio immediately
func stop_all() -> void:
	if _mp3_player:
		_mp3_player.stopAll()

# Reload settings (call after settings changed)
func reload_settings() -> void:
	_apply_settings()
