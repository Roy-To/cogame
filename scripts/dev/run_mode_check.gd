extends SceneTree

const TEST_SLOT = 97

func _init() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	_run_check.call_deferred(scene)

func _run_check(scene) -> void:
	for _frame in range(3):
		await process_frame
	scene.save_manager.delete_save(TEST_SLOT)

	scene._show_run_mode_prompt(TEST_SLOT)
	if scene.run_mode_prompt_panel == null or not scene.run_mode_prompt_panel.visible:
		_fail(scene, "New Game did not open the run-mode panel")
		return
	if not _tooltip_contains(scene.run_mode_prompt_panel, "敵の攻撃+10%") or not _tooltip_contains(scene.run_mode_prompt_panel, "25%翌日"):
		_fail(scene, "Hard mode selection does not explain its combat and recovery modifiers")
		return
	if not _tooltip_contains(scene.run_mode_prompt_panel, "敵HP-15%") and not _tooltip_contains(scene.run_mode_prompt_panel, "HPは15%低く"):
		_fail(scene, "Normal mode selection does not explain its enemy HP modifier")
		return
	scene._cancel_run_mode_prompt()
	if scene.run_mode_prompt_panel.visible or scene.save_manager.has_save(TEST_SLOT):
		_fail(scene, "Canceling run-mode selection mutated the run")
		return

	scene._show_run_mode_prompt(TEST_SLOT)
	scene._start_pending_run_mode("normal")
	if not scene.session_active or scene.state == null or scene.state.run_mode != "normal":
		_fail(scene, "Normal selection did not start a Normal run")
		return
	if not scene.save_manager.has_save(TEST_SLOT):
		_fail(scene, "Normal selection was not saved")
		return

	scene._show_title_overlay()
	scene._start_slot(TEST_SLOT, true)
	if scene.run_mode_prompt_panel.visible or scene.state == null or scene.state.run_mode != "normal":
		_fail(scene, "Continue did not restore Normal without prompting")
		return

	scene._show_title_overlay()
	scene.save_manager.delete_save(TEST_SLOT)
	scene._show_run_mode_prompt(TEST_SLOT)
	scene._start_pending_run_mode("hard")
	if scene.state == null or scene.state.run_mode != "hard":
		_fail(scene, "Hard selection did not start a Hard run")
		return

	scene.director.delete_saved_run(TEST_SLOT)
	print("RUN_MODE_OK")
	scene.queue_free()
	await process_frame
	quit()

func _fail(scene, message: String) -> void:
	if scene != null:
		scene.save_manager.delete_save(TEST_SLOT)
	push_error(message)
	if scene != null:
		scene.queue_free()
	quit(1)

func _tooltip_contains(node: Node, needle: String) -> bool:
	if node is Control and str(node.tooltip_text).contains(needle):
		return true
	for child in node.get_children():
		if _tooltip_contains(child, needle):
			return true
	return false
