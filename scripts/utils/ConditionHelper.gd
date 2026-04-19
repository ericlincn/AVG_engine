class_name ConditionHelper
extends RefCounted

## Condition expression parser for AVG story branching
## Supports: ==, !=, >, >=, <, <=, &&, ||, !, parentheses
## Example: "love >= 50 && has_key == true"

static func check(condition_str: String) -> bool:
	"""
	Parse and evaluate a condition string against Global.game_variables
	Returns true if condition is met, false otherwise.
	Empty/null condition returns true (no gate).
	"""
	if condition_str.is_empty() or condition_str == null:
		return true
	
	# Step 1: Replace variable names with their actual values from Global
	var processed = _substitute_variables(condition_str)
	
	# Step 2: Use Godot Expression to evaluate
	var expr = Expression.new()
	var error = expr.parse(processed)
	
	if error != OK:
		push_error("[ConditionHelper] Parse failed: '%s' -> '%s' | Error: %s" % [
			condition_str, processed, expr.get_error_text()])
		return false
	
	var result = expr.execute()
	
	if expr.has_execute_failed():
		push_error("[ConditionHelper] Execute failed: '%s'" % processed)
		return false
	
	return result as bool


static func _substitute_variables(expr_str: String) -> String:
	"""
	Replace variable names in expression with their actual values.
	Handles strings (adds quotes), numbers, and booleans.
	"""
	var result = expr_str
	
	# Sort keys by length (longest first) to avoid partial replacements
	var keys = Global.game_variables.keys()
	keys.sort_custom(func(a, b): return len(a) > len(b))
	
	for key in keys:
		var value = Global.game_variables[key]
		var replacement: String
		
		match typeof(value):
			TYPE_STRING:
				# Escape quotes in strings and wrap in quotes
				var escaped = value.replace("\\", "\\\\").replace("\"", "\\\"")
				replacement = '"%s"' % escaped
			TYPE_BOOL:
				replacement = "true" if value else "false"
			TYPE_INT, TYPE_FLOAT:
				replacement = str(value)
			_:
				# Fallback: convert to string and quote if it looks like text
				var str_val = str(value)
				if str_val.is_valid_int() or str_val.is_valid_float():
					replacement = str_val
				else:
					replacement = '"%s"' % str_val.replace("\"", "\\\"")
		
		# Use word boundaries to avoid replacing substrings
		# e.g., "love" should not replace "beloved"
		result = _replace_word_boundary(result, key, replacement)
	
	return result


static func _replace_word_boundary(text: String, word: String, replacement: String) -> String:
	"""
	Replace a word only when it appears as a complete token.
	Simple implementation: check for non-alphanumeric boundaries.
	"""
	var result = text
	var pattern = "(^|[^a-zA-Z0-9_])" + word + "($|[^a-zA-Z0-9_])"
	
	# Simple approach: split and rebuild
	var tokens = _tokenize_expression(text)
	var new_tokens = []
	
	for token in tokens:
		if token == word:
			new_tokens.append(replacement)
		else:
			new_tokens.append(token)
	
	return " ".join(new_tokens) if new_tokens else text


static func _tokenize_expression(expr: String) -> Array:
	"""
	Simple tokenizer for condition expressions.
	Splits on operators and whitespace while preserving them.
	"""
	var tokens = []
	var current = ""
	var in_string = false
	var escape_next = false
	
	for i in range(expr.length()):
		var c = expr[i]
		
		if escape_next:
			current += c
			escape_next = false
			continue
		
		if c == '\\':
			current += c
			escape_next = true
			continue
		
		if c == '"':
			in_string = !in_string
			current += c
			continue
		
		if in_string:
			current += c
			continue
		
		# Operators and delimiters
		if c in [" ", "\t", "\n", "(", ")", "!", "=", "<", ">", "&", "|", ",", "+", "-", "*", "/"]:
			if current.strip_edges() != "":
				tokens.append(current.strip_edges())
				current = ""
			# Handle multi-char operators
			if c in ["=", "<", ">", "&", "|"] and i + 1 < expr.length() and expr[i+1] == c:
				tokens.append(c + c)
				i += 1
			elif c != " " and c != "\t" and c != "\n":
				tokens.append(c)
		else:
			current += c
	
	if current.strip_edges() != "":
		tokens.append(current.strip_edges())
	
	return tokens


# Utility: Get all variable names referenced in a condition string
static func get_referenced_vars(condition_str: String) -> Array:
	"""
	Extract variable names that appear in the condition.
	Useful for dependency tracking or UI updates.
	"""
	var vars_found = []
	
	for key in Global.game_variables.keys():
		# Simple check: if key appears as a word in the condition
		var pattern = "(^|[^a-zA-Z0-9_])" + key + "($|[^a-zA-Z0-9_])"
		if condition_str.find(key) != -1:
			# Additional check: ensure it's not part of a longer word
			var idx = 0
			while idx != -1:
				idx = condition_str.find(key, idx)
				if idx == -1:
					break
				var before_ok = idx == 0 or not condition_str[idx-1].is_valid_identifier()
				var after_ok = idx + key.length() >= condition_str.length() or not condition_str[idx + key.length()].is_valid_identifier()
				if before_ok and after_ok and not key in vars_found:
					vars_found.append(key)
				idx += 1
	
	return vars_found
