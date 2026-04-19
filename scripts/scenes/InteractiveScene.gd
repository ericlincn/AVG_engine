class_name InteractiveScene

extends Node

@export var resource:SceneResource

enum MethodType {
	Click,
	Slide
}

var _interactivable:bool = false

var _method:MethodType
var _energy:float
var _bar:ProgressBar
var _spine:SpineCanvas
var _isPressed:bool = false

var _success_animation:AnimationPlayer
var _interactive_animation:AnimationPlayer
var _tip_animation:AnimatedSprite2D
var _particles:GPUParticles2D
var _timer:Timer

var _data

func set_data(data):
	print(data.id, " tscn: data recieved")
	_data = data
	
	if resource.spine_canvas_list.size() > 0:
		for path in resource.spine_canvas_list:
			var canvas:SpineCanvas = self.get_node(path)
			canvas.audio.connect(MP3Player.playSound)
	
	var method:String = data.method
	if method == "click":
		_method = MethodType.Click
	elif method == "slide":
		_method = MethodType.Slide
	
	_bar = self.get_node(resource.progress_bar)
	_spine = self.get_node(resource.spine_canvas_list[0])
	_success_animation = self.get_node(resource.success_animation)
	_interactive_animation = self.get_node(resource.interactive_animation)
	_particles = self.get_node(resource.particles)
	if _particles:
		_particles.amount = 1
	_energy = 0
	
	_tip_animation = self.get_node(resource.tip_animation)

func _enter_tree():
	if not _bar:
		print("tscn: inject fake data")
		set_data(JSON.parse_string(resource.fakeData))

func _exit_tree():
	if _success_animation:
		_success_animation.queue_free()
	
	if _timer:
		_timer.stop()
		_timer.queue_free()

func _ready():
#	GameStatus.state = GameStatus.State.POPUP_OPENNING
	
	_timer = TimerUtil.createOneshotTimer(self, 2.0)
	await _timer.timeout
	
	Global.playerData.progress_scene = _data.id
	Global.playerData.progress_time = 0.0
	Saver.autosave(Global.playerData, DisplayObjectUtil.getScreenShotImage(Global.game_node))
	
	_interactivable = true
	
#	if _method == MethodType.Click:
#		UIRouter.showPopup("click")
#	elif _method == MethodType.Slide:
#		UIRouter.showPopup("slide")


func _process(_delta):
	var v:float = expoEaseOut(_energy, 0, 1, 1)
#	_bar.value = v * 100
	if _interactivable == true:
		_bar.value += (v * 100 - _bar.value) * .5

	# _energy = _energy - 0.002 if _energy > 0 else 0
	if _energy > 0:
		_energy = _energy - 0.002
	else:
		_energy = 0
	
	if _spine:
		_spine.setTimeScale(1 + v * 1)
	
#	_currentMusicPlayer.pitch_scale = 1 + v * .1
	if _bar.value < 40:
		_interactive_animation.play("pulse_0")
		if _particles:
			_particles.amount = 1
	elif _bar.value < 80:
		_interactive_animation.play("pulse_1")
		if _particles:
			_particles.amount = 20
	else:
		_interactive_animation.play("pulse_2")
		if _particles:
			_particles.amount = 80

	if _bar.value >= 99.0 and _interactivable == true:
		_bar.value = 100
		_interactivable = false
		_success_animation.play("show")
		var t:=_tip_animation.create_tween()
		t.tween_property(_tip_animation, "modulate", Color(1,1,1,0), 0.2)
		_timer = TimerUtil.createOneshotTimer(self, 3.0)
		await _timer.timeout
#		SceneRouter.cacheSceneResult()
		SceneRouter.nextScene()

func _input(event):
	if _interactivable == false: return
	
	if _method == MethodType.Click:
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				# _energy = _energy + 0.05 if _energy < 1 else 1
				if _energy < 1:
					_energy = _energy + 0.05
				else:
					_energy = 1
	elif _method == MethodType.Slide:
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				_isPressed = true
			elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed == false:
				_isPressed = false
		elif event is InputEventMouseMotion and _isPressed:
#			print(event.velocity, event.relative)
			var velocity:Vector2 = event.velocity
			var v := sqrt(velocity.x ** 2 + velocity.y ** 2)
			var ratio:float = clampf(v / 5000, 0, 1)
			# _energy = _energy + ratio * 0.03 if _energy < 1 else 1
			if _energy < 1:
				_energy = _energy + ratio * 0.03
			else:
				_energy = 1

func expoEaseOut(t, b, c, d):
	if t == d:
		return b + c
	return c * (-pow(2, -10 * t / d) + 1) + b
