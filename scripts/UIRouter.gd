extends CanvasLayer

var _address:Address
var _address_map:Dictionary = {}

var _pause:Node
var _popup:Node
var _setting:Node
var _save:Node
var _snl:SaveNLoad
var _float:Node

func _init():
	self.process_mode = Node.PROCESS_MODE_ALWAYS
	
	_address = Address.new()
	_address.change.connect(_onAddressChange)
	
	_pause = preload("res://assets/scenes/pause_menu.tscn").instantiate()
	_pause.visible = false
	self.add_child(_pause)
	_popup = preload("res://assets/scenes/popup.tscn").instantiate()
	_popup.visible = false
	self.add_child(_popup)
	_setting = preload("res://assets/scenes/settings_menu.tscn").instantiate()
	_setting.visible = false
	self.add_child(_setting)
	_save = preload("res://assets/scenes/save_list.tscn").instantiate()
	_save.visible = false
	self.add_child(_save)
	_float = preload("res://assets/scenes/float_ui.tscn").instantiate()
	_float.visible = false
	self.add_child(_float)
	
func _ready():
	_init_pause_menu()
	_init_setting()
	_init_popup()
	_init_savenload()
	_init_float()
	
	Config.loadConfig()





####################
## core functions ##
####################

func _process(_delta):
	if Input.is_action_just_released("ui_cancel"):
#		if _address.isRoot() == true and GameState.current == GameState.GAME_PLAYING:
		if GameStatus.phase == GameStatus.Phase.GAME_PLAYING and GameStatus.state == GameStatus.State.NONE:
			_address.setValue("/pause")
#		elif _address.isRoot() == true and GameState.current == GameState.State.Menu:
#			_address.setValue("/exit_confirm")
		elif GameStatus.state == GameStatus.State.MENU_OPENNING:
			_address.back()
			if _address.isRoot() == true:
				Config.save()

func _onAddressChange(value:String, _previous:String):
	for key in _address_map:
		_address_map[key].visible = false
	
	var prevContainsSave:bool = _previous.contains("/save")
	var prevContainsLoad:bool = _previous.contains("/load")
	
	if value == "/load" and prevContainsLoad == false:
		_assemble_load()
	elif value == "/save" and prevContainsSave == false:
		_assemble_save()
	elif value == "/pause":
		DisplayObjectUtil.setPause(self,true)
		GameStatus.state = GameStatus.State.MENU_OPENNING
		_check_save()
	elif value == "/setting":
		GameStatus.state = GameStatus.State.MENU_OPENNING
		_check_setting()
	elif value == "/exit_confirm":
		GameStatus.state = GameStatus.State.MENU_OPENNING
	elif _address.isRoot() == true:
		_address.clear()
		GameStatus.state = GameStatus.State.NONE
		DisplayObjectUtil.setPause(self,false)
#		if SceneRouter.checkCurrentSceneIsMenu() == true:
#			GameState.current = GameState.MAIN_MENU
#		else:
#			GameState.current = GameState.GAME_PLAYING
	
	if value.length() > 0:
		var arr:Array = value.split("/")
		for add in arr:
			if _address_map.get(add):
				var target = _address_map[add]
				if target is ConfirmationDialog:
					target.popup_centered()
				else:
					target.visible = true

func gotoAddress(value:String):
	_address.setValue(value)

func _registe_address(control, address:String):
	if _address_map.get(address):
		push_error("Address: %s already exist" % [address])
	
	_address_map[address] = control

func updateGameStatus(phase, state):
	_float.visible = (GameStatus.phase == GameStatus.Phase.GAME_PLAYING and GameStatus.state == GameStatus.State.NONE)





####################
## pause menu
####################

func _init_pause_menu():
	_pause.find_child("back_btn").pressed.connect(_onPauseBackClick)
	_pause.find_child("mainmenu_btn").pressed.connect(_onMainMenuClick)
	_pause.find_child("exit_btn").pressed.connect(_onExitClick)
	_pause.find_child("setting_btn").pressed.connect(_onSettingClick)
	
	_pause.find_child("save_btn").pressed.connect(_onSaveClick)
	_pause.find_child("load_btn").pressed.connect(_onLoadClick)

	var mainmenu_confirm = _pause.find_child("mainmenu_confirm")
	mainmenu_confirm.get_cancel_button().pressed.connect(_onCanceled)
	mainmenu_confirm.get_ok_button().pressed.connect(_onMainmenuOK)

	var exit_confirm = _pause.find_child("exit_confirm")
	exit_confirm.get_cancel_button().pressed.connect(_onCanceled)
	exit_confirm.get_ok_button().pressed.connect(_onExitOK)
	
	_registe_address(_pause, "pause")
	_registe_address(mainmenu_confirm, "mainmenu_confirm")
	_registe_address(exit_confirm, "exit_confirm")

func _onSaveClick():
	_address.setValue("/save")
	
func _onLoadClick():
	_address.setValue("/load")
	
func _onPauseBackClick():
	_address.setValue("/")
	DisplayObjectUtil.setPause(self,false)

func _onMainMenuClick():
	_address.setValue("/pause/mainmenu_confirm")

func _onExitClick():
	_address.setValue("/pause/exit_confirm")

func _onSettingClick():
	_address.setValue("/setting")

func _onMainmenuOK():
	_address.setValue("/")
	DisplayObjectUtil.setPause(self,false)
	SceneRouter.setSceneId("start_game")

func _onExitOK():
	DisplayObjectUtil.quit(self)

func _onCanceled():
	_address.back()

func _check_save():
	_pause.find_child("load_btn").disabled = !Saver.hasSave()





####################
## settings
####################

func _init_setting():
	var btn = _setting.find_child("back_btn")
	btn.pressed.connect(_onSettingBack)
	
	var reset_btn = _setting.find_child("reset_btn")
	reset_btn.pressed.connect(_onResetClick)
	
	var reset_confirm = _setting.find_child("reset_confirm")
	reset_confirm.get_cancel_button().pressed.connect(_onRestCancleClick)
	reset_confirm.get_ok_button().pressed.connect(_onRestCancleClick)
	
	_registe_address(_setting, "setting")
	_registe_address(reset_confirm, "reset_confirm")
	
	var slider:Slider = _setting.find_child("master_slider")
	Config.add(VolumeControl.new(slider, MP3Player.MASTER))
	slider = _setting.find_child("music_slider")
	Config.add(VolumeControl.new(slider, MP3Player.MUSIC))
	slider = _setting.find_child("fx_slider")
	Config.add(VolumeControl.new(slider, MP3Player.SOUND))
	var check:CheckBox = _setting.find_child("fullscreen_check")
	Config.add(FullscreenControl.new(check))
	var option:OptionButton = _setting.find_child("lang_option")
	Config.add(LanguageControl.new(option, ["en", "ja", "zh"]))
	
func _onSettingBack():
	_address.back()
	Config.save()
	
func _onResetClick():
	_address.setValue("/setting/reset_confirm")
	
func _onRestCancleClick():
	_address.back()

func _check_setting():
	var option:OptionButton = _setting.find_child("lang_option")
	if GameStatus.phase == GameStatus.Phase.INTRO_MENU:
		option.disabled = false
	elif GameStatus.phase == GameStatus.Phase.GAME_PLAYING:
		option.disabled = true





####################
## popup
####################

func _init_popup():
	var pop = _popup.find_child("click" + "_popup")
	var btn = pop.find_child("Button")
	btn.pressed.connect(_onPopupOK)
	pop = _popup.find_child("slide" + "_popup")
	btn = pop.find_child("Button")
	btn.pressed.connect(_onPopupOK)
	
	_registe_address(_popup, "popup")
	_registe_address(_popup.find_child("click_popup"), "click_popup")
	_registe_address(_popup.find_child("slide_popup"), "slide_popup")

func _onPopupOK():
	_address.back()
#	GameState.current = GameState.GAME_PLAYING

func showPopup(_name:String):
	if _name == "click" or _name == "slide":
		_address.setValue("/popup/" + _name + "_popup")





####################
## save & load
####################

func _init_savenload():
	_save.find_child("back_btn").pressed.connect(_onSaveBackClick)
	var overwrite_confirm = _save.find_child("overwrite_confirm")
	var delete_confirm = _save.find_child("delete_confirm")
	
	_registe_address(_save, "save")
	_registe_address(overwrite_confirm, "overwrite_confirm")
	_registe_address(delete_confirm, "delete_confirm")
	
	_registe_address(_save, "load")
	
	_snl = SaveNLoad.new()
	_snl.save_resource_provider = _get_save
	_snl.autosave_container = _save.find_child("autosave_container")
	_snl.save_container = _save.find_child("save_container")
	_snl.item_container = _save.find_child("save_item")
	_snl.overwrite_dialog = overwrite_confirm
	_snl.delete_dialog = delete_confirm
	_snl.dialogCancle.connect(_on_snl_dialog_cancle)
	_snl.dialogOK.connect(_on_snl_dialog_cancle)
	_snl.dialogPopup.connect(_on_snl_dialog_popup)
	_snl.loaded.connect(_on_snl_loaded)
	self.add_child(_snl)

func _get_save():
	var thumb := DisplayObjectUtil.getScreenShotImage(Global.game_node)
	return [Global.playerData, thumb]

func _onSaveBackClick():
	_address.back()

func _assemble_load():
	_snl.refreshListForLoad()
	
func _assemble_save():
	_snl.refreshListForSave()

func _on_snl_dialog_cancle(_target:ConfirmationDialog):
	_address.back()

func _on_snl_dialog_popup(target:ConfirmationDialog):
#	print(target.name, _address.getValue())
	if _address.getValue() == "/save" or _address.getValue() == "/load":
		gotoAddress(_address.getValue() + "/" + target.name)
	
func _on_snl_loaded(data:Resource):
	Global.playerData = data
	gotoAddress("/")
#	DisplayObjectUtil.setPause(self,false)
#	GameState.current = GameState.GAME_PLAYING





####################
## floating tools
####################

func _init_float():
	var check:CheckBox = _float.find_child("auto_checkbox")
	check.toggled.connect(_on_auto_toggled)

func _on_auto_toggled(button_pressed: bool):
	Global.auto_play = button_pressed


