extends SceneTree

func _init() -> void:
	var test_home = OS.get_environment("COGAME_TEST_HOME")
	var actual = OS.get_user_data_dir().simplify_path()
	if test_home.is_empty() or not actual.begins_with(test_home.simplify_path() + "/"):
		push_error("Godot did not isolate the test save directory")
		quit(1)
		return
	print("Test save directory isolated")
	quit()
