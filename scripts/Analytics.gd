# Auto load by daftlib.gd

extends Node

const init_url:String = ""
const event_url:String = ""

## authorization key for app
var app_token:String = ""
## unique user id, remains same for every session
var user_id:String = OS.get_unique_id()

## authorization key for session
var session_token:String = ""
## session id, different for every session
var session_id:int = -1

## timer for session_token
var timer:Timer
var local_debug:bool = false

func _enter_tree():
	var payload := {
		"user_id" : user_id
	}
	if session_id != -1:
		payload["session_id"] = session_id
	_send(init_url, app_token, payload)
	
func action(action_type:String, action_value:String = ""):
	var payload := {
		"action_type" : action_type,
		"action_value" : action_value
	}
	_send(event_url, session_token, payload)

func ads(ads_id:String, ads_status:String):
	var payload := {
		"ads_id" : ads_id,
		"ads_status" : ads_status
	}
	_send(event_url, session_token, payload)

func purchase(purchase_id:String, purchase_value:String, purchase_status:String, purchase_receipt:String = ""):
	var payload := {
		"purchase_id" : purchase_id,
		"purchase_value" : purchase_value,
		"purchase_status" : purchase_status,
		"purchase_receipt" : purchase_receipt
	}
	_send(event_url, session_token, payload)

func error(error_type:String):
	var payload := {
		"error_type" : error_type
	}
	_send(event_url, session_token, payload)

func profile():
	var payload := {
		"screen_size" : str(OSUtil.getScreenSize().x) + "x" + str(OSUtil.getScreenSize().y),
		"processor_name" : OSUtil.getProcessorName(),
		"os_name" : OSUtil.getOperationSystemName(),
		"locale" : OSUtil.getLocale(),
		"video_adapter_name" : OSUtil.getVideoCardName(),
		"language" : OSUtil.getLanguage()
	}
	_send(event_url, session_token, payload)

func channel(channel_name:String):
	var payload := {
		"channel_name" : channel_name
	}
	_send(event_url, session_token, payload)

func _send(url:String, key:String, payload:Dictionary) -> void:
	if local_debug == true: return

	var http_request := HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(self._http_request_completed)

	var headers := [
		"Content-Type: application/json",
		"Authorization: Bearer " + key
	]
	
	var body = JSON.new().stringify(payload)
	var error = http_request.request(url, headers, HTTPClient.METHOD_POST, body)
	if error != OK:
		push_error("在HTTP请求中发生了一个错误。")

func _http_request_completed(_result, response_code, _headers, body):
	var json := JSON.new()
	json.parse(body.get_string_from_utf8())
	var response = json.get_data()
	print(response)
	if response_code == 200:
		if response.get("api_endpoint") == "init":
			session_id = response.get("session_id")
			session_token = response.get("session_token")
			_refresh_timer(response.get("token_expiration"))

func _refresh_timer(seconds:int):
	if timer:
		timer.stop()
		timer.queue_free()
	
	timer = Timer.new()
	timer.one_shot = true
	timer.timeout.connect(_enter_tree)
	self.add_child(timer)
	timer.start(seconds)
