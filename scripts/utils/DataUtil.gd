class_name DataUtil

const LANGUAGE_KEYS:Array = ["en", "ja", "zh"]

static func getSceneDataByOSLocale():
	var _os_lang = OSUtil.getLanguage()
	var i = clamp(LANGUAGE_KEYS.find(_os_lang), 0, LANGUAGE_KEYS.size() - 1)
	print("[DataUtil] os language: ", LANGUAGE_KEYS[i])
	var txt:JSON = load("res://data/scene_data_" + LANGUAGE_KEYS[i] + ".json")
	return txt

static func getSceneDataByCurrentLocale():
	var _os_lang = TranslationServer.get_locale()
	var i = clamp(LANGUAGE_KEYS.find(_os_lang), 0, LANGUAGE_KEYS.size() - 1)
	print("[DataUtil] current language: ", LANGUAGE_KEYS[i])
	var txt:JSON = load("res://data/scene_data_" + LANGUAGE_KEYS[i] + ".json")
	return txt
