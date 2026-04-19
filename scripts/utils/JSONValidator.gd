# JSONValidator.gd
# JSON 数据校验工具：用于在编辑器内检查剧情数据文件的完整性和格式
# 用法：JSONValidator.validate_file("res://data/scene_data_zh.json")

extends RefCounted

# 剧情节点必填字段
const REQUIRED_SCENE_FIELDS = ["id", "text"]
# 可选但建议的字段
const OPTIONAL_SCENE_FIELDS = ["speaker", "condition", "next", "method", "slot", "image", "audio"]
# 互动方法白名单
const VALID_METHODS = ["dialogue", "image", "audio", "transition", "interaction", "choice", "end"]

# 校验单个文件
static func validate_file(file_path: String) -> Dictionary:
	var result = {
		"valid": true,
		"errors": [],
		"warnings": [],
		"checked_nodes": 0
	}
	
	# 检查文件是否存在
	if not FileAccess.file_exists(file_path):
		result.valid = false
		result.errors.append("文件不存在: %s" % file_path)
		return result
	
	# 解析 JSON
	var file = FileAccess.open(file_path, FileAccess.READ)
	var content = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var parse_error = json.parse(content)
	if parse_error != OK:
		result.valid = false
		result.errors.append("JSON 语法错误 (行 %d): %s" % [json.get_error_line(), json.get_error_message()])
		return result
	
	var data = json.data
	
	# 校验数据结构
	if data is Array:
		# 数组格式：直接校验每个节点
		for i in range(data.size()):
			var node = data[i]
			var node_result = _validate_node(node, i)
			result.errors.append_array(node_result.errors)
			result.warnings.append_array(node_result.warnings)
			if not node_result.valid:
				result.valid = false
			result.checked_nodes += 1
			
	elif data is Dictionary:
		if data.has("scenes") and data.scenes is Array:
			# 对象包装格式：校验 scenes 数组
			for i in range(data.scenes.size()):
				var node = data.scenes[i]
				var node_result = _validate_node(node, i)
				result.errors.append_array(node_result.errors)
				result.warnings.append_array(node_result.warnings)
				if not node_result.valid:
					result.valid = false
				result.checked_nodes += 1
		else:
			# 单个节点格式
			var node_result = _validate_node(data, 0)
			result.errors.append_array(node_result.errors)
			result.warnings.append_array(node_result.warnings)
			if not node_result.valid:
				result.valid = false
			result.checked_nodes = 1
	else:
		result.valid = false
		result.errors.append("无效的 JSON 根结构：应为数组或包含 scenes 数组的对象")
	
	# 汇总报告
	if result.errors.is_empty() and result.warnings.is_empty():
		result.warnings.append("✓ 校验通过，共检查 %d 个节点" % result.checked_nodes)
	
	return result

# 校验单个剧情节点
static func _validate_node(node: Variant, index: int) -> Dictionary:
	var result = {"valid": true, "errors": [], "warnings": []}
	
	if not (node is Dictionary):
		result.valid = false
		result.errors.append("节点 #%d: 应为字典类型" % index)
		return result
	
	# 检查必填字段
	for field in REQUIRED_SCENE_FIELDS:
		if not node.has(field):
			result.valid = false
			result.errors.append("节点 #%d (id: %s): 缺少必填字段 '%s'" % [index, node.get("id", "?"), field])
	
	# 检查 ID 唯一性（需要外部传入已见 ID 列表，此处仅做基础检查）
	var node_id = node.get("id", "")
	if node_id.is_empty() and node.has("text"):
		result.warnings.append("节点 #%d: 建议为节点添加唯一 'id' 字段")
	
	# 检查 method 字段有效性
	if node.has("method"):
		var method = node.method
		if method not in VALID_METHODS:
			result.warnings.append("节点 #%d (id: %s): 未知 method '%s'，可能为拼写错误" % [index, node_id, method])
	
	# 检查 condition 字段格式（基础检查）
	if node.has("condition") and node.condition is String and not node.condition.is_empty():
		var cond = node.condition
		# 简单检查是否包含合法的比较运算符
		if not ("==" in cond or "!=" in cond or ">=" in cond or "<=" in cond or ">" in cond or "<" in cond or "&&" in cond or "||" in cond or "!" in cond):
			result.warnings.append("节点 #%d (id: %s): condition 表达式 '%s' 可能格式不正确" % [index, node_id, cond])
	
	# 检查 next 跳转目标（仅检查格式，不验证目标是否存在）
	if node.has("next") and node.next is String and node.next.is_empty():
		result.warnings.append("节点 #%d (id: %s): 'next' 字段为空字符串" % [index, node_id])
	
	# 检查资源路径字段
	for res_field in ["image", "audio", "background", "character"]:
		if node.has(res_field) and node[res_field] is String:
			var path = node[res_field]
			if not path.begins_with("res://") and not path.begins_with("user://") and not path.is_empty():
				result.warnings.append("节点 #%d (id: %s): 资源路径 '%s' 建议使用 res:// 或 user:// 前缀" % [index, node_id, path])
	
	return result

# 批量校验目录下的所有 JSON 文件
static func validate_directory(dir_path: String, recursive: bool = true) -> Dictionary:
	var result = {
		"total_files": 0,
		"valid_files": 0,
		"invalid_files": 0,
		"file_reports": {}
	}
	
	if not DirAccess.dir_exists_absolute(dir_path):
		result.file_reports[dir_path] = {"error": "目录不存在"}
		return result
	
	var dir = DirAccess.open(dir_path)
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		
		while file_name != "":
			if not dir.current_is_dir():
				if file_name.ends_with(".json"):
					var full_path = dir_path + "/" + file_name
					result.total_files += 1
					var report = validate_file(full_path)
					result.file_reports[full_path] = report
					if report.valid:
						result.valid_files += 1
					else:
						result.invalid_files += 1
			file_name = dir.get_next()
		
		if recursive:
			# 递归子目录（简化实现，实际可优化）
			# 注意：Godot 4 的 DirAccess 递归需要手动实现
			pass
	
	return result

# 在编辑器中运行校验并打印结果
static func run_validation_and_print(file_paths: Array[String]) -> void:
	print("\n=== JSON 校验报告 ===")
	for path in file_paths:
		var report = validate_file(path)
		print("\n文件: %s" % path)
		print("  状态: %s" % ("✓ 通过" if report.valid else "✗ 失败"))
		print("  检查节点: %d" % report.checked_nodes)
		for err in report.errors:
			print("  [ERROR] %s" % err)
		for warn in report.warnings:
			print("  [WARN] %s" % warn)
	print("\n=== 校验结束 ===\n")
