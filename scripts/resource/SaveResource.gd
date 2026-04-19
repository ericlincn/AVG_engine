class_name SaveResource

extends Resource

# 场景历史列表
@export var history:Array = []
# 当前场景名称
@export var progress_scene:String = ""
# 当前场景timeline播放到多少秒
@export var progress_time:float = 0.0
#@export var spine_time:float = 0.0

func reset():
	history = []
	progress_scene = ""
	progress_time = 0.0
#	spine_time = 0.0
