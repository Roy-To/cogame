extends SceneTree

const State = preload("res://scripts/core/run_state.gd")
const Director = preload("res://scripts/core/run_director.gd")
var failures = []

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(root.size)
	scene.set_process(false)
	scene.session_active = true
	scene.title_overlay.hide()
	scene.game_root.show()
	var state = State.new()
	scene.state = state
	scene.director = Director.new()
	scene.director.setup(state, 93, false)
	var data = scene.director.data
	state.reset(data.run_config, data.starting_deck(), 2, {}, false)
	state.deck = [data.get_card("atk_scratch_all")]
	for i in range(9):
		state.deck.append(data.get_card("atk_strike"))
	state.deck.append(data.get_card("skl_breath"))
	state.phase = "card_reward"
	state.pending_card_choices = [data.get_card("skl_breath"), data.get_card("atk_scratch_all")]
	state.pending_return_phase = "shop"
	state.mp = 50
	scene.settings["text_scale"] = 1.3
	scene._refresh_ui()
	await _settle()
	var before = state.to_dict()
	var rng = scene.director.rng.state
	var original = scene.action_buttons[1]
	original.grab_focus()
	await _key(KEY_D)
	if not scene.deck_overlay.visible or not root.gui_get_focus_owner() in scene.deck_card_buttons:
		_expect(false, "Opening the deck must focus a card")
		await _finish(scene)
		return
	var first = scene.deck_card_buttons[0]
	_expect(first.has_focus(), "Deck opens at first card")
	await _key(KEY_RIGHT)
	_expect(scene.deck_card_buttons.back().has_focus(), "Right moves to adjacent cost")
	await _key(KEY_LEFT)
	_expect(first.has_focus(), "Left moves back to the first column")
	for i in range(7):
		await _pad(JOY_BUTTON_DPAD_DOWN)
	var selected = scene.deck_card_buttons[7]
	_expect(selected.has_focus(), "D-pad must reach overlapping cards below the fold")
	var scroll = scene.deck_canvas.get_parent()
	_expect(scroll.scroll_vertical > 0 and scroll.get_global_rect().encloses(selected.get_global_rect()), "Scrolled card must be visible")
	_expect(selected.z_index > scene.deck_card_buttons[8].z_index, "Focused card is covered by the next card")
	var output = OS.get_environment("COGAME_DECK_NAV_DIR")
	if not output.is_empty():
		var path = "deck-nav-%s.png" % OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE")
		_expect(root.get_texture().get_image().save_png(output.path_join(path)) == OK, "Failed to capture focused deck card")
	await _pad(JOY_BUTTON_A)
	_expect(scene.deck_preview_close_button.has_focus(), "Card detail missing keyboard focus")
	await _key(KEY_TAB)
	await _key(KEY_DOWN)
	_expect(scene.deck_preview_close_button.has_focus(), "Cannot navigate behind card detail")
	await _pad(JOY_BUTTON_B)
	_expect(selected.has_focus(), "Cancel must return to original card")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_expect(scene.deck_card_buttons.back().has_focus(), "Horizontal navigation must reach short, scrolled-out columns")
	await _pad(JOY_BUTTON_X)
	_expect(original.has_focus() and not scene.deck_overlay.visible, "Deck closure must return to the phase")
	await _key(KEY_ENTER)
	_expect(scene.deck_preview_reward_button.has_focus(), "Reward confirmation has no focus")
	await _key(KEY_UP)
	_expect(scene.deck_preview_close_button.has_focus(), "Cannot navigate to reward cancellation")
	await _key(KEY_ESCAPE)
	_expect(original.has_focus(), "Cancel must return to chosen reward")
	_expect(before == state.to_dict() and rng == scene.director.rng.state, "Preview changed game state")
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_A)
	_expect(state.phase == "shop" and state.deck.size() == 12 and state.deck.back().id == "atk_scratch_all", "One confirmation must pick only the displayed card")
	if state.phase == "shop":
		await _check_shop(scene)
	await _finish(scene)

func _check_shop(scene) -> void:
	var state = scene.state
	scene.action_buttons[1].grab_focus()
	await _key(KEY_ENTER)
	if not scene.deck_overlay.is_visible_in_tree():
		_expect(false, "Upgrade did not open")
		return
	_expect(scene.deck_hint_label.text.contains("残り 40 MP") and scene.deck_hint_label.text.contains("10 MP"), "Show the upgrade balance and refund")
	var filters = scene.deck_controller.filters
	await _key(KEY_UP)
	_expect(filters.is_ancestor_of(root.gui_get_focus_owner()), "Up from top card must reach filters")
	filters.types.skill.grab_focus()
	await _key(KEY_ENTER)
	_expect(filters.selected_type == "skill" and scene.deck_card_buttons.size() == 1, "Filter toggle failed")
	await _key(KEY_DOWN)
	if not root.gui_get_focus_owner() in scene.deck_card_buttons:
		await _key(KEY_DOWN)
	_expect(scene.deck_card_buttons[0].has_focus(), "Down from filters must return to the deck")
	await _key(KEY_ENTER)
	_expect(scene.deck_preview_delete_button.has_focus(), "Upgrade confirmation unavailable")
	await _key(KEY_ESCAPE)
	_expect(scene.deck_card_buttons[0].has_focus(), "Closing comparison must resume filtered deck")
	await _key(KEY_ESCAPE)
	_expect(state.phase == "shop" and state.mp == 50, "Upgrade cancel must refund MP")
	_expect(scene.action_buttons[1].has_focus(), "Resume the original upgrade, not the removal command")
	scene.action_buttons[0].grab_focus()
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_A)
	_expect(scene.deck_preview_close_button.has_focus(), "Removal should initially focus cancel")
	_expect(scene.deck_preview_delete_button.text.contains("残り 35 MP"), "Removal should disclose MP after payment")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_expect(scene.deck_preview_delete_button.has_focus(), "Removal requires deliberate navigation")
	await _pad(JOY_BUTTON_A)
	_expect(state.phase == "shop" and state.deck.size() == 11 and state.shop_remove_used == 1, "Removal did not execute exactly once")

# Exercise the viewport's GUI dispatch as well as the scene's shortcut router.
func _key(code: Key) -> void:
	var event = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	await _press(event)

func _pad(code: JoyButton) -> void:
	var event = InputEventJoypadButton.new()
	event.button_index = code
	await _press(event)

func _press(event: InputEvent) -> void:
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event.pressed = false
	root.push_input(event, true)
	await _settle()

func _settle() -> void:
	await process_frame
	await process_frame

func _expect(success: bool, detail: String) -> void:
	if not success:
		failures.append(detail)

func _finish(scene) -> void:
	scene.director.delete_saved_run(93)
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.3).timeout
	for detail in failures:
		push_error(detail)
	if failures.is_empty():
		print("DECK_NAVIGATION_OK")
	quit(0 if failures.is_empty() else 1)
