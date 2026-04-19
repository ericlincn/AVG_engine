# CreditsScroll.gd
# 通用制作组字幕滚动组件
# 用法：将节点添加到场景中，调用 load_credits() 和 start_scrolling()

extends Control

signal credits_finished

@export var scroll_speed: float = 30.0  # 像素/秒
@export var end_delay: float = 3.0      # 滚动结束后停留时间

var _scroll_container: ScrollContainer
var _content_container: VBoxContainer
var _is_scrolling: bool = false
var _scroll_progress: float = 0.0

func _ready() -> void:
	# 自动查找或创建滚动容器
	_scroll_container = _find_or_create_scroll_container()
	_content_container = _find_or_create_content_container()
	
	# 初始隐藏
	visible = false

func _find_or_create_scroll_container() -> ScrollContainer:
	# 优先查找子节点中的 ScrollContainer
	for child in get_children():
		if child is ScrollContainer:
			return child as ScrollContainer
	
	# 不存在则创建
	var sc = ScrollContainer.new()
	sc.name = "CreditsScrollContainer"
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	return sc

func _find_or_create_content_container() -> VBoxContainer:
	# 查找 ScrollContainer 下的 VBoxContainer
	for child in _scroll_container.get_children():
		if child is VBoxContainer:
			return child as VBoxContainer
	
	# 不存在则创建
	var vc = VBoxContainer.new()
	vc.name = "CreditsContent"
	vc.add_theme_constant_override("separation", 20)  # 条目间距
	_scroll_container.add_child(vc)
	return vc

# 从数组加载制作组信息
# 格式: [{"role": "Director", "name": "Eric"}, {"role": "Programmer", "name": "You"}]
func load_credits(credits_data: Array) -> void:
	# 清空现有内容
	for child in _content_container.get_children():
		child.queue_free()
	
	# 动态生成条目
	for entry in credits_data:
		var role = entry.get("role", "")
		var name = entry.get("name", "")
		
		var container = HBoxContainer.new()
		container.add_theme_constant_override("separation", 20)
		
		# 角色标签（右对齐）
		var role_label = Label.new()
		role_label.text = role
		role_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		role_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		container.add_child(role_label)
		
		# 名字标签（左对齐）
		var name_label = Label.new()
		name_label.text = name
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		container.add_child(name_label)
		
		_content_container.add_child(container)
		
		# 添加分隔线（可选）
		# var separator = HSeparator.new()
		# _content_container.add_child(separator)

# 从 JSON 文件加载制作组信息
func load_credits_from_json(json_path: String) -> void:
	if not FileAccess.file_exists(json_path):
		push_warning("[CreditsScroll] File not found: %s" % json_path)
		return
	
	var file = FileAccess.open(json_path, FileAccess.READ)
	var json = JSON.new()
	var error = json.parse(file.get_as_text())
	file.close()
	
	if error != OK:
		push_error("[CreditsScroll] JSON parse error: %s" % error)
		return
	
	var data = json.data
	if data is Array:
		load_credits(data)
	elif data is Dictionary and data.has("credits"):
		load_credits(data.credits)
	else:
		push_warning("[CreditsScroll] Invalid credits data format")

# 开始滚动动画
func start_scrolling() -> void:
	visible = true
	_is_scrolling = true
	_scroll_progress = 0.0
	_scroll_container.scroll_vertical = 0
	
	# 确保内容已布局完成后再计算高度
	await get_tree().process_frame
	_start_scroll_timer()

func _start_scroll_timer() -> void:
	var tween = create_tween()
	var max_scroll = _content_container.size.y - _scroll_container.size.y
	
	if max_scroll <= 0:
		# 内容太少无需滚动
		_on_scroll_finished()
		return
	
	# 计算滚动时间
	var duration = max_scroll / scroll_speed
	tween.tween_property(_scroll_container, "scroll_vertical", max_scroll, duration).set_trans(Tween.TRANS_LINEAR)
	tween.tween_callback(_on_scroll_finished).set_delay(end_delay)

func _on_scroll_finished() -> void:
	_is_scrolling = false
	credits_finished.emit()
	# 可选：自动隐藏或返回主菜单
	# visible = false

func stop_scrolling() -> void:
	_is_scrolling = false
	for tween in get_tweens():
		tween.kill()

func skip_to_end() -> void:
	# 立即跳转到末尾
	_scroll_container.scroll_vertical = _content_container.size.y
	_on_scroll_finished()

func _input(event: InputEvent) -> void:
	# 支持点击或按键跳过
	if _is_scrolling and (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or 
		(event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)):
		skip_to_end()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	# 备用：如果不用 Tween，可用 _process 手动滚动
	# if _is_scrolling:
	# 	_scroll_container.scroll_vertical += scroll_speed * delta
	# 	if _scroll_container.scroll_vertical >= _content_container.size.y - _scroll_container.size.y:
	# 		_on_scroll_finished()
	pass
