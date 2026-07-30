extends SceneTree

const PORTRAIT_SIZE = Vector2i(540, 900)

func _init() -> void:
	root.size = PORTRAIT_SIZE
	DisplayServer.window_set_size(PORTRAIT_SIZE)
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	_run_check.call_deferred(scene)

func _run_check(scene) -> void:
	# The scene applies the saved desktop size during _ready(); restore the
	# deterministic portrait viewport after that asynchronous window change.
	await process_frame
	root.size = PORTRAIT_SIZE
	DisplayServer.window_set_size(PORTRAIT_SIZE)
	await process_frame
	root.size = PORTRAIT_SIZE
	scene._refresh_ui()
	for _frame in range(6):
		await process_frame
	if scene.state == null or scene.state.phase != "battle":
		_fail("Battle phase was not initialized")
		return
	if scene.mobile_battle_card_buttons.is_empty() or not scene.mobile_battle_card_buttons[0].visible:
		_fail("No mobile battle card is available")
		return

	scene._toggle_mobile_battle_card_focus(0)
	await process_frame
	var selected_button = scene.mobile_battle_card_buttons[0]
	if not scene.mobile_battle_card_focus_scrim.visible:
		_fail("Focus scrim did not appear")
		return
	if scene.mobile_battle_card_focus_scrim.z_index >= selected_button.z_index:
		_fail("Focus scrim is not behind the selected card")
		return
	for index in range(1, scene.mobile_battle_card_buttons.size()):
		var other_button = scene.mobile_battle_card_buttons[index]
		if other_button.visible and other_button.z_index >= scene.mobile_battle_card_focus_scrim.z_index:
			_fail("An unselected card can receive input above the focus scrim")
			return

	scene._on_mobile_battle_card_drag_started(0)
	if scene.mobile_battle_drag_button_index != 0 or scene.mobile_battle_text_scroll_active:
		_fail("The enlarged card did not become the drag source")
		return
	scene._update_mobile_battle_card_drag(scene.mobile_battle_drag_start_pointer + Vector2(0, -20))
	if not scene.mobile_battle_drag_active or selected_button.z_index != 100:
		_fail("The enlarged card did not enter the active drag state")
		return
	scene._reset_mobile_battle_card_drag()

	var outside_press = InputEventMouseButton.new()
	outside_press.button_index = MOUSE_BUTTON_LEFT
	outside_press.pressed = true
	scene.mobile_battle_card_focus_scrim.gui_input.emit(outside_press)
	await process_frame
	if scene.mobile_battle_selected_card_index >= 0 or scene.mobile_battle_card_focus_scrim.visible:
		_fail("Outside press did not dismiss the enlarged card")
		return

	print("MOBILE_BATTLE_CARD_FOCUS_OK")
	quit()

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
