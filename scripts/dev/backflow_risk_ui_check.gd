extends SceneTree

const RunStateClass = preload("res://scripts/core/run_state.gd")
const RunDirectorClass = preload("res://scripts/core/run_director.gd")

const TEST_SLOT = 41

var failures = []

func _init() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	_run_check.call_deferred(scene)

func _run_check(scene) -> void:
	for _frame in range(3):
		await process_frame
	var state = RunStateClass.new()
	var director = RunDirectorClass.new()
	director.setup(state, TEST_SLOT, false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {}, false, "normal")
	scene.state = state
	scene.director = director
	scene.session_active = true

	var expectations = {
		0: "stable",
		7: "stable",
		8: "caution",
		13: "caution",
		14: "caution",
		15: "danger",
		24: "danger",
		25: "critical"
	}
	for count_variant in expectations:
		var count = int(count_variant)
		var risk = scene._backflow_risk_state(count)
		_expect(str(risk.get("id", "")) == str(expectations[count]), "Backflow %d resolves to %s" % [count, expectations[count]])

	var fourteen = scene._backflow_risk_state(14)
	_expect(int(fourteen.get("remaining", -1)) == 1 and str(fourteen.get("next_label", "")) == "危険", "Backflow 14 warns that danger is one trigger away")
	_expect(scene._backflow_cumulative_text(14).contains("注意・あと1回で危険"), "Backflow 14 full text exposes the imminent danger boundary")
	_expect(scene._backflow_compact_count_text(14).contains("注意・残1"), "Backflow 14 compact text fits the battle resource")
	_expect(scene._backflow_cumulative_text(15).contains("危険"), "Backflow 15 enters danger")
	_expect(scene._backflow_cumulative_text(24).contains("危険・あと1回で臨界"), "Backflow 24 warns that critical is one trigger away")
	_expect(scene._backflow_cumulative_text(25).contains("臨界"), "Backflow 25 enters critical")
	var original_rules = director.data.ending_rules.duplicate(true)
	director.data.ending_rules["routes"] = {"true": {"backflow_max": 20}, "normal": {"backflow_max": 3}, "fiction": {"backflow_max": -1}}
	director.data.ending_rules["backflow"] = {"bad_min": 2}
	_expect(str(scene._backflow_risk_state(14).get("id", "")) == "caution", "malformed Backflow thresholds fall back to the standard bands")
	director.data.ending_rules = original_rules

	state.backflow_total_count = 14
	scene._refresh_ui()
	var header_value = str(scene.header_resource_values.get("backflow", {}).get("value").text)
	_expect(header_value.contains("注意・あと1回で危険"), "persistent header shows the Backflow risk phrase")
	state.pending_backflow_count = 2
	scene._refresh_ui()
	var meter = scene.header_resource_values.backflow
	_expect(meter.value.text.contains("予約×2") and meter.panel.tooltip_text.contains("次の戦闘"), "Header should show how the reservations resolve")
	state.pending_backflow_count = 0
	scene._refresh_ui()
	_expect(not meter.value.text.contains("予約"), "Stale reservation in header")
	var tooltip = scene._backflow_count_tooltip()
	_expect(tooltip.contains("安定 0–7") and tooltip.contains("危険 15–24") and tooltip.contains("あと1回の逆流で「危険」"), "Backflow tooltip explains bands and the next boundary")

	state.tutorial_mode = true
	_expect(scene._backflow_cumulative_text(14) == "累計14回", "tutorial cumulative text omits main-run risk labels")
	_expect(not scene._backflow_count_tooltip().contains("結末の方向"), "tutorial tooltip omits main-run ending guidance")

	director.delete_saved_run(TEST_SLOT)
	if not failures.is_empty():
		for failure in failures:
			push_error(str(failure))
		scene.queue_free()
		quit(1)
		return
	print("BACKFLOW_RISK_UI_OK")
	scene.queue_free()
	await process_frame
	quit()

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
