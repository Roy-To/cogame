extends SceneTree

# The test supplies its own input through root.push_input(). A real mouse
# moving between frames can otherwise replace the hover or switch devices.
# This only disconnects native input for this test's window.
func _initialize() -> void:
	await root.ready
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_input_event_callback(Callable(), root.get_window_id())
