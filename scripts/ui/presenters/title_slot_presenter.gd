extends RefCounted


func quick_actions(default_summary: Dictionary) -> Dictionary:
	var has_save = bool(default_summary.get("has_save", false))
	var ended = has_save and str(default_summary.get("phase", "")) == "ended"
	var can_continue = can_continue(default_summary)
	var continue_tooltip = "保存から再開する。"
	if not can_continue:
		continue_tooltip = "エンディング到達済みです。New Game から次のランを始めてください。" if has_save else "ロード可能な保存がない。"
	var newer = bool(default_summary.get("has_newer_save", false))
	var notice = ""
	if newer:
		notice = "新しいバージョンの保存データです。ゲームを更新してください。"
	elif default_summary.get("is_corrupt", false):
		notice = "保存データが破損しています。New Game で置き換えられます。"
	elif default_summary.get("from_backup", false):
		notice = "バックアップから復元できます。" if not ended else "バックアップに完走記録があります。"
	elif ended:
		notice = "エンディングの記録を引き継いで次のランを始められます。"
	var new_tooltip = "現在の進行を最初から始める。チュートリアル完走などの記録は保持される。"
	if ended:
		new_tooltip = "エンディングの記録を保持して、次のランを始める。"
	if newer or default_summary.get("is_corrupt", false):
		new_tooltip = notice
	if notice != "":
		continue_tooltip = notice
	return {
		"notice": notice,
		"new_disabled": newer,
		"continue_visible": not ended,
		"continue_disabled": not can_continue,
		"continue_tooltip": continue_tooltip,
		"new_tooltip": new_tooltip
	}


func slot_view(summary: Dictionary, phase_title: Callable) -> Dictionary:
	if summary.get("has_newer_save", false):
		var notice = quick_actions(summary).notice
		return {
			"can_continue": false, "summary_text": notice, "meta_text": "", "body_text": "",
			"new_text": "更新が必要です", "new_tooltip": notice, "delete_visible": false
		}
	var has_save = bool(summary.get("has_save", false))
	var has_files = bool(summary.get("has_files", has_save))
	var is_corrupt = bool(summary.get("is_corrupt", false))
	var ended = has_save and str(summary.get("phase", "")) == "ended"
	return {
		"can_continue": can_continue(summary),
		"summary_text": _summary_text(summary, phase_title),
		"meta_text": _meta_text(summary),
		"body_text": _body_text(summary),
		"new_text": "破損データを置き換える" if is_corrupt else ("ニューゲームを始める" if ended else ("最初から始める" if has_save else "新しく始める")),
		"new_tooltip": "破損した保存を削除し、新しいプレイで置き換える。" if is_corrupt else ("現在のラン進行をリセットする。プロフィール記録は保持される。" if has_save else "Day 1 から新しいプレイを始める。"),
		"delete_visible": has_files
	}


func can_continue(summary: Dictionary) -> bool:
	return not summary.get("has_newer_save", false) and bool(summary.get("has_save", false)) and not bool(summary.get("is_corrupt", false)) and str(summary.get("phase", "")) != "ended"


func _summary_text(summary: Dictionary, phase_title: Callable) -> String:
	if bool(summary.get("is_corrupt", false)):
		return "保存データが破損しています"
	if not bool(summary.get("has_save", false)):
		return "空きスロット"
	var title = str(summary.get("ending_title", ""))
	var mode_label = _run_mode_label(summary.get("run_mode", "hard"))
	if title != "":
		return "Loop %d / Day %d / %s\nEnding: %s" % [int(summary.get("display_loop", 1)), int(summary.get("day", 1)), mode_label, title]
	var phase = str(summary.get("phase", "day"))
	var phase_label = str(phase_title.call(phase)) if phase_title.is_valid() else phase
	return "Loop %d / Day %d / %s\n%s" % [int(summary.get("display_loop", 1)), int(summary.get("day", 1)), mode_label, phase_label]


func _meta_text(summary: Dictionary) -> String:
	if bool(summary.get("is_corrupt", false)):
		return "メイン保存とバックアップを読み込めません。"
	if not bool(summary.get("has_save", false)):
		return "このスロットは未使用。"
	var pending_backflow_count = int(summary.get("pending_backflow_count", 0))
	var backflow_text = "逆流値 %d  累計 %d回" % [int(summary.get("st", 0)), int(summary.get("backflow_total_count", 0))]
	if pending_backflow_count > 0:
		backflow_text += "  逆流予約 ×%d" % pending_backflow_count
	return "HP %d/%d  MP %d  記憶接触 %d  %s\n更新: %s" % [
		int(summary.get("hp", 0)),
		int(summary.get("max_hp", 0)),
		int(summary.get("mp", 0)),
		int(summary.get("touch_count", 0)),
		backflow_text,
		_format_timestamp(int(summary.get("updated_at_unix", 0)))
	]


func _body_text(summary: Dictionary) -> String:
	if bool(summary.get("is_corrupt", false)):
		return "続行はできません。削除するか、明示的に新しいプレイで置き換えてください。"
	if not bool(summary.get("has_save", false)):
		return "夢に潜る準備はできている。新規開始で Day 1 から入る。"
	var last = str(summary.get("last_message", ""))
	return last if last != "" else "前回のログがまだ無い。"


func _format_timestamp(unix_time: int) -> String:
	if unix_time <= 0:
		return "-"
	var dt = Time.get_datetime_dict_from_unix_time(unix_time)
	return "%04d-%02d-%02d %02d:%02d" % [int(dt.year), int(dt.month), int(dt.day), int(dt.hour), int(dt.minute)]


func _run_mode_label(value) -> String:
	return "Hard" if str(value).to_lower() == "hard" else "Normal"
