extends SceneTree

const RunDirector = preload("res://scripts/core/run_director.gd")
const RunState = preload("res://scripts/core/run_state.gd")

const TEST_SLOT = 99

func _init() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	_run_check.call_deferred(scene)

func _run_check(scene) -> void:
	for _frame in range(3):
		await process_frame
	var ended_state = RunState.new()
	var ended_director = RunDirector.new()
	ended_director.setup(ended_state, TEST_SLOT, false)
	ended_director.delete_saved_run(TEST_SLOT)
	var manager = ended_director.save_manager
	var future = JSON.stringify({"version": manager.SAVE_VERSION + 1, "run": {"day": 3}})
	for future_path in [manager._slot_path(TEST_SLOT), manager._backup_slot_path(TEST_SLOT)]:
		ended_director.delete_saved_run(TEST_SLOT)
		for day in [1, 2]:
			if not manager.save_game({"run": {"day": day}}, TEST_SLOT):
				_fail(scene, ended_director, "Failed to prepare navigation fixture")
				return
		var file = FileAccess.open(future_path, FileAccess.WRITE)
		file.store_string(future)
		file.close()
		scene._start_slot(TEST_SLOT, true)
		if scene.session_active or not scene.title_status_label.visible:
			_fail(scene, ended_director, "Continue entered a session that cannot save beside newer data")
			return
		scene._show_run_mode_prompt(TEST_SLOT)
		scene._start_pending_run_mode("normal")
		if scene.session_active or scene.run_mode_prompt_panel.visible or FileAccess.get_file_as_string(future_path) != future:
			_fail(scene, ended_director, "New Game must respect newer saves and backups")
			return
	ended_director.delete_saved_run(TEST_SLOT)
	ended_director.loop_index = 2
	ended_state.reset(ended_director.data.run_config, ended_director.data.starting_deck(), 2, {}, false)
	ended_director._finish_instant_ending("ed_normal_clear", "navigation check")

	var summary = ended_director.save_manager.slot_summary(TEST_SLOT)
	if scene._save_summary_can_continue(summary):
		_fail(scene, ended_director, "An ended save was still marked as continuable")
		return

	scene._start_slot(TEST_SLOT, true)
	for _frame in range(3):
		await process_frame
	if scene.run_mode_prompt_panel == null or not scene.run_mode_prompt_panel.visible:
		_fail(scene, scene.director, "An ended save did not open the New Game mode selection")
		return
	scene._start_pending_run_mode("normal")
	for _frame in range(3):
		await process_frame
	if scene.state == null or scene.state.phase == "ended":
		_fail(scene, scene.director, "Mode confirmation restored the ending instead of starting a New Game")
		return
	if scene.state.loop_index != 3:
		_fail(scene, scene.director, "The New Game did not advance to the next loop")
		return
	if scene.state.run_mode != "normal":
		_fail(scene, scene.director, "The selected mode was not applied to the New Game")
		return

	scene.director.delete_saved_run(TEST_SLOT)
	print("ENDED_NEW_GAME_NAVIGATION_OK")
	scene.queue_free()
	await process_frame
	quit()

func _fail(scene, director, message: String) -> void:
	if director != null:
		director.delete_saved_run(TEST_SLOT)
	push_error(message)
	if scene != null:
		scene.queue_free()
	quit(1)
