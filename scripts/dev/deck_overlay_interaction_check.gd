extends SceneTree

func _init() -> void:
	root.size = Vector2i(720, 1280)
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	_run_check.call_deferred(scene)

func _run_check(scene) -> void:
	for _frame in range(3):
		await process_frame
	scene.state = RunState.new()
	scene._show_deck_overlay()
	for _frame in range(3):
		await process_frame
	if not scene.deck_overlay.visible:
		_fail("Deck overlay did not open")
		return
	if OS.has_environment("COGAME_DECK_CAPTURE_PATH"):
		var capture_path = OS.get_environment("COGAME_DECK_CAPTURE_PATH")
		var capture_error = root.get_texture().get_image().save_png(capture_path)
		if capture_error != OK:
			_fail("Could not capture deck overlay")
			return
	if scene.deck_overlay.z_index <= 10:
		_fail("Deck overlay is not above the main UI")
		return
	if scene.deck_overlay.get_index() != scene.get_child_count() - 1:
		_fail("Deck overlay was not moved to the front of the main UI")
		return
	if not scene.deck_close_button.visible or scene.deck_close_button.disabled:
		_fail("Deck overlay close button is not interactive")
		return
	scene.deck_close_button.pressed.emit()
	for _frame in range(3):
		await process_frame
	if scene.deck_overlay.visible:
		_fail("Deck overlay close button did not close the overlay")
		return
	scene.state.phase = "battle"
	scene.state.battle = {"draw_pile": [], "discard_pile": [], "exhaust_pile": []}
	for pile_kind in ["draw", "discard", "exhaust"]:
		scene._on_battle_pile_button_pressed(pile_kind)
		for _frame in range(2):
			await process_frame
		if not scene.deck_overlay.visible or scene.deck_overlay_source != pile_kind:
			_fail("%s overlay did not open" % pile_kind)
			return
		if scene.deck_close_button.text != "戦闘へ戻る":
			_fail("%s overlay does not expose its own return button" % pile_kind)
			return
		scene.deck_close_button.pressed.emit()
		for _frame in range(2):
			await process_frame
		if scene.deck_overlay.visible:
			_fail("%s overlay return button did not close the overlay" % pile_kind)
			return
	scene.queue_free()
	await create_timer(0.25).timeout
	print("DECK_OVERLAY_INTERACTION_OK")
	quit()

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
