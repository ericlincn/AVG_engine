extends Navigator

var _menuIdList:Array = []
var _recordedScene:Array = []

func setData(data):
	for item in data.scenes:
		var sceneId:String = item.get("id")
		self.link(sceneId, item)
	
	_menuIdList = []
	
	for item in data.menus:
		var sceneId:String = item.get("id")
		
		if self._data_dict.get(sceneId):
			push_error("ID: %s already exist" % [sceneId])
		_menuIdList.append(sceneId)
		
		self.link(sceneId, item)
	
	print("[SceneRouter] Scenes count: ", _value_list.size(), " Menus count: ", _menuIdList.size())

func _check_condition(_data:Variant) -> bool:
	var targetSceneCondition:String = _data.condition
	
	# Phase 1.2: Use ConditionHelper for expression-based conditions
	if targetSceneCondition and len(targetSceneCondition) > 0:
		# First check: legacy format (scene ID in recorded list)
		if targetSceneCondition in _recordedScene:
			return true
		# Second check: new expression format (e.g., "love >= 50")
		return ConditionHelper.check(targetSceneCondition)
	else:
		return true

func setSceneId(sceneId:String):
	# Phase 2.3: Auto-save trigger before scene transition
	# Skip auto-save for menu scenes to avoid unnecessary saves
	if not currentSceneIsMenu() and Global:
		Global.request_auto_save()
	
	self.setValue(sceneId)

func firstScene():
	self.first()

func firstMenu():
	self.setValue(_menuIdList[0])
	
func nextScene():
	self.forward()

#func cacheSceneResult(result:Array = []):
#	result.push_front(self.getValue())
#	var s := ":".join(result)
#	_recordedScene.append(s)
#	print("[SceneRouter] recorded scene: ", _recordedScene)

func currentSceneIsMenu():
	return self.getValue() in _menuIdList

# ================= Phase 4.1: Ending Branch Logic =================

# 大结局分支跳转辅助：根据变量条件自动选择结局场景
# 用法：SceneRouter.jump_to_ending({"ending_good": "love >= 80", "ending_bad": "love < 30"}, "ending_normal")
static func jump_to_ending(ending_map: Dictionary, default_ending: String = "ending_normal") -> void:
	for ending_id in ending_map:
		var condition = ending_map[ending_id]
		# 如果条件是字符串，用 ConditionHelper 解析；如果是布尔值，直接判断
		var should_jump = false
		if condition is String:
			should_jump = ConditionHelper.check(condition)
		elif condition is bool:
			should_jump = condition
		
		if should_jump:
			setSceneId(ending_id)
			return
	# 默认结局
	setSceneId(default_ending)

# 检查当前是否为结局场景（用于触发特殊播放逻辑）
func is_current_scene_ending() -> bool:
	var current = getValue()
	return current.begins_with("ending") or current.begins_with("finale") or current.contains("end")

# 结局场景专用跳转：自动记录已达成结局标志（用于多周目解锁）
func jump_to_ending_with_flag(ending_id: String, flag_name: String = "unlocked_endings") -> void:
	# 记录已解锁的结局（用于成就/多周目）
	var unlocked = Global.get_var(flag_name, [])
	if ending_id not in unlocked:
		unlocked.append(ending_id)
		Global.set_var(flag_name, unlocked)
	# 跳转结局
	setSceneId(ending_id)
