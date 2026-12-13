extends SceneTree

const RunState = preload("res://scripts/core/run_state.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")
const BUDGET_PATH = "res://scripts/dev/performance_budgets.json"
const SLOT_ID = 97
const FIXTURE_SEED = 424242
const PHASES = ["day", "event", "night_map", "battle"]
# Sixty samples keep the top 5% separate from the p95 used by the gate.
const REFRESH_SAMPLES = 60

var _failures: Array = []

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var budgets = _load_json(BUDGET_PATH)
	if budgets.is_empty() or int(budgets.get("version", 0)) != 1:
		_fail("performance budget file is missing or unsupported")
		return
	var report = {
		"version": 1,
		"godot_version": str(Engine.get_version_info().get("string", "unknown")),
		"platform": OS.get_name(),
		"fixture_seed": FIXTURE_SEED,
		"display_driver": DisplayServer.get_name(),
		"phases": {}
	}
	for phase in PHASES:
		var metrics = await _measure_phase(phase)
		report["phases"][phase] = metrics
		_check_budget(phase, metrics, budgets)
	var output_path = OS.get_environment("COGAME_PERFORMANCE_REPORT") if OS.has_environment("COGAME_PERFORMANCE_REPORT") else "res://outputs/performance_report.json"
	_write_report(output_path, report)
	if not _failures.is_empty():
		for failure in _failures:
			push_error(str(failure))
		quit(1)
		return
	print("PERFORMANCE_BUDGET_OK %s" % JSON.stringify(report["phases"]))
	quit(0)

func _measure_phase(phase: String) -> Dictionary:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	for _frame in range(3):
		await process_frame
	scene.settings["animation_speed"] = 0.0
	scene.settings["repeat_run_assist"] = false
	scene.session_active = true
	scene.state = RunState.new()
	scene.director = RunDirector.new()
	scene.director.setup(scene.state, SLOT_ID, false)
	scene.director.rng.seed = FIXTURE_SEED
	scene.director.begin_new_run(true)
	scene.title_overlay.visible = false
	scene.game_root.visible = true
	_prepare_phase(scene, phase)
	scene._refresh_ui()
	for _frame in range(5):
		await process_frame
	if scene.state.phase != phase:
		_failures.append("expected phase %s, got %s" % [phase, scene.state.phase])
	# Moving the panel must not detach and re-enter its entire subtree.
	var on_panel_exit = func(): _failures.append("%s detached the action panel during refresh" % phase)
	scene.action_panel_node.tree_exiting.connect(on_panel_exit, CONNECT_ONE_SHOT)
	var refresh_ms: Array[float] = []
	for _sample in range(REFRESH_SAMPLES):
		var started = Time.get_ticks_usec()
		scene._refresh_ui()
		refresh_ms.append(float(Time.get_ticks_usec() - started) / 1000.0)
		await process_frame
	if scene.action_panel_node.tree_exiting.is_connected(on_panel_exit):
		scene.action_panel_node.tree_exiting.disconnect(on_panel_exit)
	refresh_ms.sort()
	var runtime = scene.runtime_diagnostics.snapshot()
	var metrics = {
		"refresh_p50_ms": _percentile(refresh_ms, 0.50),
		"refresh_p95_ms": _percentile(refresh_ms, 0.95),
		"refresh_max_ms": refresh_ms[-1],
		"node_count": int(runtime.get("node_count", 0)),
		"object_count": int(runtime.get("object_count", 0)),
		"resource_count": int(runtime.get("resource_count", 0)),
		"orphan_node_count": int(runtime.get("orphan_node_count", 0)),
		"static_memory_mb": float(runtime.get("static_memory_bytes", 0)) / 1048576.0,
		"sample_count": REFRESH_SAMPLES
	}
	if scene.se_player != null:
		scene.se_player.queue_free()
		scene.se_player = null
	if scene.bgm_player != null:
		scene.bgm_player.queue_free()
		scene.bgm_player = null
	scene.director.delete_saved_run(SLOT_ID)
	scene.director = null
	scene.state = null
	scene.queue_free()
	for _frame in range(4):
		await process_frame
	return metrics

func _prepare_phase(scene, phase: String) -> void:
	match phase:
		"day":
			scene.state.phase = "day"
			scene.state.day_actions_left = 2
		"event":
			var event = scene.director.data.get_event("ev_loop2_day1_room")
			scene.director._open_event(event, "day", false)
		"night_map":
			scene.director._open_night_map()
		"battle":
			var templates = scene.director.data.encounter_templates
			if not templates.is_empty():
				scene.director.debug_start_encounter_template(str(templates[0].get("id", "")))

func _check_budget(phase: String, metrics: Dictionary, budgets: Dictionary) -> void:
	var global_budget = _dict(budgets.get("global", {}))
	var phase_budget = _dict(_dict(budgets.get("phases", {})).get(phase, {}))
	_check_max(phase, "refresh_p95_ms", float(metrics.get("refresh_p95_ms", 0.0)), float(global_budget.get("refresh_p95_ms", 0.0)))
	_check_max(phase, "static_memory_mb", float(metrics.get("static_memory_mb", 0.0)), float(global_budget.get("static_memory_mb", 0.0)))
	_check_max(phase, "orphan_node_count", float(metrics.get("orphan_node_count", 0)), float(global_budget.get("orphan_node_count", 0)))
	for key in ["node_count", "object_count", "resource_count"]:
		_check_max(phase, key, float(metrics.get(key, 0)), float(phase_budget.get(key, 0)))

func _check_max(phase: String, metric: String, actual: float, maximum: float) -> void:
	if maximum <= 0.0 and actual <= 0.0:
		return
	if maximum <= 0.0 or actual > maximum:
		_failures.append("%s %s %.3f exceeds budget %.3f" % [phase, metric, actual, maximum])

func _write_report(path: String, report: Dictionary) -> void:
	var absolute_dir = ProjectSettings.globalize_path(path.get_base_dir())
	DirAccess.make_dir_recursive_absolute(absolute_dir)
	var file = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_failures.append("could not write performance report")
		return
	file.store_string(JSON.stringify(report, "  "))

func _load_json(path: String) -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}

func _percentile(sorted: Array[float], percentile: float) -> float:
	var index = clampi(ceili(sorted.size() * percentile) - 1, 0, sorted.size() - 1)
	return float(sorted[index])

func _dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
