extends SceneTree

const RunDirector = preload("res://scripts/core/run_director.gd")
const RunState = preload("res://scripts/core/run_state.gd")

const TEST_SLOT = 96

func _init() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	_run_check.call_deferred(scene)

func _run_check(scene) -> void:
	for _frame in range(3):
		await process_frame
	scene.settings["repeat_run_assist"] = true
	scene.session_active = true

	_prepare_event(scene, 2, "repeat_loop2", true, 1)
	scene._refresh_ui()
	for _frame in range(2):
		await process_frame
	if scene.state.phase != "event":
		_fail(scene, "Loop 2 incorrectly skipped a repeat-marked event")
		return

	_prepare_event(scene, 3, "unseen_loop3", false, 1)
	scene._refresh_ui()
	for _frame in range(2):
		await process_frame
	if scene.state.phase != "event":
		_fail(scene, "Loop 3 incorrectly skipped an unseen event")
		return

	_prepare_event(scene, 3, "repeat_choice_loop3", true, 2)
	scene._refresh_ui()
	for _frame in range(2):
		await process_frame
	if scene.state.phase != "event":
		_fail(scene, "Loop 3 incorrectly auto-selected a multi-choice event")
		return

	scene.settings["repeat_run_assist"] = false
	_prepare_event(scene, 3, "repeat_disabled_loop3", true, 1)
	scene._refresh_ui()
	for _frame in range(2):
		await process_frame
	if scene.state.phase != "event":
		_fail(scene, "Disabled repeat-run assist still auto-advanced an event")
		return

	scene.settings["repeat_run_assist"] = true
	_prepare_event(scene, 3, "repeat_single_loop3", true, 1)
	scene._refresh_ui()
	for _frame in range(3):
		await process_frame
	if scene.state.phase != "day":
		_fail(scene, "Loop 3 did not auto-advance a seen single-choice event")
		return

	scene.state.active_play_seconds = 0.0
	scene.state.phase_play_seconds = {}
	scene.title_overlay.visible = false
	scene.config_overlay.visible = false
	scene.game_root.visible = true
	scene._track_active_playtime(1.0)
	if not is_equal_approx(scene.state.active_play_seconds, 0.5) or not is_equal_approx(float(scene.state.phase_play_seconds.get("day", 0.0)), 0.5):
		_fail(scene, "Focused gameplay time was not accumulated with hitch clamping")
		return
	scene.config_overlay.visible = true
	scene._track_active_playtime(0.25)
	if not is_equal_approx(scene.state.active_play_seconds, 0.5):
		_fail(scene, "Config time was incorrectly counted as active gameplay")
		return
	scene.config_overlay.visible = false
	scene.state.phase = "ended"
	scene.state.ending_id = "ed_normal_clear"
	scene.state.active_play_seconds = 754.0
	scene.state.phase_play_seconds = {"battle": 420.0, "event": 125.0, "card_reward": 15.0}
	scene.state.run_battle_count = 12
	scene.director.run_history = [
		{"group": "loop2", "active_play_seconds": 900.0, "battle_count": 20},
		{"group": "loop3_plus", "active_play_seconds": 600.0, "battle_count": 12}
	]
	var ending_detail = scene._ending_result_detail()
	if not ending_detail.contains("12:34") or not ending_detail.contains("戦闘 07:00") or not ending_detail.contains("物語・選択 02:20") or not ending_detail.contains("戦闘 12回"):
		_fail(scene, "Ending summary did not format total and phase playtime")
		return
	if not ending_detail.contains("Loop2 15:00 / 20.0戦") or not ending_detail.contains("Loop3+ 10:00 / 12.0戦"):
		_fail(scene, "Ending summary did not compare Loop2 and Loop3+ history")
		return

	scene.director.delete_saved_run(TEST_SLOT)
	print("REPEAT_RUN_TEMPO_OK")
	scene.queue_free()
	await process_frame
	quit()

func _prepare_event(scene, loop_index: int, event_id: String, seen_before: bool, choice_count: int) -> void:
	if scene.director != null:
		scene.director.delete_saved_run(TEST_SLOT)
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, TEST_SLOT, false)
	state.reset(director.data.run_config, director.data.starting_deck(), loop_index, {}, false)
	if seen_before:
		director.seen_event_ids.append(event_id)
	var choices = []
	for index in range(choice_count):
		choices.append({"label": "choice %d" % index, "effects": []})
	director._open_event({
		"id": event_id,
		"title": "tempo test",
		"text": "tempo test",
		"choices": choices
	}, "day", false)
	scene.state = state
	scene.director = director

func _fail(scene, message: String) -> void:
	if scene != null and scene.director != null:
		scene.director.delete_saved_run(TEST_SLOT)
	push_error(message)
	if scene != null:
		scene.queue_free()
	quit(1)
