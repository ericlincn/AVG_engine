class_name VideoScene

extends Node

@export var resource:SceneResource

var _nextSceneId:String

var _data

func set_data(data):
	print(data.id, " tscn: data recieved")
	_data = data
	
	var video_player:VideoStreamPlayer = self.get_node(resource.video)
	video_player.stream = load("res://assets/videos/" + data.video)
	
	video_player.finished.connect(_onFinished)
	
	_nextSceneId = data.next

func _enter_tree():
	if _nextSceneId.length() == 0:
		print("tscn: inject fake data")
		set_data(JSON.parse_string(resource.fakeData))

func _ready():
	if SceneRouter.currentSceneIsMenu() == false:
		var timer = TimerUtil.createOneshotTimer(self, 1.5)
		await timer.timeout
		Global.playerData.progress_scene = _data.id
		Global.playerData.progress_time = 0.0
		Saver.autosave(Global.playerData, DisplayObjectUtil.getScreenShotImage(Global.game_node))

func _input(event):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if _nextSceneId.length() > 0:
				SceneRouter.setSceneId(_nextSceneId)
			
func _onFinished():
	if _nextSceneId.length() > 0:
		SceneRouter.setSceneId(_nextSceneId)
	else:
		SceneRouter.nextScene()
