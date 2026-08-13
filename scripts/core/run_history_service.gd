extends RefCounted

const CLEAR_ENDING_IDS = ["ed_normal_clear", "ed_true_clear", "ed_fiction_clear", "ed_secret_margin"]
const RUN_MODE_NORMAL = "normal"
const RUN_MODE_HARD = "hard"

func average(history: Array, group: String) -> Dictionary:
	var count = 0
	var active_total = 0.0
	var battle_total = 0.0
	var story_total = 0.0
	var battle_count_total = 0.0
	for item_variant in history:
		var item = _dict(item_variant)
		if str(item.get("group", "")) != group:
			continue
		count += 1
		active_total += float(item.get("active_play_seconds", 0.0))
		battle_total += float(item.get("battle_seconds", 0.0))
		story_total += float(item.get("story_seconds", 0.0))
		battle_count_total += float(item.get("battle_count", 0.0))
	if count <= 0:
		return {"count": 0}
	return {
		"count": count,
		"active_play_seconds": active_total / float(count),
		"battle_seconds": battle_total / float(count),
		"story_seconds": story_total / float(count),
		"battle_count": battle_count_total / float(count)
	}

func mode_summary(history: Array, run_mode: String) -> Dictionary:
	var mode = _run_mode(run_mode, RUN_MODE_NORMAL)
	var count = 0
	var clear_count = 0
	var retire_sample_count = 0
	var retire_total = 0.0
	for item_variant in history:
		var item = _dict(item_variant)
		if str(item.get("group", "")) == "tutorial" or _run_mode(item.get("run_mode", RUN_MODE_HARD), RUN_MODE_HARD) != mode:
			continue
		count += 1
		if str(item.get("ending_id", "")) in CLEAR_ENDING_IDS:
			clear_count += 1
		var retire_count = int(item.get("retire_count", -1))
		if retire_count >= 0:
			retire_sample_count += 1
			retire_total += retire_count
	if count <= 0:
		return {"count": 0}
	return {
		"count": count,
		"clear_count": clear_count,
		"clear_rate": float(clear_count) / float(count),
		"retire_sample_count": retire_sample_count,
		"retire_count": retire_total / float(retire_sample_count) if retire_sample_count > 0 else 0.0
	}

func _run_mode(value, fallback: String) -> String:
	var candidate = str(value).to_lower()
	if candidate == RUN_MODE_NORMAL or candidate == RUN_MODE_HARD:
		return candidate
	return fallback

func _dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
