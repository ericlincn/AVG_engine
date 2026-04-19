# Main 【根节点】初始化中枢节点，接收中转全局signal

# Globe 【单例】全局数据库
# SceneRouter 【单例】全局场景跳转控制器。持有全部场景json数据
# UIRouter 【单例】全局UI控制器，持有绝大部分UI逻辑

# SceneManager 【节点】场景资源加载、显示，转场，播放背景音乐

# Scene 【包】【节点】各场景实现逻辑，json数据的持有者和处理者，通过set_data接收SceneManager分发的json数据

extends Node

var _scene_manager:SceneManager = null

func _init():
	pass

func _ready():
	# var dict := Time.get_date_dict_from_system()
	# if dict.year >= 2023 and dict.month >= 9 and dict.day >= 20:
	# 	return
	
	print("[Main] ready")
	
	self.init_data()
	self.init_loader()
	self.init_ui()
	self.init_signal()
	
	SceneRouter.firstMenu()

func init_data():
	SceneRouter.allow_same = true
	var json:JSON = DataUtil.getSceneDataByOSLocale()
	SceneRouter.setData(json.data)
	var snd:JSON = preload("res://data/sound_tag.json")
	Global.soundTags = snd.data.tags
	var roles:JSON = preload("res://data/role_data.json")
	Global.roles = roles.data.roles

	
#	var dir = DirAccess.open(MP3Player.SOUND_PATH)
#	var tags:Array = []
#	if dir:
#		var files = dir.get_files()
#		for f in files:
#			var ext:String = "." + f.get_extension()
#			if ext.to_lower() == MP3Player.EXT:
#				tags.append(f.replace(ext, ""))
##	print("Sound tags: ", str(tags))
#	var file = FileAccess.open("res://data/sound_tag.json", FileAccess.WRITE)
#	var content:String = '{"tags": ' + str(tags) + '}'
#	file.store_string(content)

func init_loader():
	Global.loader = QueueLoader.new()
	self.add_child(Global.loader, false, Node.INTERNAL_MODE_BACK)
	
func init_ui():
	_scene_manager = SceneManager.new()
	%game_viewport.add_child(_scene_manager, false, Node.INTERNAL_MODE_BACK)
	Global.game_node = _scene_manager

	self.add_child(preload("res://assets/scenes/test_panel.tscn").instantiate(), false, Node.INTERNAL_MODE_BACK)

func init_signal():
	Global.loader.progress.connect(onProgress)
	Global.loader.complete.connect(onComplete)
	SceneRouter.change.connect(onSceneChanged)
	SceneRouter.finished.connect(onAllSceneFinished)
	self.get_viewport().size_changed.connect(onResized)
	self.get_viewport().size_changed.emit()
	_scene_manager.transitionStart.connect(onTransitionStart)
	_scene_manager.transitionEnd.connect(onTransitionEnd)
	GameStatus.change.connect(onStatusChange)
	Global.playerDataChange.connect(onSaveLoaded)

func onStatusChange(phase, state):
	print("[GameStatus]", " phase:", GameStatus.Phase.find_key(phase), " state:", GameStatus.State.find_key(state))
	
	UIRouter.updateGameStatus(phase, state)
	
func onSaveLoaded(data:SaveResource):
	print("[Main] Save loaded")
	
#	var json = DataUtil.getSceneDataByCurrentLocale()
#	SceneRouter.clear()
#	SceneRouter.setData(json.data)
	
	Global.data_applied = false
	SceneRouter.setSceneId(data.progress_scene)

func onSceneChanged(_id:String, data:Dictionary):
	_scene_manager.changeScene(data)
	Analytics.action("play_scene", _id)
	
func onAllSceneFinished():
	print("AllSceneFinished")
	SceneRouter.firstMenu()

func onTransitionStart():
	GameStatus.phase = GameStatus.Phase.TRANSITIONING

func onTransitionEnd():
	if SceneRouter.currentSceneIsMenu() == true:
		GameStatus.phase = GameStatus.Phase.INTRO_MENU
	elif GameStatus.phase == GameStatus.Phase.TRANSITIONING:
		GameStatus.phase = GameStatus.Phase.GAME_PLAYING

func onResized():
	Global.viewportSize = self.get_viewport().size
	
func onComplete():
	print("loading complete")

func onProgress(percent):
	print("loading progress: ", percent)
