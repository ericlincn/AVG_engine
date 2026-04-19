class_name DialogueUtil

# Process a dialogue line: apply tags, add to history, handle skip mode
static func process_dialogue(speaker: String, text: String, scene_id: String, node_id: String, 
							 role_text: Control, dial_text: Control, tags: Array = []) -> void:
	# Phase 3.1: Add to history (unless replaying)
	if not HistoryManager.is_replaying():
		Global.add_to_history(speaker, text, scene_id, node_id, tags)
	
	# Apply visual/audio tags
	for tag in tags:
		# Phase 3.1.3: Skip effect re-trigger when viewing backlog
		if HistoryManager.is_replaying():
			continue
		playTag(tag, role_text, dial_text)

static func playTag(tag:String, role_text:Control, dial_text:Control):
	if tag in Global.soundTags:
		MP3Player.playSound(tag)
		return

	match tag:
		"shake":
			EffectRouter.shake()
		"hearts":
			EffectRouter.hearts()
		"shake_small":
			EffectRouter.shake(false, 0.3)
		"narration":
			role_text.visible = false
			ThemeUtil.overrideThemeStylebox(dial_text, "normal", "narration")
		"think":
			ThemeUtil.overrideThemeStylebox(dial_text, "normal", "think")
		"loud":
			ThemeUtil.overrideThemeStylebox(dial_text, "normal", "loud")
