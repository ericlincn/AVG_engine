class_name StoryScene

extends Node

# 场景初始化数据
@export var resource:SceneResource

# 对话在timeline几秒开始
const DialogueStartTime := 1.0
# 对话间隔
const DialogueGapTime := 1.0

# timeline对象
var _mainPlayer:AnimationPlayer
# 对话对象
var _dialoguePlayer:DialoguesPlayer
# 对话分支
var _selectedOption:Array = []

# 动画是否完成
var _animFinished:bool = false
# 对话是否完成
var _diagFinished:bool = false
# 开启自动跳对话所用计时器
var _auto_timer:Timer

var _data

# 初始角色列表
var _roles_list:Array[String] = []
# 角色之间立绘关系，add：多人同时在界面中，replace：只有一人在界面中，remove：没有人在界面中
var _update_mode:String = "replace"
# 记录钱一个角色名字
var _prev_role:String = ""

func set_data(data):
	print(data.id, " tscn: data recieved")
	_data = data
	
	if resource.spine_canvas_list.size() > 0:
		for path in resource.spine_canvas_list:
			var canvas:SpineCanvas = self.get_node(path)
			canvas.audio.connect(MP3Player.playSound)
	
	_dialoguePlayer = DialoguesPlayer.new()
	_dialoguePlayer.dialogues = data.dialogues
	_dialoguePlayer.dialogue_scene_path = "res://assets/scenes/dialogue_panel.tscn"
	_dialoguePlayer.option_scene_path = "res://assets/scenes/option_panel.tscn"
	_dialoguePlayer.optionSelect.connect(_optionClicked)
	_dialoguePlayer.tag.connect(_onTag)
	_dialoguePlayer.stream.connect(_onStreamStart)
	_dialoguePlayer.streamFinished.connect(_onSteamFinished)
	_dialoguePlayer.finished.connect(_onDiagFinished)
	self.add_child(_dialoguePlayer)
	
	_mainPlayer = self.get_node(resource.timeline)
	_mainPlayer.animation_finished.connect(_onFinished)

func _enter_tree():	
	if not _mainPlayer:
		print("tscn: inject fake data")
		var data = preload("res://data/scene_data_zh.json").data
		var fakedata = null
		for item in data.scenes:
			var sceneId:String = item.get("id")
			if sceneId == resource.fakeSceneID:
				fakedata = item
				break

		# set_data(JSON.parse_string(resource.fakeData))
		set_data(fakedata)
	
	var target:String = "main_animation"
	if target in _mainPlayer.get_animation_list():
		var animation:Animation = _mainPlayer.get_animation(target)
		_add_dialogue_triggers(animation, _data.dialogues)
	elif len(_mainPlayer.autoplay) > 0:
		var animation:Animation = _mainPlayer.get_animation(_mainPlayer.autoplay)
		_add_dialogue_triggers(animation, _data.dialogues)

func _ready():
	if Global.data_applied == false:
		_mainPlayer.seek(Global.playerData.progress_time, false)
		Global.data_applied = true
		print("[StoryScene] save data loaded, progress_time applied: ", Global.playerData.progress_time)
	
#	if GameState.save.spine_time > 0:
#		if resource.spine_canvas_list.size() > 0:
#			var canvas:SpineCanvas = self.get_node(resource.spine_canvas_list[0])
#			canvas.playAnimation()
#			canvas.setAnimationTime(GameState.save.spine_time)

	if resource.spine_canvas_list.size() > 0:
		for path in resource.spine_canvas_list:
			var canvas:SpineCanvas = self.get_node(path)
			print(canvas.getAnimationNames())

	var timer = TimerUtil.createOneshotTimer(self, 1.5)
	await timer.timeout
	Global.playerData.progress_scene = _data.id
	Global.playerData.progress_time = 0.0
	if Saver.isSameAsLatestAutosave(Global.playerData, ["progress_scene", "progress_time"]) == false:
		Saver.autosave(Global.playerData, DisplayObjectUtil.getScreenShotImage(Global.game_node))


# Add dialogue method track at runtime
func _add_dialogue_triggers(target:Animation, dialoguesData:Array):
	var track_index = target.add_track(Animation.TYPE_METHOD)
#	target.track_set_path(track_index, ^"../..")
#	target.track_set_path(track_index, ^"./")
	target.track_set_path(track_index, self.get_path())
	var totalTime := DialogueStartTime
	for i in range(0, dialoguesData.size()):
		var dict:Dictionary = {"method": "showDialogue", "args_count":1, "args":[i]}
		target.track_insert_key(track_index, totalTime, dict)
		print(totalTime, "/", dialoguesData[i].role, "/", dialoguesData[i].content)
		totalTime += DialogueGapTime
	print("[StoryScene] total dialogues costs time: ", totalTime)

func _exit_tree():
	_mainPlayer.animation_finished.disconnect(_onFinished)
	_mainPlayer.queue_free()





########################################
## Triggered by timeline method track ##
########################################
func showDialogue(index:int):
	MP3Player.stopSound()
	_mainPlayer.pause()
	_dialoguePlayer.play(index)

func playSpine(index:int = 0):
	var canvas:SpineCanvas = self.get_node(resource.spine_canvas_list[index])
	canvas.playAnimation()

# func playAnimation(node_name:String, animation_name:String):
# 	var player:AnimationPlayer = self.find_child(node_name)
# 	player.play(animation_name)

func simpleAnimation(node_name:String, animation_type:String):
	var node:CanvasItem = self.find_child(node_name) as CanvasItem
	if node.visible == false:
		node.visible = true
	node.modulate = Color(1,1,1,0)
	var p:Vector2 = node.position
	var s:Vector2 = node.scale
	var r = node.rotation
	var tween = node.create_tween()

	if animation_type == "slide_right":
		tween.tween_property(node, "modulate", Color(1,1,1,1), .3)
		tween.parallel().tween_property(node, "position", Vector2(p.x+200, p.y), 1).set_trans(Tween.TRANS_CUBIC)
		tween.tween_interval(1)
		tween.tween_property(node, "modulate", Color(1,1,1,0), .2)
	
	elif animation_type == "slide_left":
			tween.tween_property(node, "modulate", Color(1,1,1,1), .3)
			tween.parallel().tween_property(node, "position", Vector2(p.x-200, p.y), 1).set_trans(Tween.TRANS_CUBIC)
			tween.tween_interval(1)
			tween.tween_property(node, "modulate", Color(1,1,1,0), .2)
	
	elif animation_type == "drop":
		tween.tween_property(node, "modulate", Color(1,1,1,1), .2)
		tween.parallel().tween_property(node, "position", Vector2(p.x, p.y + 50), .2).set_trans(Tween.TRANS_BOUNCE)
		tween.tween_interval(2)
		tween.tween_property(node, "modulate", Color(1,1,1,0), .2)
	
	elif animation_type == "scale_up":
		tween.tween_property(node, "modulate", Color(1,1,1,1), .2)
		tween.parallel().tween_property(node, "scale", Vector2(1.5, 1.5), 2).set_trans(Tween.TRANS_CUBIC)
		tween.tween_interval(.5)
		tween.tween_property(node, "modulate", Color(1,1,1,0), .2)
	
	elif animation_type == "scale_up_lite":
		tween.tween_property(node, "modulate", Color(1,1,1,1), .2)
		tween.parallel().tween_property(node, "scale", Vector2(1.1, 1.1), 2).set_trans(Tween.TRANS_CUBIC)
		tween.tween_interval(.5)
		tween.tween_property(node, "modulate", Color(1,1,1,0), .2)

	elif animation_type == "fly_right":
		node.rotation = r - 0.2
		tween.tween_property(node, "modulate", Color(1,1,1,1), .2)
		tween.parallel().tween_property(node, "position", Vector2(p.x+200, p.y), .7).set_trans(Tween.TRANS_CUBIC)
		tween.parallel().tween_property(node, "rotation", r + 0.1, .7).set_trans(Tween.TRANS_CUBIC)
		tween.tween_interval(2)
		tween.tween_property(node, "modulate", Color(1,1,1,0), .2)
	
	elif animation_type == "shake":
		node.rotation = r - 0.1
		tween.tween_property(node, "modulate", Color(1,1,1,1), .2)
		tween.tween_property(node, "rotation", r + 0.1, .1).set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(node, "rotation", r - 0.1, .1).set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(node, "rotation", r + 0.1, .1).set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(node, "rotation", r - 0.1, .1).set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(node, "rotation", r, .1).set_trans(Tween.TRANS_CUBIC)
		tween.tween_interval(2)
		tween.tween_property(node, "modulate", Color(1,1,1,0), .2)



########################################
## 立绘切换
########################################
func _onStreamStart(role_name:String):
	var arr = StringUtil.extractTags(role_name)
	role_name = arr[0]
	if arr.size() > 1:
		_update_mode = arr[1]
	if _get_node(role_name) or _get_id_by_name(role_name):
		if _update_mode == "remove":
			_hide_roles(_roles_list)
		elif _get_node(role_name):
			var need_remove:Array[String] = _update_role_list(role_name)
			print("[StoryScene] remove: ", need_remove, " update: ", _roles_list)
			_hide_roles(need_remove)
			_show_roles(_roles_list)
			
	_role_speaking(role_name)

func _role_speaking(role_name:String):
#	print("_role_speaking ------", role_name, " - ", _roles_list)
	if _prev_role.length() > 0 and role_name != _prev_role:
		if _get_node(_prev_role):
			_update_avatar_gray(_get_node(_prev_role), true)
	_prev_role = role_name
	
	for role in _roles_list:
		if role == role_name:
			if _get_node(role):
				_update_avatar_gray(_get_node(role), false)
		else:
			if _get_node(role):
				_update_avatar_gray(_get_node(role), true)
					

func _update_avatar_gray(node:Node2D, gray:bool):
	var value := 1.0
	if gray == true: value = 0.5
	
	if node is Sprite2D:
#		node.material.set_shader_parameter("brightness", value)
		ShaderUtil.tween("brightness", value, 0.2, node.material, node)
	elif node.get_child(0) is Sprite2D:
#		node.material.set_shader_parameter("brightness", value)
		ShaderUtil.tween("brightness", value, 0.2, node.get_child(0).material, node)
	elif node is SpineCanvas:
#		node.get_child(0).normal_material.set_shader_parameter("brightness", value)
		ShaderUtil.tween("brightness", value, 0.2, node.get_child(0).normal_material, node)

func _hide_roles(arr:Array):
	for role in arr:
		if _get_node(role):
			var node:Node2D = _get_node(role)
			var tween := self.create_tween()
			tween.tween_property(node, "self_modulate", Color(1,1,1,0), 0.3)

func _show_roles(arr:Array):
	var i := 0
	for role in arr:
		if _get_node(role):
			var node:Node2D = _get_node(role)
			var tween := self.create_tween()
			var d:float = 0.0
			if role != _prev_role and _prev_role.length() > 0 and _update_mode != "add":
				d = 0.5
			tween.tween_property(node, "self_modulate", Color(1,1,1,1), 0.3).set_delay(d)
			var p:float = Global.designSize.x / (arr.size() + 1)
			if node is CanvasGroup: node = node.get_child(0)
			tween.tween_property(node, "position:x", p * (i + 1), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
			i += 1

func _update_role_list(role_name:String):
	var output:Array[String] = []
	match _update_mode:
		"replace":
			if _roles_list.has(role_name):
				output = _roles_list.filter(func(n): return n != role_name)
			else:
				output = _roles_list.duplicate()
			_roles_list = [role_name]
		"add":
			if _roles_list.has(role_name) == false:
				_roles_list.append(role_name)
				if _roles_list.size() > 3:
					output = _roles_list.slice(0, _roles_list.size() - 3)
					_roles_list = _roles_list.slice(_roles_list.size() - 3)
		"remove":
			if _roles_list.has(role_name):
				output = [role_name]
				_roles_list = _roles_list.filter(func(n): return n != role_name)
	return output

func _get_node(role_name:String):
	if role_name.length() <= 0: return null
	
	if self.find_child(role_name):
		return self.find_child(role_name)
	
	var id = _get_id_by_name(role_name)
	if id:
		if self.find_child(id):
			return self.find_child(id)




########################################
## 对话播放
########################################
func _optionClicked(optionIndex:int):
	_selectedOption.append(optionIndex)
	_dialoguePlayer.removeCurrent()
	_resumePlay()
	
func _onTag(value:String, role_lable:Label, content_lable:RichTextLabel):
	DialogueUtil.playTag(value, role_lable, content_lable)

func _onSteamFinished():
	if Global.auto_play == true:
		if _dialoguePlayer.state == DialoguesPlayer.STREAM_FINISHED:
			_auto_timer = TimerUtil.createOneshotTimer(self, 1)
			await _auto_timer.timeout
			_dialoguePlayer.removeCurrent()
			_resumePlay()

func _input(event):
	if event is InputEventMouseButton and _dialoguePlayer.state == DialoguesPlayer.STREAM_FINISHED:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_dialoguePlayer.removeCurrent()
			_resumePlay()
			if _auto_timer: _auto_timer.stop()
	elif event is InputEventMouseButton and _dialoguePlayer.state == DialoguesPlayer.STREAMING:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_dialoguePlayer.fastForwardCurrent()

func _onDiagFinished():
	print("[StoryScene] dialogue finished:")
	_diagFinished = true
	_checkFinished()

func _resumePlay():
	_mainPlayer.play()
#	var animation:Animation = _mainPlayer.get_animation("main_animation")
#	for i in range(0, animation.get_track_count()):
#		var type = animation.track_get_type(i)
#		var node = animation.track_get_path(i)
#		if type == 8:
#			self.get_node(node).play()

func _onFinished(anim_name:StringName):
	print("[StoryScene] animation finished: ", anim_name)
	_animFinished = true
	_checkFinished()

func _checkFinished():
	if _animFinished == true and _diagFinished == true:
#		SceneRouter.cacheSceneResult(_selectedOption)
		SceneRouter.nextScene()

func _process(_delta):
	var i_time = floori(_mainPlayer.current_animation_position)
	Global.playerData.progress_scene = _data.id
	Global.playerData.progress_time = float(i_time)
	
#	if resource.spine_canvas_list.size() > 0:
#		var canvas:SpineCanvas = self.get_node(resource.spine_canvas_list[0])
#		print(canvas.getAnimationTime())
#		canvas.setAnimationTime(7.5)


########################################
## 角色假数据，用于单场景调试，真数据在/data/role_data.json
########################################
func _get_id_by_name(role_name:String):
	var data_source = Global.roles
	if data_source.size() <= 0:
		data_source = [
			{"id": "sato_kawa","name": ["佐藤川"],"description": ""},
			{"id": "saori_matsumoto","name": ["松本纱织"],"description": ""},
			{"id": "nao_matsumoto","name": ["松本奈绪"],"description": ""},
			{"id": "liliya","name": ["莉莉娅"],"description": ""},
			{"id": "ajiar","name": ["阿佳尔"],"description": ""},
			{"id": "hanae_kato","name": ["加藤英惠"],"description": ""},
			{"id": "aphrodi","name": ["阿芙洛狄"],"description": ""},
			{"id": "maslori","name": ["玛斯洛丽"],"description": ""},
			{"id": "misasa_ikawa","name": ["井川眀纱"],"description": ""},
			{"id": "ise_asuka","name": ["伊势明日香", "魔君克丽丝"],"description": ""},
			{"id": "hitomi_fujii","name": ["藤井瞳"],"description": ""},
			{"id": "nvtongxue","name": ["女同学"],"description": ""},
			{"id": "mowu_a","name": ["魔物A"],"description": ""},
			{"id": "mowu_b","name": ["魔物B"],"description": ""},
			{"id": "guard_against_mojo","name": ["对魔忍守卫"],"description": ""},
			{"id": "forbearance","name": ["对魔忍族长"],"description": ""},
			{"id": "mowu_c","name": ["魔物C"],"description": ""},
			{"id": "elder_sb","name": ["松本家长老"],"description": ""},
			{"id": "wunv_a","name": ["巫女"],"description": ""},
			{"id": "wunv_b","name": ["随行巫女"],"description": ""},
			{"id": "phone","name": ["电话"],"description": ""}
		]
	for role in data_source:
		var name_arr:Array = role.name
		if name_arr.has(role_name):
			return role.id
