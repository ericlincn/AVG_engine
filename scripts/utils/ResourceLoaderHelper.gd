# ResourceLoaderHelper.gd
# 资源加载保护工具：防止因资源缺失导致游戏崩溃
# 用法：ResourceLoaderHelper.safe_load("res://assets/missing.png", "res://assets/placeholder.png")

extends RefCounted

# 默认占位资源路径（可在项目设置中覆盖）
const DEFAULT_IMAGE_PLACEHOLDER = "res://assets/ui/placeholder.png"
const DEFAULT_SPINE_PLACEHOLDER = "res://assets/spine/placeholder.json"
const DEFAULT_AUDIO_PLACEHOLDER = "res://assets/audio/silence.mp3"

# 安全加载资源，如果失败则返回占位资源
static func safe_load(resource_path: String, placeholder_path: String = "") -> Resource:
	if resource_path.is_empty():
		return _get_default_placeholder(placeholder_path)
	
	# 检查文件是否存在
	if not FileAccess.file_exists(resource_path) and not DirAccess.dir_exists_absolute(resource_path):
		push_warning("[ResourceLoaderHelper] Resource not found: %s, using placeholder" % resource_path)
		return _get_default_placeholder(placeholder_path)
	
	# 尝试加载
	var resource = ResourceLoader.load(resource_path)
	if resource == null:
		push_warning("[ResourceLoaderHelper] Failed to load: %s, using placeholder" % resource_path)
		return _get_default_placeholder(placeholder_path)
	
	return resource

# 安全加载纹理（图片）
static func safe_load_texture(texture_path: String, placeholder_path: String = "") -> Texture2D:
	var tex = safe_load(texture_path, placeholder_path) as Texture2D
	if tex == null:
		# 创建程序化占位纹理（红黑格子）
		var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.3, 0.3, 0.3))
		for x in range(0, 64, 16):
			for y in range(0, 64, 16):
				if (x + y) % 32 == 0:
					img.fill_rect(Rect2(x, y, 16, 16), Color(0.5, 0.5, 0.5))
		return ImageTexture.create_from_image(img)
	return tex

# 安全加载音频
static func safe_load_audio(audio_path: String, placeholder_path: String = "") -> AudioStream:
	var audio = safe_load(audio_path, placeholder_path) as AudioStream
	if audio == null:
		# 返回空音频流（静音）
		return AudioStreamMP3.new()  # 或 AudioStreamOGGVorbis.new()
	return audio

# 安全加载 Spine 动画数据
static func safe_load_spine(spine_path: String, placeholder_path: String = "") -> Resource:
	return safe_load(spine_path, placeholder_path)

# 获取默认占位资源
static func _get_default_placeholder(placeholder_path: String) -> Resource:
	if not placeholder_path.is_empty() and FileAccess.file_exists(placeholder_path):
		return ResourceLoader.load(placeholder_path)
	
	# 返回程序化生成的占位纹理
	var img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.2, 0.2, 0.25))
	# 绘制"?"标识
	var font = ThemeDB.fallback_font
	if font:
		var size = font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, 48)
		font.draw(img, Vector2(64 - size.x/2, 64 + size.y/3), "?", Color(0.8, 0.8, 0.8), 48)
	return ImageTexture.create_from_image(img)

# 检查资源路径是否有效（不实际加载）
static func is_resource_valid(resource_path: String) -> bool:
	if resource_path.is_empty():
		return false
	return FileAccess.file_exists(resource_path) or DirAccess.dir_exists_absolute(resource_path)

# 批量预加载资源（带错误容忍）
static func preload_resources(paths: Array[String]) -> Dictionary:
	var results = {}
	for path in paths:
		if is_resource_valid(path):
			var res = ResourceLoader.load(path)
			results[path] = res if res != null else _get_default_placeholder("")
		else:
			push_warning("[ResourceLoaderHelper] Preload failed: %s" % path)
			results[path] = _get_default_placeholder("")
	return results
