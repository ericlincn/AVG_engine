class_name SceneManager

extends Node

signal transitionStart
signal transitionEnd

enum JoinType {
	TIGHT,
	LOOSE
}

var _currentScene:Node = null
var _currentData:Dictionary
var _joinType = JoinType.LOOSE

func changeScene(sceneData:Dictionary):
	_currentData = sceneData

	if _currentData.get("packed_res") == null or _currentData.get("packed_res") == "":
		_currentData["packed_res"] = "res://assets/scenes/" + _currentData.get("id") + ".tscn"
	
	if _joinType == JoinType.LOOSE:
		if _currentScene:
			_transitionOut(_currentScene)
			MP3Player.stopSound()
			_currentScene = null
		else:
			self._loadResource()
	elif _joinType == JoinType.TIGHT:
		self._loadResource()

func _loadResource():
	var loader:QueueLoader = Global.loader as QueueLoader
	loader.clear()
	for key in _currentData:
		var key_value = _currentData[key]
		if "res://" in key_value:
			loader.addItem(key_value)
		elif key_value is Array:
			for item in key_value:
				for k in item:
					if "res://" in item[k]:
						loader.addItem(item[k])
	loader.complete.connect(_onResourceComplete)
	loader.start()

func _onResourceComplete():
	var loader:QueueLoader = Global.loader as QueueLoader
	loader.complete.disconnect(_onResourceComplete)
	
	var lastScene = _currentScene
	_currentScene = _getSceneFromAssets(_currentData.get("packed_res"))
	if _currentScene.has_method("set_data"): # defined in tscn file
		_currentScene.set_data(_currentData)
	self.add_child(_currentScene)
	
	_playMusicFromAssets(_currentData.get("music"))
	
	if _joinType == JoinType.TIGHT and lastScene:
		_transitionOut(lastScene)
		MP3Player.stopSound()
	
	if _joinType == JoinType.LOOSE:
		_transitionIn(null)

func _getSceneFromAssets(url):
	if url.length() > 0:
		var packed = Global.loader.getItem(url)
		return packed.instantiate()

func _playMusicFromAssets(url):
	if url.length() > 0:
		var music = Global.loader.getItem(url)
		MP3Player.playMusic(url, music)
	else:
		MP3Player.stopMusic()

func _onTransOutComplete():
	if _joinType == JoinType.LOOSE:
		self._loadResource()
	elif _joinType == JoinType.TIGHT:
		DisplayObjectUtil.setDisableInput(self, false)
		self.transitionEnd.emit()

func _transitionOut(targetScene:Node):
	var imageTexture:ImageTexture = null
	imageTexture = DisplayObjectUtil.getScreenShotImageTexture(self)
#	self.remove_child(targetScene)
	targetScene.queue_free()
	
	var duration := 0.5
	var sprite:TransitionSprite = TransitionSprite.new()
	sprite.type = TransitionSprite.Type.FADE
	sprite.direction = TransitionSprite.Direction.OUT
	sprite.duration = duration
	sprite.shader_pattern_path = Global.transitionPattern
	sprite.texture = imageTexture if duration > 0 else null
	self.add_child(sprite)
	
	var scale = DisplayObjectUtil.getCorrectionForAspectRatio(imageTexture)
	sprite.scale = scale
	
	sprite.complete.connect(_onTransOutComplete)
	DisplayObjectUtil.setDisableInput(self, true)
	self.transitionStart.emit()
	
func _transitionIn(_targetScene):
	var imageTexture = DisplayObjectUtil.getSingleColorImageTexture(Vector2.ONE, Color(0, 0, 0, 1))
	
	var duration := 0.5
	var sprite:TransitionSprite = TransitionSprite.new()
	sprite.type = TransitionSprite.Type.FADE
	sprite.direction = TransitionSprite.Direction.OUT
	sprite.duration = duration
	sprite.shader_pattern_path = Global.transitionPattern
	sprite.texture = imageTexture if duration > 0 else null
	self.add_child(sprite)
	
	var scale = DisplayObjectUtil.getCorrectionForAspectRatio(imageTexture)
	sprite.scale = scale
	
	await sprite.complete
	DisplayObjectUtil.setDisableInput(self, false)
	self.transitionEnd.emit()

# ================= Phase 3.3: Skip Input Handling =================
# Skip input configuration (adjust as needed for your project)
const SKIP_INPUT_KEY = KEY_SPACE  # Key to hold for skip mode
const SKIP_INPUT_MOUSE = MOUSE_BUTTON_LEFT  # Mouse button to hold for skip

var _skip_input_active: bool = false

func _unhandled_input(event: InputEvent) -> void:
	# Handle skip mode toggle via keyboard/mouse hold
	if event is InputEventKey and event.keycode == SKIP_INPUT_KEY:
		_skip_input_active = event.pressed
		_get_tree().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == SKIP_INPUT_MOUSE:
		_skip_input_active = event.pressed
		_get_tree().set_input_as_handled()
	
	# Update global skip mode based on input state
	if Global.is_skip_mode != _skip_input_active:
		Global.enable_skip_mode(_skip_input_active)

# Check if skip mode should be active (for external callers)
func is_skip_active() -> bool:
	return _skip_input_active or Global.is_skip_mode

# Force enable/disable skip mode (for UI buttons)
func set_skip_mode(enabled: bool) -> void:
	_skip_input_active = enabled
	Global.enable_skip_mode(enabled)

# ================= Phase 4.1: Intro/Ending Integration =================

# 播放片头动画/视频后回调的通用接口
# 用法：在 Intro 场景播放完成后调用 SceneManager.on_intro_finished()
static func on_intro_finished(next_scene_id: String = "") -> void:
	if next_scene_id != "":
		SceneRouter.setSceneId(next_scene_id)
	else:
		# 默认跳转到主菜单或第一章
		SceneRouter.setSceneId("menu" if SceneRouter.hasScene("menu") else "chapter1")

# 检查是否为片头场景（用于自动存档排除）
func is_intro_scene() -> bool:
	if _currentScene == null:
		return false
	var scene_name = _currentScene.name.to_lower()
	return scene_name.begins_with("intro") or scene_name.begins_with("opening") or scene_name.begins_with("title")

# 检查是否为大结局场景（用于触发特殊逻辑）
func is_ending_scene() -> bool:
	if _currentScene == null:
		return false
	var scene_name = _currentScene.name.to_lower()
	return scene_name.begins_with("ending") or scene_name.begins_with("finale") or scene_name.contains("end")

# 大结局分支跳转辅助方法（依赖 Phase 1 变量系统）
# 用法：在结局场景中调用 SceneManager.jump_to_ending_by_vars({"good": "ending_good", "bad": "ending_bad"})
func jump_to_ending_by_vars(variant_map: Dictionary, default_ending: String = "ending_normal") -> void:
	for key in variant_map:
		if Global.get_var(key, false) == true:
			SceneRouter.setSceneId(variant_map[key])
			return
	# 默认结局
	SceneRouter.setSceneId(default_ending)

# 通用内容模块加载辅助（用于 Credits 等）
func load_generic_content(content_type: String, content_data: Dictionary) -> void:
	match content_type:
		"credits":
			# 自动查找或创建 CreditsScroll 节点
			var credits_node = _find_or_create_credits_node()
			if credits_node:
				if content_data.has("credits") and content_data.credits is Array:
					credits_node.load_credits(content_data.credits)
				elif content_data is Array:
					credits_node.load_credits(content_data)
				credits_node.start_scrolling()
				credits_node.credits_finished.connect(_on_credits_finished)
		"intro_video":
			# 预留视频播放接口（需配合 VideoPlayer 节点实现）
			push_warning("[SceneManager] Video intro not implemented yet, use on_intro_finished() after manual playback")
		_: 
			push_warning("[SceneManager] Unknown content type: %s" % content_type)

func _find_or_create_credits_node() -> Node:
	# 尝试查找现有 CreditsScroll 节点
	for child in get_children():
		if child.has_method("load_credits") and child.has_method("start_scrolling"):
			return child
	# 如不存在，返回 null（调用方需自行实例化）
	return null

func _on_credits_finished() -> void:
	# Credits 播放完成后的默认行为：返回主菜单
	SceneRouter.setSceneId("menu")
