extends RefCounted

const RunHistoryService = preload("res://scripts/core/run_history_service.gd")

const EMPTY_HISTORY_TEXT = "完走すると、Normal / Hard のクリア・Retire傾向、周回テンポ、直近5周がここに記録されます。"

var service = RunHistoryService.new()


func format_duration(seconds: float) -> String:
	var total_seconds = maxi(0, int(round(seconds)))
	var hours = int(total_seconds / 3600)
	var minutes = int((total_seconds % 3600) / 60)
	var remaining_seconds = total_seconds % 60
	if hours > 0:
		return "%d:%02d:%02d" % [hours, minutes, remaining_seconds]
	return "%02d:%02d" % [minutes, remaining_seconds]


func comparison_text(history: Array, run_mode: String) -> String:
	var lines = []
	var mode_summary = service.mode_summary(history, run_mode)
	if int(mode_summary.get("count", 0)) > 0:
		lines.append("モード履歴：%s" % mode_summary_text(run_mode, mode_summary, false))
	var parts = []
	var loop2_average = service.average(history, "loop2")
	var loop3_average = service.average(history, "loop3_plus")
	if int(loop2_average.get("count", 0)) > 0:
		parts.append("Loop2 %s / %.1f戦" % [
			format_duration(float(loop2_average.get("active_play_seconds", 0.0))),
			float(loop2_average.get("battle_count", 0.0))
		])
	if int(loop3_average.get("count", 0)) > 0:
		parts.append("Loop3+ %s / %.1f戦" % [
			format_duration(float(loop3_average.get("active_play_seconds", 0.0))),
			float(loop3_average.get("battle_count", 0.0))
		])
	if not parts.is_empty():
		lines.append("履歴平均：%s" % "　".join(parts))
	return "" if lines.is_empty() else "\n%s" % "\n".join(lines)


func config_text(history: Array, achievements: Array) -> String:
	if history.is_empty():
		return EMPTY_HISTORY_TEXT
	var lines = []
	var has_mode_summary = false
	for run_mode in ["normal", "hard"]:
		var summary = service.mode_summary(history, run_mode)
		if int(summary.get("count", 0)) <= 0:
			continue
		if not has_mode_summary:
			lines.append("モード別（本編）")
			has_mode_summary = true
		lines.append(mode_summary_text(run_mode, summary, true))
	if has_mode_summary:
		lines.append("")
	lines.append("周回テンポ")
	_append_loop_average(lines, history, "loop2", "Loop 2")
	_append_loop_average(lines, history, "loop3_plus", "Loop 3+")
	lines.append("")
	lines.append("直近の完走")
	var first_index = maxi(0, history.size() - 5)
	for index in range(history.size() - 1, first_index - 1, -1):
		var item = _dict(history[index])
		var recent_line = "%s　%s　%s / %d戦" % [
			loop_label(item),
			ending_label(item, achievements),
			format_duration(float(item.get("active_play_seconds", 0.0))),
			int(item.get("battle_count", 0))
		]
		var retire_count = int(item.get("retire_count", -1))
		if retire_count >= 0:
			recent_line += " / Retire %d" % retire_count
		lines.append(recent_line)
	return "\n".join(lines)


func mode_summary_text(run_mode: String, summary: Dictionary, show_sample_count: bool) -> String:
	var count = int(summary.get("count", 0))
	var clear_count = int(summary.get("clear_count", 0))
	var clear_percent = int(round(float(summary.get("clear_rate", 0.0)) * 100.0))
	var retire_sample_count = int(summary.get("retire_sample_count", 0))
	var retire_text = "Retire平均 —"
	if retire_sample_count > 0:
		retire_text = "Retire平均 %.1f" % float(summary.get("retire_count", 0.0))
		if show_sample_count:
			retire_text += "（計測n=%d）" % retire_sample_count
	return "%s　クリア %d/%d（%d%%） / %s" % [_run_mode_label(run_mode), clear_count, count, clear_percent, retire_text]


func loop_label(item: Dictionary) -> String:
	var group = str(item.get("group", ""))
	var label = "Tutorial"
	if group == "loop2":
		label = "Loop 2"
	elif group != "tutorial":
		label = "Loop %d" % maxi(3, int(item.get("loop_index", 3)))
	return "%s / %s" % [label, _run_mode_label(item.get("run_mode", "hard"))]


func ending_label(item: Dictionary, achievements: Array) -> String:
	var stored_title = str(item.get("ending_title", ""))
	if stored_title != "":
		return stored_title
	var ending_id = str(item.get("ending_id", ""))
	for achievement_variant in achievements:
		var achievement = _dict(achievement_variant)
		if str(achievement.get("id", "")) == ending_id:
			return str(achievement.get("title", ending_id))
	return ending_id if ending_id != "" else "Ending"


func _append_loop_average(lines: Array, history: Array, group: String, label: String) -> void:
	var average = service.average(history, group)
	if int(average.get("count", 0)) <= 0:
		return
	lines.append("%s 平均　%s / %.1f戦（n=%d）" % [
		label,
		format_duration(float(average.get("active_play_seconds", 0.0))),
		float(average.get("battle_count", 0.0)),
		int(average.get("count", 0))
	])


func _run_mode_label(value) -> String:
	return "Hard" if str(value).to_lower() == "hard" else "Normal"


func _dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
