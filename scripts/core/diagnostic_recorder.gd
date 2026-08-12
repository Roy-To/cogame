extends RefCounted
class_name DiagnosticRecorder

const MAX_ACTIONS = 64
const MAX_WARNINGS = 32

var _actions: Array = []
var _warnings: Array = []

func record_command(before_phase: String, command_id: String, argument, after_phase: String, rng_state = 0) -> void:
	_actions.append({
		"elapsed_ms": Time.get_ticks_msec(),
		"before_phase": _safe_identifier(before_phase),
		"command": _safe_identifier(command_id),
		"argument": _safe_argument(argument),
		"after_phase": _safe_identifier(after_phase),
		"rng_state": str(rng_state)
	})
	_trim(_actions, MAX_ACTIONS)

func record_warning(code: String) -> void:
	_warnings.append({"elapsed_ms": Time.get_ticks_msec(), "code": _safe_identifier(code)})
	_trim(_warnings, MAX_WARNINGS)

func actions() -> Array:
	return _actions.duplicate(true)

func warnings() -> Array:
	return _warnings.duplicate(true)

func _safe_argument(value):
	if value == null or typeof(value) in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT]:
		return value
	if typeof(value) == TYPE_STRING:
		var text = str(value)
		if text.length() <= 96 and _is_identifier_text(text):
			return text
	return "[redacted]"

func _safe_identifier(value: String) -> String:
	if value.length() <= 96 and _is_identifier_text(value):
		return value
	return "redacted"

func _is_identifier_text(value: String) -> bool:
	if value == "":
		return true
	for index in range(value.length()):
		var code = value.unicode_at(index)
		var allowed = (code >= 48 and code <= 57) or (code >= 97 and code <= 122) or code in [45, 46, 58, 95]
		if not allowed:
			return false
	return true

func _trim(items: Array, limit: int) -> void:
	while items.size() > limit:
		items.remove_at(0)
