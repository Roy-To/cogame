extends SceneTree

func _init() -> void:
	root.size = Vector2i(720, 1280)
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	_run_check.call_deferred(scene)

func _run_check(scene) -> void:
	for _frame in range(3):
		await process_frame
	if scene.header_config_button == null:
		_fail("Header config button was not created")
		return
	if scene.header_config_button.text != "Config":
		_fail("Header config button has an unexpected label")
		return
	if scene.title_quick_config_button == null:
		_fail("Title config button was not created")
		return

	scene.title_quick_config_button.pressed.emit()
	for _frame in range(2):
		await process_frame
	if not scene.config_overlay.visible or not scene.config_panel.visible:
		_fail("Title config button no longer opens the shared config overlay")
		return
	var config_rect = scene.config_panel.get_global_rect()
	var overlay_rect = scene.config_overlay.get_global_rect()
	if config_rect.position.y < overlay_rect.position.y or config_rect.end.y > overlay_rect.end.y:
		_fail("Title config panel no longer fits inside the viewport: %s in %s" % [config_rect, overlay_rect])
		return
	if scene.config_tutorial_skip_button == null or scene.config_tutorial_replay_button == null:
		_fail("Tutorial config buttons were not created")
		return
	if scene.config_tutorial_skip_button.visible == scene.config_tutorial_replay_button.visible:
		_fail("Tutorial config did not show exactly one action for the current profile")
		return
	if scene.config_tutorial_skip_button.visible:
		if scene.config_tutorial_skip_button.text != "チュートリアルのロックを解除する":
			_fail("Tutorial unlock button has an unexpected label")
			return
		scene.config_tutorial_skip_button.pressed.emit()
		for _frame in range(2):
			await process_frame
		if scene.config_tutorial_skip_confirm_panel == null or not scene.config_tutorial_skip_confirm_panel.visible:
			_fail("Tutorial unlock confirmation was not shown")
			return
		if scene.config_panel.visible:
			_fail("Config controls remained visible behind the tutorial unlock confirmation")
			return
		var expected_message = "チュートリアルのロックを解除して、本番モードを最初から開始します。\nチュートリアルのストーリーを完走せずに進めてもよろしいですか？"
		if scene.config_tutorial_skip_confirm_label.text != expected_message:
			_fail("Tutorial unlock confirmation message has unexpected text")
			return
		scene._cancel_skip_tutorial_new_game()
		if scene.config_tutorial_skip_confirm_panel.visible or not scene.config_panel.visible:
			_fail("Tutorial unlock confirmation could not be cancelled")
			return
	elif scene.config_tutorial_replay_button.text != "再度チュートリアルをプレイ":
		_fail("Tutorial replay button has an unexpected label")
		return
	scene.config_overlay.visible = false

	scene.session_active = true
	scene.title_overlay.visible = false
	scene.game_root.visible = true
	scene.header_config_button.pressed.emit()
	for _frame in range(2):
		await process_frame
	if not scene.config_overlay.visible or not scene.config_panel.visible:
		_fail("Header config button did not open the config overlay")
		return
	if scene.config_overlay.get_parent() != scene:
		_fail("Config overlay is not shared by the title and game screens")
		return
	if scene.config_tutorial_skip_button.visible == scene.config_tutorial_replay_button.visible:
		_fail("In-game config did not show exactly one tutorial action")
		return

	# Allow the audio mixer to release stopped playback after the scene exits.
	scene.queue_free()
	await create_timer(0.25).timeout
	print("CONFIG_HEADER_INTERACTION_OK")
	quit()

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
