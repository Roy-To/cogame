extends SceneTree

const RunHistoryService = preload("res://scripts/core/run_history_service.gd")

var failures = []

func _init() -> void:
	var service = RunHistoryService.new()
	var history = [
		{"run_mode": "normal", "group": "loop2", "ending_id": "ed_normal_clear", "active_play_seconds": 900.0, "battle_seconds": 500.0, "story_seconds": 200.0, "battle_count": 20, "retire_count": 0},
		{"run_mode": "normal", "group": "loop2", "ending_id": "ed_bad1", "active_play_seconds": 1200.0, "battle_seconds": 700.0, "story_seconds": 300.0, "battle_count": 22, "retire_count": 2},
		{"run_mode": "normal", "group": "loop3_plus", "ending_id": "ed_secret_margin", "active_play_seconds": 720.0, "battle_count": 14, "retire_count": -1},
		{"run_mode": "hard", "group": "loop3_plus", "ending_id": "ed_fiction_clear", "active_play_seconds": 600.0, "battle_count": 12, "retire_count": 1},
		{"group": "loop3_plus", "ending_id": "ed_bad2", "active_play_seconds": 500.0, "battle_count": 10, "retire_count": -1},
		{"run_mode": "hard", "group": "tutorial", "ending_id": "ed_hospital", "active_play_seconds": 100.0, "battle_count": 2, "retire_count": 4}
	]
	var loop2 = service.average(history, "loop2")
	_expect(int(loop2.get("count", 0)) == 2, "Loop2 average counts matching rows")
	_expect(is_equal_approx(float(loop2.get("active_play_seconds", 0.0)), 1050.0), "Loop2 average preserves active time")
	_expect(is_equal_approx(float(loop2.get("battle_seconds", 0.0)), 600.0), "Loop2 average preserves battle time")
	_expect(is_equal_approx(float(loop2.get("story_seconds", 0.0)), 250.0), "Loop2 average preserves story time")
	_expect(is_equal_approx(float(loop2.get("battle_count", 0.0)), 21.0), "Loop2 average preserves battle count")
	var normal = service.mode_summary(history, "normal")
	_expect(int(normal.get("count", 0)) == 3 and int(normal.get("clear_count", 0)) == 2, "Normal summary classifies main-game clears")
	_expect(is_equal_approx(float(normal.get("clear_rate", 0.0)), 2.0 / 3.0), "Normal summary calculates clear rate")
	_expect(int(normal.get("retire_sample_count", 0)) == 2 and is_equal_approx(float(normal.get("retire_count", 0.0)), 1.0), "Normal summary excludes unavailable Retire rows")
	var hard = service.mode_summary(history, "hard")
	_expect(int(hard.get("count", 0)) == 2 and int(hard.get("clear_count", 0)) == 1, "Hard summary excludes tutorial rows and preserves legacy mode fallback")
	_expect(int(service.average(history, "missing").get("count", -1)) == 0, "Unknown group returns an empty summary")
	_expect(int(service.mode_summary([], "normal").get("count", -1)) == 0, "Empty mode history returns an empty summary")
	if failures.is_empty():
		print("Run history service checks: ok")
		quit(0)
		return
	for failure in failures:
		push_error(str(failure))
	quit(1)

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
