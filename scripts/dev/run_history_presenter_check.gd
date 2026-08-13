extends SceneTree

const RunHistoryPresenter = preload("res://scripts/ui/presenters/run_history_presenter.gd")

var failures = []


func _init() -> void:
	var presenter = RunHistoryPresenter.new()
	_expect(presenter.format_duration(-1.0) == "00:00", "negative duration clamps to zero")
	_expect(presenter.format_duration(754.0) == "12:34", "minute duration is formatted")
	_expect(presenter.format_duration(3661.0) == "1:01:01", "hour duration is formatted")
	_expect(presenter.comparison_text([], "normal") == "", "empty history has no ending comparison")
	_expect(presenter.config_text([], []) == presenter.EMPTY_HISTORY_TEXT, "empty history keeps the Config guidance")

	var history = [
		{"loop_index": 2, "run_mode": "normal", "group": "loop2", "ending_id": "ed_normal_clear", "ending_title": "NORMAL END", "active_play_seconds": 900.0, "battle_count": 20, "retire_count": 0},
		{"loop_index": 2, "run_mode": "normal", "group": "loop2", "ending_id": "ed_bad1", "active_play_seconds": 1200.0, "battle_count": 22, "retire_count": 2},
		{"loop_index": 3, "run_mode": "normal", "group": "loop3_plus", "ending_id": "ed_secret_margin", "ending_title": "SECRET END", "active_play_seconds": 720.0, "battle_count": 14, "retire_count": -1},
		{"loop_index": 4, "run_mode": "hard", "group": "loop3_plus", "ending_id": "ed_true_clear", "ending_title": "TRUE END", "active_play_seconds": 600.0, "battle_count": 12, "retire_count": 1},
		{"loop_index": 1, "run_mode": "hard", "group": "tutorial", "ending_id": "ed_hospital", "active_play_seconds": 100.0, "battle_count": 2, "retire_count": 3}
	]
	var comparison = presenter.comparison_text(history, "normal")
	_expect(comparison.contains("Normal　クリア 2/3（67%） / Retire平均 1.0"), "ending comparison includes mode clear and measured Retire summary")
	_expect(comparison.contains("Loop2 17:30 / 21.0戦"), "ending comparison includes Loop2 average")
	_expect(comparison.contains("Loop3+ 11:00 / 13.0戦"), "ending comparison includes Loop3+ average")

	var config = presenter.config_text(history, [{"id": "ed_bad1", "title": "BAD END"}, {"id": "ed_hospital", "title": "HOSPITAL"}])
	_expect(config.contains("Normal　クリア 2/3（67%） / Retire平均 1.0（計測n=2）"), "Config text includes measured sample count")
	_expect(config.contains("Hard　クリア 1/1（100%） / Retire平均 1.0（計測n=1）"), "Config text excludes tutorial from mode summary")
	_expect(config.contains("Loop 2 平均　17:30 / 21.0戦（n=2）"), "Config text includes Loop2 tempo")
	_expect(config.contains("Loop 3+ 平均　11:00 / 13.0戦（n=2）"), "Config text includes Loop3+ tempo")
	_expect(config.contains("Loop 4 / Hard　TRUE END　10:00 / 12戦 / Retire 1"), "Config text formats recent Hard row")
	_expect(config.contains("Loop 2 / Normal　BAD END　20:00 / 22戦 / Retire 2"), "Config text resolves a legacy ending title")
	_expect(config.contains("Tutorial / Hard　HOSPITAL　01:40 / 2戦 / Retire 3"), "Config text formats tutorial and achievement fallback")

	if failures.is_empty():
		print("Run history presenter checks: ok")
		quit(0)
		return
	for failure in failures:
		push_error(str(failure))
	quit(1)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
