extends SceneTree

const Saves = preload("res://scripts/core/save_manager.gd")
const SLOT = Saves.DEFAULT_SLOT
var failures = []

func _init() -> void:
	# This exercises the real title buttons. Never touch an existing player slot.
	var home = OS.get_environment("COGAME_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(home.simplify_path() + "/"):
		push_error("Run via check.sh in a disposable test home")
		quit(1)
		return
	_run.call_deferred()

func _run() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	# This fixture issues several UI commands synchronously without playing sound.
	scene.se_player.queue_free()
	scene.se_player = null
	var manager = scene.save_manager
	var primary = manager._slot_path(SLOT)
	var backup = manager._backup_slot_path(SLOT)
	if manager._has_save_files(SLOT):
		push_error("Expected a fresh title slot")
		quit(1)
		return
	_expect(scene.title_quick_continue_button.disabled and not scene.title_quick_new_button.disabled, "Empty slot actions")
	_write(primary, "{broken")
	scene._refresh_title_overlay()
	_expect(scene.title_status_label.visible and scene.title_status_label.text.contains("破損"), "Corruption must be visible")
	scene._show_run_mode_prompt(SLOT)
	_expect(scene.run_mode_prompt_label.text.contains("破損"), "Explain corrupt data replacement")
	scene._cancel_run_mode_prompt()
	_expect(scene.title_status_label.visible and scene.title_status_label.text.contains("破損"), "Restore warning after canceling replacement")
	var valid = JSON.stringify({"run": {"phase": "day", "day": 3}})
	var future = JSON.stringify({"version": Saves.SAVE_VERSION + 1, "run": {"day": 4}})
	_write(backup, valid)
	scene._refresh_title_overlay()
	_expect(not scene.title_quick_continue_button.disabled and scene.title_status_label.text.contains("バックアップ"), "Offer recovery")
	scene._show_config_panel()
	var cancel = InputEventKey.new()
	cancel.keycode = KEY_ESCAPE
	cancel.pressed = true
	scene._input(cancel)
	_expect(not scene.config_overlay.visible and scene.title_status_label.visible and scene.title_status_label.text.contains("バックアップ"), "Restore backup notice after leaving Config")
	for files in [[future, valid], [valid, future], [future, "{broken"]]:
		_write(primary, files[0])
		_write(backup, files[1])
		scene._refresh_title_overlay()
		_expect(scene.title_quick_new_button.disabled and scene.title_quick_continue_button.disabled and scene.title_status_label.text.contains("更新"), "Protect future files")
	manager.delete_save(SLOT)
	scene._refresh_title_overlay()
	scene._start_slot_with_tutorial(SLOT, false, false)
	scene.director.tutorial_unlocked = true
	scene.director.seen_endings = ["ed_hospital"]
	scene.state.phase = "day"
	scene.state.day = 3
	scene.state.current_event = {}
	scene._refresh_ui()
	_expect(scene.director.save_run(), "Prepare active run")
	if scene.get("save_retry_button") == null:
		failures.append("Missing retry control")
	else:
		_check_retry(scene, primary, backup)
		_check_replay(scene, primary, backup)
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	manager.delete_save(SLOT)
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("SAVE_UI_OK")
	quit(0 if failures.is_empty() else 1)

func _check_retry(scene, primary: String, backup: String) -> void:
	var previous = FileAccess.get_file_as_bytes(primary)
	var blocked = ProjectSettings.globalize_path(backup)
	DirAccess.remove_absolute(blocked)
	_expect(DirAccess.make_dir_absolute(blocked) == OK, "Block backup writes")
	scene._on_action_pressed(0)
	_expect(scene.state.phase == "event" and scene.save_retry_button.is_visible_in_tree(), "Action must report save failure")
	_expect(FileAccess.get_file_as_bytes(primary) == previous, "Preserve last save")
	scene._show_title_overlay()
	_expect(scene.session_active and not scene.title_overlay.visible, "Keep failed save in memory")
	var actions_left = scene.state.day_actions_left
	DirAccess.remove_absolute(blocked)
	scene.save_retry_button.pressed.emit()
	var run = scene.save_manager.load_game(SLOT).run
	_expect(not scene.save_retry_button.visible and run.phase == "event" and run.day_actions_left == actions_left, "Retry only persists the current state")

func _check_replay(scene, primary: String, backup: String) -> void:
	for from_title in [false, true]:
		if from_title:
			scene._show_title_overlay()
		var before = FileAccess.get_file_as_bytes(primary)
		var old_backup = FileAccess.get_file_as_bytes(backup)
		scene._show_config_panel()
		scene.config_tutorial_replay_button.pressed.emit()
		_expect(scene.config_tutorial_skip_confirm_panel.is_visible_in_tree(), "Replay requires confirmation")
		scene._cancel_skip_tutorial_new_game()
		_expect(scene.config_panel.visible and scene.session_active != from_title, "Cancel returns to settings")
		_expect(FileAccess.get_file_as_bytes(primary) == before and FileAccess.get_file_as_bytes(backup) == old_backup, "Cancel preserves both files")
		scene._save_and_close_config()
	scene._show_config_panel()
	scene.config_tutorial_replay_button.pressed.emit()
	scene.config_tutorial_confirm_button.pressed.emit()
	_expect(scene.session_active and scene.state.tutorial_mode and scene.state.day == 1 and scene.director.seen_endings.has("ed_hospital"), "Confirmed replay keeps the profile")

func _write(dest: String, content: String) -> void:
	var f = FileAccess.open(dest, FileAccess.WRITE)
	f.store_string(content)
	f.close()

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
