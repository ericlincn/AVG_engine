class_name SceneResource

extends Resource

# 调试时的对话数据
@export_multiline var fakeData:String
# 调试时的场景ID
@export var fakeSceneID:String

## Arguments For Story
# 时间线对象
@export_node_path("AnimationPlayer") var timeline:NodePath

## Arguments For Video
# 视频对象
@export_node_path("VideoStreamPlayer") var video:NodePath

## Arguments For Interactive
# spine对象列表
@export var spine_canvas_list:Array[NodePath]
# 进度条对象
@export_node_path("ProgressBar") var progress_bar:NodePath
# 成功后播放的动画
@export_node_path("AnimationPlayer") var success_animation:NodePath
# 互动时的频率提示动画
@export_node_path("AnimationPlayer") var interactive_animation:NodePath
# 操作提示动画
@export_node_path("AnimatedSprite2D") var tip_animation:NodePath
# 粒子动画
@export_node_path("GPUParticles2D") var particles:NodePath
