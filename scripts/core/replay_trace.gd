extends RefCounted
class_name ReplayTrace

const FORMAT_VERSION = 1

var seed = 0
var profile = {}
var entries = []

func begin(initial_seed: int, initial_profile: Dictionary = {}) -> void:
	seed = initial_seed
	profile = initial_profile.duplicate(true)
	entries = []

func record(command: Dictionary, before_state, before_rng_state: int, after_state, after_rng_state: int) -> void:
	entries.append({
		"index": entries.size(),
		"command": command.duplicate(true),
		"before_phase": str(before_state.phase),
		"before_rng_state": str(before_rng_state),
		"before_digest": state_digest(before_state),
		"after_phase": str(after_state.phase),
		"after_rng_state": str(after_rng_state),
		"after_digest": state_digest(after_state)
	})

func to_dict() -> Dictionary:
	return {
		"version": FORMAT_VERSION,
		"seed": seed,
		"profile": profile.duplicate(true),
		"entries": entries.duplicate(true)
	}

func from_dict(payload: Dictionary) -> bool:
	if int(payload.get("version", 0)) != FORMAT_VERSION:
		return false
	var payload_entries = payload.get("entries", [])
	if typeof(payload_entries) != TYPE_ARRAY:
		return false
	seed = int(payload.get("seed", 0))
	profile = _dict(payload.get("profile", {})).duplicate(true)
	entries = payload_entries.duplicate(true)
	return true

func verify_checkpoint(index: int, state, rng_state: int, after: bool) -> String:
	if index < 0 or index >= entries.size():
		return "replay checkpoint %d is out of range" % index
	var entry = _dict(entries[index])
	var prefix = "after" if after else "before"
	var expected_phase = str(entry.get("%s_phase" % prefix, ""))
	var expected_rng = str(entry.get("%s_rng_state" % prefix, ""))
	var expected_digest = str(entry.get("%s_digest" % prefix, ""))
	if str(state.phase) != expected_phase:
		return "checkpoint %d %s phase mismatch: expected %s, got %s" % [index, prefix, expected_phase, str(state.phase)]
	if str(rng_state) != expected_rng:
		return "checkpoint %d %s RNG mismatch" % [index, prefix]
	var actual_digest = state_digest(state)
	if actual_digest != expected_digest:
		return "checkpoint %d %s state digest mismatch: expected %s, got %s" % [index, prefix, expected_digest, actual_digest]
	return ""

static func state_digest(state) -> String:
	var payload = state if typeof(state) == TYPE_DICTIONARY else state.to_dict()
	return JSON.stringify(_canonical(payload)).sha256_text()

static func _canonical(value):
	if typeof(value) == TYPE_DICTIONARY:
		var result = {}
		var keys = value.keys()
		keys.sort_custom(func(a, b): return str(a) < str(b))
		for key in keys:
			result[str(key)] = _canonical(value[key])
		return result
	if typeof(value) == TYPE_ARRAY:
		var result = []
		for item in value:
			result.append(_canonical(item))
		return result
	return value

static func _dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
