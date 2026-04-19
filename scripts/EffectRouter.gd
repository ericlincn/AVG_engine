extends CanvasLayer

#var camera3d:Camera3D = null
var _camera:Camera2D

var _shaking:bool = false
var _shakeObject := {"a":0, "b":0, "c":0, "d":0, "e":1, "f":.9, "g":1}

func _ready():
	_camera = Camera2D.new()
	_camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	self.add_child(_camera)

func shake(end:bool = false, ratio:float = 1):
	if end == false:
		_shakeObject.a = randf_range(0, 360)
		_shakeObject.b = randf_range(0, 360)
		_shakeObject.c = randf_range(50, 60)
		_shakeObject.d = randf_range(50, 60)
		_shakeObject.e = 1
		_shakeObject.g = ratio
		_shaking = true
	else:
		_shaking = false
		_camera.offset = Vector2(0, 0)

func hearts():
	var s:GPUParticles2D = preload("res://assets/shaders/hearts.tscn").instantiate()
	self.add_child(s)
	var t:Timer = TimerUtil.createOneshotTimer(s, 3)
	await t.timeout
	s.emitting = false
	t = TimerUtil.createOneshotTimer(s, 5)
	await t.timeout
	s.queue_free()

func shine(target:Node, end:bool = false):
	const RectName:String = "shineRect"
	if end == false:
		if target.find_child(RectName, true, false):
			return
		
		var rect:TextureRect = DisplayObjectUtil.getSingleColorFullRect(Color(1,1,1))
		var m:ShaderMaterial = ShaderMaterial.new()
		m.shader = preload("res://addons/daftlib/scripts/cn/daftlib/shaders/screen_BCS.gdshader")
		m.set_shader_parameter("brightness", 2)
		rect.material = m
		rect.name = RectName
		target.add_child(rect)
		
		rect.modulate = Color(1,1,1,0)
		var tween := rect.create_tween()
		tween.tween_property(rect, "modulate", Color(1,1,1,1), .1)
	else:
		if target.find_child(RectName, true, false):
			var rect = target.find_child(RectName, true, false)
			var tween := rect.create_tween()
			tween.tween_property(rect, "modulate", Color(1,1,1,0), .3)
			await tween.finished
			target.remove_child(rect)

func blur(target:Node, end:bool = false):
	const RectName:String = "blurRect"
	if end == false:
		if target.find_child(RectName, true, false):
			return
		
		var rect:TextureRect = DisplayObjectUtil.getSingleColorFullRect(Color(1,1,1))
		var m:ShaderMaterial = ShaderMaterial.new()
		m.shader = preload("res://addons/daftlib/scripts/cn/daftlib/shaders/screen_blur.gdshader")
		m.set_shader_parameter("amount", 8)
		rect.material = m
		rect.name = RectName
		target.add_child(rect)
		
		rect.modulate = Color(1,1,1,0)
		var tween := rect.create_tween()
		tween.tween_property(rect, "modulate", Color(1,1,1,1), .2)
	else:
		if target.find_child(RectName, true, false):
			var rect = target.find_child(RectName, true, false)
			var tween := rect.create_tween()
			tween.tween_property(rect, "modulate", Color(1,1,1,0), .2)
			await tween.finished
			target.remove_child(rect)
	
func _input(event):
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_SPACE:
			shake()

func _process(_delta):
	if _shaking == true:
		_shakeObject.a += _shakeObject.c
		_shakeObject.b += _shakeObject.d
		
		var s:float = sin(deg_to_rad(_shakeObject.a)) * _shakeObject.e
		var c:float = cos(deg_to_rad(_shakeObject.b)) * _shakeObject.e
		_camera.offset = Vector2(s * 10 * _shakeObject.g, c * 10 * _shakeObject.g)
#		if camera3d:
#			camera3d.h_offset = s * .1
#			camera3d.v_offset = c * .1
		
		_shakeObject.e *= _shakeObject.f
		
		if _shakeObject.e < 0.01:
			shake(true)
